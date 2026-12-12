"""
AI/ML evaluation for San3a (real data only, no fabricated metrics).

What is evaluated:
  1. The only shipped model artifact: dataset/srs dataset/models/price_model.joblib
     - it is a PRICE model (per-service mean of technician avg_price), NOT a duration model
     - consistency check against tech_table.csv per-service mean price
     - no per-job price labels exist, so MAE/RMSE/R2 for price cannot be computed
  2. Reproduction of the notebook's documented duration-model protocol
     (GroupShuffleSplit 80/20 by technician, random_state=42) with an equivalent
     per-service-mean refit - clearly labelled as a reproduction, not the shipped model,
     because duration_model.joblib does not exist in this checkout.
  3. Heuristic default hours (ai_service/main.py + backend ai.service.ts) vs measured
     mean durations from the 300k-row dataset.
  4. Structural invariants of recommender.recommend on the real tech_table.csv.

Writes testing/ai_eval_summary.json.
Run: python testing/python/evaluate_ai.py
"""
from __future__ import annotations

import ast
import json
import math
import re
import sys
import warnings
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import GroupShuffleSplit

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = ROOT / "dataset" / "srs dataset"
RAW_CSV = DATA_DIR / "service_feedback_dataset_Last.csv"
MODEL_PATH = DATA_DIR / "models" / "price_model.joblib"
TECH_CSV = DATA_DIR / "models" / "tech_table.csv"
OUT_JSON = ROOT / "testing" / "ai_eval_summary.json"

summary: dict = {}


def section(title: str) -> None:
    print("\n" + "=" * 78)
    print(title)
    print("=" * 78)


def rmse(y, p) -> float:
    return float(math.sqrt(mean_squared_error(y, p)))


# ---------------------------------------------------------------------------
# 1) Price model artifact inspection + consistency with tech_table
# ---------------------------------------------------------------------------
section("1. PRICE MODEL ARTIFACT INSPECTION")
art = joblib.load(MODEL_PATH)
print(f"file              : {MODEL_PATH.relative_to(ROOT)}")
print(f"artifact keys     : {sorted(art.keys())}")
print(f"model class       : {type(art['model']).__name__}")
print(f"model_name        : {art.get('model_name')}")
print(f"n feature columns : {len(art['feature_cols'])}")
print(f"interval (EGP)    : {tuple(round(float(v), 2) for v in art['interval'])}")
print(f"known services    : {len(art['categories']['service_type'])}")

tech = pd.read_csv(TECH_CSV)
service_cols = [f"service_type_{s}" for s in art["categories"]["service_type"]]
X = pd.DataFrame(0, index=range(len(art["categories"]["service_type"])),
                 columns=service_cols)
for i, svc in enumerate(art["categories"]["service_type"]):
    X.iloc[i, X.columns.get_loc(f"service_type_{svc}")] = 1
pred = pd.Series(art["model"].predict(X[art["feature_cols"]]),
                 index=art["categories"]["service_type"])
actual = tech.groupby("service_type")["avg_price"].mean()
cmp = pd.DataFrame({"predicted_egp": pred.round(2),
                    "tech_table_mean_egp": actual.round(2)}).dropna()
cmp["abs_diff_egp"] = (cmp["predicted_egp"] - cmp["tech_table_mean_egp"]).abs().round(2)
print("\nartifact prediction vs tech_table mean avg_price (EGP):")
print(cmp.to_string())
print(f"\nmax |diff| = {cmp['abs_diff_egp'].max():.2f} EGP  "
      f"(mean {cmp['abs_diff_egp'].mean():.2f} EGP over {len(cmp)} services)")
print("No per-job price labels exist in the dataset -> MAE/MSE/RMSE/R2 for price are NOT computable.")
summary["price_model"] = {
    "path": str(MODEL_PATH.relative_to(ROOT)),
    "model_class": type(art["model"]).__name__,
    "model_name": art.get("model_name"),
    "interval_egp": [round(float(v), 2) for v in art["interval"]],
    "consistency_max_abs_diff_egp": round(float(cmp["abs_diff_egp"].max()), 2),
    "consistency_mean_abs_diff_egp": round(float(cmp["abs_diff_egp"].mean()), 2),
    "metrics_note": "No per-job price ground truth -> accuracy metrics not computable",
}

