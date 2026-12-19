# ==============================================================================
# MAPSS Backend REST API — Production Multi-Stage Dockerfile
# Stack: Node.js 20 LTS + Express.js (JavaScript) + node-postgres (pg)
# Context: Build from monorepo root: docker build -f infra/docker/backend.Dockerfile .
# ==============================================================================

# --- Stage 1: Dependency Installation ---
FROM node:20-alpine AS deps
WORKDIR /app

COPY backend/package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

# --- Stage 2: Minimal Production Runtime ---
FROM node:20-alpine AS runner

ENV NODE_ENV=production \
    PORT=3000 \
    TZ=Africa/Cairo

# Install tzdata for accurate Africa/Cairo scheduling and wget for Docker HEALTHCHECK
RUN apk add --no-cache tzdata wget \
    && cp /usr/share/zoneinfo/Africa/Cairo /etc/localtime \
    && echo "Africa/Cairo" > /etc/timezone

WORKDIR /app

# Copy production dependencies and application source
COPY --from=deps /app/node_modules ./node_modules
COPY backend/ ./

# Enforce non-root execution using built-in unprivileged node user
RUN chown -R node:node /app
USER node

EXPOSE 3000

# Verify Express server & PostgreSQL connection pool health via /api/v1/health
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:3000/api/v1/health || exit 1

CMD ["node", "src/server.js"]
