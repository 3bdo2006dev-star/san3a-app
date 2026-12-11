"""
San3a Internal AI Microservice (FastAPI).

Wraps the root pricing (`pricing.py`) and recommendation (`recommender.py`)
modules into HTTP endpoints consumed by the Express backend, and also adds a
bilingual (Arabic / English) problem-diagnosis endpoint that maps user symptoms
to craft service types, price estimates, and top-ranked live technicians.
"""
from __future__ import annotations

import logging
import os
import sys
from pathlib import Path
from typing import Any, Literal, Optional

import joblib
import numpy as np
import pandas as pd
from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field

ROOT_DIR = Path(__file__).resolve().parent.parent
if str(ROOT_DIR) not in sys.path:
    sys.path.insert(0, str(ROOT_DIR))

import pricing as pricing_mod  # noqa: E402
import recommender as recommender_mod  # noqa: E402

logger = logging.getLogger("san3a.ai_service")
logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")

INTERNAL_API_KEY = os.getenv("AI_INTERNAL_API_KEY", "san3a_internal_ai_key")

SERVICE_META: dict[str, dict[str, str]] = {
    "plumbing": {"en": "Plumbing", "ar": "سباكة"},
    "electrical": {"en": "Electrical", "ar": "كهرباء"},
    "carpentry": {"en": "Carpentry", "ar": "نجارة"},
    "painting": {"en": "Painting", "ar": "نقاشة ودهانات"},
    "ac_repair": {"en": "AC Repair", "ar": "صيانة وتصليح تكييفات"},
    "cleaning": {"en": "Cleaning", "ar": "تنظيف"},
    "appliance_repair": {"en": "Appliance Repair", "ar": "تصليح أجهزة منزلية"},
    "delivery": {"en": "Delivery", "ar": "توصيل وطلبات"},
    "furniture_assembly": {"en": "Furniture Assembly", "ar": "فك وتركيب عفش"},
    "furniture_moving": {"en": "Furniture Moving", "ar": "نقل عفش"},
    "it_support": {"en": "IT Support", "ar": "كمبيوتر ودعم فني"},
    "locksmith": {"en": "Locksmith", "ar": "مفاتيح وكوالين"},
    "pest_control": {"en": "Pest Control", "ar": "مكافحة حشرات"},
    "roof_leak_repair": {"en": "Roof Leak Repair", "ar": "عزل وتسريب أسطح"},
    "satellite_installation": {"en": "Satellite Installation", "ar": "تركيب دش وستالايت"},
}

DEFAULT_SERVICE_HOURS: dict[str, float] = {
    "plumbing": 1.75,
    "electrical": 1.6,
    "carpentry": 2.4,
    "painting": 4.2,
    "ac_repair": 1.8,
    "cleaning": 3.0,
    "appliance_repair": 1.9,
    "delivery": 1.2,
    "furniture_assembly": 2.3,
    "furniture_moving": 3.5,
    "it_support": 1.5,
    "locksmith": 1.0,
    "pest_control": 1.8,
    "roof_leak_repair": 3.2,
    "satellite_installation": 1.5,
}

