# DeepSeek Codex Skill

Language: [中文](docs/README.zh-CN.md) | [English](docs/README.en.md)

Fast start: [中文快速接入](docs/quickstart.zh-CN.md)

This repository packages a Codex skill for using a DeepSeek Harness MCP server as a controlled analysis assistant inside Codex.

It is designed for a manager/executor workflow:

- Codex defines the task, project boundary, evidence packet, validation, and final decision.
- DeepSeek performs bounded analysis through MCP.
- Codex detects drift, corrects scope, verifies evidence, and reports usage.

The goal is not simply to call DeepSeek. The goal is to balance management quality, model cost, and context-resource usage while Codex remains responsible for the user's task.

## Contents

```text
skills/deepseek/SKILL.md       Codex skill file
docs/README.zh-CN.md           Chinese introduction and usage guide
docs/README.en.md              English introduction and usage guide
docs/mcp-setup.zh-CN.md        Chinese MCP setup guide
docs/mcp-setup.en.md           English MCP setup guide
docs/practice-flow.md          Chinese practical workflow
```

## Quick Install

Copy the skill folder into your Codex skills directory:

```bash
mkdir -p ~/.codex/skills
cp -R skills/deepseek ~/.codex/skills/deepseek
```

Then configure a DeepSeek Harness MCP server in your Codex config. See:

- [中文快速接入](docs/quickstart.zh-CN.md)
- [中文 MCP 接入说明](docs/mcp-setup.zh-CN.md)
- [MCP setup guide](docs/mcp-setup.en.md)

## Important

This repository does not include a DeepSeek API key, local MCP wrapper, user config, or project code.
