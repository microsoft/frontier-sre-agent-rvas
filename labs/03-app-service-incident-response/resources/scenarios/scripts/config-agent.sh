#!/usr/bin/env bash
# Applies the incident platform, response plans, subagent and skill to the SRE Agent created by Terraform.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_command terraform
require_command jq
SUB="$(tf_output subscription_id)"
RG="$(tf_output resource_group_name)"
AGENT="$(tf_output sre_agent_name)"
bash "${LAB_ROOT}/resources/infra/scripts/sre-agent-config.sh" apply \
  --subscription "${SUB}" --resource-group "${RG}" --agent "${AGENT}"
