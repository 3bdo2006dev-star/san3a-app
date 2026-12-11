import { DbClient } from '../../config/database';
import { env } from '../../config/env';
import { logger } from '../../config/logger';
import { RedisStore } from '../../config/redis';

export const COMMISSION_RATE = 0.15;

export interface AiServiceSpec {
  serviceType: string;
  scId: number;
  seId: number;
  nameEn: string;
  nameAr: string;
  hourlyRateEgp: number;
  defaultHours: number;
  provisional: boolean;
}

export const AI_SERVICE_CATALOG: AiServiceSpec[] = [
  { serviceType: 'plumbing', scId: 1, seId: 1, nameEn: 'Plumbing', nameAr: 'سباكة', hourlyRateEgp: 160.0, defaultHours: 1.75, provisional: false },
  { serviceType: 'electrical', scId: 2, seId: 3, nameEn: 'Electrical', nameAr: 'كهرباء', hourlyRateEgp: 160.0, defaultHours: 1.6, provisional: false },
  { serviceType: 'carpentry', scId: 3, seId: 4, nameEn: 'Carpentry', nameAr: 'نجارة', hourlyRateEgp: 158.33, defaultHours: 2.4, provisional: false },
  { serviceType: 'painting', scId: 4, seId: 5, nameEn: 'Painting', nameAr: 'نقاشة ودهانات', hourlyRateEgp: 65.63, defaultHours: 4.2, provisional: false },
  { serviceType: 'ac_repair', scId: 5, seId: 6, nameEn: 'AC Repair', nameAr: 'صيانة وتصليح تكييفات', hourlyRateEgp: 141.67, defaultHours: 1.8, provisional: false },
  { serviceType: 'cleaning', scId: 6, seId: 7, nameEn: 'Cleaning', nameAr: 'تنظيف', hourlyRateEgp: 81.25, defaultHours: 3.0, provisional: false },
  { serviceType: 'appliance_repair', scId: 5, seId: 8, nameEn: 'Appliance Repair', nameAr: 'تصليح أجهزة منزلية', hourlyRateEgp: 91.67, defaultHours: 1.9, provisional: false },
  { serviceType: 'delivery', scId: 6, seId: 9, nameEn: 'Delivery', nameAr: 'توصيل وطلبات', hourlyRateEgp: 35.0, defaultHours: 1.2, provisional: false },
  { serviceType: 'furniture_assembly', scId: 3, seId: 10, nameEn: 'Furniture Assembly', nameAr: 'فك وتركيب عفش', hourlyRateEgp: 140.0, defaultHours: 2.3, provisional: false },
  { serviceType: 'furniture_moving', scId: 6, seId: 11, nameEn: 'Furniture Moving', nameAr: 'نقل عفش', hourlyRateEgp: 187.5, defaultHours: 3.5, provisional: false },
  { serviceType: 'it_support', scId: 2, seId: 12, nameEn: 'IT Support', nameAr: 'كمبيوتر ودعم فني', hourlyRateEgp: 120.0, defaultHours: 1.5, provisional: true },
  { serviceType: 'locksmith', scId: 3, seId: 13, nameEn: 'Locksmith', nameAr: 'مفاتيح وكوالين', hourlyRateEgp: 200.0, defaultHours: 1.0, provisional: false },
  { serviceType: 'pest_control', scId: 6, seId: 14, nameEn: 'Pest Control', nameAr: 'مكافحة حشرات', hourlyRateEgp: 191.67, defaultHours: 1.8, provisional: false },
  { serviceType: 'roof_leak_repair', scId: 1, seId: 15, nameEn: 'Roof Leak Repair', nameAr: 'عزل وتسريب أسطح', hourlyRateEgp: 143.75, defaultHours: 3.2, provisional: false },
  { serviceType: 'satellite_installation', scId: 2, seId: 16, nameEn: 'Satellite Installation', nameAr: 'تركيب دش وستالايت', hourlyRateEgp: 150.0, defaultHours: 1.5, provisional: false },
];

const BY_TYPE = new Map(AI_SERVICE_CATALOG.map((s) => [s.serviceType, s]));
const BY_SE_ID = new Map(AI_SERVICE_CATALOG.map((s) => [s.seId, s]));

// Seed SQL puts se_id=2 as Electrical Repair under sc_id=2 (Electrical).
const SE_ID_ALIASES: Record<number, string> = {
  2: 'electrical',
};

