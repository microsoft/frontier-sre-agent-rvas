#!/usr/bin/env bash
# Removes the injected latency.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
admin_call /admin/latency/0 || { echo "Admin call failed, restarting ${APP}"; az webapp restart -g "${RG}" -n "${APP}"; }
echo "Latency removed on ${APP}."
