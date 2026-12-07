#!/bin/bash

set -euo pipefail

PROJECT_DIR="/opt/ticket-management-system"
TARGET_SHA="${1:?Commit SHA is required}"

if [[ ! "$TARGET_SHA" =~ ^[a-f0-9]{40}$ ]]; then
    echo "ERROR: Invalid commit SHA"
    exit 1
fi

exec 9>/var/lock/ticket-deployment.lock

if ! flock -w 120 9; then
    echo "ERROR: Another deployment is running"
    exit 1
fi

test -f /var/lib/ticket-bootstrap-complete

cd "$PROJECT_DIR"

git fetch origin main

if [[ "$TARGET_SHA" != "$(git rev-parse origin/main)" ]]; then
    echo "ERROR: Deployment target is not the latest main commit"
    exit 1
fi

git checkout --detach "$TARGET_SHA"

echo "Deploying commit: $TARGET_SHA"

IMAGE_TAG="$TARGET_SHA" ./scripts/deploy-with-rollback.sh

EXPECTED="ghcr.io/pranav-p-97/ticket-management-system:$TARGET_SHA"
ACTUAL=$(docker inspect ticket-api --format='{{.Config.Image}}')

test "$EXPECTED" = "$ACTUAL"

./scripts/healthcheck.sh

docker compose -f docker-compose.prod.yml ps

echo "Waiting for container health checks"

IMAGE_TAG="$TARGET_SHA" docker compose -f docker-compose.prod.yml up -d --pull never --wait --wait-timeout 120

echo "Running post-deployment monitoring"
./scripts/monitor.sh

echo "SUCCESS: AWS deployment verified"
