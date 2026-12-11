import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { createApp } from '../src/app';
import { env } from '../src/config/env';
import { InMemoryRedisStore } from '../src/config/redis';
import { InMemoryTestDb } from './helpers/mockDb';

process.env.NODE_ENV = 'test';

function makeToken(sub: number, role: 'customer' | 'provider' | 'admin', sr_id: number | null = null) {
  return jwt.sign({ sub, role, sr_id, jti: `jti-${sub}-${role}` }, env.JWT_ACCESS_SECRET, { expiresIn: '15m' });
}

// Valid 1x1 PNG bytes
const VALID_PNG = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
]);

describe('Provider Verification, Concurrent Booking Acceptance, Status Machine & Payments', () => {
  it('enforces provider verification before going online, handles concurrent request acceptance, state transitions, and duplicate payment prevention', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    // Seed users, providers, address, and open service request
    db.users.push(
      { u_id: 1, u_f_name: 'Youssef', u_l_name: 'M', u_role: 'customer', u_status: 'active' },
      { u_id: 2, u_f_name: 'Fares', u_l_name: 'A', u_role: 'provider', u_status: 'active' },
      { u_id: 3, u_f_name: 'Ahmed', u_l_name: 'H', u_role: 'provider', u_status: 'active' },
      { u_id: 4, u_f_name: 'Admin', u_l_name: 'U', u_role: 'admin', u_status: 'active' }
    );
    db.providers.push(
      { sr_id: 10, u_id: 2, sr_verification_status: 'pending', sr_is_online: false, sr_total_com_jobs: 0 },
      { sr_id: 11, u_id: 3, sr_verification_status: 'approved', sr_is_online: true, sr_total_com_jobs: 0 }
    );
    db.addresses.push({ ad_id: 20, u_id: 1, ad_city: 'El-Mahmoudeya', ad_address_line: 'Main St' });
    db.requests.push({
      seq_id: 30,
      u_id: 1,
      se_id: 2,
      ad_id: 20,
      seq_status: 'open',
      seq_scheduled_date: null,
      seq_time_from: null,
    });

    const custToken = makeToken(1, 'customer');
    const prov1Token = makeToken(2, 'provider', 10);
    const prov2Token = makeToken(3, 'provider', 11);
    const adminToken = makeToken(4, 'admin');

    // 1. Unverified provider cannot go online
    const onlineBlocked = await request(app)
      .patch('/api/v1/provider/online-status')
      .set('Authorization', `Bearer ${prov1Token}`)
      .send({ sr_is_online: true });
    expect(onlineBlocked.status).toBe(403);

    // 2. Provider uploads National ID + Admin approves
    const docUpload = await request(app)
      .post('/api/v1/provider/documents')
      .set('Authorization', `Bearer ${prov1Token}`)
      .field('pd_doc_type', 'national_id_front')
      .attach('file', VALID_PNG, { filename: 'id.png', contentType: 'image/png' });
    expect(docUpload.status).toBe(201);

    const adminVerify = await request(app)
      .patch('/api/v1/admin/providers/10/verify')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ status: 'approved' });
    expect(adminVerify.status).toBe(200);
    expect(db.providers[0].sr_verification_status).toBe('approved');

    // Now provider 1 can go online
    const onlineOk = await request(app)
      .patch('/api/v1/provider/online-status')
      .set('Authorization', `Bearer ${prov1Token}`)
      .send({ sr_is_online: true });
    expect(onlineOk.status).toBe(200);

    // 3. Concurrent acceptance: Provider 1 and Provider 2 race for seq_id = 30
    const [r1, r2] = await Promise.all([
      request(app).post('/api/v1/provider/requests/30/accept').set('Authorization', `Bearer ${prov1Token}`),
      request(app).post('/api/v1/provider/requests/30/accept').set('Authorization', `Bearer ${prov2Token}`),
    ]);
    const statuses = [r1.status, r2.status].sort();
    expect(statuses).toEqual([201, 409]);

    const winnerRes = r1.status === 201 ? r1 : r2;
    const winnerToken = r1.status === 201 ? prov1Token : prov2Token;
    const boId = winnerRes.body.data.booking.bo_id;

    // 4. Invalid transition: accepted -> in_progress (skipping arrived) fails
    const badTransition = await request(app)
      .patch(`/api/v1/bookings/${boId}/status`)
      .set('Authorization', `Bearer ${winnerToken}`)
      .send({ status: 'in_progress' });
    expect(badTransition.status).toBe(422);

    // Valid transitions: accepted -> en_route -> arrived -> in_progress
    for (const st of ['en_route', 'arrived', 'in_progress']) {
      const ok = await request(app)
        .patch(`/api/v1/bookings/${boId}/status`)
        .set('Authorization', `Bearer ${winnerToken}`)
        .send({ status: st });
      expect(ok.status).toBe(200);
    }

    // 5. Complete job with proof_photo (cash payment + extra_amount=50)
    const complete = await request(app)
      .post(`/api/v1/bookings/${boId}/complete`)
      .set('Authorization', `Bearer ${winnerToken}`)
      .field('payment_method', 'cash')
      .field('extra_amount', '50')
      .attach('proof_photo', VALID_PNG, { filename: 'proof.png', contentType: 'image/png' });
    expect(complete.status).toBe(200);
    expect(complete.body.data.invoice.total_amount).toBe(300);
    expect(complete.body.data.invoice.payment_status).toBe('paid');

    // Duplicate completion attempt is rejected (422) and does not double-add extra_amount
    const dupComplete = await request(app)
      .post(`/api/v1/bookings/${boId}/complete`)
      .set('Authorization', `Bearer ${winnerToken}`)
      .field('payment_method', 'cash')
      .field('extra_amount', '50')
      .attach('proof_photo', VALID_PNG, { filename: 'proof.png', contentType: 'image/png' });
    expect(dupComplete.status).toBe(422);

    // 6. Duplicate payment is blocked (409) and only 1 payment row exists with total 300
    const dupPay = await request(app)
      .post(`/api/v1/bookings/${boId}/pay`)
      .set('Authorization', `Bearer ${custToken}`)
      .send({ pay_payment_method: 'card' });
    expect(dupPay.status).toBe(409);
    expect(dupPay.body.error.code).toBe('ALREADY_PAID');
    expect(db.payments.filter((p) => p.bo_id === boId)).toHaveLength(1);
    expect(Number(db.payments.find((p) => p.bo_id === boId).pay_amount)).toBe(300);
  });

  it('verifies payment webhook HMAC signature and rejects tampered webhooks', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    db.payments.push({
      pay_id: 1,
      bo_id: 99,
      u_id: 1,
      pay_amount: 250,
      pay_payment_method: 'card',
      pay_payment_status: 'pending',
      pay_transaction_reference: 'HIRAFY-99-ref1',
    });

    const body = { transaction_reference: 'HIRAFY-99-ref1', status: 'paid' };
    const badSig = await request(app)
      .post('/api/v1/payments/webhook')
      .set('x-hirafy-signature', 'invalid_signature')
      .send(body);
    expect(badSig.status).toBe(401);

    const validSig = crypto
      .createHmac('sha256', env.PAYMENT_WEBHOOK_SECRET)
      .update(JSON.stringify(body))
      .digest('hex');

    const ok = await request(app)
      .post('/api/v1/payments/webhook')
      .set('x-hirafy-signature', validSig)
      .send(body);
    expect(ok.status).toBe(200);
    expect(db.payments[0].pay_payment_status).toBe('paid');
  });

  it('resolves exact agreed price across Flow A, Flow B (offer overrides budget), and Flow C (budget or base price)', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    db.users.push({ u_id: 1, u_f_name: 'Cust', u_l_name: 'A', u_role: 'customer', u_status: 'active' });
    db.services.push({ se_id: 2, se_name: 'Electrical Repair', se_base_price: '180.00' });
    db.offers.push({ pr_id: 77, seq_id: 102, sr_id: 10, pr_price: '320.00' });
    db.requests.push(
      { seq_id: 101, u_id: 1, se_id: 2, ad_id: 1, seq_budget_min: '275.00', seq_status: 'direct_pending' }, // Flow A
      { seq_id: 102, u_id: 1, se_id: 2, ad_id: 1, seq_budget_min: '250.00', seq_status: 'accepted' },       // Flow B
      { seq_id: 103, u_id: 1, se_id: 2, ad_id: 1, seq_budget_min: null, seq_status: 'accepted' }            // Flow C fallback
    );
    db.bookings.push(
      { bo_id: 201, seq_id: 101, pr_id: null, se_id: 2, u_id: 1, sr_id: 10, ad_id: 1, bo_status: 'accepted' },
      { bo_id: 202, seq_id: 102, pr_id: 77, se_id: 2, u_id: 1, sr_id: 10, ad_id: 1, bo_status: 'accepted' },
      { bo_id: 203, seq_id: 103, pr_id: null, se_id: 2, u_id: 1, sr_id: 10, ad_id: 1, bo_status: 'accepted' }
    );

    const custToken = makeToken(1, 'customer');

    const payA = await request(app).post('/api/v1/bookings/201/pay').set('Authorization', `Bearer ${custToken}`).send({ pay_payment_method: 'card' });
    expect(payA.status).toBe(200);
    expect(Number(payA.body.data.pay_amount)).toBe(275);

    const payB = await request(app).post('/api/v1/bookings/202/pay').set('Authorization', `Bearer ${custToken}`).send({ pay_payment_method: 'card' });
    expect(payB.status).toBe(200);
    expect(Number(payB.body.data.pay_amount)).toBe(320);

    const payC = await request(app).post('/api/v1/bookings/203/pay').set('Authorization', `Bearer ${custToken}`).send({ pay_payment_method: 'card' });
    expect(payC.status).toBe(200);
    expect(Number(payC.body.data.pay_amount)).toBe(180);
  });
});
