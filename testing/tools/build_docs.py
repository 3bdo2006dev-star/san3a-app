"""Build the DOCX chapter, bug report, PDF summary and README_Testing.md.

All numbers are injected from REAL runner output (see build_xlsx parsers).
"""
import json
import sys
from collections import Counter
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Inches, Pt, RGBColor

sys.path.insert(0, str(Path(__file__).parent))
from cases_data import (  # noqa: E402
    BUGS, FUNCTIONAL_CASES, INTEGRATION_CASES, ML_CASES, SYSTEM_CASES,
    UAT_CASES, UAT_FORM_FIELDS, UI_CASES,
)
from build_xlsx import parse_flutter, parse_pytest  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
TESTING = ROOT / "testing"
SHOTS = TESTING / "screenshots"
EVAL = json.loads((TESTING / "ai_eval_summary.json").read_text(encoding="utf-8"))
PM = EVAL["price_model"]
DP = EVAL["duration_protocol_reproduction"]
HE = EVAL["heuristics"]
TT = EVAL["tech_table"]
RC = EVAL["recommender"]


# ---------------------------------------------------------------------------
# Real counts
# ---------------------------------------------------------------------------
def compute_counts():
    fl = parse_flutter()
    py = parse_pytest()
    fl_unit = [r["status"] for r in fl if r["module"] not in ("Auth screens (widget)", "Screen rendering (golden)")]
    fl_widget = [r["status"] for r in fl if r["module"] == "Auth screens (widget)"]
    fl_golden = [r["status"] for r in fl if r["module"] == "Screen rendering (golden)"]
    py_unit = [r["status"] for r in py if r["module"] in ("pricing.py", "recommender.py")]
    py_api = [r["status"] for r in py if r["module"] == "AI microservice HTTP API"]
    cats = {
        "Unit": Counter(fl_unit + py_unit),
        "Integration": Counter(py_api + [c["status"] for c in INTEGRATION_CASES]),
        "Functional": Counter(fl_widget + [c["status"] for c in FUNCTIONAL_CASES]),
        "System": Counter(c["status"] for c in SYSTEM_CASES),
        "AI Model": Counter(c["status"] for c in ML_CASES),
        "UI": Counter(fl_golden + [c["status"] for c in UI_CASES]),
        "UAT": Counter(c["status"] for c in UAT_CASES),
    }
    total = Counter()
    for c in cats.values():
        total.update(c)
    return cats, total


CATS, TOTAL = compute_counts()
EXECUTED = TOTAL["Pass"] + TOTAL["Fail"]
PASS_RATE = 100 * TOTAL["Pass"] / EXECUTED if EXECUTED else 0


# ---------------------------------------------------------------------------
# DOCX helpers
# ---------------------------------------------------------------------------
def h(doc, text, level=1):
    return doc.add_heading(text, level=level)


def p(doc, text, bold=False, italic=False, size=None, align=None):
    par = doc.add_paragraph()
    run = par.add_run(text)
    run.bold = bold
    run.italic = italic
    if size:
        run.font.size = Pt(size)
    if align:
        par.alignment = align
    return par


def bullet(doc, text, bold_prefix=None):
    par = doc.add_paragraph(style="List Bullet")
    if bold_prefix:
        r = par.add_run(bold_prefix)
        r.bold = True
    par.add_run(text)
    return par


def table(doc, headers, rows, font_size=8.5):
    t = doc.add_table(rows=1, cols=len(headers))
    t.style = "Table Grid"
    hdr = t.rows[0].cells
    for i, head in enumerate(headers):
        hdr[i].text = ""
        run = hdr[i].paragraphs[0].add_run(head)
        run.bold = True
        run.font.size = Pt(font_size)
    for row in rows:
        cells = t.add_row().cells
        for i, val in enumerate(row):
            cells[i].text = ""
            run = cells[i].paragraphs[0].add_run(str(val))
            run.font.size = Pt(font_size)
    doc.add_paragraph()
    return t


def figure(doc, path, caption, width_in=5.4):
    path = Path(path)
    if not path.exists():
        p(doc, f"[Figure not available: {path.name}]", italic=True)
        return
    doc.add_picture(str(path), width=Inches(width_in))
    doc.paragraphs[-1].alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap = doc.add_paragraph()
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = cap.add_run(caption)
    run.italic = True
    run.font.size = Pt(9)


def caption_table(doc, number, title):
    par = doc.add_paragraph()
    run = par.add_run(f"Table {number}: {title}")
    run.bold = True
    run.font.size = Pt(9)


def caption_text(prefix, number, title):
    return f"{prefix} {number}: {title}"