# Bilingual keyword rules for problem diagnosis -> craft service_type
DIAGNOSIS_KEYWORDS: dict[str, dict[str, list[str]]] = {
    "plumbing": {
        "keywords": [
            "leak", "pipe", "faucet", "tap", "sink", "toilet", "drain", "clog",
            "water", "bathroom", "shower", "heater", "valve", "flush", "sewage",
            "سباك", "سباكة", "ماسورة", "مواسير", "حنفية", "خلاط", "حوض", "تسريب",
            "تسرب", "مياه", "مية", "سيفون", "بلاعة", "مجاري", "صرف", "سخان",
            "حمام", "مطبخ", "دش", "محبس", "طرمبة", "تنشيع",
        ],
        "advice_en": "Turn off the nearby shut-off valve before the plumber arrives to avoid water damage.",
        "advice_ar": "اقفل محبس المياه الرئيسي أو الفرعي لحين وصول السباك لتجنب زيادة التسريب.",
    },
    "electrical": {
        "keywords": [
            "electric", "wire", "wiring", "socket", "outlet", "switch", "breaker",
            "fuse", "short", "spark", "light", "lamp", "power", "voltage", "panel",
            "كهربا", "كهربائي", "سلك", "اسلاك", "فيشة", "بريزة", "مفتاح", "قفلة",
            "شورت", "شرارة", "لمبة", "نجفة", "إضاءة", "اضاءة", "قاطع", "أوتوماتيك",
            "لوحة", "كهرباء", "انقطاع", "تذبذب", "ماتور",
        ],
        "advice_en": "Keep the circuit breaker switched off if you smell burning or see sparks.",
        "advice_ar": "افصل مفتاح الأوتوماتيك من اللوحة فوراً إذا كان هناك شرارة أو رائحة شياط.",
    },
    "ac_repair": {
        "keywords": [
            "ac", "air condition", "conditioning", "cooling", "freon", "compressor",
            "split", "thermostat", "vent", "hvac", "cold",
            "تكييف", "مكيف", "تكييفات", "فريون", "كمبريسور", "تبريد", "سبليت",
            "وحدة خارجية", "فلاتر", "شحن", "سخن", "مش بيسقع", "تنقيط",
        ],
        "advice_en": "Turn off the AC unit and check if ice has built up on the indoor evaporator.",
        "advice_ar": "افصل التكييف عن الكهرباء حتى يتم فحص الفريون ونظافة الفلاتر والوحدة الخارجية.",
    },
    "carpentry": {
        "keywords": [
            "wood", "door", "hinge", "cabinet", "cupboard", "wardrobe", "shelf",
            "table", "chair", "bed", "drawer", "kitchen cabinet", "carpenter",
            "نجار", "نجارة", "خشب", "باب", "شباك", "دولاب", "مطبخ", "مفصلة",
            "درج", "سرير", "تربيزة", "كرسي", "رف", "أوكر", "اوكر", "مكسور",
        ],
        "advice_en": "Clear items away from the damaged door or cabinet so repairs can start quickly.",
        "advice_ar": "افضي المكان حوالين الباب أو الدولاب لتسهيل الفك والتركيب بسرعة.",
    },
    "painting": {
        "keywords": [
            "paint", "wall", "ceiling", "crack", "plaster", "putty", "primer",
            "color", "wallpaper", "humidity", "peeling",
            "نقاش", "نقاشة", "دهان", "دهانات", "حيطة", "حائط", "سقف", "معجون",
            "رطوبة", "تقشير", "بويه", "بوية", "ورق حائط", "الوان", "ألوان", "تشقق",
        ],
        "advice_en": "Move fragile furniture away from walls and cover floors if possible.",
        "advice_ar": "ابعد الأثاث القريب من الحائط لتجهيز السطح للمعجون والدهان.",
    },
    "cleaning": {
        "keywords": [
            "clean", "cleaning", "sanitize", "dust", "carpet", "sofa", "deep clean",
            "kitchen", "stain", "maid", "wash",
            "تنظيف", "نظافة", "تعقيم", "تلميع", "سجاد", "انتريه", "مفروشات",
            "تراب", "بقع", "شقة", "غسيل", "تنظيف عميق",
        ],
        "advice_en": "Mention the number of rooms and whether deep stain removal is required.",
        "advice_ar": "وضّح عدد الغرف وهل مطلوب تنظيف عميق أو غسيل سجاد وانتريه.",
    },
    "appliance_repair": {
        "keywords": [
            "fridge", "refrigerator", "washer", "washing machine", "oven", "stove",
            "microwave", "dishwasher", "dryer", "freezer", "appliance",
            "تلاجة", "ثلاجة", "غسالة", "بوتاجاز", "فرن", "ميكروويف", "ديب فريزر",
            "جهاز", "اجهزة", "أجهزة", "غسالة أطباق", "موتور", "تجميد",
        ],
        "advice_en": "Note the appliance brand/model and any error code shown on the display.",
        "advice_ar": "سجل ماركة الجهاز أو كود العطل الظاهر على الشاشة لتوفير قطع الغيار المناسبة.",
    },
    "locksmith": {
        "keywords": [
            "lock", "key", "keys", "deadbolt", "cylinder", "stuck", "locked out",
            "كالون", "كوالين", "مفتاح", "مفاتيح", "قفل", "مقفول", "مكسور في الكالون",
            "نسخ", "سلندر", "ترباس",
        ],
        "advice_en": "Avoid forcing broken key fragments deeper into the lock cylinder.",
        "advice_ar": "لا تحاول دفع الجزء المكسور داخل الكالون حتى لا يتلف القلب الداخلي.",
    },
    "pest_control": {
        "keywords": [
            "pest", "cockroach", "ant", "ants", "bedbug", "mouse", "rat", "insect",
            "حشرات", "صراصير", "نمل", "بق", "فئران", "برص", "رش", "مبيد", "ناموس",
        ],
        "advice_en": "Keep food sealed and clear under-sink cabinets before treatment.",
        "advice_ar": "قم بتغطية الأطعمة وتفريغ خزانات المطبخ السفلية قبل عملية الرش.",
    },
    "furniture_assembly": {
        "keywords": [
            "ikea", "assemble", "assembly", "dismantle", "install furniture",
            "فك وتركيب", "تجميع", "ايكيا", "تركيب غرف", "عفش جديد",
        ],
        "advice_en": "Keep assembly manuals and all included screws/fittings together.",
        "advice_ar": "جهز كتيب التركيب والمسامير والقطع المرفقة مع الأثاث.",
    },
    "furniture_moving": {
        "keywords": [
            "move", "moving", "relocate", "truck", "winch", "heavy",
            "نقل", "نقل عفش", "ونش", "شيل", "عربية نقل", "كراتين", "عزال",
        ],
        "advice_en": "Pack fragile items separately and mention floor number / elevator availability.",
        "advice_ar": "غلّف القطع القابلة للكسر وحدد الدور وهل يوجد أسانسير أم تحتاج ونش.",
    },
    "it_support": {
        "keywords": [
            "computer", "laptop", "pc", "wifi", "router", "network", "printer",
            "windows", "software", "internet",
            "كمبيوتر", "لابتوب", "راوتر", "واي فاي", "شبكة", "انترنت", "طابعة",
            "ويندوز", "برمجة", "بطئ", "صيانة كمبيوتر",
        ],
        "advice_en": "Back up important files before troubleshooting hardware or OS issues.",
        "advice_ar": "اعمل نسخة احتياطية للملفات المهمة قبل بدء الصيانة أو تنزيل النظام.",
    },
    "roof_leak_repair": {
        "keywords": [
            "roof", "insulation", "waterproof", "terrace", "rain", "damp roof",
            "سطح", "أسطح", "عزل", "عزل مائي", "تسريب سطح", "مطر", "خرسانة",
        ],
        "advice_en": "Take photos of damp spots on the roof or top ceiling for accurate inspection.",
        "advice_ar": "صوّر أماكن الرطوبة أو تجمع المياه في السطح لتحديد نوع العزل المطلوب.",
    },
    "satellite_installation": {
        "keywords": [
            "dish", "satellite", "receiver", "signal", "lnb", "tv mount",
            "دش", "ستالايت", "رسيفر", "إشارة", "اشارة", "طبق", "عدسة", "برمجة قنوات",
        ],
        "advice_en": "Ensure roof/balcony access is available for dish alignment.",
        "advice_ar": "تأكد من إمكانية الوصول للسطح أو البلكونة لضبط اتجاه الطبق والإشارة.",
    },
    "delivery": {
        "keywords": [
            "deliver", "delivery", "pickup", "parcel", "courier", "errand",
            "توصيل", "طلب", "طلبات", "طرد", "شحنة", "مندوب", "مشوار",
        ],
        "advice_en": "Share pickup and drop-off addresses clearly to avoid delays.",
        "advice_ar": "حدد عنوان الاستلام والتسليم بدقة ورقم الهاتف للتواصل السريع.",
    },
}


