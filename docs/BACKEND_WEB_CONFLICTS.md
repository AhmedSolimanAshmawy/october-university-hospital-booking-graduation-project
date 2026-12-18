# MAPSS — Backend vs. Web Dashboard Conflicts & Resolution Spec

**Scope:** Integration alignment between **Backend REST API (v1.0 — Node.js/Express/PostgreSQL)** and **Web Dashboard (React 18/TypeScript/Vite)**.  
**Single Source of Truth:** Backend API Specification v1.0 (`Base Path: /api/v1`, `openapi.json`).  
**Priority:** `P0 — Production Blocker` (must be resolved before switching `VITE_USE_MOCK=false` on AWS).

---

## 1. Endpoint Path & HTTP Method Mismatches (12 Endpoints)

All requests use base path `/api/v1` with header `Authorization: Bearer <accessToken>`.

| # | Operation | Web Dashboard (Current — Appendix A) | Backend API v1.0 (Target) | Conflict Type | Required Fix (in `dashboard/src/services/`) |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Staff Login** | `POST /auth/staff/login` | `POST /auth/login` | Wrong path | Change endpoint to `POST /auth/login` |
| 2 | **Patient Search** | `GET /patients/search?q=` | `GET /patients?q=` | Wrong path | Change endpoint to `GET /patients?q=` (min 3 chars, else `400`) |
| 3 | **Shift Availability** | `GET /shifts/availability?date&clinicId&doctorId` | `GET /availability?doctorId=&date=` | Wrong path & params | Change endpoint to `GET /availability` (align optional `clinicId` with Backend) |
| 4 | **Book on Behalf** | `POST /appointments/on-behalf` | `POST /appointments` | Wrong path | Change to `POST /appointments` with `patientId` in request body (`source` inferred from caller role) |
| 5 | **Patient Check-in** | `PATCH /appointments/:id/check-in` | `POST /appointments/:id/check-in` | Wrong HTTP method (`PATCH` vs `POST`) | Change `http.patch(...)` to `http.post(...)` |
| 6 | **Record Cash Payment** | `PATCH /appointments/:id/payment` | `POST /appointments/:id/payment` | Wrong HTTP method (`PATCH` vs `POST`) | Change `http.patch(...)` to `http.post(...)` with body `{ amount }` |
| 7 | **Complete Examination** | `PATCH /appointments/:id/complete` | `POST /appointments/:id/complete` | Wrong HTTP method (`PATCH` vs `POST`) | Change `http.patch(...)` to `http.post(...)` |
| 8 | **Cancel Appointment** | `PATCH /appointments/:id/cancel` | `POST /appointments/:id/cancel` | Wrong HTTP method (`PATCH` vs `POST`) | Change `http.patch(...)` to `http.post(...)` (staff cancel `< 2h` sets `No-Show` / `late_cancel`) |
| 9 | **Reschedule / Modify** | `PATCH /appointments/:id` | `POST /appointments/:id/reschedule` | Wrong path & method | Change to `POST /appointments/:id/reschedule` |
| 10 | **Staff Accounts CRUD** | `GET/POST/PATCH /admin/staff`, `/admin/staff/:id`, `/admin/staff/:id/status` | `GET/POST/PATCH /staff`, `/staff/:id`, `/staff/:id/status` | Wrong prefix (`/admin`) | Remove `/admin` prefix -> use `/staff/*` |
| 11 | **Retry WhatsApp Notification** | `POST /appointments/:id/notifications/retry` | `POST /notifications/:id/retry` | Wrong path & ID (`appointmentId` vs `notificationId`) | Pass `notificationId` to `POST /notifications/:id/retry` (Admin only; confirm if Receptionist needs access) |
| 12 | **Shift Status & Capacity** | `PATCH /shifts/:id/status`, `PATCH /shifts/:id/capacity` | `PATCH /shifts/:id`, `POST /shifts/:id/close`, `POST /shifts/:id/reopen` | Wrong path & method | Use `PATCH /shifts/:id` for capacity/time updates; use `POST /shifts/:id/close` (supports `force=true`) & `POST /shifts/:id/reopen` for status |