const NAME_PATTERNS: Array<[RegExp, string]> = [
  [/plumb|pipe|leak|faucet|سباك|مواسير|تسريب/i, 'plumbing'],
  [/electr|wire|socket|switch|كهرب|سلك|فيشة/i, 'electrical'],
  [/carpent|wood|door|cabinet|نجار|خشب/i, 'carpentry'],
  [/paint|wall|نقاش|دهان/i, 'painting'],
  [/ac|air condition|hvac|freon|تكييف|مكيف/i, 'ac_repair'],
  [/clean|تنظيف|نظافة/i, 'cleaning'],
  [/appliance|fridge|washer|oven|أجهزة|غسالة|تلاجة/i, 'appliance_repair'],
  [/lock|key|كالون|مفاتيح/i, 'locksmith'],
  [/pest|حشرات/i, 'pest_control'],
  [/roof|سطح|عزل/i, 'roof_leak_repair'],
  [/satellite|dish|دش|ستالايت/i, 'satellite_installation'],
  [/assembl|فك وتركيب/i, 'furniture_assembly'],
  [/mov|نقل عفش/i, 'furniture_moving'],
  [/it|computer|laptop|كمبيوتر|دعم فني/i, 'it_support'],
  [/deliver|توصيل/i, 'delivery'],
];

const DIAGNOSIS_RULES: Array<{
  serviceType: string;
  keywords: string[];
  adviceEn: string;
  adviceAr: string;
}> = [
  {
    serviceType: 'plumbing',
    keywords: [
      'leak', 'pipe', 'faucet', 'tap', 'sink', 'toilet', 'drain', 'clog', 'water', 'shower', 'heater', 'valve',
      'سباك', 'سباكة', 'ماسورة', 'مواسير', 'حنفية', 'خلاط', 'حوض', 'تسريب', 'تسرب', 'مياه', 'مية', 'سيفون', 'بلاعة', 'مجاري', 'صرف', 'سخان', 'حمام', 'محبس',
    ],
    adviceEn: 'Turn off the nearby shut-off valve before the plumber arrives to avoid water damage.',
    adviceAr: 'اقفل محبس المياه الرئيسي أو الفرعي لحين وصول السباك لتجنب زيادة التسريب.',
  },
  {
    serviceType: 'electrical',
    keywords: [
      'electric', 'wire', 'socket', 'outlet', 'switch', 'breaker', 'short', 'spark', 'light', 'lamp', 'power', 'voltage',
      'كهربا', 'كهربائي', 'سلك', 'اسلاك', 'فيشة', 'بريزة', 'مفتاح', 'قفلة', 'شورت', 'شرارة', 'لمبة', 'نجفة', 'إضاءة', 'اضاءة', 'قاطع', 'أوتوماتيك', 'كهرباء',
    ],
    adviceEn: 'Keep the circuit breaker switched off if you smell burning or see sparks.',
    adviceAr: 'افصل مفتاح الأوتوماتيك من اللوحة فوراً إذا كان هناك شرارة أو رائحة شياط.',
  },
  {
    serviceType: 'ac_repair',
    keywords: [
      'ac', 'air condition', 'cooling', 'freon', 'compressor', 'split', 'thermostat',
      'تكييف', 'مكيف', 'تكييفات', 'فريون', 'كمبريسور', 'تبريد', 'سبليت', 'تنقيط', 'مش بيسقع',
    ],
    adviceEn: 'Turn off the AC unit until a technician checks refrigerant pressure and filters.',
    adviceAr: 'افصل التكييف عن الكهرباء حتى يتم فحص الفريون ونظافة الفلاتر والوحدة الخارجية.',
  },
  {
    serviceType: 'carpentry',
    keywords: [
      'wood', 'door', 'hinge', 'cabinet', 'cupboard', 'wardrobe', 'shelf', 'table', 'bed', 'drawer',
      'نجار', 'نجارة', 'خشب', 'باب', 'شباك', 'دولاب', 'مفصلة', 'درج', 'سرير', 'تربيزة', 'كرسي',
    ],
    adviceEn: 'Clear items away from the damaged door or cabinet so repairs can start quickly.',
    adviceAr: 'افضي المكان حوالين الباب أو الدولاب لتسهيل الفك والتركيب بسرعة.',
  },
  {
    serviceType: 'painting',
    keywords: [
      'paint', 'wall', 'ceiling', 'crack', 'putty', 'humidity',
      'نقاش', 'نقاشة', 'دهان', 'دهانات', 'حيطة', 'حائط', 'سقف', 'معجون', 'رطوبة', 'تقشير', 'بوية',
    ],
    adviceEn: 'Move fragile furniture away from walls before painting starts.',
    adviceAr: 'ابعد الأثاث القريب من الحائط لتجهيز السطح للمعجون والدهان.',
  },
  {
    serviceType: 'cleaning',
    keywords: [
      'clean', 'sanitize', 'dust', 'carpet', 'sofa', 'stain',
      'تنظيف', 'نظافة', 'تعقيم', 'سجاد', 'انتريه', 'مفروشات', 'بقع', 'غسيل',
    ],
    adviceEn: 'Mention the number of rooms and whether deep stain removal is required.',
    adviceAr: 'وضّح عدد الغرف وهل مطلوب تنظيف عميق أو غسيل سجاد وانتريه.',
  },
  {
    serviceType: 'appliance_repair',
    keywords: [
      'fridge', 'refrigerator', 'washer', 'washing machine', 'oven', 'stove', 'microwave', 'dishwasher',
      'تلاجة', 'ثلاجة', 'غسالة', 'بوتاجاز', 'فرن', 'ميكروويف', 'ديب فريزر', 'أجهزة',
    ],
    adviceEn: 'Note the appliance brand/model and any error code shown on the display.',
    adviceAr: 'سجل ماركة الجهاز أو كود العطل الظاهر لتوفير قطع الغيار المناسبة.',
  },
  {
    serviceType: 'locksmith',
    keywords: ['lock', 'key', 'cylinder', 'كالون', 'كوالين', 'مفتاح', 'مفاتيح', 'قفل', 'مقفول'],
    adviceEn: 'Avoid forcing broken key fragments deeper into the lock cylinder.',
    adviceAr: 'لا تحاول دفع الجزء المكسور داخل الكالون حتى لا يتلف القلب الداخلي.',
  },
  {
    serviceType: 'pest_control',
    keywords: ['pest', 'cockroach', 'ant', 'bedbug', 'mouse', 'حشرات', 'صراصير', 'نمل', 'بق', 'رش', 'مبيد'],
    adviceEn: 'Keep food sealed and clear under-sink cabinets before treatment.',
    adviceAr: 'قم بتغطية الأطعمة وتفريغ خزانات المطبخ السفلية قبل عملية الرش.',
  },
  {
    serviceType: 'roof_leak_repair',
    keywords: ['roof', 'insulation', 'waterproof', 'سطح', 'أسطح', 'عزل', 'مطر'],
    adviceEn: 'Take photos of damp spots on the roof or top ceiling for accurate inspection.',
    adviceAr: 'صوّر أماكن الرطوبة في السطح لتحديد نوع العزل المطلوب.',
  },
  {
    serviceType: 'satellite_installation',
    keywords: ['dish', 'satellite', 'receiver', 'دش', 'ستالايت', 'رسيفر', 'طبق', 'اشارة'],
    adviceEn: 'Ensure roof/balcony access is available for dish alignment.',
    adviceAr: 'تأكد من إمكانية الوصول للسطح أو البلكونة لضبط اتجاه الطبق.',
  },
];

