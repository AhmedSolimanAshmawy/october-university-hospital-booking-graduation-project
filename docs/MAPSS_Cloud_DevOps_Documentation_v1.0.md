# Medical Appointment and Patient Scheduling System (MAPSS)
## Cloud Infrastructure & DevOps Engineering — Technical Documentation (Version 1.0 — December 2026)

**Client Organization:** Hospital of October 6 University (O6U)  
**Team Member (Author):** Ahmed Soliman Ahmed Ashmawy (أحمد سليمان أحمد عشماوي)  
**Student ID & Major:** `23013413` | **Major:** Network Technology (`NT`)  
**Role:** Cloud & DevOps Engineer  
**Academic Supervisor:** Dr. Samy Elsayed Elmokadem  
**Official Monorepo:** `https://github.com/AhmedSolimanAshmawy/october-university-hospital-booking-graduation-project`

---

> **Single Source of Truth & Ground-Truth Alignment:**  
> All architectural specifications, Docker build flags, Nginx reverse-proxy routes, health probes, and CI pipelines strictly conform to **Backend API v1.0 (`backend/src/config/openapi.json`)**: Base Path `/api/v1`, **60 REST endpoints across 7 modules** implemented in **Node.js 20 LTS + Express.js (JavaScript)** with **PostgreSQL 16** (12 normalized tables), serving the **React 18.3 + TypeScript 5.6 + Vite 5.4** Staff Web Dashboard and the **Flutter (`^3.12.2`)** Patient Mobile App.

---

