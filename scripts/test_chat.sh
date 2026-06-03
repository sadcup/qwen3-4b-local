#!/usr/bin/env bash
set -euo pipefail

base_url="${BASE_URL:-http://127.0.0.1:8000/v1}"
model="${SERVED_MODEL_NAME:-qwen3-4b}"

curl -sS "${base_url}/chat/completions" \
  -H 'Content-Type: application/json' \
  -d "{
    \"model\": \"${model}\",
    \"messages\": [
      {\"role\": \"system\", \"content\": \"You are a helpful assistant.\"},
      {\"role\": \"user\", \"content\": \"用三句话介绍 Qwen3-4B。\"}
    ],
    \"temperature\": 0.7,
    \"top_p\": 0.8,
    \"max_tokens\": 256,
    \"extra_body\": {
      \"top_k\": 20,
      \"repetition_penalty\": 1.05
    }
  }"
