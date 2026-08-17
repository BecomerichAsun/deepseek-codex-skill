# DeepSeek Codex Skill

## What This Skill Does

This Codex skill lets Codex use a DeepSeek Harness MCP server as a bounded developer for code fixes, code review, document review, and project-level reasoning.

It is not a blind delegation tool. The intended workflow is: Codex manages, DeepSeek executes.

More precisely, it creates a balance between management, cost, and context resources inside Codex:

- Management: Codex owns the objective, boundary, edit scope, evidence packet, drift correction, validation, and final decision.
- Cost: DeepSeek is called only when useful. Flash is preferred by default; thinking is off for lightweight tasks and on for development tasks.
- Resources: Codex does not forward the whole repository or long chat history; it sends only the smallest useful evidence packet.

The goal is to make DeepSeek a controlled developer resource for Codex, not a replacement for Codex as the task owner.

## Purpose

The skill focuses on four practical controls:

1. Invocation control: use DeepSeek only when the user explicitly asks for it.
2. Cost control: prefer Flash, then choose thinking mode and output budget based on the task.
3. Project boundary control: define allowed scope, forbidden scope, evidence, and acceptance criteria before each call.
4. Result control: Codex validates DeepSeek output, applies only verified in-scope edits, detects drift, and corrects the route.

## Why This Exists

Using an external model directly from Codex can create three kinds of loss:

| Risk | Symptom | Skill response |
| --- | --- | --- |
| Management drift | DeepSeek answers the wrong task or expands the scope | Codex defines a boundary contract and monitors drift |
| Cost drift | Simple tasks use expensive reasoning or repeated calls | Codex routes by task difficulty and reports token/cache/CNY usage |
| Context waste | Whole repositories, long chat logs, or unrelated files are sent | Codex performs local triage and sends compact evidence only |

The real purpose of this skill is to let Codex borrow DeepSeek's development reasoning in a low-cost, traceable, and correctable way.

## Codex vs DeepSeek Responsibility

| Area | Codex owns | DeepSeek owns |
| --- | --- | --- |
| User objective | Yes | No |
| Project boundary | Yes | No |
| Evidence selection | Yes | No |
| Implementation reasoning | Validates | Performs |
| File edits | Applies and validates | Proposes patches or exact changes |
| Cost and cache reporting | Yes | Returns usage data |
| Final decision | Yes | Reference only |

## Best Use Cases

Good fits:

- Lightweight project code checks.
- Single-file or Markdown review.
- API contract analysis.
- Focused multi-file investigation.
- Saving Codex context by delegating a bounded reasoning slice.

Poor fits:

- Unbounded refactors.
- Generic advice without evidence.
- Production-system operations.
- Unauthorized file edits, PRs, or pipeline actions.

## Basic Usage

In Codex, the user can invoke:

```text
[$deepseek] Review the current search flow and suggest improvements.
```

Codex first builds a boundary contract:

```text
Task: review search flow
Allowed scope: current project search page, search API, related state logic
Forbidden scope: no backend changes, no mini-program changes, no pipeline changes, no new dependencies
Acceptance: concrete findings only; discard unsupported suggestions
```

Then Codex calls DeepSeek through MCP.

## Workflow

```text
User task
  ↓
Codex defines objective and boundary
  ↓
Codex prepares a compact evidence packet
  ↓
DeepSeek proposes bounded implementation or analysis
  ↓
Codex applies verified edits, validates evidence, and detects drift
  ↓
Codex issues one targeted correction if needed
  ↓
Codex delivers the final result
```

## Drift Correction

Codex must pull DeepSeek back when it:

- Suggests backend changes for a frontend-only task.
- Suggests file edits for an analysis-only task.
- Treats missing evidence as fact.
- Promotes a simple task into unnecessary high-cost reasoning.
- Answers a different task than the user asked.

Correction pattern:

```text
Expected boundary: inspect only the current project search page
Observed drift: DeepSeek suggested changing the backend search API
Violated rule: project boundary exceeded
Correction: discard that suggestion and ask DeepSeek to analyze only frontend evidence
Re-check: confirm the next output is back in scope
```

## Final Output Shape

The final report should stay short and copyable:

```text
Task: current project code check
Result: success | no confirmed code defect; DeepSeek stayed inside project boundary
Changed: no project code changed; completed bounded review and typecheck passed
Usage: deepseek-v4-flash / flash-low / thinking off | 633/395/1028 tokens | cache 0/0% | about ¥0.001343 | about 36s
Next: no extra action
```

## Prerequisites

Set up the DeepSeek Harness MCP server and API key first:

- [MCP setup guide](mcp-setup.en.md)

Helper scripts are available:

```bash
bash scripts/install-skill.sh
bash scripts/create-mcp-config-example.sh /path/to/deepseek-harness/start.sh
bash scripts/check-package.sh
```
