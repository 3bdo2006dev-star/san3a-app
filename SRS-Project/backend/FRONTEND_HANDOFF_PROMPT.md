# Flutter Frontend Documentation & Backend Handoff Prompt

You are tasked with inspecting the entire Flutter frontend project and producing a comprehensive, accurate integration specification document named **`FRONTEND_README.md`** in the Flutter project root.

**Important:** This is a **documentation and inspection task only**. Do **not** implement any backend integration, do **not** modify any Flutter source code, UI, navigation, state management, or business logic, and do **not** modify any backend or database files. You do not need access to the backend source code—document strictly what exists in the Flutter codebase and what the Flutter app needs from the backend.

---

## Scope of Inspection

Before writing anything, inspect the entire actual Flutter project, including:

- `pubspec.yaml` (Flutter/Dart SDK constraints and all dependencies)
- `lib/` and all subdirectories
- All screens and pages
- All widgets and reusable components
- All Dart models and data classes
- Existing services, API clients, and repositories (mock or real)
- State management classes/controllers
- Routing and navigation definitions
- Authentication, token, and session handling
- Local storage (preferences, secure storage, cache, etc., if any)
- HTTP configuration (base URLs, interceptors, headers, error handling, if any)
- Socket.IO / real-time client implementation, if any
- File upload, camera, and image handling
- Push/local notifications
- Localization (Arabic and English, RTL/LTR support)
- Customer flows
- Provider (Craftsman) flows
- Admin screens, if any are implemented
- Existing tests (`test/`, if present)
- Assets and configuration files relevant to integration (`assets/`, Android/iOS config if relevant)

---

## Required Structure of `FRONTEND_README.md`

Create `FRONTEND_README.md` in the Flutter project root containing the following **11 sections** in detail:

### 1. Frontend Project Overview
- Application purpose.
- Flutter/Dart versions (from `pubspec.yaml`) and important dependencies.
- Project architecture.
- Actual folder structure (reflecting `lib/` and `assets/` as they exist).
- State management approach.
- Navigation and routing approach.

### 2. Implemented Screens and Features
Provide a complete inventory of **all** implemented screens. For each screen, document:
- **Screen name**
- **File path**
- **User role**: Customer, Provider, or Admin (or Shared)
- **Purpose**
- **UI elements and actions**
- **Buttons and their current behavior**
- **Data displayed**
- **Data required from the backend**
- **Current implementation status**, clearly distinguishing between:
  - Fully implemented UI
  - UI with mock/static data
  - UI with local-only behavior
  - UI already connected to an API
  - Incomplete or placeholder screens

### 3. Models and Data Requirements
Document **every actual Dart model** in the codebase and its fields. For each model, identify:
- Field name
- Dart type
- Nullable or required
- JSON serialization/deserialization behavior (e.g., `fromJson`/`toJson` if present, or note if absent)
- Expected backend entity or response
- Fields that still need backend confirmation

*Do not invent models or fields that do not exist in the Dart code.*

### 4. API Integration Status
Create a comprehensive table covering all API operations already implemented or planned by the frontend. For each operation, include:
- Feature / screen
- HTTP method
- Expected endpoint
- Request body
- Expected response
- Authentication requirement (e.g., Public vs. Bearer token / role)
- Current status: `connected`, `partially connected`, `mocked`, or `not implemented`
- Exact backend requirement or clarification needed

*If an API call is not implemented yet, mark it as planned (`not implemented` or `mocked`) rather than pretending it exists.*

### 5. Backend Requirements and Questions
Create a dedicated section listing everything the Flutter frontend needs from the backend team—such as:
- Missing endpoints
- Missing response fields
- Unclear JSON field names
- Unclear status values / enums
- Missing pagination information
- Authentication and refresh-token behavior
- OTP request and verification requirements
- File upload formats, field names, and size limits
- Private document retrieval (e.g., National ID, selfie)
- Socket.IO connection and event payloads
- Chat message persistence and history loading
- Booking lifecycle and allowed status transitions
- Payment lifecycle (cash vs. online/card, inspection fee vs. final total)
- Provider verification behavior and states
- Notification behavior (push tokens, in-app feed, read state)
- Standard error response format
- Arabic/English localization requirements (server-side vs. client-side translations)

For **every** requirement, provide:
- **Exact affected screen or feature**
- **What is currently implemented**
- **What is missing or unclear**
- **The exact question to ask the backend developer**
- **Priority**: `Blocker`, `High`, `Medium`, or `Low`

*Do not request backend changes for functionality that already exists in the app without verifying.*

### 6. Customer Workflow
Document the actual Flutter screens, transitions, and required backend API operations for:
- Registration
- OTP verification
- Login
- Profile
- Addresses
- Service discovery
- Provider details
- Service requests
- Provider offers
- Booking
- Payments
- Chat
- Notifications
- Reviews
- Favorites

For each workflow, show the frontend screen sequence (with route names/files) and the required backend API operations.

### 7. Provider Workflow
Document the actual Flutter screens, transitions, and required backend API operations for:
- Registration
- OTP
- Provider profile
- Document upload
- Verification status
- Services management
- Availability
- Online/offline status
- Incoming requests
- Offers
- Booking management
- Service completion
- Earnings and wallet
- Chat
- Notifications

### 8. Real-Time Features
Document:
- Whether Socket.IO (or any WebSocket/real-time client) is already implemented
- Connection configuration
- Authentication
- Event names
- Payload structures
- Chat behavior
- Read receipts
- Booking updates
- Call signaling
- Reconnection handling

*Clearly mark anything not implemented.*

### 9. Required Backend Contract
Produce a consolidated list of the exact backend API contracts needed by the Flutter app based strictly on actual frontend requirements (not assumptions). If backend API documentation is provided alongside this handoff, cross-check against it, but **do not** silently change the frontend implementation to match undocumented behavior—flag discrepancies as questions instead.

### 10. Missing Work and Integration Roadmap
List:
- Frontend work remaining (e.g., HTTP client setup, real repositories, token persistence, real image picker/maps/calls, state wiring)
- Backend dependencies
- Shared integration tasks
- Recommended implementation order
- Features blocked by missing credentials or external services (e.g., SMS/OTP gateway, Google Maps, Agora/WebRTC, payment gateway, FCM)
- Integration acceptance criteria

### 11. Final Handoff Summary
Include:
- What is complete
- What is incomplete
- What is mocked
- What is already connected
- What is required from the backend developer
- What needs a joint decision
- A prioritized blocker list

---

## Critical Rules

- Inspect the actual Flutter source code before documenting.
- Do **not** claim a feature is implemented merely because its screen exists.
- Do **not** assume API integration exists when only mock data is used.
- Do **not** invent endpoint names, request fields, response fields, or Socket.IO events—label proposed/expected contracts clearly as **planned/expected** and flag them for backend confirmation.
- Do **not** modify any Flutter source code.
- Do **not** change UI, navigation, state management, or business logic.
- Do **not** modify the backend or database.
- This task is **documentation and inspection only**—do not implement the integration itself.
- Clearly distinguish **verified facts** from **assumptions** and **unresolved questions**.
- Write in clear, professional English.
- Make `FRONTEND_README.md` detailed enough that another developer can understand the entire frontend and its backend needs without reading the full Dart source code.

---

## Final Deliverables

1. `FRONTEND_README.md` created in the Flutter project root.
2. A complete inventory of implemented screens and features.
3. An API integration status table.
4. A prioritized list of backend requirements and questions.
5. A frontend-to-backend workflow mapping (Customer & Provider).
6. A list of remaining frontend tasks.
7. Explicit confirmation that no Flutter source files were modified.
