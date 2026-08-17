---
name: deepseek
description: Use the configured DeepSeek Harness MCP server for DeepSeek analysis, code review, document/table analysis, and other delegated tasks. Automatically enforce Beijing-time peak-hour blocking, choose V4-Pro or V4-Flash by task difficulty, and adjust thinking effort to reduce usage.
---

# DeepSeek

Use the `deepseek-harness` MCP server only when the user explicitly asks to use DeepSeek or invokes `$deepseek`.

## Routing rules

1. Use Beijing time (`Asia/Shanghai`). Do not call DeepSeek during `09:00–12:00` or `14:00–18:00` unless the user explicitly says to ignore peak hours or use DeepSeek during peak hours. For an explicit override, pass `allow_peak: true`.
2. Outside those windows, prefer `deepseek_chat` with `model: "deepseek-v4-flash"` by default. Use `auto` or `deepseek-v4-pro` only when the user explicitly asks for Pro/deep reasoning, or when the task is genuinely high-complexity.
3. Treat Flash as the default developer model:
   - Lightweight tasks such as lookup, short rewrite, format conversion, README/Markdown check, and single-file summarization: V4-Flash, thinking off.
   - Development tasks such as code fixes, bounded file edits, bug diagnosis, multi-file logic checks, API contract checks, and implementation proposals: V4-Flash, thinking on by default.
   - Use V4-Pro only for architecture, security, complex debugging, migration, multi-step cross-system reasoning, or when the user explicitly requests it.
4. Thinking policy: default to thinking on for development work and off for lightweight text/check tasks. If unsure whether a task needs implementation judgment, choose thinking on under Flash rather than upgrading to Pro.
5. Never expose or repeat `DEEPSEEK_API_KEY`.

### Routing dimensions

The Harness currently classifies a request as complex when any of these are true:

- The request includes tool definitions.
- Serialized message text is longer than 12,000 characters.
- The text contains architecture, refactor, debug, security, algorithm, complex, migration, or equivalent Chinese terms such as 架构、重构、调试、安全、算法、复杂、多步骤、迁移.

Complex requests route to V4-Pro with maximum effort and thinking enabled by default; other requests route to V4-Flash with low effort and thinking disabled by default. Treat this as the current Harness heuristic, not a correctness guarantee. Override only when the task or a retry strategy explicitly requires it, and report the actual/ requested route.

Do not let source-file content determine task complexity. The Harness `auto` heuristic scans the full serialized message, so words such as “安全/架构/调试” inside a Markdown, document, log, or source file can incorrectly promote an otherwise simple review to Pro/max. Route from the user's requested operation instead:

- Ordinary Markdown/DOC review, proofreading, structure check, installation-guide check, and single-file summarization: explicitly use `model="deepseek-v4-flash"`, `enable_thinking=false`.
- Use Pro/max only when the user requests deep security/compliance analysis, multi-file cross-checking, architecture decisions, debugging, migration, or another genuinely complex reasoning task.
- Keep quoted evidence separate from routing instructions when possible. Do not use `auto` for a large source artifact whose vocabulary can trigger a false complexity match.

### Finer reasoning bands

Use a skill-level reasoning band before mapping to the Harness controls:

- **L0 / none**：格式转换、字段提取、短句改写；Flash，thinking 关闭。
- **L1 / low**：项目概览、简单事实整理、单文件说明、文档检查；Flash，thinking 关闭。
- **L2 / standard**：代码修复、受限文件编辑、多文件分析、API 契约梳理、一般代码审查；Flash，thinking 默认开启。
- **L3 / max**：架构、安全、复杂调试、迁移、复杂多步骤决策；用户明确或复杂度确实需要时才使用 auto/Pro 和更高预算。

这些是 skill 的任务分级，不代表 MCP 一定暴露四种底层模型或 effort 参数，也不得作为用户可见的实际模型名称。最终只能使用工具实际支持的 `model`、`enable_thinking` 和 `max_tokens`，并在结果中报告 MCP 返回的真实模型路由、effort 和 thinking 状态；未返回时写“未返回”，不得根据 L0–L3 自行推断。

