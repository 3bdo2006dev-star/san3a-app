/**
 * HIRAFY Dataset ETL & Seeder (Node.js using existing backend/node_modules: pg, bcryptjs, dotenv)
 * Strictly conforms to database/schema.sql without modifying schema.sql.
 * Usage: node database/seed_from_dataset.mjs --ratio 0.02
 */
import fs from 'fs';
import path from 'path';
import readline from 'readline';
import { createRequire } from 'module';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT_DIR = path.resolve(__dirname, '..');
const BACKEND_DIR = path.join(ROOT_DIR, 'backend');
const DATASET_DIR = path.join(ROOT_DIR, 'dataset', 'srs dataset');

const require = createRequire(path.join(BACKEND_DIR, 'package.json'));
require('dotenv').config({ path: path.join(BACKEND_DIR, '.env') });
const { Client } = require('pg');
const bcrypt = require('bcryptjs');

const SERVICE_MAP = {
  plumbing: [1, 1, 'Leak & Pipe Repair', 180.0, 60, 'fixed'],
  electrical: [2, 2, 'Electrical Repair', 250.0, 60, 'hourly'],
  carpentry: [3, 4, 'Furniture & Door Carpentry', 200.0, 90, 'hourly'],
  painting: [4, 5, 'Interior Room Painting', 250.0, 240, 'hourly'],
  ac_repair: [5, 6, 'AC Maintenance & Repair', 300.0, 75, 'fixed'],
  cleaning: [6, 7, 'Deep Home Cleaning', 350.0, 180, 'fixed'],
  appliance_repair: [2, 8, 'Appliance Repair', 220.0, 75, 'fixed'],
  it_support: [2, 9, 'Computer & IT Support', 200.0, 60, 'hourly'],
  satellite_installation: [2, 10, 'Satellite & Dish Installation', 180.0, 60, 'fixed'],
  furniture_assembly: [3, 11, 'Furniture Assembly', 220.0, 90, 'fixed'],
  locksmith: [3, 12, 'Locksmith & Keys', 150.0, 45, 'fixed'],
  roof_leak_repair: [1, 13, 'Roof Leak & Insulation', 400.0, 150, 'fixed'],
  pest_control: [6, 14, 'Pest Control', 280.0, 90, 'fixed'],
  furniture_moving: [7, 15, 'Furniture Moving', 600.0, 240, 'fixed'],
  delivery: [7, 16, 'Delivery & Errands', 100.0, 45, 'fixed'],
};

const CATEGORIES = [
  [1, 'Plumbing', 'Pipe leaks, bathroom fixtures, water heaters, and roof leak repair', 'plumbing'],
  [2, 'Electrical', 'Wiring, outlets, appliances, IT support, and satellite setup', 'electrical'],
  [3, 'Carpentry', 'Furniture assembly, door installation, locks, and wood repairs', 'carpentry'],
  [4, 'Painting', 'Interior and exterior wall painting and decorative finishes', 'painting'],
  [5, 'AC Repair', 'AC diagnostics, freon refill, filter cleaning, and installation', 'ac_repair'],
  [6, 'Cleaning', 'Deep home cleaning, sanitization, and pest control', 'cleaning'],
  [7, 'Moving & Delivery', 'Furniture moving and local delivery services', 'delivery'],
];

const TIME_WINDOW = {
  morning: ['09:00:00', '12:00:00'],
  afternoon: ['13:00:00', '16:00:00'],
  evening: ['17:00:00', '20:00:00'],
  night: ['20:30:00', '22:30:00'],
};

function parseCsvLine(line) {
  const out = [];
  let cur = '';
  let inQuotes = false;
  for (let i = 0; i < line.length; i++) {
    const ch = line[i];
    if (ch === '"') {
      inQuotes = !inQuotes;
    } else if (ch === ',' && !inQuotes) {
      out.push(cur);
      cur = '';
    } else {
      cur += ch;
    }
  }
  out.push(cur);
  return out;
}

async function readCsv(filePath, onRow, maxRows = Infinity) {
  const rl = readline.createInterface({
    input: fs.createReadStream(filePath, { encoding: 'utf8' }),
    crlfDelay: Infinity,
  });
  let headers = null;
  let count = 0;
  for await (const rawLine of rl) {
    const line = rawLine.replace(/^\uFEFF/, '');
    if (!line.trim()) continue;
    const cols = parseCsvLine(line);
    if (!headers) {
      headers = cols;
      continue;
    }
    const obj = {};
    for (let i = 0; i < headers.length; i++) {
      obj[headers[i]] = cols[i] ?? '';
    }
    const keepGoing = onRow(obj, count);
    count++;
    if (keepGoing === false || count >= maxRows) {
      rl.close();
      break;
    }
  }
  return count;
}

