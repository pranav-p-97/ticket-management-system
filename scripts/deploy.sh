#!/bin/bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.prod.yml"

export IMAGE_TAG="${IMAGE_TAG:-latest}"

log() {
    echo "[$(date -u '+%Y-%m-%d %H:%M:%S UTC')] $1"
}

cd "$PROJECT_DIR"

log "Starting application deployment"
log "Selected image tag: $IMAGE_TAG"

if ! docker info > /dev/null 2>&1; then
    log "ERROR: Docker is unavailable" >&2
    exit 1
fi

if [[ ! -f .env ]]; then
    log "ERROR: .env file is missing" >&2
    exit 1
fi

log "Validating Docker Compose configuration"
docker compose -f "$COMPOSE_FILE" config --quiet

if [[ "${LOCAL_IMAGE_ONLY:-false}" == "true" ]]; then
    log "Using locally available images"
    docker compose -f "$COMPOSE_FILE" up -d --pull never
else
    log "Pulling container images"
    docker compose -f "$COMPOSE_FILE" pull

    log "Starting application containers"
    docker compose -f "$COMPOSE_FILE" up -d
fi

log "Performing application health check"
./scripts/healthcheck.sh

log "Deployment completed successfully"
log "Deployed image tag: $IMAGE_TAG"