# ---------------------------------------------------------------------------
# 2) Reproduced duration-model protocol (methodology validation only)
# ---------------------------------------------------------------------------
section("2. DURATION MODEL PROTOCOL REPRODUCTION (not the shipped model)")
PERFECT_COLS = ["technician_id", "service_type", "day_of_week", "time_of_day",
                "weather_condition", "job_duration_minutes"]
TARGET = "job_duration_minutes"
jobs = pd.read_csv(RAW_CSV, usecols=PERFECT_COLS)
for c in PERFECT_COLS[1:5]:
    jobs[c] = jobs[c].astype(str).str.lower().str.strip()
n_raw = len(jobs)
jobs = jobs[jobs[TARGET].notna() & (jobs[TARGET] > 0)].reset_index(drop=True)
print(f"rows: {n_raw:,} -> {len(jobs):,} after dropping invalid durations")

tr_i, te_i = next(
    GroupShuffleSplit(test_size=0.2, random_state=42).split(jobs, groups=jobs["technician_id"])
)
J_train, J_test = jobs.iloc[tr_i].reset_index(drop=True), jobs.iloc[te_i].reset_index(drop=True)
assert set(J_train["technician_id"]).isdisjoint(set(J_test["technician_id"]))
print(f"train: {len(J_train):,} rows / {J_train['technician_id'].nunique():,} technicians")
print(f"test : {len(J_test):,} rows / {J_test['technician_id'].nunique():,} technicians")

q = J_train.groupby("service_type")[TARGET].quantile([0.25, 0.75]).unstack()
caps_train = (q[0.75] + 1.5 * (q[0.75] - q[0.25])).to_dict()
J_train["y_fit"] = np.minimum(J_train[TARGET], J_train["service_type"].map(caps_train))
ref_pred = J_train.groupby("service_type")["y_fit"].mean().reindex(J_test["service_type"]).to_numpy()
y_true = J_test[TARGET]
dur = {
    "model": "reproduced per-service mean (train-only refit)",
    "MAE_min": round(float(mean_absolute_error(y_true, ref_pred)), 2),
    "MSE_min2": round(float(mean_squared_error(y_true, ref_pred)), 2),
    "RMSE_min": round(rmse(y_true, ref_pred), 2),
    "R2": round(float(r2_score(y_true, ref_pred)), 3),
    "n_test": int(len(J_test)),
}
print(f"MAE={dur['MAE_min']}  MSE={dur['MSE_min2']}  RMSE={dur['RMSE_min']}  R2={dur['R2']}")
print("NOTE: duration_model.joblib is absent from this checkout; these numbers validate")
print("      the documented protocol, they are NOT a test of a shipped artifact.")
summary["duration_protocol_reproduction"] = dur

# ---------------------------------------------------------------------------
# 3) Heuristic default hours vs measured durations
# ---------------------------------------------------------------------------
section("3. HEURISTIC DEFAULT HOURS vs MEASURED MEAN DURATION")
main_src = (ROOT / "ai_service" / "main.py").read_text(encoding="utf-8")
block = main_src.split("DEFAULT_SERVICE_HOURS: dict[str, float] = {", 1)[1].split("}", 1)[0]
py_hours = ast.literal_eval("{" + block + "}")
be_src = (ROOT / "backend" / "src" / "modules" / "ai" / "ai.service.ts").read_text(encoding="utf-8")
ts_hours = {m.group(1): float(m.group(2))
            for m in re.finditer(r"serviceType: '([a-z_]+)'.*?defaultHours: ([0-9.]+)", be_src)}

mean_h = jobs.groupby("service_type")[TARGET].mean() / 60.0
print(f"{'service':24s} {'actual h':>9s} {'py h':>7s} {'ts h':>7s}")
for svc in sorted(mean_h.index):
    print(f"{svc:24s} {mean_h[svc]:9.3f} {py_hours.get(svc, float('nan')):7.2f} "
          f"{ts_hours.get(svc, float('nan')):7.2f}")
