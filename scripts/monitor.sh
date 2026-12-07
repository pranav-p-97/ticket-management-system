#!/bin/bash
set -euo pipefail

DISK_THRESHOLD=80
MEMORY_THRESHOLD=85
ALERTS=0

section() {
    echo
    echo "===== $1 ====="
}

alert() {
    echo "WARNING: $1"
    ALERTS=$((ALERTS + 1))
}

section "MONITORING REPORT"
date -u
hostname
uptime

section "DOCKER SERVICE"

if docker info >/dev/null 2>&1; then
    echo "PASS: Docker is available"
else
    echo "CRITICAL: Docker is unavailable"
    exit 2
fi

section "CONTAINER HEALTH"

for container in ticket-api ticket-db; do
    if docker inspect "$container" >/dev/null 2>&1; then
        STATUS=$(docker inspect "$container" \
            --format '{{.State.Status}}')

        HEALTH=$(docker inspect "$container" \
            --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}not-configured{{end}}')

        RESTARTS=$(docker inspect "$container" \
            --format '{{.RestartCount}}')

        echo "$container | Status=$STATUS | Health=$HEALTH | Restarts=$RESTARTS"

        if [[ "$STATUS" != "running" || "$HEALTH" != "healthy" ]]; then
            alert "$container requires attention"
        fi
    else
        alert "$container does not exist"
    fi
done

section "APPLICATION AVAILABILITY"

if curl -fsS --max-time 5 \
    http://localhost:8000/tickets >/dev/null; then
    echo "PASS: API and database connectivity"
else
    alert "Application health check failed"
fi

section "CONTAINER RESOURCE USAGE"

docker stats --no-stream

section "DISK USAGE"

df -h /

DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

if (( DISK_USAGE >= DISK_THRESHOLD )); then
    alert "Disk utilization is ${DISK_USAGE}%"
else
    echo "PASS: Disk utilization is ${DISK_USAGE}%"
fi

section "MEMORY USAGE"

free -h

MEMORY_USAGE=$(free | awk '/^Mem:/ {printf "%.0f", ($2-$7)*100/$2}')

if (( MEMORY_USAGE >= MEMORY_THRESHOLD )); then
    alert "Memory utilization is ${MEMORY_USAGE}%"
else
    echo "PASS: Memory utilization is ${MEMORY_USAGE}%"
fi

section "MONITORING SUMMARY"

echo "Total alerts: $ALERTS"

if (( ALERTS > 0 )); then
    echo "WARNING: System requires attention"
    exit 1
fi

echo "SUCCESS: All monitoring checks passed"
exit 0