# ---------------------------------------------------------------------------
# Chapter 5
# ---------------------------------------------------------------------------
def build_chapter():
    doc = Document()
    for section in doc.sections:
        section.left_margin = section.right_margin = Inches(0.9)
        section.top_margin = section.bottom_margin = Inches(0.8)

    h(doc, "Chapter 5: Software Testing and Validation", 0)
    p(doc, "San3a - On-Demand Home Services Platform", bold=True, align=WD_ALIGN_PARAGRAPH.CENTER)
    p(doc, "Software Testing Documentation prepared for the graduation project report",
      italic=True, align=WD_ALIGN_PARAGRAPH.CENTER)
    p(doc, f"Test execution date: 12 December 2026 | Environment: Windows x64, "
           f"Flutter 3.47.7, Python 3.13.14, Node.js 22.24.0", align=WD_ALIGN_PARAGRAPH.CENTER)

    # 5.1 ----------------------------------------------------------------
    h(doc, "5.1 Introduction")
    p(doc, "This chapter documents the verification and validation activities carried out on the San3a "
           "platform. San3a is a service marketplace that connects customers with skilled technicians and "
           "adds AI-assisted price estimation, problem diagnosis and technician recommendation. The "
           "system under test is composed of four independently testable parts: the Flutter mobile/web "
           "application (lib/, 100+ Dart source files), the Express/TypeScript backend with PostgreSQL "
           "and Redis (backend/), the FastAPI AI microservice that wraps the shared pricing and "
           "recommendation modules (ai_service/main.py, pricing.py, recommender.py), and the shipped "
           "machine-learning artifacts (price_model.joblib and tech_table.csv under "
           "dataset/srs dataset/models/).")
    p(doc, "The testing process followed four principles. First, the project was inspected before any "
           "test was written, so that only functions and features that actually exist were tested. "
           "Second, every reported result comes from a real execution; no metric, screenshot or user "
           "feedback was invented. Third, anything that could not be executed is reported as Blocked or "
           "Not Tested together with the reason. Fourth, existing application code was not modified: new "
           "test suites were added under testing/ only, and every defect found is documented with a "
           "proposed fix instead of being silently patched.")
    p(doc, "At the beginning of the work the repository contained no Flutter tests and no Python tests. "
           "It did contain a Jest suite for the backend (4 files, 10 tests) and a training notebook with "
           "documented evaluation metrics. This chapter therefore covers both the pre-existing backend "
           "suite (executed as-is) and the new Flutter and Python suites written for this report.")

    # 5.2 ----------------------------------------------------------------
    h(doc, "5.2 Testing Strategy")
    p(doc, "Testing was organised in levels that mirror the architecture: unit tests for pure logic, "
           "integration tests for communication between components, functional tests for the user-facing "
           "screens, system tests for complete scenarios, AI model evaluation for the ML components, UI "
           "rendering tests, and User Acceptance Testing. The strategy is summarised in Table 5.1.")
    caption_table(doc, "5.1", "Test levels, tools and scope")
    table(doc,
          ["Level", "Tool / runner", "Scope", "Result"],
          [["Unit", "flutter test, pytest", "Validators, JSON models, ApiException, search controller, pricing.py, recommender.py",
            f"{sum(CATS['Unit'].values())} cases: {CATS['Unit']['Pass']} passed, {CATS['Unit']['Fail']} failed"],
           ["Integration", "pytest + FastAPI TestClient, Jest", "AI microservice HTTP endpoints, backend modules, Flutter controller/repository",
            f"{sum(CATS['Integration'].values())} cases: {CATS['Integration']['Pass']} passed, {CATS['Integration']['Blocked']} blocked"],
           ["Functional", "flutter test (widget tests), manual", "Login, registration, validation, home, categories, search, AI diagnosis",
            f"{sum(CATS['Functional'].values())} cases: {CATS['Functional']['Pass']} passed, {CATS['Functional']['Fail']} failed, {CATS['Functional']['Blocked']} blocked"],
           ["System", "Manual / browser", "End-to-end journeys and the running web build",
            f"{sum(CATS['System'].values())} cases: {CATS['System']['Pass']} passed, {CATS['System']['Blocked']} blocked"],
           ["AI model", "pytest, scikit-learn, pandas", "Price model artifact, reproduced duration protocol, recommender invariants, heuristic hours",
            f"{sum(CATS['AI Model'].values())} cases: {CATS['AI Model']['Pass']} passed, {CATS['AI Model']['Fail']} failed, {CATS['AI Model']['Not Tested']} not tested"],
           ["UI", "flutter golden capture", "Rendering of 12 real screens at 390x844",
            f"{sum(CATS['UI'].values())} cases: {CATS['UI']['Pass']} passed, {CATS['UI']['Fail']} failed"],
           ["UAT", "Human testers", "Usability scenarios for customers and technicians",
            f"{sum(CATS['UAT'].values())} cases: all Not Tested (no users available)"]],
          font_size=8)
    p(doc, "The following tools and versions were used: Flutter 3.47.7 / Dart 3.13.5, Python 3.13.14 with "
           "pytest 9.2.0, pandas 2.3.x, scikit-learn 1.10.0, FastAPI 0.168.0 (TestClient), Node.js 22.24.0 with "
           "Jest 29.7 / ts-jest (the backend dependencies were installed with npm ci), openpyxl, python-docx, "
           "reportlab and matplotlib for the documentation artifacts.")
    p(doc, "Entry criteria for a test case were an implemented feature or an importable function with a "
           "defined contract. Exit criteria for a test level were full execution of the planned cases or an "
           "explicit Blocked/Not Tested record with a reason. The evidence policy was: automated runners' raw "
           "output files (testing/results_*.txt, testing/flutter_test_report.json, testing/junit_python.xml) and "
           "real rendered screenshots (testing/screenshots/).")

    # 5.3 ----------------------------------------------------------------
    h(doc, "5.3 Unit Testing")
    p(doc, "Unit testing focused on pure, deterministic logic: form validation, JSON parsing of the data "
           "models, error translation and the search state machine in Flutter; and the pricing formula, "
           "duration prediction guards and the content-based recommender in Python. Normal, invalid, empty "
           "and boundary inputs were included (empty strings, malformed e-mails, non-Egyptian phone "
           "numbers, NaN and infinite hours, negative durations, empty candidate pools, missing columns).")
    caption_table(doc, "5.2", "Unit test suites and outcomes")
    table(doc,
          ["Suite", "Component", "Cases", "Passed", "Failed"],
          [["testing/flutter/unit/validators_test.dart", "Validators", 21, 21, 0],
           ["testing/flutter/unit/models_test.dart", "Data models", 15, 15, 0],
           ["testing/flutter/unit/api_exception_test.dart", "ApiException", 6, 6, 0],
           ["testing/flutter/unit/technician_search_controller_test.dart", "TechnicianSearchController", 6, 6, 0],
           ["testing/flutter/unit/edge_cases_test.dart", "Defect-hunting edge cases", 4, 2, 2],
           ["testing/python/test_pricing.py", "pricing.py", 24, 24, 0],
           ["testing/python/test_recommender.py", "recommender.py", 12, 11, 1]],
          font_size=8.5)
    p(doc, "Representative unit test cases are listed in Table 5.3. The two Flutter failures and the single "
           "Python failure are real defects, documented in Section 5.11 (BUG-001, BUG-002 and BUG-003).")
    caption_table(doc, "5.3", "Representative unit test cases")
    table(doc,
          ["ID", "Component", "Input", "Expected", "Actual", "Status"],
          [["UT-FL-001", "Validators.isEmail", "user@example.com", "true", "true", "Pass"],
           ["UT-FL-002", "Validators.isEmail", "user@domain (no TLD)", "false", "false", "Pass"],
           ["UT-FL-003", "Validators.isPhone", "+20 106-463-4660", "true after normalization", "true", "Pass"],
           ["UT-FL-004", "Validators.phone", "01312345678 (bad prefix)", "invalid-phone message", "invalid-phone message", "Pass"],
           ["UT-FL-005", "Validators.password", "abcdefgh (no digit)", "weak-password message", "weak-password message", "Pass"],
           ["UT-FL-006", "AiQuote.fromJson", "empty map", "safe defaults", "safe defaults", "Pass"],
           ["UT-FL-007", "Technician.fromJson", "status 'verified'", "isVerified == true", "isVerified == false", "Fail (BUG-002)"],
           ["UT-FL-008", "ServiceCategory.fromJson", "name 'Package delivery'", "not ac_repair", "ac_repair", "Fail (BUG-001)"],
           ["UT-PY-001", "calculate_service_price", "plumbing, 2 h", "368.00 EGP total", "368.00 EGP", "Pass"],
           ["UT-PY-002", "calculate_service_price", "hours = NaN / inf / 0 / -1", "ValueError", "ValueError", "Pass"],
           ["UT-PY-003", "predict_duration", "unknown service", "ValueError", "ValueError", "Pass"],
           ["UT-PY-004", "recommend", "duplicate technician rows", "unique technicians", "duplicate returned", "Fail (BUG-003)"]],
          font_size=8)

    # 5.4 ----------------------------------------------------------------
    h(doc, "5.4 Integration Testing")
    p(doc, "Integration testing verified that components exchange data correctly. Three integration points "
           "could be executed in this environment:")
    bullet(doc, " the FastAPI AI microservice was exercised over HTTP with FastAPI's TestClient: health, quote, "
                "recommend and diagnose endpoints, including authentication with the internal API key, 400/401/422 "
                "error paths, empty candidate lists and out-of-range parameters;", bold_prefix="AI microservice (13 cases):")
    bullet(doc, " the pre-existing Jest suite executed all 4 backend test files (10 tests) against an in-memory "
                "PostgreSQL and Redis double: authentication/OTP/refresh-rotation/RBAC, concurrent booking "
                "acceptance, payment webhooks, private file access, chat authorization, WebSocket JWT and the AI "
                "module's TypeScript fallback;", bold_prefix="Backend (10 tests):")
    bullet(doc, " TechnicianSearchController was driven with a fake HomeRepository to verify the Flutter "
                "state layer reacts correctly to repository success and failure.", bold_prefix="Flutter state/repository:")
    p(doc, "Four integration points could not be executed because the environment has no running PostgreSQL, "
           "Redis or Express backend: live Flutter-to-API calls, backend-to-Python-AI over the network, "
           "backend-to-PostgreSQL queries and backend-to-Redis storage. They are recorded as Blocked with that "
           "reason rather than marked as passed.")
    p(doc, "One integration detail is worth recording: the Python /internal/ai/recommend response does not "
           "repeat service_type inside every recommendation record (it is present at the top level), and the "
           "Express layer adds it while merging. This is consistent with the code but should be kept in mind "
           "when consuming the Python API directly.")

    # 5.5 ----------------------------------------------------------------
    h(doc, "5.5 Functional Testing")
    p(doc, "Functional testing exercised every implemented customer-facing flow that can run without a "
           "backend: the language selector, onboarding, role selection, welcome/auth screens, login and "
           "registration validation, the home shell, categories, search and the AI diagnosis screen. Login "
           "and registration were tested as widgets inside a MaterialApp with the real validators.")
    p(doc, "Table 5.4 summarises the functional cases; the complete list (23 cases) is in the Functional "
           "Testing sheet of San3a_Test_Cases.xlsx.")
    caption_table(doc, "5.4", "Functional test results (summary)")
    table(doc,
          ["Module", "Cases", "Passed", "Failed", "Blocked", "Not tested"],
          [["Auth widgets (login/register)", 6, 6, 0, 0, 0],
           ["Screens and flows (manual/golden)", 11, 10, 1, 0, 0],
           ["Live backend flows (registration, booking)", 2, 0, 0, 2, 0],
           ["Cart", 1, 0, 0, 0, 1]],
          font_size=8.5)
    p(doc, "The widget tests confirmed that both forms reject empty input with the expected messages, that "
           "an invalid identifier and short password produce the right field errors, and that a mismatching "
           "confirmation password is detected. The categories screen produced a layout overflow (BUG-004). "
           "The cart case is marked Not Tested because no cart module exists in the Flutter source; the "
           "registration and booking flows are Blocked because they require the running backend.")

    doc.add_page_break()
    h(doc, "5.6 System Testing")
    p(doc, "System testing treats the application as one integrated system. The web build of the Flutter "
           "application was compiled (59.6 s) and served locally, and the application was opened in a real "
           "browser: it booted through the splash screen and displayed the language selection screen. A full "
           "customer journey (register, verify OTP, log in, browse, book) and the provider journey could not "
           "be executed because they require the Express backend together with PostgreSQL and Redis, which "
           "are not available in this environment; they are recorded as Blocked. Static analysis "
           "(flutter analyze) reported no errors and no warnings, with 29 informational lints (e.g., "
           "prefer_const_constructors).")
    caption_table(doc, "5.5", "System test scenarios")
    table(doc,
          ["ID", "Scenario", "Result"],
          [[c["id"], c["scenario"], c["status"] + (" - " + c["actual"] if c["status"] != "Pass" else "")] for c in SYSTEM_CASES],
          font_size=8)

    # 5.7 ----------------------------------------------------------------
    h(doc, "5.7 AI Model Testing and Evaluation")
    p(doc, "The AI subsystem contains two distinct things that must not be confused: a trained "
           "machine-learning artifact (price_model.joblib, a linear per-service mean model) and a "
           "content-based recommendation algorithm (recommender.py) that ranks technicians with a weighted "
           "score (0.40 rating + 0.25 location + 0.20 price fit + 0.15 speed). The recommender is not a "
           "trained model, so classification accuracy would be meaningless for it; and because the "
           "repository contains no ground-truth relevance labels, Precision@K, Recall@K and NDCG@K cannot "
           "be computed honestly either. What can be verified is its behaviour on the real technician table.")
    h(doc, "5.7.1 Price prediction model", 2)
    p(doc, f"The only shipped artifact is price_model.joblib. Inspection shows a LinearRegression with 14 "
           f"one-hot service features, an uncertainty interval of -183.22/+200.67 EGP and the name "
           f"'per-service mean'. Its predictions reproduce the per-service mean avg_price of "
           f"tech_table.csv almost exactly (maximum absolute difference {PM['consistency_max_abs_diff_egp']} EGP, "
           f"mean {PM['consistency_mean_abs_diff_egp']} EGP across 15 services; Figure 5.13). "
           f"MAE, MSE, RMSE and R² for price prediction are Not Tested: the 300,000-row dataset contains no "
           f"per-job price labels, so any such number would have to be fabricated.")
    figure(doc, SHOTS / "ai_models" / "chart_price_model_consistency.png",
           caption_text("Figure", "5.13", "Price model predictions versus technician-table mean prices (EGP)."))
    h(doc, "5.7.2 Duration model", 2)
    p(doc, f"pricing.quote depends on duration_model.joblib, which is absent from this checkout "
           f"(only price_model.joblib is present), so the deployed duration model is Blocked and cannot be "
           f"tested. To validate the documented methodology independently, the notebook protocol was "
           f"reproduced from the raw dataset: rows with an invalid duration were dropped (300,000 -> 296,377), "
           f"an 80/20 technician-grouped split with seed 42 was used (237,267 train rows / 16,000 technicians; "
           f"{DP['n_test']:,} test rows / 4,000 technicians), per-service outlier caps were computed on the "
           f"training rows only, and an equivalent per-service-mean model was refitted on the training split "
           f"and evaluated on the held-out rows. The results in Table 5.6 match the notebook's reported "
           f"values, which validates the protocol but is explicitly not a test of a shipped artifact.")
    caption_table(doc, "5.6", "Duration protocol reproduction on the held-out technician split")
    table(doc,
          ["Metric", "Value", "Interpretation"],
          [["MAE", f"{DP['MAE_min']} min", "average absolute error of the per-service mean"],
           ["MSE", f"{DP['MSE_min2']}", "squared error (min²)"],
           ["RMSE", f"{DP['RMSE_min']} min", "penalises large errors"],
           ["R²", f"{DP['R2']}", "the service explains ~56% of duration variance"],
           ["n (test rows)", f"{DP['n_test']:,}", "held-out rows from 4,000 unseen technicians"]],
          font_size=8.5)
    p(doc, "Interpretation: service type alone explains a moderate share of duration variance; a per-service "
           "mean is a reasonable baseline but cannot distinguish a small job from a large one within the same "
           "service. That is why the integration design plans job-detail features in a future retraining.")
    h(doc, "5.7.3 Heuristic hours and recommender behaviour", 2)
    p(doc, f"The heuristic default hours used by both the Python service and the TypeScript fallback "
           f"overestimate the measured mean durations: MAE {HE['python_default_hours_mae_h']} h per service "
           f"with a positive bias of {HE['python_bias_h']} h (Figure 5.14). The largest gap is cleaning "
           f"(3.00 h assumed vs 1.02 h measured). This is a calibration finding rather than a crash: quotes "
           f"will tend to be conservative when the heuristic path is used.")
    figure(doc, SHOTS / "ai_models" / "chart_actual_hours.png",
           caption_text("Figure", "5.14", "Measured mean job duration per service (296,377 dataset rows)."))
    p(doc, f"On the real technician table ({TT['rows']:,} rows, {TT['unique_technicians']:,} technicians, "
           f"{TT['services']} services, {TT['governorates']} governorates, {TT['cities']} cities, "
           f"{TT['areas']} areas, no missing values), the recommender was run for every service with a real "
           f"location. All {RC['services_run']} services returned non-empty results with zero duplicate, "
           f"wrong-service, top-k, location-tier or score-range violations. The only robustness gap found is "
           f"duplicate input rows (BUG-003).")
    caption_table(doc, "5.7", "AI evaluation results")
    table(doc,
          ["Check", "Result", "Status"],
          [["Price model reproduces tech_table means", f"max diff {PM['consistency_max_abs_diff_egp']} EGP", "Pass"],
           ["Price model accuracy metrics", "no ground-truth price labels", "Not Tested"],
           ["Deployed duration artifact", "duration_model.joblib absent", "Blocked"],
           ["Duration protocol reproduction", f"MAE {DP['MAE_min']} min, RMSE {DP['RMSE_min']} min, R² {DP['R2']}", "Pass"],
           ["Recommender invariants (15 services)", "0 violations", "Pass"],
           ["P@K / R@K / NDCG@K", "no relevance labels", "Not Tested"],
           ["Heuristic hours vs measured", f"MAE {HE['python_default_hours_mae_h']} h, bias {HE['python_bias_h']} h", "Pass"],
           ["Duplicate candidates", "not de-duplicated", "Fail (BUG-003)"]],
          font_size=8.5)

    # 5.8 ----------------------------------------------------------------
    h(doc, "5.8 User Interface Testing")
    p(doc, "Twelve screens were rendered from their real widget code at a common phone viewport "
           "(390x844 logical pixels, 2x) with the real Roboto and Material icon fonts loaded, and captured as "
           "golden images. Eleven rendered without exceptions. The categories screen produced a RenderFlex "
           "overflow (BUG-004). Responsive testing at other sizes and Arabic/RTL rendering were not executed "
           "and are marked Not Tested. Table 5.8 lists the captures, which are included as Figures 5.1-5.12.")
    caption_table(doc, "5.8", "UI golden captures (390x844)")
    table(doc,
          ["Figure", "Screen", "File", "Result"],
          [["5.1", "App language", "02_app_language.png", "Pass"],
           ["5.2", "Onboarding", "03_onboarding.png", "Pass"],
           ["5.3", "Role selection", "04_role_selection.png", "Pass"],
           ["5.4", "Welcome / auth", "05_welcome_auth.png", "Pass"],
           ["5.5", "Login", "06_login.png", "Pass"],
           ["5.6", "Login validation errors", "07_login_validation.png", "Pass"],
           ["5.7", "Registration", "08_register.png", "Pass"],
           ["5.8", "Registration validation errors", "09_register_validation.png", "Pass"],
           ["5.9", "Home shell", "10_home.png", "Pass"],
           ["5.10", "Categories", "11_categories.png", "Fail (overflow, BUG-004)"],
           ["5.11", "Search", "12_search.png", "Pass"],
           ["5.12", "AI diagnosis", "13_ai_diagnosis.png", "Pass"]],
          font_size=8.5)

    # Screenshots, in order
    shots = [
        ("flutter/02_app_language.png", "5.1", "App language selection screen."),
        ("flutter/03_onboarding.png", "5.2", "Onboarding screen (first slide)."),
        ("flutter/04_role_selection.png", "5.3", "Role selection screen (customer / technician)."),
        ("flutter/05_welcome_auth.png", "5.4", "Welcome and authentication entry screen."),
        ("flutter/06_login.png", "5.5", "Login screen."),
        ("flutter/07_login_validation.png", "5.6", "Login form validation errors."),
        ("flutter/08_register.png", "5.7", "Registration screen."),
        ("flutter/09_register_validation.png", "5.8", "Registration form validation errors."),
        ("flutter/10_home.png", "5.9", "Home shell with the application's mock repository."),
        ("flutter/11_categories.png", "5.10", "Categories screen - overflow detected (BUG-004)."),
        ("flutter/12_search.png", "5.11", "Search screen."),
        ("flutter/13_ai_diagnosis.png", "5.12", "AI diagnosis screen."),
    ]
    for rel, num, cap in shots:
        figure(doc, SHOTS / rel, caption_text("Figure", num, cap), width_in=3.1)

    # 5.9 ----------------------------------------------------------------
    h(doc, "5.9 User Acceptance Testing")
    p(doc, "User Acceptance Testing was planned but could not be executed: this environment has no human "
           "test users, and the full application cannot run without its backend and database. Consistent with "
           "the evidence policy, no feedback is reported. Table 5.9 lists the planned scenarios and the "
           "feedback form that should be used when real users are available.")
    caption_table(doc, "5.9", "Planned UAT scenarios")
    table(doc,
          ["ID", "Role", "Scenario", "Acceptance criterion", "Status"],
          [[c["id"], c["module"], c["scenario"], c["expected"], c["status"]] for c in UAT_CASES],
          font_size=8)
    p(doc, "Feedback form fields (planned): " + "; ".join(f for f, _ in UAT_FORM_FIELDS) + ".", size=9)

    # 5.10 ---------------------------------------------------------------
    h(doc, "5.10 Test Results and Analysis")
    p(doc, f"In total {sum(TOTAL.values())} test cases were planned across the seven levels, of which "
           f"{EXECUTED} were executed: {TOTAL['Pass']} passed and {TOTAL['Fail']} failed "
           f"({PASS_RATE:.1f}% pass rate among executed cases). {TOTAL['Blocked']} cases were Blocked and "
           f"{TOTAL['Not Tested']} were Not Tested, all for documented environmental reasons.")
    caption_table(doc, "5.10", "Overall results by testing level")
    rows = []
    for name, c in CATS.items():
        ex = c["Pass"] + c["Fail"]
        rows.append([name, sum(c.values()), ex, c["Pass"], c["Fail"], c["Blocked"], c["Not Tested"],
                     f"{100 * c['Pass'] / ex:.1f}%" if ex else "n/a"])
    rows.append(["Total", sum(TOTAL.values()), EXECUTED, TOTAL["Pass"], TOTAL["Fail"],
                 TOTAL["Blocked"], TOTAL["Not Tested"], f"{PASS_RATE:.1f}%"])
    table(doc, ["Level", "Cases", "Executed", "Passed", "Failed", "Blocked", "Not tested", "Pass rate"], rows,
          font_size=8.5)
    p(doc, "Analysis of the failures. All seven failing rows trace back to four distinct defects: two model "
           "mapping defects in Flutter (BUG-001, BUG-002), one missing de-duplication in the Python "
           "recommender (BUG-003) and one layout overflow in the categories screen (BUG-004). The same "
           "defects appear in more than one sheet (for example the duplicate-candidate defect appears as a "
           "unit failure and as an AI-model failure), which explains why the failing-row count is larger "
           "than the defect count. No failure is a flaky test: each was reproduced deterministically.")
    p(doc, "Analysis of the blocked cases. The dominant blocker is the absence of a running backend stack "
           "(PostgreSQL, Redis, Express). The second is the missing duration_model.joblib artifact. UAT is "
           "blocked by the absence of human participants. These are environmental constraints, not evidence "
           "that the features work or fail.")

    # 5.11 ---------------------------------------------------------------
    h(doc, "5.11 Bug Reports and Fixes")
    p(doc, "Five issues were reported (four discovered by the new tests, one configuration issue). None was "
           "fixed in the application code during this task, because modifying the implementation was out of "
           "scope and would invalidate the recorded results; each has a proposed fix and is marked Open. "
           "After a fix, the corresponding test must be re-run and the related suite regression-tested.")
    caption_table(doc, "5.11", "Reported bugs")
    table(doc,
          ["ID", "Title", "Severity", "Priority", "Fix status"],
          [[b["id"], b["title"], b["severity"], b["priority"], b["fix_status"]] for b in BUGS],
          font_size=8)
    p(doc, "Full reproduction steps, root causes and proposed fixes are in San3a_Bug_Report.docx and in the Bug "
           "Reports sheet of San3a_Test_Cases.xlsx.", size=9)

    # 5.12 ---------------------------------------------------------------
    h(doc, "5.12 Testing Summary")
    p(doc, "What is validated. The pricing formula, input validation and recommender core logic behave as "
           "documented under normal, invalid and boundary inputs. The Flutter authentication screens render "
           "and validate correctly. The AI microservice exposes a working HTTP API with correct error codes "
           "and authentication. The backend's existing Jest suite passes completely (10/10). The price "
           "artifact is internally consistent with the technician table, and the documented duration "
           "protocol reproduces the notebook's metrics on a correctly isolated holdout.")
    p(doc, "What is not validated. The live application end to end: it needs the backend, PostgreSQL and "
           "Redis. The deployed duration model: the artifact is missing from the repository. Price-prediction "
           "accuracy and recommendation quality: no ground-truth labels exist. Real-device responsiveness, "
           "RTL rendering and usability: not tested. UAT: no users.")
    p(doc, "Recommendations before deployment:")
    for rec in [
        "Fix BUG-001 and BUG-002 (small, well-understood model-mapping defects) and re-run the Flutter suite.",
        "De-duplicate candidates by technician_id in recommender.recommend (BUG-003) and re-run the Python suite.",
        "Re-check the categories layout on a 360-390 px device and fix the overflow (BUG-004).",
        "Commit the exported duration_model.joblib (or document its generation) so pricing.quote can run.",
        "Recalibrate DEFAULT_SERVICE_HOURS with the measured durations, or rely on the duration model.",
        "Run the full system tests on a machine with PostgreSQL, Redis and the backend, then perform UAT with at least 5 customers and 3 technicians using the form in Section 5.9.",
        "Add the new testing/ suites to CI so regressions are caught automatically.",
    ]:
        bullet(doc, rec)

    out = TESTING / "San3a_Testing_Chapter.docx"
    doc.save(out)
    return out


