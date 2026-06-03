# ChatBox + 本地 qwen3-4b 对话系统总结

生成时间：2026-06-03  
项目目录：`/home/yuanzhaokai/Desktop/qwen3-4b-local`

## 1. 结论

已经基于现有 vLLM API 服务和下载目录中的 ChatBox AppImage，构建并验证了一个可用的本地模型对话系统。ChatBox 通过内置 `LM Studio API` provider 连接本机 OpenAI 兼容接口 `http://127.0.0.1:8000`，默认模型为 `qwen3-4b`。

关键验证结果：

| 项目 | 结果 |
| --- | --- |
| Docker 容器 | `qwen3-4b-vllm-musa` 正在运行 |
| API 地址 | `http://127.0.0.1:8000` |
| 模型接口 | `/v1/models`、`/v1/chat/completions` |
| 模型名称 | `qwen3-4b` |
| ChatBox 模型显示 | `Qwen3-4B Local` |
| ChatBox provider | `LM Studio API` |
| 端到端验证 | ChatBox 成功调用本地 vLLM 并返回回复 |

## 2. 系统架构

![本地 ChatBox qwen3-4b 架构](assets/local-chatbox-qwen-architecture.svg)

数据流如下：

1. 用户在 ChatBox 输入问题。
2. ChatBox 使用 `LM Studio API` provider 访问 `http://127.0.0.1:8000`。
3. 本地 vLLM 容器接收 `/v1/chat/completions` 请求。
4. vLLM 加载 `/models/Qwen3-4B` 并生成回复。
5. ChatBox 在桌面界面展示模型输出。

## 3. 软件和运行环境

| 项目 | 数据 |
| --- | --- |
| 操作系统内核 | `Linux yuanzhaokai-aibook 6.6.10 ... aarch64` |
| Docker | `Docker version 24.0.7` |
| Docker Compose | `Docker Compose version 2.24.6+ds1-0ubuntu1~22.04.1` |
| ChatBox AppImage | `/home/yuanzhaokai/下载/Chatbox-1.20.3-arm64.AppImage` |
| ChatBox 配置目录 | `/home/yuanzhaokai/.config/xyz.chatboxapp.app` |
| ChatBox 配置文件 | `/home/yuanzhaokai/.config/xyz.chatboxapp.app/config.json` |
| vLLM 容器名 | `qwen3-4b-vllm-musa` |
| vLLM 镜像 | `vllm-musa-m1000:local` |

## 4. Docker Compose 配置摘要

核心 Compose 配置来自项目根目录的 `docker-compose.yml`：

| 配置项 | 值 |
| --- | --- |
| `container_name` | `qwen3-4b-vllm-musa` |
| `network_mode` | `host` |
| `MODEL_PATH` | `/models/Qwen3-4B` |
| `SERVED_MODEL_NAME` | `qwen3-4b` |
| `HOST` | `0.0.0.0` |
| `PORT` | `8000` |
| `MAX_MODEL_LEN` | `16384` |
| `MAX_NUM_SEQS` | `1` |
| `GPU_MEMORY_UTILIZATION` | `0.7` |
| `ENABLE_MUSA_MMA` | `1` |

启动命令：

```bash
cd /home/yuanzhaokai/Desktop/qwen3-4b-local
docker compose up -d
```

状态检查：

```bash
docker ps --filter name=qwen3-4b-vllm-musa
```

当前状态输出要点：

```text
IMAGE                   STATUS        NAMES
vllm-musa-m1000:local   Up 17 hours   qwen3-4b-vllm-musa
```

## 5. API 验证数据

模型列表接口：

```bash
curl -s http://127.0.0.1:8000/v1/models
```

返回要点：

```json
{
  "object": "list",
  "data": [
    {
      "id": "qwen3-4b",
      "object": "model",
      "owned_by": "vllm",
      "root": "/models/Qwen3-4B",
      "max_model_len": 16384
    }
  ]
}
```

短文本生成基准测试：

| 指标 | 数值 |
| --- | --- |
| HTTP 状态码 | `200` |
| 端到端耗时 | `11.094s` |
| Prompt tokens | `29` |
| Completion tokens | `96` |
| Total tokens | `125` |
| 近似输出吞吐 | `8.65 tokens/s` |

