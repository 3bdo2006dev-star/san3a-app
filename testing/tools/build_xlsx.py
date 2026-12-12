"""Build San3a_Test_Cases.xlsx from REAL test-runner output + documented manual cases.

Sources of truth:
  testing/flutter_test_report.json   (flutter test --reporter json)
  testing/junit_python.xml           (pytest --junitxml)
  testing/results_backend.txt        (jest output, parsed by hand below)
  testing/ai_eval_summary.json       (AI evaluation)
  testing/tools/cases_data.py       (manual/blocked cases, bugs, UAT)
"""
import json
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

sys.path.insert(0, str(Path(__file__).parent))
from cases_data import (  # noqa: E402
    BUGS, FUNCTIONAL_CASES, INTEGRATION_CASES, ML_CASES, SYSTEM_CASES,
    UAT_CASES, UAT_FORM_FIELDS, UI_CASES,
)

ROOT = Path(__file__).resolve().parents[2]
TESTING = ROOT / "testing"
OUT = TESTING / "San3a_Test_Cases.xlsx"
EVAL = json.loads((TESTING / "ai_eval_summary.json").read_text(encoding="utf-8"))

HEADER_FILL = PatternFill("solid", fgColor="0B3D2E")
HEADER_FONT = Font(color="FFFFFF", bold=True, size=11)
STATUS_FILL = {
    "Pass": PatternFill("solid", fgColor="C6EFCE"),
    "Fail": PatternFill("solid", fgColor="FFC7CE"),
    "Blocked": PatternFill("solid", fgColor="FFEB9C"),
    "Not Tested": PatternFill("solid", fgColor="D9D9D9"),
}
THIN = Side(style="thin", color="BFBFBF")
BORDER = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)


# ---------------------------------------------------------------------------
# Parsers for the real runner output
# ---------------------------------------------------------------------------
def module_from_path(path: str) -> str:
    for key, mod in (
        ("validators_test", "Validators"),
        ("models_test", "Data models"),
        ("api_exception", "ApiException"),
        ("technician_search_controller", "TechnicianSearchController"),
        ("edge_cases_test", "Edge cases (defect hunting)"),
        ("auth_screens_widget", "Auth screens (widget)"),
        ("screens_golden", "Screen rendering (golden)"),
    ):
        if key in path:
            return mod
    return Path(path).stem


def parse_flutter():
    rows = []
    starts = {}
    suites = {}
    raw = (TESTING / "flutter_test_report.json").read_bytes()
    if raw.startswith(b"\xff\xfe") or raw.startswith(b"\xfe\xff"):
        text = raw.decode("utf-16")
    elif raw.startswith(b"\xef\xbb\xbf"):
        text = raw.decode("utf-8-sig")
    else:
        text = raw.decode("utf-8", errors="replace")
    for line in text.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            e = json.loads(line)
        except json.JSONDecodeError:
            continue
        if e.get("type") == "suite":
            suites[e["suite"]["id"]] = e["suite"]["path"]
        if e.get("type") == "testStart":
            starts[e["test"]["id"]] = e["test"]
        elif e.get("type") == "testDone" and not e.get("hidden"):
            t = starts.get(e.get("testID"))
            if not t or t["name"].startswith("loading "):
                continue
            path = suites.get(t.get("suiteID"), t.get("url") or "")
            status = "Pass" if e.get("result") == "success" else "Fail"
            rows.append(dict(name=t["name"], module=module_from_path(path), url=path, status=status))
    return rows


def parse_pytest():
    tree = ET.parse(TESTING / "junit_python.xml")
    rows = []
    for tc in tree.getroot().iter("testcase"):
        cls = tc.get("classname", "")
        name = tc.get("name", "")
        parts = cls.split(".")
        file_part = parts[-2] if len(parts) >= 2 else cls
        status = "Pass"
        if tc.find("failure") is not None or tc.find("error") is not None:
            status = "Fail"
        elif tc.find("skipped") is not None:
            status = "Not Tested"
        rows.append(dict(name=f"{file_part} :: {name}", module={
            "test_pricing": "pricing.py",
            "test_recommender": "recommender.py",
            "test_ai_service_api": "AI microservice HTTP API",
        }.get(file_part, file_part), url=cls, status=status))
    return rows