### Extra Endpoint Check
- **Patient Booking History:** Dashboard calls `GET /patients/:id/appointments`, while Backend lists `GET /appointments?patientId=:id` (UC-13). Align Dashboard to `GET /appointments?patientId=:id` or add alias in Backend.

---

## 2. Authentication & Response Envelope Conflicts

| Area | Web Dashboard Expects | Backend API v1.0 Provides | Resolution |
| :--- | :--- | :--- | :--- |
| **Login Payload** | `{ token, expiresAt, user }` | `{ accessToken, refreshToken }` (+ `GET /auth/me` for profile/role) | Update Dashboard `AuthContext` & Axios interceptor to read `accessToken` + handle `POST /auth/refresh` (or align exact JSON payload in `openapi.json`) |
| **First-Login Temp Password** | Not explicitly handled in Dashboard Appendix A | `POST /auth/change-password` required for staff with `must_change_password = true` (UC-19) | Ensure Dashboard redirects staff with `must_change_password: true` to change-password screen |
| **Response Envelope** | `{ success: true, data }` / `{ success: false, error: { code, message, details } }` | `ApiResponse.js` & `AppError.js` | Verify Backend `ApiResponse.js` and `errorHandler.middleware.js` output the exact `{ success, data / error }` shape |

---

## 3. RBAC Matrix Conflicts (Admin & Receptionist)

| Action / Use Case | Web Dashboard (`src/auth/permissions.ts`) | Backend RBAC (`allowto.js`) | Impact if Unfixed | Recommended Resolution |
| :--- | :--- | :--- | :--- | :--- |
| **Book on Behalf (`UC-10`)** | `receptionist`, `call_center` (**Admin Denied**) | `receptionist`, `call_center`, **`admin`** (`source = reception`) | Admin cannot book from UI even though API allows it | Add `'admin'` to `appointments.bookOnBehalf` in `permissions.ts` |
| **Record Cash Payment (`UC-15`)** | `receptionist`, **`admin`** | `receptionist` **only** (Admin Denied) | Admin clicks Pay -> Backend returns **`403 Forbidden`** | Remove `'admin'` from `appointments.pay` in `permissions.ts` (or explicitly allow Admin in Backend `allowto.js`) |
| **Complete Exam (`UC-21`)** | `receptionist`, **`admin`** | `receptionist` **only** (Admin Denied) | Admin clicks Complete -> Backend returns **`403 Forbidden`** | Remove `'admin'` from `appointments.complete` in `permissions.ts` (or explicitly allow Admin in Backend `allowto.js`) |
| **Retry WhatsApp (`UC-20`)** | Available in Today's Appointments table (Receptionist) | `POST /notifications/:id/retry` is **Admin only (`A`)** | Receptionist clicks Retry -> Backend returns **`403 Forbidden`** | Either restrict Retry button to Admin in Dashboard, or allow `R` in Backend `allowto.js` |

---

## 4. Backend Production Readiness Blockers (for Web Dashboard)

1. **Unimplemented Placeholders:** `backend/src/modules/departments/` and `backend/src/modules/auditLogs/` currently contain only `.gitkeep` — must be implemented before full Admin dashboard integration.
2. **CORS Configuration:** Backend Express app must whitelist the production Web Dashboard origin (e.g., `https://<domain>` and `https://mapss-dashboard.vercel.app` during staging).
3. **Database Migration & Seeding:** Run `schema.sql` / `migrate.js` and `admin.seeder.js` against live PostgreSQL 13+ so initial Admin login works out of the box.
4. **Environment Switch:** Build Web Dashboard with:
   ```env
   VITE_USE_MOCK=false
   VITE_API_BASE_URL=https://<production-domain>/api/v1
   ```

---

## 5. Documentation Discrepancy (Defense Readiness)

- **Web Dashboard Documentation — Figure 1 (Page 5):** Currently states `Express + TypeScript + MongoDB` in the bottom Backend box.  
  **Fix:** Update diagram text to **`Express + JavaScript + PostgreSQL`** to match the actual Backend implementation.
