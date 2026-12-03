# Claude Code AI Hub

> 一个带图形界面的 **Claude Code 后端配置器**：既能直连 Anthropic 兼容端点，也能通过本地 LiteLLM 代理接入任意 OpenAI 兼容模型（GPT / Gemini / Grok / Kimi / DeepSeek…）。两条链路互相独立，随时切换。

![Python](https://img.shields.io/badge/Python-3.9%2B-blue) ![Platform](https://img.shields.io/badge/Platform-Windows-0078D6) ![License](https://img.shields.io/badge/License-MIT-green)

---

## 为什么需要它

Claude Code 只会说 **Anthropic 协议**（`/v1/messages`）。这会带来两个常见麻烦：

1. **地区 / 账号限制** —— 官方 OAuth 在部分地区不可用。
2. **想用别的模型** —— 手上只有 OpenAI 兼容的 API，Claude Code 却无法直接调用。

这个项目把配置收进一个窗口里：

| 命令 | 走哪条路 | 配置在哪 |
|---|---|---|
| `claude` | 直连 Anthropic 兼容端点（官方 / 中转） | `%USERPROFILE%\.claude\settings.json` |
| `claude-gpt` | `Claude Code → LiteLLM(127.0.0.1:4000) → OpenAI 兼容上游` | `config.yaml` + `cfg/settings.json` |

两者各用各的配置目录，**互不覆盖**。

---

## 功能

- **图形配置器**（Tkinter，深色主题、高 DPI 适配）：填地址 / Key / 模型，不用手改 JSON 和 YAML。
- **多服务商管理**：按 `api_base + api_key` 自动分组，一个上游可挂多个模型，支持别名前缀（如 `tab-`）。
- **一键拉取模型列表 / 测试连接**：真实发一次请求，直接看到 HTTP 状态或模型回复。
- **保存后自动重启代理**：避免"改了文件却没生效"。
- **三档模型映射**：`opus` / `sonnet` / `haiku` 可分别指向不同模型，留空则跟随默认。
- **不覆盖手写配置**：`config.yaml` 里出现程序不认识的高级参数时会拒绝保存并提示。
- **启动器会自动拉起代理**：冷启动约 20~40 秒，之后复用已运行的代理。

---

## 架构

```mermaid
flowchart LR
    subgraph A["直连模式 claude"]
        A1[Claude Code] -->|Anthropic /v1/messages| A2[官方或中转端点]
    end
    subgraph B["代理模式 claude-gpt"]
        B1[Claude Code] -->|Anthropic /v1/messages| B2[LiteLLM<br/>127.0.0.1:4000]
        B2 -->|OpenAI /v1/chat/completions| B3[上游 A]
        B2 -->|OpenAI /v1/chat/completions| B4[上游 B]
    end
    G[AI 配置器 GUI] -.写入.-> A1
    G -.写入.-> B1
    G -.写入.-> B2
```

> LiteLLM 负责协议翻译（含 `tool_use` / `tool_result`、流式 SSE），所以 Claude Code 的读写文件、执行命令等工具链在代理模式下依然可用。

---

## 前置要求

| 依赖 | 说明 |
|---|---|
| Windows 10 / 11 | 启动器是 `.bat` / `.cmd`，GUI 用 Tkinter |
| Python 3.9+ **且带 tkinter** | 建议用 [python.org](https://www.python.org/downloads/) 官方安装包；部分精简版 / 嵌入式 Python 不含 tkinter |
| [Claude Code](https://code.claude.com/docs) | 已安装且终端里能运行 `claude` |
| LiteLLM（仅代理模式） | `pip install "litellm[proxy]"` |
| 一个 API Key | Anthropic 兼容端点，或任意 OpenAI 兼容端点 |

---

## 快速开始

### 1. 获取代码

```bash
git clone https://github.com/tabew/Claude-code-.git
cd Claude-code-
```

### 2. 复制示例配置，填入自己的 Key

```bat
mkdir cfg 2>nul
copy examples\config.yaml config.yaml
copy examples\settings.proxy.json cfg\settings.json
if not exist "%USERPROFILE%\.claude" mkdir "%USERPROFILE%\.claude"
copy examples\settings.claude.json "%USERPROFILE%\.claude\settings.json"
```

然后编辑 `config.yaml`，把 `sk-REPLACE_WITH_YOUR_KEY` 换成真实 Key，把 `https://api.example.com/v1` 换成你的上游地址。

> ⚠️ **`config.yaml`、`cfg/settings.json`、`%USERPROFILE%\.claude\settings.json` 都含明文密钥，已在 `.gitignore` 中排除，永远不要提交。**

### 3. 安装依赖（仅 `claude-gpt` 需要）

```bat
python -m venv .venv
.venv\Scripts\python -m pip install "litellm[proxy]" -i https://mirrors.aliyun.com/pypi/simple
```

### 4. 启动

```bat
配置AI.bat          :: 打开图形配置器
claude              :: 直连模式
claude-gpt          :: 代理模式（会自动拉起 LiteLLM）
```

不想每次敲路径的话，把本目录加进 `PATH`：

```bat
setx PATH "%PATH%;<本目录绝对路径>"
```

重开终端后即可在任意目录使用 `claude-gpt`。

---

## 配置说明

### 直连模式

配置器第一页写入 `%USERPROFILE%\.claude\settings.json`：

| 字段 | 含义 |
|---|---|
| `ANTHROPIC_BASE_URL` | 端点地址，带不带 `/v1` 都行 |
| `ANTHROPIC_AUTH_TOKEN` | API Key |
| `ANTHROPIC_MODEL` | 默认模型 |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` / `...SONNET...` / `...HAIKU...` | `--model opus/sonnet/haiku` 对应的实际模型名 |
| `ANTHROPIC_SMALL_FAST_MODEL` | 后台小任务（生成会话标题等）用的模型 |
| `API_TIMEOUT_MS` / `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | 超时与关闭遥测 / 更新检查，国内网络建议保留 |

### 代理模式 · 多服务商

`config.yaml` 中每个 `model_name` 就是在命令行里用的名字：

```yaml
model_list:
  - model_name: gpt-4o              # claude-gpt --model gpt-4o
    litellm_params:
      model: openai/gpt-4o          # 上游的真实模型 ID
      api_base: https://api.example.com/v1
      api_key: sk-YOUR_KEY

  - model_name: tab-deepseek-chat   # 换个上游、换个 Key
    litellm_params:
      model: openai/deepseek-chat
      api_base: https://another.example.com/v1
      api_key: sk-OTHER_KEY
```

要点：

- **一个服务商 = 一个 `api_base` + 一个 `api_key`**，可挂任意多个模型。
- `general_settings.master_key` 是**本机代理口令**，随便设一个，只需与 `cfg/settings.json` 的 `ANTHROPIC_AUTH_TOKEN` 一致；它不出本机，不是你的 API Key。
- `litellm_settings.drop_params: true` 会丢掉 OpenAI 不认识的参数（如 `top_k`），必须保留。

---

## 命令用法

```bat
claude                                  :: 直连模式，用默认模型
claude --model opus                     :: 切到 opus 档
claude -p "解释这段代码"                 :: 非交互单次提问

claude-gpt                              :: 代理模式，用默认模型
claude-gpt ls                           :: 列出 config.yaml 里所有模型名
claude-gpt gpt-4o                       :: 指定模型启动
claude-gpt gpt-4o -p "帮我看看这个报错"   :: 指定模型 + 透传参数
```

图形配置器里还可以直接点 **测试连接**、**拉取模型列表**、**启动 claude / claude-gpt**、**重启代理**。

---

## 目录结构

```
.
├── ai_config.py              # 图形配置器（Tkinter）
├── 配置AI.bat                 # 配置器启动器（自动寻找带 tkinter 的 Python）
├── claude-gpt.cmd            # 代理模式启动器（自动拉起 LiteLLM）
├── config.yaml               # 【不入库】代理的模型与上游配置，含密钥
├── cfg/settings.json         # 【不入库】claude-gpt 专用的 Claude Code 配置
├── examples/                 # 脱敏示例，复制后改成自己的
│   ├── config.yaml
│   ├── settings.proxy.json
│   └── settings.claude.json
├── .gitignore                # 排除所有含密钥 / 隐私的文件
└── README.md
```

---

## 已知限制

- **无 prompt caching**：代理模式下每次请求都要全量重传上下文，长会话 token 消耗明显高于原生 Claude。
- **不支持 thinking 块**：扩展推理相关的机制在翻译层会丢失。
- **首字延迟较高**：冷启动需等 LiteLLM 加载（约 20 秒），加上模型首字延迟。
- **上下文窗口以上游为准**：Claude Code 可能提示 "assumes a context window of 200k"，这只是提示，不影响使用。
- 中转服务的可用性、合规性与费用由服务商决定，本项目只负责配置与协议转换，不背书任何第三方。

---

## 常见问题

**Q：代理启动失败，报 `UnicodeDecodeError: 'gbk' codec can't decode...`**
`config.yaml` 必须是**纯 ASCII**。LiteLLM 用系统区域编码（中文 Windows 是 GBK）读它，文件里出现中文注释（哪怕只是注释）就会直接崩。配置器生成的文件已保证纯 ASCII，手写时注意。

**Q：双击 `.bat` 全是乱码，报 `'xxx' 不是内部或外部命令`**
批处理文件必须是 **GBK 编码 + CRLF 换行**。用 UTF-8 保存会让 cmd 按 GBK 解析中文，把提示文字当成命令执行。仓库里的 `.bat` / `.cmd` 已是正确编码，改动时别用编辑器另存成 UTF-8。

**Q：工具调用（读写文件）失败，或日志里出现 `POST http%3A//127.0.0.1%3A4000/... 404`**
系统 `HTTP_PROXY` 把本机请求也劫持了。启动器里已强制设置 `NO_PROXY=127.0.0.1,localhost,::1`，自己写脚本时也要加。

**Q：LiteLLM 启动时报 `master_key` 相关错误**
新版 LiteLLM 不允许无主密钥裸奔，`config.yaml` 的 `general_settings.master_key` 不能删。

**Q：启动时卡在拉取模型价格表（一堆 SSL 证书警告）**
启动器已设 `LITELLM_LOCAL_MODEL_COST_MAP=True` 跳过联网拉取，省约 8~25 秒。

**Q：模型列表里能看到某模型，调用却 404 / 403**
部分中转会挂名不实（列表里有、实际无权限）。用配置器的「测试连接」逐个验证，别只看列表。

**Q：改了配置但没生效**
代理进程启动时把配置读进内存。配置器的「保存全部」会自动重启代理；手动改 `config.yaml` 后请点「重启代理」。

---

## 安全

- 本仓库**不含任何真实 API Key**，示例一律用 `sk-REPLACE_WITH_YOUR_KEY` 占位。
- `.gitignore` 排除了 `config.yaml`、`cfg/settings.json`、`cfg/history.jsonl`、`cfg/backups/`、所有 `*.bak*` 与 `.venv/`。提交前请再 `git status` 确认一遍。
- 密钥在 Claude Code 的机制里本就是**明文存本地配置文件**，请勿把配置文件截图或外发。
- 代理只监听 `127.0.0.1:4000`，不对外暴露。

---

## 贡献者

- [tabew](https://github.com/tabew) — 作者与维护者

---

## 许可证

[MIT](LICENSE) © 2026 tabew

> 本项目与 Anthropic 无关，是非官方的第三方配置工具。使用第三方中转服务请自行评估风险。
