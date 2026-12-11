"""
SRS - تطبيق تقدير السعر وترشيح الصنايعية (Streamlit).

شغّل النوتبوك أولاً لحفظ ./models/price_model.joblib و ./models/tech_table.csv، وبعدها:
    pip install streamlit pandas numpy scikit-learn joblib
    streamlit run app.py
"""
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import streamlit as st

MODEL_DIR = Path(__file__).parent / "models"
PREFIXES = ("service_type_", "day_of_week_", "time_of_day_", "weather_condition_")
ALL_LABEL = "الكل"

SERVICE_LABELS = {
    "ac_repair": "صيانة وتصليح تكييفات",
    "appliance_repair": "تصليح أجهزة منزلية",
    "carpentry": "نجارة",
    "cleaning": "تنظيف",
    "delivery": "توصيل وطلبات",
    "electrical": "كهرباء",
    "furniture_assembly": "فك وتركيب عفش",
    "furniture_moving": "نقل عفش",
    "it_support": "كمبيوتر ودعم فني",
    "locksmith": "مفاتيح وكوالين",
    "painting": "نقاشة ودهانات",
    "pest_control": "مكافحة حشرات",
    "plumbing": "سباكة",
    "roof_leak_repair": "عزل وتسريب أسطح",
    "satellite_installation": "تركيب دش وستالايت",
}

st.set_page_config(page_title="صنايعي - تقدير السعر وترشيح الصنايعية", page_icon="🛠️", layout="centered")

st.markdown(
    """
    <style>
    .stApp, [data-testid="stAppViewContainer"] {
        direction: rtl;
        text-align: right;
    }
    </style>
    """,
    unsafe_allow_html=True,
)


@st.cache_resource
def load_artifacts():
    art = joblib.load(MODEL_DIR / "price_model.joblib")
    tech = pd.read_csv(MODEL_DIR / "tech_table.csv")
    areas_path = Path(__file__).parent / "egypt_areas_300k.csv"
    if areas_path.exists():
        area_df = pd.read_csv(areas_path, usecols=["governorate", "city", "area"]).drop_duplicates()
    else:
        area_df = tech[["governorate", "city", "area"]].dropna().drop_duplicates()
    return art, tech, area_df


def make_row(vals: dict, cols):
    row = {}
    for f in cols:
        pre = next(p for p in PREFIXES if f.startswith(p))
        row[f] = int(vals.get(pre[:-1]) == f[len(pre):])
    return pd.DataFrame([row])


def recommend(tech, service_type, governorate=None, city=None, area=None, predicted_price=None, top_k=5, min_jobs=5):
    pool = tech[tech["service_type"] == service_type].copy()
    if pool.empty:
        return pool

    # 1) Determine location match tier for every candidate:
    #    3 = exact area, 2 = same city, 1 = same governorate, 0 = other
    in_gov = (pool["governorate"] == governorate) if governorate else pd.Series(False, index=pool.index)
    in_city = (in_gov & (pool["city"] == city)) if city else pd.Series(False, index=pool.index)
    in_area = (
        (in_city & (pool["area"] == area))
        if (area and "area" in pool.columns)
        else pd.Series(False, index=pool.index)
    )

    pool["loc_tier"] = np.select([in_area, in_city, in_gov], [3, 2, 1], default=0)

    # Filter to selected governorate when available so other governorates don't leak in
    if governorate and in_gov.any():
        pool = pool[in_gov].copy()

    # Relax min_jobs starting from the tightest selected scope so local technicians aren't dropped
    target_tier = 3 if area else (2 if city else (1 if governorate else 0))
    local_pool = pool[pool["loc_tier"] >= target_tier] if target_tier > 0 else pool
    if local_pool.empty and city:
        local_pool = pool[pool["loc_tier"] >= 2]
    if local_pool.empty:
        local_pool = pool

    effective_min = 1
    for m in (min_jobs, 3, 2, 1):
        if (local_pool["n_jobs"] >= m).sum() >= min(top_k, len(local_pool)):
            effective_min = m
            break
    # Keep higher-tier candidates even if they have fewer jobs, and apply min_jobs to lower tiers
    c = pool[(pool["loc_tier"] >= target_tier) | (pool["n_jobs"] >= effective_min)].copy()
    if c.empty:
        c = pool.copy()

    c["s_rating"] = (c["bayes_rating"] - 1) / 4
    c["s_location"] = c["loc_tier"].map({3: 1.0, 2: 0.7, 1: 0.3, 0: 0.0}).astype(float)
    if not governorate:
        c["s_location"] = 0.5
    c["s_price"] = (
        1 - np.minimum(np.abs(c["avg_price"] - predicted_price) / predicted_price, 1)
        if predicted_price
        else 0.5
    )
    r = c["avg_response"]
    c["s_speed"] = 1 - (r - r.min()) / (r.max() - r.min() + 1e-9)
    c["score"] = (
        0.40 * c["s_rating"] + 0.25 * c["s_location"] + 0.20 * c["s_price"] + 0.15 * c["s_speed"]
    )

    cols = [
        "technician_id", "technician_name", "governorate", "city", "area",
        "n_jobs", "avg_rating", "avg_price", "avg_response", "score",
    ]
    cols = [col for col in cols if col in c.columns]
    # Strictly prioritize exact area -> same city -> same governorate, then score within each tier
    return c.sort_values(["loc_tier", "score"], ascending=[False, False]).head(top_k)[cols].round(2)


