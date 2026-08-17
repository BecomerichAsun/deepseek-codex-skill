# DeepSeek Harness MCP 接入说明

## 1. 准备 DeepSeek API Key

从 DeepSeek 控制台获取 API Key。

不要把 Key 写入仓库、README、截图、提交记录或聊天记录。

推荐保存方式：

- macOS Keychain。
- 系统环境变量。
- 团队内部密钥管理工具。

示例环境变量方式：

```bash
export DEEPSEEK_API_KEY="你的 key"
```

## 2. 准备 MCP Server

这个仓库只提供 Codex Skill，不提供 DeepSeek Harness MCP Server 本体。

你需要准备一个能暴露以下工具的 MCP Server：

```text
deepseek_chat
deepseek_chat_stream
validate_message_history
estimate_cache_hit
```

如果你的团队已有 `deepseek-harness` 启动脚本，直接使用该脚本作为 MCP command。

如果只是需要生成配置示例，可以运行本仓库脚本：

```bash
bash scripts/create-mcp-config-example.sh /path/to/deepseek-harness/start.sh
```

## 3. 配置 Codex MCP

在 Codex 配置中加入类似配置：

```toml
[mcp_servers.deepseek-harness]
command = "/path/to/your/deepseek-harness/start.sh"
startup_timeout_sec = 30.0
tool_timeout_sec = 120.0

[mcp_servers.deepseek-harness.env]
DEEPSEEK_TIMEZONE = "Asia/Shanghai"
DEEPSEEK_PEAK_WINDOWS = "09:00-12:00,14:00-18:00"
```

如果你使用环境变量传 Key，确保 MCP Server 启动进程能读取 `DEEPSEEK_API_KEY`。

如果你使用 Keychain，则让启动脚本从 Keychain 读取 Key，再注入 MCP Server 进程环境。

## 4. 安装 Skill

把 `skills/deepseek` 复制到 Codex skills 目录：

```bash
mkdir -p ~/.codex/skills
cp -R skills/deepseek ~/.codex/skills/deepseek
```

或使用安装脚本：

```bash
bash scripts/install-skill.sh
```

重启或刷新 Codex 后，使用：

```text
[$deepseek] 检查当前项目
```

## 5. 高峰时段处理

默认高峰窗口：

```text
09:00-12:00
14:00-18:00
```

高峰期内，Skill 应阻止 DeepSeek 调用，除非用户明确要求高峰期也继续调用。

这样做的目的：

- 避免高峰费用。
- 避免无意消耗。
- 让用户明确确认成本风险。

## 6. 验证方式

最小验证任务：

```text
[$deepseek] 简单检查当前 README 是否清晰，不要修改文件
```

期望行为：

- 输出任务开始信息。
- 使用低成本模型或关闭 thinking。
- 不修改文件。
- 最终报告 token、缓存、人民币费用和耗时。