测试请求使用 `POST /v1/chat/completions`，模型为 `qwen3-4b`。

## 6. ChatBox 配置

ChatBox 使用内置 `LM Studio API` provider，因为它兼容 OpenAI API，且不需要额外 API Key，适合连接本地 vLLM。

配置文件关键数据：

```json
{
  "configVersion": 14,
  "apiHost": "http://127.0.0.1:8000",
  "defaultChatModel": {
    "provider": "lm-studio",
    "model": "qwen3-4b"
  },
  "model": {
    "modelId": "qwen3-4b",
    "type": "chat",
    "apiStyle": "openai",
    "nickname": "Qwen3-4B Local",
    "contextWindow": 16384
  },
  "autoUpdate": false,
  "allowReportingAndTracking": false
}
```

## 7. 图形界面验证

首次启动时 ChatBox 会出现消息布局选择弹窗。保存后即可进入对话界面。截图中右下角已经显示本地模型 `Qwen3-4B Local`。

![ChatBox 首次布局选择和本地模型显示](assets/chatbox-layout-selection.png)

实际对话验证截图如下。界面底部模型选择显示 `Qwen3-4B Local`，回复下方标记为 `LM Studio API (Qwen3-4B Local)`，说明 ChatBox 正在通过本地 provider 调用模型。

![ChatBox 本地 qwen3-4b 回复](assets/chatbox-local-qwen-response.png)

## 8. vLLM 日志证据

ChatBox 发起对话后，Docker 日志中能看到 `/v1/chat/completions` 请求：

```text
Received request chatcmpl-...
INFO: 127.0.0.1:37054 - "POST /v1/chat/completions HTTP/1.1" 200 OK
```

后续多轮对话也有相同证据，例如：

```text
user: 你是什么模型？
INFO: 127.0.0.1:56738 - "POST /v1/chat/completions HTTP/1.1" 200 OK
```

吞吐日志样例：

```text
Avg prompt throughput: 18.2 tokens/s
Avg generation throughput: 5.1 tokens/s
GPU KV cache usage: 1.8%
```

## 9. 使用流程

### 9.1 启动本地模型服务

```bash
cd /home/yuanzhaokai/Desktop/qwen3-4b-local
docker compose up -d
```

### 9.2 检查服务

```bash
docker ps --filter name=qwen3-4b-vllm-musa
curl http://127.0.0.1:8000/v1/models
```

看到 `qwen3-4b` 即表示 API 服务正常。

### 9.3 启动 ChatBox

桌面环境中可以直接双击：

```text
/home/yuanzhaokai/下载/Chatbox-1.20.3-arm64.AppImage
```

如果通过命令行启动，使用当前图形会话变量：

```bash
DISPLAY=:0 WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/run/user/1000 \
DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
/home/yuanzhaokai/下载/Chatbox-1.20.3-arm64.AppImage
```

### 9.4 在 ChatBox 中对话

1. 打开 ChatBox。
2. 确认右下角模型为 `Qwen3-4B Local`。
3. 在底部输入框输入问题。
4. 按回车发送。
5. 回复下方应显示 `LM Studio API (Qwen3-4B Local)`。

## 10. 已知问题和影响

ChatBox 日志中出现知识库模块初始化错误：

```text
[KB] Failed to initialize knowledge base during bootstrap: TypeError: databaseOpen is not a function
```

该错误来自 ChatBox 的知识库功能依赖，不影响普通聊天。当前普通对话已经通过截图和 vLLM `/v1/chat/completions` 日志验证可用。

## 11. 结论和交付物

本地对话系统已经完成：

| 交付项 | 路径或证据 |
| --- | --- |
| 总结文档 | `docs/chatbox-qwen3-local-summary.md` |
| 架构图 | `docs/assets/local-chatbox-qwen-architecture.svg` |
| ChatBox 截图 | `docs/assets/chatbox-layout-selection.png` |
| 对话验证截图 | `docs/assets/chatbox-local-qwen-response.png` |
| API 服务 | `http://127.0.0.1:8000` |
| 默认模型 | `qwen3-4b` |

系统已经具备日常使用条件：启动 Docker Compose 服务后，打开 ChatBox 即可通过本地 qwen3-4b 模型进行对话。