def format_service(s):
    return SERVICE_LABELS.get(s, s.replace("_", " ").title())


# ------------------------------------------------------------------ UI ----- #
st.title("🛠️ دوّر على صنايعي")
st.caption("احسب السعر التقريبي للشغلانة وشوف أنسب الصنايعية في منطقتك.")

if not (MODEL_DIR / "price_model.joblib").exists():
    st.error("ملفات الموديل مش موجودة. شغّل آخر جزء في النوتبوك الأول عشان ينشئ فولدر `models/`.")
    st.stop()

art, tech, area_df = load_artifacts()
cats = art["categories"]

service = st.selectbox("نوع الخدمة", cats["service_type"], format_func=format_service)

govs = sorted(area_df["governorate"].dropna().unique())
c1, c2, c3 = st.columns(3)
gov = c1.selectbox("المحافظة", [ALL_LABEL] + govs)
cities = sorted(area_df.loc[area_df["governorate"] == gov, "city"].dropna().unique()) if gov != ALL_LABEL else []
city = c2.selectbox("المدينة / المركز", [ALL_LABEL] + cities, disabled=(gov == ALL_LABEL))
areas = (
    sorted(area_df.loc[(area_df["governorate"] == gov) & (area_df["city"] == city), "area"].dropna().unique())
    if (gov != ALL_LABEL and city != ALL_LABEL)
    else []
)
area = c3.selectbox("الحي / المنطقة", [ALL_LABEL] + areas, disabled=(gov == ALL_LABEL or city == ALL_LABEL))
top_k = st.slider("عايز كام صنايعي يظهروا؟", 1, 10, 5)

if st.button("دوّر على صنايعية", type="primary"):
    row = make_row({"service_type": service}, art["feature_cols"])
    price = float(art["model"].predict(row)[0])
    lo, hi = art["interval"]

    m1, m2 = st.columns(2)
    m1.metric("السعر التقريبي", f"{price:,.0f} جنيه")
    m2.metric("المدى المتوقع للسعر (80%)", f"{price + lo:,.0f} - {price + hi:,.0f} جنيه")

    sel_gov = None if gov == ALL_LABEL else gov
    sel_city = None if city == ALL_LABEL else city
    sel_area = None if area == ALL_LABEL else area

    res = recommend(tech, service, sel_gov, sel_city, sel_area, price, top_k)
    if res.empty:
        st.warning("مفيش صنايعية متاحين للخدمة دي حالياً.")
    else:
        st.subheader("أنسب الصنايعية ليك")
        if sel_area:
            in_exact_area = int(((res["city"] == sel_city) & (res["area"] == sel_area)).sum())
            if in_exact_area == 0:
                st.info(f"مفيش صنايعية مسجلين في **{sel_area}** للخدمة دي حالياً، فجبنالك أقرب ناس في **{sel_city}**.")
            elif in_exact_area < len(res):
                st.info(f"لقينا **{in_exact_area}** في **{sel_area}** في الأول، وكملنالك الباقي من أقرب مناطق في **{sel_city}**.")
        elif sel_city:
            in_exact_city = int((res["city"] == sel_city).sum())
            if in_exact_city == 0:
                st.info(f"مفيش صنايعية مسجلين في **{sel_city}** للخدمة دي حالياً، فجبنالك أقرب ناس في **{sel_gov}**.")
            elif in_exact_city < len(res):
                st.info(f"لقينا **{in_exact_city}** في **{sel_city}** في الأول، وكملنالك الباقي من نفس المحافظة (**{sel_gov}**).")

        st.dataframe(
            res.rename(
                columns={
                    "technician_id": "الكود",
                    "technician_name": "الاسم",
                    "governorate": "المحافظة",
                    "city": "المدينة",
                    "area": "المنطقة / الحي",
                    "n_jobs": "عدد الشغلانات",
                    "avg_rating": "التقييم",
                    "avg_price": "متوسط السعر",
                    "avg_response": "سرعة الرد (دقيقة)",
                    "score": "نسبة التطابق",
                }
            ),
            hide_index=True,
            column_config={
                "نسبة التطابق": st.column_config.ProgressColumn(
                    "نسبة التطابق", min_value=0.0, max_value=1.0, format="%.2f"
                )
            },
        )