export interface AiQuoteResult {
  service_type: string;
  se_id: number;
  sc_id: number;
  service_name_en: string;
  service_name_ar: string;
  predicted_hours: number;
  hours_low: number;
  hours_high: number;
  hourly_rate_egp: number;
  labor_egp: number;
  commission_egp: number;
  commission_rate: number;
  total_egp: number;
  total_low_egp: number;
  total_high_egp: number;
  provisional: boolean;
  pricing_type: 'fixed' | 'hourly';
  pricing_source: string;
  model_version: string;
  source: 'python_ai' | 'ts_fallback';
}

export interface DbProviderCandidate {
  sr_id: number;
  u_id: number;
  technician_id: string;
  technician_name: string;
  avatar_url: string | null;
  is_online: boolean;
  service_type: string;
  se_id: number;
  sc_id: number;
  governorate: string;
  city: string;
  area: string;
  n_jobs: number;
  avg_rating: number;
  bayes_rating: number;
  avg_price: number;
  price_from: number;
  price_to: number;
  avg_response: number;
}

export interface AiRecommendedTech {
  sr_id: number | null;
  u_id: number | null;
  technician_id: string;
  technician_name: string;
  avatar_url: string | null;
  is_online: boolean;
  service_type: string;
  governorate: string | null;
  city: string | null;
  area: string | null;
  n_jobs: number;
  avg_rating: number;
  avg_price: number;
  price_from: number | null;
  price_to: number | null;
  avg_response: number;
  score: number;
  loc_tier: number;
}

export interface AiDiagnosisResult {
  diagnosis: {
    service_type: string;
    se_id: number;
    sc_id: number;
    service_name_en: string;
    service_name_ar: string;
    confidence: number;
    urgency: 'high' | 'normal';
    complexity_factor: number;
    matched_keywords: string[];
    advice_en: string;
    advice_ar: string;
  };
  quote: AiQuoteResult;
  recommendations: AiRecommendedTech[];
  source: 'python_ai' | 'ts_fallback';
}

