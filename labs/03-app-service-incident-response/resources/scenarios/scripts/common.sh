#!/usr/bin/env bash
# Shared helpers for the scenario scripts. Reads values from the Terraform outputs.
set -euo pipefail

SCRIPT_DIR="${SCRIPT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
LAB_ROOT="${LAB_ROOT:-$(cd "${SCRIPT_DIR}/../../.." && pwd)}"
TERRAFORM_DIR="${TERRAFORM_DIR:-${LAB_ROOT}/resources/infra}"

require_command() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }
}

tf_output() {
  terraform -chdir="${TERRAFORM_DIR}" output -json | jq -er --arg n "$1" '.[$n].value // empty'
}

load_outputs() {
  require_command terraform
  require_command jq
  require_command az
  require_command curl
  RG="$(tf_output resource_group_name)"
  APP="$(tf_output web_app_name)"
  APP_URL="$(tf_output web_app_url)"
  COSMOS="$(tf_output cosmos_account_name)"
  ADMIN_KEY="$(tf_output admin_key)"
  SUBSCRIPTION_ID="$(tf_output subscription_id)"
}

admin_call() {
  # usage: admin_call <path>
  curl -fsS -X POST -H "X-Admin-Key: ${ADMIN_KEY}" "${APP_URL%/}$1"
  echo
}
