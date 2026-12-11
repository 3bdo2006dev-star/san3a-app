import http from 'http';
import jwt from 'jsonwebtoken';
import { io as ioc } from 'socket.io-client';
import request from 'supertest';
import { createApp } from '../src/app';
import { env } from '../src/config/env';
import { InMemoryRedisStore } from '../src/config/redis';
import { initSocketServer } from '../src/realtime/socket';
import { InMemoryTestDb } from './helpers/mockDb';

process.env.NODE_ENV = 'test';

function makeToken(sub: number, role: 'customer' | 'provider' | 'admin', sr_id: number | null = null) {
  return jwt.sign({ sub, role, sr_id, jti: `jti-${sub}` }, env.JWT_ACCESS_SECRET, { expiresIn: '15m' });
}

const VALID_PNG = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
]);

describe('Private File Access, Chat Authorization, Idempotency & WebSocket Auth', () => {
  it('blocks unauthorized access to private provider documents and rejects fake file signatures', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    const prov1Token = makeToken(2, 'provider', 10);
    const otherCustToken = makeToken(99, 'customer');

    // Fake PNG (actually plain text) rejected by magic-byte validator
    const fakeUpload = await request(app)
      .post('/api/v1/provider/documents')
      .set('Authorization', `Bearer ${prov1Token}`)
      .field('pd_doc_type', 'national_id_front')
      .attach('file', Buffer.from('NOT_A_PNG_FILE'), { filename: 'fake.png', contentType: 'image/png' });
    expect(fakeUpload.status).toBe(422);
    expect(fakeUpload.body.error.code).toBe('INVALID_FILE_SIGNATURE');

    // Valid PNG upload
    const okUpload = await request(app)
      .post('/api/v1/provider/documents')
      .set('Authorization', `Bearer ${prov1Token}`)
      .field('pd_doc_type', 'national_id_front')
      .attach('file', VALID_PNG, { filename: 'id.png', contentType: 'image/png' });
    expect(okUpload.status).toBe(201);
    const fileUrl = okUpload.body.data.pd_doc_url as string;

    // Unauthenticated access blocked
    const unauth = await request(app).get(fileUrl);
    expect(unauth.status).toBe(401);

    // Other user blocked
    const forbidden = await request(app).get(fileUrl).set('Authorization', `Bearer ${otherCustToken}`);
    expect(forbidden.status).toBe(403);

    // Owner allowed
    const ownerOk = await request(app).get(fileUrl).set('Authorization', `Bearer ${prov1Token}`);
    expect(ownerOk.status).toBe(200);
  });

  it('enforces conversation participant authorization, client_temp_id deduplication, and WebSocket JWT auth', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app, chatService } = createApp({ db, redis, txRunner: db.createTxRunner() });

    db.conversations.push({ conv_id: 50, bo_id: 1 });
    db.participants.push({ conv_id: 50, u_id: 1 }, { conv_id: 50, u_id: 2 });

    const custToken = makeToken(1, 'customer');
    const outsiderToken = makeToken(999, 'customer');

    // Outsider cannot post or read messages
    const outsiderRes = await request(app)
      .post('/api/v1/conversations/50/messages')
      .set('Authorization', `Bearer ${outsiderToken}`)
      .send({ mes_message: 'Hacking attempt' });
    expect(outsiderRes.status).toBe(403);

    // Participant sends message with client_temp_id twice -> deduplicated (1 row in DB)
    const msg1 = await request(app)
      .post('/api/v1/conversations/50/messages')
      .set('Authorization', `Bearer ${custToken}`)
      .send({ mes_message: 'Hello!', client_temp_id: 'temp-uuid-1' });
    const msg2 = await request(app)
      .post('/api/v1/conversations/50/messages')
      .set('Authorization', `Bearer ${custToken}`)
      .send({ mes_message: 'Hello!', client_temp_id: 'temp-uuid-1' });
    expect(msg1.status).toBe(201);
    expect(msg2.body.data.mes_id).toBe(msg1.body.data.mes_id);
    expect(db.messages.length).toBe(1);

    // WebSocket auth test
    const server = http.createServer(app);
    initSocketServer(server, db, chatService);
    await new Promise<void>((resolve) => server.listen(0, resolve));
    const port = (server.address() as { port: number }).port;
    const url = `http://localhost:${port}`;

    // Unauthenticated socket rejected
    await new Promise<void>((resolve, reject) => {
      const badSocket = ioc(url, { auth: { token: 'invalid.jwt.token' }, transports: ['websocket'] });
      badSocket.on('connect_error', () => {
        badSocket.close();
        resolve();
      });
      badSocket.on('connect', () => {
        badSocket.close();
        reject(new Error('Should not have connected with invalid token'));
      });
    });

    // Authenticated socket connects and joins authorized conversation
    await new Promise<void>((resolve, reject) => {
      const goodSocket = ioc(url, { auth: { token: custToken }, transports: ['websocket'] });
      goodSocket.on('connect', () => {
        goodSocket.emit('conversation:join', { conv_id: 50 }, (ack: { ok: boolean }) => {
          goodSocket.close();
          if (ack?.ok) resolve();
          else reject(new Error('Expected conversation:join ack ok=true'));
        });
      });
      goodSocket.on('connect_error', (err) => {
        goodSocket.close();
        reject(err);
      });
    });

    await new Promise<void>((resolve) => server.close(() => resolve()));
  });
});