## Table of Contents
1. [Role, Scope & Cross-Team Interfaces](#1-role-scope--cross-team-interfaces)
2. [Eight-Week Execution Plan & Deliverables](#2-eight-week-execution-plan--deliverables)
3. [Cloud & DevOps Technology Stack](#3-cloud--devops-technology-stack)
4. [Cloud Architecture & Infrastructure Implementation](#4-cloud-architecture--infrastructure-implementation)
5. [Engineering Calculations & Capacity Planning](#5-engineering-calculations--capacity-planning)
6. [Current Implementation Status (Semester 1 vs. Semester 2 Roadmap)](#6-current-implementation-status-semester-1-vs-semester-2-roadmap)
7. [Engineering Challenges & DevOps Solutions](#7-engineering-challenges--devops-solutions)
8. [Appendix — Production Infrastructure Configuration Reference](#8-appendix--production-infrastructure-configuration-reference)

---

## 1. Role, Scope & Cross-Team Interfaces

### 1.1 Cloud & DevOps Responsibilities & Governance
The Cloud & DevOps Engineering track bridges application engineering and hospital production operations for **MAPSS** at the Hospital of October 6 University:
- **Monorepo Governance & Branch Protection:** Maintains repository structure, `.gitignore` secret exclusions, pull-request quality gates, and branch promotion across `feat/*`, `develop`, and `main`.
- **Containerization & Orchestration:** Authors multi-stage, non-root Alpine Dockerfiles (`infra/docker/backend.Dockerfile`, `infra/docker/dashboard.Dockerfile`) and deterministic Docker Compose orchestration (`infra/docker-compose.prod.yml`).
- **Edge Routing & API Gateway:** Configures Nginx 1.27 reverse proxy rules, Gzip compression, immutable static asset caching, React Router SPA fallback, security headers, and multi-tier rate limiting (`infra/nginx/nginx.conf`).
- **AWS Cloud Architecture & Data Protection:** Designs the target Multi-AZ VPC (`10.0.0.0/16`), EC2 Auto Scaling Group (`t4g.small`), Amazon RDS PostgreSQL 16 Multi-AZ cluster, S3 + CloudFront SPA delivery, ACM TLS 1.3 certificates, IAM least-privilege roles, SSM Parameter Store secrets, and encrypted daily `pg_dump` backups (`infra/scripts/backup-postgres-s3.sh`).
- **Cross-Team API Contract Enforcement:** Tracks and audits integration alignment across Backend v1.0, Web Dashboard, and Flutter Mobile before disabling mock data modes in production builds.

### 1.2 Full 8-Member Official Roster & Monorepo Layout

| # | Official Student Name | Student ID | Major | Assigned Track & Primary Monorepo Scope |
| :-: | :--- | :-: | :-: | :--- |
| 1 | **Ahmed Soliman Ahmed Ashmawy** | `23013413` | NT | **Cloud & DevOps Engineer** (`infra/`, `.github/workflows/`, AWS, Docker, Nginx, CI/CD) |
| 2 | Ahmed Shaaban Tantawy Hafez | `23018238` | NT | **Backend Developer** (`backend/` — Node.js 20, Express.js JS, PostgreSQL 16, OpenAPI v1.0) |
| 3 | Gamal Abdel Nasser Thabit Abdelgawad | `23016039` | NT | Team Member (Backend / Security / Infrastructure collaboration) |
| 4 | Adham Tarek Ahmed Mohamed Hommam | `23014791` | NT | Team Member (Backend / Security / Quality collaboration) |
| 5 | Abdelrahman Ahmed Bahy Mahmoud | `23017308` | CS | **Flutter Developer 1 (UI)** (`mobile/` — 22 Active Screens, RTL/LTR BLoC Architecture) |
| 6 | Osama Abdulhamid Mahmoud Khedr | `23013378` | IS | Team Member (System Analysis / Integration / Testing collaboration) |
| 7 | Omar Adel Ahmed Dawood | `23011622` | IS | **Flutter Developer 2 (Data & API)** (`mobile/` — `Dio` Client, `flutter_secure_storage`, Tests) |
| 8 | Omar Mohamed El-Nahhas Omar | `23017749` | IS | **Web Dashboard Frontend Developer** (`dashboard/` — React 18.3, TypeScript 5.6, Vite 5.4 SPA) |

```text
october-university-hospital-booking-graduation-project/
├── backend/            # Node.js 20 LTS + Express.js (JavaScript) + PostgreSQL 16 API (/api/v1, 60 endpoints)
├── dashboard/          # React 18.3 + TypeScript 5.6 + Vite 5.4 Staff Web Dashboard (72 Vitest, 35 E2E)
├── mobile/             # Flutter (SDK ^3.12.2, flutter_bloc 9.1.1, Dio) Patient App (22 screens, 39/39 tests)
├── infra/              # Dockerfiles, docker-compose.prod.yml, nginx.conf, backup-postgres-s3.sh
├── docs/               # Cross-team alignment checklists, OpenAPI v1.0 specs, figures & book documentation
└── .github/workflows/  # Monorepo CI/CD quality gates (ci.yml) targeting develop and main
```

### 1.3 Cross-Track Interfaces & API v1.0 Contract Alignment

| Interface Track | Technical Integration Scope | Enforced Contract & DevOps Alignment Decision |
| :--- | :--- | :--- |
| **Backend Developers 1 & 2** | Node.js 20 + Express.js (JavaScript), 60 REST endpoints across 7 modules, `pg` parameterized SQL, `schema.sql`, `migrate.js`, `admin.seeder.js`. | Enforced `GET /api/v1/health` verifying both Express HTTP readiness and PostgreSQL pool connectivity; standardized `TZ=Africa/Cairo`, CORS origin whitelisting, and unified `{ success, data / error }` envelopes. |
| **Web Dashboard Developer** | React 18.3 + TypeScript 5.6 + Vite 5.4 SPA (`https://mapss-dashboard.vercel.app` staging; CloudFront/S3 or Nginx production). | Aligned 12 endpoint paths & HTTP methods to Backend v1.0 (`POST /auth/login`, `GET /patients?q=`, `GET /availability`, `POST` appointment lifecycle actions, `/staff/*`, `POST /notifications/:id/retry`) and `VITE_USE_MOCK=false`. |
| **Flutter Developers 1 & 2** | Flutter SDK `^3.12.2`, `flutter_bloc 9.1.1`, `Dio`, `flutter_secure_storage`, 22 active screens, `39/39` passing unit tests. | Aligned shift-based booking via `shiftId`, fallback duplicate verification via `GET /appointments/me`, token refresh via `POST /auth/refresh`, gating Term-2 features in `lib/core/config.dart`, and `--dart-define=USE_FAKE_API=false`. |
| **Security 1 & 2** | JWT Bearer + `token_version` revocation, `bcrypt` hashing, 4-role RBAC (`P`, `R`, `C`, `A`), TLS 1.3, rate limits, secret hygiene. | Synchronized RBAC matrix across Dashboard `permissions.ts` and Backend `allowto.js`; enforced Nginx rate limiting (`10r/m` on `/api/v1/auth/`), AWS Security Group chaining, KMS encryption, and SSM Parameter Store secrets. |

---

## 2. Eight-Week Execution Plan & Deliverables

| Week | Engineering Focus | Key Technical Deliverables Completed | Status |
| :-: | :--- | :--- | :-: |
| **Week 1** | Monorepo & Governance Setup | Initialized GitHub monorepo (`backend/`, `dashboard/`, `mobile/`, `infra/`, `docs/`), configured `.gitignore` secret exclusions, branch protection rules, and team PR workflow. | Completed |
| **Week 2** | Containerization Foundations | Authored multi-stage `backend.Dockerfile` (Node 20 Alpine, non-root `USER node`, `TZ=Africa/Cairo`) and `dashboard.Dockerfile` (Vite build -> Nginx 1.27 Alpine). | Completed |
| **Week 3** | Nginx Gateway & Compose Stack | Built `infra/nginx/nginx.conf` (Gzip, HSTS, security headers, `auth_limit`/`api_limit` rate limiting, SPA fallback) and `docker-compose.prod.yml` with PostgreSQL 16 + migration ordering. | Completed |
| **Week 4** | AWS VPC & Security Architecture | Designed target Multi-AZ VPC (`10.0.0.0/16`) across 6 subnets, 3-tier Security Group chain (`sg-alb` -> `sg-api` -> `sg-rds`), IAM least-privilege roles, and SSM Parameter Store schema. | Completed |
| **Week 5** | CI/CD Pipeline Automation | Implemented `.github/workflows/ci.yml` covering infrastructure syntax checks (Compose, `nginx -t`, Bash lint) plus conditional quality gates for Backend, Dashboard, and Flutter. | Completed |
| **Week 6** | Backup Automation & Capacity Math | Created `infra/scripts/backup-postgres-s3.sh` (`pg_dump -Fc`, SHA-256, AES-256 S3 upload) and completed full mathematical sizing (RPS, Little’s Law, 5-year DB growth, SLA, AWS TCO). | Completed |
| **Week 7** | Cross-Team Contract Auditing | Audited Backend v1.0 (60 endpoints) against Web Dashboard (12 path/method mismatches, 4 RBAC rules) and Flutter App (7 contract items) in `docs/ALIGNMENT_CHECKLIST.md`. | Completed |
| **Week 8** | Staging Validation & Book Release | Verified Vercel Dashboard demo, prepared AWS EC2/RDS staging cutover runbooks, finalized architecture diagrams (Figures 1–4), and compiled Technical Documentation v1.0. | Completed |

---

## 3. Cloud & DevOps Technology Stack

| Infrastructure Layer | Selected Technology / Service | Engineering Rationale & MAPSS Role |
| :--- | :--- | :--- |
| **Cloud Provider & Region** | AWS (`eu-central-1` Frankfurt / `me-south-1` Bahrain) | Low-latency regional routing to Cairo, Egypt (~45–65 ms RTT), mature Multi-AZ RDS/ALB support, and KMS encryption. |
| **Network Isolation** | Amazon VPC (`10.0.0.0/16`), NAT Gateway, 3-Tier Subnets | Separates internet-facing ALB from private Express containers and zero-internet isolated PostgreSQL 16 subnets across 2 AZs. |
| **Compute Runtime** | EC2 Auto Scaling Group (`t4g.small` — 2 vCPU ARM64, 2 GB RAM) | AWS Graviton2 delivers superior price-performance for Node.js 20 Alpine workloads with 65.8% RAM headroom. |
| **Database Engine** | Amazon RDS PostgreSQL 16 Multi-AZ (`db.t4g.micro`, 20 GB `gp3`) | Synchronous standby replication (RPO ≈ 0 s), 3,000 baseline IOPS, automated PITR, and native `gen_random_uuid()`, `JSONB`, and partial unique indexes. |
| **Edge, CDN & TLS** | Route 53, ACM (TLS 1.3), CloudFront + S3, Multi-AZ ALB | Serves immutable Vite `dist/` assets at edge PoPs, terminates HTTPS TLS 1.3 cleanly, and routes `/api/v1/*` to EC2 targets. |
| **Containerization** | Docker 26+ (Multi-Stage Alpine) & Docker Compose v2 | Guarantees parity between local staging and cloud compute; drops privileges to non-root `USER node` and embeds `HEALTHCHECK` probes. |
| **Reverse Proxy** | Nginx `1.27-alpine` | Enforces security headers, Gzip level-6 compression, IP-based rate limiting on `/api/v1/auth/` and `/api/v1/`, and SPA `try_files` routing. |
| **CI/CD & Registry** | GitHub Actions (`ci.yml`) + GHCR / Amazon ECR | Automates syntax checks, ESLint/TypeScript/Vitest/Flutter unit tests, Docker multi-stage builds, and health-gated rolling deployments. |
| **Secrets & Monitoring** | AWS IAM, SSM Parameter Store (KMS), CloudWatch Logs & Alarms, S3 | Eliminates hardcoded credentials via KMS `SecureString` injection; centralizes logs, SLA alarms, and AES-256 encrypted daily `pg_dump` archives. |

---

## 4. Cloud Architecture & Infrastructure Implementation

### 4.1 Dual-Tier Deployment Strategy
1. **Tier 1 — Lean Single-Node Docker Compose (Academic MVP / Staging):** Orchestrates `mapss_postgres`, one-shot `mapss_migrate`, `mapss_api`, and `mapss_gateway` on a single host via `infra/docker-compose.prod.yml`.
2. **Tier 2 — Full Hospital Multi-AZ Production AWS Architecture:** Serves the React SPA via CloudFront + S3, balances `/api/v1/*` across two `t4g.small` EC2 instances in Private App Subnets via a Multi-AZ ALB, and runs Amazon RDS PostgreSQL 16 Multi-AZ inside Isolated Data Subnets.

![Figure 1: Target AWS Production Multi-AZ Cloud Architecture](figures/fig1_aws_multi_az_architecture.png)

![Figure 2: Lean Staging / Single-Node Docker Compose & Nginx Reverse Proxy Topology](figures/fig2_docker_nginx_topology.png)

### 4.2 VPC Network Topology & Subnet CIDR Math (`10.0.0.0/16`)
AWS reserves 5 IP addresses per subnet (Network ID, VPC Router, Amazon DNS, Future Use, Broadcast). Therefore, each `/24` subnet provides:

$$\text{Usable Hosts per /24 Subnet} = 2^{(32 - 24)} - 5 = 256 - 5 = \mathbf{251\text{ usable IP addresses}}$$

| Subnet Name | CIDR Block | AZ | Usable IPs | Routing & Hosted Resources |
| :--- | :--- | :-: | :-: | :--- |
| **Public Subnet A** | `10.0.1.0/24` | AZ-A | 251 | Route `0.0.0.0/0 -> IGW`; Multi-AZ ALB Node A, NAT Gateway A. |
| **Public Subnet B** | `10.0.2.0/24` | AZ-B | 251 | Route `0.0.0.0/0 -> IGW`; Multi-AZ ALB Node B, NAT Gateway (WhatsApp Egress). |
| **Private App Subnet A** | `10.0.11.0/24` | AZ-A | 251 | Route `0.0.0.0/0 -> NAT GW`; EC2 ASG Instance A (Node.js 20 API + Jobs). |
| **Private App Subnet B** | `10.0.12.0/24` | AZ-B | 251 | Route `0.0.0.0/0 -> NAT GW`; EC2 ASG Instance B (Node.js 20 API). |
| **Isolated Data Subnet A** | `10.0.21.0/24` | AZ-A | 251 | Local VPC route only (No IGW/NAT); Amazon RDS PostgreSQL 16 Primary. |
| **Isolated Data Subnet B** | `10.0.22.0/24` | AZ-B | 251 | Local VPC route only (No IGW/NAT); Amazon RDS PostgreSQL 16 Sync Standby. |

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

### 4.7 Defense-in-Depth Security, IAM & Backup / Disaster Recovery
![Figure 4: Defense-in-Depth Cloud Security & Network Isolation Chain](figures/fig4_security_defense_layers.png)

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
- **Connection Pool:** `pg.Pool` `max = 20` connections/instance ($2\text{ instances} \times 20 = 40 < 87$ RDS `db.t4g.micro` limit).
- **RAM Budget (`t4g.small`, 2 vCPU, 2,048 MB):** OS/kernel `320 MB` + Docker/containerd `140 MB` + Node.js API (`--max-old-space-size=512`, typical RSS `180 MB`) + CloudWatch agent `60 MB` $= 700\text{ MB}$ used (**65.8% free RAM headroom**).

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

### 5.5 High Availability, Composite SLA, RTO & RPO Mathematics
- **Parallel 2-AZ EC2 Availability:** $\text{SLA}_{\text{EC2, 2-AZ}} = 1 - (1 - 0.995)^2 = \mathbf{99.9975\%}$.
- **Serial Critical Path:** $\text{SLA}_{\text{total}} = 100\% \times 99.99\% \times 99.9975\% \times 99.95\% = \mathbf{99.9375\% \approx 99.94\%}$.
- **Max Annual Unplanned Downtime:** $(1 - 0.999375) \times 525,600\text{ min} = \mathbf{328.5\text{ min/year}}$ ($\mathbf{5.48\text{ hours/year}}$ vs. $43.8\text{ hours/year}$ on a single-AZ $99.5\%$ VM — **$8\times$ downtime reduction**).
- **DR Metrics:** $\text{RPO} \approx 0\text{ s}$ (Multi-AZ sync standby) / $< 5\text{ min}$ (PITR); $\text{RTO} = 60\text{–}120\text{ s}$.

### 5.6 AWS Monthly Cost Estimation, TCO & Unit Economics

#### Table A — Tier 1: Academic / MVP Staging Profile

| Resource Component | AWS Free Tier (12 Mo) | Post-Free-Tier Single VM |
| :--- | ---: | ---: |
| Compute (`1 × EC2 t4g.small` Docker Compose stack) | $0.00 | $12.26 |
| Storage (`30 GB EBS gp3`) | $0.00 | $2.40 |
| Amazon S3 Daily Backups (30-day lifecycle) | $0.00 | $0.54 |
| Route 53 Hosted Zone + Domain + TLS | $1.50 | $3.30 |
| **Tier 1 Monthly Total** | **$1.50 / month** | **$18.50 / month** |

#### Table B — Tier 2: Full Hospital Multi-AZ Production (On-Demand USD)

| Resource | Sizing & Pricing Basis | Monthly Cost |
| :--- | :--- | ---: |
| `2 × EC2 t4g.small` | 730 hrs @ $0.0168/hr | $24.53 |
| `EBS gp3` | 2 × 20 GB @ $0.08/GB-mo | $3.20 |
| `Application Load Balancer` | 730 hrs + 0.1 LCU | $17.01 |
| `RDS PostgreSQL db.t4g.micro Multi-AZ` | 730 hrs @ $0.032/hr + 20 GB Multi-AZ `gp3` @ $0.23/GB | $27.96 |
| `S3 + CloudFront + ACM SSL` | SPA `dist/` + 15 GB Backups | $0.35 |
| `Route 53` | 1 Hosted Zone + ~2M queries | $1.30 |
| `CloudWatch + SSM Parameter Store` | 5 GB Logs + 6 Alarms + KMS params | $0.60 |
| **Monthly Total** | **Annual: $899.40/yr (~$51.20/mo w/ 1-Yr Savings Plans)** | **$74.95 / month** |

- **Unit Cost per Appointment ($26,000\text{ bookings/month}$):** $\$74.95 / 26,000 = \mathbf{\$0.00288\text{ per booking}}$ ($< 0.3$ US cents).

---

## 6. Current Implementation Status (Semester 1 vs. Semester 2 Roadmap)

| Domain / Component | First-Semester Verified Status (Completed) | Second-Semester Roadmap (Pending Cutover) |
| :--- | :--- | :--- |
| **Container & Gateway Artifacts** | `backend.Dockerfile`, `dashboard.Dockerfile`, `nginx.conf`, `docker-compose.prod.yml`, and `backup-postgres-s3.sh` authored and validated. | Provision live AWS EC2/RDS environment in `eu-central-1` and attach production ACM TLS 1.3 domain certificates. |
| **CI/CD & Quality Gates** | `.github/workflows/ci.yml` active for `develop` and `main`; Dashboard (72 Vitest, 35 E2E) & Flutter (39/39 unit tests) verified. | Enable automated ECR image push and SSM/SSH rolling deploy step once all modules merge to `main`. |
| **Backend Production Readiness** | 60 REST endpoints designed in `openapi.json`; `schema.sql`, `migrate.js`, `admin.seeder.js`, and `GET /api/v1/health` specified. | Implement placeholder modules (`departments/`, `auditLogs/`), whitelist CORS origins, and run live DB migrations. |
| **Client Production Cutover** | Dashboard live on Vercel staging demo; Flutter 22 active screens running on `FakeMapssRepository`. | Execute 12 Dashboard endpoint/RBAC fixes, complete Flutter pagination/live E2E testing with `USE_FAKE_API=false`, switch off mock flags, and run live E2E tests. |

---

## 7. Engineering Challenges & DevOps Solutions

1. **Cross-Team API Contract Drift:** Enforced `openapi.json` as Single Source of Truth and cataloged 12 Dashboard mismatches, 4 RBAC rules, and 7 Flutter mismatches in `docs/ALIGNMENT_CHECKLIST.md`.
2. **SPA 404 Errors on Browser Refresh:** Configured Nginx `try_files $uri $uri/ /index.html;` with `no-cache` on `index.html` and immutable 1-year caching on `/assets/`.
3. **Timezone Drift (`Africa/Cairo` vs. UTC):** Installed `tzdata` and set `TZ=Africa/Cairo` / `PGTZ=Africa/Cairo` while retaining UTC `TIMESTAMPTZ` storage in PostgreSQL.
4. **Secret Leakage Prevention:** Blocked `.env` and key files via `.gitignore` and mandated AWS SSM Parameter Store (`SecureString`) runtime injection.
5. **DB Startup Race Condition:** Ordered container dependencies using `pg_isready` (`service_healthy`) and an init `migrate` container (`service_completed_successfully`).
6. **Concurrent Booking Stress & Pool Limits:** Capped `pg.Pool` at `max=20` per instance (`40 < 87` RDS limit) paired with Nginx `30r/s` rate limiting and partial unique DB indexes.
7. **Zero-Downtime Migration Ordering:** Pipeline executes `node src/config/migrate.js` strictly prior to rolling AZ-A/AZ-B container swaps and `GET /api/v1/health` checks.
8. **University Hospital Budget Control:** Leveraged ARM64 Graviton2 (`t4g.small`) and Dual-Tier AWS sizing ($1.50/mo Free Tier staging; $74.95/mo Multi-AZ prod = $0.00288/booking).

---

## 8. Appendix — Production Infrastructure Configuration Reference

All production infrastructure artifacts reside inside the monorepo:
- `infra/docker/backend.Dockerfile`
- `infra/docker/dashboard.Dockerfile`
- `infra/nginx/nginx.conf`
- `infra/docker-compose.prod.yml`
- `infra/scripts/backup-postgres-s3.sh`
- `.github/workflows/ci.yml`
