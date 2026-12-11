"""
San3a (صنعة) - technician recommender, shared by app.py and the notebook (section 9).

Logic is unchanged from the original app.py:
    score = 0.40 * rating + 0.25 * location + 0.20 * price-fit + 0.15 * speed
`predicted_price` is now the QUOTED customer total (pricing.quote), and `avg_price` in the technician
table is the technician's typical duration x hourly rate x (1 + commission).
"""
import numpy as np
import pandas as pd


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
