# MAPSS Cross-Team Integration & Contract Alignment Checklist

This document tracks all API contract, RBAC, and deployment discrepancies identified across the **Backend API Spec v1.0**, **Web Dashboard Documentation**, and **Flutter Documentation** prior to Production integration on AWS.

**Single Source of Truth:** `backend/src/config/openapi.json` (API v1.0 — Base Path `/api/v1`).

---

## 1. Web Dashboard (`dashboard/`) vs Backend (`backend/`)

### 1.1 Endpoint Path & HTTP Method Mismatches

| # | Operation | Web Dashboard (Appendix A) | Backend API Spec v1.0 | Action / Resolution | Status |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 1 | Staff Login | `POST /auth/staff/login` | `POST /auth/login` | Align Dashboard to `POST /auth/login` | [ ] |
| 2 | Patient Search | `GET /patients/search?q=` | `GET /patients?q=` | Align Dashboard to `GET /patients?q=` | [ ] |
| 3 | Shift Availability | `GET /shifts/availability?date&clinicId&doctorId` | `GET /availability?doctorId=&date=` | Align path & query params (`clinicId` optional/supported) | [ ] |
| 4 | Book on Behalf | `POST /appointments/on-behalf` | `POST /appointments` (with `patientId` in body) | Align Dashboard to `POST /appointments` | [ ] |
| 5 | Check-in | `PATCH /appointments/:id/check-in` | `POST /appointments/:id/check-in` | Standardize HTTP method (`POST` per v1.0) | [ ] |
| 6 | Cash Payment | `PATCH /appointments/:id/payment` | `POST /appointments/:id/payment` | Standardize HTTP method (`POST` per v1.0) | [ ] |
| 7 | Complete Exam | `PATCH /appointments/:id/complete` | `POST /appointments/:id/complete` | Standardize HTTP method (`POST` per v1.0) | [ ] |
| 8 | Cancel Booking | `PATCH /appointments/:id/cancel` | `POST /appointments/:id/cancel` | Standardize HTTP method (`POST` per v1.0) | [ ] |
| 9 | Reschedule / Modify | `PATCH /appointments/:id` | `POST /appointments/:id/reschedule` | Align Dashboard to `POST /appointments/:id/reschedule` | [ ] |
| 10 | Staff CRUD | `/admin/staff`, `/admin/staff/:id`, `/admin/staff/:id/status` | `/staff`, `/staff/:id`, `/staff/:id/status` | Align Dashboard to `/staff/*` | [ ] |
| 11 | Retry WhatsApp | `POST /appointments/:id/notifications/retry` | `POST /notifications/:id/retry` | Align Dashboard to `POST /notifications/:id/retry` | [ ] |
| 12 | Shift Capacity / Status | `PATCH /shifts/:id/status`, `PATCH /shifts/:id/capacity` | `PATCH /shifts/:id`, `POST /shifts/:id/close`, `POST /shifts/:id/reopen` | Align shift close/reopen & capacity endpoints | [ ] |

### 1.2 Auth Payload & Response Envelope
- [ ] **Login Response:** Dashboard expects `{ token, expiresAt, user }`, while Backend issues `{ accessToken, refreshToken }` (with `POST /auth/refresh`). Standardize exact JSON shape in `openapi.json`.
- [ ] **Error Envelope:** Confirm unified envelope `{ success: true, data }` / `{ success: false, error: { code, message, details } }` across all 60 endpoints.

### 1.3 RBAC Differences (Admin Role)
- [ ] **Book on Behalf (`UC-10`):** Backend allows `Admin` (`source = reception`); Dashboard currently restricts `Admin` from booking on behalf.
- [ ] **Payment (`UC-15`) & Complete (`UC-21`):** Backend restricts both to `Receptionist` only; Dashboard currently allows `Admin` as well.
- [ ] **Documentation Fix:** Update Web Dashboard `Figure 1` from `Express + TypeScript + MongoDB` to `Express + JavaScript + PostgreSQL`.

---

## 2. Flutter Patient App (`mobile/`) vs Backend (`backend/`)

| # | Feature | Flutter App Status | Backend v1.0 Status | Integration Decision | Status |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 1 | Reschedule Button | Present in patient UI | Staff-only (`R`, `C`, `A`) | Hide for patients in MVP or gate behind feature flag | [ ] |
| 2 | Live Queue (`/appointments/:id/queue`) | Implemented on Fake repo (5s poll) | Not in 60 MVP endpoints | Coordinate endpoint spec or feature-flag for Term 2 | [ ] |
| 3 | `Idempotency-Key` & `/by-request/:requestId` | Sent on booking requests | Not in 60 MVP endpoints | Coordinate header & status-check endpoint | [ ] |
| 4 | Delete Account | UI dialog ready | Not in 60 MVP endpoints | Feature-flag for Term 2 | [ ] |
| 5 | In-App Notifications | UI screen ready | Admin logs only (`GET /notifications`) | Feature-flag for Term 2 | [ ] |
| 6 | Registration OTP | 6-digit OTP UI after sign-up | OTP only on `forgot-password` | Confirm whether registration requires OTP in MVP | [ ] |
| 7 | Token Refresh & Pagination | Marked pending in Flutter Dev 2 | Active in Backend v1.0 | Implement before production release | [ ] |

---

## 3. Cloud & DevOps Production Readiness (`infra/`)

- [ ] Backend placeholders implemented (`departments`, `auditLogs`) and live PostgreSQL migrations verified (`schema.sql`, `migrate.js`, `admin.seeder.js`).
- [ ] CORS configured on Backend to allow the production Web Dashboard domain.
- [ ] `GET /api/v1/health` verified to check both Express server and PostgreSQL pool connectivity.
- [ ] `Dockerfile` + `docker-compose.yml` + Nginx reverse proxy config added under `infra/`.
- [ ] Production environment switch verified:
  - Dashboard: `VITE_USE_MOCK=false`, `VITE_API_BASE_URL=https://<domain>/api/v1`
  - Mobile: `--dart-define=USE_FAKE_API=false --dart-define=BASE_URL=https://<domain>/api/v1`
- [ ] GitHub Actions CI/CD pipelines active for PRs targeting `develop` and `main`.