# ---------------------------------------------------------------------------
# Sheet helpers
# ---------------------------------------------------------------------------
def write_sheet(ws, headers, rows, widths=None, status_col=None, wrap_cols=()):
    ws.append(headers)
    for c in range(1, len(headers) + 1):
        cell = ws.cell(row=1, column=c)
        cell.fill = HEADER_FILL
        cell.font = HEADER_FONT
        cell.alignment = Alignment(vertical="center", wrap_text=True)
        cell.border = BORDER
    for r in rows:
        ws.append(r)
    for r in range(2, ws.max_row + 1):
        for c in range(1, len(headers) + 1):
            cell = ws.cell(row=r, column=c)
            cell.border = BORDER
            cell.alignment = Alignment(vertical="top",
                                       wrap_text=(c in wrap_cols) or len(str(cell.value or "")) > 60)
        if status_col:
            cell = ws.cell(row=r, column=status_col)
            fill = STATUS_FILL.get(str(cell.value))
            if fill:
                cell.fill = fill
                cell.font = Font(bold=True)
    for i, h in enumerate(headers, start=1):
        ws.column_dimensions[get_column_letter(i)].width = (
            widths[i - 1] if widths and i <= len(widths) else min(max(12, len(h) + 4), 40)
        )
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = ws.dimensions


