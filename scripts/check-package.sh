#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required_files=(
  "README.md"
  "docs/README.zh-CN.md"
  "docs/README.en.md"
  "docs/quickstart.zh-CN.md"
  "docs/mcp-setup.zh-CN.md"
  "docs/mcp-setup.en.md"
  "docs/practice-flow.md"
  "skills/deepseek/SKILL.md"
  "scripts/install-skill.sh"
  "scripts/create-mcp-config-example.sh"
  "scripts/check-package.sh"
)

for file in "${required_files[@]}"; do
  if [[ ! -f "$ROOT_DIR/$file" ]]; then
    echo "Missing required file: $file" >&2
    exit 1
  fi
done

if grep -R "DEEPSEEK_API_KEY=.*sk-" "$ROOT_DIR/README.md" "$ROOT_DIR/docs" "$ROOT_DIR/skills" >/dev/null 2>&1; then
  echo "Potential API key leak detected." >&2
  exit 1
fi

echo "Package check passed."
