# BTK harness landscape — extension points, 2027-01-01

Research deliverable for BTK (Blood Token Killer). Scope: every coding-agent harness that is active in late 2026 and that can be verified from primary sources (official docs, repo source, release metadata), plus the harness adapters that rtk already ships. Every mechanism below (file path, env var, config key, hook event name, payload field) traces to a source we read; uncertain items are marked **UNVERIFIED / likely** inline.

Companion files: [`research/prior-art.md`](prior-art.md), [`corpus/capabilities.yaml`](../corpus/capabilities.yaml), [`corpus/compatibility-matrix.md`](../corpus/compatibility-matrix.md). The at-a-glance table below is generated from the capability corpus so the two cannot drift.

## How to read this

- **● full** — the harness exposes a documented mechanism that reaches this capability.
- **◐ partial** — the mechanism exists but is limited (e.g. rewrite only input, output rewrite only for MCP, context-only feedback).
- **? unknown** — not documented in the sources we could read; do not claim support.
- **— none** — verified absent or unlisted.

Confidence tags inside the deep dives: **[H]** verified in primary docs/source, **[M]** secondary/inferred with some ambiguity, **[U]** unverified. Detail for each harness lives in the numbered deep dives; the hook names quoted in the table are the exact strings from those sections.

## At a glance (generated from `corpus/capabilities.yaml`)

| Harness | Latest seen (late 2026) | command rewrite | output rewrite | proxy / base URL | session context | MCP | transcripts |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Claude Code | 2.1.358 (2026-12-24) | ● | ● | ● | ● | ● | ● |
| OpenAI Codex CLI | 0.180.0 (2026-12-23) | ● | ● | ● | ● | ● | ● |
| Gemini CLI | 0.74.1 (2026-12-17) | ● | ● | ● | ● | ● | ● |
| opencode | 2.7.0 (2026-12-29) | ● | ● | ● | ● | ● | ● |
| Grok Build (Cursor, incl. legacy cursor-agent) | Grok Build docs 2027-01 (ex-Cursor) | ● | ◐ | ● | ● | ● | ◐ |
| Devin Desktop / Devin Local (legacy Windsurf/Cascade) | Devin Local docs 2027-01 (ex-Windsurf) | ● | — | ? | ● | ● | ? |
| Cline (VS Code/CLI/SDK) | 4.1.30 (2026-12-16) | ● | ● | ● | ● | ● | ● |
| GitHub Copilot CLI | 1.0.129 / 1.0.130-23 (2027-01-01) | ● | ● | ● | ● | ● | ● |
| GitHub Copilot in VS Code | current | ● | — | — | — | — | — |
| Aider | 0.86.0 (2025-08-09, frozen) | — | — | ● | — | — | ● |
| Amp (ampcode, formerly Sourcegraph Amp) | daily builds (2027-01-01) | ● | ● | ◐ | ◐ | ● | ◐ |
| goose (AAIF, formerly Block) | 1.64.0 (2026-12-17) | ◐ | — | ● | ◐ | ● | ● |
| OpenHands | 1.60.1 (2027-01-01) | ◐ | — | ● | ● | ● | ● |
| Factory Droid | 1.44.1 (2026-12-31) | ● | — | ● | ● | ● | ● |
| Zed agent panel | rolling | — | — | ● | — | ● | ● |
| Continue.dev | CLI 1.5.47 (2026-06-18) | — | — | ● | — | ● | ? |
| Kilo Code (successor to Roo Code) | CLI 7.11.3 (2026-12-23) | ● | ● | ? | — | ● | ? |
| Kiro (AWS) | docs 2026-11-15 | ◐ | — | ? | ◐ | ● | ? |
| Qwen Code | 0.36.0 (2027-01-01) | ● | ● | ? | ● | ● | ◐ |
| Crush (Charm) | 1.2.1 (2026-12-24) | ● | ● | ◐ | ◐ | ● | ● |
| Warp agent mode | current | — | — | ? | — | ● | ? |
| Trae (ByteDance) | docs current | ● | — | ? | — | ◐ | ? |
| Augment Code / Auggie (Cosmos) | 1.3.1 (2026-12-20) | ◐ | — | ? | ◐ | ● | ? |
| Claude Agent SDK (embedded) | python 0.2.205 (2026-12-24) | ● | — | — | ● | — | ● |
| ACP-speaking agents (Zed external agents, goose ACP, Agent Canvas) | schema v1/v2 | — | — | — | — | — | — |

## Six structural findings that drive the BTK design

1. **Input rewriting is near-universal; output rewriting is now real but shaped differently per harness.** Claude Code (`PostToolUse.updatedToolOutput`), Codex (`PostToolUse` `decision:"block"`+`reason`), Gemini (`AfterTool` deny+reason, plus `AfterModel` chunk replacement), opencode (`ctx.tool.hook("execute.after")`); Copilot CLI (`postToolUse.modifiedResult`), Amp (`amp.on("tool.result")`), Cline SDK (`afterTool` returns `result`), Qwen Code, Crush (`updated_output`) and Kilo Code are the others. Grok Build exposes only `updated_mcp_tool_output` (MCP-only); Devin Local, Factory Droid, OpenHands, Trae, goose and Auggie can only add context. BTK's exec layer must therefore be an **adapter with two primitives** — rewrite-input and rewrite-output — and a graceful fallback to command-wrapper rewriting where output rewriting is absent.
2. **A request-level seam exists inside some harnesses.** Gemini CLI has `BeforeModel`/`AfterModel`; opencode has `session.hook("context"|"compaction"|"generate"|"title")`, `http.request`/`http.response`, `model.request`, and `experimental.model.resolve`; Cline SDK has `beforeModel`/`afterModel`; Codex's `PreModelRequest`/`PostModelRequest` are diagnostic only. opencode's own docs warn about prompt-cache pitfalls (prefix mismatch, changing `reasoningEffort`, editing earlier messages), which validates BTK's cache-safe-edit rule. For every other harness the proxy is reached by config: Claude `ANTHROPIC_BASE_URL`, Codex `model_providers.*.base_url`, Gemini `GOOGLE_GEMINI_BASE_URL`, opencode `providers.<id>.settings.baseURL`, Grok Build `GROK_MODELS_BASE_URL`/`[model.<id>].base_url`, Cline "OpenAI Compatible" base URL, Copilot CLI `providers.json`, Aider `--openai-api-base`, goose `OPENAI_HOST`/`GOOSE_PROVIDER__HOST`, OpenHands `llm.base_url`, Droid `customModels[].baseUrl`, Zed `openai_compatible.*.api_url`, Continue `models[].apiBase`.
3. **Every harness has a different idea of what a hook is.** Claude Code/Codex/Devin/OpenHands/Crush mirror a Claude-style `PreToolUse`/`PostToolUse` JSON schema; Gemini/Qwen use `BeforeTool`/`AfterTool`; opencode/Kilo/Amp/Cline use TypeScript plugins; Copilot CLI has camelCase events with `modifiedArgs`/`modifiedResult`; Grok Build has **two non-interchangeable surfaces** (Agents Window camelCase `.cursor/hooks.json`; Terminal UI PascalCase `.grok/hooks/*.json`) and the Terminal UI also reads `.claude/settings.json` hooks; Devin Local auto-imports `.claude/settings.json` hooks. Adapters must be declarative, versioned and capability-detected, not hard-coded to a single schema.
4. **Instruction injection has converged on `AGENTS.md`, but per-harness instruction files still matter.** Claude `CLAUDE.md` (+ `AGENTS.md` since v2.1.277, auto memory), Codex `AGENTS.md` (+ memories v1/v2), Gemini `GEMINI.md`, opencode `AGENTS.md` + `instructions`, Grok Build `.cursor/rules/*.mdc`, Devin `.devin/rules`, Cline `.cline/rules`, Copilot `*.instructions.md`, Aider `CONVENTIONS.md`, Kiro `.kiro/steering`. Session-context hooks (`SessionStart additionalContext`, `UserPromptSubmit`, `InstructionsLoaded`) exist in most of them and are the right place for budgeted memory injection.
5. **Transcripts are now a first-class heterogeneous store.** Claude JSONL per project (`~/.claude/projects/<slug>/<session>.jsonl`), Codex rollouts (`$CODEX_HOME/sessions/YYYY/MM/DD/rollout-*.jsonl`), Gemini JSONL (`~/.gemini/tmp/<hash>/chats/`), Cline JSON (`api_conversation_history.json`) and SQLite (`sessions.db`), opencode SQLite (`opencode.db`), goose SQLite (`sessions.db`), Zed SQLite (`threads.db`), Crush SQLite (`.crush/crush.db`), Factory Droid JSONL, Copilot CLI JSONL + SQLite, Aider markdown. A memory layer must ingest both JSONL and SQLite and normalize by message/tool/timestamp.
6. **The landscape is moving fast and renaming itself.** Cursor became **Grok Build** (announced 2026-11-30; `docs.cursor.com` 308 → `docs.grok.com/build`), Windsurf/Cascade became **Devin Desktop / Devin Local** (`docs.windsurf.com` redirects to `docs.devin.ai`), Roo Code was discontinued (successor Kilo Code), goose moved from `block/goose` to `aaif-goose/goose`, Amp moved from `@sourcegraph/amp` to `@ampcode/cli`, Cline "is joining Replit", and opencode V2 broke its plugin/config API (`plugin` → `plugins`, `Plugin.define`, session/tool hooks). Detection must accept both old and new names and both config paths.

## What BTK should exploit, layer by layer

- **exec**: one rewrite hook per harness (command input) + output rewrite where available; fail-open hook contract everywhere (`exit 0` on any error; no output means "run as typed"). For harnesses where only input rewrite exists, the transformed output must come from a BTK-wrapped command (`btk __run ...`) rather than a hook.
- **proxy**: write base URL/token into config (`proxy.endpoint_config`), implement an Anthropic + OpenAI-compatible gateway, and optionally use native request hooks (Gemini `BeforeModel`, opencode `context`/`http.*`, Cline `beforeModel`) when no proxy can be installed. Never edit the cached prefix; use cache-safe boundaries and provider usage fields for `cache_accounting`.
- **memory + context**: capture via transcript ingest and hooks (`PostToolUse`, `SessionStart`/`SessionEnd`), inject via `SessionStart`/`UserPromptSubmit` `additionalContext` and an `AGENTS.md`/rules block, checkpoint via `PreCompact`/`PostCompact` (Claude, Codex, Gemini `PreCompress`, opencode `compaction`, Grok `preCompact`, Devin `PreCompact`, Kiro, Crush, Factory, Qwen, Copilot CLI).
- **adapters + corpus**: `btk init` detects both old and new names, patches configs idempotently with backups, writes the skill/awareness file, registers MCP, and records each capability's evidence in `corpus/capabilities.yaml`; the compatibility matrix is generated from it.

## Deep dives: primary harnesses

## 1. Claude Code (Anthropic)

### Status / activity
- Latest version **2.1.358**, December 24, 2026 (changelog). Docs are Mintlify; append `.md` for markdown. **[H]**
- Source: `https://code.claude.com/docs/en/changelog.md`, `https://code.claude.com/docs/llms.txt`.

### Tool-output interception / transform points
- Hooks are JSON settings; 3-level schema: event -> matcher group -> handler array. Hook locations: `~/.claude/settings.json`, `.claude/settings.json`, `.claude/settings.local.json`, managed policy, plugin `hooks/hooks.json`, skill frontmatter `hooks`, subagent frontmatter `hooks`. **[H]**
- Handler types: `"command"`, `"http"`, `"mcp_tool"`, `"prompt"`, `"agent"`. Command handler fields: `command`, `args` (exec form), `async`, `asyncRewake`, `shell`, `timeout`, `statusMessage`, `once`, `if` (permission-rule syntax), `onFailure` (`"continue"`/`"block"`). **[H]**
- **Output transform (key for BTK):**
  - `PreToolUse`: `hookSpecificOutput.permissionDecision` = `allow|deny|ask|defer`, `permissionDecisionReason`, **`updatedInput`** replaces tool arguments. **[H]**
  - `PostToolUse`: **`hookSpecificOutput.updatedToolOutput` replaces the tool's output before Claude sees it**; `updatedMCPToolOutput` for MCP only. Value must match the tool's output shape (e.g. Bash: `{stdout,stderr,interrupted,isImage}`); for MCP return a string or content-block array. `decision:"block"` + `reason` only adds feedback; it does **not** remove original output. `classifierContext` exists for auto-mode classifier. **[H]**
  - `PostToolUseFailure` also exists (failed tool call).
  - `UserPromptSubmit`: cannot replace prompt, only `additionalContext`.
