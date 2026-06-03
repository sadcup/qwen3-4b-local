#!/usr/bin/env bash
set -euo pipefail

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

image="${VLLM_MUSA_IMAGE:-vllm-musa-m1000:local}"
container="${CONTAINER_NAME:-qwen3-4b-vllm-musa}"
model_path="${MODEL_PATH:-/models/Qwen3-4B}"
host_model_path="${model_path#/models/}"

if ! docker ps >/dev/null 2>&1; then
  docker ps
  exit 1
fi

if [[ "${model_path}" == /models/* ]] && [ ! -f "models/${host_model_path}/config.json" ]; then
  echo "Host model directory is missing: models/${host_model_path}" >&2
  echo "Run scripts/download_qwen3_4b.sh or place the model files there." >&2
  exit 1
fi

if ! docker image inspect "${image}" >/dev/null 2>&1; then
  if ! ls wheels/*.whl >/dev/null 2>&1; then
    cat >&2 <<EOF
Docker image ${image} does not exist, and ./wheels contains no wheel files.

Either:
  1. set VLLM_MUSA_IMAGE in .env to an existing official vLLM-MUSA image, or
  2. place the vendor vLLM/vLLM-MUSA/torch-MUSA wheels in ./wheels and rebuild.
EOF
    exit 1
  fi
  docker build -t "${image}" .
fi

docker rm -f "${container}" >/dev/null 2>&1 || true

docker run -d \
  --name "${container}" \
  --privileged \
  --network host \
  --ipc host \
  --shm-size 8g \
  --restart unless-stopped \
  -e MODEL_PATH="${model_path}" \
  -e SERVED_MODEL_NAME="${SERVED_MODEL_NAME:-qwen3-4b}" \
  -e HOST="${HOST:-0.0.0.0}" \
  -e PORT="${PORT:-8000}" \
  -e TENSOR_PARALLEL_SIZE="${TENSOR_PARALLEL_SIZE:-1}" \
  -e GPU_MEMORY_UTILIZATION="${GPU_MEMORY_UTILIZATION:-0.7}" \
  -e BLOCK_SIZE="${BLOCK_SIZE:-32}" \
  -e NUM_GPU_BLOCKS_OVERRIDE="${NUM_GPU_BLOCKS_OVERRIDE:-512}" \
  -e MAX_MODEL_LEN="${MAX_MODEL_LEN:-16384}" \
  -e MAX_NUM_SEQS="${MAX_NUM_SEQS:-1}" \
  -e SWAP_SPACE="${SWAP_SPACE:-0}" \
  -e QUANTIZATION="${QUANTIZATION:-}" \
  -e DTYPE="${DTYPE:-auto}" \
  -e KV_CACHE_DTYPE="${KV_CACHE_DTYPE:-auto}" \
  -e ENABLE_MUSA_MMA="${ENABLE_MUSA_MMA:-1}" \
  -e TRITON_CACHE_DIR="${TRITON_CACHE_DIR:-/tmp/triton}" \
  -e LD_LIBRARY_PATH="/usr/local/musa/lib:/usr/local/musa/lib64" \
  -v "$(pwd)/models:/models" \
  -v "$(pwd)/wheels:/wheels:ro" \
  -v /usr/local/musa:/usr/local/musa \
  -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so.5.1.0:ro \
  -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so.1:ro \
  -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so:ro \
  -v /dev:/dev \
  -v /tmp/triton:/tmp/triton \
  "${image}"

docker logs -f "${container}"
