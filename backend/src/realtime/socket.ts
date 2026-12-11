import { Server as HttpServer } from 'http';
import { Server, Socket } from 'socket.io';
import { DbClient, pool } from '../config/database';
import { logger } from '../config/logger';
import { AuthPayload, verifyAccessToken } from '../middleware/auth.middleware';

export interface RealtimeEmitter {
  emitToUser(userId: number, event: string, payload: unknown): void;
  emitToProvider(srId: number, event: string, payload: unknown): void;
  emitToConversation(convId: number, event: string, payload: unknown): void;
}

class SocketIoEmitter implements RealtimeEmitter {
  private io: Server | null = null;

  attach(io: Server): void {
    this.io = io;
  }

  emitToUser(userId: number, event: string, payload: unknown): void {
    this.io?.to(`user:${userId}`).emit(event, payload);
  }

  emitToProvider(srId: number, event: string, payload: unknown): void {
    this.io?.to(`provider:${srId}`).emit(event, payload);
  }

  emitToConversation(convId: number, event: string, payload: unknown): void {
    this.io?.to(`conversation:${convId}`).emit(event, payload);
  }
}

export const realtimeEmitter = new SocketIoEmitter();

export interface ChatSocketHandler {
  sendMessageFromSocket(
    user: AuthPayload,
    payload: {
      conv_id: number;
      mes_message?: string;
      mes_message_type?: string;
      mes_media_url?: string | null;
      client_temp_id?: string;
    }
  ): Promise<unknown>;
  markReadFromSocket(user: AuthPayload, payload: { conv_id: number; up_to_mes_id: number }): Promise<void>;
}

