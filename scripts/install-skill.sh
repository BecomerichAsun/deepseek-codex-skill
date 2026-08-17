#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="${CODEX_HOME:-$HOME/.codex}/skills/deepseek"

mkdir -p "$(dirname "$TARGET_DIR")"
rm -rf "$TARGET_DIR"
cp -R "$ROOT_DIR/skills/deepseek" "$TARGET_DIR"

echo "Installed DeepSeek skill to: $TARGET_DIR"
echo "Restart or refresh Codex, then test with:"
echo '[$deepseek] 简单检查当前 README 是否清晰，不要修改文件'