class ModelState:
    """Holds loaded ML artifact(s) and optional fallback technician CSV."""

    def __init__(self) -> None:
        self.mode: Literal["duration_joblib", "price_joblib", "heuristic"] = "heuristic"
        self.model_version: str = "heuristic_v1"
        self.duration_art: Optional[dict[str, Any]] = None
        self.price_art: Optional[dict[str, Any]] = None
        self.tech_df: Optional[pd.DataFrame] = None
        self.load_error: Optional[str] = None
        self.load()

    def load(self) -> None:
        env_path = os.getenv("AI_MODEL_PATH")
        duration_candidates = [
            Path(env_path) if env_path else None,
            ROOT_DIR / "models" / "duration_model.joblib",
            ROOT_DIR / "dataset" / "srs dataset" / "models" / "duration_model.joblib",
        ]
        for cand in duration_candidates:
            if cand and cand.exists():
                try:
                    self.duration_art = joblib.load(cand)
                    self.mode = "duration_joblib"
                    self.model_version = f"duration_joblib:{cand.name}"
                    logger.info("Loaded duration model from %s", cand)
                    break
                except Exception as exc:  # pragma: no cover - depends on sklearn env
                    self.load_error = f"Failed loading {cand}: {exc}"
                    logger.warning(self.load_error)

        if self.duration_art is None:
            price_cand = ROOT_DIR / "dataset" / "srs dataset" / "models" / "price_model.joblib"
            if price_cand.exists():
                try:
                    self.price_art = joblib.load(price_cand)
                    self.mode = "price_joblib"
                    self.model_version = f"price_joblib:{price_cand.name}"
                    logger.info("Loaded legacy price model from %s", price_cand)
                except Exception as exc:  # pragma: no cover
                    self.load_error = f"Failed loading {price_cand}: {exc}"
                    logger.warning(self.load_error)

        for csv_cand in [
            ROOT_DIR / "models" / "tech_table.csv",
            ROOT_DIR / "dataset" / "srs dataset" / "models" / "tech_table.csv",
        ]:
            if csv_cand.exists():
                try:
                    self.tech_df = pd.read_csv(csv_cand)
                    logger.info("Loaded fallback tech table (%d rows) from %s", len(self.tech_df), csv_cand)
                    break
                except Exception as exc:
                    logger.warning("Could not read %s: %s", csv_cand, exc)


