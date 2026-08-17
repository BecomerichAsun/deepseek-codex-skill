# DeepSeek Codex Skill 中文说明

## 这个 Skill 是什么

这是一个 Codex Skill，用于让 Codex 通过 `deepseek-harness` MCP 调用 DeepSeek 做受控开发、代码审查、文档检查和项目辅助判断。

它不是单纯的“把任务丢给 DeepSeek”。它的核心是：Codex 做管理者，DeepSeek 做执行者。

如果你只是想快速用起来，先看：

- [5 分钟快速接入](quickstart.zh-CN.md)
- [MCP 接入说明](mcp-setup.zh-CN.md)

更准确地说，它是在 Codex 内部建立一套“管理 / 消耗 / 资源”的平衡机制：

- 管理：Codex 负责目标、边界、编辑范围、证据、纠偏、验证和最终判断。
- 消耗：DeepSeek 只在需要时被调用，默认优先 Flash；轻量任务 thinking 关闭，开发任务 thinking 开启。
- 资源：Codex 不把完整仓库和长对话直接丢给 DeepSeek，只提供最小证据包，减少上下文浪费。

最终目标是让 DeepSeek 成为 Codex 的可控开发者资源，而不是替代 Codex 的项目负责人角色。

## 当前 Skill 的作用

这个 Skill 主要解决四个问题：

1. 控制调用边界：只在用户明确使用 `$deepseek` 或要求 DeepSeek 时启用。
2. 控制成本：默认优先 Flash，根据任务类型选择 thinking 和输出预算。
3. 控制项目边界：调用前建立边界契约，禁止 DeepSeek 越界到其他项目、后端、流水线或未授权文件。
4. 控制结果质量：Codex 会校验 DeepSeek 输出，只应用边界内修改，发现偏移后拉回纠偏。

## 为什么要这样设计

在 Codex 中直接使用外部模型，容易出现三个问题：

| 问题 | 具体表现 | Skill 的处理方式 |
| --- | --- | --- |
| 管理失控 | DeepSeek 处理方向跑偏，开始回答旧任务或扩展范围 | Codex 先给边界契约，输出后做偏移监察 |
| 消耗失控 | 简单任务误用高推理、多次重复调用、缓存命中未统计 | 按任务分级调用，汇总 token、缓存和人民币费用 |
| 资源失控 | 直接发送整仓库、长聊天、无关文件，浪费上下文 | Codex 先本地筛证据，只发送必要片段 |

因此，这个 Skill 的真正用途是：让 Codex 能低成本、可追踪、可纠偏地借用 DeepSeek 的开发推理能力。

## Codex 与 DeepSeek 的边界

| 事项 | Codex 负责 | DeepSeek 负责 |
| --- | --- | --- |
| 用户目标 | 是 | 否 |
| 项目边界 | 是 | 否 |
| 证据包选择 | 是 | 否 |
| 实现推理 | 校验 | 是 |
| 文件修改 | 应用并验证 | 提出补丁或精确修改建议 |
| 成本与缓存统计 | 是 | 返回用量数据 |
| 最终结论 | 是 | 提供参考 |

## 适合什么场景

适合：

- 当前项目轻量代码检查。
- 单文件或文档审查。
- API 契约梳理。
- 多文件问题修复方案设计。
- 需要把 Codex 主上下文省下来，只让 DeepSeek 做局部开发推理。

不适合：

- 没有范围的大规模重构。
- 没有证据包的泛泛建议。
- 直接操作生产系统。
- 未经用户授权的文件修改、PR、流水线操作。

## 基本使用方式

用户在 Codex 中这样发起：

```text
[$deepseek] 检查当前项目搜索逻辑，给出问题和优化建议
```

Codex 会先做本地收敛：

```text
任务：检查搜索逻辑
允许范围：当前项目搜索页、搜索 API、相关状态逻辑
禁止范围：不改后端、不改小程序、不改流水线、不新增依赖
验收标准：指出明确问题；无证据的建议要丢弃
```

然后 Codex 才调用 DeepSeek。

## 实际工作流

```text
用户任务
  ↓
Codex 确认目标和边界
  ↓
Codex 收集最小证据包
  ↓
DeepSeek 提出边界内实现方案
  ↓
Codex 校验证据、识别偏移
  ↓
必要时纠偏重问
  ↓
Codex 最终交付结果
```

## 偏移纠正规则

如果 DeepSeek 出现以下行为，Codex 必须拉回：

- 用户只问前端，DeepSeek 建议改后端。
- 用户只让检查，DeepSeek 建议直接写文件。
- 没有证据却断言某接口、目录或文件存在问题。
- 简单任务被错误升级为高成本模型和长推理。
- 输出内容没有回答用户当前任务。

纠偏格式：

```text
预期边界：只检查当前项目搜索页
发现偏移：DeepSeek 建议修改后端搜索接口
违反规则：超出项目边界
纠偏动作：停止采用该建议，重新要求 DeepSeek 只基于前端证据给出最小修复方案
复核结果：确认新输出回到允许范围
```

## 输出格式

最终输出保持短、清楚、可复制：

```text
任务：当前项目代码检查
结果：成功｜未发现明确代码缺陷，DeepSeek 输出未偏离项目边界
已改：未修改项目代码；完成边界内轻量检查，typecheck 通过
消耗：deepseek-v4-flash / flash-low / thinking off｜633/395/1028 token｜缓存 0/0%｜约 ¥0.001343｜约 36 秒
后续：无需额外处理
```

## 接入前提

你需要先完成 MCP 接入和 Key 配置：

- [MCP 接入说明](mcp-setup.zh-CN.md)

也可以直接使用仓库脚本：

```bash
bash scripts/install-skill.sh
bash scripts/create-mcp-config-example.sh /path/to/deepseek-harness/start.sh
bash scripts/check-package.sh
```