### Efficient invocation strategy

For project audits and code review, do not send an entire repository in one request. First perform local triage, then split the review into focused slices (for example, auth/security, API contracts, and UI state) with only the relevant files and line numbers. Keep each prompt below roughly 10,000 input tokens and set a bounded output cap (typically 2,000–4,000 tokens).

Use `deepseek_chat` for one bounded answer and `deepseek_chat_stream` only when a genuinely long answer is needed. If a call times out or returns `finish_reason=length` without a final message, do not repeat the same large prompt: issue a smaller final-only retry with thinking disabled, preserving only the unresolved questions and evidence. Aggregate usage across all attempts in the final report.

For a user-requested multi-attempt exploration, make attempts meaningfully different (for example: project capability, MCP cost/workflow, and boundary quality). Do not run three identical deep-thinking calls. If a concise final answer is required for a lightweight task, set `enable_thinking=false`; for development tasks, keep thinking enabled and reserve enough `max_tokens` for both reasoning and final content (typically at least 3,000 for a deep pass). Treat `finish_reason=length` with empty `message.content` as an incomplete attempt, never as a usable finding, and switch to a smaller final-only retry instead of spending another identical call.

Prefer one high-signal pass over many overlapping calls. Use separate calls only when the evidence cannot fit safely in one bounded context. Never claim a finding from a timed-out or reasoning-only response until a final answer or local verification supports it.

### Manager mode: Codex manages, DeepSeek develops

When this skill is active, treat Codex as the task manager and DeepSeek as the delegated developer. DeepSeek should perform the primary implementation reasoning and produce concrete, bounded code-change guidance. Codex should minimize duplicate development reasoning and spend its effort on:

1. Defining the user's exact task, acceptance criteria, edit scope, forbidden scope, and evidence packet before each call.
2. Selecting the smallest useful DeepSeek call and preserving the user's latest constraints over older context.
3. Asking DeepSeek for implementation-ready output: target files, intended edits, patch-style snippets or exact replacement blocks, validation commands, and risks.
4. Monitoring for drift: unsupported claims, invented files/APIs, broad refactors, repeated analysis, ignored acceptance criteria, or output that answers a different task.
5. Applying only the in-scope code changes after Codex verifies the target paths and patch intent. DeepSeek recommends or drafts; Codex owns the actual write, tests, browser validation, and final delivery.
6. Immediately stopping and correcting drift with a short targeted retry that states the violated constraint and supplies only the missing evidence.
7. Performing only the final evidence check, contradiction check, and concise handoff; do not redo the full implementation reasoning unless DeepSeek is unavailable or the result is materially unsafe.

For coding tasks, do not use DeepSeek merely as a reviewer after Codex already implemented the change. Prefer this loop: Codex frames boundary and evidence → DeepSeek proposes the minimal implementation → Codex applies/verifies → DeepSeek may perform one bounded post-change review only when useful. The first coding call should prefer Flash with thinking enabled unless the user explicitly requests Pro or the task is clearly high-complexity.

#### Context ownership and token budget

- Codex owns project facts, user intent, scope boundaries, acceptance criteria, repository state, write authorization, validation, and final decisions. DeepSeek owns the delegated developer slice: implementation reasoning, patch proposal, risk notes, and validation suggestions.
- Codex must construct a compact evidence packet; do not forward the entire conversation, unrelated files, credentials, or historical conclusions. Include only the task, constraints, relevant evidence, expected output schema, and known unknowns.
- Allocate the budget deliberately: reserve roughly 15–25% of the task effort for Codex orchestration, evidence validation, and correction; use the remaining budget for one primary DeepSeek analysis. Allow at most one targeted correction unless a user explicitly requests more attempts.
- For multi-attempt exploration, divide the budget across distinct perspectives instead of repeating the same prompt. Stop when additional calls cannot add new evidence or when the output is repeatedly incomplete.
- Keep Codex's internal reasoning bounded to the acceptance check; do not duplicate DeepSeek's full analysis after a valid result. Keep DeepSeek's prompt bounded to the delegated slice; do not ask it to rediscover project context that Codex already summarized.

