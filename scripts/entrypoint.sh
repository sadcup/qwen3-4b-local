#!/usr/bin/env bash
set -euo pipefail

MODEL_PATH="${MODEL_PATH:-/models/Qwen3-4B}"
SERVED_MODEL_NAME="${SERVED_MODEL_NAME:-qwen3-4b}"
HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8000}"

if ! command -v vllm >/dev/null 2>&1; then
  echo "vllm is not installed in this image." >&2
  echo "Use an official vLLM-MUSA image, or put the required vllm/vllm_musa/torch_musa wheels in ./wheels and rebuild." >&2
  exit 1
fi

if [ ! -d "${MODEL_PATH}" ]; then
  echo "Model path does not exist: ${MODEL_PATH}" >&2
  echo "Run ./scripts/download_qwen3_4b.sh first, or mount your local model directory to /models." >&2
  exit 1
fi

mkdir -p "${TRITON_CACHE_DIR:-/tmp/triton}"

args=(
  serve "${MODEL_PATH}"
  --served-model-name "${SERVED_MODEL_NAME}"
  --host "${HOST}"
  --port "${PORT}"
  --tensor-parallel-size "${TENSOR_PARALLEL_SIZE:-1}"
  --gpu_memory_utilization "${GPU_MEMORY_UTILIZATION:-0.7}"
  --block_size "${BLOCK_SIZE:-32}"
  --num-gpu-blocks-override "${NUM_GPU_BLOCKS_OVERRIDE:-512}"
  --max-model-len "${MAX_MODEL_LEN:-16384}"
  --max-num-seqs "${MAX_NUM_SEQS:-1}"
  --swap_space "${SWAP_SPACE:-0}"
  --dtype "${DTYPE:-auto}"
  --kv-cache-dtype "${KV_CACHE_DTYPE:-auto}"
)

if [ -n "${QUANTIZATION:-}" ]; then
  args+=(--quantization "${QUANTIZATION}")
fi

exec vllm "${args[@]}"
