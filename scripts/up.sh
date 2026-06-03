#!/usr/bin/env bash
set -euo pipefail

if docker compose version >/dev/null 2>&1; then
  compose=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  compose=(docker-compose)
else
  echo "Docker Compose is not installed; falling back to docker run." >&2
  exec "$(dirname "$0")/run_docker.sh"
fi

"${compose[@]}" up -d --build
"${compose[@]}" logs -f qwen3-4b
