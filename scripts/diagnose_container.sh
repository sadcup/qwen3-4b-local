#!/usr/bin/env bash
set -euo pipefail

container="${CONTAINER_NAME:-qwen3-4b-vllm-musa}"

docker inspect "${container}" --format 'status={{.State.Status}} exit={{.State.ExitCode}} error={{.State.Error}}'
docker logs --tail 200 "${container}"
