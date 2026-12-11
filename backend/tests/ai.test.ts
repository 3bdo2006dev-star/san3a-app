import request from 'supertest';
import { createApp } from '../src/app';
import { InMemoryRedisStore } from '../src/config/redis';
import { InMemoryTestDb } from './helpers/mockDb';

process.env.NODE_ENV = 'test';

describe('AI Pricing, Diagnosis & Recommendation Endpoints', () => {
  it('lists AI health & 15 supported craft services', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    const health = await request(app).get('/api/v1/ai/health');
    expect(health.status).toBe(200);
    expect(health.body.data.backend_ai_module).toBe('ready');
    expect(health.body.data.supported_services_count).toBe(15);

    const services = await request(app).get('/api/v1/ai/services');
    expect(services.status).toBe(200);
    expect(Array.isArray(services.body.data)).toBe(true);
    expect(services.body.data).toHaveLength(15);
  });

  it('computes AI price quotes matching 15% commission formula', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    const quoteRes = await request(app).post('/api/v1/ai/quote').send({
      service_type: 'plumbing',
    });
    expect(quoteRes.status).toBe(200);
    const q = quoteRes.body.data;
    expect(q.service_type).toBe('plumbing');
    expect(q.se_id).toBe(1);
    expect(q.commission_rate).toBe(0.15);
    expect(q.total_egp).toBeCloseTo(q.labor_egp + q.commission_egp, 1);
    expect(q.total_low_egp).toBeLessThanOrEqual(q.total_egp);
    expect(q.total_high_egp).toBeGreaterThanOrEqual(q.total_egp);

    const bySeId = await request(app).post('/api/v1/quotes').send({ se_id: 6 });
    expect(bySeId.status).toBe(200);
    expect(bySeId.body.data.service_type).toBe('ac_repair');
  });

  it('diagnoses bilingual Arabic & English problems and computes recommendations safely', async () => {
    const db = new InMemoryTestDb();
    const redis = new InMemoryRedisStore();
    const { app } = createApp({ db, redis, txRunner: db.createTxRunner() });

    const arDiag = await request(app).post('/api/v1/ai/diagnose').send({
      problem_text: 'في تسريب مية جامد من ماسورة حوض المطبخ',
      governorate: 'Beheira',
    });
    expect(arDiag.status).toBe(200);
    expect(arDiag.body.data.diagnosis.service_type).toBe('plumbing');
    expect(arDiag.body.data.quote.total_egp).toBeGreaterThan(0);
    expect(Array.isArray(arDiag.body.data.recommendations)).toBe(true);

    const enUrgent = await request(app).post('/api/v1/ai/diagnose').send({
      problem_text: 'Electrical socket sparked and tripped breaker urgent',
    });
    expect(enUrgent.status).toBe(200);
    expect(enUrgent.body.data.diagnosis.service_type).toBe('electrical');
    expect(enUrgent.body.data.diagnosis.urgency).toBe('high');

    const recRes = await request(app).post('/api/v1/recommendations').send({
      service_type: 'electrical',
      top_k: 3,
    });
    expect(recRes.status).toBe(200);
    expect(recRes.body.data.service_type).toBe('electrical');
    expect(Array.isArray(recRes.body.data.recommendations)).toBe(true);
  });
});
