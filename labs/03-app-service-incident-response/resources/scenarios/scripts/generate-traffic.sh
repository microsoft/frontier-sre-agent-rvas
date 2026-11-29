#!/usr/bin/env bash
# Sends steady traffic (writes and reads) to the API. Usage: generate-traffic.sh [seconds] (default: until Ctrl+C).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
DURATION="${1:-0}"
start=$SECONDS
categories=(books music video games)
echo "Sending traffic to ${APP_URL} (Ctrl+C to stop)"
while :; do
  cat="${categories[RANDOM % ${#categories[@]}]}"
  code_post="$(curl -s -o /dev/null -m 30 -w '%{http_code}' -X POST -H 'Content-Type: application/json' \
    -d "{\"category\":\"${cat}\",\"name\":\"item-${RANDOM}\",\"price\":9.99}" "${APP_URL%/}/items" || true)"
  code_get="$(curl -s -o /dev/null -m 30 -w '%{http_code}' "${APP_URL%/}/items" || true)"
  printf '%s POST /items %s | GET /items %s\n' "$(date -u +%H:%M:%S)" "${code_post}" "${code_get}"
  if ((DURATION > 0 && SECONDS - start >= DURATION)); then break; fi
  sleep 1
done
