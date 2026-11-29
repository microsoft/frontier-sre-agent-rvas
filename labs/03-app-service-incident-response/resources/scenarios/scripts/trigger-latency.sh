#!/usr/bin/env bash
# Adds a delay to /items requests. Usage: trigger-latency.sh [milliseconds] (default 3000).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
MS="${1:-3000}"
[[ "${MS}" =~ ^[0-9]+$ ]] || { echo "Milliseconds must be a number." >&2; exit 2; }
admin_call "/admin/latency/${MS}"
echo "Added ${MS} ms to /items on ${APP}. Send traffic (make traffic) so the latency alert can fire."
