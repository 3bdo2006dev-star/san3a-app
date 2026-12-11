import Redis from 'ioredis';
import { env } from './env';

export interface RedisStore {
  get(key: string): Promise<string | null>;
  set(key: string, value: string, ttlSeconds?: number): Promise<void>;
  setNX(key: string, value: string, ttlSeconds?: number): Promise<boolean>;
  getDel(key: string): Promise<string | null>;
  del(...keys: string[]): Promise<number>;
  incr(key: string): Promise<number>;
  expire(key: string, ttlSeconds: number): Promise<void>;
  sAdd(key: string, ...members: string[]): Promise<void>;
  sRem(key: string, ...members: string[]): Promise<void>;
  sMembers(key: string): Promise<string[]>;
  sIsMember(key: string, member: string): Promise<boolean>;
  hSet(key: string, data: Record<string, string>): Promise<void>;
  hGetAll(key: string): Promise<Record<string, string>>;
  geoAdd(key: string, lng: number, lat: number, member: string): Promise<void>;
  geoSearchRadius(key: string, lng: number, lat: number, radiusKm: number): Promise<Array<{ member: string; distanceKm: number }>>;
}

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLon = ((lon2 - lon1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((lat1 * Math.PI) / 180) * Math.cos((lat2 * Math.PI) / 180) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export class InMemoryRedisStore implements RedisStore {
  private kv = new Map<string, { value: string; expiresAt: number | null }>();
  private sets = new Map<string, Set<string>>();
  private hashes = new Map<string, Record<string, string>>();
  private geos = new Map<string, Map<string, { lng: number; lat: number }>>();

  private isExpired(entry?: { expiresAt: number | null }): boolean {
    return !!entry && entry.expiresAt !== null && Date.now() > entry.expiresAt;
  }

  async get(key: string): Promise<string | null> {
    const entry = this.kv.get(key);
    if (!entry || this.isExpired(entry)) {
      this.kv.delete(key);
      return null;
    }
    return entry.value;
  }

  async set(key: string, value: string, ttlSeconds?: number): Promise<void> {
    this.kv.set(key, { value, expiresAt: ttlSeconds ? Date.now() + ttlSeconds * 1000 : null });
  }

  async setNX(key: string, value: string, ttlSeconds?: number): Promise<boolean> {
    const existing = await this.get(key);
    if (existing !== null) return false;
    await this.set(key, value, ttlSeconds);
    return true;
  }

  async getDel(key: string): Promise<string | null> {
    const val = await this.get(key);
    this.kv.delete(key);
    return val;
  }

  async del(...keys: string[]): Promise<number> {
    let count = 0;
    for (const k of keys) {
      if (this.kv.delete(k)) count++;
      if (this.sets.delete(k)) count++;
      if (this.hashes.delete(k)) count++;
    }
    return count;
  }

  async incr(key: string): Promise<number> {
    const cur = await this.get(key);
    const next = (cur ? parseInt(cur, 10) : 0) + 1;
    const existing = this.kv.get(key);
    this.kv.set(key, { value: String(next), expiresAt: existing?.expiresAt ?? null });
    return next;
  }

  async expire(key: string, ttlSeconds: number): Promise<void> {
    const entry = this.kv.get(key);
    if (entry) entry.expiresAt = Date.now() + ttlSeconds * 1000;
  }

  async sAdd(key: string, ...members: string[]): Promise<void> {
    if (!this.sets.has(key)) this.sets.set(key, new Set());
    const s = this.sets.get(key)!;
    members.forEach((m) => s.add(m));
  }

  async sRem(key: string, ...members: string[]): Promise<void> {
    const s = this.sets.get(key);
    if (s) members.forEach((m) => s.delete(m));
  }

  async sMembers(key: string): Promise<string[]> {
    return Array.from(this.sets.get(key) ?? []);
  }

  async sIsMember(key: string, member: string): Promise<boolean> {
    return this.sets.get(key)?.has(member) ?? false;
  }

  async hSet(key: string, data: Record<string, string>): Promise<void> {
    const existing = this.hashes.get(key) ?? {};
    this.hashes.set(key, { ...existing, ...data });
  }

  async hGetAll(key: string): Promise<Record<string, string>> {
    return { ...(this.hashes.get(key) ?? {}) };
  }

  async geoAdd(key: string, lng: number, lat: number, member: string): Promise<void> {
    if (!this.geos.has(key)) this.geos.set(key, new Map());
    this.geos.get(key)!.set(member, { lng, lat });
  }

  async geoSearchRadius(
    key: string,
    lng: number,
    lat: number,
    radiusKm: number
  ): Promise<Array<{ member: string; distanceKm: number }>> {
    const map = this.geos.get(key);
    if (!map) return [];
    const results: Array<{ member: string; distanceKm: number }> = [];
    for (const [member, coords] of map.entries()) {
      const d = haversineKm(lat, lng, coords.lat, coords.lng);
      if (d <= radiusKm) results.push({ member, distanceKm: Math.round(d * 10) / 10 });
    }
    return results.sort((a, b) => a.distanceKm - b.distanceKm);
  }
}

class IoRedisStore implements RedisStore {
  constructor(private client: Redis) {}

  async get(key: string): Promise<string | null> {
    return this.client.get(key);
  }

  async set(key: string, value: string, ttlSeconds?: number): Promise<void> {
    if (ttlSeconds) {
      await this.client.set(key, value, 'EX', ttlSeconds);
    } else {
      await this.client.set(key, value);
    }
  }

  async setNX(key: string, value: string, ttlSeconds?: number): Promise<boolean> {
    const res = ttlSeconds
      ? await this.client.set(key, value, 'EX', ttlSeconds, 'NX')
      : await this.client.set(key, value, 'NX');
    return res === 'OK';
  }

  async getDel(key: string): Promise<string | null> {
    const lua = `local v = redis.call('GET', KEYS[1]); if v then redis.call('DEL', KEYS[1]); end; return v;`;
    return (await this.client.eval(lua, 1, key)) as string | null;
  }

  async del(...keys: string[]): Promise<number> {
    if (keys.length === 0) return 0;
    return this.client.del(...keys);
  }

  async incr(key: string): Promise<number> {
    return this.client.incr(key);
  }

  async expire(key: string, ttlSeconds: number): Promise<void> {
    await this.client.expire(key, ttlSeconds);
  }

  async sAdd(key: string, ...members: string[]): Promise<void> {
    if (members.length > 0) await this.client.sadd(key, ...members);
  }

  async sRem(key: string, ...members: string[]): Promise<void> {
    if (members.length > 0) await this.client.srem(key, ...members);
  }

  async sMembers(key: string): Promise<string[]> {
    return this.client.smembers(key);
  }

  async sIsMember(key: string, member: string): Promise<boolean> {
    return (await this.client.sismember(key, member)) === 1;
  }

  async hSet(key: string, data: Record<string, string>): Promise<void> {
    await this.client.hset(key, data);
  }

  async hGetAll(key: string): Promise<Record<string, string>> {
    return this.client.hgetall(key);
  }

  async geoAdd(key: string, lng: number, lat: number, member: string): Promise<void> {
    await this.client.geoadd(key, lng, lat, member);
  }

  async geoSearchRadius(
    key: string,
    lng: number,
    lat: number,
    radiusKm: number
  ): Promise<Array<{ member: string; distanceKm: number }>> {
    const res = (await this.client.call(
      'GEOSEARCH',
      key,
      'FROMLONLAT',
      String(lng),
      String(lat),
      'BYRADIUS',
      String(radiusKm),
      'km',
      'ASC',
      'WITHDIST'
    )) as Array<[string, string]>;
    return res.map(([member, dist]) => ({ member, distanceKm: parseFloat(dist) }));
  }
}

export function createRedisStore(): RedisStore {
  if (env.USE_IN_MEMORY_REDIS || env.NODE_ENV === 'test') {
    return new InMemoryRedisStore();
  }
  const client = new Redis(env.REDIS_URL, { maxRetriesPerRequest: 3 });
  return new IoRedisStore(client);
}

export const redisStore: RedisStore = createRedisStore();
