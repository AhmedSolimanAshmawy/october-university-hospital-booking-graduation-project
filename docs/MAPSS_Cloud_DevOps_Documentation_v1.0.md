# Medical Appointment and Patient Scheduling System (MAPSS)
## Cloud Infrastructure & DevOps Engineering — Technical Documentation (Version 1.0 — December 2026)

**Client Organization:** Hospital of October 6 University (O6U)  
**Prepared By:** Ahmed Soliman Ahmed Ashmawy (أحمد سليمان أحمد عشماوي)  
**Student ID & Major:** `23013413` | **Major:** Network Technology (`NT`)  
**Engineering Track:** Cloud & DevOps Engineering  
**Academic Supervisor:** Dr. Samy Elsayed Elmokadem  
**Official Monorepo:** `https://github.com/AhmedSolimanAshmawy/october-university-hospital-booking-graduation-project`

---

> **Single Source of Truth & Ground-Truth Alignment:**  
> All architectural specifications, Docker build flags, Nginx reverse-proxy routes, health probes, and CI pipelines strictly conform to **Backend API v1.0 (`backend/src/config/openapi.json`)**: Base Path `/api/v1`, **60 REST endpoints across 7 modules** implemented in **Node.js 20 LTS + Express.js (JavaScript)** with **PostgreSQL 16** (12 normalized tables), serving the **React 18.3 + TypeScript 5.6 + Vite 5.4** Staff Web Dashboard and the **Flutter (`^3.12.2`)** Patient Mobile App.

---