STATE = ModelState()


async def verify_internal_key(x_internal_api_key: Optional[str] = Header(default=None)) -> None:
    if INTERNAL_API_KEY and x_internal_api_key != INTERNAL_API_KEY:
        raise HTTPException(status_code=401, detail="Invalid internal AI service API key")


class QuoteRequest(BaseModel):
    service_type: str = Field(..., min_length=2)
    day_of_week: str = "Monday"
    time_of_day: str = "Morning"
    weather_condition: str = "Clear"
    pricing_type: Literal["fixed", "hourly"] = "fixed"
    complexity_factor: float = Field(default=1.0, ge=0.5, le=3.0)


class CandidateTechnician(BaseModel):
    technician_id: str | int
    technician_name: str
    service_type: str
    governorate: Optional[str] = None
    city: Optional[str] = None
    area: Optional[str] = None
    n_jobs: int = 0
    avg_rating: float = 4.5
    bayes_rating: Optional[float] = None
    avg_price: float = 250.0
    avg_response: float = 15.0


class RecommendRequest(BaseModel):
    service_type: str = Field(..., min_length=2)
    governorate: Optional[str] = None
    city: Optional[str] = None
    area: Optional[str] = None
    predicted_price: Optional[float] = None
    top_k: int = Field(default=5, ge=1, le=20)
    min_jobs: int = Field(default=1, ge=0, le=50)
    candidates: Optional[list[CandidateTechnician]] = None