- Hook stdin JSON common fields: `session_id`, `prompt_id`, `transcript_path`, `cwd`, `scratchpad_dir`, `permission_mode` (`default|plan|acceptEdits|auto|dontAsk|bypassPermissions`), `effort`, `model`, `context_window`, `hook_event_name`, plus `agent_id`/`agent_type` inside subagents. Tool events add `tool_name`, `tool_input`, `tool_use_id`, and PostToolUse adds `tool_response` and `duration_ms`. **[H]**
- Exit codes: 0 success (JSON stdout parsed), 2 blocking error (stderr is reason), other non-blocking error. JSON output fields: `continue`, `stopReason`, `systemMessage`, `terminalSequence`, `decision`/`reason`, `hookSpecificOutput`. **[H]**
- `SessionStart` stdout plain text or `additionalContext` is injected; supports `initialUserMessage`, `sessionTitle`, `watchPaths`, `reloadSkills`. `PreCompact` stdout becomes instructions for the compaction summary. `PreCompact` supports `decision:"block"`. **[H]**
- Skills can define `hooks` in frontmatter (matched, no path restrictions to `.claude/skills`); skill hook `once` field honored only in skill frontmatter. **[H]**
- Agent SDK also exposes typed hooks (`HookCallback`, `HookMatcher`) for the same event names: `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `MessageDisplay`, `Stop`, `StopFailure`, `SubagentStart`, `SubagentStop`, `PreCompact`, `PostCompact`, `PermissionRequest`, `PermissionDenied`, `SessionStart`, `SessionEnd`, `Notification`, `Setup`, `TeammateIdle`, `TaskCreated`, `Elicitation`, `ElicitationResult`, `ConfigChange`, `InstructionsLoaded`, `WorktreeCreate`, `WorktreeRemove`, `CwdChanged`, `FileChanged`, `DirectoryAdded`. **[H]**

### All hook event names (from current docs table)
`SessionStart`, `Setup`, `UserPromptSubmit`, `UserPromptExpansion`, `PreSkillShellCommand`, `PreToolUse`, `PermissionRequest`, `PermissionDenied`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `Notification`, `MessageDisplay`, `SubagentStart`, `SubagentStop`, `TaskCreated`, `TaskCompleted`, `Stop`, `StopFailure`, `Interrupt`, `TeammateIdle`, `InstructionsLoaded`, `ConfigChange`, `CwdChanged`, `DirectoryAdded`, `FileChanged`, `WorktreeCreate`, `WorktreeRemove`, `PreCompact`, `PostCompact`, `PreModelSwitch`, `PostModelSwitch`, `Elicitation`, `ElicitationResult`, `SessionEnd`. **[H]**
- Matchers: tool name (exact, or `|`/`,` list, or regex if other chars), session source for SessionStart (`startup`, `resume`, `clear`, `compact`, `fork`), `manual`/`auto` for PreCompact/PostCompact, file name for FileChanged. **[H]**

### Model-traffic redirect
- Env vars: `ANTHROPIC_BASE_URL` (override API endpoint), `ANTHROPIC_AUTH_TOKEN` (Authorization bearer), `ANTHROPIC_MODEL`. **[H]**
- Settings `env` block (values copied into process env) is documented; `model` setting. `CLAUDE_CODE_ATTRIBUTION_HEADER=0` removes system-prompt attribution block (relevant for proxies/caching). **[H]**
- `ANTHROPIC_BASE_URL` pointing off `api.anthropic.com` disables Remote Control. **[H]**
- Anthropic credentials are scrubbed from hook env in HIPAA configuration. **[H]**

### Memory / instruction injection
- `CLAUDE.md` hierarchy: managed policy (`/etc/claude-code/CLAUDE.md` etc.), user `~/.claude/CLAUDE.md`, project `./CLAUDE.md` or `./.claude/CLAUDE.md`, local `./CLAUDE.local.md`; subdirectory files load on demand. **[H]**
- `@path/to/import` imports in CLAUDE.md, max 4 hops, external imports need approval. **[H]**
- `.claude/rules/*.md` and `~/.claude/rules/*.md` with optional `paths:` frontmatter. **[H]**
- **AGENTS.md supported since v2.1.277**: read if no CLAUDE.md above; or via `@AGENTS.md`; setting "Project instructions" (`claude-md-and-agents-md`, etc.). **[H]**
- Auto memory on by default: `~/.claude/projects/<project>/memory/MEMORY.md` + topic files; `autoMemoryEnabled`, `autoMemoryDirectory`, `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`. **[H]**
- `InstructionsLoaded` hook fires when a CLAUDE.md/rules file loads; `FileChanged` can watch files. **[H]**

### MCP configuration
- Scopes: local/user in `~/.claude.json`; project in `.mcp.json` at repo root (requires approval); plugin `.mcp.json` or inline `mcpServers` in `plugin.json`; `--mcp-config` flag. **[H]**
- Shape: `{"mcpServers": {"name": {"command":"...", "args":[...], "env":{...}}}}` for stdio; remote: `type` `"http"`/`"streamable-http"`/`"sse"`/`"ws"`, `url`, `headers`, `headersHelper`. Agent SDK can add `"type":"sdk"`. **[H]**
- `claude mcp add --transport http|sse|stdio`, `claude mcp add-json`. Env expansion `${VAR}` / `${CLAUDE_PROJECT_DIR}` in `.mcp.json`. **[H]**
- Settings keys: `enabledMcpjsonServers`, `disabledMcpjsonServers`, `enableAllProjectMcpServers`, `allowedHttpHookUrls`, `httpHookAllowedEnvVars`. **[H]**

### Session transcript path + format
- JSONL at `~/.claude/projects/<project>/<session-id>.jsonl` where `<project>` is cwd path with non-alphanumerics replaced by `-`; >200 chars truncated + hash. **[H]**
- Configurable: `CLAUDE_CONFIG_DIR` (moves all config/state), `CLAUDE_CODE_PROJECT_DIR_NAME` (needs `CLAUDE_CONFIG_DIR`), `CLAUDE_CODE_SKIP_PROMPT_HISTORY`, `--no-session-persistence`, retention settings. **[H]**
- Hooks receive `transcript_path`; note it is written asynchronously and may lag. **[H]**
- `/export` renders transcript; `--output-format stream-json` gives live events. **[H]**

### Lifecycle hooks
See 2/2b above. CLI flags: `--settings <file-or-inline-json>` (overrides settings for session, max 2 MiB), `--setting-sources`, `-p` headless, `--resume`, `--fork-session`, `--init`, `--init-only`, `--maintenance`. **[H]**
- Statusline: `"statusLine": {"type":"command","command":"...","padding":2,"refreshInterval":N}` in settings; JSON sent on stdin. **[H]**
- Output style: `"outputStyle"` settings key; files `.claude/output-styles/*.md` with frontmatter `name`, `description`, `keep-coding-instructions`, `force-for-plugin`. **[H]**
- Skills: `.claude/skills/<name>/SKILL.md` and `~/.claude/skills/`; frontmatter includes `name`, `description`, `when_to_use`, `allowed-tools`, `disallowed-tools`, `model`, `hooks`, `paths`, etc. Commands `.claude/commands/*.md`. **[H]**

### Detection signals for `init`
Binary `claude`; dirs `~/.claude/` (or `$CLAUDE_CONFIG_DIR`), `.claude/`, `.mcp.json`, `~/.claude.json`; env `CLAUDECODE=1` inside spawned subprocesses, `CLAUDE_CODE_CHILD_SESSION=1`, `CLAUDE_CONFIG_DIR`, `CLAUDE_PROJECT_DIR` env for hooks. **[H]**

### Confidence / sources
All High. Sources read:
- https://code.claude.com/docs/en/hooks.md (and `.html`)
- https://code.claude.com/docs/en/settings.md
- https://code.claude.com/docs/en/settings-reference.md
- https://code.claude.com/docs/en/memory.md
- https://code.claude.com/docs/en/mcp.md
- https://code.claude.com/docs/en/sessions.md
- https://code.claude.com/docs/en/cli-reference.md
- https://code.claude.com/docs/en/skills.md
- https://code.claude.com/docs/en/statusline.md
- https://code.claude.com/docs/en/output-styles.md
- https://code.claude.com/docs/en/claude-directory.md
- https://code.claude.com/docs/en/env-vars.md
- https://code.claude.com/docs/en/changelog.md
- https://code.claude.com/docs/en/agent-sdk/hooks.md

---

## 2. OpenAI Codex CLI

### Status / activity
- Latest release **rust-v0.180.0** (2026-12-23, GitHub API). Docs moved to `learn.chatgpt.com/docs/...` (markdown). **[H]**
- Sources: `api.github.com/repos/openai/codex/releases/latest`, `https://learn.chatgpt.com/docs/hooks.md`, `.../config-file/config-reference.md`.

### Tool-output interception / transform points
- Hooks are now a first-class framework, enabled by default; disable with `[features] hooks = false` (`codex_hooks` deprecated alias). **[H]**
- Where: `$CODEX_HOME/hooks.json` (default `~/.codex/hooks.json`), `.codex/hooks.json` in trusted project layers, system `/etc/codex/hooks.json`, plugins `hooks/hooks.json`, or inline `[hooks]` in `config.toml`. Project layers walked root->cwd. Non-managed hooks require **review and trust** via `/hooks`; bypass flag `--dangerously-bypass-hook-trust`. **[H]**
- Config shape: same 3-level event -> matcher group -> handlers. Handler types `"command"` and `"mcp_tool"` (`prompt`/`agent` parsed but skipped). Fields: `command`, `commandWindows`/`command_windows`, `timeout`, `statusMessage`, `additionalContextLimit`, `async`; `mcp_tool` adds `server`, `tool`, `input`, timeout. **[H]**
- **Hook events:** `PreToolUse`, `PermissionRequest`, `PostToolUse`, `PreCompact`, `PostCompact`, `UserPromptSubmit`, `SubagentStop`, `Stop`, `PreModelRequest`, `PostModelRequest`, `Interrupt`, `SessionStart`, `SubagentStart`, `SessionEnd`. **[H]**
- Common stdin fields: `session_id`, `transcript_path`, `cwd`, `hook_event_name`, `model`, plus `turn_id` on turn hooks, and `permission_mode` (`default|acceptEdits|plan|dontAsk|bypassPermissions`) on several. Tool hooks add `tool_name`, `tool_use_id`, `tool_input`, `tool_response`. `apply_patch` is canonical for edits (matcher aliases `apply_patch`, `Edit`, `Write`). **[H]**
- **Output transform (key for BTK):**
  - `PreToolUse`: returns `updatedInput` to rewrite tool input; can block. **[H]**
  - `PostToolUse`: JSON `decision: "block"` + `reason` **replaces the tool result with that feedback** and continues the model from there; exit 2 + stderr does the same. `continue:false` stops normal processing and replaces the result with feedback. `updatedMCPToolOutput` and `suppressOutput` are parsed but **not supported yet** (fail the hook run). Plain stdout ignored. **[H]**
  - `PreModelRequest`/`PostModelRequest` are diagnostic only (cannot change context or block). PostModelRequest gets `status`, `error`, `token_usage`. **[H]**
- Overflow handling: model-visible hook output capped ~2,500 tokens ("spilling" to `<temp_dir>/hook_outputs/<session_id>/<uuid>.txt`), configurable with `additionalContextLimit`. **[H]**

### Model-traffic redirect
- `config.toml` key **`openai_base_url`** overrides built-in `openai` provider base URL. **[H]**
- Custom providers: `model_provider` selects id; `[model_providers.<id>]` with `name`, `base_url`, `env_key`, `env_key_instructions`, `wire_api = "responses"` (only supported value), `query_params`, `http_headers`, `env_http_headers`, `request_max_retries`, `stream_max_retries`, `supports_websockets`, `requires_openai_auth`, gateway oauth sub-tables. Built-in ids `openai`, `ollama`, `lmstudio` cannot be overridden. **[H]**
- Config precedence: CLI flags/`--config` > `.codex/config.toml` > profile file (`~/.codex/<profile>.config.toml`) > `~/.codex/config.toml` > cloud > `/etc/codex/config.toml`. Project configs ignore `openai_base_url`, `model_provider`, `model_providers`, `notify`, `profile`, etc. (warn). **[H]**
- Relevant keys: `model`, `model_reasoning_effort`, `approval_policy` (`on-request|never|granular`, `untrusted` unsupported), `sandbox_mode`, `model_context_window`, `model_auto_compact_token_limit`, `model_instructions_file`, `notify = [cmd]` (JSON payload), `history.persistence = "none"`, `history.max_bytes`, `project_doc_max_bytes`, `project_doc_fallback_filenames`. **[H]**
- Env: `CODEX_HOME`, `CODEX_SQLITE_HOME`, `CODEX_API_KEY`, `CODEX_ACCESS_TOKEN`, `CODEX_CA_CERTIFICATE`. No fixed OpenAI API base env var — provider key env is named by `env_key`. **[H]**

### Memory / instruction injection
- `AGENTS.md` chain: global `$CODEX_HOME/AGENTS.override.md` else `AGENTS.md`; then project root -> cwd, checking `AGENTS.override.md`, `AGENTS.md`, fallback names; concatenated root->cwd, stops at `project_doc_max_bytes` (32 KiB default). **[H]**
- Skills: `.codex/skills/**/SKILL.md` and `~/.codex/skills/**/SKILL.md` (confirmed via Devin import doc and Codex skills docs). **[H]**
- `.codex/` project layer also has `config.toml`, `hooks.json`, rules. **[H]**

### MCP configuration
- `config.toml`: `[mcp_servers.<id>]` with `command`, `args`, `env`, `env_vars`, `cwd`, `url`, `auth`, `oauth.client_id/client_secret`, `enabled`, `required`. **[H]**
- CLI `codex mcp add` etc. (CLI docs). Project MCP servers only load for trusted projects. **[H]**

### Session transcript path + format
- Rollout JSONL under `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<timestamp>-<session-id>.jsonl`; constants `SESSIONS_SUBDIR = "sessions"`, `ARCHIVED_SESSIONS_SUBDIR = "archived_sessions"` and date dirs derived from filename (verified in `codex-rs/rollout/src/lib.rs`, `list.rs`, `rollout_file_name.rs`). **[H]**
- Also `$CODEX_HOME/history.jsonl` (history persistence; `[history] persistence = "none"` disables). `codex exec --ephemeral` skips session rollouts. **[H]**
- Hooks get `transcript_path` (docs warn format not stable). **[H]**

### Lifecycle hooks
Full names in section 2. Non-interactive: `codex exec`, `--json` (JSONL events `thread.started`, `turn.started|completed|failed`, `item.*`, `error`), `-o/--output-last-message`, `--output-schema`, `--sandbox`, `--ephemeral`, `--trust`, `--ignore-user-config`, `--ignore-rules`. **[H]**

### Detection signals
Binary `codex`; dir `~/.codex` or `$CODEX_HOME` with `config.toml`; project `.codex/`; env `CODEX_HOME`; standalone installer (`CODEX_INSTALL_DIR`, `CODEX_NON_INTERACTIVE`). **[H]**

### Confidence / sources
High. Sources:
- https://api.github.com/repos/openai/codex/releases/latest
- https://learn.chatgpt.com/docs/hooks.md
- https://learn.chatgpt.com/docs/config-file/config-reference.md
- https://learn.chatgpt.com/docs/config-file/config-basic.md
- https://learn.chatgpt.com/docs/config-file/config-advanced.md
- https://learn.chatgpt.com/docs/config-file/environment-variables.md
- https://learn.chatgpt.com/docs/agent-configuration/agents-md.md
- https://learn.chatgpt.com/docs/non-interactive-mode.md
- https://learn.chatgpt.com/docs/extend/mcp.md
- raw.githubusercontent.com/openai/codex/main/codex-rs/rollout/src/{lib.rs,list.rs,rollout_file_name.rs}

---

## 3. Gemini CLI (google-gemini/gemini-cli)

### Status / activity
- Latest **v0.74.1** (2026-12-17). Docs in repo `docs/`. Hooks are documented and stable; `hooksConfig.enabled` canonical toggle. **[H]**

### Tool-output interception / transform points
- Hooks configured in `settings.json` under `"hooks"`. Event -> array of definitions: `matcher` (regex/exact), `sequential`, `hooks: [{type:"command", command, name, timeout(ms, default 60000), description}]`. Only `"command"` type currently. **[H]**
- **Hook events:** `BeforeTool`, `AfterTool`, `BeforeAgent`, `AfterAgent`, `BeforeModel`, `BeforeToolSelection`, `AfterModel`, `SessionStart`, `SessionEnd`, `Notification`, `PreCompress`. **[H]**
- Common stdin: `session_id`, `transcript_path`, `cwd`, `hook_event_name`, `timestamp`. Exit 0 JSON stdout; exit 2 "system block" (stderr reason); other = warning. **[H]**
- **Output transform (key for BTK):**
  - `BeforeTool`: `hookSpecificOutput.tool_input` merges/overrides args; `decision:"deny"`; exit 2 blocks.
  - **`AfterTool`: `decision:"deny"` + `reason` REPLACES the tool result sent to the model**; `hookSpecificOutput.additionalContext` appends; `tailToolCallRequest` replaces original response with another tool result. Exit 2 hides/replaces result with stderr.
  - `BeforeAgent`: `additionalContext` appended to prompt; deny discards turn.
  - `AfterAgent`: deny + reason forces retry; `clearContext`.
  - **`BeforeModel`: sees `llm_request` (model/messages/config) and can override it (`hookSpecificOutput.llm_request`) or return synthetic `llm_response` (skips model call).**
  - **`AfterModel`: fires for every response chunk; `hookSpecificOutput.llm_response` replaces the chunk (real-time redaction).**
  - `BeforeToolSelection`: `toolConfig.mode` (`AUTO|ANY|NONE`) and `allowedFunctionNames`.
  - `SessionStart`: `additionalContext` injected (interactive first turn; headless prepended to prompt); `source` = `startup|resume|clear`; no compact source. `PreCompress`: advisory/async, cannot block or inject.
- Config keys: `hooksConfig.enabled` (bool), `hooksConfig.disabled` (array), `hooksConfig.notifications`. Project hooks are fingerprinted; changed hook treated as untrusted until approved. **[H]**

### Model-traffic redirect
- `GOOGLE_GEMINI_BASE_URL` overrides Gemini API base URL (must be HTTPS unless localhost). `GOOGLE_VERTEX_BASE_URL` for Vertex. **[H]**
- `GEMINI_API_KEY`, `GEMINI_MODEL`, `GOOGLE_API_KEY`, `GOOGLE_CLOUD_PROJECT`, `GOOGLE_GENAI_API_VERSION`, `.env` loading. **[H]**
- Settings string values support `$VAR`, `${VAR}`, `${VAR:-default}`. **[H]**
- `GEMINI_SYSTEM_MD` replaces the built-in system prompt. **[H]**

### Memory / instruction injection
- `GEMINI.md` hierarchy: `~/.gemini/GEMINI.md`, workspace + parents, JIT in subdirectories; `@file.md` imports; `/memory show|reload`. **[H]**
- `context.fileName` setting (string or string[]) renames context files; related `/memory reload` behavior key. **[H]**
- Auto memory: `experimental.autoMemory` writes `.patch` files under `<projectMemoryDir>/.inbox/<kind>/`. **[H]**

### MCP configuration
- `settings.json` key `mcpServers.<SERVER_NAME>`: `command`, `args`, `env`, `cwd`, `url` (SSE), `httpUrl` (streamable HTTP), `headers`, `timeout`, `trust`, `description`, `includeTools`, `excludeTools`. Tool FQN `mcp_<server>_<tool>` (avoid `_` in server alias). **[H]**
- Also `gemini mcp add` via CLI. Settings files: `~/.gemini/settings.json`, `.gemini/settings.json`, `/etc/gemini-cli/settings.json` (+ system defaults). Env overrides via `$VAR`. **[H]**

### Session transcript path + format
- `~/.gemini/tmp/<project_hash>/chats/` per docs; source shows files **`session-<timestamp>-<shortId>.jsonl`** (`SESSION_FILE_PREFIX = "session-"`; legacy `.json` normalized to `.jsonl`). Project hash based on project root. **[H]**
- Checkpointing: shadow git repo `~/.gemini/history/<project_hash>`, conversation/tool-call JSON under `~/.gemini/tmp/<project_hash>/checkpoints`; enabled with `general.checkpointing.enabled = true`; `/restore`. **[H]**

### Lifecycle hooks
Event names above. Extensions: `<home>/.gemini/extensions`, each `gemini-extension.json` with `mcpServers`, `contextFileName`, settings; extension hooks not defined in manifest (hooks loaded via settings). Custom commands: `~/.gemini/commands/*.toml` and `.gemini/commands/*.toml` (namespaced subdirs). Headless `-p`, `--output-format` (json/stream-json). **[H]**
- Skills docs exist (`docs/cli/skills.md`), plus `.gemini/` path. **[H]**

### Detection signals
Binary `gemini`; dirs `~/.gemini` (or `$GEMINI_CLI_HOME/.gemini`), `.gemini/`; `.env`; env `GEMINI_API_KEY`, `GEMINI_MODEL`, `GEMINI_CLI_HOME`, `GEMINI_CLI_TRUST_WORKSPACE`, trust files `trustedFolders.json`. **[H]**

### Confidence / sources
High. Sources:
- https://api.github.com/repos/google-gemini/gemini-cli/releases/latest
- https://raw.githubusercontent.com/google-gemini/gemini-cli/main/docs/hooks/reference.md
- .../docs/hooks/index.md, .../docs/hooks/writing-hooks.md
- .../docs/reference/configuration.md
- .../docs/cli/settings.md
- .../docs/cli/gemini-md.md
- .../docs/tools/mcp-server.md
- .../docs/cli/session-management.md
- .../docs/cli/checkpointing.md
- .../docs/cli/custom-commands.md
- .../docs/extensions/reference.md
- .../docs/cli/headless.md
- .../packages/core/src/services/chatRecordingService.ts, chatRecordingTypes.ts

---

## 4. opencode (anomalyco/opencode, formerly sst/opencode)

### Status / activity
- Latest **v2.7.0** (2026-12-29). V2 is a major rewrite: new plugin API (`@opencode/plugin`, `Plugin.define`), config key `plugins` (plural; V1 `plugin` migrated), MCP `mcp.servers`, providers `providers`. **[H]**
- Docs at https://opencode.ai/docs (markdown by appending `.md`).

### Tool-output interception / transform points
- **Plugin system (server part, TypeScript/JS)**:
  - Package/local plugin loaded via `plugins` array in `opencode.json(c)` or auto-discovered from `.opencode/plugins/*.{ts,js}` and `~/.config/opencode/plugins/`. Local plugin = directory exporting `Plugin.define({id, async setup(ctx)})`; parts `server`, `tui`, `gui-experimental`, `rpc`. **[H]**
  - Hooks registered on domains, e.g. `await ctx.session.hook("context", cb)`, `await ctx.tool.hook("execute.before", cb)`, `await ctx.shell.hook("create.before", cb)`. Multiple plugins run in registration order. **[H]**
  - **Tool interception:** `ctx.tool.hook("execute.before", event)` inspects/replaces input; **`ctx.tool.hook("execute.after", event)` can set `event.result` on completed status** (inspect failures). **[H]**
  - **Prompt / model request hooks (very powerful):**
    - `ctx.session.hook("prompt", event)` — mutates prompt text/files/agents/skills/metadata/delivery before admission.
    - `ctx.session.hook("context" | "compaction" | "generate" | "title", event)` — modify assembled `system`, `messages`, `tools`, `options` just before dispatch; `compaction` can set `event.result`; `title` can set `result`.
    - `ctx.session.hook("experimental.model.resolve", event)` — switch model within provider.
    - `ctx.session.hook("model.request", event)` — headers etc. scoped by `providerID`.
    - `ctx.session.hook("http.request" | "http.response", event)` — modify native provider request/response bodies (one-shot streams; `event.kind` = `primary|compaction|title|generate`).
    - `ctx.session.hook("experimental.ws.handshake" | "experimental.ws.send" | "experimental.ws.receive", ...)`.
    - `ctx.session.hook("retry", event)` — override retry decision.
    - `ctx.session.hook("fork", ...)`.
    - Also permission and push hooks (sections `Permissions`, `Push (experimental)`).
  - `ctx.shell.hook("create.before", event)` — modify shell command/cwd/timeout/env. **[H]**
  - Providers/models can be injected through transforms: `ctx.provider.transform(...)` with `settings: { baseURL }`; `ctx.model.transform(...)`. **[H]**

### Model-traffic redirect
- `opencode.json(c)` `providers.<id>.settings.baseURL` and `apiKey`; custom provider `package` defaults to `@opencode/ai/providers/openai-compatible`; `settings.encoding`, timeouts, headers, variants. Environment substitution `{env:VAR}`, `{file:path}`. **[H]**
- `model` top-level key; model variants under `providers.<id>.models.<name>`. `OPENCODE_DB` overrides DB path. **No single global base-URL env var documented** — use provider `settings.baseURL` or hook `http.request`. **[H]**
- Warmth/cache config keys: `warming` (prompt, interval, duration), `compaction`, `settings.cache.ttl`/`warming`. **[H]**

### Memory / instruction injection
- `AGENTS.md` discovery: global `~/.config/opencode/AGENTS.md`, then workspace -> home (or project root); nested files loaded lazily. `CLAUDE.md` fallback in any directory without AGENTS.md (and `~/.claude/CLAUDE.md`); disable via `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT=1` / `OPENCODE_DISABLE_CLAUDE_CODE=1`. **[H]**
- `instructions: ["CONTRIBUTING.md", "docs/*.md", "https://..."]` config array; `skills` paths; skills at `.opencode/skills/`, `~/.config/opencode/skills`. **[H]**
- `OPENCODE_DISABLE_PROJECT_CONFIG=1` skips project AGENTS discovery. **[H]**

### MCP configuration
- V2 config shape: `{"mcp": {"servers": {"my-server": {"type":"local","command":["npx","-y","..."],"disabled":true}}}}`. Remote servers have `url`, etc. (see docs). `opencode mcp add <name> --url ... [--global]`. V1 placed names directly under `mcp` — V2 uses `mcp.servers`. **[H]**

### Session transcript path + format
- V2 stores sessions in SQLite: default **`~/.local/share/opencode/opencode.db`**, overridable by `OPENCODE_DB`; `opencode debug paths db` prints it; data/logs under `~/.local/share/opencode/`. Shared service file `~/.local/state/opencode/service.json`. **[H]**
- V1 JSON storage under `~/.local/share/opencode/storage/` is superseded by V2 DB (V2 migration docs). Exact V2 SQLite table schema not documented publicly. **[H for path, U for schema]**

### Lifecycle hooks
Config locations/precedence: `~/.config/opencode/opencode.json(c)`, project `opencode.json(c)` and `.opencode/opencode.json(c)` (`.opencode` overrides direct), `/etc/opencode/opencode.json` highest; managed policies. `plugin add/list/check/update/remove` CLI. Non-interactive `opencode run "..."`; shared background server (`--standalone`, `--server`, `opencode service`). **[H]**

### Detection signals
Binary `opencode`; dirs `~/.config/opencode`, `.opencode`, `opencode.json(c)`; DB `~/.local/share/opencode/opencode.db`; env `OPENCODE_DB`, `OPENCODE_DISABLE_PROJECT_CONFIG`, `OPENCODE_DISABLE_CLAUDE_CODE*`. **[H]**

### Confidence / sources
High for names/shapes; session table schema U. Sources:
- https://api.github.com/repos/anomalyco/opencode/releases/latest
- https://opencode.ai/docs/config.md
- https://opencode.ai/docs/plugins.md
- https://opencode.ai/docs/build/plugins.md
- https://opencode.ai/docs/build/plugins/server.md
- https://opencode.ai/docs/providers.md
- https://opencode.ai/docs/instructions.md
- https://opencode.ai/docs/mcp-servers.md
- https://opencode.ai/docs/troubleshooting.md
- https://opencode.ai/docs/cli.md
- https://opencode.ai/docs/migrate-v1.md

---

## 5. Cursor (now documented as "Grok Build" / SpaceXSI)

### Status / activity
- `cursor.com/docs/*` 308-redirects to `docs.grok.com/build/*`; product docs call the app "Grok Build", desktop/editor "Agents Window", new terminal CLI `grok`, legacy CLI `cursor-agent`. Docs current as of 2027-01-01. Legacy Cursor CLI release/version not checked (no cursor.com releases page reached). **[H]**

### Tool-output interception / transform points
- **Two separate hook surfaces (docs explicitly warn they are not interchangeable):**
  - **Agents Window (editor/desktop):** one `hooks.json` at `.cursor/hooks.json` or `~/.cursor/hooks.json` (also enterprise `/Library/Application Support/Cursor/hooks.json`, `/etc/cursor/hooks.json`, `C:\ProgramData\Cursor\hooks.json`, team cloud hooks). `"version": 1`. camelCase events: `sessionStart`, `sessionEnd`, `preToolUse`, `postToolUse`, `postToolUseFailure`, `subagentStart`, `subagentStop`, `beforeShellExecution`, `afterShellExecution`, `beforeMCPExecution`, `afterMCPExecution`, `beforeReadFile`, `afterFileEdit`, `beforeSubmitPrompt`, `preCompact`, `stop`, `afterAgentResponse`, `afterAgentThought`, plus Tab hooks `beforeTabFileRead`, `afterTabFileEdit` and `workspaceOpen`. **[H]**
  - **Terminal UI (`grok`):** many files `~/.grok/hooks/*.json` and `<project>/.grok/hooks/*.json`; PascalCase events `SessionStart`, `SessionEnd`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PermissionDenied`, `Stop`, `StopFailure`, `Notification`, `SubagentStart`, `SubagentStop`, `PreCompact`, `PostCompact`; types `"command"` or `"http"` (url). Also reads `.claude/settings.json` hooks and `.cursor/hooks.json` camelCase. **[H]**
- Hook definition fields: `command` (shell string/abs/relative path), `type` (`"command"`/`"prompt"`), `timeout` (seconds), `loop_limit`, `failClosed`, `matcher` (regex). Priority Enterprise > Team > Project > User; responses merge (deny > ask > allow; user/agent messages concatenated). **[H]**
- Common input fields: `conversation_id`, `generation_id`, `model`, `model_id`(opt), `model_params`, `hook_event_name`, `cursor_version`, `workspace_roots`, `user_email`, `transcript_path`. preToolUse adds `tool_name`, `tool_input`, `tool_use_id`, `cwd`, `agent_message`. **[H]**
- **Output:**
  - `preToolUse`: `permission` `allow|deny`, `user_message`, `agent_message`, **`updated_input`** (modified tool input). **[H]**
  - **`postToolUse`: `updated_mcp_tool_output` (MCP tools ONLY)** replaces model-visible tool output; `additional_context`. Input `tool_output` is JSON-stringified. Docs note in cloud agents `updated_mcp_tool_output` is ignored and `tool_output` is redacted for HTTP MCP servers. **No built-in-shell output rewrite field found.** **[H]**
  - `postToolUseFailure`: `additional_context`.
  - Note: Agents Window malformed responses fail closed for permission hooks. **[H]**
- Terminal UI: `PreToolUse` allows through stdout `{"decision":"deny","reason":"..."}`; exit 0 allow, exit 2 deny; other failures fail-open unless `failClosed:true`. `UserPromptSubmit` blocks with exit 2 or `{"decision":"block"}`. `.cursor/hooks.json` also read by Terminal UI follows these rules. **[H]**

### Model-traffic redirect
- Terminal UI (`grok`) settings `~/.grok/config.toml` (or `$GROK_HOME/config.toml`): custom/BYOK models `[model.<id>]` with `model`, **`base_url`**, `api_key`, `env_key` (preferred), `api_backend` (`chat_completions|responses|messages`), `context_window`, `extra_headers`, `stream_tool_calls`, `max_retries`, etc. `[models] default`, `extra_headers`, `allowed_models`. **[H]**
- Env: **`GROK_MODELS_BASE_URL`** (custom inference base; model list `{base}/models`), `GROK_MODELS_LIST_URL`, `GROK_XAI_API_BASE_URL` (default `https://api.x.ai/v1` for API-key auth), `XAI_API_KEY`. **[H]**
- Legacy `cursor-agent` reads `~/.cursor/*` per docs table; model override not documented on fetched pages. **[M]**

### Memory / instruction injection
- Agents Window: `.cursor/rules/*.mdc` (frontmatter `description`, `globs`, `alwaysApply`) — plain `.md` in `.cursor/rules` is ignored there; `AGENTS.md` supported. Terminal UI reads `*.md` under `.grok/rules/` plus `.cursor/rules/*.md` and `.claude/rules/*.md` for compatibility, and `.mdc` rules except subfolders. **[H]**
- Skills: `.agents/skills/`, `.cursor/skills/`, `~/.agents/skills/`, `~/.cursor/skills/`; plus `.claude/skills`, `.codex/skills`, `~/.claude/skills`, `~/.codex/skills` compatibility. Skill = folder with `SKILL.md`. **[H]**
- `GROK_CURSOR_*_ENABLED` and `GROK_CLAUDE_*_ENABLED` env vars toggle scanning of `.cursor/` and Claude dirs (`SKILLS`, `RULES`, `AGENTS`, `MCPS`, `HOOKS`). `[compat.cursor]` / `[compat.claude]` in `config.toml`. **[H]**

### MCP configuration
- Agents Window/editor: `.cursor/mcp.json` (project), `~/.cursor/mcp.json` (user). Shape `{"mcpServers": {"name": {"command","args","env","envFile"}}}` stdio, or `url` (+`headers`,`auth`) remote; variables `${env:NAME}`, `${workspaceFolder}`. `vscode.cursor.mcp.registerServer()` extension API exists. **[H]**
- Terminal UI: `[mcp_servers.<name>]` in `config.toml`, `grok mcp add`, plus compatibility with `.cursor/mcp.json`. **[H]**
- Cloud agents do not read `~/.cursor/mcp.json`. **[H]**

### Session transcript path + format
- `GROK_HOME` (default `~/.grok`) is documented as "Home for config, auth, sessions, skills, plugins, and logs". Hook input includes `transcript_path`. **Exact on-disk session filenames/format not documented — UNVERIFIED.** Legacy Cursor composer/state.vscdb path also not found on current docs — **UNVERIFIED**. **[H for GROK_HOME, U for layout]**
- CLI: `grok sessions list|search|delete`, `grok export <id>` (Markdown), `grok import` (sessions from Claude Code), resume flags `-r/--resume`, `-c/--continue`, `--fork-session`, `-s/--session-id`. **[H]**

### Lifecycle hooks
Full names in section 2. Legacy CLI `cursor-agent` and new CLI `grok` both present; `grok agent stdio` runs ACP. `--rules <TEXT>` appends system prompt; `--system-prompt-override`. `grok inspect --json` shows discovered config (rules/skills/plugins/hooks/MCP). **[H]**

### Detection signals
New: binary `grok`, `~/.grok/`, `.grok/config.toml`, `.grok/hooks/`, env `GROK_HOME`. Legacy: binary `cursor-agent`, `~/.cursor/`, `.cursor/mcp.json|hooks.json|rules|skills`, `.cursor/rules/*.mdc`. Both may coexist. **[H]**

### Confidence / sources
High for current Grok Build docs; U for legacy Cursor storage/legacy CLI details. Sources:
- https://cursor.com/docs/agent/hooks (redirects to https://docs.grok.com/build/agents-window/hooks.md)
- https://docs.grok.com/build/features/hooks.md
- https://docs.grok.com/build/agents-window/rules.md
- https://docs.grok.com/build/agents-window/mcp.md
- https://docs.grok.com/build/agents-window/skills.md
- https://docs.grok.com/build/agents-window/customize-cursor.md
- https://docs.grok.com/build/cli/reference.md
- https://docs.grok.com/build/settings/reference.md
- https://docs.grok.com/build/features/sessions.md
- https://docs.grok.com/build/agents-window/reference/third-party-hooks.md

---

## 6. Windsurf / Cascade (Cognition → "Devin Desktop / Devin Local")

### Status / activity
- `docs.windsurf.com` redirects to `docs.devin.ai/desktop/*`; old Cascade pages 308 to `desktop/devin-local/customizations`. "Devin Local" in Devin Desktop shares the Devin CLI harness and uses the Devin CLI formats. Legacy Windsurf `.windsurf/*` and `~/.codeium/windsurf/*` files are still imported. Latest version not found in docs (no release channel checked) — version **[U]**. **[H for redirect/rename]**

### Tool-output interception / transform points
- Hooks: `.devin/hooks.v1.json` (project) or `"hooks"` key in `~/.config/devin/config.json` (Windows `%APPDATA%\devin\config.json`). Also `.devin/config.json` / `.devin/config.local.json`, and it auto-imports `.claude/settings.json` hooks. **[H]**
- Events: `PreToolUse`, `PostToolUse`, `PermissionRequest`, `UserPromptSubmit`, `Stop`, `PreCompact`, `PostCompaction`, `SessionStart`, `SessionTitle`, `SessionEnd`. **[H]**
- Hook format: event -> array of `{matcher, hooks:[{type:"command"|"prompt", command|prompt, timeout}]}`; `matcher` regex on `tool_name`. Stdin JSON includes `hook_event_name`, `tool_name`, `tool_input`, `session_id`, `prompt_id`; env `DEVIN_PROJECT_DIR`. **[H]**
- **Output:** top-level `decision:"block"` + `reason`; `hookSpecificOutput.additionalContext`; `PreToolUse` may return **`hookSpecificOutput.updatedInput`** (merged into args). Exit 2 blocks. `PostToolUse` stdin has `tool_response` `{success, output, error}`; **no documented field to replace tool output — UNVERIFIED/absent.** **[H]**
- Hooks don't load in Restricted Mode. **[H]**

### Model-traffic redirect
- No public custom base URL documented for Devin Local / Cascade model providers; models come from the product's model list and team settings. **UNVERIFIED** if there is a hidden/provider override. Devin CLI `--model` chooses model, config `agent.model`; custom provider/base URL not found in fetched docs. **[U]**

### Memory / instruction injection
- `AGENTS.md`, `AGENTS.local.md`, `AGENT.md` at workspace root and intermediate dirs (always-on); `.devin/rules/*.md` with `trigger`: `always_on|glob|model_decision|manual` + `globs`; `.devin/global_rules.md`; user `~/.devin/rules/*.md`, `~/.devin/global_rules.md`. **[H]**
- Legacy imported: `.windsurf/rules/*.md`, `.windsurf/global_rules.md`, `.windsurfrules`; `.devin/global_rules.md` wins if both. **[H]**
- Skills: `.devin/skills/<name>/SKILL.md` (also `.agents/skills/` and legacy `.windsurf/skills/`), global `~/.config/devin/skills/`, `~/.agents/skills/`. **[H]**

### MCP configuration
- Project `.devin/mcp_config.json`, local `.devin/mcp_config.local.json`, user `~/.config/devin/mcp_config.json`; `stdio`, Streamable HTTP, SSE + OAuth. **[H]**
- Legacy Windsurf MCP path (verified via Devin config-import doc): `~/.codeium/<channel>/mcp_config.json` where channel is `windsurf`, `windsurf-next`, `windsurf-insiders`. **[H]**

### Session transcript path + format
- Not documented on the fetched pages. Devin Desktop has "shared transcripts" and agent sessions; local on-disk path/format **UNVERIFIED**. Legacy Windsurf transcript storage **UNVERIFIED**. **[U]**

### Lifecycle hooks
Full event names above. Devin CLI reference has `devin` subcommands; Windsurf legacy workflows `.windsurf/workflows/` and `~/.codeium/<channel>/global_workflows/` exist (imported doc says they are NOT imported as skills). Legacy Windsurf settings `.windsurf/`, `~/.codeium/windsurf/` still read. **[H for paths, U for CLI flags not read]**

### Detection signals
Binary `devin` (Devin CLI); dirs `~/.config/devin/`, `.devin/`, `~/.devin/`; legacy `~/.codeium/windsurf/`, `.windsurf/`, `.windsurfrules`, `~/.codeium/<channel>/mcp_config.json`; env `DEVIN_PROJECT_DIR`. **[H]**

### Confidence / sources
High for Devin Local docs and legacy path imports; U for model override and transcripts. Sources:
- https://docs.windsurf.com/llms.txt (redirects to docs.devin.ai)
- https://docs.devin.ai/desktop/devin-local/customizations.md
- https://docs.devin.ai/cli/extensibility/hooks/overview.md
- https://docs.devin.ai/cli/extensibility/hooks/lifecycle-hooks.md
- https://docs.devin.ai/cli/reference/configuration/read-config-from.md
- https://docs.devin.ai/cli/models.md

---

## 7. Cline (VS Code extension + CLI/SDK)

### Status / activity
- Latest **v4.1.30** (2026-12-16). Cline now spans VS Code/Desktop/CLI/SDK and is "joining Replit" (docs banner). Hooks exist in **two layers**: file hooks (scripts) and SDK runtime plugin hooks (TS). **[H]**

### Tool-output interception / transform points
- **File hooks (scripts):**
  - Locations: `.clinerules/hooks/`, `.cline/hooks/` (workspace), `~/.cline/hooks/`, `~/Documents/Cline/Hooks/` (global), `$CLINE_HOOKS_DIR`. VS Code setting "Enable Hooks". Files have no extension, need shebang + `chmod +x` (Windows unsupported per README). **[H]**
  - Hook script names/events: `TaskStart`, `TaskResume`, `TaskCancel`, `TaskComplete`, `TaskError`, `SessionShutdown`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `PreCompact` (SDK example table maps these to events `agent_start`, `agent_resume`, `agent_abort`, `agent_end`, `agent_error`, `tool_call`, `tool_result`, `prompt_submit`, `pre_compact`, `session_shutdown`). **[H]**
  - Stdin JSON: `clineVersion`, `hookName`, `timestamp`, `taskId`, `workspaceRoots`, `userId` plus event object (`preToolUse: {toolName, parameters}`, `postToolUse: {toolName, parameters, result, success, executionTimeMs}`, etc.). **[H]**
  - Stdout JSON: `{"cancel": bool, "contextModification": string, "errorMessage": string}`. **No field to rewrite the tool result** (context only). Timeout 30s VS Code (`HOOK_EXECUTION_TIMEOUT_MS`), up to 120s CLI/SDK; context capped 50KB. **[H]**
- **Runtime plugin hooks (TS, `@cline/sdk`):**
  - `AgentPlugin` with `hooks` object: `beforeRun`, `afterRun`, `beforeModel`, `afterModel`, `beforeTool`, `afterTool`, `onEvent`. **[H]**
  - Capabilities: `beforeRun` `stop`/`reason`/`appendContext`; `beforeModel` can replace `messages`, `tools`, `options` or stop; `afterModel` stop; `beforeTool` `skip`, `reason`, replace `input`, `policy`, `appendContext`, `stop`; **`afterTool` can return `result` to replace the result**, `appendContext`, `stop`; `onEvent`. Hook timeout 3s; `hookErrorMode` `"ignore"` default / `"throw"`. **[H]**
  - Plugins loaded via `config.extensions` / `pluginPaths` in `ClineCore.start`, or installed with `cline plugin install` (file URL, npm, git, local path). **[H]**

### Model-traffic redirect
- UI provider "OpenAI Compatible" with **Base URL**, API Key, Model ID (plus Azure Identity). Settings surface also exposes other providers. **[H]**
- SDK: `new Agent({providerId: "openai-compatible", modelId, apiKey, baseUrl})`; provider config supports `apiKey`, `baseUrl`, `headers`; gateway in `@cline/llms`. **[H]**
- Stored provider settings `~/.cline/data/settings/providers.json`; env `CLINE_DIR`, `CLINE_DATA_DIR`. **[H]**

### Memory / instruction injection
- Rules: `.clinerules/`, `.cline/rules/` (workspace); `~/Documents/Cline/Rules`, `~/.cline/rules`, `~/Cline/Rules` (global); `AGENTS.md` at project root and `~/.agents/AGENTS.md`. Conditional rules via YAML frontmatter (`paths` triggers). **[H]**
- Skills: `.cline/skills/`, `.clinerules/skills/`, `.agents/skills/`, `~/.cline/skills/`, `~/.agents/skills/`. **[H]**
- Workflows: `.cline/workflows/`, `.clinerules/workflows/`, `~/.cline/workflows/`, `~/Documents/Cline/Workflows/`. **[H]**

### MCP configuration
- CLI: `~/.cline/data/settings/cline_mcp_settings.json` (override `CLINE_MCP_SETTINGS_PATH`). VS Code extension has its own MCP settings JSON reached via MCP Servers > Configure; exact old path (globalStorage/saoudrizwan.claude-dev) not confirmed here — **UNVERIFIED**. **[H for CLI path, U for VS Code path]**
- Shape: `{"mcpServers": {"name": {"command","args","env","disabled","autoApprove"}}}` or remote `{"type":"streamableHttp","url","headers"}` (also SSE legacy). `cline mcp add|remove|list|authorize`; env `CLINE_MCP_SETTINGS_PATH`. **[H]**

### Session transcript path + format
- `~/.cline/data/tasks/<taskId>/api_conversation_history.json` — conversation in Anthropic `MessageParam` format (array of messages), includes tool I/O. `~/.cline/data/sessions/` (CLI sessions folder), `~/.cline/data/db/sessions.db`. **[H]**
- Enterprise prompt-storage doc also mentions `contextJsonPath` / `contextRawPath` in PreCompact data. **[H]**

### Lifecycle hooks
File hook and plugin hook event names above. Config layout: global `~/.cline/{rules,workflows,hooks,skills,agents,plugins,cron}`, project `.cline/{...}` + legacy `.clinerules/`. Env vars: `CLINE_DIR`, `CLINE_DATA_DIR`, `CLINE_HUB_PORT` (25463), `CLINE_HUB_ADDRESS`, `CLINE_SESSION_BACKEND_MODE`, `CLINE_SANDBOX`, `CLINE_SANDBOX_DATA_DIR`, `CLINE_HOOKS_DIR`, `CLINE_LOG_PATH`, `CLINE_PLUGIN_MODE`, `CLINE_PLUGIN_IMPORT_TIMEOUT_MS`, `CLINE_PLUGIN_RUNTIME_DIR`. CLI: `cline`, `cline config`, `cline doctor log`, `cline --config`. **[H]**

### Detection signals
Binary `cline`; dirs `~/.cline/` (or `$CLINE_DIR`), `.cline/`, `.clinerules/`, `~/Documents/Cline/`; files `~/.cline/data/settings/*.json`, `~/.cline/data/tasks/`; env `CLINE_DIR`, `CLINE_DATA_DIR`. **[H]**

### Confidence / sources
High except VS Code MCP path and hook dir format details. Sources:
- https://api.github.com/repos/cline/cline/releases/latest
- https://docs.cline.bot/customization/cline-rules.md
- https://docs.cline.bot/customization/plugins.md
- https://docs.cline.bot/customization/hooks.md (redirects to SDK plugins)
- https://docs.cline.bot/sdk/plugins.md
- https://docs.cline.bot/sdk/model-providers.md
- https://docs.cline.bot/mcp/mcp-overview.md
- https://docs.cline.bot/getting-started/config.md
- https://docs.cline.bot/enterprise-solutions/monitoring/prompt-storage.md
- https://docs.cline.bot/customization/skills.md, workflows.md
- raw.githubusercontent.com/cline/cline/main/.clinerules/hooks/README.md
- raw.githubusercontent.com/cline/cline/main/sdk/examples/hooks/README.md
- raw.githubusercontent.com/cline/cline/main/sdk/packages/shared/src/hooks/events.ts

---

## 8. Aider

**Status.** Latest release `v0.86.0` published 2025-08-09; repo `Aider-AI/aider` last push 2026-05-22, 50,676 stars, not archived. No release in the ~15 months before 2027-01-01 → actively maintained only in dribs, effectively frozen. Treat as a stable, slow target.
Sources: `https://api.github.com/repos/Aider-AI/aider/releases?per_page=3`, `https://api.github.com/repos/Aider-AI/aider`.

**Config file.** `.aider.conf.yml` in the home dir, git-repo root, or cwd (loaded in that order, last wins), or `--config <filename>`. `.env` is also read from home, git root, cwd or `--env-file`. Every option has an `AIDER_*` env var form (e.g. `AIDER_OPENAI_API_BASE`, `AIDER_MODEL`).
Sources: `https://aider.chat/docs/config/aider_conf.html`, `https://aider.chat/docs/config/dotenv.html`.

Keys confirmed from the sample config and `aider/args.py`:
- `read:` list (e.g. `read: CONVENTIONS.md`), `model`, `weak-model`, `editor-model`, `edit-format`, `reasoning-effort`, `thinking-tokens`, `cache-prompts`, `cache-keepalive-pings`, `max-chat-history-tokens`, `map-tokens`, `map-refresh`.
- Repo map cache: `.aider.tags.cache.v3` (or `.v4` when the tree-sitter-language-pack is in use) under the repo root — from `aider/repomap.py` `CACHE_VERSION = 3; if USING_TSL_PACK: CACHE_VERSION = 4` and `TAGS_CACHE_DIR = f".aider.tags.cache.v{CACHE_VERSION}"` (diskcache/SQLite dir).
- Transcript files: `--chat-history-file` default `<git_root>/.aider.chat.history.md`; `--input-history-file` default `<git_root>/.aider.input.history`; `--llm-history-file` optional. The chat history file is markdown appended per turn, beginning with `# aider chat started at <time>`, prompts written as `#### <prompt>` and responses blockquoted (`aider/io.py` `append_chat_history`).
- Ignore file: `.aiderignore` in git root.
Sources: `aider/args.py` (raw.githubusercontent.com/Aider-AI/aider/main/aider/args.py), `aider/main.py`, `aider/io.py`, `aider/repomap.py`, `https://aider.chat/docs/config/options.html`, `https://aider.chat/docs/usage/conventions.html`.

**Tool-output interception.** None generic. The only command-running config keys are:
- `--lint` / `--lint-cmd` (`action="append"`, format `"python: flake8 --select=..."`) / `--auto-lint` (default True) — runs after edits.
- `--test-cmd VALUE` / `--auto-test` (default False) / `--test`.
- `--watch-files` (default False) → starts `aider.watch.FileWatcher` (watchfiles-based) watching for comments; `--aiderignore` and `.gitignore` drive the watched set.
There is **no hook system, no pre/post-tool event, no plugin API** in the code. `--git-commit-verify` toggles running git's own pre-commit hooks.
Source: `aider/args.py` lines ~528–558, ~514–524; `aider/main.py` `FileWatcher` wiring.

**Model-traffic redirect.** `--openai-api-base VALUE` / `.aider.conf.yml` `openai-api-base:` / `AIDER_OPENAI_API_BASE`. `main.py` sets `os.environ["OPENAI_API_BASE"] = args.openai_api_base`. All model I/O goes through LiteLLM (`aider/llm.py` sets `LITELLM_MODE`, `OR_SITE_URL`, `OR_APP_NAME`), so per-provider `*_API_BASE` env vars also work via LiteLLM. Model metadata lives in `.aider.model.metadata.json` and `.aider.model.settings.yml` (overridable with `--model-metadata-file` / `--model-settings-file`).

**Memory / instruction injection.** `CONVENTIONS.md` loaded via `read:` in config or `--read` (read-only + prompt-cached). Docs recommend `/read CONVENTIONS.md`.

**MCP.** Aider has no MCP client. **UNVERIFIED**: whether third-party forks do.

**Non-interactive modes.** `--message COMMAND` (`-m`), `--message-file`, `--apply FILE` (apply edits without LLM), `--yes-always` (auto-confirm; confirmed in `aider/args.py` line ~760 — there is no bare `--yes`), `--exit`, `--dry-run`, `--show-repo-map`, `--show-prompts`. There is a `--copy-paste` / clipboard mode and a `--gui` (old Streamlit). Source: options list at aider.chat/docs/config/options.html.

**Detection for `init`.** Binary `aider`; repo/gitrepo artifacts `.aider.conf.yml`, `.aider.chat.history.md`, `.aider.input.history`, `.aider.tags.cache.v3|v4`, `.aiderignore`, `.aider.model.metadata.json`; home `~/.aider/installs.json`, `~/.aider/oauth-keys.env` (from `aider/main.py`); env `AIDER_*`, `OPENAI_API_BASE`.

**Confidence.** High for all of the above (read from source in the repo at `main`).

---

## 9. GitHub Copilot CLI

**Status.** Extremely active: npm `@github/copilot` `latest = 1.0.129`, prerelease `1.0.130-23` published 2027-01-01. Docs comprehensively rewritten in 2026 (config-dir reference, hooks reference, command reference).

**Config dir.** `~/.copilot` (override `COPILOT_HOME`). Contents: `settings.json` (user-editable, JSONC; the primary config; `/settings` dashboard), `config.json` (internal state only — user settings there are ignored), `copilot-instructions.md`, `instructions/**/*.instructions.md`, `agents/`, `skills/`, `hooks/`, `mcp-config.json`, `lsp-config.json`, `plugins/installed-plugins/`, `providers.json`, `session-state/`, `session-store.db`, `logs/`, `permissions-config.json`, `command-history-state/`, `mcp-secrets/`, `mcp-oauth-config/`.
Source: `https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-config-dir-reference`.

**Hooks (the richest seam of any harness checked).** Declared in JSON, `"version": 1`, `"hooks": { "<event>": ... }`. Loaded from, in order: policy files (`/etc/github-copilot/policy.d/*.json` on Linux — machine-wide, root-owned), `.github/hooks/*.json` in the repo root, `~/.copilot/hooks/*.json`, an inline `hooks` block in `.github/copilot/settings.json` / `settings.local.json` (Cross-tool `.claude/settings.json` and `.claude/settings.local.json` are also read), an inline `hooks` block in `~/.copilot/settings.json`, and hooks shipped by installed plugins (`hooks.json` or `hooks/hooks.json`). Top-level `disableAllHooks: true` in a file disables it. Managed restrictions: `strictPluginOnlyCustomization`, `allowManagedHooksOnly`.

**Event names (exact, from the events table).** `sessionStart`, `sessionEnd`, `userPromptSubmitted`, `userPromptTransformed`, `preToolUse`, `postToolUse`, `postToolUseFailure`, `agentStop`, `subagentStart`, `subagentStop`, `errorOccurred`, `preCompact`, `permissionRequest`, `notification`. PascalCase aliases (`PreToolUse`, `Stop`, …) use VS Code/Claude payload shapes (snake_case fields).

**Rewriting capability.**
- `postToolUse` stdout JSON: `{"modifiedResult": {"resultType":"success","textResultForLlm":"..."}}` replaces the tool result for the model; `{"additionalContext":"..."}` appends guidance (joined across hooks, capped 10 KB). `modifiedResult` is honored for both SDK and config-file command/HTTP hooks. **This is a direct tool-output interception point for BTK.**
- `preToolUse` stdout: `{"permissionDecision":"allow|deny|ask", "permissionDecisionReason":"...", "modifiedArgs": {...}}`.
- `userPromptTransformed` → `{"modifiedTransformedPrompt": "..."}` rewrites model-facing prompt content.
- `userPromptSubmitted` → `modifiedPrompt` is **SDK programmatic hooks only**; config-file command hooks have their output dropped.
- Agent-scoped hooks can be declared in a custom agent's YAML frontmatter (`hooks:` map).
Payloads: camelCase `{sessionId, timestamp, cwd, ...}`; matcher is a full-match regex on tool name.
Source: `https://docs.github.com/en/copilot/reference/hooks-reference` (fetched as `https://docs.github.com/api/article?pathname=/en/copilot/reference/hooks-reference`).

**Model-traffic redirect.** `~/.copilot/providers.json` (`COPILOT_PROVIDERS_CONFIG`): object `{providers:[{name, baseUrl, apiKey|apiKeyCommand, bearerToken, headers, type}], models:[…]}`. `baseUrl` documented for OpenAI-compatible endpoints (`https://api.openai.com/v1`, `http://127.0.0.1:11434/v1`). Legacy per-provider env vars `COPILOT_PROVIDER_API_KEY`, `COPILOT_PROVIDER_API_KEY_COMMAND`, `COPILOT_PROVIDER_HEADERS` exist; a `providers.json` with any entry takes precedence over them. Also `proxyUrl` in settings.json and `COPILOT_LARGE_OUTPUT_THRESHOLD_BYTES` (default **20480** bytes) which caps tool output returned to the model — a built-in truncation knob BTK must account for.
Source: cli-config-dir-reference (§providers.json) and cli-command-reference (§Environment variables).

**Memory/instructions.** `~/.copilot/copilot-instructions.md`, `~/.copilot/instructions/**/*.instructions.md`, `.github/copilot-instructions.md`, `.github/instructions/**/*.instructions.md` (frontmatter `applyTo:` glob), `AGENTS.md`, plus `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`. `@path` file references expanded in `copilot-instructions.md`/`AGENTS.md`/`CLAUDE.md`. `$HOME/.copilot/copilot-instructions.md` is user-global.
Source: `.../how-tos/copilot-cli/customize-copilot/add-custom-instructions`.

**MCP.** `~/.copilot/mcp-config.json` (`{"mcpServers": {name: {command, args, tools|tools_env…}}}`), project `.mcp.json` / `.github/mcp.json` (workspace requires folder trust), `--additional-mcp-config` per session. Priority: flag > plugin > workspace > user. `.vscode/mcp.json` is **not** read since v1.0.22. Env expansion `$VAR` / `${VAR}` / `${VAR:-default}` supported.
Source: `.../reference/copilot-cli-reference/cli-command-reference`, `.../how-tos/copilot-cli/customize-copilot/add-mcp-servers`, issue #3019.

**Transcripts.** `~/.copilot/session-state/<session-id>/events.jsonl` (+ workspace artifacts: plans, checkpoints, tracked files) enabling `--resume`/`--continue`; `session-store.db` SQLite for cross-session checkpoint index/search (`/chronicle reindex` rebuilds it); per-session logs `logs/process-{timestamp}-{pid}.log`.

**Non-interactive.** `copilot -p "<prompt>"` (prompt/`--prompt`), `--allow-all-tools`, `--allow-all` (= tools+paths+urls), `--allow-all-paths`, `--allow-all-urls`/`--yolo`, `--add-github-mcp-tool`, `--model=`, `--resume`, `--continue`, `--banner/--no-banner`, `--assisted-approval` (non-interactive only). Env: `COPILOT_ALLOW_ALL`, `COPILOT_MODEL`, `COPILOT_GITHUB_TOKEN`/`GH_TOKEN`/`GITHUB_TOKEN`, `COPILOT_HOME`, `COPILOT_GH_HOST`, `COPILOT_ENABLE_INTERRUPTED_SESSION_RESTORE`, `COPILOT_PLAN_THEN_AUTOPILOT`, `COPILOT_SKILLS_DIRS`, `COPILOT_MCP_TOOL_CACHE`, `COPILOT_CACHE_HOME`, `COPILOT_ENABLE_HTTP2`, `COPILOT_CHILD_OOM_SCORE_ADJ`, `COPILOT_PROMPT_FRAME`, `COPILOT_EDITOR`.
Note that `permissions.disableBypassPermissionsMode: "disable"` in settings can suppress every allow-all flag.

**Detection for `init`.** binary `copilot`; `~/.copilot/` (settings.json, providers.json, session-state/), `COPILOT_HOME`; repo `.github/hooks/*.json`, `.github/mcp.json`, `.github/copilot/settings.json`; `.claude/settings.json` is read too, so a BTK-written `.claude/settings.json` hook can be seen by Copilot CLI.

**Confidence.** High (official reference docs, fetched 2027-01-01).

---

## 10. Amp (Sourcegraph → ampcode)

**Status.** Very active; npm package is now `@ampcode/cli` (`@sourcegraph/amp` is a shim that depends on it). Latest `0.0.1798819236-ga1af33`, published 2027-01-01. Builds are date-stamped, near-daily. Amp is now a **server-side product with thin frontends** (threads' model calls are executed by Amp servers/actors, not the local CLI) — a third-party MITM experiment was abandoned for that reason.
Sources: npm registry; `https://ampcode.com/docs/cli/settings`, `https://ampcode.com/docs/cli/execute-mode`, `https://ampcode.com/docs/plugin-api`, `https://ampcode.com/docs/customize/plugins`.

**Settings files.** User `~/.config/amp/settings.json` or `.jsonc`; workspace `.amp/settings.json(.jsonc)` searched upward to repo root; `--settings-file <path>`; `amp config edit [--workspace]`. All keys prefixed `amp.`. Schema at `https://ampcode.com/cli-settings.schema.json`. Workspace settings may not set `amp.url`, `amp.proxy`, `amp.runner.env.enabled`, `amp.dangerouslyAllowAll`, `amp.mcpPermissions`, `amp.mcpTrustedServers`, `amp.workspaces`.

**Hooks — JS/TS plugins.** Plugins are TS/JS modules that call `amp.on(event, handler)`. Events confirmed in docs and in the shipped plugin-runtime RPC (`tool.call`, `tool.result`, `agent.start`, `agent.end`, `changes.prompt`, plus `session.start` in docs examples): `amp.on('tool.call')` may return `allow` / `reject-and-continue` / `modify` (change input) / `synthesize` (supply result without running the tool); `amp.on('tool.result')` may return a replacement status/output → **tool-output rewriting exists**; `changes.prompt` rewrites prompt; `agent.start`/`agent.end`; `session.start`. Plugins also register tools (`amp.registerTool`), skills (`amp.registerSkill`), agent modes, commands, link patterns, webhooks. Events fire for tools run **locally in the Amp CLI/orb runner** (shell_command, Read, edit_file, create_file, MCP servers configured on that machine, plugin tools, Task-subagent tools) but **not** for tools that run on Amp servers (`Task` itself, `code_exec`, `tool_search`, `skill`, `read_thread`, `painter`, and MCP servers connected in Amp settings).
Plugin files load from `.amp/plugins/*.ts` (CLI `--plugin` accepts a path). Env `AMP_DISABLE_PLUGINS`.
Note from binary strings: `amp.permissions`, `amp.guardedFiles.allowlist` and `amp.dangerouslyAllowAll: false` are **deprecated, removal announced for 2026-12-04**, with the message "Use a plugin to control tool use instead: https://ampcode.com/docs/tools#permissions". `amp permissions test --context thread|subagent <Tool> --cmd ls` is a CLI helper.
Source: `https://ampcode.com/docs/plugin-api`, `https://ampcode.com/docs/customize/plugins`, strings from `@ampcode/cli-linux-x64` binary.

**Model-traffic redirect.** `amp.url` (default `https://ampcode.com`; third-party docs state this default — **PARTLY VERIFIED**: the key name and its blocklist status are in official docs, the default value is from third-party reverse-engineering) and env `AMP_URL` ("If AMP_URL is set during login, it will be persisted to global settings … AMP_URL will continue to take precedence") and `amp.proxy`; also `AMP_SETTINGS_FILE`, `AMP_HOME`, `AMP_API_KEY` (access token `sgamp_…`), `AMP_LOG_FILE`, `AMP_LOG_LEVEL`, `AMP_DISABLE_SECRET_REDACTION`. Because inference is server-side (Rivet actor websocket to ampcode.com), a local OpenAI-compatible base-URL swap is **not** an option; `amp.url`/`AMP_URL` is a whole-server redirect.
Source: binary strings + `https://ampcode.com/docs/cli/execute-mode`.

**Memory/instructions.** `AGENTS.md` in cwd, parents up to `$HOME`, and subtrees (loaded when agent reads in that subtree); `$HOME/.config/amp/AGENTS.md`, `$HOME/.config/AGENTS.md`; system-wide `/etc/ampcode/AGENTS.md` (macOS `/Library/Application Support/ampcode/AGENTS.md`, Windows `%ProgramData%\ampcode\AGENTS.md`). Workspace Global AGENTS.md (web app) applies first and also applies to threads running the Claude Code agent. `thread: reload configuration` reloads.
Source: `https://ampcode.com/docs/customize/agents-md`.

**MCP.** `amp.mcpServers` in settings (local `command`/`args`/`env`, remote `url`/`headers`, `${VAR}` expansion), or bundled per-skill `mcp.json`, or remote registry via `amp mcp remote`. `amp.mcpPermissions` allow/reject patterns (`{matches:{command,args}|{url}, action}`). Workspace MCP servers require explicit approval.
Source: `https://ampcode.com/docs/customize/mcp`, `https://ampcode.com/docs/cli/settings`.

**Transcripts.** Threads are server-side (ampcode.com); the local state is `~/.config/amp/` settings + secrets and a local cache/DB. Exact local transcript path **UNVERIFIED** (binary strings mention `.amp/` service/portal dirs, thread export via an internal-only "export raw thread-actor data" command).

**Non-interactive.** `amp -x "<prompt>"` / `--execute` (pipe stdin too); `-ox` orb execute; `--stream-json`; `--plugin-ready-timeout [N]`; `--model`, `--effort`; `--settings-file`; `AMP_API_KEY` required for non-interactive. Exit 0 on turn completion, 1 otherwise.
Source: `https://ampcode.com/docs/cli/execute-mode`.

**Detection for `init`.** `amp` binary (or `npm i -g @ampcode/cli`), `~/.config/amp/settings.json`, `.amp/settings.json`, `.amp/plugins/`, `~/.config/amp/AGENTS.md`, env `AMP_API_KEY`/`AMP_URL`/`AMP_HOME`/`AMP_SETTINGS_FILE`.

**Confidence.** High for docs items; medium for env-var and default-URL items (binary strings, not docs).

---

## 11. goose (Block → AAIF)

**Status.** Very active. Repo is now **`aaif-goose/goose`** (the `block/goose` API lookup returned no repository — ownership moved to the Agentic AI Foundation; docs copyright "© 2026 AAIF"). Latest release `v1.64.0` (2026-12-17), 58,440 stars, last push 2026-12-31. Docs at `goose-docs.ai` (source: `aaif-goose/goose` `documentation/docs/`).

**Config.** `~/.config/goose/config.yaml` (Linux/macOS; Windows `%APPDATA%\Block\goose\config\config.yaml`), plus `permission.yaml`, `secrets.yaml`, `permissions/tool_permissions.json`, `prompts/`. Keys: `active_provider`, `providers.<p>.{enabled,model,configured}`; `GOOSE_PROVIDER`/`GOOSE_MODEL` env override per process. Global settings keys include `GOOSE_TEMPERATURE`, `GOOSE_MAX_TOKENS`, `GOOSE_CACHE_TTL` (Anthropic prompt-cache TTL `5m`|`1h`), `GOOSE_MODE` (`auto|approve|smart_approve`), `GOOSE_MAX_TURNS`, `GOOSE_TOOL_DEFERRAL`, `GOOSE_TOOLSHIM`, `GOOSE_CLI_MIN_PRIORITY`, `GOOSE_AUTO_COMPACT_THRESHOLD` (0.8), `GOOSE_AUTO_COMPACT_TOKEN_LIMIT` (225000), `SECURITY_PROMPT_ENABLED`, `SECURITY_PROMPT_THRESHOLD`, `GOOSE_MAX_TOOL_RESPONSE_SIZE` (default **200000** chars — output over this is written to a temp file and a pointer is put in the conversation).
Source: `https://goose-docs.ai/docs/guides/config-files/`, `.../guides/environment-variables/` (raw grep in repo).

**Hooks — since May 2026.** goose implements the **Open Plugins hooks spec**. Hooks belong to a *plugin* directory discovered at `~/.agents/plugins/<name>/` (user), `<project>/.agents/plugins/<name>/` (project), or the plugin install dir. A plugin needs `plugin.json` (`{name, version, description}`) and `hooks/hooks.json`:
```json
{"hooks": {"PostToolUse": [{"matcher": "^(shell|edit)$",
  "hooks": [{"type": "command", "command": "${PLUGIN_ROOT}/scripts/log-tool.sh", "timeout": 10, "on_failure": "allow"}]}]}}
```
Events: `SessionStart`, `SessionEnd`, `Stop`, `UserPromptSubmit`, `PreToolUse`, `PreToolUseResult`, `PostToolUse`, `PostToolUseFailure`, `BeforeReadFile`, `AfterFileEdit`, `BeforeShellExecution`, `AfterShellExecution`. Only `PreToolUse` and `Stop` can block (exit 2 or `{"decision":"block","reason"}`); all other events' decisions are ignored. Payload on stdin: `event`, `session_id`, `matcher_context`, `tool_name`, `tool_input`, `tool_output`, `error`, `message`, `last_assistant_message`, `working_dir`, `tool_call_id`. **`tool_output` is read-only** — PR #13624 (merged 2026-12-15) explicitly states "the payload is read-only, so a hook still cannot change the result or steer the run". Matcher is a regex (anchored `^…$` recommended; a bare `*` is an invalid regex and silently skips the rule). `GOOSE_STOP_HOOK_BLOCK_CAP` caps consecutive Stop blocks.
So: goose has no hook-level tool-output rewriting; its lever for BTK is the MCP-extension layer or `GOOSE_MAX_TOOL_RESPONSE_SIZE`.
Source: `https://goose-docs.ai/docs/guides/context-engineering/hooks/`, GOPL blog 2026-05-14, `aaif-goose/goose` `crates/goose/src/hooks/mod.rs`, PR #13624.

**Providers / base URL.** Built-in OpenAI provider: `OPENAI_API_KEY`, `OPENAI_HOST` (root, no trailing path), `OPENAI_BASE_PATH` (default `v1/chat/completions`), `OPENAI_ORGANIZATION`, `OPENAI_PROJECT`, `OPENAI_CUSTOM_HEADERS`, `OPENAI_STORE`; a merged PR (#8069, 2026-04-27) added `OPENAI_BASE_URL` as a fallback alias for `OPENAI_HOST` (decomposes host+path). Dedicated LiteLLM provider uses `LITELLM_HOST`, `LITELLM_BASE_PATH`, `LITELLM_API_KEY`. Generic overrides: `GOOSE_PROVIDER__TYPE`, `GOOSE_PROVIDER__HOST`, `GOOSE_PROVIDER__API_KEY`.
Source: `https://github.com/aaif-goose/goose/blob/main/documentation/docs/getting-started/providers.md`, `.../environment-variables.md`.

**MCP / extensions.** `extensions:` map in config.yaml; types `builtin`, `platform`, `stdio`, `streamable_http` (SSE no longer supported). `goose configure` manages them; `goose run --with-extension "[name:]ENV=val command args"`.
**Memory/instructions.** `AGENTS.md` and `.goosehints` are read automatically (docs + blog sources). Recipes are YAML run via `goose run --recipe file.yaml` (repo `GOOSE_RECIPE_GITHUB_REPO`).

**Sessions.** As of **v1.10.0** a SQLite DB `sessions.db` replaces per-session `.jsonl`; legacy `.jsonl` files stay on disk unmanaged. Code: `crates/goose/src/session/session_manager.rs` `SESSIONS_FOLDER="sessions"`, `DB_NAME="sessions.db"`, schema version 18; the base dir is `Paths::data_dir()` (etcetera app strategy `Block/goose` → Linux `~/.local/share/goose`), so the file is `~/.local/share/goose/sessions/sessions.db`. `GOOSE_PATH_ROOT` (absolute path) relocates the base with `config/`, `data/`, `state/` subdirs; plugins/agents then resolve to `$GOOSE_PATH_ROOT/.agents/plugins|agents`.
Sources: `https://goose-docs.ai/docs/guides/goose-cli-commands/` (§Session Management), repo `crates/goose/src/session/session_manager.rs`, `crates/goose/src/config/paths.rs`.

**Non-interactive.** `goose run -t "<text>"` / `--recipe`, `--path` (legacy jsonl), `--max-turns`, `--no-session`; `goose session --session-id --resume --fork --edit`; `goose info` prints config path, session storage and logs.

**ACP providers.** goose can delegate to ACP agents: claude-acp, codex-acp, cursor-agent acp, amp-acp, pi-acp. goose passes its extensions to the ACP agent as MCP servers. This is the recommended replacement for deprecated CLI providers.
Source: `https://raw.githubusercontent.com/aaif-goose/goose/main/documentation/docs/guides/acp-providers.md`.

**Detection for `init`.** `goose` binary, `~/.config/goose/config.yaml`, `~/.local/share/goose/sessions/sessions.db`, `~/.agents/plugins/`, env `GOOSE_PROVIDER`, `GOOSE_PATH_ROOT`, `GOOSE_MODEL`.

**Confidence.** High (source + docs).

---

## 12. OpenHands

**Status.** Repo `OpenHands/OpenHands` v1.60.1 published 2027-01-01 (very active). However a third-party capability index (verified 2026-12-31, secondary) states the OpenHands **CLI and the legacy local GUI are no longer actively maintained**; the maintained local product is "Agent Canvas" (npm/npx/Docker), which can also drive Claude Code / Codex / Gemini CLI through ACP. Docs moved to `docs.openhands.dev`. I could not confirm the deprecation wording on an official page (**UNVERIFIED**, secondary source only).

**Config.** Per CLI docs: `~/.openhands/agent_settings.json` (`llm: {model, api_key, base_url}` plus agent settings such as history compression), `~/.openhands/cli_config.json` (CLI/TUI prefs), `~/.openhands/mcp.json`, `~/.openhands/conversations/<conversation_id>/` with `metadata.json` + `events.jsonl`. `OH_PERSISTENCE_DIR` relocates the state root. Earlier `config.toml` form is legacy (V0). Env `LLM_MODEL`, `LLM_BASE_URL`, `LLM_API_KEY` are applied only with `--override-with-envs` (not persisted).
Sources: `https://docs.openhands.dev/` CLI command reference (mirror at dubstack.wiki), `https://filepathgeek.com/posts/openhands-config-location/` (secondary, 2026-10-02), DeepWiki OpenHands-CLI.

**Hooks — `.openhands/hooks.json` (project-level).** Keys are snake_case, Claude-Code-compatible (PascalCase keys and a `{"hooks": {...}}` wrapper are also accepted). Events: `PreToolUse`, `PostToolUse`, `UserPromptSubmit`, `Stop`, `SessionStart`, `SessionEnd`. Fields per handler: `type: "command"`, `command`, `timeout` (default 60), `async` (default false). Blocking: `PreToolUse`, `UserPromptSubmit`, `Stop` can block; `PostToolUse`, `SessionStart`, `SessionEnd` cannot. Exit codes 0 ok / 2 block. JSON output `{decision, reason, additionalContext}`; `additionalContext` reaches the model for `UserPromptSubmit` (appended to the user message) and `SessionStart`, and for a blocking `Stop`; for other events it is only recorded. Hook env: `OPENHANDS_EVENT_TYPE`, `OPENHANDS_TOOL_NAME`, `OPENHANDS_PROJECT_DIR`, `OPENHANDS_SESSION_ID`, `PLUGIN_ROOT`. `.openhands/setup.sh` runs when work begins.
Sources: `https://docs.openhands.dev/openhands/usage/customization/hooks`, `.../customization/repository`.

**Microagents / skills.** `microagents/` is the legacy name. Current: `.agents/skills/*/SKILL.md` (recommended), legacy `.openhands/skills/` and `.openhands/microagents/` still supported; user `~/.agents/skills/*/SKILL.md`; subagents `.agents/agents/*.md` (fallback `.openhands/agents/`). (Secondary source: agent-capabilities index 2026-12-31 — mark as medium confidence.)

**MCP.** `~/.openhands/mcp.json` user-level; UI for cloud/GUI. **UNVERIFIED**: a committed project-level MCP filename.

**Transcripts/event stream.** `~/.openhands/conversations/<id>/events.jsonl` + `metadata.json` (CLI); cloud/GUI has its own conversation API. **UNVERIFIED** exact record schema (not read).

**Confidence.** Hooks: high. Paths: medium (secondary + mirror). Status/deprecation: low.

---

## 13. Factory Droid

**Status.** Very active: npm `@factory/cli` `1.44.1` published 2026-12-31; docs at `docs.factory.com` (308-redirected from `docs.factory.ai`). A CLI reference snippet showed an install example pinned at `droid@0.174.0` — the npm package semver and the pinned example disagree; treat "1.44.1" as the current CLI package version.

**Config files.** `~/.factory/settings.json` (personal), `settings.local.json` alongside (highest within a dir), `.factory/settings.json` (project), hooks in `~/.factory/hooks.json` and `.factory/hooks.json` (legacy `hooks/hooks.json` migrated to `hooks.migrated.json`). Legacy `.droid.yaml`/`config.json` are migrated. `droid --settings <file>` supplies a runtime settings layer. Keys documented include `model`, `reasoningEffort`, `outputStyle`, `customModels`, `disabledSkills`, `ideAutoConnect`, `showHookOutput`, `hooksDisabled`, `cloudSessionSync`, `mcpPolicy` (org), `blockOnStartupLoad`.

**Hooks.** Levels, highest first: Org (managed settings + org-enabled plugins) > Runtime (`--settings`) > Folder (each `.factory/` under git root) > Project (`.factory/` at git root) > User (`~/.factory/`). Structure: a standalone `hooks.json` is keyed **directly by event name**; inside `settings.json` the same map sits under a top-level `hooks` key. Handler: `{type: "command", command, timeout, preserveRiskLevel, onFailure}`; group fields `matcher`, `commandRegex` (regex over the shell command of an `Execute` call).
**Events:** `PreToolUse`, `PostToolUse`, `UserPromptSubmit`, `Notification`, `Stop`, `SubagentStop`, `PreCompact`, `SessionStart` (also after a compaction of the current session), `SessionEnd`. Notification subtypes `permission_prompt`, `idle_prompt`, `elicitation_dialog`.
**Capabilities.** `PreToolUse` can allow/deny and **rewrite tool input** (`updatedInput`, nested under `hookSpecificOutput`; also the legacy top-level `decision: "approve"|"block"`). `PostToolUse` can return `additionalContext` (feedback) and block-with-reason; **no `updatedOutput` field exists** (grep of the hooks page returns 0 hits) → Droid cannot rewrite a tool result via hooks. `onFailure: "block"` makes hook failures fail closed. Droid reloads hook files without restart.
Source: `https://docs.factory.com/harness/hooks` (fetched HTML, text-extracted).

**Model-traffic redirect.** `customModels` array in `~/.factory/settings.json`: `{"model","displayName","id","baseUrl","apiKey","apiKeyHelper","provider":"generic-chat-completion-api","maxOutputTokens",…}`; `apiKey` supports `${ENV}`. `baseUrl` required unless Bedrock. Legacy `config.json` snake_case `custom_models`/`base_url` is migrated once.
Source: `https://docs.factory.com/model-independence/byok`, `https://docs.factory.com/droid-cli/settings`.

**Memory/instructions.** `AGENTS.md` (plus compatible filenames) discovered from `~/.factory/`, `~/.agents/`, `~/.agent/`, project root and nested dirs; guidance is loaded as Droid works in other repos.
Source: `https://docs.factory.com/harness/agents-md`.

**MCP.** `~/.factory/mcp.json` (user), `.factory/mcp.json` (project), org-managed; shape `{"mcpServers": {name: {type|command/args|url, oauth, ...}}}`. `droid mcp add/remove/auth/list`. MCP tool names changed in 1.32.0 and reverted-accepted in 1.32.1 (changelog note in a secondary source).
Source: `https://docs.factory.ai/harness/mcp` (docs.factory.com).

**Transcripts.** `~/.factory/sessions/<cwd-key>/<session-id>.jsonl` (+ `<session-id>.settings.json`): first record `{"type":"session_start","version":2,…}`, then `type: "message"` (role user/assistant, content blocks text/thinking/tool_use/tool_result/document; `message.visibility` may be `llm_only`/`user_only`) and `compaction_state` records. `cwd-key` replaces `/` with `-`. Hooks receive a `transcript_path`. (Secondary source, from a binary-level reference doc — **medium confidence** on the exact field set.)

**Headless.** `droid exec` (`-o text|json|stream-json|stream-jsonrpc`, `--input-format stream-jsonrpc`, `-m/--model`, `-s/--session-id`, `-r/--resume`, `-f/--file`, `--auto low|medium|high`, `--only-tools/--add-tools/--remove-tools`, `--list-tools`, `--disable-builtin-skills`). `droid exec` does **not** ask folder trust and runs project hooks.
Source: `https://docs.factory.com/reference/cli-reference`.

**Detection.** `droid` binary; `~/.factory/` (settings.json, hooks.json, mcp.json, sessions/); `.factory/` in repo; env `FACTORY_PROJECT_DIR` (set for hooks); `droid --version`.

**Confidence.** High for hooks/settings/MCP/BYOK; medium for transcript details (secondary).

---

## 14. Zed (agent panel)

**Status.** Active; docs rewritten around "Instructions + Skills" (Rules deprecated 2026). Version not checked (**UNVERIFIED** per-release; Zed ships rolling stable).

**Rules/instructions.** Personal `~/.config/zed/AGENTS.md` (Windows `%APPDATA%\Zed\AGENTS.md`). Project: first match among `.rules`, `.cursorrules`, `.windsurfrules`, `.clinerules`, `.github/copilot-instructions.md`, `AGENT.md`, `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`. Project overrides personal. `.rules` is now a *compatibility* instruction file (Rules → Skills/Instructions migration).
Source: `https://zed.dev/docs/ai/instructions`.

**MCP.** `"context_servers": {name: {command, args, env}}` or `{url, headers}` in `settings.json`; also installable as Zed extensions. Zed supports MCP Tools and Prompts, handles `notifications/tools/list_changed`. External agents: Zed can forward its context_servers over ACP.
Source: `https://zed.dev/docs/ai/mcp`.

**Model redirect.** `"language_models": {"openai_compatible": {"<provider>": {"api_url": "https://…/v1", "available_models": [{"name","display_name","max_tokens"}]}}}` in `settings.json` (or Add Provider in Agent Settings). Capability flags per model: `tools`, `images`, `parallel_tool_calls`, `prompt_cache_key`, `chat_completions`, `interleaved_reasoning`, `max_tokens_parameter`; `reasoning_effort`. API keys go in env vars, not settings.json.
Source: `https://zed.dev/docs/ai/use-api-access`.

**ACP.** Zed is the ACP originator; "External Agents" connect through ACP and Zed hosts the thread in the Agent Panel/Threads Sidebar. ACP protocol pages exist for v1 and v2 (`https://agentclientprotocol.com/protocol/v1/schema`, `/v2/schema`).
Source: `https://zed.dev/docs/ai/external-agents`.

**Transcripts.** Native agent threads live in a SQLite DB: `~/.local/share/zed/threads/threads.db` (Linux), `~/Library/Application Support/Zed/threads/` (macOS), `%LOCALAPPDATA%\Zed\…` (Windows). (GitHub discussion #48083 + Beacon docs; launched `threads.db` clear, is an sqlite schema not documented.)

**CLI.** `zed` opens files; `zed: …` actions are command-palette extension points. No headless agent CLI documented in what I read (**UNVERIFIED**).

**Detection.** `zed` binary; `~/.config/zed/settings.json`; `~/.local/share/zed/threads/threads.db`; running process `zed`.

**Confidence.** High for instructions/MCP/providers; medium for threads path (secondary).

---

## 15. Continue.dev

**Status.** CLI npm `@continuedev/cli` `1.5.47` published 2026-06-18 — six months quiet at fetch time. IDE extension line still documented as active (`docs.continue.dev`).

**Config.** `~/.continue/config.yaml` global; per-repo `.continue/config.yaml` (legacy `config.json` still loads, deprecated). Keys: `name`, `version`, `schema: v1`, `models`, `context`, `rules`, `prompts`, `docs`, `mcpServers`, `data`. Model entry: `{name, provider, model, apiBase, roles: [chat, edit, apply, autocomplete, embed, rerank, summarize], capabilities: [tool_use, image_input]}` — `apiBase` overrides the provider base. Secrets via `${{ secrets.NAME }}`, resolved from workspace `.env`, `<workspace>/.continue/.env`, `~/.continue/.env` (and Hub secrets). Shared blocks under `.continue/mcpServers`.
Sources: `https://docs.continue.dev/reference`, `https://docs.continue.dev/guides/configuring-models-rules-tools`.

**MCP.** `mcpServers:` list in config.yaml (`name`, `command`, `args`, `env`, `cwd`, `requestOptions`, `connectionTimeout`), or shared blocks.
Source: `https://docs.continue.dev/customize/mcp-tools`.

**Hooks.** A "CLI Hooks System" was merged (issue #11758 tracks missing docs; issue #11678 "docs: Add documentation for CLI hooks system" is open). The hooks spec page (`docs.continue.dev/cli/hooks`) **404s** at fetch time. So: hooks exist in code but are **NOT publicly documented** — event names, file location, and output schema **UNVERIFIED**. Flag as a gap.
Sources: `https://github.com/continuedev/continue/issues/11678`, `https://github.com/continuedev/continue/issues/11758`.

**CLI flags.** `cn` (Continue CLI): `-p "prompt"` headless, `--config <path|slug>`, `--resume`, `--auto` (allow all tools), `--readonly` (plan mode), `--allow <tool>`, `--rule <file|string>`, `--agent <slug>`.
Source: `https://docs.continue.dev/cli/quickstart`.

**Transcripts.** Session store path not read — **UNVERIFIED**.

**Detection.** `cn` binary; `~/.continue/config.yaml`, `.continue/config.yaml`, `.continue/mcpServers/`.

**Confidence.** High for config/MCP; low for hooks/transcripts.

---

## 16. Roo Code / Kilo Code

**Roo Code — dead.** A secondary index states Roo Code was shut down 2026-05-15 and the repo archived; hooks were never user-facing (PR #10785 was an open draft; community docs marked "Hooks: Not supported"). Legacy paths still useful for detection: `.roo/rules/`, `.roo/rules-{mode}/`, `.roorules`, `~/.roo/rules/`, `AGENTS.md`, `.roo/mcp.json` (project), `mcp_settings.json` in VS Code globalStorage (user), `.roomodes`/`custom_modes.yaml`.
Sources: getaicodingagent.com Roo config page (secondary), `https://github.com/RooCodeInc/Roo-Code/issues/11504`, clients.dev/clients/roo (2026-07-12).

**Kilo Code — the successor (active).** npm `@kilocode/cli` 7.11.3 (2026-12-23).
- Config: JSONC `~/.config/kilo/kilo.jsonc` (global) and `kilo.jsonc` or `.kilo/kilo.jsonc` (project); `.kilo/` takes priority. Migration mapping from Roo: `.roorules`→`AGENTS.md`, `.roo/rules/*.md`→`.kilo/rules/*.md`, `.roo/mcp.json`→`mcp` key in `kilo.jsonc` or `.kilocode/mcp.json`, global `mcp_settings.json`→`~/.config/kilo/kilo.jsonc`. Modes→`.kilo/agent/*.md` (Markdown+YAML frontmatter).
- No shell-command hook system. Extension point is **TS/JS plugins** in `.kilo/plugin/` or `~/.config/kilo/plugin/` (`@kilocode/plugin`): `tool.execute.before` (mutate `output.args`, throw to deny), `tool.execute.after` (rewrite `output.title|output.output|output.metadata`), `tool.definition`, `chat.message` (UserPromptSubmit), `permission.ask`, `command.execute.before`, `experimental.session.compacting`, `session.idle` (Stop). Claude-Code-hook-equivalence table is in Kilo's migration guide.
- An open feature request (#15160, Oct 2026) asks for Claude-Code-compatible shell hooks; as of that issue, the only way is a TS plugin.
Sources: `https://kilo.ai/articles/claude-code-to-kilo-code-migration-guide`, `https://kilo.ai/articles/roo-to-kilo-migration-guide`, `https://github.com/kilo-org/kilocode/blob/main/packages/kilo-docs/pages/automate/extending/plugins.md`, issue #15160.
**Confidence.** Medium-high (vendor docs + repo docs).

---

## 17. Kiro (AWS)

**Status.** Active; hooks docs updated 2026-11-15 and hook-types page dated 2026-11-15; CLI V3 is current.

**Scopes** (`kiro.dev/docs/configuration/`): MCP `~/.kiro/settings/mcp.json` | `.kiro/settings/mcp.json`; permissions `~/.kiro/settings/permissions.yaml`; sandbox `settings/sandbox.json`; custom agents `~/.kiro/agents/` | `.kiro/agents/`; steering `~/.kiro/steering/` | `.kiro/steering/`; skills `~/.kiro/skills/` | `.kiro/skills/`; **hooks `~/.kiro/hooks/` | `.kiro/hooks/`**; powers `~/.kiro/powers/`; specs `.kiro/specs/`; workflows `.kiro/workflows/`; CLI settings `~/.kiro/settings/cli.json`.

**Hooks spec (exact).** Standalone JSON files at `.kiro/hooks/<id>.json`: `{"version":"v1","hooks":[{"name","description?","trigger":"PostFileSave","matcher":"\\.(ts|tsx)$","action":{"type":"command","command":"npx eslint --fix"},"timeout":60,"enabled":true,"confirm":false}]}`. Action types: `command` (shell, receives session context JSON on stdin) or `agent` (injects a prompt into the conversation). Inline per-agent hooks: the `hooks` field in an agent profile (CLI V3 array format, PascalCase triggers; CLI 2.x camelCase object form accepted as compatibility). Triggers: `PromptSubmit`, `AgentStop`, `SubagentStop` (V3), `SessionStart` (CLI V3), `AgentSpawn` (2.x / V3 alias), `SessionEnd` (V3), `PreCompaction`, `PostCompaction`, `PreToolUse`, `PermissionRequest` (V3 3.4.0+), `PostToolUse`, `FileCreate`, `FileSave`, `FileDelete`, `PreTaskExecution`, `PostTaskExecution`, `Manual`/legacy manual. `matcher` = tool selector (tool id, category tag such as `shell`, `@mcp`, `@<server>`, `*`) or regex; for file events a regex on path. CLI V3 (3.6+) spills hook output over 3,000 characters to a file.
Sources: `https://kiro.dev/docs/hooks/`, `https://kiro.dev/docs/hooks/types/`, `https://kiro.dev/docs/custom-agents/configuration-reference/`, `https://kiro.dev/docs/configuration/`.

**Base URL / model config keys.** **UNVERIFIED** in this pass (not read).

**Detection.** `kiro` / `kiro-cli` binary; `~/.kiro/` (settings/, hooks/, steering/, agents/, skills/, specs/); `.kiro/` in repo.

**Confidence.** High for hooks; unverified for model redirect.

---

## 18. Qwen Code

**Status.** Very active: `@qwen-code/qwen-code` 0.36.0 published 2027-01-01. It is a Gemini-CLI fork, and its hooks list mirrors Gemini CLI's.

**Settings files.** System defaults (`/etc/qwen-code/system-defaults.json`, override `QWEN_CODE_SYSTEM_DEFAULTS_PATH`), user `~/.qwen/settings.json`, project `.qwen/settings.json`, system `/etc/qwen-code/settings.json` (`QWEN_CODE_SYSTEM_SETTINGS_PATH`). Precedence: system > user > project overrides. `disableAllHooks: true` disables all hooks live.

**Hooks.** Configured under `hooks` in `.qwen/settings.json` / user settings; project hooks require an **approval prompt** on first start, decisions stored in `~/.qwen/hookApprovals.json` (bound to the exact hook config and the workspace `.env`/`settings.env`). `/hooks` lists them. Event names seen on the hooks page (headings): `PreToolUse`, `PostToolUse` ("Replacing the tool output" — **output rewriting supported**), `PostToolUseFailure`, `PostToolBatch`, `UserPromptSubmit`, `UserPromptExpansion`, `SessionStart`, `SessionEnd`, `SessionDelete`, `MessageDisplay`, `Stop`, `StopFailure`, `SubagentStart`, `SubagentStop`, `PreCompact`, `PostCompact`, `Notification`, `PermissionRequest`, `PermissionDenied`, `TodoCreated`, `TodoCompleted`, `InstructionsLoaded`, `FileChanged`.
Source: `https://qwenlm.github.io/qwen-code-docs/en/users/features/hooks/`.

**Memory.** `~/.qwen/QWEN.md`, project `QWEN.md`, `.qwen/QWEN.local.md`; `AGENTS.md` read too (and `GEMINI.md` per docs naming). Source: `.../users/features/memory/`.

**MCP.** `mcpServers` in `settings.json` (user or project), or `qwen mcp` CLI. Extensions via `/extensions install` (can bundle MCP servers, skills, commands). Source: `.../users/features/mcp/`, `.../users/features/commands/`.

**Base URL.** Model/provider config lives in settings.json; exact keys **UNVERIFIED** here.

**Detection.** `qwen` binary; `~/.qwen/` (settings.json, QWEN.md, hookApprovals.json); `.qwen/` in repo.

**Confidence.** High for hooks/settings/MCP; unverified for model redirect.

---

## 19. Crush (Charm)

**Status.** Active: `charmbracelet/crush` v1.2.1 released 2026-12-24.

**Config (changed in 2026!).** Priority: `./.crushrc` > `./crushrc` > `$XDG_CONFIG_HOME/crush/crushrc` (all are Bash-based config now), plus `/etc/crush/crush.json` system-wide. Legacy `.crush.json`/`crush.json` still read but **deprecated** ("new configuration options will only be added to Bash-based config"). Data dir `~/.local/share/crush`.
Source: `https://crush.charm.land/configuration/`.

**Hooks.** "Preliminary support"; Claude-Code-compatible payload fields, output forms, exit codes. 13 events: `PreToolUse`, `PostToolUse` (**`updated_output` replaces what the model sees**), `PostToolUseFailure`, `PermissionRequest` (+ a `PermissionResult` event), `SessionStart`, `SessionEnd` (2s budget), `TurnStart` (Claude alias `UserPromptSubmit`), `TurnEnd` (`Stop`), `StopFailure`, `PreCompact` (can block), `PostCompact`, plus one more (the page states 13, the table lists 12 named — **UNVERIFIED** which is the 13th). Config entry: `{name, matcher (regex), command, timeout (default 30), on_error: "allow"|"deny"}`. From `PreToolUse`: `updated_input` (shallow-merge patch), `decision: allow|deny`, `halt`, context injection. Hooks run in parallel, compose in config order. Config lives under `hooks.<EventName>` arrays in crushrc/crush.json.
Source: `docs/integrations/hooks/*` in `charmbracelet/crush`.

**MCP.** `mcp.<name>` in crush.json: `{type: stdio|http|sse, command, args, timeout, disabled_tools, env, url, headers}`; or crushrc `mcp add …` commands. `--data-dir` / `CRUSH_DATA_DIR` relocate data. Sessions: **SQLite `.crush/crush.db`** in the project (`--continue`/`--session` to resume) + `.crush/logs/crush.log` (`crush logs --follow`). Provider `base_url` exists in the provider JSON config (I saw the `providers` example with `api_key`; the exact base_url key name was not re-read in this pass but the JSON schema is `https://charm.land/crush.json`) — **PARTIALLY VERIFIED**.
Sources: `https://github.com/charmbracelet/crush/blob/main/docs/integrations/01-mcps.md`, `AGENTS.md` in the repo, everpod.ai guide 2026-11-30 (secondary, sessions paths).

**Detection.** `crush` binary; `.crush/` dir in repo (crush.db, crush.json, logs/), `~/.config/crush/crushrc`, `~/.crushrc`.

**Confidence.** High for hooks/MCP/config; medium for sessions/provider keys.

---

## 20. Warp (agent mode)

**Closed-source; verified only via docs.**
- Rules: `AGENTS.md` (default) or `WARP.md` (backwards compat; WARP.md wins when both exist) in repo root/current dir, plus best-effort subdirectory files; Global Rules via Warp Drive (stored in Warp's own store, not a file — **UNVERIFIED** path).
- MCP: configured via Settings UI/JSON snippet; Warp auto-discovers `~/.claude.json`, `.mcp.json`, `.codex/config.toml`.
- **Hooks exist only for "factories"** (Warp's orchestrated agent runs), configured only in factory definition files (`docs.warp.dev/factories/agent-hooks/`): Warp never scans repos or home dirs for hook files; hooks tighten-only (`allow` never bypasses Warp permission rules), `updated_input` is **denied** on pre-execution boundaries, prompt hooks are skipped with a warning. Env injected: `WARP_PROJECT_DIR`, `WARP_VERSION`, `WARP_HOOK_PROTOCOL_VERSION`, `WARP_RUN_ID`, `WARP_USER_EMAIL`, `WARP_CODE_REMOTE`. Default timeouts 30s/60s (max 600s), stdout capped 1 MiB.
- Base URL / model override: **UNVERIFIED** (no documented base-URL setting found).
Sources: `https://docs.warp.dev/agents/capabilities/rules/`, `https://docs.warp.dev/factories/agent-hooks/`, deployhq Warp guide 2026 (secondary).

**Detection.** `warp` app; `~/.warp/` (not read — **UNVERIFIED**).

---

## 21. Trae (ByteDance)

**Status.** Active (docs revamped; TraeCode and TraeWork merged into "the all-new TRAE" per the site banner).
- Rules: `.trae/rules/` (project, subdirectories supported, `.md`), global rules in IDE, `AGENTS.md` also honoured.
- **Hooks: `.trae/hooks.json`** (project) and a global hooks file (path **UNVERIFIED**; docs list a Global Hook row but the text was JS-rendered). Schema: `{"version":1,"hooks":{"<EventName>":[{"matcher":"<regex>","loop_limit":5,"hooks":[{"type":"command","command":"…","timeout":30}]}]}}`. `matcher` valid for `PreToolUse`, `PostToolUse`, `Notification`; `loop_limit` only for `Stop`. stdin payload common fields `session_id`, `cwd`, `hook_event_name`, `workspace_roots`; PreToolUse adds `tool_use_id`, `tool_name`, `llm_tool_name`, `tool_input`; PostToolUse adds `tool_response`. Output: `hookSpecificOutput.{permissionDecision, permissionDecisionReason, updatedInput, additionalContext}` for PreToolUse, `decision:"block"|reason|additionalContext` for PostToolUse (no output replacement). Exit 2 == deny.
- MCP: `.trae/mcp.json` (per a third-party doc) — **UNVERIFIED** primary.
Sources: `https://docs.trae.ai/ide/hook-configuration-reference` (content via search cache), `https://docs.trae.ai/ide/rules`, `https://docs.trae.cn/ide_hook-configuration-reference`.

**Confidence.** Medium-high (docs content retrieved indirectly).

---

## 22. Augment Code (Auggie CLI)

**Status.** `@augmentcode/auggie` 1.3.1 published 2026-12-20. Docs now brand the product "Cosmos" (`docs.augmentcode.com/cli/…` titled "Hooks - Cosmos") — a rename/rebrand I could not confirm elsewhere (**UNVERIFIED**).
- **Hooks** in `settings.json` files: `/etc/augment/settings.json` (immutable, highest), `<workspace>/.augment/settings.local.json`, `<workspace>/.augment/settings.json`, `~/.augment/settings.json`. Events: `PreToolUse`, `PostToolUse`, `Stop`, `SessionStart`, `SessionEnd`, `PromptSubmit`, `Notification`. `PreToolUse`/`PostToolUse` run synchronously and only `PreToolUse` can block; the others run in background. Handler: `{type:"command", command, args?, timeout (ms, default 60000), matcher}`; matcher regex, `mcp:*` special case. PreToolUse failure (timeout/crash) lets the tool run; exit 2 or `deny` blocks.
- Rules: `--rule` flag; `<workspace>/.augment/rules/` (`.md`/`.mdc`), `~/.augment/rules/`, `AGENTS.md`/`CLAUDE.md` up the tree, `.augment-guidelines`. Custom agents `.augment/agents/<name>.md` or `~/.augment/agents/`; system-prompt appendix `.augment/APPEND_SYSTEM.md`.
- MCP: `auggie mcp add <name> [-c command] [-t stdio|sse|http] [-u url]`; `auggie --mcp` exposes its codebase-retrieval over stdio.
Sources: `https://docs.augmentcode.com/cli/hooks`, `.../cli/rules`, `.../cli/integrations`, `.../cli/reference`, `.../cli/whats-new`.

**Confidence.** High for hooks/rules/MCP.

---

## 23. Agent SDKs and ACP — the "hook any harness" seam

**ACP (Agent Client Protocol).** JSON-RPC 2.0, client↔agent. Methods read in the schema: `fs/read_text_file` (client capability `fs.readTextFile`), `terminal/create`, `terminal/wait_for_exit`, `session/new`, `session/prompt`, `session/update` notifications, `session/load`. v1 and v2 schemas both published (`agentclientprotocol.com/protocol/v1/schema`, `/v2/schema`). A registry exists (`agentclientprotocol/registry`). Adapters seen: `claude-agent-acp`, `codex-acp`, `amp-acp`, `pi-acp`, `cursor-agent acp`. **ACP has no hook event of its own** — it carries prompts/tool calls/updates, so a BTK node acting as an ACP client can observe and rewrite prompts/updates/tool results in the relay. That is the general-purpose interception path for any ACP-speaking agent (Zed external agents, goose ACP providers, Agent Canvas).
Sources: `https://agentclientprotocol.com/protocol/v1/schema`, `/v2/schema`, goose `acp-providers.md`.

**Claude Agent SDK.** Programmatic hooks object: `hooks={"PreToolUse": [HookMatcher(matcher="Write|Edit", hooks=[callback])]}` for Python and TS (`@anthropic-ai/claude-agent-sdk`), event names like `PreToolUse`, `PostToolUse`, `Stop`, `SessionStart`; the docs table marks `PreToolUse` as "can block or modify". Package version `anthropics/claude-agent-sdk-python` v0.2.205 (2026-12-24). This is the same hook semantics as Claude Code, so an SDK-embedded agent inherits them.
Source: `https://code.claude.com/docs/en/agent-sdk/hooks.md` (fetched; GitHub release API for version).

---


## 24. Mistral Vibe, Pi / Oh My Pi, Hermes, Google Antigravity, OpenClaw, Kimi (rtk-adapter evidence)

These harnesses were not independently verified against vendor docs in this pass. They are included because `rtk-ai/rtk` (cloned 2027-01-01, v0.49.0 manifest / release tags v1.4.x) ships working adapters and their hook/config formats are visible in `hooks/README.md` and `hooks/<agent>/`. Treat the mechanisms as **likely** until a direct check.

| Harness | Mechanism seen in rtk adapter | Source |
|---|---|---|
| **Mistral Vibe** | Rust binary hook `rtk hook vibe`; entry `pre_tool` in `~/.vibe/hooks.toml`; input `hook_event_name: "pre_tool"`, `tool_name: "bash"`; output `hook_specific_output.tool_input` + `system_message`; exit 0 = no opinion | `rtk/hooks/README.md`, `rtk/hooks/vibe/` |
| **Pi / Oh My Pi** | TypeScript extension installed at `~/.pi/agent/extensions/` and `.omp/extensions/`; `tool_call` event, in-place mutation of the command | `rtk/hooks/pi/README.md` |
| **Hermes** | Python plugin (`pre_tool_call` hook) mutates `args["command"]` in place; 5-second default timeout (`RTK_HERMES_TIMEOUT`) | `rtk/hooks/hermes/README.md` |
| **Google Antigravity** | Rust binary hook `rtk hook antigravity`; `PreToolUse` plugin entry in `.agents/plugins/rtk/hooks.json` or `~/.gemini/config/plugins/rtk/hooks.json`; output `overwrite.CommandLine` | `rtk/hooks/antigravity/README.md` |
| **OpenClaw** | OpenClaw plugin (`openclaw plugins install ./openclaw`); TypeScript `openclaw/index.ts` | `rtk/README.md`, `rtk/openclaw/` |
| **Kimi (Kimi AI)** | Rules/instruction file only (prompt-level; no hook) | `rtk/README.md` support matrix |
| **Trae** | Also verified in section 15 (`.trae/hooks.json`, PreToolUse `updatedInput`); rtk ships a hook binary for it too | `rtk/hooks/README.md`, section 15 |

## 25. Cross-checks and second-pass notes

- **Codex**: the second pass confirmed the first pass — full hooks at `~/.codex/hooks.json` / `$CODEX_HOME/hooks.json` / `.codex/hooks.json` / inline `[hooks]` in `config.toml`; non-managed hooks are trust-gated (`/hooks`, or pass `--dangerously-bypass-hook-trust`). `PreModelRequest`/`PostModelRequest` are diagnostic only.
- **Gemini CLI**: the `settings.json` `hooks` key, `BeforeTool` / `AfterTool` / `BeforeModel` / `AfterModel` / `SessionStart` / `PreCompress` event names, `GOOGLE_GEMINI_BASE_URL`, and `GEMINI.md` + `context.fileName` were confirmed in both passes.
- **opencode**: V2 plugin API (`Plugin.define`, `ctx.tool.hook("execute.before"|"execute.after")`, `ctx.session.hook(...)`) is documented at `opencode.ai/docs/build/plugins/server`; session data is SQLite in `~/.local/share/opencode/opencode.db` (V1 JSON storage superseded). The exact table schema is not documented.
- **Kilo Code** replaced Roo Code; only TypeScript plugin hooks are available (open feature request for shell hooks, kilo-org/kilocode #15160).
- **Warp** hooks exist only for factory runs; `updated_input` is denied and prompt hooks are skipped, so Warp is detection/rules-only for BTK.

## Open questions / unverified items

- Cursor/Grok Build and Windsurf/Devin transcript on-disk layouts were not found on official pages. BTK should treat their session ingest as best-effort until a fixture is captured from a real install.
- Windsurf/Devin model base-URL override is undocumented; assume no proxy path there, use hooks/rules.
- Cursor hooks' `postToolUse` output rewrite is MCP-only; built-in shell output rewrite is unverified/absent. Confirm against a live capture before implementing.
- Continue CLI hooks exist in code but the docs page 404s; event names and config location unverified.
- Kiro, Qwen Code and Crush model/provider base-URL keys were not verified; only their hooks/storage were.
- Aider is effectively frozen (last release 2025-08-09) and has no hook system; its only seams are `--openai-api-base`, `--lint-cmd`/`--test-cmd`, `CONVENTIONS.md` and markdown histories.
- ACP has no dedicated hook events; the relay idea (intercept JSON-RPC prompts/tool updates) is an architectural option, not a vendor-documented hook.
- Version numbers are those observed on 2027-01-01 and will drift. Re-check the cited docs before coding an adapter.

## Source index

Primary docs and sources read (all fetched 2027-01-01): see each deep dive's "Confidence / sources" list. The repeated high-value sources are:

- Claude Code: `code.claude.com/docs/en/{hooks,settings,settings-reference,memory,mcp,sessions,cli-reference,skills,statusline,output-styles,claude-directory,env-vars,changelog,agent-sdk/hooks}.md`
- Codex: `developers.openai.com/codex/hooks/`, `developers.openai.com/codex/config-reference/`, `learn.chatgpt.com/docs/hooks.md`
- Gemini CLI: `geminicli.com/docs/hooks/reference/`, `geminicli.com/docs/cli/session-management/`, `github.com/google-gemini/gemini-cli`
- opencode: `opencode.ai/docs/{config,plugins,providers,instructions,mcp-servers,build/plugins,build/plugins/server,migrate-v1}.md`
- Grok Build / Cursor: `docs.grok.com/build/agents-window/hooks`, `.../features/hooks`, `.../agents-window/rules`, `.../agents-window/mcp`, `.../cli/reference`
- Devin Local / Windsurf: `docs.devin.ai/desktop/devin-local/customizations`, `docs.devin.ai/cli/extensibility/hooks/overview`
- Cline: `docs.cline.bot/{sdk/plugins,customization/cline-rules,mcp/mcp-overview}.md`, `github.com/cline/cline/.clinerules/hooks/README.md`
- Copilot: `docs.github.com/en/copilot/reference/hooks-reference`, `.../copilot-cli-reference/cli-config-dir-reference`
- rtk adapters: `github.com/rtk-ai/rtk` (`README.md`, `hooks/README.md`, `src/hooks/constants.rs`, `src/hooks/init/*`, `proxy/README.md`)
- Everything else: URLs listed in each deep dive.
