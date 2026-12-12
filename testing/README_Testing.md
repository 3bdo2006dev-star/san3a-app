# San3a - Testing Guide (README_Testing)

Testing evidence and deliverables for the San3a platform, produced on 12 December 2026.

## Results snapshot

| Level | Cases | Executed | Passed | Failed | Blocked | Not tested |
|---|---|---|---|---|---|---|
| Unit | 88 | 88 | 85 | 3 | 0 | 0 |
| Integration | 29 | 25 | 25 | 0 | 4 | 0 |
| Functional | 23 | 20 | 19 | 1 | 2 | 1 |
| System | 6 | 3 | 3 | 0 | 3 | 0 |
| AI Model | 9 | 6 | 5 | 1 | 1 | 2 |
| UI | 26 | 24 | 22 | 2 | 0 | 2 |
| UAT | 5 | 0 | 0 | 0 | 0 | 5 |
| **Total** | **186** | **166** | **159** | **7** | **10** | **10** |

Pass rate among executed cases: **95.8%**.

## Prerequisites

- Flutter 3.47.7 (Dart 3.13.5) with the Windows/web toolchain
- Python 3.13 with: `pytest pandas numpy scikit-learn joblib fastapi httpx openpyxl python-docx reportlab matplotlib`
- Node.js 22 + npm (only for the backend Jest suite). On this machine Node was not installed, so a portable
  Node 22 build was downloaded to `%TEMP%\opencode\san3a-node` and used via PATH.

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