export function resolveServiceSpec(input: {
  service_type?: string | null;
  se_id?: number | null;
  sc_id?: number | null;
  service_name?: string | null;
}): AiServiceSpec {
  if (input.service_type) {
    const key = input.service_type.trim().toLowerCase();
    const hit = BY_TYPE.get(key);
    if (hit) return hit;
  }
  if (input.se_id) {
    const mappedAlias = SE_ID_ALIASES[input.se_id];
    if (mappedAlias && BY_TYPE.has(mappedAlias)) return BY_TYPE.get(mappedAlias)!;
    const hit = BY_SE_ID.get(input.se_id);
    if (hit) return hit;
  }
  if (input.service_name) {
    for (const [pattern, slug] of NAME_PATTERNS) {
      if (pattern.test(input.service_name)) {
        const hit = BY_TYPE.get(slug);
        if (hit) return hit;
      }
    }
  }
  if (input.sc_id) {
    const byCat = AI_SERVICE_CATALOG.find((s) => s.scId === input.sc_id);
    if (byCat) return byCat;
  }
  return BY_TYPE.get('electrical')!;
}

async function callPythonAi<T>(path: string, method: 'GET' | 'POST', body?: unknown): Promise<T | null> {
  try {
    const res = await fetch(`${env.AI_SERVICE_URL.replace(/\/$/, '')}${path}`, {
      method,
      headers: {
        'Content-Type': 'application/json',
        'X-Internal-API-Key': env.AI_INTERNAL_API_KEY,
      },
      body: body !== undefined ? JSON.stringify(body) : undefined,
      signal: AbortSignal.timeout(3000),
    });
    if (!res.ok) {
      logger.warn(`Python AI ${path} returned HTTP ${res.status}`);
      return null;
    }
    return (await res.json()) as T;
  } catch (err) {
    logger.debug(
      { error: (err as Error).message },
      `Python AI unreachable on ${path}; using TypeScript fallback`
    );
    return null;
  }
}

export function buildFallbackQuote(
  spec: AiServiceSpec,
  options: {
    day_of_week?: string;
    time_of_day?: string;
    weather_condition?: string;
    pricing_type?: 'fixed' | 'hourly';
    complexity_factor?: number;
  } = {}
): AiQuoteResult {
  const factor = Math.max(0.5, Math.min(3.0, options.complexity_factor ?? 1.0));
  let hours = spec.defaultHours * factor;
  if (options.time_of_day && /night|late/i.test(options.time_of_day)) hours *= 1.1;
  if (options.weather_condition && /rain|storm|hot/i.test(options.weather_condition)) hours *= 1.05;
  hours = Math.round(Math.max(1.0, hours) * 100) / 100;

  const labor = Math.round(spec.hourlyRateEgp * hours * 100) / 100;
  const commission = Math.round(labor * COMMISSION_RATE * 100) / 100;
  const total = Math.round((labor + commission) * 100) / 100;

  return {
    service_type: spec.serviceType,
    se_id: spec.seId,
    sc_id: spec.scId,
    service_name_en: spec.nameEn,
    service_name_ar: spec.nameAr,
    predicted_hours: hours,
    hours_low: Math.round(Math.max(1.0, hours * 0.78) * 100) / 100,
    hours_high: Math.round(hours * 1.28 * 100) / 100,
    hourly_rate_egp: spec.hourlyRateEgp,
    labor_egp: labor,
    commission_egp: commission,
    commission_rate: COMMISSION_RATE,
    total_egp: total,
    total_low_egp: Math.round(Math.max(60, total * 0.82) * 100) / 100,
    total_high_egp: Math.round(total * 1.24 * 100) / 100,
    provisional: spec.provisional,
    pricing_type: options.pricing_type ?? 'fixed',
    pricing_source: 'ts_pricing_fallback',
    model_version: 'ts_heuristic_v1',
    source: 'ts_fallback',
  };
}