py_err = (mean_h - pd.Series(py_hours).reindex(mean_h.index)).abs()
ts_err = (mean_h - pd.Series(ts_hours).reindex(mean_h.index)).abs()
py_bias = (pd.Series(py_hours).reindex(mean_h.index) - mean_h)
print(f"\nheuristic MAE (hours): python={py_err.mean():.3f}  backend_ts={ts_err.mean():.3f}")
print(f"heuristic bias (hours): python={py_bias.mean():+.3f}  (positive = overestimates)")
summary["heuristics"] = {
    "python_default_hours_mae_h": round(float(py_err.mean()), 3),
    "ts_default_hours_mae_h": round(float(ts_err.mean()), 3),
    "python_bias_h": round(float(py_bias.mean()), 3),
    "actual_mean_hours": {k: round(float(v), 3) for k, v in mean_h.items()},
}

# ---------------------------------------------------------------------------
# 4) Technician table
# ---------------------------------------------------------------------------
section("4. TECHNICIAN TABLE (tech_table.csv)")
print(f"shape: {tech.shape}")
print(f"columns: {list(tech.columns)}")
print(f"unique technicians={tech['technician_id'].nunique()}  services={tech['service_type'].nunique()}  "
      f"governorates={tech['governorate'].nunique()}  cities={tech['city'].nunique()}  areas={tech['area'].nunique()}")
print(f"missing values total: {int(tech.isna().sum().sum())}")
summary["tech_table"] = {
    "rows": int(tech.shape[0]), "columns": list(tech.columns),
    "unique_technicians": int(tech["technician_id"].nunique()),
    "services": int(tech["service_type"].nunique()),
    "governorates": int(tech["governorate"].nunique()),
    "cities": int(tech["city"].nunique()),
    "areas": int(tech["area"].nunique()),
    "missing_values": int(tech.isna().sum().sum()),
}

# ---------------------------------------------------------------------------
# 5) Recommender invariants on real data
# ---------------------------------------------------------------------------
section("5. RECOMMENDER INVARIANTS ON REAL TECH TABLE")
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))
import recommender  # noqa: E402

loc = tech[["governorate", "city", "area"]].drop_duplicates().iloc[0]
gov, city, area = str(loc["governorate"]), str(loc["city"]), str(loc["area"])
print(f"sample location: governorate={gov!r} city={city!r} area={area!r}")
loc_map = tech.set_index("technician_id")[["governorate", "city", "area", "service_type"]]

checks = {"services_run": 0, "non_empty": 0, "duplicate_results": 0,
          "wrong_service": 0, "top_k_violations": 0, "tier_order_violations": 0,
          "score_out_of_range": 0}
for svc in sorted(tech["service_type"].unique()):
    out = recommender.recommend(tech, svc, governorate=gov, city=city, area=area,
                                predicted_price=300.0, top_k=5)
    checks["services_run"] += 1
    if out.empty:
        continue
    checks["non_empty"] += 1
    if out["technician_id"].duplicated().any():
        checks["duplicate_results"] += 1
    rows = loc_map.loc[out["technician_id"]]
    if (rows["service_type"] != svc).any():
        checks["wrong_service"] += 1
    if len(out) > 5:
        checks["top_k_violations"] += 1
    tiers = np.select(
        [rows["area"].eq(area) & rows["city"].eq(city) & rows["governorate"].eq(gov),
         rows["city"].eq(city) & rows["governorate"].eq(gov),
         rows["governorate"].eq(gov)],
        [3, 2, 1], default=0)
    if not pd.Series(tiers).is_monotonic_decreasing:
        checks["tier_order_violations"] += 1
    if not out["score"].between(0, 1).all():
        checks["score_out_of_range"] += 1
print(json.dumps(checks, indent=2))
print("\nNo ground-truth relevance labels (clicks/bookings) exist in the repository,")
print("so Precision@K / Recall@K / NDCG@K cannot be computed honestly.")
summary["recommender"] = checks
summary["recommender_metrics_note"] = "No ground-truth relevance labels -> P@K/R@K/NDCG not computable"

OUT_JSON.write_text(json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")
print(f"\nSummary written to {OUT_JSON.relative_to(ROOT)}")
