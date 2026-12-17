#!/usr/bin/env bash
set -euo pipefail

# Laravel DevOps Home Lab — Controlled Deployment & Automated Rollback
# Usage: ./scripts/deploy.sh <target-php-image>

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_IMAGE="${1:-}"
CONTAINER_NAME="laravel-lab-php"
DEFAULT_IMAGE="laravel-lab-php:8.2"

if [[ -z "$TARGET_IMAGE" ]]; then
    echo "ERROR: Target image is required." >&2
    echo "Usage: $0 <image:tag>" >&2
    exit 1
fi

cd "$PROJECT_DIR"

# 1. Capture current running image as Rollback Anchor
PREVIOUS_IMAGE="$(docker inspect --format '{{.Config.Image}}' "$CONTAINER_NAME" 2>/dev/null || true)"
if [[ -z "$PREVIOUS_IMAGE" ]]; then
    PREVIOUS_IMAGE="$DEFAULT_IMAGE"
fi

echo "========================================"
echo " Starting Controlled Deployment (CD)"
echo "========================================"
echo "[INFO] Project dir    : $PROJECT_DIR"
echo "[INFO] Previous image : $PREVIOUS_IMAGE"
echo "[INFO] Target image   : $TARGET_IMAGE"

# 2. Pull target image before touching running containers (Fail Fast)
echo "[STEP 1/3] Pulling target image..."
docker pull "$TARGET_IMAGE"

# 3. Recreate only the php service with the target image
echo "[STEP 2/3] Updating 'php' service with target image..."
PHP_IMAGE="$TARGET_IMAGE" docker compose up -d --no-deps --pull never php
sleep 3

# 4. Run 12-point post-deploy healthcheck gate
echo "[STEP 3/3] Running post-deploy healthcheck..."
if ./scripts/healthcheck.sh; then
    echo "[SUCCESS] Deployment verified. Active image: $TARGET_IMAGE"
    exit 0
fi

# 5. Automated Rollback on Healthcheck Failure
echo "========================================" >&2
echo " [ALERT] Post-deploy healthcheck FAILED!" >&2
echo " Initiating Automated Rollback..." >&2
echo "========================================" >&2

if [[ "$PREVIOUS_IMAGE" == "$TARGET_IMAGE" ]]; then
    echo "[WARN] Target image equals previous image ($PREVIOUS_IMAGE); skipping rollback." >&2
    exit 1
fi

echo "[ROLLBACK] Restoring previous image: $PREVIOUS_IMAGE" >&2
PHP_IMAGE="$PREVIOUS_IMAGE" docker compose up -d --no-deps --pull never php
sleep 3

if ./scripts/healthcheck.sh; then
    echo "[ROLLBACK OK] Service restored to healthy state ($PREVIOUS_IMAGE)." >&2
else
    echo "[CRITICAL] Rollback completed but healthcheck still failed! Manual intervention required." >&2
fi

# Always exit non-zero so CI/CD marks the failed deployment accurately
exit 1