export async function fetchDbCandidates(
  db: DbClient,
  redis: RedisStore,
  spec: AiServiceSpec
): Promise<DbProviderCandidate[]> {
  try {
    const { rows } = await db.query<{
      sr_id: number;
      u_id: number;
      full_name: string;
      u_profile_image: string | null;
      sr_is_online: boolean;
      sr_avg_rating: string | number;
      sr_total_com_jobs: number;
      se_id: number;
      sc_id: number;
      prs_price_from: string | number;
      prs_price_to: string | number;
    }>(
      `SELECT DISTINCT ON (sp.sr_id)
         sp.sr_id,
         u.u_id,
         (u.u_f_name || ' ' || u.u_l_name) AS full_name,
         u.u_profile_image,
         sp.sr_is_online,
         sp.sr_avg_rating,
         sp.sr_total_com_jobs,
         ps.se_id,
         s.sc_id,
         ps.prs_price_from,
         ps.prs_price_to
       FROM service_provider sp
       JOIN users u ON u.u_id = sp.u_id
       JOIN provider_services ps ON ps.sr_id = sp.sr_id AND ps.prs_is_active = TRUE
       JOIN services s ON s.se_id = ps.se_id
       WHERE u.u_status = 'active'
         AND sp.sr_verification_status IN ('approved', 'verified')
         AND (ps.se_id = $1 OR s.sc_id = $2)
       ORDER BY sp.sr_id, (ps.se_id = $1) DESC, sp.sr_avg_rating DESC
       LIMIT 60`,
      [spec.seId, spec.scId]
    );

    const enriched: DbProviderCandidate[] = [];
    for (const r of rows) {
      let city = '';
      let area = '';
      try {
        const wa = await redis.hGetAll(`provider:work_area:${r.sr_id}`);
        city = wa.city || '';
        area = wa.area || '';
      } catch {
        // Non-fatal if Redis doesn't have work area hash yet
      }
      const pFrom = Number(r.prs_price_from || 200);
      const pTo = Number(r.prs_price_to || pFrom * 1.4);
      const avgPrice = Math.round(((pFrom + pTo) / 2) * 100) / 100;
      const rating = Number(r.sr_avg_rating || 4.5);
      const jobs = Number(r.sr_total_com_jobs || 0);
      const bayes = Math.round((((jobs * rating + 5 * 4.4) / (jobs + 5)) * 1000)) / 1000;

      enriched.push({
        sr_id: Number(r.sr_id),
        u_id: Number(r.u_id),
        technician_id: String(r.sr_id),
        technician_name: r.full_name,
        avatar_url: r.u_profile_image,
        is_online: Boolean(r.sr_is_online),
        service_type: spec.serviceType,
        se_id: Number(r.se_id),
        sc_id: Number(r.sc_id),
        governorate: area || 'Beheira',
        city: city || '',
        area: area || '',
        n_jobs: jobs,
        avg_rating: rating,
        bayes_rating: bayes,
        avg_price: avgPrice,
        price_from: pFrom,
        price_to: pTo,
        avg_response: r.sr_is_online ? 10 : 22,
      });
    }
    return enriched;
  } catch (err) {
    logger.warn(
      { error: (err as Error).message },
      'Failed fetching DB technician candidates for AI recommender'
    );
    return [];
  }
}

function rankCandidatesFallback(
  candidates: DbProviderCandidate[],
  options: { governorate?: string | null; city?: string | null; area?: string | null; predictedPrice: number; topK: number }
): AiRecommendedTech[] {
  if (candidates.length === 0) return [];
  const gov = options.governorate?.trim().toLowerCase() || '';
  const city = options.city?.trim().toLowerCase() || '';
  const area = options.area?.trim().toLowerCase() || '';
  const maxResp = Math.max(...candidates.map((c) => c.avg_response));
  const minResp = Math.min(...candidates.map((c) => c.avg_response));

  const scored = candidates.map((c) => {
    const inGov = gov && c.governorate.toLowerCase() === gov;
    const inCity = city && c.city.toLowerCase() === city;
    const inArea = area && c.area.toLowerCase() === area;
    const locTier = inArea ? 3 : inCity ? 2 : inGov ? 1 : 0;

    const sRating = Math.max(0, Math.min(1, (c.bayes_rating - 1) / 4));
    const sLoc = gov ? ({ 3: 1.0, 2: 0.7, 1: 0.3, 0: 0.0 }[locTier] ?? 0) : 0.5;
    const sPrice =
      options.predictedPrice > 0
        ? 1 - Math.min(Math.abs(c.avg_price - options.predictedPrice) / options.predictedPrice, 1)
        : 0.5;
    const sSpeed = 1 - (c.avg_response - minResp) / (maxResp - minResp + 1e-9);
    const score = Math.round((0.4 * sRating + 0.25 * sLoc + 0.2 * sPrice + 0.15 * sSpeed) * 100) / 100;

    return {
      sr_id: c.sr_id,
      u_id: c.u_id,
      technician_id: c.technician_id,
      technician_name: c.technician_name,
      avatar_url: c.avatar_url,
      is_online: c.is_online,
      service_type: c.service_type,
      governorate: c.governorate || null,
      city: c.city || null,
      area: c.area || null,
      n_jobs: c.n_jobs,
      avg_rating: Math.round(c.avg_rating * 100) / 100,
      avg_price: c.avg_price,
      price_from: c.price_from,
      price_to: c.price_to,
      avg_response: c.avg_response,
      score,
      loc_tier: locTier,
    };
  });

  scored.sort((a, b) => (b.loc_tier !== a.loc_tier ? b.loc_tier - a.loc_tier : b.score - a.score));
  return scored.slice(0, options.topK);
}

