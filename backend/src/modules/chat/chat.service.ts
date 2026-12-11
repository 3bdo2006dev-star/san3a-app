import { DbClient, pool } from '../../config/database';
import { RedisStore, redisStore } from '../../config/redis';
import { AuthPayload } from '../../middleware/auth.middleware';
import { ChatSocketHandler, realtimeEmitter } from '../../realtime/socket';
import { Errors } from '../../utils/errors';
import { pushNotificationService } from '../notifications/push.service';

export class ChatService implements ChatSocketHandler {
  constructor(private db: DbClient = pool, private redis: RedisStore = redisStore) {}

  async verifyParticipant(convId: number, userId: number): Promise<void> {
    const { rows } = await this.db.query(
      `SELECT 1 FROM conversation_participants WHERE conv_id = $1 AND u_id = $2`,
      [convId, userId]
    );
    if (rows.length === 0) {
      throw Errors.forbidden('FORBIDDEN', 'You are not a participant in this conversation');
    }
  }

  async sendMessage(
    userId: number,
    input: {
      conv_id: number;
      mes_message?: string | null;
      mes_message_type?: string;
      mes_media_url?: string | null;
      client_temp_id?: string;
    }
  ) {
    await this.verifyParticipant(input.conv_id, userId);

    if (!input.mes_message && !input.mes_media_url) {
      throw Errors.unprocessable('EMPTY_MESSAGE', 'Message text or media URL is required');
    }

    if (input.client_temp_id) {
      const idempKey = `chat:idempotency:${userId}:${input.client_temp_id}`;
      const existing = await this.redis.get(idempKey);
      if (existing) {
        return JSON.parse(existing);
      }
    }

    const { rows } = await this.db.query(
      `INSERT INTO message (conv_id, u_id, mes_message, mes_message_type, mes_media_url)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [input.conv_id, userId, input.mes_message ?? null, input.mes_message_type ?? 'text', input.mes_media_url ?? null]
    );
    const saved = { ...rows[0], ...(input.client_temp_id ? { client_temp_id: input.client_temp_id } : {}) };

    if (input.client_temp_id) {
      await this.redis.set(`chat:idempotency:${userId}:${input.client_temp_id}`, JSON.stringify(saved), 300);
    }

    realtimeEmitter.emitToConversation(input.conv_id, 'message:new', saved);

    const peers = await this.db.query<{ u_id: number }>(
      `SELECT u_id FROM conversation_participants WHERE conv_id = $1 AND u_id <> $2`,
      [input.conv_id, userId]
    );
    for (const p of peers.rows) {
      const peerId = Number(p.u_id);
      const notifRes = await this.db.query(
        `INSERT INTO notification (u_id, not_type, not_title, not_body, not_data)
         VALUES ($1, 'new_message', 'New Message', $2, $3::jsonb)
         RETURNING *`,
        [peerId, input.mes_message ?? 'Sent an attachment', JSON.stringify({ conv_id: input.conv_id })]
      );
      realtimeEmitter.emitToUser(peerId, 'notification:new', notifRes.rows[0]);
      await pushNotificationService.sendToUser({
        userId: peerId,
        title: 'New Message',
        body: input.mes_message ?? 'Sent an attachment',
        data: { conv_id: input.conv_id },
      });
    }

    return saved;
  }

  async markRead(userId: number, convId: number, upToMesId: number): Promise<void> {
    await this.verifyParticipant(convId, userId);
    await this.db.query(
      `UPDATE message
       SET mes_read_at = NOW()
       WHERE conv_id = $1 AND u_id <> $2 AND mes_id <= $3 AND mes_read_at IS NULL`,
      [convId, userId, upToMesId]
    );
    realtimeEmitter.emitToConversation(convId, 'message:read_ack', {
      conv_id: convId,
      reader_u_id: userId,
      up_to_mes_id: upToMesId,
      read_at: new Date().toISOString(),
    });
  }

  async sendMessageFromSocket(
    user: AuthPayload,
    payload: {
      conv_id: number;
      mes_message?: string;
      mes_message_type?: string;
      mes_media_url?: string | null;
      client_temp_id?: string;
    }
  ) {
    return this.sendMessage(user.sub, payload);
  }

  async markReadFromSocket(user: AuthPayload, payload: { conv_id: number; up_to_mes_id: number }): Promise<void> {
    await this.markRead(user.sub, Number(payload.conv_id), Number(payload.up_to_mes_id));
  }
}
