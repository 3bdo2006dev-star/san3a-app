"""Integration tests for the FastAPI AI microservice (ai_service/main.py) over HTTP.

Uses FastAPI's TestClient (in-process HTTP) - no server, DB or Redis required.
Run: python -m pytest testing/python/test_ai_service_api.py -v
"""
import pytest
from fastapi.testclient import TestClient

from ai_service.main import app, INTERNAL_API_KEY

client = TestClient(app)
HEADERS = {"X-Internal-API-Key": INTERNAL_API_KEY}


def _candidate(tid, name, svc="plumbing", gov="Beheira", city="Damanhour",
              area="El-Mahmoudeya", jobs=10, rating=4.5, price=250, response=15):
    return {
        "technician_id": tid, "technician_name": name, "service_type": svc,
        "governorate": gov, "city": city, "area": area, "n_jobs": jobs,
        "avg_rating": rating, "avg_price": price, "avg_response": response,
    }


class TestHealth:
    def test_health_reports_loaded_state(self):
        r = client.get("/internal/ai/health")
        assert r.status_code == 200
        body = r.json()
        assert body["status"] == "ok"
        assert len(body["supported_services"]) == 15
        assert body["tech_table_rows"] == 20000
        assert body["model_mode"] in {"price_joblib", "duration_joblib", "heuristic"}
        assert body["model_version"]


class TestQuoteEndpoint:
    def test_requires_internal_key(self):
        r = client.post("/internal/ai/quote", json={"service_type": "plumbing"})
        assert r.status_code == 401

    def test_valid_quote_is_internally_consistent(self):
        r = client.post("/internal/ai/quote", headers=HEADERS,
                        json={"service_type": "plumbing"})
        assert r.status_code == 200
        q = r.json()
        assert q["hourly_rate_egp"] == 160.0
        assert q["commission_rate"] == 0.15
        assert q["total_egp"] == pytest.approx(q["labor_egp"] + q["commission_egp"], abs=0.02)
        assert q["total_low_egp"] <= q["total_egp"] <= q["total_high_egp"]
        assert q["predicted_hours"] > 0

    def test_unknown_service_returns_400(self):
        r = client.post("/internal/ai/quote", headers=HEADERS,
                        json={"service_type": "rocket_science"})
        assert r.status_code == 400

    def test_validation_errors_return_422(self):
        assert client.post("/internal/ai/quote", headers=HEADERS,
                           json={"service_type": "p"}).status_code == 422
        assert client.post("/internal/ai/quote", headers=HEADERS,
                           json={"service_type": "plumbing",
                                 "complexity_factor": 5}).status_code == 422

    def test_complexity_factor_scales_hours(self):
        base = client.post("/internal/ai/quote", headers=HEADERS,
                           json={"service_type": "cleaning"}).json()
        harder = client.post("/internal/ai/quote", headers=HEADERS,
                             json={"service_type": "cleaning",
                                   "complexity_factor": 2.0}).json()
        assert harder["predicted_hours"] > base["predicted_hours"]


class TestRecommendEndpoint:
    def test_ranks_candidates_and_respects_top_k(self):
        payload = {
            "service_type": "plumbing",
            "governorate": "Beheira", "city": "Damanhour", "area": "El-Mahmoudeya",
            "predicted_price": 300,
            "top_k": 2,
            "candidates": [
                _candidate(1, "Far Tech", area="Other", price=900, response=40),
                _candidate(2, "Near Tech", price=300, response=10),
                _candidate(3, "Mid Tech", city="Other", price=300, response=10),
            ],
        }
        r = client.post("/internal/ai/recommend", headers=HEADERS, json=payload)
        assert r.status_code == 200
        body = r.json()
        recs = body["recommendations"]
        assert body["service_type"] == "plumbing"
        assert len(recs) == 2
        assert recs[0]["technician_id"] == "2"
        # per-record service_type is not part of the Python response contract;
        # the Express backend adds it when merging (see ai.service.ts).
        assert all(0 <= x["score"] <= 1 for x in recs)

    def test_empty_candidates_returns_empty_list(self):
        r = client.post("/internal/ai/recommend", headers=HEADERS,
                        json={"service_type": "plumbing", "candidates": []})
        assert r.status_code == 200
        assert r.json()["recommendations"] == []

    def test_top_k_out_of_range_returns_422(self):
        r = client.post("/internal/ai/recommend", headers=HEADERS,
                        json={"service_type": "plumbing", "top_k": 25})
        assert r.status_code == 422


class TestDiagnoseEndpoint:
    def test_arabic_plumbing_problem(self):
        r = client.post("/internal/ai/diagnose", headers=HEADERS,
                        json={"problem_text": "في تسريب مية جامد من ماسورة حوض المطبخ"})
        assert r.status_code == 200
        d = r.json()["diagnosis"]
        assert d["service_type"] == "plumbing"
        assert d["urgency"] == "normal"
        assert d["advice_ar"]
        assert d["confidence"] >= 0.45
        assert r.json()["quote"]["total_egp"] > 0

    def test_urgent_english_electrical_problem(self):
        r = client.post("/internal/ai/diagnose", headers=HEADERS,
                        json={"problem_text": "Electrical socket sparked and tripped breaker urgent"})
        assert r.status_code == 200
        d = r.json()["diagnosis"]
        assert d["service_type"] == "electrical"
        assert d["urgency"] == "high"
        assert d["complexity_factor"] == 1.25

    def test_short_problem_text_returns_422(self):
        r = client.post("/internal/ai/diagnose", headers=HEADERS,
                        json={"problem_text": "ab"})
        assert r.status_code == 422

    def test_unknown_language_defaults_to_electrical_with_low_confidence(self):
        r = client.post("/internal/ai/diagnose", headers=HEADERS,
                        json={"problem_text": "zzzz qqqq"})
        assert r.status_code == 200
        d = r.json()["diagnosis"]
        assert d["service_type"] == "electrical"
        assert d["confidence"] == 0.45
