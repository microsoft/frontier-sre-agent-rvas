#!/usr/bin/env bash
# Stops the CPU burn. Restarting the app also clears it, so fall back to a restart.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
admin_call /admin/cpu/off || { echo "Admin call failed, restarting ${APP}"; az webapp restart -g "${RG}" -n "${APP}"; }
echo "CPU burn stopped on ${APP}."