function diagnoseFallback(problemText: string): {
  spec: AiServiceSpec;
  confidence: number;
  urgency: 'high' | 'normal';
  complexityFactor: number;
  matchedKeywords: string[];
  adviceEn: string;
  adviceAr: string;
} {
  const lower = problemText.toLowerCase();
  let bestRule = DIAGNOSIS_RULES[1]; // electrical default
  let bestScore = 0;
  let totalScore = 0;
  let bestMatches: string[] = [];

  for (const rule of DIAGNOSIS_RULES) {
    const matches = rule.keywords.filter((kw) => lower.includes(kw));
    const score = matches.reduce((sum, kw) => sum + (kw.length > 5 ? 2 : 1), 0);
    totalScore += score;
    if (score > bestScore) {
      bestScore = score;
      bestRule = rule;
      bestMatches = matches.slice(0, 5);
    }
  }

  const urgentWords = ['urgent', 'emergency', 'fire', 'flood', 'spark', 'طوارئ', 'فورا', 'فوراً', 'بسرعة', 'شرارة', 'ماس'];
  const isUrgent = urgentWords.some((u) => lower.includes(u));
  const confidence =
    bestScore === 0
      ? 0.45
      : Math.round(Math.min(0.97, Math.max(0.55, (bestScore / Math.max(totalScore, 1)) * 0.75 + Math.min(bestScore, 4) * 0.08)) * 100) / 100;

  return {
    spec: resolveServiceSpec({ service_type: bestRule.serviceType }),
    confidence,
    urgency: isUrgent ? 'high' : 'normal',
    complexityFactor: isUrgent || lower.length > 140 ? 1.25 : 1.0,
    matchedKeywords: bestMatches,
    adviceEn: bestRule.adviceEn,
    adviceAr: bestRule.adviceAr,
  };
}

function mergePythonRecommendations(
  pyRecs: Array<Record<string, unknown>>,
  candidates: DbProviderCandidate[],
  serviceType: string
): AiRecommendedTech[] {
  const byId = new Map(candidates.map((c) => [c.technician_id, c]));
  return pyRecs.map((row) => {
    const tid = String(row.technician_id ?? '');
    const dbMatch = byId.get(tid);
    return {
      sr_id: dbMatch ? dbMatch.sr_id : Number.isFinite(Number(tid)) ? Number(tid) : null,
      u_id: dbMatch ? dbMatch.u_id : null,
      technician_id: tid,
      technician_name: String(row.technician_name ?? dbMatch?.technician_name ?? 'Technician'),
      avatar_url: dbMatch?.avatar_url ?? null,
      is_online: dbMatch?.is_online ?? false,
      service_type: serviceType,
      governorate: (row.governorate as string | null) ?? dbMatch?.governorate ?? null,
      city: (row.city as string | null) ?? dbMatch?.city ?? null,
      area: (row.area as string | null) ?? dbMatch?.area ?? null,
      n_jobs: Number(row.n_jobs ?? dbMatch?.n_jobs ?? 0),
      avg_rating: Number(row.avg_rating ?? dbMatch?.avg_rating ?? 4.5),
      avg_price: Number(row.avg_price ?? dbMatch?.avg_price ?? 250),
      price_from: dbMatch?.price_from ?? null,
      price_to: dbMatch?.price_to ?? null,
      avg_response: Number(row.avg_response ?? dbMatch?.avg_response ?? 15),
      score: Number(row.score ?? 0.5),
      loc_tier: Number(row.loc_tier ?? 0),
    };
  });
}

async function logRecommendation(
  db: DbClient,
  params: {
    uId?: number | null;
    seId: number;
    serviceType: string;
    governorate?: string | null;
    city?: string | null;
    area?: string | null;
    problemText?: string | null;
    quotedTotalEgp: number;
    topK: number;
    results: unknown[];
    modelVersion: string;
  }
): Promise<void> {
  try {
    await db.query(
      `INSERT INTO recommendation_logs
         (u_id, se_id, service_type, governorate, city, area, problem_text, quoted_total_egp, top_k, results_json, model_version)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10::jsonb, $11)`,
      [
        params.uId ?? null,
        params.seId,
        params.serviceType,
        params.governorate ?? null,
        params.city ?? null,
        params.area ?? null,
        params.problemText ?? null,
        params.quotedTotalEgp,
        params.topK,
        JSON.stringify(params.results),
        params.modelVersion,
      ]
    );
  } catch (err) {
    logger.debug({ error: (err as Error).message }, 'Skipping recommendation_logs write');
  }
}

export class AiService {
  constructor(private readonly db: DbClient, private readonly redis: RedisStore) {}

  async health(): Promise<Record<string, unknown>> {
    const py = await callPythonAi<Record<string, unknown>>('/internal/ai/health', 'GET');
    return {
      backend_ai_module: 'ready',
      python_service_reachable: py !== null,
      python_service_url: env.AI_SERVICE_URL,
      python_health: py,
      fallback_mode: 'ts_pricing_and_recommender',
      supported_services_count: AI_SERVICE_CATALOG.length,
    };
  }

