# Qwen3-4B Docker deployment on MUSA M1000

This repo runs Qwen3-4B through vLLM-MUSA using an OpenAI-compatible API.

The referenced MThreads document is for AIModule AIOS 1.4.0 and vLLM-MUSA 1.3.2. It requires M1000 AIModule, `musa-sdk 5.1.0`, `ENABLE_MUSA_MMA=1`, tensor parallel size `1`, and vLLM KV cache block size `32`.

## 1. Prepare runtime

On the host:

```bash
chmod +x scripts/*.sh
./scripts/preflight.sh
```

Run the following commands from a shell/user with Docker and MUSA device permissions.

If you have an official vLLM-MUSA Docker image, copy `.env.example` to `.env` and set `VLLM_MUSA_IMAGE`.

If you need to build locally, put the AIOS 1.4.0 / vLLM-MUSA 1.3.2 wheel files from the vendor package into `wheels/`, then build with compose. The important wheels from the document are the custom vLLM wheel and `vllm_musa-1.3.2+m1000-...linux_aarch64.whl`; your package may also include matching `torch_musa` dependencies.

## 2. Download Qwen3-4B

```bash
cp .env.example .env
chmod +x scripts/*.sh
./scripts/download_qwen3_4b.sh Qwen/Qwen3-4B models/Qwen3-4B
```

The supported-model list also includes `Qwen3-4B-gptq`:

```bash
wget -O /tmp/Qwen3-4B-gptq-v1.tar.gz \
  https://apollo-appstore-pre.tos-cn-beijing.volces.com/appstore/release/NeuroTrim/model/Qwen3-4B-gptq-v1.tar.gz
mkdir -p models/Qwen3-4B-gptq
tar -xzf /tmp/Qwen3-4B-gptq-v1.tar.gz -C models/Qwen3-4B-gptq --strip-components=1
```

For GPTQ, set in `.env`:

```bash
MODEL_PATH=/models/Qwen3-4B-gptq
QUANTIZATION=gptq
```

## 3. Start service

```bash
./scripts/up.sh
```

`scripts/up.sh` uses Docker Compose when available and falls back to `docker run`.
Manual alternatives:

```bash
docker compose up -d --build
# If using legacy compose:
# docker-compose up -d --build
# If Compose is unavailable:
# ./scripts/run_docker.sh
docker logs -f qwen3-4b-vllm-musa
```

The API listens on `http://127.0.0.1:8000/v1`.

## 4. Test

```bash
./scripts/wait_ready.sh
curl http://127.0.0.1:8000/v1/models
./scripts/test_chat.sh
```

Default vLLM parameters:

```text
--tensor-parallel-size 1
--gpu_memory_utilization 0.7
--block_size 32
--num-gpu-blocks-override 512
--max-model-len 16384
--max-num-seqs 1
--swap_space 0
```

If startup reports OOM, reduce `NUM_GPU_BLOCKS_OVERRIDE` and `MAX_MODEL_LEN` together. The document states:

```text
max-model-len <= num-gpu-blocks-override * block_size / max-num-seqs
```
