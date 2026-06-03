FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PATH="/usr/local/musa/bin:${PATH}" \
    LD_LIBRARY_PATH="/usr/local/musa/lib:/usr/local/musa/lib64:${LD_LIBRARY_PATH}"

RUN sed -i 's|http://ports.ubuntu.com/ubuntu-ports|http://mirrors.tuna.tsinghua.edu.cn/ubuntu-ports|g' /etc/apt/sources.list

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      git \
      git-lfs \
      build-essential \
      cmake \
      g++ \
      libnuma-dev \
      libstdc++-12-dev \
      ninja-build \
      python3 \
      python3-dev \
      python3-pip \
      python3-venv \
    && rm -rf /var/lib/apt/lists/* \
    && git lfs install

WORKDIR /workspace

ARG VENDOR_DIR=vendor/release_1.4.0_ddk0425-vllm_musa_1.3.2-torch_2.9
COPY ${VENDOR_DIR}/ /tmp/vllm-musa-release/
COPY wheels/ /tmp/wheels/

RUN python3 -m pip install --no-cache-dir --upgrade pip setuptools wheel \
    && if [ -f /tmp/vllm-musa-release/requirements.txt ]; then \
         python3 -m pip install --no-cache-dir -r /tmp/vllm-musa-release/requirements.txt \
           -i https://mirrors.tuna.tsinghua.edu.cn/pypi/web/simple; \
       fi \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/torch-*.whl \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/torch_musa-*.whl \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/torchvision-*.whl /tmp/vllm-musa-release/torchaudio-*.whl \
    && tar xzf /tmp/vllm-musa-release/triton_musa_1.6.0.py310-M1000.tar.gz -C /tmp/vllm-musa-release \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/bdist_wheel/triton-*.whl \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/vllm-*.whl \
    && python3 -m pip install --no-cache-dir /tmp/vllm-musa-release/vllm_musa-*.whl \
    && if ls /tmp/wheels/*.whl >/dev/null 2>&1; then \
         python3 -m pip install --no-cache-dir /tmp/wheels/*.whl; \
       fi \
    && python3 -m pip install --no-cache-dir openai \
    && rm -rf /tmp/vllm-musa-release /tmp/wheels

COPY scripts/entrypoint.sh /usr/local/bin/qwen3-entrypoint
RUN chmod +x /usr/local/bin/qwen3-entrypoint

EXPOSE 8000
ENTRYPOINT ["qwen3-entrypoint"]