# ---------------------------------------------------------------------------
# Bug report DOCX
# ---------------------------------------------------------------------------
def build_bug_report():
    doc = Document()
    h(doc, "San3a - Bug Report", 0)
    p(doc, "Project: San3a - On-Demand Home Services | Date: 12 December 2026 | "
           "Prepared by: Senior QA Engineer (automated testing session)", italic=True)
    p(doc, f"Total bugs: {len(BUGS)} | Open: {sum(1 for b in BUGS if b['fix_status'] == 'Open')} | "
           f"Fixed: {sum(1 for b in BUGS if b['fix_status'] != 'Open')}")
    p(doc, "Severity reflects user impact; priority reflects the recommended fixing order. Evidence paths are "
           "relative to the repository root.")
    for b in BUGS:
        h(doc, f"{b['id']} - {b['title']}", 1)
        table(doc, ["Field", "Value"], [
            ["Bug ID", b["id"]],
            ["Module", b["module"]],
            ["Description", b["description"]],
            ["Steps to reproduce", b["steps"]],
            ["Expected behaviour", b["expected"]],
            ["Actual behaviour", b["actual"]],
            ["Severity", b["severity"]],
            ["Priority", b["priority"]],
            ["Screenshot / evidence", b["evidence"]],
            ["Root cause", b["root_cause"]],
            ["Proposed fix", b["fix"]],
            ["Fix status", b["fix_status"]],
        ], font_size=9)
    out = TESTING / "San3a_Bug_Report.docx"
    doc.save(out)
    return out


