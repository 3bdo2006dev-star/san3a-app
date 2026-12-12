"""Unit tests for the content-based technician recommender (recommender.py)."""
import numpy as np
import pandas as pd
import pytest

import recommender

COLS = [
    "technician_id", "technician_name", "service_type", "governorate", "city", "area",
    "n_jobs", "avg_rating", "bayes_rating", "avg_price", "avg_response",
]


def _tech(tid, svc="plumbing", gov="Beheira", city="Damanhour", area="El-Mahmoudeya",
          jobs=10, rating=4.5, bayes=4.4, price=250.0, response=15.0, name=None):
    return {
        "technician_id": tid,
        "technician_name": name or f"Tech {tid}",
        "service_type": svc,
        "governorate": gov,
        "city": city,
        "area": area,
        "n_jobs": jobs,
        "avg_rating": rating,
        "bayes_rating": bayes,
        "avg_price": price,
        "avg_response": response,
    }


def _df(rows):
    return pd.DataFrame(rows, columns=COLS)


class TestRecommend:
    def test_empty_pool_returns_empty(self):
        out = recommender.recommend(_df([_tech(1, svc="electrical")]), "plumbing")
        assert out.empty

    def test_only_requested_service_is_returned(self):
        df = _df([_tech(1), _tech(2, svc="electrical"), _tech(3)])
        out = recommender.recommend(df, "plumbing", top_k=5)
        assert set(out["technician_id"]) == {1, 3}

    def test_exact_area_ranks_above_city_and_governorate(self):
        df = _df([
            _tech(1, area="Other", bayes=4.9, price=250.0),
            _tech(2, area="Other", city="Other", bayes=4.9, price=250.0),
            _tech(3, area="El-Mahmoudeya", bayes=4.0, price=250.0),
        ])
        out = recommender.recommend(
            df, "plumbing", governorate="Beheira", city="Damanhour",
            area="El-Mahmoudeya", top_k=3,
        )
        assert out.iloc[0]["technician_id"] == 3

    def test_top_k_is_respected(self):
        df = _df([_tech(i) for i in range(10)])
        out = recommender.recommend(df, "plumbing", top_k=3)
        assert len(out) == 3

    def test_no_duplicate_technicians(self):
        df = _df([_tech(1), _tech(1), _tech(2)])
        out = recommender.recommend(df, "plumbing", top_k=5)
        assert out["technician_id"].is_unique

    def test_missing_predicted_price_uses_neutral_price_score(self):
        df = _df([_tech(1, price=100.0), _tech(2, price=900.0)])
        out = recommender.recommend(df, "plumbing", top_k=2)
        assert out["score"].notna().all()
        assert (out["score"] >= 0).all()

    def test_price_fit_prefers_closer_price(self):
        df = _df([_tech(1, price=100.0), _tech(2, price=500.0)])
        out = recommender.recommend(df, "plumbing", predicted_price=500.0, top_k=2)
        assert out.iloc[0]["technician_id"] == 2

    def test_no_governorate_does_not_drop_candidates(self):
        df = _df([_tech(1, gov="Cairo"), _tech(2, gov="Giza")])
        out = recommender.recommend(df, "plumbing", top_k=5)
        assert len(out) == 2

    def test_governorate_filter_excludes_other_governorates(self):
        df = _df([_tech(1, gov="Beheira"), _tech(2, gov="Cairo")])
        out = recommender.recommend(df, "plumbing", governorate="Beheira", top_k=5)
        assert set(out["technician_id"]) == {1}

    def test_works_without_area_column(self):
        df = _df([_tech(1), _tech(2)]).drop(columns=["area"])
        out = recommender.recommend(
            df, "plumbing", governorate="Beheira", city="Damanhour", top_k=2
        )
        assert len(out) == 2

    def test_scores_within_zero_one(self):
        df = _df([_tech(i, bayes=4.0 + i / 10, price=200.0 + i * 20, response=5.0 + i)
                  for i in range(5)])
        out = recommender.recommend(
            df, "plumbing", governorate="Beheira", predicted_price=260.0, top_k=5
        )
        assert ((out["score"] >= 0) & (out["score"] <= 1)).all()

    def test_mixed_service_types_and_nan_values_do_not_crash(self):
        rows = [_tech(1), _tech(2, svc="cleaning")]
        rows[0]["avg_response"] = np.nan
        out = recommender.recommend(_df(rows), "plumbing", top_k=5)
        assert len(out) == 1
