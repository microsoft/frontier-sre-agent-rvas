#!/usr/bin/env bash
# Re-enables public network access on the Cosmos DB account.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
load_outputs
az cosmosdb update -g "${RG}" -n "${COSMOS}" --public-network-access ENABLED --query publicNetworkAccess -o tsv
az webapp restart -g "${RG}" -n "${APP}"
echo "Public network access enabled on ${COSMOS}. It can take up to 15 minutes to take effect."