  async getQuote(input: {
    service_type?: string | null;
    se_id?: number | null;
    sc_id?: number | null;
    service_name?: string | null;
    day_of_week?: string;
    time_of_day?: string;
    weather_condition?: string;
    pricing_type?: 'fixed' | 'hourly';
    complexity_factor?: number;
  }): Promise<AiQuoteResult> {
    const spec = resolveServiceSpec(input);
    const py = await callPythonAi<Record<string, unknown>>('/internal/ai/quote', 'POST', {
      service_type: spec.serviceType,
      day_of_week: input.day_of_week || 'Monday',
      time_of_day: input.time_of_day || 'Morning',
      weather_condition: input.weather_condition || 'Clear',
      pricing_type: input.pricing_type || 'fixed',
      complexity_factor: input.complexity_factor ?? 1.0,
    });

    if (py && typeof py.total_egp === 'number') {
      return {
        service_type: spec.serviceType,
        se_id: spec.seId,
        sc_id: spec.scId,
        service_name_en: spec.nameEn,
        service_name_ar: spec.nameAr,
        predicted_hours: Number(py.predicted_hours),
        hours_low: Number(py.hours_low),
        hours_high: Number(py.hours_high),
        hourly_rate_egp: Number(py.hourly_rate_egp),
        labor_egp: Number(py.labor_egp),
        commission_egp: Number(py.commission_egp),
        commission_rate: Number(py.commission_rate ?? COMMISSION_RATE),
        total_egp: Number(py.total_egp),
        total_low_egp: Number(py.total_low_egp),
        total_high_egp: Number(py.total_high_egp),
        provisional: Boolean(py.provisional),
        pricing_type: (py.pricing_type as 'fixed' | 'hourly') ?? 'fixed',
        pricing_source: String(py.pricing_source ?? 'python_ai'),
        model_version: String(py.model_version ?? 'python_v1'),
        source: 'python_ai',
      };
    }

    return buildFallbackQuote(spec, {
      day_of_week: input.day_of_week,
      time_of_day: input.time_of_day,
      weather_condition: input.weather_condition,
      pricing_type: input.pricing_type,
      complexity_factor: input.complexity_factor,
    });
  }

  async recommend(input: {
    uId?: number | null;
    service_type?: string | null;
    se_id?: number | null;
    sc_id?: number | null;
    service_name?: string | null;
    governorate?: string | null;
    city?: string | null;
    area?: string | null;
    predicted_price?: number | null;
    top_k?: number;
  }): Promise<{
    service_type: string;
    se_id: number;
    sc_id: number;
    quote: AiQuoteResult;
    recommendations: AiRecommendedTech[];
    source: 'python_ai' | 'ts_fallback';
  }> {
    const spec = resolveServiceSpec(input);
    const topK = Math.max(1, Math.min(20, input.top_k ?? 5));
    const candidates = await fetchDbCandidates(this.db, this.redis, spec);
    const quote = await this.getQuote(input);
    const predictedPrice = input.predicted_price ?? quote.total_egp;

    const py = await callPythonAi<{
      recommendations?: Array<Record<string, unknown>>;
      model_version?: string;
    }>('/internal/ai/recommend', 'POST', {
      service_type: spec.serviceType,
      governorate: input.governorate || null,
      city: input.city || null,
      area: input.area || null,
      predicted_price: predictedPrice,
      top_k: topK,
      min_jobs: 1,
      candidates: candidates.length > 0 ? candidates : undefined,
    });

    const recs = py?.recommendations
      ? mergePythonRecommendations(py.recommendations, candidates, spec.serviceType)
      : rankCandidatesFallback(candidates, {
          governorate: input.governorate,
          city: input.city,
          area: input.area,
          predictedPrice,
          topK,
        });
    const source: 'python_ai' | 'ts_fallback' = py?.recommendations ? 'python_ai' : 'ts_fallback';

    await logRecommendation(this.db, {
      uId: input.uId,
      seId: spec.seId,
      serviceType: spec.serviceType,
      governorate: input.governorate,
      city: input.city,
      area: input.area,
      quotedTotalEgp: quote.total_egp,
      topK,
      results: recs,
      modelVersion: py?.model_version ?? quote.model_version,
    });

    return {
      service_type: spec.serviceType,
      se_id: spec.seId,
      sc_id: spec.scId,
      quote,
      recommendations: recs,
      source,
    };
  }

