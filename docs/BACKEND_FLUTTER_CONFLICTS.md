# MAPSS — Backend vs. Flutter Mobile App Conflicts & Resolution Spec

**Scope:** Integration alignment between **Backend REST API (v1.0 — Ahmed Shaaban & Backend Team)** and **Flutter Patient Mobile App (Abdelrahman Ahmed Bahy Mahmoud — Dev 1 UI, Omar Adel Ahmed Dawood — Dev 2 Data/API)**.  
**Single Source of Truth:** Backend API Specification v1.0 (`Base Path: /api/v1`, `openapi.json`).  
**Priority:** `P1 — Required before switching USE_FAKE_API=false for Production APK`.

---

## 1. Major Functional & Contract Mismatches (7 Items)

| # | Feature / Flow | Flutter Mobile App (Current) | Backend API v1.0 (Current) | Impact if Unfixed | Recommended Resolution |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Booking Model: Time Slots vs. Shifts** | Booking screen selects specific **time slots** (`10:00`, `10:30`, `10:45`) inside Morning/Evening periods | Backend models **Shifts** (`start_time`–`end_time`, `capacity`, sequential `queue_number` via `GET /availability?doctorId=&date=`) | Flutter UI cannot render or submit `shiftId` cleanly against real `GET /availability` & `POST /appointments` | Align Flutter booking step to select a **Shift** (showing remaining capacity) OR have Backend return shift slots consistently in `openapi.json` |
| 2 | **Patient Reschedule Button** | Visible on Appointment card & Appointment details screen | `POST /appointments/:id/reschedule` is **Staff-only** (`R`, `C`, `A`) | Patient tapping Reschedule receives **`403 Forbidden`** | Hide Reschedule button for patients in MVP (or feature-flag for Term 2) |
| 3 | **Live Queue Tracking** | Calls `GET /appointments/:id/queue` every 5 seconds | **Not in the 60 MVP endpoints** | Screen fails with **`404 Not Found`** on real backend | Add lightweight `GET /appointments/:id/queue` endpoint in Backend (queries active shift `appointments`), OR feature-flag for Term 2 |
| 4 | **Idempotency & Lost-Reply Check** | Sends `Idempotency-Key` header on `POST /appointments` and polls `GET /appointments/by-request/:requestId` on timeout/5xx | **Not in the 60 MVP endpoints** (Backend prevents duplicates via partial unique index returning `409`) | Status-check screen fails with **`404 Not Found`** | Add `Idempotency-Key` support in Backend, OR have Flutter fallback to `GET /appointments/me` to check if booking exists |
| 5 | **Registration OTP Screen** | Shows 6-digit SMS OTP verification screen right after `POST /auth/register` | OTP is only implemented for **`POST /auth/forgot-password`** & **`POST /auth/reset-password`**; `POST /auth/register` creates account immediately | Sign-up flow gets stuck waiting for an OTP endpoint that does not exist | Skip OTP screen on sign-up in MVP (go straight to Home after `201 Created`) until Term 2 SMS gateway is integrated |
| 6 | **In-App Notifications Screen** | Patient notifications list with mark-as-read | `GET /notifications` is **Admin-only (`A`)** for WhatsApp delivery logs | Patient opening notifications bell gets **`403 Forbidden`** | Hide/feature-flag in-app notifications list for Term 2, OR add `GET /notifications/me` in Backend |
| 7 | **Delete Account Screen** | Confirmation dialog in Profile settings | **Not in the 60 MVP endpoints** | Tapping confirm fails with **`404 Not Found`** | Feature-flag / disable in MVP until Term 2 endpoint is added |

---

## 2. Pending Client-Side Features (Flutter Dev 2 — `ApiMapssRepository`)

| # | Item | Current Flutter Status | Backend v1.0 Status | Action Needed |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Token Refresh (`POST /auth/refresh`)** | Pending (`401` currently forces immediate logout) | Active (`accessToken` + `refreshToken` + `token_version`) | Implement Dio interceptor retry with `POST /auth/refresh` before logging user out |
| 2 | **Pagination (`?page=&limit=`)** | Pending | Active on all list endpoints (`/clinics`, `/doctors`, `/appointments/me`) | Parse pagination metadata in `ApiMapssRepository` |
| 3 | **409 Conflict Nearest Times** | "Slot already booked" screen expects nearest available times in `409` error body | Returns `409 Conflict` on full shift / duplicate booking | Align `409` JSON error payload or trigger a follow-up `GET /availability` call from Flutter |
| 4 | **Official Terms & Privacy Text + FCM** | Temporary summary text / Push notifications pending | WhatsApp notifications handled via background job | Finalize legal text before release; keep FCM scoped for Term 2 |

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
