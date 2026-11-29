#!/usr/bin/env bash
# Publishes the .NET API and zip-deploys it to the web app.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_command dotnet
require_command python3
load_outputs
OUT="$(mktemp -d)"
trap 'rm -rf "${OUT}"' EXIT
dotnet publish "${LAB_ROOT}/resources/api/IncidentApi.csproj" -c Release -o "${OUT}/publish" --nologo
python3 -c 'import shutil,sys; shutil.make_archive(sys.argv[1], "zip", sys.argv[2])' "${OUT}/app" "${OUT}/publish"
az webapp deploy -g "${RG}" -n "${APP}" --src-path "${OUT}/app.zip" --type zip
echo "Deployed. Waiting for /healthz..."
for _ in $(seq 1 30); do
  if curl -fsS -m 10 "${APP_URL%/}/healthz" >/dev/null 2>&1; then echo "API healthy at ${APP_URL}"; exit 0; fi
  sleep 10
done
echo "The API did not become healthy within 5 minutes. Check: az webapp log tail -g ${RG} -n ${APP}" >&2
exit 1
