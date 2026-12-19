# ==============================================================================
# MAPSS Staff Web Dashboard — Production Multi-Stage Dockerfile
# Stack: React 18.3 + TypeScript 5.6 + Vite 5.4 -> Nginx 1.27 Alpine
# Context: Build from monorepo root: docker build -f infra/docker/dashboard.Dockerfile .
# ==============================================================================

# --- Stage 1: Build Production Static SPA ---
FROM node:20-alpine AS builder
WORKDIR /app

ARG VITE_USE_MOCK=false
ARG VITE_API_BASE_URL=/api/v1

ENV VITE_USE_MOCK=${VITE_USE_MOCK} \
    VITE_API_BASE_URL=${VITE_API_BASE_URL}

COPY dashboard/package*.json ./
RUN npm ci

COPY dashboard/ ./
RUN npm run build

# --- Stage 2: Serve Static Assets via Nginx Alpine ---
FROM nginx:1.27-alpine AS runner

# Remove default Nginx site config; custom config mounted or copied at deploy
RUN rm -rf /usr/share/nginx/html/*

COPY --from=builder /app/dist /usr/share/nginx/html
COPY infra/nginx/nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:80/nginx-health || exit 1

CMD ["nginx", "-g", "daemon off;"]
