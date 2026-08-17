# DeepSeek Harness MCP Setup

## 1. Prepare a DeepSeek API Key

Create an API key from the DeepSeek console.

Do not commit the key to GitHub, README files, screenshots, shell history, or chat logs.

Recommended storage options:

- macOS Keychain.
- System environment variables.
- Your team's secret manager.

Example environment variable:

```bash
export DEEPSEEK_API_KEY="your key"
```

## 2. Prepare the MCP Server

This repository provides the Codex skill only. It does not ship the DeepSeek Harness MCP server.

You need an MCP server that exposes these tools:

```text
deepseek_chat
deepseek_chat_stream
validate_message_history
estimate_cache_hit
```

If your team already has a `deepseek-harness` startup script, use that script as the MCP command.

To generate a config snippet from this repository:

```bash
bash scripts/create-mcp-config-example.sh /path/to/deepseek-harness/start.sh
```

## 3. Configure Codex MCP

Add a config block like this to your Codex config:

```toml
[mcp_servers.deepseek-harness]
command = "/path/to/your/deepseek-harness/start.sh"
startup_timeout_sec = 30.0
tool_timeout_sec = 120.0

[mcp_servers.deepseek-harness.env]
DEEPSEEK_TIMEZONE = "Asia/Shanghai"
DEEPSEEK_PEAK_WINDOWS = "09:00-12:00,14:00-18:00"
```

If you store the key in an environment variable, make sure the MCP server process can read `DEEPSEEK_API_KEY`.

If you use Keychain, let the startup script read the key and inject it into the MCP server process.

## 4. Install the Skill

Copy `skills/deepseek` into your Codex skills directory:

```bash
mkdir -p ~/.codex/skills
cp -R skills/deepseek ~/.codex/skills/deepseek
```

Or run:

```bash
bash scripts/install-skill.sh
```

After restarting or refreshing Codex, invoke:

```text
[$deepseek] Check the current project
```

## 5. Peak-Hour Handling

Default peak windows:

```text
09:00-12:00
14:00-18:00
```

During peak hours, the skill should block DeepSeek calls unless the user explicitly asks to continue during peak time.

This protects:

- Cost.
- Accidental usage.
- Explicit user consent for higher-cost windows.

## 6. Smoke Test

Minimal validation task:

```text
[$deepseek] Briefly review the current README for clarity. Do not modify files.
```

Expected behavior:

- Show a task-start record.
- Use a low-cost model or disable thinking.
- Do not edit files.
- Report tokens, cache, CNY cost, and elapsed time.