export function initSocketServer(
  httpServer: HttpServer,
  db: DbClient = pool,
  chatHandler?: ChatSocketHandler
): Server {
  const io = new Server(httpServer, {
    cors: { origin: '*', methods: ['GET', 'POST'] },
  });

  realtimeEmitter.attach(io);

  io.use((socket, next) => {
    const token = socket.handshake.auth?.token as string | undefined;
    if (!token) {
      return next(new Error('UNAUTHORIZED: Missing token'));
    }
    try {
      const user = verifyAccessToken(token);
      (socket.data as { user: AuthPayload }).user = user;
      next();
    } catch {
      next(new Error('UNAUTHORIZED: Invalid or expired token'));
    }
  });

  io.on('connection', (socket: Socket) => {
    const user = (socket.data as { user: AuthPayload }).user;
    socket.join(`user:${user.sub}`);
    if (user.sr_id) {
      socket.join(`provider:${user.sr_id}`);
    }

    socket.on('conversation:join', async (payload: { conv_id?: number }, ack?: (res: unknown) => void) => {
      try {
        const convId = Number(payload?.conv_id);
        if (!convId) {
          ack?.({ ok: false, error: 'VALIDATION_ERROR' });
          return;
        }
        const { rows } = await db.query(
          `SELECT 1 FROM conversation_participants WHERE conv_id = $1 AND u_id = $2`,
          [convId, user.sub]
        );
        if (rows.length === 0) {
          socket.emit('error', { code: 'FORBIDDEN', message: 'Not a participant in this conversation' });
          ack?.({ ok: false, error: 'FORBIDDEN' });
          return;
        }
        await socket.join(`conversation:${convId}`);
        ack?.({ ok: true });
      } catch (err) {
        logger.error({ err }, 'conversation:join failed');
        ack?.({ ok: false, error: 'INTERNAL_ERROR' });
      }
    });

    socket.on('conversation:leave', async (payload: { conv_id?: number }) => {
      if (payload?.conv_id) {
        await socket.leave(`conversation:${Number(payload.conv_id)}`);
      }
    });

    socket.on('message:send', async (payload, ack?: (res: unknown) => void) => {
      try {
        if (!chatHandler) {
          ack?.({ ok: false, error: 'UNAVAILABLE' });
          return;
        }
        const saved = await chatHandler.sendMessageFromSocket(user, payload);
        ack?.({ ok: true, data: saved });
      } catch (err: any) {
        socket.emit('error', { code: err?.code ?? 'MESSAGE_ERROR', message: err?.message ?? 'Failed to send message' });
        ack?.({ ok: false, error: err?.code ?? 'MESSAGE_ERROR' });
      }
    });

    socket.on('message:read', async (payload: { conv_id: number; up_to_mes_id: number }) => {
      try {
        if (chatHandler && payload?.conv_id && payload?.up_to_mes_id) {
          await chatHandler.markReadFromSocket(user, payload);
        }
      } catch (err) {
        logger.error({ err }, 'message:read failed');
      }
    });

    socket.on('typing:start', (payload: { conv_id?: number }) => {
      if (payload?.conv_id) {
        socket.to(`conversation:${Number(payload.conv_id)}`).emit('typing:start', {
          conv_id: Number(payload.conv_id),
          u_id: user.sub,
        });
      }
    });

    socket.on('typing:stop', (payload: { conv_id?: number }) => {
      if (payload?.conv_id) {
        socket.to(`conversation:${Number(payload.conv_id)}`).emit('typing:stop', {
          conv_id: Number(payload.conv_id),
          u_id: user.sub,
        });
      }
    });

    const verifyBookingParticipant = async (boId: number): Promise<{ peerUserId: number } | null> => {
      const { rows } = await db.query(
        `SELECT b.u_id AS customer_u_id, sp.u_id AS provider_u_id
         FROM booking b
         JOIN service_provider sp ON sp.sr_id = b.sr_id
         WHERE b.bo_id = $1 AND b.bo_status IN ('accepted', 'en_route', 'arrived', 'in_progress')`,
        [boId]
      );
      if (rows.length === 0) return null;
      const row = rows[0];
      if (Number(row.customer_u_id) === user.sub) return { peerUserId: Number(row.provider_u_id) };
      if (Number(row.provider_u_id) === user.sub) return { peerUserId: Number(row.customer_u_id) };
      return null;
    };

    socket.on('call:initiate', async (payload: { bo_id?: number; offer_sdp?: string }) => {
      const boId = Number(payload?.bo_id);
      const peer = boId ? await verifyBookingParticipant(boId) : null;
      if (!peer) {
        socket.emit('error', { code: 'FORBIDDEN', message: 'Cannot initiate call for this booking' });
        return;
      }
      io.to(`user:${peer.peerUserId}`).emit('call:incoming', {
        bo_id: boId,
        caller_u_id: user.sub,
        offer_sdp: payload?.offer_sdp,
      });
    });

    socket.on('call:accept', async (payload: { bo_id?: number; answer_sdp?: string }) => {
      const boId = Number(payload?.bo_id);
      const peer = boId ? await verifyBookingParticipant(boId) : null;
      if (peer) {
        io.to(`user:${peer.peerUserId}`).emit('call:accepted', { bo_id: boId, answer_sdp: payload?.answer_sdp });
      }
    });

    socket.on('call:reject', async (payload: { bo_id?: number; reason?: string }) => {
      const boId = Number(payload?.bo_id);
      const peer = boId ? await verifyBookingParticipant(boId) : null;
      if (peer) {
        io.to(`user:${peer.peerUserId}`).emit('call:rejected', { bo_id: boId, reason: payload?.reason });
      }
    });

    socket.on('call:ice_candidate', async (payload: { bo_id?: number; candidate?: unknown }) => {
      const boId = Number(payload?.bo_id);
      const peer = boId ? await verifyBookingParticipant(boId) : null;
      if (peer) {
        io.to(`user:${peer.peerUserId}`).emit('call:ice_candidate', {
          bo_id: boId,
          candidate: payload?.candidate,
        });
      }
    });

    socket.on('call:end', async (payload: { bo_id?: number }) => {
      const boId = Number(payload?.bo_id);
      const peer = boId ? await verifyBookingParticipant(boId) : null;
      if (peer) {
        io.to(`user:${peer.peerUserId}`).emit('call:ended', { bo_id: boId });
      }
    });
  });

  return io;
}
