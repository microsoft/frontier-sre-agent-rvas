#!/usr/bin/env bash
# Disables public network access on the Cosmos DB account (no private endpoint exists),
# then restarts the web app so existing connections drop. Raises "App Service Health Check Failed".
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
az cosmosdb update -g "${RG}" -n "${COSMOS}" --public-network-access DISABLED --query publicNetworkAccess -o tsv
az webapp restart -g "${RG}" -n "${APP}"
echo "Public network access disabled on ${COSMOS}. The change can take up to 15 minutes to take effect;"
echo "then /healthz returns 503 and the health check alert fires."
