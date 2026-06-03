#!/usr/bin/env bash
set -euo pipefail

base_url="${BASE_URL:-http://127.0.0.1:8000/v1}"
timeout="${TIMEOUT:-900}"
deadline=$((SECONDS + timeout))

until curl -fsS "${base_url}/models" >/dev/null; do
  if [ "${SECONDS}" -ge "${deadline}" ]; then
    echo "Timed out waiting for ${base_url}/models" >&2
    exit 1
  fi
  sleep 5
done

curl -fsS "${base_url}/models"