async function batchInsert(client, sqlPrefix, rows, numCols, sqlSuffix = '', batchSize = 1000) {
  const returned = [];
  for (let i = 0; i < rows.length; i += batchSize) {
    const chunk = rows.slice(i, i + batchSize);
    const values = [];
    const placeholders = chunk.map((row, rIdx) => {
      const base = rIdx * numCols;
      const ph = [];
      for (let c = 0; c < numCols; c++) {
        values.push(row[c]);
        ph.push(`$${base + c + 1}`);
      }
      return `(${ph.join(',')})`;
    });
    const res = await client.query(`${sqlPrefix} ${placeholders.join(',')} ${sqlSuffix}`, values);
    if (res.rows && res.rows.length > 0) returned.push(...res.rows);
  }
  return returned;
}

async function main() {
  const ratioArgIdx = process.argv.indexOf('--ratio');
  const ratio = ratioArgIdx !== -1 ? parseFloat(process.argv[ratioArgIdx + 1]) : 0.02;

  if (!process.env.DATABASE_URL) {
    throw new Error('DATABASE_URL is not set in backend/.env');
  }

  let totalRows = 0;
  let skippedNull = 0;
  const validRows = [];

  await readCsv(path.join(DATASET_DIR, 'service_feedback_dataset_Last.csv'), (row, idx) => {
    totalRows++;
    const tid = (row.technician_id || '').trim();
    const cid = (row.customer_id || '').trim();
    const svc = (row.service_type || '').trim();
    const ratingRaw = (row.final_rating || '').trim();
    if (!tid || !cid || !ratingRaw || !SERVICE_MAP[svc]) {
      skippedNull++;
      return;
    }
    const rating = Math.round(Number(ratingRaw));
    if (!Number.isFinite(rating) || rating < 1 || rating > 5) {
      skippedNull++;
      return;
    }
    validRows.push({
      dsIdx: idx + 1,
      tid: Number(tid),
      cid: Number(cid),
      svc,
      tod: (row.time_of_day || 'morning').trim(),
      rating,
      punctuality: row.punctuality_rating,
      professionalism: row.professionalism_rating,
    });
  });

  const targetCount = Math.floor(validRows.length * ratio);
  const step = Math.max(1, Math.floor(validRows.length / Math.max(1, targetCount)));
  const sampled = [];
  for (let i = 0; i < validRows.length && sampled.length < targetCount; i += step) {
    sampled.push(validRows[i]);
  }

  const techIds = [...new Set(sampled.map((x) => x.tid))].sort((a, b) => a - b);
  const custIds = [...new Set(sampled.map((x) => x.cid))].sort((a, b) => a - b);

  const techTable = new Map();
  await readCsv(path.join(DATASET_DIR, 'models', 'tech_table.csv'), (row) => {
    techTable.set(Number(row.technician_id), row);
  });

  const names = [];
  await readCsv(
    path.join(DATASET_DIR, 'egyptian_male_names_300k.csv'),
    (row) => {
      const fn = (row.First_Name || '').trim().slice(0, 100);
      const ln = (row.Family_Name || '').trim().slice(0, 100);
      if (fn && ln) names.push([fn, ln]);
      return names.length < custIds.length + 10;
    }
  );

  const areas = [];
  await readCsv(
    path.join(DATASET_DIR, 'egypt_areas_300k.csv'),
    (row) => {
      const gov = (row.governorate || '').trim();
      const city = (row.city || '').trim();
      const area = (row.area || '').trim();
      const areaName = (row.area_name || '').trim();
      if (gov && city) {
        areas.push([gov, city.slice(0, 100), area ? area.slice(0, 100) : null, areaName || `${gov} - ${city}`]);
      }
      return areas.length < custIds.length + techIds.length + 10;
    }
  );

  const demoHash = await bcrypt.hash('HirafyDemo123!', 10);
  const client = new Client({ connectionString: process.env.DATABASE_URL });
  await client.connect();

  try {
    await client.query('BEGIN');

    // 1. Categories & Services
    await batchInsert(
      client,
      'INSERT INTO service_categories (sc_id, sc_name, sc_description, sc_icon, sc_is_active) VALUES',
      CATEGORIES.map((c) => [c[0], c[1], c[2], c[3], true]),
      5,
      'ON CONFLICT (sc_id) DO NOTHING'
    );
    await client.query("SELECT setval(pg_get_serial_sequence('service_categories','sc_id'), (SELECT MAX(sc_id) FROM service_categories))");

    const svcRows = Object.values(SERVICE_MAP).map((v) => [
      v[1],
      v[0],
      v[2],
      `${v[2]} home service`,
      v[3],
      v[4],
      v[5],
      true,
    ]);
    await batchInsert(
      client,
      'INSERT INTO services (se_id, sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active) VALUES',
      svcRows,
      8,
      'ON CONFLICT (se_id) DO NOTHING'
    );
    await client.query("SELECT setval(pg_get_serial_sequence('services','se_id'), (SELECT MAX(se_id) FROM services))");

    // 2. Demo & Dataset Users
    const userRows = [
      ['Admin', 'Hirafy', '+201099990000', 'admin@demo.hirafy.local', demoHash, 'admin', 'active'],
      ['Youssef', 'Mahmoud', '+201099990001', 'customer@demo.hirafy.local', demoHash, 'customer', 'active'],
      ['Fares', 'Ayman', '+201099990002', 'provider@demo.hirafy.local', demoHash, 'provider', 'active'],
    ];
    custIds.forEach((cid, idx) => {
      const [fn, ln] = names[idx % names.length];
      userRows.push([fn, ln, `+2011${String(cid).padStart(8, '0')}`.slice(0, 20), `cust_${cid}@demo.hirafy.local`, demoHash, 'customer', 'active']);
    });
    techIds.forEach((tid) => {
      const t = techTable.get(tid) || {};
      const parts = (t.technician_name || `Tech ${tid}`).trim().split(/\s+/);
      const fn = parts[0].slice(0, 100);
      const ln = (parts.slice(1).join(' ') || 'Craftsman').slice(0, 100);
      userRows.push([fn, ln, `+2012${String(tid).padStart(8, '0')}`.slice(0, 20), `tech_${tid}@demo.hirafy.local`, demoHash, 'provider', 'active']);
    });

    await batchInsert(
      client,
      'INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status) VALUES',
      userRows,
      7,
      'ON CONFLICT (u_email) DO NOTHING'
    );

    const uRes = await client.query("SELECT u_id, u_email FROM users WHERE u_email LIKE '%@demo.hirafy.local'");
    const emailToUid = new Map(uRes.rows.map((r) => [r.u_email, Number(r.u_id)]));

    // 3. Service Providers
    const spRows = [];
    for (const tid of techIds) {
      const uid = emailToUid.get(`tech_${tid}@demo.hirafy.local`);
      const t = techTable.get(tid) || {};
      const avgR = Math.min(5.0, Math.max(0.0, Number(Number(t.avg_rating || 4.5).toFixed(2))));
      const nJobs = Math.max(0, Math.round(Number(t.n_jobs || 0)));
      spRows.push([uid, `Verified ${t.service_type || 'home'} specialist`, Math.max(1, Math.floor(nJobs / 5)), 'available', avgR, nJobs, true, 'approved']);
    }
    const demoProvUid = emailToUid.get('provider@demo.hirafy.local');
    spRows.push([demoProvUid, 'Demo verified electrician', 5, 'available', 4.9, 12, true, 'approved']);

    await batchInsert(
      client,
      'INSERT INTO service_provider (u_id, sr_bio, sr_years_of_ex, sr_availability_st, sr_avg_rating, sr_total_com_jobs, sr_is_online, sr_verification_status) VALUES',
      spRows,
      8,
      'ON CONFLICT (u_id) DO NOTHING'
    );

    const spRes = await client.query('SELECT sr_id, u_id FROM service_provider');
    const uidToSrid = new Map(spRes.rows.map((r) => [Number(r.u_id), Number(r.sr_id)]));

    // 4. Provider Services
    const psRows = [];
    for (const tid of techIds) {
      const uid = emailToUid.get(`tech_${tid}@demo.hirafy.local`);
      const srid = uidToSrid.get(uid);
      const t = techTable.get(tid) || {};
      const svcCfg = SERVICE_MAP[t.service_type] || SERVICE_MAP.plumbing;
      const avgP = Math.max(50, Number(Number(t.avg_price || svcCfg[3]).toFixed(2)));
      psRows.push([srid, svcCfg[1], 3, Number((avgP * 0.85).toFixed(2)), Number((avgP * 1.15).toFixed(2)), true]);
    }
    psRows.push([uidToSrid.get(demoProvUid), 2, 5, 150.0, 300.0, true]);
    await batchInsert(
      client,
      'INSERT INTO provider_services (sr_id, se_id, prs_ex_years, prs_price_from, prs_price_to, prs_is_active) VALUES',
      psRows,
      6,
      'ON CONFLICT (sr_id, se_id) DO NOTHING'
    );

    // 5. Addresses (idempotent check: only insert Home address if user has none)
    const existingAddrRes = await client.query('SELECT DISTINCT u_id FROM addresses');
    const usersWithAddr = new Set(existingAddrRes.rows.map((r) => Number(r.u_id)));
    const allCustUids = [
      emailToUid.get('customer@demo.hirafy.local'),
      ...custIds.map((cid) => emailToUid.get(`cust_${cid}@demo.hirafy.local`)),
    ];
    const addrRows = [];
    allCustUids.forEach((uid, idx) => {
      if (!usersWithAddr.has(uid)) {
        const [, city, area, areaName] = areas[idx % areas.length];
        addrRows.push([uid, 'Home', areaName, city, area]);
      }
    });
    if (addrRows.length > 0) {
      await batchInsert(client, 'INSERT INTO addresses (u_id, ad_label, ad_address_line, ad_city, ad_area) VALUES', addrRows, 5);
    }

    const addrLookup = await client.query('SELECT MIN(ad_id) AS ad_id, u_id FROM addresses GROUP BY u_id');
    const uidToAdid = new Map(addrLookup.rows.map((r) => [Number(r.u_id), Number(r.ad_id)]));

    // 6. Service Requests -> Bookings -> Status History -> Reviews (Idempotent via [DS#<dsIdx>] tag check)
    const existingReqRes = await client.query("SELECT seq_description FROM service_requests WHERE seq_description LIKE '[DS#%'");
    const existingTags = new Set(existingReqRes.rows.map((r) => r.seq_description.split(']')[0] + ']'));

    const baseDate = new Date(Date.UTC(2026, 9, 1));
    const reqRows = [];
    const reqMeta = [];

    sampled.forEach((item, idx) => {
      const tag = `[DS#${item.dsIdx}]`;
      if (existingTags.has(tag)) return;
      const custUid = emailToUid.get(`cust_${item.cid}@demo.hirafy.local`);
      const provUid = emailToUid.get(`tech_${item.tid}@demo.hirafy.local`);
      const provSrid = uidToSrid.get(provUid);
      const svcCfg = SERVICE_MAP[item.svc];
      const seId = svcCfg[1];
      const adId = uidToAdid.get(custUid);
      const [tFrom, tTo] = TIME_WINDOW[item.tod] || TIME_WINDOW.morning;
      const dt = new Date(baseDate.getTime() + (idx % 60) * 86400000);
      const schedDate = dt.toISOString().slice(0, 10);
      const avgP = Math.max(50, Number(Number((techTable.get(item.tid) || {}).avg_price || svcCfg[3]).toFixed(2)));

      reqRows.push([custUid, seId, adId, `${tag} ${item.svc.replace(/_/g, ' ')} service request`, schedDate, tFrom, tTo, avgP, avgP, 'completed']);
      reqMeta.push({ custUid, provSrid, seId, adId, schedDate, rating: item.rating, pRating: item.punctuality, profRating: item.professionalism });
    });

    if (reqRows.length > 0) {
      const insertedSeq = await batchInsert(
        client,
        'INSERT INTO service_requests (u_id, se_id, ad_id, seq_description, seq_scheduled_date, seq_time_from, seq_time_to, seq_budget_min, seq_budget_max, seq_status) VALUES',
        reqRows,
        10,
        'RETURNING seq_id'
      );

      const boRows = insertedSeq.map((r, i) => {
        const m = reqMeta[i];
        return [Number(r.seq_id), m.seId, m.custUid, m.provSrid, m.adId, `${m.schedDate}T09:00:00Z`, 'completed'];
      });
      const insertedBo = await batchInsert(
        client,
        'INSERT INTO booking (seq_id, se_id, u_id, sr_id, ad_id, bo_scheduled_at, bo_status) VALUES',
        boRows,
        7,
        'RETURNING bo_id'
      );

      const histRows = [];
      const revRows = [];
      insertedBo.forEach((r, i) => {
        const boId = Number(r.bo_id);
        const m = reqMeta[i];
        histRows.push([boId, 'completed', m.custUid, 'Imported historical completed service']);
        revRows.push([boId, m.custUid, m.provSrid, m.rating, `Punctuality: ${m.pRating}, Professionalism: ${m.profRating}`]);
      });

      await batchInsert(client, 'INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason) VALUES', histRows, 4);
      await batchInsert(
        client,
        'INSERT INTO reviews (bo_id, u_id, sr_id, rev_rating, rev_comment) VALUES',
        revRows,
        5,
        'ON CONFLICT (bo_id) DO NOTHING'
      );
    }

    await client.query('COMMIT');
    console.log(
      JSON.stringify({
        status: 'SUCCESS',
        ratio,
        total_csv_rows: totalRows,
        skipped_invalid: skippedNull,
        sampled_rows: sampled.length,
        newly_inserted_bookings: reqRows.length,
        unique_technicians: techIds.length,
        unique_customers: custIds.length,
      })
    );
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('SEED_FAILED:', err.message);
    process.exitCode = 1;
  } finally {
    await client.end();
  }
}

main();
