#!/usr/bin/env bash
# Read-only checks before deploying the App Service incident response lab.
set -uo pipefail

failures=0
warnings=0
pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; failures=$((failures + 1)); }
warn() { printf 'WARN %s\n' "$*"; warnings=$((warnings + 1)); }
available() { command -v "$1" >/dev/null 2>&1; }

echo 'Lab pre-flight (App Service incident response)'
for tool in az terraform jq curl dotnet python3 make; do
  if available "$tool"; then pass "$tool is available"; else fail "Missing $tool. Install it before deploying."; fi
done

if available dotnet; then
  if dotnet --list-sdks | grep -Eq '^10\.'; then pass '.NET 10 SDK is installed'
  else fail 'Install the .NET 10 SDK.'; fi
fi

if available terraform && available jq; then
  if version="$(terraform version -json 2>/dev/null | jq -er '.terraform_version')"; then
    IFS=. read -r major minor _ <<< "$version"
    if ((major > 1 || (major == 1 && minor >= 5))); then pass "Terraform $version (minimum 1.5)"
    else fail 'Terraform 1.5+ is required.'; fi
  fi
fi

if available az && available jq; then
  if account="$(az account show --output json 2>/dev/null)"; then
    printf 'Azure subscription: %s\n' "$(jq -r '.id' <<< "$account")"
    [[ "$(jq -r '.state' <<< "$account")" == Enabled ]] && pass 'Subscription is Enabled' || fail 'Subscription is not Enabled.'
    for provider in Microsoft.Web Microsoft.DocumentDB Microsoft.App Microsoft.Insights Microsoft.OperationalInsights Microsoft.ManagedIdentity; do
      state="$(az provider show --namespace "$provider" --query registrationState --output tsv 2>/dev/null || true)"
      if [[ "$state" == Registered ]]; then pass "$provider is registered"
      else fail "$provider is not Registered. Register it (az provider register --namespace $provider) or ask the subscription administrator."; fi
    done
    warn 'This check does not certify RBAC. You need Owner (or Contributor plus User Access Administrator) on the subscription.'
  else
    fail 'Not logged in to Azure. Run az login.'
  fi
fi

printf '\nPre-flight: %s failure(s), %s warning(s).\n' "$failures" "$warnings"
((failures == 0))