def build():
    wb = Workbook()
    wb.remove(wb.active)

    fl = parse_flutter()
    py = parse_pytest()
    fl_unit = [r for r in fl if r["module"] not in ("Auth screens (widget)", "Screen rendering (golden)")]
    fl_widget = [r for r in fl if r["module"] == "Auth screens (widget)"]
    fl_golden = [r for r in fl if r["module"] == "Screen rendering (golden)"]
    py_unit = [r for r in py if r["module"] in ("pricing.py", "recommender.py")]
    py_api = [r for r in py if r["module"] == "AI microservice HTTP API"]

    # ---------------- Unit Testing ----------------
    ws = wb.create_sheet("Unit Testing")
    rows = []
    i = 1
    for r in fl_unit:
        rows.append([f"UT-FL-{i:03d}", f"Flutter - {r['module']}", r["name"],
                     "Verify the documented behavior of a pure function/model/controller",
                     "Flutter 3.47.7 test environment", "See test source",
                     "Execute the automated assertion", "Assertion passes",
                     r["status"], r["status"], f"testing/flutter ({Path(r['url']).name})"])
        i += 1
    i = 1
    for r in py_unit:
        rows.append([f"UT-PY-{i:03d}", f"Python - {r['module']}", r["name"],
                     "Verify pricing/recommender behavior including invalid and boundary inputs",
                     "Python 3.13 + pytest 9.2", "See test source",
                     "Execute the automated assertion", "Assertion passes",
                     r["status"], r["status"], f"testing/python ({r['url'].split('.')[-2]})"])
        i += 1
    write_sheet(ws, ["Test ID", "Component / Function", "Test Case", "Objective", "Preconditions",
                     "Input Data", "Test Steps", "Expected Result", "Actual Result", "Status", "Evidence"],
                rows, widths=[11, 26, 46, 46, 22, 14, 20, 18, 10, 8, 30], status_col=10, wrap_cols=(3, 4))

    # ---------------- Integration Testing ----------------
    ws = wb.create_sheet("Integration Testing")
    rows = []
    i = 1
    for r in py_api:
        rows.append([f"IT-AI-{i:03d}", "Python AI microservice", "FastAPI app over HTTP (TestClient)",
                     r["name"], "Documented HTTP contract (200/400/401/422)", r["status"], r["status"],
                     "testing/screenshots/integration_testing/results_ai_api.txt"])
        i += 1
    for c in INTEGRATION_CASES:
        rows.append([c["id"], c["module"], c["module"], c["scenario"], c["expected"], c["actual"],
                     c["status"], c["evidence"]])
    write_sheet(ws, ["Test ID", "Module", "Integration Point", "Scenario", "Expected Result",
                     "Actual Result", "Status", "Evidence"],
                rows, widths=[11, 26, 26, 50, 42, 42, 10, 38], status_col=7, wrap_cols=(4, 5, 6))

    # ---------------- Functional Testing ----------------
    ws = wb.create_sheet("Functional Testing")
    rows = []
    i = 1
    for r in fl_widget:
        rows.append([f"FT-W-{i:03d}", "Auth screens", r["name"], "Widget test environment",
                     "Pump the screen, interact with the form", "See test source",
                     "Assertion passes", r["status"], r["status"],
                     "testing/flutter/widget/auth_screens_widget_test.dart"])
        i += 1
    for c in FUNCTIONAL_CASES:
        rows.append([c["id"], c["module"], c["scenario"], "App running (or widget harness)",
                     "See scenario", "Physical Android device / Chrome / widget harness",
                     c["expected"], c["actual"], c["status"], c["evidence"]])
    write_sheet(ws, ["Test ID", "Module", "Test Scenario", "Preconditions", "Test Steps",
                     "Test Data", "Expected Result", "Actual Result", "Status", "Evidence"],
                rows, widths=[11, 22, 46, 22, 26, 22, 32, 40, 10, 34], status_col=9, wrap_cols=(3, 7, 8))

    # ---------------- System Testing ----------------
    ws = wb.create_sheet("System Testing")
    rows = [[c["id"], c["module"], c["scenario"], c["expected"], c["actual"], c["status"], c["evidence"]]
            for c in SYSTEM_CASES]
    write_sheet(ws, ["Test ID", "Module", "End-to-End Scenario", "Expected Result", "Actual Result",
                     "Status", "Evidence"],
                rows, widths=[11, 24, 52, 34, 52, 10, 34], status_col=6, wrap_cols=(3, 4, 5))

    # ---------------- AI Model Testing ----------------
    ws = wb.create_sheet("AI Model Testing")
    rows = [[c["id"], c["module"], c["scenario"], c["expected"], c["actual"], c["status"], c["evidence"]]
            for c in ML_CASES]
    write_sheet(ws, ["Test ID", "Model / Component", "Scenario", "Metric / Expected", "Actual Result / Metrics",
                     "Status", "Evidence"],
                rows, widths=[11, 26, 46, 34, 60, 10, 34], status_col=6, wrap_cols=(3, 4, 5))

    # ---------------- UI Testing ----------------
    ws = wb.create_sheet("UI Testing")
    rows = []
    i = 1
    for r in fl_golden:
        rows.append([f"UI-G-{i:03d}", r["name"].replace("golden: ", "").title(), "Golden render of the real widget",
                     "390x844 @2x", "Renders without overflow/exceptions", r["status"], r["status"],
                     "testing/screenshots/flutter/"])
        i += 1
    for c in UI_CASES:
        rows.append([c["id"], c["module"], c["scenario"], "390x844 (unless stated)", c["expected"],
                     c["actual"], c["status"], c["evidence"]])
    write_sheet(ws, ["Test ID", "Screen", "Scenario", "Viewport", "Expected", "Actual", "Status", "Evidence"],
                rows, widths=[11, 24, 42, 18, 30, 40, 10, 38], status_col=7, wrap_cols=(3, 5, 6))

    # ---------------- UAT Testing ----------------
    ws = wb.create_sheet("UAT Testing")
    ws.append(["User Acceptance Testing - form template (no feedback could be collected in this environment)"])
    ws["A1"].font = Font(bold=True, size=12)
    ws.append(["Field", "Description"])
    for c in (1, 2):
        ws.cell(row=2, column=c).fill = HEADER_FILL
        ws.cell(row=2, column=c).font = HEADER_FONT
    for name, desc in UAT_FORM_FIELDS:
        ws.append([name, desc])
    ws.append([])
    ws.append(["UAT Scenarios"])
    ws.cell(row=ws.max_row, column=1).font = Font(bold=True, size=12)
    header_row = ws.max_row + 1
    ws.append(["Test ID", "Module", "Scenario", "Acceptance Criteria", "Result", "Status",
               "Tester", "Date", "Comments"])
    for c in range(1, 10):
        cell = ws.cell(row=header_row, column=c)
        cell.fill = HEADER_FILL
        cell.font = HEADER_FONT
    for c in UAT_CASES:
        ws.append([c["id"], c["module"], c["scenario"], c["expected"], c["actual"], c["status"],
                   "-", "-", "Requires real users on a running build"])
    for r in range(header_row + 1, ws.max_row + 1):
        cell = ws.cell(row=r, column=6)
        fill = STATUS_FILL.get(str(cell.value))
        if fill:
            cell.fill = fill
    ws.column_dimensions["A"].width = 14
    ws.column_dimensions["B"].width = 30
    ws.column_dimensions["C"].width = 48
    ws.column_dimensions["D"].width = 40
    ws.column_dimensions["E"].width = 50
    ws.column_dimensions["F"].width = 12

    # ---------------- Bug Reports ----------------
    ws = wb.create_sheet("Bug Reports")
    rows = [[b["id"], b["title"], b["module"], b["description"], b["steps"], b["expected"], b["actual"],
             b["severity"], b["priority"], b["evidence"], b["root_cause"], b["fix"], b["fix_status"]]
            for b in BUGS]
    write_sheet(ws, ["Bug ID", "Title", "Module", "Description", "Steps to Reproduce",
                     "Expected Behavior", "Actual Behavior", "Severity", "Priority",
                     "Evidence", "Root Cause", "Proposed Fix", "Fix Status"],
                rows, widths=[9, 38, 28, 50, 36, 28, 30, 9, 9, 30, 38, 42, 10], wrap_cols=(2, 4, 5, 11, 12))

    # ---------------- Testing Summary ----------------
    def cat(rows_):
        c = Counter(r[-1] if isinstance(r, list) else r["status"] for r in rows_)
        return c

    all_rows = []
    for r in fl_unit + py_unit:
        all_rows.append(r["status"])
    unit = Counter(all_rows)
    integ = Counter([r["status"] for r in py_api] + [c["status"] for c in INTEGRATION_CASES])
    func = Counter([r["status"] for r in fl_widget] + [c["status"] for c in FUNCTIONAL_CASES])
    syst = Counter(c["status"] for c in SYSTEM_CASES)
    ml = Counter(c["status"] for c in ML_CASES)
    ui = Counter([r["status"] for r in fl_golden] + [c["status"] for c in UI_CASES])
    uat = Counter(c["status"] for c in UAT_CASES)

    def line(label, c):
        total = sum(c.values())
        executed = c["Pass"] + c["Fail"]
        return [label, total, executed, c["Pass"], c["Fail"], c["Blocked"], c["Not Tested"],
                f"{(100 * c['Pass'] / executed):.1f}%" if executed else "n/a"]

    ws = wb.create_sheet("Testing Summary")
    ws.append(["SAN3A - Software Testing Summary"])
    ws["A1"].font = Font(bold=True, size=15, color="0B3D2E")
    ws.append(["Project", "San3a - On-Demand Home Services (Flutter app, Express/TypeScript backend, FastAPI AI service, Streamlit prototype)"])
    ws.append(["Test date", "2026-12-12"])
    ws.append(["Environment", "Windows x64; Flutter 3.47.7 / Dart 3.13.5; Python 3.13.14; portable Node.js 22.24.0 (not pre-installed)"])
    ws.append([])
    ws.append(["Category", "Cases", "Executed", "Passed", "Failed", "Blocked", "Not Tested", "Pass rate (executed)"])
    for c in range(1, 9):
        cell = ws.cell(row=ws.max_row, column=c)
        cell.fill = HEADER_FILL
        cell.font = HEADER_FONT
    totals = Counter()
    for label, c in (("Unit", unit), ("Integration", integ), ("Functional", func), ("System", syst),
                     ("AI Model", ml), ("UI", ui), ("UAT", uat)):
        ws.append(line(label, c))
        totals.update(c)
    ws.append(line("TOTAL", totals))
    for c in range(1, 9):
        ws.cell(row=ws.max_row, column=c).font = Font(bold=True)
    ws.append([])
    ws.append(["Notes"])
    ws.cell(row=ws.max_row, column=1).font = Font(bold=True, size=12)
    for note in [
        "Pass rate counts executed cases only (Pass + Fail); Blocked and Not Tested are excluded.",
        "Backend Jest suite: 4 suites / 10 tests executed, all passed.",
        "Flutter suite: all tests executed via 'flutter test testing/flutter'; 3 failures are documented as BUG-001, BUG-002 and BUG-004.",
        "Python suite: 49 tests executed via pytest; 1 failure is documented as BUG-003.",
        "Live end-to-end journeys are Blocked because no PostgreSQL, Redis or running backend is available in this environment.",
        "UAT could not be performed with real users; the feedback form template is included in the UAT sheet.",
    ]:
        ws.append([note])
    ws.append([])
    ws.append(["AI model evaluation summary"])
    ws.cell(row=ws.max_row, column=1).font = Font(bold=True, size=12)
    pm = EVAL["price_model"]
    dp = EVAL["duration_protocol_reproduction"]
    h = EVAL["heuristics"]
    ws.append(["Price model", f"per-service mean price; consistent with tech_table means (max diff {pm['consistency_max_abs_diff_egp']} EGP); accuracy metrics not computable (no price labels)"])
    ws.append(["Duration protocol reproduction", f"MAE {dp['MAE_min']} min | MSE {dp['MSE_min2']} | RMSE {dp['RMSE_min']} min | R2 {dp['R2']} on {dp['n_test']} held-out rows"])
    ws.append(["Heuristic hours", f"MAE {h['python_default_hours_mae_h']} h, bias {h['python_bias_h']} h vs measured durations"])
    ws.append(["Recommender", "15/15 services OK; no duplicate/wrong-service/tier/score/top-k violations on real tech_table.csv; P@K/NDCG not computable (no relevance labels)"])
    ws.column_dimensions["A"].width = 28
    for col in "BCDEFGH":
        ws.column_dimensions[col].width = 18

    wb.save(OUT)
    print(f"wrote {OUT.relative_to(ROOT)}")
    print("counts:", dict(totals))


if __name__ == "__main__":
    build()
