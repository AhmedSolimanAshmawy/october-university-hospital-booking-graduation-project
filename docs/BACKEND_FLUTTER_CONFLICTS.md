# MAPSS — Backend vs. Flutter Mobile App Conflicts & Resolution Spec

**Scope:** Integration alignment between **Backend REST API (v1.0 — Ahmed Shaaban & Backend Team)** and **Flutter Patient Mobile App (Abdelrahman Ahmed Bahy Mahmoud — Dev 1 UI, Omar Adel Ahmed Dawood — Dev 2 Data/API)**.  
**Single Source of Truth:** Backend API Specification v1.0 (`Base Path: /api/v1`, `openapi.json`).  
**Priority:** `P1 — Required before switching USE_FAKE_API=false for Production APK`.

---

## 1. Functional & Contract Alignment Status (7 Items)

| # | Feature / Flow | Flutter Mobile App (Final v1.0) | Backend API v1.0 | Status |
| :-: | :--- | :--- | :--- | :-: |
| 1 | **Booking Model: Shift-Based (`shiftId`)** | Updated to book by `shiftId` via `GET /availability` & `POST /appointments` | Models **Shifts** (`start_time`–`end_time`, `capacity`, sequential `queue_number`) | `[x]` Resolved in Final Flutter v1.0 |
| 2 | **Patient Reschedule Button** | Gated via `lib/core/config.dart` feature flag for MVP | `POST /appointments/:id/reschedule` is **Staff-only** (`R`, `C`, `A`) | `[x]` Resolved in Final Flutter v1.0 |
| 3 | **Live Queue Tracking** | Gated via `lib/core/config.dart` (Fake repo 5s poll) | **Not in the 60 MVP endpoints** | `[ ]` Term-2 Optional (`/queue`) |
| 4 | **Lost-Reply Check (`GET /appointments/me`)** | Falls back to `GET /appointments/me` to verify booking after timeout/5xx | Active (`GET /appointments/me`) + partial unique index `409` protection | `[x]` Resolved in Final Flutter v1.0 |
| 5 | **Registration OTP Screen Removal** | Registration OTP screen removed in MVP (proceeds directly after `201 Created`) | OTP implemented on `forgot-password` / `reset-password` | `[x]` Resolved in Final Flutter v1.0 |
| 6 | **In-App Notifications Screen** | Gated via `lib/core/config.dart` for Term 2 | `GET /notifications` is **Admin-only (`A`)** for WhatsApp delivery logs | `[x]` Resolved in Final Flutter v1.0 |
| 7 | **Delete Account Screen** | Gated via `lib/core/config.dart` for Term 2 | **Not in the 60 MVP endpoints** | `[x]` Resolved in Final Flutter v1.0 |

---

## 2. Client-Side Features & Remaining Live Cutover Items (Flutter Dev 2)

| # | Item | Current Flutter Status | Backend v1.0 Status | Status |
| :-: | :--- | :--- | :--- | :-: |
| 1 | **Token Refresh (`POST /auth/refresh`)** | Implemented & verified (`39/39` unit tests passing) | Active (`accessToken` + `refreshToken` + `token_version`) | `[x]` Resolved in Final Flutter v1.0 |
| 2 | **Pagination (`?page=&limit=`)** | Pending full list integration | Active on all list endpoints (`/clinics`, `/doctors`, `/appointments/me`) | `[ ]` Pending |
| 3 | **409 Conflict Nearest Times** | Handled with follow-up availability refresh | Returns `409 Conflict` on full shift / duplicate booking | `[x]` Resolved in Final Flutter v1.0 |
| 4 | **Official Terms & Privacy Text + FCM** | FCM scoped for Term 2 | WhatsApp notifications handled via background job | `[ ]` Term-2 Optional (`FCM`) |

---

## 3. Production Build & E2E Testing Checklist

- [ ] Confirm exact login & register JSON fields match Backend (`full_name` vs `first_name`/`last_name`, `national_id` 14 digits, `phone`, `email`, `password`).
- [ ] Run end-to-end tests against live AWS staging/production Backend instead of `FakeMapssRepository`:
  ```bash
  flutter run \
    --dart-define=USE_FAKE_API=false \
    --dart-define=BASE_URL=https://<production-domain>/api/v1
  ```
- [ ] Build signed release APK (`flutter build apk --release --dart-define=USE_FAKE_API=false --dart-define=BASE_URL=https://<production-domain>/api/v1`).
