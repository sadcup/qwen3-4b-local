#!/usr/bin/env bash
set -euo pipefail

repo="${1:-Qwen/Qwen3-4B}"
target="${2:-models/Qwen3-4B}"

if [ -f "${target}/config.json" ]; then
  echo "Model already exists at ${target}"
  exit 0
fi

mkdir -p "$(dirname "${target}")"

if ! getent hosts www.modelscope.cn >/dev/null 2>&1; then
  cat >&2 <<'EOF'
Cannot resolve www.modelscope.cn from this environment.

Download Qwen/Qwen3-4B on a network-enabled host, then place it at:
  models/Qwen3-4B

The directory must contain config.json, tokenizer files, and model weight files.
EOF
  exit 1
fi

if command -v modelscope >/dev/null 2>&1; then
  TORCH_DEVICE_BACKEND_AUTOLOAD=0 modelscope download --model "${repo}" --local_dir "${target}"
  exit 0
fi

if python3 -c "import modelscope" >/dev/null 2>&1; then
  TORCH_DEVICE_BACKEND_AUTOLOAD=0 python3 -m modelscope download --model "${repo}" --local_dir "${target}"
  exit 0
fi

python3 -m pip install --user -U modelscope
TORCH_DEVICE_BACKEND_AUTOLOAD=0 python3 -m modelscope download --model "${repo}" --local_dir "${target}"