# ---------------------------------------------------------------------------
# PDF summary
# ---------------------------------------------------------------------------
def build_pdf():
    from reportlab.lib import colors
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib.units import cm
    from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

    styles = getSampleStyleSheet()
    styles.add(ParagraphStyle(name="Small", parent=styles["Normal"], fontSize=8, leading=10))
    story = []
    story.append(Paragraph("San3a - Software Testing Summary", styles["Title"]))
    story.append(Spacer(1, 0.3 * cm))
    story.append(Paragraph(
        "Flutter app (lib/) | Express/TypeScript backend (backend/) | FastAPI AI service (ai_service/) | "
        "ML artifacts (dataset/srs dataset/models/) | Date: 12 December 2026", styles["Normal"]))
    story.append(Spacer(1, 0.5 * cm))

    story.append(Paragraph("1. Overall results", styles["Heading2"]))
    data = [["Level", "Cases", "Executed", "Passed", "Failed", "Blocked", "Not tested"]]
    for name, c in CATS.items():
        data.append([name, sum(c.values()), c["Pass"] + c["Fail"], c["Pass"], c["Fail"],
                     c["Blocked"], c["Not Tested"]])
    data.append(["Total", sum(TOTAL.values()), EXECUTED, TOTAL["Pass"], TOTAL["Fail"],
                 TOTAL["Blocked"], TOTAL["Not Tested"]])
    t = Table(data, colWidths=[2.6 * cm] + [1.9 * cm] * 6)
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#0B3D2E")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTNAME", (0, 1), (0, -1), "Helvetica-Bold"),
        ("FONTNAME", (0, -1), (-1, -1), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
        ("ALIGN", (1, 0), (-1, -1), "CENTER"),
    ]))
    story.append(t)
    story.append(Spacer(1, 0.3 * cm))
    story.append(Paragraph(
        f"Executed cases: {EXECUTED} | Pass rate: {PASS_RATE:.1f}% | "
        f"Backend Jest suite: 4 suites / 10 tests, all passed | "
        f"Python: 49 tests (48 passed, 1 failed) | Flutter: 70 tests (67 passed, 3 failed)", styles["Normal"]))
    story.append(Spacer(1, 0.5 * cm))

    story.append(Paragraph("2. AI model evaluation", styles["Heading2"]))
    ai_rows = [
        ["Check", "Result"],
        ["Price model artifact", "LinearRegression, per-service mean, interval -183.22/+200.67 EGP"],
        ["Consistency with tech_table", f"max |diff| {PM['consistency_max_abs_diff_egp']} EGP, mean {PM['consistency_mean_abs_diff_egp']} EGP"],
        ["Price accuracy (MAE/MSE/RMSE/R2)", "Not computable - no per-job price labels"],
        ["Duration protocol reproduction", f"MAE {DP['MAE_min']} min | MSE {DP['MSE_min2']} | RMSE {DP['RMSE_min']} min | R2 {DP['R2']} | n={DP['n_test']:,}"],
        ["Deployed duration artifact", "Blocked - duration_model.joblib absent"],
        ["Heuristic hours vs measured", f"MAE {HE['python_default_hours_mae_h']} h, bias +{HE['python_bias_h']} h (overestimates)"],
        ["Recommender invariants", f"{RC['services_run']}/{RC['services_run']} services OK, 0 ranking violations"],
        ["P@K / R@K / NDCG@K", "Not computable - no relevance labels"],
        ["Technician table", f"{TT['rows']:,} rows, {TT['services']} services, {TT['governorates']} governorates, 0 missing values"],
    ]
    t = Table(ai_rows, colWidths=[5 * cm, 11.6 * cm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#0B3D2E")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ]))
    story.append(t)
    story.append(Spacer(1, 0.5 * cm))

    story.append(Paragraph("3. Bugs", styles["Heading2"]))
    bug_rows = [["ID", "Title", "Severity", "Status"]] + [
        [b["id"], b["title"], b["severity"], b["fix_status"]] for b in BUGS]
    t = Table(bug_rows, colWidths=[1.6 * cm, 10.4 * cm, 2.2 * cm, 2.4 * cm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#0B3D2E")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ]))
    story.append(t)
    story.append(Spacer(1, 0.5 * cm))

    story.append(Paragraph("4. Limitations", styles["Heading2"]))
    for txt in [
        "No running Express backend, PostgreSQL or Redis was available: live end-to-end flows are Blocked.",
        "duration_model.joblib is absent from the repository: the deployed duration model is Blocked.",
        "No per-job price labels and no recommendation relevance labels: accuracy and P@K/NDCG are Not Tested.",
        "No human test users: UAT is Not Tested; a feedback form template is provided.",
        "Only a 390x844 viewport and English LTR were rendered: responsiveness and RTL are Not Tested.",
    ]:
        story.append(Paragraph(f"- {txt}", styles["Small"]))
    story.append(Spacer(1, 0.5 * cm))

    story.append(Paragraph("5. Recommendations before deployment", styles["Heading2"]))
    for txt in [
        "Fix BUG-001, BUG-002, BUG-003, BUG-004 and re-run the affected suites.",
        "Commit or document the duration model artifact.",
        "Recalibrate the heuristic default hours against measured durations.",
        "Run the complete system tests with the backend stack, then UAT with real users.",
        "Integrate the testing/ suites into CI.",
    ]:
        story.append(Paragraph(f"- {txt}", styles["Small"]))

    out = TESTING / "San3a_Testing_Summary.pdf"
    SimpleDocTemplate(str(out), pagesize=A4,
                      leftMargin=2 * cm, rightMargin=2 * cm,
                      topMargin=1.8 * cm, bottomMargin=1.8 * cm).build(story)
    return out


# ---------------------------------------------------------------------------
# README
# ---------------------------------------------------------------------------
def build_readme():
    lines = f"""# San3a - Testing Guide (README_Testing)

Testing evidence and deliverables for the San3a platform, produced on 12 December 2026.

## Results snapshot

| Level | Cases | Executed | Passed | Failed | Blocked | Not tested |
|---|---|---|---|---|---|---|
"""
    for name, c in CATS.items():
        lines += f"| {name} | {sum(c.values())} | {c['Pass'] + c['Fail']} | {c['Pass']} | {c['Fail']} | {c['Blocked']} | {c['Not Tested']} |\n"
    lines += (f"| **Total** | **{sum(TOTAL.values())}** | **{EXECUTED}** | **{TOTAL['Pass']}** | "
              f"**{TOTAL['Fail']}** | **{TOTAL['Blocked']}** | **{TOTAL['Not Tested']}** |\n\n"
              f"Pass rate among executed cases: **{PASS_RATE:.1f}%**.\n\n")
    lines += """## Prerequisites

- Flutter 3.47.7 (Dart 3.13.5) with the Windows/web toolchain
- Python 3.13 with: `pytest pandas numpy scikit-learn joblib fastapi httpx openpyxl python-docx reportlab matplotlib`
- Node.js 22 + npm (only for the backend Jest suite). On this machine Node was not installed, so a portable
  Node 22 build was downloaded to `%TEMP%\\opencode\\san3a-node` and used via PATH.

## Folder structure

```
testing/
  flutter/                    new Flutter test suites
    unit/                     validators, models, ApiException, search controller, edge cases
    widget/                   login/register widget tests
    golden/                   golden screenshot harness (12 real screens)
  python/                     new Python test suites + evaluation
    test_pricing.py           pricing.py unit tests
    test_recommender.py       recommender.py unit tests
    test_ai_service_api.py    FastAPI HTTP integration tests
    evaluate_ai.py            AI/ML evaluation on the real artifacts and dataset
  tools/                      generators for the report artifacts
  screenshots/                real rendered screenshots + raw logs (see subfolders)
  results_*.txt               raw runner output
  flutter_test_report.json    machine-readable Flutter results
  junit_python.xml            machine-readable pytest results
  ai_eval_summary.json        machine-readable AI evaluation results
  San3a_Test_Cases.xlsx       all test cases, results and bug tracking
  San3a_Testing_Chapter.docx  Chapter 5 for the report
  San3a_Bug_Report.docx       detailed bug reports
  San3a_Testing_Summary.pdf   one-page summary
```

## Commands

Flutter tests (from the repository root):

```bash
flutter pub get
flutter test testing/flutter                                    # all new suites
flutter test testing/flutter/unit/validators_test.dart           # a single suite
flutter test testing/flutter/golden/screens_golden_test.dart --update-goldens   # regenerate screenshots
flutter analyze
```

Python tests and evaluation:

```bash
python -m pytest testing/python -v
python testing/python/evaluate_ai.py
```

Backend Jest suite (requires Node + `npm ci` in `backend/`):

```bash
cd backend
npm ci
npm test
```

Regenerate the documentation artifacts after new test runs:

```bash
python testing/tools/build_charts.py
python testing/tools/build_xlsx.py
python testing/tools/build_docs.py
```

## Notes and limitations

- Automated results in this document come directly from the runners' output files.
- Node.js was not pre-installed; the Jest suite was executed with a portable Node 22 build.
- No PostgreSQL, Redis or running Express backend was available, so live end-to-end flows are Blocked.
- `duration_model.joblib` is absent from the repository; only `price_model.joblib` is shipped.
- No ground-truth price or recommendation-relevance labels exist, so price accuracy and P@K/NDCG are Not Tested.
- UAT was not executed (no human users); the feedback form template is in the Excel UAT sheet.
- Existing application source code was not modified. Bugs are documented with proposed fixes.
"""
    out = TESTING / "README_Testing.md"
    out.write_text(lines, encoding="utf-8")
    return out


if __name__ == "__main__":
    for path in (build_chapter(), build_bug_report(), build_pdf(), build_readme()):
        print("wrote", path.relative_to(ROOT))
