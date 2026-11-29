#!/usr/bin/env bash
# Checks the lab end to end: API health, three alert rules and the agent's response plans.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
failures=0
check() { if "${@:2}" >/dev/null 2>&1; then printf 'PASS %s\n' "$1"; else printf 'FAIL %s\n' "$1"; failures=$((failures + 1)); fi; }

check "API /healthz returns 200" curl -fsS -m 15 "${APP_URL%/}/healthz"
check "API /items returns 200" curl -fsS -m 15 "${APP_URL%/}/items"
for rule in "App Service High CPU" "App Service Health Check Failed" "App Service High Latency"; do
  check "Alert rule: ${rule}" az monitor metrics alert show -g "${RG}" -n "${rule}"
done
check "Cosmos public network access is Enabled" \
  bash -c "[[ \$(az cosmosdb show -g '${RG}' -n '${COSMOS}' --query publicNetworkAccess -o tsv) == Enabled ]]"
check "Agent configuration is valid" \
  bash "${LAB_ROOT}/resources/infra/scripts/sre-agent-config.sh" validate

if ((failures)); then printf '\n%s check(s) failed.\n' "${failures}"; exit 1; fi
printf '\nAll checks passed.\n'
