import { Pool, PoolClient, QueryResult, QueryResultRow, types } from 'pg';
import { env } from './env';
import { logger } from './logger';

// Parse PostgreSQL INT8/BIGINT (20) and NUMERIC/DECIMAL (1700) as JS numbers
// so JSON responses emit numbers rather than strings for IDs, counts, and ratings.
types.setTypeParser(20, (val: string) => parseInt(val, 10));
types.setTypeParser(1700, (val: string) => parseFloat(val));

export interface DbClient {
  query<T extends QueryResultRow = any>(text: string, params?: any[]): Promise<QueryResult<T>>;
}

const needsSsl =
  env.DATABASE_URL.includes('sslmode=require') ||
  (!env.DATABASE_URL.includes('localhost') && !env.DATABASE_URL.includes('127.0.0.1'));

export const pool = new Pool({
  connectionString: env.DATABASE_URL,
  ssl: needsSsl ? { rejectUnauthorized: false } : false,
  max: process.env.VERCEL ? 5 : 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 15000,
});

pool.on('error', (err) => {
  logger.error({ err }, 'Unexpected PostgreSQL pool error');
});

export async function withTransaction<T>(
  fn: (client: DbClient) => Promise<T>,
  customPool?: { connect: () => Promise<PoolClient> }
): Promise<T> {
  const client = await (customPool || pool).connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
