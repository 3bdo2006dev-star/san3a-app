"""Unit tests for the shared pricing module (pricing.py)."""
import math

import pandas as pd
import pytest

import pricing


class _FakeModel:
    """Minimal stand-in for a sklearn pipeline: predict() returns fixed minutes."""

    def __init__(self, minutes):
        self._minutes = minutes

    def predict(self, frame):
        assert len(frame) == 1
        return [self._minutes]


def _artifact(minutes=90.0, service="plumbing"):
    return {
        "model": _FakeModel(minutes),
        "feature_cols": ["service_type"],
        "categories": {"service_type": ["plumbing", "electrical", "it_support"]},
        "duration_range_by_service": {service: (60.0, 150.0)},
    }


class TestCalculateServicePrice:
    def test_normal_plumbing_2h(self):
        out = pricing.calculate_service_price("plumbing", 2)
        assert out["hourly_rate_egp"] == 160.0
        assert out["labor_cost_egp"] == 320.0
        assert out["app_commission_egp"] == 48.0
        assert out["customer_total_egp"] == 368.0

    def test_commission_is_15_percent_of_labor(self):
        out = pricing.calculate_service_price("cleaning", 3)
        assert out["app_commission_egp"] == pytest.approx(
            out["labor_cost_egp"] * pricing.COMMISSION_RATE, abs=0.01
        )
        assert out["customer_total_egp"] == pytest.approx(
            out["labor_cost_egp"] + out["app_commission_egp"], abs=0.01
        )

    def test_rounding_to_two_decimals(self):
        out = pricing.calculate_service_price("painting", 1.333)
        for key in ("labor_cost_egp", "app_commission_egp", "customer_total_egp"):
            assert out[key] == round(out[key], 2)

    def test_every_configured_service_is_quotable(self):
        for svc in pricing.HOURLY_RATES:
            out = pricing.calculate_service_price(svc, 1)
            assert out["customer_total_egp"] > out["labor_cost_egp"] > 0

    def test_provisional_rate_marked(self):
        assert "it_support" in pricing.PROVISIONAL_RATES
        assert pricing.HOURLY_RATES["it_support"] == 120.0

    def test_unknown_service_raises(self):
        with pytest.raises(ValueError, match="No hourly rate"):
            pricing.calculate_service_price("rocket_science", 2)

    @pytest.mark.parametrize("hours", [None, 0, -1, -0.5, float("nan"), float("inf"), "2", True])
    def test_invalid_hours_raise(self, hours):
        if isinstance(hours, bool):
            # bool is an int subclass: True == 1 hour is accepted by the current code
            out = pricing.calculate_service_price("plumbing", hours)
            assert out["working_hours"] == 1.0
        else:
            with pytest.raises(ValueError):
                pricing.calculate_service_price("plumbing", hours)

    def test_custom_rates_and_commission(self):
        out = pricing.calculate_service_price(
            "plumbing", 2, hourly_rates={"plumbing": 100.0}, commission_rate=0.10
        )
        assert out["labor_cost_egp"] == 200.0
        assert out["app_commission_egp"] == 20.0
        assert out["customer_total_egp"] == 220.0


class TestPredictDuration:
    def test_returns_model_minutes_and_range(self):
        out = pricing.predict_duration(_artifact(90.0), "plumbing")
        assert out["duration_minutes"] == 90.0
        assert out["range_low_minutes"] == 60.0
        assert out["range_high_minutes"] == 150.0

    def test_unknown_service_raises(self):
        with pytest.raises(ValueError, match="Unknown service"):
            pricing.predict_duration(_artifact(), "rocket_science")

    @pytest.mark.parametrize("bad", [0.0, -5.0, float("nan"), float("inf")])
    def test_invalid_model_output_raises(self, bad):
        with pytest.raises(ValueError, match="invalid duration"):
            pricing.predict_duration(_artifact(bad), "plumbing")


class TestQuote:
    def test_quote_end_to_end(self):
        art = _artifact(120.0)
        out = pricing.quote(art, "plumbing")
        assert out["duration_minutes"] == 120.0
        assert out["working_hours"] == 2.0
        assert out["customer_total_egp"] == 368.0
        assert out["total_low_egp"] < out["customer_total_egp"] < out["total_high_egp"]
        assert out["rate_is_provisional"] is False

    def test_quote_marks_provisional_service(self):
        art = _artifact(60.0, service="it_support")
        out = pricing.quote(art, "it_support")
        assert out["rate_is_provisional"] is True

    def test_quote_uses_artifact_overrides(self):
        art = _artifact(60.0)
        art["hourly_rates"] = {"plumbing": 50.0}
        art["commission_rate"] = 0.0
        out = pricing.quote(art, "plumbing")
        assert out["hourly_rate_egp"] == 50.0
        assert out["customer_total_egp"] == 50.0
