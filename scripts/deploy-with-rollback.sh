#!/bin/bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.prod.yml"

cd "$PROJECT_DIR"

TARGET_TAG="${IMAGE_TAG:?Please specify an IMAGE_TAG}"
PREVIOUS_IMAGE=""
PREVIOUS_ID=""

log() {
    echo "[$(date -u '+%Y-%m-%d %H:%M:%S UTC')] $1"
}

if docker inspect ticket-api > /dev/null 2>&1; then
    if ! ./scripts/healthcheck.sh; then
        log "ERROR: Existing application is unhealthy"
        exit 1
    fi

    PREVIOUS_IMAGE=$(docker inspect ticket-api --format='{{.Config.Image}}')
    PREVIOUS_ID=$(docker inspect ticket-api --format='{{.Image}}')

    docker tag "$PREVIOUS_ID" \
        ghcr.io/pranav-p-97/ticket-management-system:rollback-local

    log "Previous working image: $PREVIOUS_IMAGE"
    log "Previous image ID: $PREVIOUS_ID"
fi

log "Attempting deployment: $TARGET_TAG"

if IMAGE_TAG="$TARGET_TAG" ./scripts/deploy.sh; then
    log "SUCCESS: New deployment completed"
    exit 0
fi

log "ERROR: New deployment failed"

if [[ -z "$PREVIOUS_ID" ]]; then
    log "ERROR: No previous image available for rollback"
    exit 1
fi

CURRENT_ID=$(docker inspect ticket-api --format='{{.Image}}' 2>/dev/null || true)

if [[ "$CURRENT_ID" == "$PREVIOUS_ID" ]] && \
    curl -fsS --max-time 5 http://localhost:8000/tickets > /dev/null 2>&1; then
    log "Previous application is still healthy"
    log "Rollback recreation is not required"
    exit 1
fi

log "Starting automatic rollback"

if IMAGE_TAG=rollback-local docker compose \
    -f "$COMPOSE_FILE" up -d --no-deps --pull never api \
    && ./scripts/healthcheck.sh; then

    RESTORED_ID=$(docker inspect ticket-api --format='{{.Image}}')

    if [[ "$RESTORED_ID" == "$PREVIOUS_ID" ]]; then
        log "SUCCESS: Previous working image restored"
        log "Original image: $PREVIOUS_IMAGE"
        exit 1
    fi
fi

log "CRITICAL: Automatic rollback failed"
exit 2
