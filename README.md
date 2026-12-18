# MAPSS — Medical Appointment & Patient Scheduling System

**October 6 University Hospital (O6U)** — Graduation Project  
**Supervisor:** Dr. Samy Elsayed Elmokadem

MAPSS digitizes outpatient appointment booking, shift/capacity scheduling, clinic queue management, and reception operations across a Patient Mobile App, a Staff Web Dashboard, and a centralized REST API backed by PostgreSQL.

---

## Repository Structure (Monorepo)

```text
october-university-hospital-booking-graduation-project/
├── backend/            # Node.js + Express.js + PostgreSQL 13+ REST API (/api/v1)
├── dashboard/          # React 18 + TypeScript + Vite Staff Web Dashboard (Reception, Call Center, Admin)
├── mobile/             # Flutter (Dart + flutter_bloc + Dio) Patient Mobile App
├── infra/              # Cloud & DevOps (Docker, Nginx, AWS deployment configs, scripts)
├── docs/               # Technical specs, OpenAPI contract, and cross-team alignment checklists
└── .github/workflows/  # CI/CD pipelines (lint, tests, build, deploy)
```

---

## Tech Stack (Single Source of Truth)

| Layer | Technology |
| :--- | :--- |
| **Backend API** | Node.js, Express.js (JavaScript), PostgreSQL 13+ (`pg`), JWT (`token_version`), bcrypt, RBAC, OpenAPI/Swagger |
| **Web Dashboard** | React 18, TypeScript (strict), Vite, React Router, Axios, Vitest, Puppeteer |
| **Mobile App** | Flutter / Dart, `flutter_bloc`, `Dio`, `flutter_secure_storage`, Arabic/English RTL |
| **Cloud & DevOps** | Docker, Nginx Reverse Proxy, HTTPS, AWS (EC2 / RDS / S3), GitHub Actions CI/CD |

---

## Team Git Workflow (Read Before Pushing!)

1. **Never push directly to `main`.**
   - `main` = **Production** (stable, deployable code only).
   - `develop` = **Integration** (all teams merge here first for end-to-end testing).
2. **Work inside your team's folder only:**
   - Backend Team -> `backend/`
   - Web Dashboard -> `dashboard/`
   - Flutter Team -> `mobile/`
   - Cloud & DevOps -> `infra/` & `.github/workflows/`
3. **How to push your code:**
   ```bash
   git clone https://github.com/AhmedSolimanAshmawy/october-university-hospital-booking-graduation-project.git
   cd october-university-hospital-booking-graduation-project
   git checkout develop
   git pull origin develop

   # Create a feature branch for your work
   git checkout -b feat/<team>-<short-description>
   # Example: feat/backend-initial, feat/dashboard-initial, feat/mobile-initial

   # Add your code inside your folder, commit, and push
   git add .
   git commit -m "feat(backend): add initial API modules and PostgreSQL schema"
   git push -u origin feat/<team>-<short-description>
   ```
4. **Open a Pull Request (PR)** targeting **`develop`** on GitHub for review and merge.

---

## Security & Secrets Rules

- **NEVER** commit `.env`, `.env.local`, `.env.production`, private keys (`*.pem`, `*.key`), or database dumps.
- Always keep `.env.example` up to date with required variable names (without real secrets).
- Review [`docs/ALIGNMENT_CHECKLIST.md`](docs/ALIGNMENT_CHECKLIST.md) before opening an integration PR.
