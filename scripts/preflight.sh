#!/usr/bin/env bash
set -euo pipefail

fail=0

check() {
  local name="$1"
  shift
  if "$@"; then
    printf '[ok] %s\n' "${name}"
  else
    printf '[fail] %s\n' "${name}" >&2
    fail=1
  fi
}

if command -v docker >/dev/null 2>&1; then
  printf '[ok] docker CLI\n'
else
  printf '[fail] docker CLI\n' >&2
  fail=1
fi

if docker ps >/dev/null 2>&1; then
  printf '[ok] docker daemon access\n'
else
  printf '[fail] docker daemon access\n' >&2
  docker ps 2>&1 | sed 's/^/       /' >&2 || true
  fail=1
fi

if docker compose version >/dev/null 2>&1; then
  printf '[ok] docker compose plugin\n'
elif command -v docker-compose >/dev/null 2>&1; then
  printf '[ok] docker-compose binary\n'
else
  printf '[warn] Docker Compose is unavailable; scripts/run_docker.sh can still use docker run.\n'
fi

if command -v musaInfo >/dev/null 2>&1; then
  printf '[ok] musaInfo command\n'
else
  printf '[fail] musaInfo command\n' >&2
  fail=1
fi

musa_info_runtime=0
if musaInfo >/dev/null 2>&1; then
  printf '[ok] musaInfo runtime\n'
  musa_info_runtime=1
else
  printf '[warn] musaInfo runtime failed; will also try container torch_musa runtime check.\n' >&2
  musaInfo 2>&1 | sed 's/^/       /' >&2 || true
fi

if [ -f /lib/aarch64-linux-gnu/libmusa.so.5.1.0 ]; then
  printf '[ok] libmusa.so.5.1.0\n'
else
  printf '[fail] /lib/aarch64-linux-gnu/libmusa.so.5.1.0 is missing; docker-compose.yml mounts this file into the container.\n' >&2
  fail=1
fi

musa_version="$(dpkg-query -W -f='${Version}' musa 2>/dev/null || true)"
musa_sdk_version="$(dpkg-query -W -f='${Version}' musa-sdk 2>/dev/null || true)"

if [ "${musa_version}" = "5.1.0-M1000" ]; then
  printf '[ok] musa 5.1.0-M1000\n'
elif [ -n "${musa_version}" ]; then
  printf '[warn] musa version is %s; document target is 5.1.0-M1000.\n' "${musa_version}"
else
  printf '[warn] musa package was not found in dpkg output.\n'
fi

if [ "${musa_sdk_version}" = "5.1.0" ]; then
  printf '[ok] musa-sdk 5.1.0\n'
elif [ -n "${musa_sdk_version}" ]; then
  printf '[warn] musa-sdk version is %s; document target is 5.1.0.\n' "${musa_sdk_version}"
else
  printf '[warn] musa-sdk 5.1.0 was not found in dpkg output.\n'
fi

if [ -d models/Qwen3-4B ] && [ -f models/Qwen3-4B/config.json ]; then
  printf '[ok] models/Qwen3-4B exists\n'
else
  printf '[warn] models/Qwen3-4B is missing; run scripts/download_qwen3_4b.sh.\n'
fi

image="${VLLM_MUSA_IMAGE:-vllm-musa-m1000:local}"

if docker image inspect "${image}" >/dev/null 2>&1; then
  if docker run --rm \
      --privileged \
      --network host \
      --ipc host \
      --entrypoint python3 \
      -v /usr/local/musa:/usr/local/musa \
      -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so.5.1.0:ro \
      -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so.1:ro \
      -v /lib/aarch64-linux-gnu/libmusa.so.5.1.0:/usr/local/musa/lib/libmusa.so:ro \
      -v /dev:/dev \
      -e LD_LIBRARY_PATH=/usr/local/musa/lib:/usr/local/musa/lib64 \
      "${image}" \
      -c 'import torch, torch_musa; raise SystemExit(0 if torch.musa.is_available() and torch.musa.device_count() > 0 else 1)' \
      >/dev/null 2>&1; then
    printf '[ok] container torch_musa runtime\n'
  else
    printf '[fail] container torch_musa runtime\n' >&2
    fail=1
  fi
elif [ "${musa_info_runtime}" -eq 0 ]; then
  printf '[fail] no built image for container runtime check and musaInfo runtime failed.\n' >&2
  fail=1
fi

if ls wheels/*.whl >/dev/null 2>&1; then
  printf '[ok] local wheel files found\n'
elif [ -f vendor/release_1.4.0_ddk0425-vllm_musa_1.3.2-torch_2.9/vllm_musa-1.3.2+m1000-cp310-cp310-linux_aarch64.whl ]; then
  printf '[ok] vLLM-MUSA vendor release found\n'
else
  printf '[warn] no wheels found in ./wheels; build requires a prebuilt vLLM-MUSA image or vendor wheels.\n'
fi

if getent hosts www.modelscope.cn >/dev/null 2>&1; then
  printf '[ok] ModelScope DNS\n'
else
  printf '[warn] cannot resolve www.modelscope.cn; automatic model download will fail.\n'
fi

exit "${fail}"