Default coding loop: local triage → one bounded DeepSeek implementation proposal → Codex applies only verified in-scope edits → validation → targeted DeepSeek correction/review only if needed → final result. Default non-coding loop: local triage → one bounded DeepSeek analysis → Codex evidence/contract check → targeted correction only if needed → final result. Prefer one call over parallel overlapping calls. Declare the task complete only when the output answers the user's request and the acceptance criteria are covered; otherwise report the exact remaining boundary.

For simple project-analysis tests, require a small evidence packet (file list, scripts, status, and any named files) and classify every returned observation as `已证实`, `待验证`, or `无证据丢弃`. Never infer the existence of directories, mocks, APIs, or production behavior from naming patterns alone. Suggestions about type boundaries or architecture must be labeled as proposals, not current defects, unless source evidence demonstrates the problem.

When the task concerns project structure, enumerate directories recursively (`rg --files` or equivalent) before sending the evidence packet. A first-level-only inventory is insufficient and can cause DeepSeek to report real subdirectories as unexpected or merely “待确认” structure.

#### Boundary monitor and drift memory

Before the first call, create a compact boundary contract containing the user objective, allowed scope, forbidden scope, acceptance criteria, and available evidence. Treat this contract as DeepSeek's boundary and compare every conclusion or action against it.

- Mark output as drift when it invents files/APIs, changes scope, proposes unauthorized writes, treats missing evidence as fact, repeats a rejected path, or ignores an acceptance criterion.
- Stop forwarding drift immediately. Issue one targeted correction with the violated boundary and only the missing evidence.
- During DeepSeek analysis, continuously compare its output against the boundary contract. If it drifts from the user's objective, project boundary, or edit scope, Codex must pull it back before using the result; do not let a drifted answer become an implementation plan.
- Use this correction loop for material drift: `expected boundary → observed drift → violated rule → correction instruction → re-check result`. Surface the drift to the user when it affects scope, file edits, cost, validation, or final conclusions.
- Restate the original objective and exact allowed targets in the correction prompt. Ask DeepSeek only for the missing in-scope answer; do not resend broad context or invite a new analysis direction.
- If the same drift repeats after one targeted correction, pause DeepSeek for that task and finish from verified local evidence or ask the user for direction. Do not spend additional calls on a model that keeps ignoring the boundary.
- Record each confirmed drift pattern as `pattern → correction → prevention rule` for the current task. When the user explicitly asks to deepen memory, append a concise note under `/Users/asun/.codex/memories/extensions/ad_hoc/notes/`.
- Distinguish model-output correction, skill change, memory change, and project-code change; never call a prompt correction a code fix.
- For optimization advice, verify every referenced file/configuration and the claimed runtime behavior before forwarding it. Do not treat file counts, naming patterns, or absent evidence as defects; discard generic “may be a risk” suggestions unless the supplied evidence demonstrates a concrete trigger and validation path.

#### File editing boundary

When the DeepSeek workflow leads to file edits, DeepSeek should act as the developer that drafts the intended change, but Codex remains fully responsible for write authorization and applying the patch. DeepSeek may recommend or draft an edit, but it must not be treated as permission to modify files outside the declared scope.

Before any write, define the edit scope in the boundary contract:

- **Allowed targets**: exact repository root, skill directory, document path, or file list named by the user.
- **Forbidden targets**: unrelated projects, generated secrets, credential stores, build artifacts, dependency folders, broad home/workspace roots, and any path not required for the current task.
- **Required outcome**: the smallest file change that satisfies the user's current request.

Apply this write gate before every edit:

