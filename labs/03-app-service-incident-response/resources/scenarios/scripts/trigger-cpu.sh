#!/usr/bin/env bash
# Starts a CPU burn inside the API. Raises the "App Service High CPU" alert in a few minutes.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
admin_call /admin/cpu/on
echo "CPU burn started on ${APP}. The alert needs about 5 minutes of sustained CPU above the threshold."
