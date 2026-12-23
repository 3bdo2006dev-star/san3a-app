# SAN3A (صنعة) — On-Demand Home Services Platform

A bilingual (**Arabic / English** with full RTL/LTR support) on-demand home-services mobile and web platform connecting **Customers** across all **27 Egyptian Governorates** with verified **Craftsmen** (Plumbers, Electricians, Carpenters, Painters, AC Technicians, Cleaners, and more), supported by an **AI Diagnosis & Pricing Service** and a standalone **Admin Verification Portal**.

---

## Key Features

### Customer App (`lib/main.dart`)
- **Initial Language Selection & Full Bilingual Support:** Choose Arabic (`العربية`) or English at launch with `Cairo` typography and dynamic RTL/LTR switching.
- **Secure Authentication & Email OTP Verification:** Registration, Email OTP verification (user data persisted only after OTP confirmation), JWT access/refresh token rotation, and Forgot/Reset Password.
- **27 Egyptian Governorates Selector:** Bilingual searchable governorate picker for registration, profile, and service requests.
- **Service Discovery & Search:** Browse categories, search craftsmen, view ratings, and book directly or create open service requests.
- **AI Problem Diagnosis & Price Quote:** Describe a home issue in Arabic or English (optionally with an image) to get an AI diagnosis, recommended craft, and estimated price range.
- **Real-Time Bookings, Chat & Location Sharing:** Live booking status tracking via Socket.IO, in-app chat displaying participant names, and one-tap Google Maps location sharing.

### Craftsman (Provider) App (`lib/main.dart`)
- **Craftsman Onboarding & Identity Verification:** Select specialty, coverage radius/governorate, and upload National ID (front/back) + personal selfie (cross-platform `XFile`/bytes for Web & Mobile).
- **Online/Offline Availability & Pending Requests:** Receive incoming bookings in real time, accept or decline requests, and track active jobs (`Accepted → In Progress → Completed`).
- **Earnings & Schedule Dashboard:** Live today's earnings, completed job counter, and today's schedule.

### Standalone Admin Portal (`lib/main_admin.dart`)
- **KPI Overview:** Live counts of Total Craftsmen, Pending Approvals, Total Customers, and Total Bookings.
- **Verification Review Workflow:** Filter craftsmen by `Pending`, `Approved`, or `Rejected`, inspect zoomable National ID and Selfie documents, and approve or reject applications with optional reasons.

---

## Screenshots

| Language Selection | Onboarding | Role Selection | Login |
| :---: | :---: | :---: | :---: |
| ![App Language](testing/screenshots/flutter/02_app_language.png) | ![Onboarding](testing/screenshots/flutter/03_onboarding.png) | ![Role Selection](testing/screenshots/flutter/04_role_selection.png) | ![Login](testing/screenshots/flutter/06_login.png) |

| Sign Up | Home Screen | Categories | AI Diagnosis |
| :---: | :---: | :---: | :---: |
| ![Register](testing/screenshots/flutter/08_register.png) | ![Home](testing/screenshots/flutter/10_home.png) | ![Categories](testing/screenshots/flutter/11_categories.png) | ![AI Diagnosis](testing/screenshots/flutter/13_ai_diagnosis.png) |

---

## Architecture & Project Structure

```text
san3a-app-main/
├── lib/                        # Flutter App (Customer, Craftsman & Standalone Admin entry)
│   ├── main.dart               # Main Customer & Craftsman entry point
│   ├── main_admin.dart         # Standalone Admin Portal entry point
│   ├── core/                   # Theme, Localization (AR/EN), Routes, Dio API Client, Governorates
│   ├── data/                   # Models & REST/Socket repositories
│   ├── state/                  # ChangeNotifier state controllers (Account, Bookings, Chat, Theme)
│   └── features/               # Feature screens (Auth, Home, Bookings, Chat, Provider, Admin, AI)
├── backend/                    # Node.js + Express + TypeScript REST & Socket.IO API
│   ├── api/index.ts            # Vercel Serverless entrypoint
│   ├── src/config/             # PostgreSQL pool, Redis/In-memory store, Env & Bootstrap
│   ├── src/modules/            # 12 API modules (auth, users, catalog, requests, bookings, chat, etc.)
│   └── tests/                  # Jest + Supertest integration test suites
├── ai_service/                 # Python FastAPI service for AI diagnosis, pricing & recommendations
├── database/                   # PostgreSQL schema.sql & dataset seeding scripts
├── testing/                    # Unit, Widget, Golden, Python & Evaluation test suites and reports
└── deliverables/               # Final Project Report PDF & PowerPoint Presentation
```