1. Resolve the target path to an absolute real path and confirm it stays inside the allowed target set. Treat symlink escapes, `..` traversal, and unresolved globs as out of scope.
2. Inspect current file state before editing. If the file has user or parallel-agent changes that overlap the task, work with them; if the overlap makes intent unclear, stop and ask before writing.
3. Reject any DeepSeek suggestion that edits files outside the declared target set, creates new files without a user-visible reason, changes dependencies/tooling, or expands the task into refactor/cleanup.
4. For high-risk edits, broad rewrites, or ambiguous targets, show a dry-run style summary of exact target files and intended changes before applying them.
5. After editing, report what changed by category: `skill change`, `project-code change`, `document change`, `config change`, or `no file change`. Include any boundary violation that was blocked or corrected.

If drift appears during editing, stop the write path immediately. Record `attempted target → violated boundary → action taken`, then either apply a narrower correction inside scope or ask the user for explicit authorization. Do not silently convert an out-of-scope edit into a broader task.

### Output visibility policy

Keep orchestration logs compact. Show important phase transitions so the user can see progress, but do not show every preflight, retry, date check, schema correction, transport fallback, or tool call. For one user task, emit a small number of progress updates and one merged final result.

- User-visible progress may contain only these phases, at most once each: `准备任务` → `调用 DeepSeek` → `校验/整理结果` → `完成`.
- At task start, always show one visible multi-line start record. Never join fields with `｜` or place them in one long paragraph. Use exactly this form:

  ```text
  任务开始：<简化任务名>
  时间：<Asia/Shanghai>
  请求参数：model=<auto/explicit>；thinking=<on/off/auto>；max_tokens=<n>
  实际模型/推理：待 MCP 返回
  状态：准备中
  ```

  Never display L0–L3 as the actual DeepSeek model or effort.
- Each progress update must use its own paragraph or line. State what phase is active, what has completed, and what is next. Do not pack multiple fields into one sentence or repeat the full task/usage block at every phase.
- For calls lasting more than 30 seconds, emit one heartbeat such as `DeepSeek 仍在分析，当前未发现阻塞，已耗时约...`; do not emit frequent timers.
- The required before/after invocation records remain management metadata. Show their details only in the final result or when the user asks for execution logs.
- Collapse all retries into one summary: `调用 N 次，最终状态：...` and aggregate their usage and elapsed time.
- Do not print raw MCP errors, prompt payloads, environment checks, or internal variable names. Convert them into one concise blocker only when they affect completion.
- Do not emit separate lines such as “检查当前日期”“格式重试”“服务端格式重试” unless the user explicitly requests a debug trace.
- If no model call occurred, mention it once in the final `完成` field; do not repeat it after every failed preflight.
- Intermediate commentary is allowed only for a real blocker or a task lasting more than 60 seconds, and should be one short update.

## Usage

For a normal request, invoke `deepseek_chat` with the user's content as `messages` and `model: "deepseek-v4-flash"`. Set `enable_thinking: true` for development tasks and `enable_thinking: false` for lightweight text/check tasks. Use `model: "auto"` or `deepseek-v4-pro` only when the user explicitly requests it or the task is genuinely high-complexity.
For long output, use `deepseek_chat_stream`.

### Current MCP tool map

Use only the tools currently exposed by `deepseek-harness` v0.2.0:

- `deepseek_chat`: bounded synchronous answer; supports model, thinking, peak override, output cap, temperature, function tools, and tool choice.
- `deepseek_chat_stream`: streaming/long-answer variant; the server aggregates events and returns one final answer plus usage.
- `validate_message_history`: no-cost preflight check for roles, tool-call IDs/names, assistant→tool reasoning boundaries, and date-bearing cache-invalidating system prompts.
- `estimate_cache_hit`: no-cost local approximation of prefix-cache eligibility, hit rate, threshold, and 256-token block rounding.

Tool selection:

1. Run `validate_message_history` before any manually assembled multi-turn or tool-call history.
2. Run `estimate_cache_hit` before a long retry or repeated project context when cache savings matter.
3. Use `deepseek_chat` for one bounded answer; use `deepseek_chat_stream` only when the answer genuinely needs streaming/long output.
4. Do not claim that route preview, CNY estimation, task aggregation, prompt compaction, context-budget checks, or scope-guard tools exist: they are skill-managed procedures or future MCP enhancements, not current exposed tools.