## Table of Contents
1. [Scope, Monorepo Architecture & System Interfaces](#1-scope-monorepo-architecture--system-interfaces)
2. [Eight-Week Execution Plan & Deliverables](#2-eight-week-execution-plan--deliverables)
3. [Cloud & DevOps Technology Stack](#3-cloud--devops-technology-stack)
4. [Cloud Architecture & Infrastructure Implementation](#4-cloud-architecture--infrastructure-implementation)
5. [Engineering Calculations & Capacity Planning](#5-engineering-calculations--capacity-planning)
6. [Current Implementation Status (Semester 1 vs. Semester 2 Roadmap)](#6-current-implementation-status-semester-1-vs-semester-2-roadmap)
7. [Engineering Challenges & DevOps Solutions](#7-engineering-challenges--devops-solutions)
8. [Appendix — Infrastructure Configuration Reference](#8-appendix--infrastructure-configuration-reference)

---

## 1. Scope, Monorepo Architecture & System Interfaces

### 1.1 Cloud & DevOps Engineering Scope
The Cloud & DevOps Engineering track bridges application engineering and hospital production operations for **MAPSS** at the Hospital of October 6 University, delivering a **secure, production-ready AWS architecture at $29.59/month ($0.00 for the first 6 months using $200 AWS Free Tier credits)**:
- **Monorepo Governance & Branch Protection:** Maintains repository structure, `.gitignore` secret exclusions, pull-request quality gates, and branch promotion across `feat/*`, `develop`, and `main`.
- **Containerization & Orchestration:** Authors multi-stage, non-root Alpine Dockerfiles (`infra/docker/backend.Dockerfile`, `infra/docker/dashboard.Dockerfile`) and deterministic Docker Compose orchestration (`infra/docker-compose.prod.yml`).
- **Edge Routing & API Gateway:** Configures Nginx 1.27 reverse proxy rules, Gzip compression, immutable static asset caching, React Router SPA fallback, security headers, and multi-tier rate limiting (`infra/nginx/nginx.conf`).
- **Cost-Optimized AWS Cloud Architecture:** Offloads static SPA traffic to S3 + CloudFront (1 TB/mo Free Tier), runs Node.js 20 API + Nginx on ARM64 Graviton2 (`EC2 t4g.small`), isolates Amazon RDS PostgreSQL 16 inside a zero-internet Private DB Subnet (`10.0.21.0/24`), and automates daily encrypted backups to Amazon S3 (`infra/scripts/backup-postgres-s3.sh`).
- **Cross-Module Contract Enforcement:** Audits API, RBAC, and environment contracts across Backend v1.0, Web Dashboard, and Flutter Mobile prior to production cutover.

### 1.2 Monorepo Structure & Infrastructure Layout

```text
october-university-hospital-booking-graduation-project/
├── backend/            # Node.js 20 LTS + Express.js (JavaScript) + PostgreSQL 16 API (/api/v1, 60 endpoints)
├── dashboard/          # React 18.3 + TypeScript 5.6 + Vite 5.4 Staff Web Dashboard (72 Vitest, 35 E2E)
├── mobile/             # Flutter (SDK ^3.12.2, flutter_bloc 9.1.1, Dio) Patient App (22 screens, 39/39 tests)
├── infra/              # Dockerfiles, docker-compose.prod.yml, nginx.conf, backup-postgres-s3.sh
├── docs/               # Cross-module alignment checklists, OpenAPI v1.0 specs, figures & book documentation
└── .github/workflows/  # Monorepo CI/CD quality gates (ci.yml) targeting develop and main
```

### 1.3 Cross-Module Interfaces & API v1.0 Contract Alignment

| System Module | Technical Stack & Scope | Enforced Cloud & Contract Alignment |
| :--- | :--- | :--- |
| **Backend REST API (`backend/`)** | Node.js 20 LTS + Express.js (JavaScript), 60 REST endpoints across 7 modules, `pg` parameterized SQL, `schema.sql`, `migrate.js`, `admin.seeder.js`. | Enforced `GET /api/v1/health` verifying both Express HTTP readiness and PostgreSQL pool connectivity; standardized `TZ=Africa/Cairo`, CORS origin whitelisting, and unified `{ success, data / error }` envelopes. |
| **Staff Web Dashboard (`dashboard/`)** | React 18.3 + TypeScript 5.6 + Vite 5.4 SPA (`https://mapss-dashboard.vercel.app` staging; CloudFront/S3 production). | Aligned 12 endpoint paths & HTTP methods to Backend v1.0 (`POST /auth/login`, `GET /patients?q=`, `GET /availability`, `POST` appointment lifecycle actions, `/staff/*`, `POST /notifications/:id/retry`) and `VITE_USE_MOCK=false`. |
| **Patient Mobile App (`mobile/`)** | Flutter SDK `^3.12.2`, `flutter_bloc 9.1.1`, `Dio`, `flutter_secure_storage`, 22 active screens, `39/39` passing unit tests. | Aligned shift-based booking via `shiftId`, fallback duplicate verification via `GET /appointments/me`, token refresh via `POST /auth/refresh`, gating Term-2 features in `lib/core/config.dart`, and `--dart-define=USE_FAKE_API=false`. |
| **Security & Access Governance** | JWT Bearer + `token_version` revocation, `bcrypt` hashing, 4-role RBAC (`P`, `R`, `C`, `A`), TLS 1.3, rate limits, secret hygiene. | Synchronized RBAC matrix across Dashboard `permissions.ts` and Backend `allowto.js`; enforced Nginx rate limiting (`10r/m` on `/api/v1/auth/`), AWS Security Group chaining (`sg-web` -> `sg-rds`), KMS encryption, and SSM Parameter Store secrets. |

---

## 2. Eight-Week Execution Plan & Deliverables

| Week | Engineering Focus | Key Technical Deliverables Completed | Status |
| :-: | :--- | :--- | :-: |
| **Week 1** | Monorepo & Governance Setup | Initialized GitHub monorepo (`backend/`, `dashboard/`, `mobile/`, `infra/`, `docs/`), configured `.gitignore` secret exclusions, branch protection rules, and PR workflow. | Completed |
| **Week 2** | Containerization Foundations | Authored multi-stage `backend.Dockerfile` (Node 20 Alpine, non-root `USER node`, `TZ=Africa/Cairo`) and `dashboard.Dockerfile` (Vite build -> Nginx 1.27 Alpine). | Completed |
| **Week 3** | Nginx Gateway & Compose Stack | Built `infra/nginx/nginx.conf` (Gzip, HSTS, security headers, `auth_limit`/`api_limit` rate limiting, SPA fallback) and `docker-compose.prod.yml` with PostgreSQL 16 + migration ordering. | Completed |
| **Week 4** | Cost-Optimized AWS VPC & Security | Designed Lean Single-AZ VPC (`10.0.0.0/16`) with isolated Private DB Subnet (`10.0.21.0/24`), chained SGs (`sg-web` -> `sg-rds`), IAM roles, and SSM Parameter Store schema. | Completed |
| **Week 5** | CI/CD Pipeline Automation | Implemented `.github/workflows/ci.yml` covering infrastructure syntax checks (Compose, `nginx -t`, Bash lint) plus conditional quality gates for Backend, Dashboard, and Flutter. | Completed |
| **Week 6** | Backup Automation & TCO Optimization | Created `infra/scripts/backup-postgres-s3.sh` (`pg_dump -Fc`, SHA-256, AES-256 S3 upload) and optimized AWS TCO down 60% from $74.95/mo to **$29.59/mo** ($0.00114/booking). | Completed |
| **Week 7** | Cross-Module Contract Auditing | Audited Backend v1.0 (60 endpoints) against Web Dashboard (12 path/method mismatches, 4 RBAC rules) and Flutter App (7 contract items) in `docs/ALIGNMENT_CHECKLIST.md`. | Completed |
| **Week 8** | Staging Validation & Book Release | Verified Vercel Dashboard demo, prepared AWS cutover runbooks, finalized architecture diagrams, and compiled Technical Documentation v1.0. | Completed |

---

## 3. Cloud & DevOps Technology Stack

| Infrastructure Layer | Selected Technology / Service | Cost-Optimized Engineering Rationale & MAPSS Role |
| :--- | :--- | :--- |
| **Cloud Provider & Region** | AWS (`eu-central-1` Frankfurt) | Low-latency routing to Cairo (~45–65 ms RTT), full Free Tier / $200 credits eligibility, and mature RDS/CloudFront support. |
| **Network Isolation** | Amazon VPC (`10.0.0.0/16`): Public + Private DB Subnet | Places EC2 in Public Subnet (`10.0.1.0/24`) and isolates RDS in Private Subnet (`10.0.21.0/24`) — eliminates $32/mo NAT Gateway cost. |
| **Compute Runtime** | `EC2 t4g.small` (Graviton2 — 2 vCPU ARM64, 2 GB RAM) | $12.26/mo on-demand; delivers up to 40% better price-performance for Node.js 20 than x86 with 73% free RAM headroom. |
| **Database Engine** | Amazon RDS PostgreSQL 16 (`db.t4g.micro`, 20 GB `gp3`) | $13.98/mo Single-AZ with automated daily backups + PITR, 3,000 IOPS, KMS encryption, and one-click Multi-AZ upgrade readiness. |
| **Edge, CDN & TLS** | Route 53, ACM (TLS 1.3), CloudFront + S3 | Serves React SPA `dist/` at $0 egress within CloudFront 1 TB/mo Free Tier; free managed SSL certificates via ACM. |
| **Containerization** | Docker 26+ (Multi-Stage Alpine) & Docker Compose v2 | Guarantees parity between local staging and cloud compute; drops privileges to non-root `USER node` and embeds `HEALTHCHECK` probes. |
| **Reverse Proxy** | Nginx `1.27-alpine` | Runs directly on EC2/Docker host — eliminates $17/mo ALB overhead in Lean Production while enforcing rate limits, HSTS, and Gzip. |
| **CI/CD & Registry** | GitHub Actions (`ci.yml`) + GHCR / Amazon ECR | Automates syntax checks, ESLint/TypeScript/Vitest/Flutter unit tests, Docker multi-stage builds, and health-gated deployments. |
| **Secrets & Monitoring** | AWS IAM, SSM Parameter Store (KMS), CloudWatch, S3 | Zero hardcoded credentials via KMS `SecureString`; centralizes logs, SLA alarms, and AES-256 encrypted daily `pg_dump` archives. |

---

## 4. Cloud Architecture & Infrastructure Implementation

### 4.1 Cost-Optimized Lean AWS Production & Container Strategy
- **Static Offloading ($0 Compute Cost):** React SPA (`dist/`) is served from Amazon S3 + CloudFront with free ACM TLS 1.3 (9.22 GB/mo sits well inside the 1 TB/mo Free Tier).
- **Single Graviton2 Node ($12.26/mo):** `EC2 t4g.small` in Public Subnet `10.0.1.0/24` runs Nginx + Node.js 20 / Express API (`:3000`) + `noShow.job.js`.
- **Isolated RDS PostgreSQL 16 ($13.98/mo):** `db.t4g.micro` (20 GB `gp3`) sits inside Private DB Subnet `10.0.21.0/24` (zero public IP, no IGW), accepting `:5432` strictly from `sg-web`.

![Figure 1: Cost-Optimized AWS Cloud Production Architecture](figures/fig_aws_lean_presentation.png)

![Figure 2: Portable Docker Compose & Nginx Reverse Proxy Container Topology](figures/fig2_docker_nginx_topology.png)

### 4.2 VPC Network Topology & Subnet CIDR Math (`10.0.0.0/16`)

$$\text{Usable Hosts per /24 Subnet} = 2^{(32 - 24)} - 5 = 256 - 5 = \mathbf{251\text{ usable IP addresses}}$$

| Subnet Name | CIDR Block | Usable IPs | Deployment Tier | Routing & Hosted Resources |
| :--- | :--- | :-: | :-: | :--- |
| **Public Subnet A** | `10.0.1.0/24` | 251 | Active (Lean) | Route `0.0.0.0/0 -> IGW`; `EC2 t4g.small` (Nginx + Node.js API + Jobs), `sg-web`. |
| **Private DB Subnet A** | `10.0.21.0/24` | 251 | Active (Lean) | Local VPC route only (**No IGW / Zero Public IP**); RDS PostgreSQL 16 (`sg-rds`). |
| **Reserved AZ-B / Multi-AZ** | `10.0.2.0/24`, `.11–12.0/24`, `.22.0/24` | 4 × 251 | Scale-Up Ready | Pre-allocated for ALB, Private App ASG, and RDS Multi-AZ Sync Standby. |

### 4.3 Multi-Stage Docker Containerization & Runtime Hardening
- **`infra/docker/backend.Dockerfile`:** Multi-stage Node 20 Alpine build (`npm ci --omit=dev`), `TZ=Africa/Cairo`, non-root `USER node`, `EXPOSE 3000`, `HEALTHCHECK` probing `http://127.0.0.1:3000/api/v1/health`.
- **`infra/docker/dashboard.Dockerfile`:** Multi-stage Node 20 Alpine Vite build (`VITE_USE_MOCK=false`, `VITE_API_BASE_URL=/api/v1`) outputting static `dist/` into `nginx:1.27-alpine`.

### 4.4 Nginx Reverse Proxy, SPA Routing, Rate Limiting & TLS
- **Rate Limiting:** `auth_limit` (`10r/m`, `burst=5`) on `/api/v1/auth/` and `api_limit` (`30r/s`, `burst=50`) on `/api/v1/`.
- **SPA Routing & Caching:** `try_files $uri $uri/ /index.html;` for client-side routes; `max-age=31536000, immutable` on `/assets/`; `no-cache` on `index.html`.
- **Security Headers & Proxy:** Enforces HSTS, `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy`, Gzip level-6, and forwards `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto` to `http://mapss_api:3000`.

### 4.5 Environment Configuration & Zero-Secret Governance
- **Backend API:** `NODE_ENV=production`, `TZ=Africa/Cairo`, `DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET` (via AWS SSM KMS `SecureString` / runtime `.env`).
- **Web Dashboard:** `VITE_USE_MOCK=false`, `VITE_API_BASE_URL=https://api.mapss-o6u.org/api/v1`.
- **Flutter Mobile App:** `--dart-define=USE_FAKE_API=false --dart-define=BASE_URL=https://api.mapss-o6u.org/api/v1`.

### 4.6 GitHub Actions CI/CD Pipeline & Automated Health Verification
![Figure 3: MAPSS Monorepo Git Governance & GitHub Actions CI/CD Pipeline](figures/fig3_cicd_pipeline.png)

### 4.7 4-Layer Defense-in-Depth Security & Backup / Disaster Recovery
![Figure 4: 4-Layer Defense-in-Depth Cloud Security Architecture on AWS](figures/fig_aws_security_presentation.png)

### 4.8 Optional Multi-AZ Enterprise Scale-Up Path
![Figure 5: Optional Multi-AZ Enterprise Scale-Up Reference Architecture](figures/fig1_aws_multi_az_architecture.png)

---

## 5. Engineering Calculations & Capacity Planning

### 5.1 Hospital Workload & Peak Traffic Sizing (RPS)
- **Outpatient Capacity:** 20 clinics, ~35 active doctors/day $\times 2$ shifts/day $= 70\text{ shifts/day} \times 20\text{ capacity} = 1,400$ max daily slots.
- **Realistic Active Load:** $1,000\text{ bookings/day}$ ($26,000/\text{month}$, $312,000/\text{year}$).
- **Daily API Volume:** Mobile ($3,000\text{ sessions} \times 12 = 36,000$) + Dashboard 30s auto-refresh ($12\text{ terminals} \times 1,200 = 14,400$) + Staff interactive actions ($9,600$) $= \mathbf{60,000\text{ req/day}}$ ($\mathbf{1.80\text{M req/month}}$).
- **Average RPS (12-hr window, $43,200\text{ s}$):** $\text{RPS}_{\text{avg}} = 60,000 / 43,200 = \mathbf{1.39\text{ req/s}}$.
- **Morning Rush (8:00–10:00 AM, $45\%$ of traffic in $7,200\text{ s}$):** $\text{RPS}_{\text{window}} = 27,000 / 7,200 = \mathbf{3.75\text{ req/s}}$.
- **Micro-Burst Peak ($10\times$ factor):** $\text{RPS}_{\text{peak}} = \mathbf{37.5\text{ req/s}}$; **Design Capacity Target** $= \mathbf{100\text{ req/s}}$ ($2.67\times$ safety margin).

### 5.2 Compute & PostgreSQL Connection Pool Sizing (Little's Law)
- **Little's Law ($L = \lambda \times W$):** At $\lambda = 100\text{ req/s}$ and mean latency $W = 0.035\text{ s}$ ($35\text{ ms}$), $L = \mathbf{3.5}$ concurrent in-flight requests (worst-case $W = 120\text{ ms} \Rightarrow L = \mathbf{12}$).
- **Connection Pool:** `pg.Pool` `max = 20` connections ($< 87$ RDS `db.t4g.micro` limit).
- **RAM Budget (`EC2 t4g.small`, 2 vCPU, 2,048 MB):** OS + Nginx + Node.js (PM2) + CloudWatch agent uses `~550 MB` (**73% free RAM headroom**).

### 5.3 PostgreSQL 12-Table Storage & 5-Year Growth Model

| PostgreSQL Table(s) | Annual Rows | Avg Row Size | Annual Raw (MB) | 5-Year Raw (MB) |
| :--- | ---: | ---: | ---: | ---: |
| `users` | 40,000 | 650 B | 26.00 | 130.00 |
| `appointments` | 312,000 | 520 B | 162.24 | 811.20 |
| `notifications` | 780,000 | 380 B | 296.40 | 1,482.00 |
| `audit_logs` | 450,000 | 600 B | 270.00 | 1,350.00 |
| `shifts` | 21,840 | 280 B | 6.12 | 30.60 |
| 7 structural & junction tables | ~1,500 | varies | 2.00 | 10.00 |
| **Total Raw Tuple Data** | **1,605,340** | **—** | **762.76 MB/yr** | **3,813.80 MB** |

- With $+45\%$ B-Tree / partial-unique index (`appointments_no_duplicate_active_booking`) & page overhead and $+25\%$ WAL/temp buffers ($\times 1.70$ multiplier): $\mathbf{1,296.69\text{ MB/year} \approx 1.30\text{ GB/year}}$.
- **5-Year Cumulative Footprint:** $1.30 \times 5 = \mathbf{6.50\text{ GB}}$ $\Rightarrow$ `20 GB gp3` RDS volume provides **$3.08\times$ 5-year storage headroom** ($3,000\text{ IOPS}$, $125\text{ MB/s}$).

### 5.4 Network Bandwidth & Monthly Egress Calculation
- **API JSON Egress:** $1.80\text{M req/mo} \times 4.5\text{ KB} = \mathbf{7.72\text{ GB/month}}$.
- **Dashboard SPA Static Delivery (~185 KB compressed):** $\mathbf{< 1.50\text{ GB/month}}$.
- **Total Egress:** $\approx \mathbf{9.22\text{ GB/month}}$ ($0.00$ egress charge within CloudFront `1 TB/mo` & EC2 `100 GB/mo` free tiers).

### 5.5 High Availability, SLA (99.5% -> 99.94%), RTO & RPO Math
- **Lean Single-AZ Production SLA:** **`99.5%` uptime** (Automated Daily RDS Backups + PITR + S3 snapshots).
- **Multi-AZ Scale-Up SLA:** $\text{SLA}_{\text{EC2, 2-AZ}} = 1 - (1 - 0.995)^2 = 99.9975\% \Rightarrow \text{SLA}_{\text{total}} = 100\% \times 99.99\% \times 99.9975\% \times 99.95\% = \mathbf{99.94\%}$ ($8\times$ downtime reduction: `5.48 hrs/yr` vs `43.8 hrs/yr`; $\text{RPO} \approx 0\text{ s}$, $\text{RTO} = 60\text{–}120\text{ s}$).

### 5.6 AWS Cost Optimization ($29.59/mo) & Unit Economics ($0.00114)

#### Table A — Primary Lean AWS Production (`eu-central-1`, On-Demand USD)

| AWS Service / Resource | Sizing & Pricing Basis | Monthly Cost |
| :--- | :--- | ---: |
| `EC2 t4g.small` (Graviton2) | 2 vCPU ARM64, 2 GB RAM — Nginx + Express API + Jobs | $12.26 |
| `EBS gp3` Storage | 20 GB @ $0.08/GB-mo | $1.60 |
| `RDS PostgreSQL 16 (db.t4g.micro)` | Single-AZ + 20 GB `gp3` + Automated Backups (PITR) | $13.98 |
| `S3 + CloudFront + ACM SSL` | React Dashboard `dist/` + Encrypted Backups | $0.35 |
| `Route 53 DNS` | Hosted Zone + ~2M queries | $0.90 |
| `CloudWatch + SSM Parameter Store` | API/Nginx Log Streams + Alarms + KMS Secrets | $0.50 |
| **Total Lean Production (On-Demand)** | **Annual: $355.08/yr (1-Yr Savings Plan: ~$21.00/mo)** | **$29.59 / mo** |

#### Table B — Deployment Cost Comparison

| Tier | Monthly Cost | Annual TCO | Use Case & Key Advantage |
| :--- | ---: | ---: | :--- |
| **Initial Launch (First 6 Months)** | **$0.00 / mo** | $0.00 (6 mos) | Covered 100% by **$200 AWS Free Tier Credits** |
| **Lean Single-AZ Production (Primary)** | **$29.59 / mo** | $355.08 / yr | **60% cheaper** than Multi-AZ; saves **$544.32/yr** w/ full DB isolation |
| **Multi-AZ Scale-Up (Optional Future)** | $74.95 / mo | $899.40 / yr | Adds ALB + 2-AZ ASG + Sync RDS (`99.94%` SLA) |

- **Unit Cost per Appointment ($26,000\text{ bookings/month}$):** $\$29.59 / 26,000 = \mathbf{\$0.00114\text{ per appointment}}$ (~1/10th of a US cent!).

---

## 6. Current Implementation Status (Semester 1 vs. Semester 2 Roadmap)

| Domain / Component | First-Semester Verified Status (Completed) | Second-Semester Roadmap (Pending Cutover) |
| :--- | :--- | :--- |
| **Container & Gateway Artifacts** | `backend.Dockerfile`, `dashboard.Dockerfile`, `nginx.conf`, `docker-compose.prod.yml`, and `backup-postgres-s3.sh` authored and validated. | Provision live Lean AWS `EC2 t4g.small` + Private `RDS db.t4g.micro` in `eu-central-1` with ACM TLS 1.3. |
| **CI/CD & Quality Gates** | `.github/workflows/ci.yml` active for `develop` and `main`; Dashboard (72 Vitest, 35 E2E) & Flutter (39/39 unit tests) verified. | Enable automated ECR/GHCR deploy step once all modules merge to `main`. |
| **Backend Production Readiness** | 60 REST endpoints designed in `openapi.json`; `schema.sql`, `migrate.js`, `admin.seeder.js`, and `GET /api/v1/health` specified. | Implement placeholder modules (`departments/`, `auditLogs/`), whitelist CORS origins, and run live DB migrations. |
| **Client Production Cutover** | Dashboard live on Vercel staging demo; Flutter 22 active screens running on `FakeMapssRepository`. | Execute 12 Dashboard endpoint/RBAC fixes, complete Flutter pagination/live E2E testing with `USE_FAKE_API=false`, and flip `VITE_USE_MOCK=false`. |

---

## 7. Engineering Challenges & DevOps Solutions

1. **University Hospital Budget Control:** Eliminated idle NAT Gateways (~$32/mo) and ALBs (~$17/mo), engineering Lean AWS Production on Graviton2 + CloudFront/S3 at **$29.59/mo** (60% cheaper, $0 for 6 mos w/ $200 credits, `$0.00114`/booking).
2. **Cross-Module API Contract Drift:** Enforced `openapi.json` as Single Source of Truth and cataloged 12 Dashboard mismatches, 4 RBAC rules, and 7 Flutter mismatches in `docs/ALIGNMENT_CHECKLIST.md`.
3. **SPA 404 Errors on Browser Refresh:** Configured Nginx `try_files $uri $uri/ /index.html;` with `no-cache` on `index.html` and immutable 1-year caching on `/assets/`.
4. **Timezone Drift (`Africa/Cairo` vs. UTC):** Installed `tzdata` and set `TZ=Africa/Cairo` / `PGTZ=Africa/Cairo` while retaining UTC `TIMESTAMPTZ` storage in PostgreSQL.
5. **Secret Leakage Prevention:** Blocked `.env` and key files via `.gitignore` and mandated AWS SSM Parameter Store (`SecureString`) runtime injection.
6. **DB Startup Race Condition:** Ordered container dependencies using `pg_isready` (`service_healthy`) and an init `migrate` container (`service_completed_successfully`).
7. **Concurrent Booking Stress & Pool Limits:** Capped `pg.Pool` at `max=20` (`< 87` RDS limit) paired with Nginx `30r/s` rate limits and partial unique DB indexes.
8. **Zero-Downtime Migration Ordering:** Pipeline executes `node src/config/migrate.js` strictly prior to rolling service swaps and `GET /api/v1/health` checks.

---

## 8. Appendix — Infrastructure Configuration Reference

All production infrastructure artifacts reside inside the monorepo:
- `infra/docker/backend.Dockerfile`
- `infra/docker/dashboard.Dockerfile`
- `infra/nginx/nginx.conf`
- `infra/docker-compose.prod.yml`
- `infra/scripts/backup-postgres-s3.sh`
- `.github/workflows/ci.yml`