class DiagnoseRequest(BaseModel):
    problem_text: str = Field(..., min_length=3, max_length=2000)
    governorate: Optional[str] = None
    city: Optional[str] = None
    area: Optional[str] = None
    day_of_week: str = "Monday"
    time_of_day: str = "Morning"
    weather_condition: str = "Clear"
    top_k: int = Field(default=5, ge=1, le=10)
    candidates: Optional[list[CandidateTechnician]] = None


MIN_BILLABLE_HOURS = 1.0


def _normalize_price_dict(
    svc: str,
    p: dict[str, Any],
    hours: float,
    hours_low: float,
    hours_high: float,
    total_low: float,
    total_high: float,
    pricing_type: str,
    pricing_source: str,
) -> dict[str, Any]:
    return {
        "service_type": svc,
        "predicted_hours": round(hours, 2),
        "hours_low": round(hours_low, 2),
        "hours_high": round(hours_high, 2),
        "hourly_rate_egp": float(p["hourly_rate_egp"]),
        "labor_egp": float(p["labor_cost_egp"]),
        "commission_egp": float(p["app_commission_egp"]),
        "commission_rate": pricing_mod.COMMISSION_RATE,
        "total_egp": float(p["customer_total_egp"]),
        "total_low_egp": round(float(total_low), 2),
        "total_high_egp": round(float(total_high), 2),
        "provisional": svc in pricing_mod.PROVISIONAL_RATES,
        "pricing_type": pricing_type,
        "pricing_source": pricing_source,
        "model_version": STATE.model_version,
    }


def _compute_quote(req: QuoteRequest) -> dict[str, Any]:
    svc = req.service_type.strip().lower()
    if svc not in pricing_mod.HOURLY_RATES:
        raise HTTPException(status_code=400, detail=f"Unsupported service_type: {req.service_type}")

    # 1) Duration-based pricing model from root pricing.py
    if STATE.mode == "duration_joblib" and STATE.duration_art is not None:
        try:
            q = pricing_mod.quote(STATE.duration_art, svc)
            hours = round(float(q["working_hours"]) * req.complexity_factor, 2)
            hours_low = round(float(q["range_low_minutes"]) / 60.0 * req.complexity_factor, 2)
            hours_high = round(float(q["range_high_minutes"]) / 60.0 * req.complexity_factor, 2)
            p = (
                pricing_mod.calculate_service_price(svc, hours)
                if req.complexity_factor != 1.0
                else q
            )
            return _normalize_price_dict(
                svc,
                p,
                hours=hours,
                hours_low=hours_low,
                hours_high=hours_high,
                total_low=float(q["total_low_egp"]) * req.complexity_factor,
                total_high=float(q["total_high_egp"]) * req.complexity_factor,
                pricing_type=req.pricing_type,
                pricing_source="duration_model",
            )
        except Exception as exc:
            logger.warning("duration_model fallback triggered due to runtime error: %s", exc)

    # 2) Legacy price_model.joblib when duration_model.joblib isn't present
    if STATE.mode == "price_joblib" and STATE.price_art is not None:
        try:
            art = STATE.price_art
            cols = art["feature_cols"]
            prefixes = ("service_type_", "day_of_week_", "time_of_day_", "weather_condition_")
            vals = {
                "service_type": svc,
                "day_of_week": req.day_of_week,
                "time_of_day": req.time_of_day,
                "weather_condition": req.weather_condition,
            }
            row: dict[str, int] = {}
            for f in cols:
                pre = next((p for p in prefixes if f.startswith(p)), None)
                row[f] = int(vals.get(pre[:-1]) == f[len(pre):]) if pre else 0
            raw_pred = float(art["model"].predict(pd.DataFrame([row]))[0]) * req.complexity_factor
            rate = float(pricing_mod.HOURLY_RATES[svc])
            estimated_hours = round(max(MIN_BILLABLE_HOURS, raw_pred / max(rate, 1.0)), 2)
            p = pricing_mod.calculate_service_price(svc, estimated_hours)
            lo_err, hi_err = art.get("interval", (-50.0, 50.0))
            total_est = float(p["customer_total_egp"])
            return _normalize_price_dict(
                svc,
                p,
                hours=estimated_hours,
                hours_low=max(MIN_BILLABLE_HOURS, estimated_hours * 0.8),
                hours_high=estimated_hours * 1.25,
                total_low=max(50.0, total_est + float(lo_err)),
                total_high=total_est + float(hi_err),
                pricing_type=req.pricing_type,
                pricing_source="price_model",
            )
        except Exception as exc:
            logger.warning("price_model fallback triggered due to runtime error: %s", exc)

    # 3) Deterministic heuristic using exact pricing.py hourly rates + commission
    base_hours = DEFAULT_SERVICE_HOURS.get(svc, 2.0) * req.complexity_factor
    if req.time_of_day.lower() in {"night", "late"}:
        base_hours *= 1.1
    if req.weather_condition.lower() in {"rain", "storm", "hot"}:
        base_hours *= 1.05
    hours = round(max(MIN_BILLABLE_HOURS, base_hours), 2)
    p = pricing_mod.calculate_service_price(svc, hours)
    total = float(p["customer_total_egp"])
    return _normalize_price_dict(
        svc,
        p,
        hours=hours,
        hours_low=max(MIN_BILLABLE_HOURS, hours * 0.78),
        hours_high=hours * 1.28,
        total_low=max(60.0, total * 0.82),
        total_high=total * 1.24,
        pricing_type=req.pricing_type,
        pricing_source="heuristic_hourly_rates",
    )


