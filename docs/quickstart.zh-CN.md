# DeepSeek Codex Skill 5 分钟快速接入

目标：让新人能快速把当前 Skill 导入 Codex，并连上已有的 DeepSeek Harness MCP。

## 你会得到什么

接入后，可以在 Codex 中这样使用：

```text
[$deepseek] 检查当前项目代码，给出优化建议
```

Codex 会负责：

- 建立任务边界。
- 准备最小证据包。
- 调用 DeepSeek 进行开发实现推理。
- 要求 DeepSeek 给出文件级修改建议或补丁。
- 监察 DeepSeek 是否跑偏。
- 应用经过校验的最小代码改动。
- 汇总 token、缓存、人民币消耗和结果。

DeepSeek 是边界内开发者；Codex 是管理者和验收者。DeepSeek 负责提出怎么改，Codex 负责确认范围、实际写入、运行验证和最终交付。

## 目录结构

```text
deepseek-codex-skill-project/
├── README.md
├── docs/
│   ├── quickstart.zh-CN.md
│   ├── README.zh-CN.md
│   ├── README.en.md
│   ├── mcp-setup.zh-CN.md
│   ├── mcp-setup.en.md
│   └── practice-flow.md
└── skills/
    └── deepseek/
        └── SKILL.md
```

真正需要导入 Codex 的只有：

```text
skills/deepseek/
```

仓库也提供了脚本，方便快速接入：

```bash
bash scripts/install-skill.sh
bash scripts/create-mcp-config-example.sh /path/to/deepseek-harness/start.sh
bash scripts/check-package.sh
```

## 第一步：导入 Skill

把 Skill 复制到 Codex skills 目录：

```bash
mkdir -p ~/.codex/skills
cp -R skills/deepseek ~/.codex/skills/deepseek
```

或直接运行：

```bash
bash scripts/install-skill.sh
```

检查文件是否存在：

```bash
ls ~/.codex/skills/deepseek/SKILL.md
```

## 第二步：准备 DeepSeek API Key

不要把 Key 写进仓库。

临时环境变量方式：

```bash
export DEEPSEEK_API_KEY="你的 DeepSeek API Key"
```

更推荐：

- macOS Keychain。
- 公司的密钥管理工具。
- CI/CD Secret。

## 第三步：准备 MCP Server

当前 Skill 需要一个 DeepSeek Harness MCP Server。

这个 MCP Server 至少需要暴露：

```text
deepseek_chat
deepseek_chat_stream
validate_message_history
estimate_cache_hit
```

如果团队已有启动脚本，记住它的路径，例如：

```text
/path/to/deepseek-harness/start.sh
```

## 第四步：配置 Codex MCP

在 Codex 配置中加入：

```toml
[mcp_servers.deepseek-harness]
command = "/path/to/deepseek-harness/start.sh"
startup_timeout_sec = 30.0
tool_timeout_sec = 120.0

[mcp_servers.deepseek-harness.env]
DEEPSEEK_TIMEZONE = "Asia/Shanghai"
DEEPSEEK_PEAK_WINDOWS = "09:00-12:00,14:00-18:00"
```

如果你的 MCP 通过环境变量读取 Key，需要确保启动进程能读取：

```text
DEEPSEEK_API_KEY
```

## 第五步：重启或刷新 Codex

重启 Codex 后，发送测试任务：

```text
[$deepseek] 简单检查当前项目 README 是否清晰，不要修改文件
```

理想输出应该包含：

```text
任务开始：...
请求参数：model=...；thinking=...；max_tokens=...
实际模型/推理：待 MCP 返回
状态：准备中
```

最终输出应该包含：

```text
任务：
结果：
已改：
消耗：
后续：
```

## 常见问题

### 1. 找不到 DeepSeek 工具

检查 MCP 是否启动成功，以及 Codex 配置中的 server 名称是否为：

```text
deepseek-harness
```

### 2. 高峰期不能调用

默认高峰窗口：

```text
09:00-12:00
14:00-18:00
```

这是为了控制消耗。只有用户明确说高峰期也继续，才允许覆盖。

### 3. 简单文档检查被升成高推理

默认不要用 `auto`。普通 MD 检查、格式整理、单文件说明建议：

```text
model=deepseek-v4-flash
thinking=off
```

代码修复、受限文件编辑、接口契约和一般代码审查建议：

```text
model=deepseek-v4-flash
thinking=on
```

### 4. DeepSeek 建议改了不该改的内容

Codex 必须拉回：

```text
预期边界：只检查当前项目
发现偏移：建议修改后端或其他仓库
纠偏动作：丢弃越界建议，重新限制到当前证据包
```

## 最小成功标准

完成接入后，应满足：

- `$deepseek` 能触发 Skill。
- MCP 工具可调用。
- 不泄露 API Key。
- 高峰期默认阻止。
- 简单任务使用 Flash/off，开发任务使用 Flash/on。
- 最终输出包含 token、缓存、人民币费用和耗时。
