#!/usr/bin/env bash
set -euo pipefail

HARNESS_COMMAND="${1:-/path/to/deepseek-harness/start.sh}"

cat <<TOML
[mcp_servers.deepseek-harness]
command = "$HARNESS_COMMAND"
startup_timeout_sec = 30.0
tool_timeout_sec = 120.0

[mcp_servers.deepseek-harness.env]
DEEPSEEK_TIMEZONE = "Asia/Shanghai"
DEEPSEEK_PEAK_WINDOWS = "09:00-12:00,14:00-18:00"
TOML

echo
echo "# Put your DEEPSEEK_API_KEY in your local secret manager or shell environment."
echo "# Do not commit API keys to this repository."