def _candidates_to_dataframe(candidates: list[CandidateTechnician]) -> pd.DataFrame:
    rows = []
    for c in candidates:
        avg_r = float(c.avg_rating or 4.5)
        n_j = int(c.n_jobs or 0)
        # Bayesian smoothed rating if DB candidate doesn't supply one
        bayes_r = c.bayes_rating if c.bayes_rating is not None else ((n_j * avg_r + 5 * 4.4) / (n_j + 5))
        rows.append(
            {
                "technician_id": str(c.technician_id),
                "technician_name": c.technician_name,
                "service_type": c.service_type,
                "governorate": c.governorate or "",
                "city": c.city or "",
                "area": c.area or "",
                "n_jobs": n_j,
                "avg_rating": avg_r,
                "bayes_rating": round(float(bayes_r), 3),
                "avg_price": float(c.avg_price or 250.0),
                "avg_response": float(c.avg_response or 15.0),
            }
        )
    return pd.DataFrame(rows)


def _recommend_technicians(req: RecommendRequest) -> list[dict[str, Any]]:
    df: Optional[pd.DataFrame] = None
    if req.candidates is not None:
        if len(req.candidates) == 0:
            return []
        df = _candidates_to_dataframe(req.candidates)
    elif STATE.tech_df is not None:
        df = STATE.tech_df

    if df is None or df.empty:
        return []

    ranked = recommender_mod.recommend(
        tech=df,
        service_type=req.service_type,
        governorate=req.governorate or None,
        city=req.city or None,
        area=req.area or None,
        predicted_price=req.predicted_price,
        top_k=req.top_k,
        min_jobs=req.min_jobs,
    )
    if ranked.empty:
        return []

    return ranked.replace({np.nan: None}).to_dict(orient="records")


