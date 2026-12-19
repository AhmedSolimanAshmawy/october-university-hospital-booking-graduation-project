#!/usr/bin/env bash
# ==============================================================================
# MAPSS Automated PostgreSQL 16 Backup to Amazon S3 (AES-256 Encrypted)
# Schedule: Daily 02:00 AM Africa/Cairo via cron or AWS Systems Manager
# Retention Policy: S3 Lifecycle Rule expires daily backups after 30 days
#                   (Transition to S3 Standard-IA optional; Glacier for annual)
# ==============================================================================

set -euo pipefail

# --- Configuration ---
TIMESTAMP="$(date -u +"%Y%m%dT%H%M%SZ")"
BACKUP_DIR="/var/backups/mapss"
DB_CONTAINER="${DB_CONTAINER:-mapss_postgres}"
PG_USER="${POSTGRES_USER:-mapss_admin}"
PG_DB="${POSTGRES_DB:-mapss_db}"
S3_BUCKET="${S3_BACKUP_BUCKET:-s3://mapss-o6u-db-backups/daily}"
AWS_REGION="${AWS_REGION:-eu-central-1}"

ARCHIVE_NAME="mapss_pg16_${TIMESTAMP}.dump"
ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"

mkdir -p "${BACKUP_DIR}"
chmod 700 "${BACKUP_DIR}"

echo "[$(date -Iseconds)] Starting PostgreSQL 16 custom-format backup for ${PG_DB}..."

# 1. Execute compressed pg_dump (-Fc uses built-in zlib compression)
if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -q "^${DB_CONTAINER}$"; then
    docker exec -t "${DB_CONTAINER}" pg_dump -U "${PG_USER}" -d "${PG_DB}" -Fc --no-owner --no-acl > "${ARCHIVE_PATH}"
else
    # Fallback for direct RDS / host pg_dump via DATABASE_URL or PGHOST
    pg_dump -U "${PG_USER}" -d "${PG_DB}" -Fc --no-owner --no-acl > "${ARCHIVE_PATH}"
fi

# 2. Verify non-empty archive & generate SHA-256 integrity checksum
if [[ ! -s "${ARCHIVE_PATH}" ]]; then
    echo "[ERROR] Generated backup archive is empty: ${ARCHIVE_PATH}" >&2
    exit 1
fi

sha256sum "${ARCHIVE_PATH}" > "${CHECKSUM_PATH}"
BACKUP_SIZE="$(du -h "${ARCHIVE_PATH}" | cut -f1)"
echo "[$(date -Iseconds)] Backup created (${BACKUP_SIZE}). SHA-256 checksum generated."

# 3. Upload archive & checksum to Amazon S3 with Server-Side Encryption (AES-256)
# Note: Bucket enforces S3 Lifecycle Expiration = 30 days on prefix daily/
aws s3 cp "${ARCHIVE_PATH}" "${S3_BUCKET}/${ARCHIVE_NAME}" \
    --region "${AWS_REGION}" \
    --sse AES256 \
    --only-show-errors

aws s3 cp "${CHECKSUM_PATH}" "${S3_BUCKET}/${ARCHIVE_NAME}.sha256" \
    --region "${AWS_REGION}" \
    --sse AES256 \
    --only-show-errors

echo "[$(date -Iseconds)] Uploaded ${ARCHIVE_NAME} and checksum to ${S3_BUCKET}/ (SSE-S3 AES-256)."

# 4. Local cleanup: retain only last 3 days on local EBS to keep disk lean
find "${BACKUP_DIR}" -type f -name "mapss_pg16_*" -mtime +3 -delete
echo "[$(date -Iseconds)] Local retention cleanup complete. Backup workflow succeeded."