  async diagnose(input: {
    uId?: number | null;
    problem_text: string;
    governorate?: string | null;
    city?: string | null;
    area?: string | null;
    day_of_week?: string;
    time_of_day?: string;
    weather_condition?: string;
    top_k?: number;
  }): Promise<AiDiagnosisResult> {
    const topK = Math.max(1, Math.min(10, input.top_k ?? 5));

    // Pre-detect likely craft so we can send live PostgreSQL candidates to Python recommender
    const preDiag = diagnoseFallback(input.problem_text);
    const candidates = await fetchDbCandidates(this.db, this.redis, preDiag.spec);

    const py = await callPythonAi<{
      diagnosis?: Record<string, unknown>;
      quote?: Record<string, unknown>;
      recommendations?: Array<Record<string, unknown>>;
    }>('/internal/ai/diagnose', 'POST', {
      problem_text: input.problem_text,
      governorate: input.governorate || null,
      city: input.city || null,
      area: input.area || null,
      day_of_week: input.day_of_week || 'Monday',
      time_of_day: input.time_of_day || 'Morning',
      weather_condition: input.weather_condition || 'Clear',
      top_k: topK,
      candidates: candidates.length > 0 ? candidates : undefined,
    });

    let result: AiDiagnosisResult;
    if (py?.diagnosis && py.quote) {
      const spec = resolveServiceSpec({ service_type: String(py.diagnosis.service_type) });
      // If Python detected a different craft than preDiag, fetch live candidates for that exact craft
      const finalCandidates =
        spec.serviceType === preDiag.spec.serviceType
          ? candidates
          : await fetchDbCandidates(this.db, this.redis, spec);

      const quote: AiQuoteResult = {
        service_type: spec.serviceType,
        se_id: spec.seId,
        sc_id: spec.scId,
        service_name_en: spec.nameEn,
        service_name_ar: spec.nameAr,
        predicted_hours: Number(py.quote.predicted_hours),
        hours_low: Number(py.quote.hours_low),
        hours_high: Number(py.quote.hours_high),
        hourly_rate_egp: Number(py.quote.hourly_rate_egp),
        labor_egp: Number(py.quote.labor_egp),
        commission_egp: Number(py.quote.commission_egp),
        commission_rate: Number(py.quote.commission_rate ?? COMMISSION_RATE),
        total_egp: Number(py.quote.total_egp),
        total_low_egp: Number(py.quote.total_low_egp),
        total_high_egp: Number(py.quote.total_high_egp),
        provisional: Boolean(py.quote.provisional),
        pricing_type: (py.quote.pricing_type as 'fixed' | 'hourly') ?? 'fixed',
        pricing_source: String(py.quote.pricing_source ?? 'python_ai'),
        model_version: String(py.quote.model_version ?? 'python_v1'),
        source: 'python_ai',
      };

      const recs =
        spec.serviceType === preDiag.spec.serviceType && py.recommendations
          ? mergePythonRecommendations(py.recommendations, finalCandidates, spec.serviceType)
          : (await this.recommend({
              uId: input.uId,
              service_type: spec.serviceType,
              governorate: input.governorate,
              city: input.city,
              area: input.area,
              predicted_price: quote.total_egp,
              top_k: topK,
            })).recommendations;

      result = {
        diagnosis: {
          service_type: spec.serviceType,
          se_id: spec.seId,
          sc_id: spec.scId,
          service_name_en: String(py.diagnosis.service_name_en ?? spec.nameEn),
          service_name_ar: String(py.diagnosis.service_name_ar ?? spec.nameAr),
          confidence: Number(py.diagnosis.confidence ?? 0.8),
          urgency: py.diagnosis.urgency === 'high' ? 'high' : 'normal',
          complexity_factor: Number(py.diagnosis.complexity_factor ?? 1.0),
          matched_keywords: Array.isArray(py.diagnosis.matched_keywords)
            ? py.diagnosis.matched_keywords.map(String)
            : [],
          advice_en: String(py.diagnosis.advice_en ?? ''),
          advice_ar: String(py.diagnosis.advice_ar ?? ''),
        },
        quote,
        recommendations: recs,
        source: 'python_ai',
      };
    } else {
      const quote = buildFallbackQuote(preDiag.spec, {
        day_of_week: input.day_of_week,
        time_of_day: input.time_of_day,
        weather_condition: input.weather_condition,
        complexity_factor: preDiag.complexityFactor,
      });
      const recs = rankCandidatesFallback(candidates, {
        governorate: input.governorate,
        city: input.city,
        area: input.area,
        predictedPrice: quote.total_egp,
        topK,
      });
      result = {
        diagnosis: {
          service_type: preDiag.spec.serviceType,
          se_id: preDiag.spec.seId,
          sc_id: preDiag.spec.scId,
          service_name_en: preDiag.spec.nameEn,
          service_name_ar: preDiag.spec.nameAr,
          confidence: preDiag.confidence,
          urgency: preDiag.urgency,
          complexity_factor: preDiag.complexityFactor,
          matched_keywords: preDiag.matchedKeywords,
          advice_en: preDiag.adviceEn,
          advice_ar: preDiag.adviceAr,
        },
        quote,
        recommendations: recs,
        source: 'ts_fallback',
      };
    }

    await logRecommendation(this.db, {
      uId: input.uId,
      seId: result.diagnosis.se_id,
      serviceType: result.diagnosis.service_type,
      governorate: input.governorate,
      city: input.city,
      area: input.area,
      problemText: input.problem_text,
      quotedTotalEgp: result.quote.total_egp,
      topK,
      results: result.recommendations,
      modelVersion: result.quote.model_version,
    });

    return result;
  }
}