---

## Tech Stack & Packages

### Flutter Frontend (`pubspec.yaml`)
- **Framework:** Flutter (SDK `>=3.6.0 <4.0.0`) — Android & Web
- **Networking & Realtime:** `dio ^5.7.0`, `socket_io_client ^3.0.2`
- **Security & Storage:** `flutter_secure_storage ^9.2.2`
- **Media & UI:** `image_picker ^1.1.2`, `cupertino_icons ^1.0.8`

### Backend API (`backend/package.json`)
- **Runtime & Framework:** Node.js, Express `^4.21.2`, TypeScript `^5.7.3`
- **Database & Cache:** PostgreSQL (`pg ^8.13.3`), Redis (`ioredis ^5.5.0` with in-memory fallback)
- **Auth, Security & Email:** `jsonwebtoken`, `bcryptjs`, `helmet`, `cors`, `express-rate-limit`, `nodemailer`, `zod`
- **Realtime & Uploads:** `socket.io`, `multer`
- **Testing:** `jest`, `ts-jest`, `supertest`

### AI Service (`ai_service/requirements.txt`)
- **Framework & ML:** `fastapi`, `uvicorn`, `scikit-learn`, `pandas`, `numpy`, `joblib`

---

## How to Run After Cloning

### 1. Clone the Repository
```bash
git clone https://github.com/mahmoudkallf198-ctrl/san3a-sohagy.git
cd san3a-sohagy
```

### 2. Setup PostgreSQL Database
Create a PostgreSQL database (e.g., `srs_project`) and apply the schema:
```bash
psql -U postgres -d srs_project -f database/schema.sql
```

### 3. Setup & Run Backend (`http://localhost:3000`)
```bash
cd backend
cp .env.example .env
# Edit backend/.env with your DATABASE_URL, JWT secrets, and SMTP credentials
npm install
npm run build
npm start
```
Run backend tests:
```bash
npm test
```

### 4. Setup & Run AI Service (`http://localhost:8001`)
```bash
cd ../ai_service
python -m venv .venv
# Windows: .venv\Scripts\activate  |  Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8001
```

### 5. Run Flutter App (Customer & Craftsman)
```bash
cd ..
flutter pub get
# Run on Chrome (local backend):
flutter run -d chrome --web-port=8080
# Or run against the live Vercel backend:
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=https://san3a-app-xi.vercel.app/api/v1
# Build Android Release APK:
flutter build apk --release --dart-define="API_BASE_URL=https://san3a-app-xi.vercel.app/api/v1"
```

### 6. Run Standalone Admin Portal (`http://localhost:3001`)
```bash
flutter run -d chrome -t lib/main_admin.dart --web-port=3001
```

---

## Team & Supervision

**Supervisor:** ENG. Besho Mark ElMallah

| # | Student Name | Student ID |
| :-: | :--- | :---: |
| 1 | Mohamed Abdallah Mohamed | `241008565` |
| 2 | Amr Baha Eldin Hussien | `241008797` |
| 3 | Mohamed Abdelazem Abdelrahem | `241008837` |
| 4 | Youssef Mahmoud Khalafallah Hashem | `241008800` |
| 5 | Omar eldawy awad ali | `241009080` |
| 6 | Ahmed Yasser Mohamed Abdelaziz | `241009348` |
| 7 | Tarek Mohamed Ali Alamir | `241008693` |
| 8 | Ramez Ahmed said sayed | `241008657` |
| 9 | Ahmed abdelaal hamed | `241008632` |
| 10 | Adham Ehab Nourelden | `241008000` |
