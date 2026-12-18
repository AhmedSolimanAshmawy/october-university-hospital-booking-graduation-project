# MAPSS — Medical Appointment & Patient Scheduling System

**October 6 University Hospital (O6U)** — Graduation Project  
**Supervisor:** Dr. Samy Elsayed Elmokadem

MAPSS digitizes outpatient appointment booking, shift/capacity scheduling, clinic queue management, and reception operations across a Patient Mobile App, a Staff Web Dashboard, and a centralized REST API backed by PostgreSQL.

---

## Repository Structure

```text
october-university-hospital-booking-graduation-project/
├── backend/            # Node.js + Express.js + PostgreSQL 13+ REST API (/api/v1)
├── dashboard/          # React 18 + TypeScript + Vite Staff Web Dashboard (Reception, Call Center, Admin)
├── mobile/             # Flutter (Dart + flutter_bloc + Dio) Patient Mobile App
├── infra/              # Cloud & DevOps (Docker, Nginx, AWS deployment configs, scripts)
├── docs/               # Technical specs, OpenAPI contract, and integration alignment docs
└── .github/workflows/  # CI/CD pipelines (lint, tests, build, deploy)
```

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Backend API** | Node.js, Express.js (JavaScript), PostgreSQL 13+ (`pg`), JWT (`token_version`), bcrypt, RBAC, OpenAPI/Swagger |
| **Web Dashboard** | React 18, TypeScript (strict), Vite, React Router, Axios, Vitest, Puppeteer |
| **Mobile App** | Flutter / Dart, `flutter_bloc`, `Dio`, `flutter_secure_storage`, Arabic/English RTL |
| **Cloud & DevOps** | Docker, Nginx Reverse Proxy, HTTPS, AWS (EC2 / RDS / S3), GitHub Actions CI/CD |

---

## Security & Configuration

- Environment secrets (`.env`, private keys, credentials) are excluded via `.gitignore`; use `.env.example` templates for setup.
- Cross-module API contract & integration notes are tracked in [`docs/ALIGNMENT_CHECKLIST.md`](docs/ALIGNMENT_CHECKLIST.md).