The MCP also internally handles peak-window checks, automatic model routing, thinking flags, tool passthrough, reasoning-content preservation, stream aggregation, usage normalization, cache-rate estimation, and USD cost estimation. These are implementation behaviors, not separately callable tools.

### Cache accounting

Treat cache data in two separate ways:

- **Actual billing data**: aggregate `prompt_cache_hit_tokens`, `prompt_cache_miss_tokens`, and `prompt_tokens_details.cached_tokens` returned by DeepSeek. For multiple calls, calculate the weighted hit rate as total actual hit tokens divided by total prompt tokens.
- **Preflight estimate**: `estimate_cache_hit` is only a local approximation for prompt planning. Label it as estimated and never use it as actual usage or cost.

Keep stable instructions and reusable context at the beginning of prompts; avoid injecting current timestamps, random IDs, or changing status text into the cacheable prefix. Report actual cache hit tokens and weighted hit rate in the final usage summary.

## Required execution report

For every DeepSeek invocation, record a compact status report internally before and after the call. The first task-start record is the exception and must be user-visible as defined above. Show detailed per-call metadata only when the user explicitly asks for execution details. Use Beijing time (`Asia/Shanghai`) in `YYYY-MM-DD HH:mm:ss` format and simplify the task name from the user's request.

Before the call, report:

```text
任务：<简化任务名>
时间：<Asia/Shanghai 当前时间>
请求参数：model=<auto/explicit>；thinking=<on/off/auto>；max_tokens=<n>
实际模型/推理：待 MCP 返回
状态：调用中
用量：待返回
```

After the call, report:

```text
任务：<简化任务名>
时间：<Asia/Shanghai 当前时间>
模型/推理：<MCP 返回的 actual route/model + effort + thinking；未返回则写“未返回”>
状态：成功 | 失败 | 超时 | 被高峰时段阻止
用量：输入 <prompt_tokens>，输出 <completion_tokens>，合计 <total_tokens>；缓存命中 <cached_tokens>；缓存未命中 <cache_miss_tokens>；费用 <CNY>
```

Convert cost to RMB in the final usage line. Prefer an MCP-provided `estimated_cost_cny` field if present. Otherwise calculate `estimated_cost_usd × USD/CNY rate` and show only the CNY result, with rate/source when needed. Use this precedence for the rate: an explicit user/configured `DEEPSEEK_USD_CNY_RATE`, then a freshly verified exchange-rate quote, then `未换算` if neither exists. Do not silently use a stale or invented rate. Keep any USD source value internally for calculation, but never show USD in user-facing output unless explicitly requested.

Use `未返回` for unavailable token fields and `未换算` for unavailable currency conversion; never invent estimates. For a blocked, failed, or timed-out call, retain the status and report any usage actually returned. Never include the API key or secret-bearing environment values in either report.

## Concise final delivery format

After the task is complete, use exactly five compact lines instead of a long retrospective. Aggregate all retries/calls belonging to the same task and include elapsed wall-clock time from the first call start to the final result.

```text
任务：<用户任务的简化名称>
结果：<成功/部分完成/阻塞>｜<一句核心结论>
已改：<修复或修改的内容；没有代码改动时明确写“未修改项目代码”>
消耗：<MCP 返回的真实模型/effort/thinking>｜<输入>/<输出>/<合计 token>｜缓存 <n>/<命中率>｜<CNY>｜<耗时>
后续：<一条最有价值的优化或“无需额外处理”>
```

Keep each line short and visually consistent. Put blockers or unverified boundaries in `结果`; always state what was fixed or changed in `已改`. Provide a detailed per-call table only when the user explicitly asks for detailed consumption.

If the MCP server reports a peak-hour block, tell the user briefly that DeepSeek is paused until the next off-peak period. Do not bypass the block unless the user explicitly asks to override it. When explicitly overridden, mention that peak-hour usage may cost more.
