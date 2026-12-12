"""Generate the AI-evaluation charts from REAL evaluation output."""
import json
from pathlib import Path

import joblib
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import pandas as pd  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "testing" / "screenshots" / "ai_models"
SUMMARY = json.loads((ROOT / "testing" / "ai_eval_summary.json").read_text(encoding="utf-8"))


def chart_actual_hours() -> Path:
    hours = pd.Series(SUMMARY["heuristics"]["actual_mean_hours"]).sort_values()
    fig, ax = plt.subplots(figsize=(8, 5))
    hours.plot(kind="barh", ax=ax, color="#0F766E")
    ax.set_xlabel("Mean job duration (hours) - 296,377 dataset rows")
    ax.set_title("Measured mean duration per service")
    fig.tight_layout()
    out = SHOTS / "chart_actual_hours.png"
    fig.savefig(out, dpi=150)
    plt.close(fig)
    return out


def chart_price_consistency() -> Path:
    art = joblib.load(ROOT / "dataset" / "srs dataset" / "models" / "price_model.joblib")
    tech = pd.read_csv(ROOT / "dataset" / "srs dataset" / "models" / "tech_table.csv")
    services = art["categories"]["service_type"]
    X = pd.DataFrame(0, index=range(len(services)),
                     columns=[f"service_type_{s}" for s in services])
    for i, s in enumerate(services):
        X.iloc[i, X.columns.get_loc(f"service_type_{s}")] = 1
    pred = pd.Series(art["model"].predict(X[art["feature_cols"]]), index=services)
    actual = tech.groupby("service_type")["avg_price"].mean()
    lo, hi = 0, max(pred.max(), actual.max()) * 1.1
    fig, ax = plt.subplots(figsize=(6.5, 6))
    ax.scatter(actual, pred, color="#0F766E", zorder=3)
    ax.plot([lo, hi], [lo, hi], "--", color="#94A3B8", label="identity")
    for s in services:
        ax.annotate(s, (actual[s], pred[s]), fontsize=6, xytext=(3, 3),
                    textcoords="offset points")
    ax.set_xlabel("tech_table.csv mean avg_price (EGP)")
    ax.set_ylabel("price_model.joblib prediction (EGP)")
    ax.set_title("Price model predictions vs technician table means")
    ax.legend()
    fig.tight_layout()
    out = SHOTS / "chart_price_model_consistency.png"
    fig.savefig(out, dpi=150)
    plt.close(fig)
    return out


if __name__ == "__main__":
    SHOTS.mkdir(parents=True, exist_ok=True)
    for p in (chart_actual_hours(), chart_price_consistency()):
        print("wrote", p.relative_to(ROOT))