def _diagnose_problem(problem_text: str) -> dict[str, Any]:
    text = problem_text.lower()
    scores: dict[str, int] = {}
    matched_terms: dict[str, list[str]] = {}

    for svc, rule in DIAGNOSIS_KEYWORDS.items():
        hits = [kw for kw in rule["keywords"] if kw in text]
        if hits:
            scores[svc] = sum(2 if len(kw) > 5 else 1 for kw in hits)
            matched_terms[svc] = hits

    if not scores:
        detected = "electrical"
        confidence = 0.45
        matched = []
    else:
        ranked = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)
        detected, best_score = ranked[0]
        total_score = sum(scores.values())
        confidence = round(min(0.97, max(0.55, best_score / max(total_score, 1) * 0.75 + min(best_score, 4) * 0.08)), 2)
        matched = matched_terms.get(detected, [])[:5]

    urgency_keywords = [
        "urgent", "emergency", "now", "fire", "flood", "spark", "burst", "shock",
        "طوارئ", "فورا", "فوراً", "بسرعة", "حالاً", "حالا", "بيخر", "ماس كهربائي", "خطر", "شرارة",
    ]
    is_urgent = any(u in text for u in urgency_keywords)
    complexity = 1.25 if is_urgent or len(text) > 140 else 1.0

    meta = SERVICE_META.get(detected, {"en": detected.replace("_", " ").title(), "ar": detected})
    rule = DIAGNOSIS_KEYWORDS.get(detected, {})

    return {
        "service_type": detected,
        "service_name_en": meta["en"],
        "service_name_ar": meta["ar"],
        "confidence": confidence,
        "urgency": "high" if is_urgent else "normal",
        "complexity_factor": complexity,
        "matched_keywords": matched,
        "advice_en": rule.get("advice_en", "Describe exact symptoms and share a photo if available."),
        "advice_ar": rule.get("advice_ar", "صف المشكلة بدقة وأرفق صورة إن أمكن لتقدير أدق."),
    }


app = FastAPI(title="San3a AI Service", version="1.0.0")


@app.get("/internal/ai/health")
def health() -> dict[str, Any]:
    return {
        "status": "ok",
        "model_mode": STATE.mode,
        "model_version": STATE.model_version,
        "load_error": STATE.load_error,
        "supported_services": sorted(pricing_mod.HOURLY_RATES.keys()),
        "tech_table_rows": int(len(STATE.tech_df)) if STATE.tech_df is not None else 0,
    }


@app.post("/internal/ai/quote", dependencies=[Depends(verify_internal_key)])
def post_quote(req: QuoteRequest) -> dict[str, Any]:
    return _compute_quote(req)


@app.post("/internal/ai/recommend", dependencies=[Depends(verify_internal_key)])
def post_recommend(req: RecommendRequest) -> dict[str, Any]:
    predicted_price = req.predicted_price
    quote_data: Optional[dict[str, Any]] = None
    if predicted_price is None:
        quote_data = _compute_quote(QuoteRequest(service_type=req.service_type))
        predicted_price = float(quote_data["total_egp"])

    recs = _recommend_technicians(
        RecommendRequest(
            service_type=req.service_type,
            governorate=req.governorate,
            city=req.city,
            area=req.area,
            predicted_price=predicted_price,
            top_k=req.top_k,
            min_jobs=req.min_jobs,
            candidates=req.candidates,
        )
    )
    return {
        "service_type": req.service_type,
        "predicted_price": predicted_price,
        "quote": quote_data,
        "model_version": STATE.model_version,
        "recommendations": recs,
    }


@app.post("/internal/ai/diagnose", dependencies=[Depends(verify_internal_key)])
def post_diagnose(req: DiagnoseRequest) -> dict[str, Any]:
    diag = _diagnose_problem(req.problem_text)
    quote_data = _compute_quote(
        QuoteRequest(
            service_type=diag["service_type"],
            day_of_week=req.day_of_week,
            time_of_day=req.time_of_day,
            weather_condition=req.weather_condition,
            complexity_factor=float(diag["complexity_factor"]),
        )
    )
    recs = _recommend_technicians(
        RecommendRequest(
            service_type=diag["service_type"],
            governorate=req.governorate,
            city=req.city,
            area=req.area,
            predicted_price=float(quote_data["total_egp"]),
            top_k=req.top_k,
            min_jobs=1,
            candidates=req.candidates,
        )
    )
    return {
        "diagnosis": diag,
        "quote": quote_data,
        "recommendations": recs,
    }
