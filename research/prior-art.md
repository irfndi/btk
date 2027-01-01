# BTK prior art — verified landscape notes, 2027-01-01

Method: cloned and read `rtk-ai/rtk` (HEAD `44b8e1d`, 2027-01-01) source, README, hooks and proxy docs; read READMEs and metadata for the comparable tools; read primary provider docs for prompt caching, context editing, compaction and OpenTelemetry GenAI conventions. Every tool entry carries the source URL(s) actually fetched. Manifest versions and star counts are as of 2027-01-01 and will drift.

Confidence legend: **High** = read source code or a primary official doc; **Medium** = read the project README only (no source audit); **Low** = metadata/search snippet only; **UNVERIFIED** = could not confirm, stated explicitly.

## Executive summary for BTK

- **rtk is the closest incumbent and is no longer just a bash compressor.** At 92k stars it ships 100+ command filters, a 94-command CLI, hooks/plugins for ~18 harnesses, a pipeline engine (`rtk pipeline add github:user/repo`), a local ledger (`rtk gain`), and a **separate BUSL-1.1 `rtk-proxy` daemon** with compress-cache-retrieve (CCR) and `cache-align`. BTK must differentiate on: fully open single binary, proxy that works beyond Claude Code, memory+context layer, and corpus-driven verification. Copy its strengths (specialized filters, fail-open promises, `remember the original` recall, cache-stable rule validation), not its license split.
- **Prompt-cache safety is the sharpest engineering edge.** No gateway we found documents prefix-safe modification as a validated invariant; only rtk enforces cache-stable rules at pipeline-validation time (error E010). Anthropic explicitly warns that context editing / tool-result clearing invalidates cached prefixes, and opencode's plugin docs list the same pitfalls. BTK's proxy invariant ("only edit at cache-safe boundaries; accounting conservation") is genuinely new and should be Lean/TLA+-verified.
- **Hook-level compressors are a crowded, young field** (token-saver, context-mode, tamp, squeez, tokf). They are Python/Node and command-only; several are source-available but not permissively licensed. None combine exec + proxy + memory + corpus.
- **Memory is the most crowded layer** (claude-mem 124k★, mem0 71k★, Cognee, Honcho, Supermemory, Basic Memory, reference MCP memory). None is a local single binary with hook-driven capture across harnesses and cache-safe session-start injection. BTK's opening is a deterministic, local, human-editable store with adapters for the JSONL+SQLite transcript formats in `research/harnesses.md`.
- **Token accounting is straightforward to implement and hard to compare.** Anthropic exposes `cache_read_input_tokens` / `cache_creation_input_tokens`; OpenAI exposes `input_tokens_details.cached_tokens`; OTel GenAI names are still Development. ccusage already reads 20 agent sources — BTK must expose its own ledger plus a clear definition of "saved tokens" (bytes/4 estimate vs provider usage reconciliation).
- **No competitor auto-files deduped, redacted GitHub issues from a local ledger.** Sentry-style fingerprinting + `gh issue create` is the established pattern; implement opt-in, at-most-once reporting as a differentiator.

## 1. rtk-ai/rtk (Rust Token Killer) — in depth

Sources: cloned repo (https://github.com/rtk-ai/rtk, default branch `develop`, HEAD 2027-01-01 13:42 +0100, tagged `dev-1.5.0-rc.751`), `README.md`, `Cargo.toml`, `install.sh`, `src/lib.rs`, `src/hooks/constants.rs`, `src/hooks/init/*.rs`, `src/core/{tracking,config,constants,user_dirs,retriever,tee}.rs`, `engine/src/methods/mod.rs`, `proxy/src/{config,settings,main}.rs`, `proxy/README.md`, `docs/guide/proxy/*.md`, `docs/guide/getting-started/configuration.md`, `docs/guide/pipelines/writing-pipelines.md`, `CONTRIBUTING.md`. GitHub API: `https://api.github.com/repos/rtk-ai/rtk`, `.../releases/latest`.

### 1.1 What it is, status, version
- "The cost reduction engine for AI coding agents" / "Rust Token Killer": CLI command-output compressor + hook installer, plus optional local proxy daemon and a pipeline engine. **High**
- Repo created 2026-01-22; 92,083 stars, 5,991 forks at 2027-01-01; 1,782 open issues; default branch `develop`. **High**
- Latest stable GitHub release: **v1.4.0, published 2026-12-16** (assets: `rtk-<target>`, `rtk-oss-<target>`, `.rpm`/`.deb`, `checksums.txt`). Pre-release tags flowing daily: `dev-1.5.0-rc.751` (2027-01-01), `dev-1.4.1-rc.750` (2026-12-31). **High**
- Version discrepancy worth flagging: on `develop` at 2027-01-01, `Cargo.toml` and `.release-please-manifest.json` still say `version = "0.49.0"` while GitHub releases are at v1.4.x. Either the release scheme diverged or the manifest is stale. **High (observed), unexplained.**
- Language/deps: Rust, edition 2024, `rust-version = "1.91"`. Cargo workspace members: `.`, `text`, `engine`, `plugin`; `proxy/` is a **separate workspace, not a member**, with its own Cargo.lock (tokio/axum kept out of CLI dep graph). Key deps seen in Cargo.toml: `clap`, `serde`, `rusqlite`, `reqwest`, `flate2`, `sha2`, `dirs`. Proxy crate: axum/tokio/reqwest. **High**
- Licensing: three editions. `rtk` binary = Apache-2.0 CLI **linking** `rtk-engine` (BUSL-1.1, Additional Use Grant for use inside `rtk`); `rtk-oss` = Apache-2.0 only (no engine); `rtk-proxy` = separate BUSL-1.1 binary (converts to Apache-2.0 on 2030-09-09). README: "production use is free", resale/hosted service restricted. **High**

### 1.2 Install UX (install.sh)
- `install.sh` (fetched, 7.8 KB): `curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh`. Detects OS (`linux|darwin|windows`) and arch (`x86_64|aarch64`), maps to target triples (`x86_64-unknown-linux-musl`, `aarch64-apple-darwin`, `x86_64-pc-windows-msvc`, renames Windows archive to `.zip`/`rtk.exe`). **High**
- Env vars in installer: `RTK_EDITION=oss` (asset prefix `rtk-oss`), `RTK_INSTALL_DIR` (default `~/.local/bin`), `RTK_VERSION` (pin). Verifies against release `checksums.txt`. Latest version resolved from `/releases/latest` redirect, REST API fallback. **High**
- Other channels (README): `brew install rtk`, `winget install rtk-ai.rtk`, `cargo install --git <url> rtk` (package must be named because of the proxy bin), prebuilt zips, RPM/deb. **Medium**
- After install: `rtk init -g` (interactive multi-agent menu + pipeline picker) or `rtk init -g --agent claude` / per-agent flags. `--dry-run` supported. **High**

### 1.3 Command surface
`src/lib.rs` `enum Commands` has **94 variants** (verified by parsing the enum): Ls, Tree, Read, Smart, Git, Gh, Glab, Aws, Psql, Pnpm, Err, Test, Json, Deps, Env, Find, Diff, Log, Dotnet, Docker, Kubectl, Oc, Summary, Grep, Rg, AstGrep, Init, Wget, Wc, Gain, Pipeline, Methods, Plugins, Tasks, CcEconomics, Config, Jest, Vitest, Ctest, Prisma, Tsc, Ng, Next, Nix, Lint, Prettier, Format, Playwright, Cargo, Npm, Npx, Bun, Bunx, Curl, Discover, Session, Telemetry, LlmProxy (alias `proxy`), Learn, Run, Bypass, Recall, Pipe, Trust, Untrust, Verify, Ruff, Sqlfluff, Pytest, Mypy, Php, Phpunit, Phpstan, Pest, Paratest, Ecs, Pint, Phpt, Rake, Rubocop, Rspec, Pip, Uv, Deno, Go, Sbt, Gt, GolangciLint, Gradlew, Mvn, Mvnd, HookAudit, Rewrite, Hook. **High**
- Meta commands that never fall back to raw exec (RTK_META_COMMANDS): gain, discover, learn, init, config, bypass, proxy, recall, run, hook, hook-audit, pipe, cc-economics, verify, trust, untrust, session, rewrite, telemetry, smart, deps, json, llm-proxy, pipeline, methods, tasks, plugins, test, format, err, summary. **High**
- `rtk gain` family: `rtk gain`, `--graph`, `--history`, `--daily`, `--all --format json`; `rtk discover`, `rtk session`, `rtk cc-economics`. README explicitly states token counts are estimated as **bytes / 4**. **High** (README + `rtk-text::estimate_tokens`)
- `rtk init` flags (`src/lib.rs` Init struct): `-g/--global`, `--opencode`, `--gemini`, `--agent <AgentTarget>`, `--show`, `--claude-md`, `--hook-only`, `--auto-patch`, `--no-patch`, `--trust-filters`, `--no-trust-filters`, `--uninstall`, `--codex`, `--copilot`, `--dry-run`, `--pipeline <NAME>`. **High**
- Other harness flags exist for `--agent` enum (claude, cursor, vibe, droid, trae, windsurf, cline, kilocode, antigravity, kimi, hermes, pi, omp, etc. — README table lists 18 tools). **High**

### 1.4 `rtk init` writes — exact files and hook JSON
Constants (`src/hooks/constants.rs`): `PRE_TOOL_USE_KEY="PreToolUse"`, `POST_TOOL_USE_KEY="PostToolUse"`, `SESSION_START_KEY="SessionStart"`, `BEFORE_TOOL_KEY="BeforeTool"`, `CLAUDE_HOOK_COMMAND="rtk hook claude"`, `CODEX_HOOK_COMMAND="rtk hook codex"`, `CURSOR_HOOK_COMMAND="rtk hook cursor"`, `TRAE_HOOK_COMMAND="rtk hook trae"`, `DROID_HOOK_COMMAND="rtk hook droid"`, `VIBE_HOOK_COMMAND="rtk hook vibe"`, `CLAUDE_PRE_MATCHER="Bash"`, `TRAE_RUN_COMMAND_MATCHER="RunCommand"`. **High**
- **Claude Code**: `~/.claude/settings.json` (global) or `<project>/.claude/settings.local.json` (project). Hook entry shape (`insert_hook_entry`):
  `{"hooks": {"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "rtk hook claude"}]}]}}`.
  When the active pipeline uses post-hook rules, also registers `PostToolUse` with a composed matcher (`claude_matcher()` maps pipeline subjects to tool names: Shell→Bash, Read→Read, Write→Write, Edit→Edit, Search→Grep|Glob, Web→WebFetch|WebSearch, Subagent→Task|Agent, Mcp→mcp__.*). Writes `~/.claude/RTK.md` and references it from `~/.claude/CLAUDE.md` as `@RTK.md`; project init writes a block into `./CLAUDE.md`. Backs up existing settings to a `.bak` sibling, atomic write. Proxy setup additionally writes `env.ANTHROPIC_BASE_URL` into settings.json and adds `extends = "rtk:proxy"` to the user pipeline. **High**
- **Codex**: `~/.codex/hooks.json` (global) or `./.codex/hooks.json` (project) with `PreToolUse` + `CLAUDE_PRE_MATCHER` (`Bash`) + `rtk hook codex`; writes `AGENTS.md` reference + `RTK.md` with ownership marker `<!-- rtk-owned: ... -->`. **High**
- **Cursor**: `~/.cursor/hooks.json`: `{"version":1, "preToolUse":[{"command":"rtk hook cursor","matcher":"Shell"}]}` (lowercase `preToolUse`, flat entry). **High**
- **Gemini CLI**: `~/.gemini/settings.json` → `hooks.BeforeTool` array with `{"matcher":"run_shell_command","hooks":[{"type":"command","command":<hook cmd>}]}`; writes `~/.gemini/GEMINI.md`; installs `~/.gemini/hooks/rtk-hook-gemini.sh`. **High**
- **GitHub Copilot**: `.github/hooks/rtk-rewrite.json` = `{"version":1,"hooks":{"PreToolUse":[{"type":"command","command":"rtk hook copilot","cwd":".","timeout":5}]}}`; upserts `<!-- rtk-instructions v2 -->` block into `.github/copilot-instructions.md`; also supports `~/.copilot` (`COPILOT_HOME` env). **High**
- **OpenCode**: plugin file `~/.config/opencode/plugins/rtk.ts` (`OPENCODE_PLUGIN_FILE`), minimum OpenCode 1.18.29. **High**
- **Pi / Oh My Pi**: `~/.pi/agent/extensions/rtk.ts`. **High**
- **Hermes**: plugin (`hooks/hermes/rtk-rewrite/`, `plugin.yaml`, `__init__.py`). **High**
- **Rules-file agents**: Windsurf, Cline/Roo, Kilo Code, Google Antigravity, Kimi AI get instruction/rules files, not hooks (README). **Medium**
- Hooks dir also ships scripts: `hooks/claude/rtk-rewrite.sh` (legacy; native `rtk hook claude` since v0.37.2), `hooks/cursor/rtk-rewrite.sh`, etc. **High**

### 1.5 Compression model
- Two crates: `src/cmds/*` (per-command Rust filters; files for git, gh, glab, js/npm/tsc/vitest, python/ruff/pytest, rust/cargo, go, ruby, jvm, php, dotnet, cloud, system) and `src/filters/*.toml` (user/project custom filter TOML, e.g. ansible-playbook, make, jq, ollama, etc.). **High**
- Engine (`engine/src/methods/`) methods, frozen vocabulary: `ansi`, `base64-elide`, `toon`, `minify-json`, `web-md`, `md-slim`, `truncate`, `grep-group`, `lockfile`, `progress`, `dedup`, `cap`, `shape`, `rle`, `strip-line-numbers`. Built-in chains (`engine/src/methods/mod.rs`):
  - `term`: `[ansi, progress, dedup, base64-elide, cap]`
  - `json`: `[base64-elide, toon]`
  - `web`: `[ansi, base64-elide, web-md, toon, md-slim]`
  - `matches`: `[grep-group]`
  - `lockfile`: `[lockfile]`
  (Built-in chains are conversion-only, no truncation; `cap` is tail-biased and the one lossy step on term.) **High**
- Three promises (README): never blocks (filter failure → raw output, exit code passed through); never worse (never prints more than command did; `estimate_tokens(&composed) > estimate_tokens(raw)` guard in posthook.rs); nothing hidden (cut output says where the full version is; `rtk bypass` runs unfiltered still tracked). Guards in pipeline: `never_worse = true`, `min_size = 512`. **High**
- Full-output recovery (`src/core/retriever.rs`): `RecoveryMode` = `sqlite` (default) | `tee` (legacy files) | `disabled`. Defaults: `max_entry_bytes=10 MiB`, `max_entries=200`, `retention_days=30`, gzip compression, tee `max_files=20`, `max_file_size=1 MiB`, `tee_on_success=false`. SQLite recall store is content-addressed (SHA-256, 16 hex chars) in `recall.db` (`RECALL_DB`), default `~/.local/share/rtk/recall.db`. `rtk recall` retrieves; `rtk tee` legacy. **High**
- Custom filters TOML (`.rtk/filters.toml`): keys seen in template — `[filters.<name>]`, `description`, `match_command` (regex), `strip_ansi`, `strip_lines_matching`, `max_lines`, `on_empty`; `schema_version = 1`. **High**

### 1.6 Pipelines
- File locations (docs): built-ins (`rtk:default`, `rtk:posthook`, `rtk:proxy`, `rtk:delegate-reads`, `rtk:verbatim-diffs`, `rtk:terse`), `~/.config/rtk/pipeline.toml`, `~/.config/rtk/pipelines/*.toml`, project `.rtk/pipeline.toml` + `.rtk/pipelines/*.toml` (trust-gated). Load order built-ins → user → project, later wins. **High**
- Schema: `schema_version = 1`; sections `[pipeline]` (`name`, `extends`, `enabled`, `rtk_min`), `[[hook.before_tool.<subject>]]`, `[[hook.after_tool.<subject>]]`, `[[proxy.request.<part>]]`, `[[directive]]`, `[method.<name>]`, `[classifier.<name>]`, `[task.<name>]`, `[upstream.<name>]`, `[override.<name>]`, `[guards]`, `[dependency.<name>]`. Subjects: shell, read, write, edit, search, web, subagent, mcp, any. **High**
- `rtk:default` built-in: rewrite shell commands (`action="rewrite"`), `[[proxy.request.tool_result]] normalize` with `use=["ansi","progress","dedup"]`; guards. **High**
- `rtk pipeline add github:user/repo` installs shared pipelines; `rtk pipeline share publish`; `rtk pipeline validate` (cache-stability errors E010, warnings W016/W017). **High**
- Dependency recipes (`[dependency.<name>]`): npm pinned package + integrity + lock, `run`, `listen`, `env`; installed by `rtk init` into `dependencies/<name>` as a user service (launchd/systemd). **High**

### 1.7 `rtk gain` telemetry / ledger
- Local SQLite ledger. `src/core/tracking.rs` doc comment says `tracking.db`; **actual code** (`get_db_path`) and docs use **`history.db`**: Linux `~/.local/share/rtk/history.db`, macOS `~/Library/Application Support/rtk/history.db`, Windows `%APPDATA%\rtk\history.db`. Override order: env `RTK_DB_PATH` > config `[tracking] database_path` > default. (Stale doc-comment is a trap.) **High**
- SQLite tables (migrations in tracking.rs): `commands`, `parse_failures`, `hook_decisions`, `classifier_cache`, `engine_attribution`, `recall_events`. Retention `history_days=90` default. **High**
- Telemetry: anonymous ping **off by default**, opt-in via `rtk telemetry enable`; env `RTK_TELEMETRY_DISABLED`; no command/file content. **Medium/High** (README + telemetry.rs refs)
- Proxy has its own usage DB: `~/.config/rtk/llm-proxy/rtk-proxy.db` (default, `RTK_PROXY_DB`), plus CCR content store `rtk-proxy-memory.db` (`RTK_PROXY_ICM_DB`), TTL 7 days (`icm_ttl_secs`). `rtk gain` reads both command and proxy ledgers. **High**

### 1.8 Config
`~/.config/rtk/config.toml` (Linux). Sections: `[tracking]` (enabled, history_days, database_path), `[display]` (colors, emoji, max_width, pro_hint), `[filters]` (ignore_dirs, ignore_files), `[retriever]` (mode, max_entry_bytes, max_entries, retention_days, compression, database_path, tee_*), `[telemetry]` (enabled), `[hooks]` (exclude_commands, transparent_prefixes, suppress_hook_warning, wrap_fish_scripts), `[limits]`, `[awareness]` (level: default|high|full). Env vars seen in source: `RTK_DISABLED`, `RTK_DB_PATH`, `RTK_CONFIG_DIR`, `RTK_DATA_DIR`, `RTK_TEE_DIR`, `RTK_RECALL_DB`, `RTK_TELEMETRY_DISABLED`, `RTK_PRO_HINT`, `RTK_NO_TRACK`, `RTK_TRUST_PROJECT_FILTERS`, `RTK_NO_TOML`, `RTK_PROXY_BIND`, `RTK_PROXY_CONFIG`, `RTK_PROXY_ANTHROPIC_UPSTREAM`, `RTK_PROXY_OPENAI_UPSTREAM`, `RTK_PROXY_CCR`, `RTK_PROXY_CACHE_ALIGN`, `RTK_PROXY_DB`, `RTK_PROXY_ICM_DB`, `RTK_PROXY_RELAY_BORROWING`, `RTK_PROXY_MODELS_TOML`, `RTK_DELEGATE_READS`, `RTK_TERSE`, `RTK_VERBATIM_DIFFS`, `RTK_POSTHOOK`, `RTK_INIT_PROJECTS`, `RTK_SUPPRESS_HOOK_WARNING`, `RTK_HOOK_AUDIT`, `RTK_AUDIT_DIR`, `RTK_TEE`, `RTK_RECALL`, etc. (grep of `RTK_*` in repo). **High**

### 1.9 Proxy daemon (rtk-proxy)
Source: `proxy/README.md`, `proxy/src/config.rs`, `proxy/src/settings.rs`, `proxy/src/main.rs`, `docs/guide/proxy/{overview,compression,configuration}.md`. **High**
- Default bind `127.0.0.1:8080` (`RTK_PROXY_BIND`); separate binary (BUSL). Talks Anthropic dialect `/v1/messages` and OpenAI `/v1/chat/completions` (measured, **not compressed**). Anthropic transforms only.
- Config precedence CLI flag > env > config file > default; file via `RTK_PROXY_CONFIG`, else `./rtk-proxy.toml`, else `/etc/rtk-proxy/rtk-proxy.toml`.
- Config fields / settings keys: `bind`, `anthropic_upstream` (default `https://api.anthropic.com`), `openai_upstream` (default `https://api.openai.com`), `ccr` (default true = permission, runs only when a rule names it), `cache_align` (boot-only), `normalize` (boot-only), `engine_methods`, `compression` (off|light|balanced|aggressive; off default), `pixel_compress` (experimental), `relay_borrowing`, `db`, `icm_db`, `icm_ttl_secs` (7d default), `upstream_timeout_secs` (600), `upstream_retries` (2).
- HTTP endpoints: `POST /v1/messages`, `POST /v1/chat/completions`, `GET /health`, `GET /stats/summary`, `GET /stats/by-compression`, `GET|PUT /admin/settings` (PUT requires `x-rtk-proxy` header and cannot set upstreams), `POST /admin/shutdown` (needs `x-rtk-proxy`), `/v1/messages/*` relayed verbatim, everything else 404 JSON `routing_unknown`. Request body cap 64 MB. Attribution headers `x-rtk-session`, `x-rtk-project`. No PID file; CLI is HTTP client.
- Compression in proxy: `normalize` (ansi/progress/dedup on every tool result), `cache-align` (places breakpoint only if client set none — Claude Code sets its own), user `proxy.request.tool_result` rules restricted to **cache-stable** methods/conditions (E010 otherwise). `Read` results never rewritten. Methods whose only recovery is recall (cap, toon, minify-json, rle, grep-group, truncate) are skipped in proxy (W016).
- CCR (Compress-Cache-Retrieve): rule named `ccr` with `when = { tokens_gt = 1500 }`, replaces big tool result with marker `[rtk-proxy: compressed N tokens — call rtk_retrieve("<id>") ...]`, injects `rtk_retrieve` tool answered in-request from `rtk-proxy-memory.db` (7-day retention). `retire-pointer` for Write/Edit bodies (`retire-writes` rule, floor 400 tokens).
- `rtk claude` launcher: starts daemon if needed, sets `ANTHROPIC_BASE_URL=http://127.0.0.1:8080`, execs claude; only Claude is wired for base-url launch. `rtk llm-proxy setup|start|status|stats|stop|config|service`, `--env` prints export line. SessionStart hook is a keep-alive only. Proxying Claude Code breaks Claude Remote Control (docs).

### 1.10 Tests / build
`CONTRIBUTING.md`: `cargo fmt --all --check && cargo clippy --all-targets && cargo test`; modules have `#[cfg(test)] mod tests`; snapshot tests for filters; integration tests marked `#[ignore]` (`cargo test --ignored`). Tests isolate user dirs via `test_isolation` (no touching developer home). Proxy tests: `cargo test --manifest-path proxy/Cargo.toml` (unit + functional + real-binary smoke). CI: security check, semgrep, test jobs. **High**

### 1.11 Gaps vs BTK's four layers
- **Exec**: strong (100+ command filters, hook rewrite, custom TOML filters). **Local-first**: yes. **Fail-open**: yes (explicit).
- **Proxy**: exists but separate BUSL binary, Anthropic-only transforms (OpenAI measured only), one daemon per user, no provider routing beyond upstreams, no built-in prompt-cache optimizer beyond breakpoint alignment.
- **Memory + context**: no durable cross-session memory layer (CCR store is 7-day tool-output cache only), no compaction hooks, awareness files are static instruction text.
- **Adapters + corpus**: 18 harness adapters (hooks/plugins/rules), pipelines shareable via `rtk pipeline add github:...`; no auto-issue/corpus feedback loop (no crash reporting to GitHub issues).
- Not written in Blood; no Lean/TLA+ verification; token estimation is `bytes/4` only.

---

## 2. Command-output compressors / wrappers (verified)

Sources: each repo README fetched 2027-01-01 + GitHub API metadata.

| Tool | What it does | Hook mechanism (exact) | Install UX | License / stars / pushed | Gaps vs BTK |
|---|---|---|---|---|---|
| **ppgranger/token-saver** (178★, Apache-2.0, pushed 2026-12-28) | 36 specialized processors (git, pytest, npm, cargo, terraform, kubectl, docker, env-redact, …), content-aware compression 60–99%; critical-line recovery; secret redaction | Claude Code **PreToolUse** hook rewrites Bash commands to `/path/to/hook-python wrap.py '<cmd>'` (executes + compresses); Antigravity CLI **AfterTool** replaces via `{"decision":"deny","reason":"<compressed>"}` | `/plugin install token-saver`; `python3 install.py --target claude|antigravity|both` copies to `~/.token-saver/`, `~/.claude/plugins/cache/...`, registers in `installed_plugins.json`; CLI `token-saver stats|benchmark|explain|compress|show|mcp` | Command-only (no proxy, no memory), Python (not single binary), local SQLite stats, MCP surface via `token-saver mcp` |
| **mksglu/context-mode** (45,555★, ELv2 source-available, pushed 2027-01-01) | Keeps tool output out of context: sandbox execution (`ctx_execute`), SQLite FTS5 index, `ctx_search`, `ctx_resume` after compaction; per-project `context.db` under `~/.context-mode`; hooks+ MCP + skills | `SessionStart` opens DB, `PreToolUse` denies big Read/WebFetch/curl and names the `ctx_*` call, `PostToolUse` replaces output over 4 KiB, compaction journal; hook always exits 0 and logs to `~/.context-mode/hook-errors.log` | Native per-agent installs (`claude plugin install context-mode@context-mode`, `gemini extensions install ...`, etc.) + `context-mode setup`; Node ≥ 24.15; 11 agents | No LLM proxy; hosted Gateway separate; ELv2; not a compressor of shell output per se (sandbox + index) |
| **sliday/tamp** (102★, no license file, pushed 2026-12-01) | Local proxy on `localhost:7778`; 10 default compression stages (cmd-strip, minify, toon, whitespace, llmlingua, dedup, diff, read-diff, prune); opt-in stale-inputs/stale-images/graph/br-cache/disclosure/bm25-trim | Point agent base URL at proxy: Claude `~/.claude/settings.json` `ANTHROPIC_BASE_URL`; Codex `~/.codex/config.toml` provider; OpenCode `~/.config/opencode/opencode.json` provider baseURL; Cursor, Kimi, VS Code | `claude plugin install tamp@sliday` (auto-start, does not route); `npm install -g @sliday/tamp`; `tamp install-service` (launchd/systemd); `tamp init` writes `~/.config/tamp/config`; env `TAMP_LEVEL`, `TAMP_STAGES`, `TAMP_COMPRESSION_PRESET`, `TAMP_OUTPUT_MODE` | No memory; no license; LLMLingua sidecar optional (uv); stale-inputs invalidates cache (opt-in) |
| **claudioemmanuel/squeez** (270★, Apache-2.0, pushed 2026-12-29) | Hook-based compressor, 41-rule pack + DSL, reversible (`squeez_retrieve`), session memory, MCP server (18 tools), adaptive intensity; single static Rust binary | Wraps bash via hooks in 7 hosts (Claude Code, Copilot CLI, OpenCode, Gemini CLI, Codex CLI, Pi, Hermes); hard limits via host hooks on Read/Grep/MCP; `squeez setup` registers hooks it detects | `curl install.sh | sh`, `npm install -g squeez`, `cargo install squeez`; binary `~/.claude/squeez/bin/squeez`; `squeez config.ini`; `squeez doctor` | No proxy; no prompt-cache handling; memory is session-scoped stash; Codex Read/Grep hooks still soft |
| **mpecan/tokf** (206★, MIT, pushed 2027-01-01) | Config-driven TOML filter library (cargo, npm, pnpm, test runners, etc.) + generic `tokf err|test|summary`; rewrite config `.tokf/rewrites.toml` | Claude Code `PreToolUse` hook; Gemini `BeforeTool` in `.gemini/settings.json`; Cursor `.cursor/hooks.json`; Codex `.codex/hooks.json` (PreToolUse; Codex ≥0.131 supports `updatedInput`) + skills | `brew install mpecan/tokf/tokf`, `cargo install tokf`, `tokf setup`, `tokf hook install --global [--tool opencode|codex]` | Command-only; no proxy/memory; filter authoring is manual TOML |

Other relevant verified behavior:
- **Anthropic context editing** (beta header `context-management-2025-06-27`): server-side strategies `clear_tool_uses_20250919` (clears oldest tool results when threshold crossed; `clear_tool_inputs`; `keep`; `clear_at_least`) and `clear_thinking_20251015` (`keep`). Docs explicitly note tool-result clearing **invalidates cached prompt prefixes**; `clear_at_least` amortizes. Source: https://platform.claude.com/docs/en/build-with-claude/context-editing **High**
- **Anthropic compaction** (2026): on-demand compaction beta header `compact-2026-09-04` with top-level `compaction` parameter; compaction-at-threshold and "your own summarizer" alternatives; see https://platform.claude.com/docs/en/build-with-claude/compaction **High**
- **OpenAI context management**: Responses API `context_management` with `compact_threshold` enables server-side compaction (returns encrypted `compaction` item; works with `store=false`); `keep-prefix-unchanged` guide. Source: https://developers.openai.com/api/docs/guides/context-management.md **High**

---

## 3. LLM API gateways relevant to a local harness proxy

| Gateway | Install | License / stars | Anthropic `/v1/messages` | Prompt cache handling | Notes |
|---|---|---|---|---|---|
| **LiteLLM** (BerriAI/litellm, 66,508★) | `pip install litellm`, `litellm --model ...`, Docker `-stable` tags, requirement: Postgres for spend logs | repo API license `NOASSERTION` (docs say MIT core; verify before reuse) | `/v1/messages` supported endpoint (docs.litellm.ai/docs/anthropic_unified), Anthropic provider | Separate prompt-caching guide; response caching (Redis/semantic) is not prefix caching; passthrough of Anthropic `cache_control` not verified from source → **UNVERIFIED** | Spend tracking table `LiteLLM_SpendLogs` (api_key hash, user, team_id, model, spend…), virtual keys, `max_budget`/`budget_duration`, `x-litellm-response-cost` header; huge feature surface |
| **claude-code-router** (musistudio, 38,786★, MIT) | Desktop app, `npm install -g @musistudio/claude-code-router@latest` (Node 22+), `ccr ui`; Docker compose | MIT | Supports OpenAI Chat/Responses, Anthropic Messages, Gemini; gateway default `127.0.0.1:3456`, management `3458`; agents launched via profiles | Not documented as cache-aware → **UNVERIFIED** | 2027 rewrite: config moved from `~/.claude-code-router/config.json` to `config.sqlite` (legacy JSON only a migration source) on mac/Linux, `%APPDATA%\claude-code-router` Windows; request logs with provider/model/latency/tokens/cost; providers, key pools, fallbacks, ToolHub |
| **Portkey** (Portkey-AI/gateway, 13,584★, MIT, pushed 2026-11-20) | `npx @portkey-ai/gateway`, Docker, or hosted; SDK config object for routing/guardrails | MIT | Anthropic listed as supported provider (README table) | Not verified → **UNVERIFIED** | Routing configs, guardrails, MCP gateway, enterprise deployment |
| **Helicone** (6,338★, Apache-2.0, pushed 2026-12-20) | Change `baseURL` to `https://ai-gateway.helicone.ai` (or self-host `docker compose` with Supabase + ClickHouse) | Apache-2.0 | Provider support via gateway; Anthropic listed | Observability-first, not compression | LLM observability/cost API (300+ models pricing DB) |
| **Bifrost** (maximhq/bifrost, 10,795★, Apache-2.0) | `npx -y @maximhq/bifrost` or `docker run -p 8080:8080 maximhq/bifrost`; web UI; JSON config with env var refs | Apache-2.0 | Explicit drop-in: Anthropic SDK `base_url = "http://localhost:8080/anthropic"` | Semantic caching feature; prompt-cache passthrough not verified → **UNVERIFIED** | OpenAI-compatible API, 23+ providers, failover, virtual keys, budgets, MCP gateway |
| **TensorZero** (11,704★, Apache-2.0, pushed 2026-06-11) | Docker gateway container; config per function; SDK | Apache-2.0 | Anthropic provider guide exists | Inference caching (gateway-level), not prompt-cache breakpoints | Rust <1ms overhead; observability stored in your DB; last push 2026-06-11 looks ~7 months stale for late 2026 → flag |

Sources: each repo README (fetched), https://docs.litellm.ai/docs/anthropic_unified, https://docs.litellm.ai/docs/proxy/cost_tracking, https://docs.litellm.ai/docs/proxy/caching, https://raw.githubusercontent.com/musistudio/claude-code-router/main/docs/src/content/docs/en/guides/install.md and `.../agent-profile.md`.

Key takeaway for BTK: every major gateway supports the Anthropic Messages dialect or Anthropic as a provider; none of the ones I read documents **prefix-preserving prompt-cache modification** as a first-class, validated feature the way rtk's `proxy.request` cache-stability rules (E010) do.

---

## 4. Prompt cache + context compaction

### 4.1 Anthropic prompt caching (primary docs, 2027)
Source: https://platform.claude.com/docs/en/build-with-claude/prompt-caching.md **High**
- Opt in with `cache_control` (`{"type":"ephemeral"}` or `ttl: "1h"`); up to **4 explicit breakpoints**; automatic caching = top-level `cache_control` field (moves breakpoint to last cacheable block); cannot mix conflicting TTL/auto if 4 breakpoints already used (400).
- Covered prefix order: `tools` → `system` → `messages`.
- Minimum cacheable prompt length by model: **1,024 tokens** (Opus 4.8, 4.1, Sonnet 5, Sonnet 4.6); **2,048** (Mythos Preview, Opus 4.7); **4,096** (Opus 4.6, 4.5, Haiku 4.5). Below minimum → processed, not cached, no error.
- **20-block lookback window**; consecutive `tool_use` blocks count as one position.
- Usage fields: `cache_creation_input_tokens`, `cache_read_input_tokens`; total input = `cache_read + cache_creation + input_tokens`; `cache_creation` breakdown object.
- Pre-warm requests incur cache-write charge, zero output tokens billed.

### 4.2 Claude Code hooks / auto-compact
Source: https://code.claude.com/docs/en/hooks.md **High**
- Hook lifecycle includes per-session `SessionStart`, `SessionEnd`; per-turn `UserPromptSubmit`, `Stop`, `StopFailure`, `Interrupt`; tool `PreToolUse`, `PermissionRequest`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `SubagentStart`/`SubagentStop`, `TaskCreated`/`TaskCompleted`; context management `PreCompact`, `PostCompact` (matcher: `manual` | `auto`); plus `Notification`, `ConfigChange`, `InstructionsLoaded`, `CwdChanged`, `FileChanged`, `DirectoryAdded`, `WorktreeCreate`/`WorktreeRemove`, etc.
- `SessionStart` matchers: `startup`, `resume`, `clear`, `compact`, `fork`; `SessionEnd`: `clear`, `resume`, `logout`, `prompt_input_exit`, `other`.
- Hook config shape (documented): `{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"..."}]}]}}`. Hook input carries `agent_id`/`agent_type` inside subagents. (Matches what rtk writes.)

### 4.3 Third-party compactors (verified)
- **u-ichi/compact-plus** (Claude Code + Codex plugin): uses documented `PreCompact` hook to back up transcript and write a 10-section state file via LLM (`claude -p` default, `codex exec` fallback), then injects state/plan via `additionalContext` on `SessionStart(source=compact)`. Install: `claude plugin marketplace add u-ichi/compact-plus --scope user; claude plugin install compact-plus@compact-plus`; Codex: `codex plugin marketplace add ...`. Source: README (High).
- **9thDuck/claude-apcc** (Claude Code hooks, one file `hooks/apcc.mjs`): hooks `UserPromptSubmit`+`PostToolUse` (nudge), `PreToolUse` (gate when near compaction unless saved), `Stop` (marker), `PreCompact` (record persist status + user messages verbatim, 0600, never blocks), `SessionStart` (restore recovery contract). Sets `autoCompactWindow` (e.g. 180000) in Claude settings; saves state as Beads notes (needs `bd`) or `.opencode/context/`. Env: `APCC_CC=0`, `APCC_PERSIST_THRESHOLD_TOKENS`, `APCC_GATE_ALLOW_TOOLS`, `APCC_CC_STATE_DIR`, `APCC_CC_UNTRACKED`. Install: `claude plugin marketplace add 9thDuck/claude-apcc; claude plugin install apcc@apcc` or `node scripts/install.mjs`. Author notes cost estimate is model-based, not measured. Source: README (High).
- **Cognee plugin** (topoteretes): Claude Code plugin (`claude plugin marketplace add topoteretes/cognee-integrations; claude plugin install cognee-memory@cognee`) and Codex plugin with `codex features enable hooks` / `[features] hooks = true`; each turn goes to session memory, lessons distilled and re-injected next session. Source: cognee README (Medium).
- **claude-mem**: compresses session observations with AI and injects relevant context back; hooks `SessionStart` (context injection + worker start), `UserPromptSubmit`, `PostToolUse` (save observation), `Stop` (summary generation), `SessionEnd` (cleanup); worker service; data in `~/.claude-mem`. Source: https://docs.claude-mem.ai/hooks-architecture (High-ish, docs HTML).

### 4.4 Prompt-cache proxies / cache injection tools
- **montevive/autocache** (176★, MIT, pushed 2026-12-11): "Intelligent Anthropic API Cache Proxy" — transparent drop-in that injects `cache-control` fields into Claude API requests; works with n8n/Flowise/Make/LangChain/LlamaIndex. Source: GitHub description + README metadata (Low/Medium).
- **cnighswonger/claude-code-cache-fix** (451★, license NOASSERTION, pushed 2026-12-15): fixes a Claude Code prompt cache regression causing up to 20× cost increase on resumed sessions. (Medium; license unclear.)
- **Aditya-Tripuraneni/CacheLane** (23★, Apache-2.0, pushed 2026-07-23) — metadata only (**Low**).
- **rtk cache-align / cache-stable rules** and **Tamp** (see above) are the two production approaches I verified that explicitly reason about not breaking the cached prefix.

### 4.5 LLMLingua
- microsoft/LLMLingua (7,189★, MIT, pushed 2026-11-30): LLMLingua / LongLLMLingua / LLMLingua-2; `pip install llmlingua`; small LM (GPT2-small/LLaMA) token-importance compression, claimed up to 20× compression. Used as a sidecar by Tamp (`port 8788`, `uv run ... llmlingua`). Source: README (High).

---

## 5. Memory MCP servers and memory layers

All metadata from GitHub API 2027-01-01; README details marked.

| Tool | Install UX | Storage format | Harness integration | License / stars / pushed | Gaps |
|---|---|---|---|---|---|
| **MCP reference memory server** (`modelcontextprotocol/servers`, `src/memory`) | `npx -y @modelcontextprotocol/server-memory` in any MCP client `mcpServers` JSON; docker variant | Knowledge graph: entities (`name`,`entityType`,`observations`), relations (`from`,`to`,`relationType`) in **JSONL** file (`memory.jsonl`, legacy `memory.json` migrated); `MEMORY_FILE_PATH` (absolute recommended), `MEMORY_MAX_FILE_BYTES`; file lock `<file>.lock` | Any MCP client | repo NOASSERTION / 93k★ (monorepo) | No hooks, no auto-capture, manual tools only (`create_entities`, `search_nodes`, `read_graph`, etc.), no ranking/embeddings |
| **mem0** (mem0ai/mem0) | `pip install mem0ai`, `npm install mem0ai`, self-host `cd server && make bootstrap` (http://localhost:3000), cloud | Managed vector + optional graph (Qdrant etc.); `mem0` CLI with agent signup (`mem0 init --agent --caller claude-code`) | SDK + REST; skills via `npx skills add`; not auto-hooked into harness by default | Apache-2.0 / 71,265★ / 2027-01-01 | Hosted-first default; not a drop-in hook layer for all harnesses |
| **Letta** (f.k.a. MemGPT; letta-ai/letta → letta-code) | `npm install -g @letta-ai/letta-code`; `letta`; `letta server` | Stateful agent runtime with memory blocks | Own harness/app server; not a per-harness hook | Apache-2.0 / 25,881★ / 2026-10-18 | Framework, not an add-on; needs adopting Letta as agent runtime |
| **Zep / Graphiti** (getzep/graphiti) | `pip install graphiti-core` (+ extras falkordb/neptune/anthropic); needs Neo4j/FalkorDB/Neptune/Relate | Temporal knowledge graph (facts with provenance, validity windows) | Library + reference MCP/REST servers | Apache-2.0 / 34,096★ / 2027-01-01 | Heavy infra; not a simple file store; MCP server is reference-grade |
| **Basic Memory** (basicmachines-co) | `uv tool install basic-memory`; MCP server `basic-memory mcp` | **Markdown files** with wikilinks/observations forming a knowledge graph, SQLite index for search | MCP-native, works with Claude/Codex/Cursor | AGPL-3.0 / 5,178★ / 2026-12-30 | AGPL; manual capture unless agent uses MCP tools; hosted cloud separate |
| **claude-mem** (thedotmack) | `npx claude-mem install` (`--ide ...`, `--provider`); or `/plugin marketplace add thedotmack/claude-mem`; Claude Code, OpenCode, T3, Antigravity, OMP, Pi, DSH, Grok Bot, OpenClaw, MCP at `https://cmem.ai/api/mcp` or local stdio | `~/.claude-mem`; worker service; observations compressed by an LLM (provider choice); screenshots under `~/.claude-mem/media-v1` | 5 lifecycle hooks (SessionStart/UserPromptSubmit/PostToolUse/Stop/SessionEnd); MCP search | Apache-2.0 / 124,856★ / 2027-01-01 | AI-provider-dependent (online opt-in, telemetry on by default per README), worker process; largest direct memory incumbent by stars |
| **mcp-memory-service** (doobidoo) | `pip install "mcp-memory-service[sqlite]"` or `uvx --from ... memory server`; Docker; REST + MCP + OAuth | Local SQLite + ONNX local embeddings (HashMap fallback), knowledge graph with typed edges, consolidation | MCP server config JSON (`mcpServers.memory.command`), REST API | Apache-2.0 / 2,256★ / 2027-01-01 | Service process (not zero-dep binary); no harness hooks |
| **Supermemory** | `curl https://supermemory.ai/install | bash`; plugins for Claude Code/Cursor/Codex/OpenCode/OpenClaw/Hermes; hosted MCP `https://mcp.supermemory.ai/mcp` | Hosted memory API; "local" self-host option | Plugins + MCP; `context` endpoint injects profile | MIT (repo) / 32,399★ / 2027-01-01 | Hosted-first; plugins are API clients |
| **Cognee** (topoteretes) | `uv pip install cognee`; plugins for Claude Code / Codex | Graph + vector memory (remember/recall/improve/forget), sessions | Claude Code / Codex plugins with hooks (`codex features enable hooks`) | Apache-2.0 / 34,353★ / 2027-01-01 | Needs LLM API key (.env or `LLM_API_KEY`), heavier setup |
| **Honcho** (plastic-labs) | `pip install honcho-ai`; `~/.honcho/config.json`; plugins/MCP | Server/cloud API sessions | Plugins for Claude Code/Hermes/OpenClaw/Pi, MCP for Codex, any MCP client | AGPL-3.0 / 8,665★ / 2026-12-30 | Service + account; AGPL |
| **Anthropic memory tool** | API tool, client-side | `/memories` directory owned by your app (file ops create/read/update/delete) | Requires client to handle tool calls; native in Claude platform | Platform docs, stable | No storage shipped; no cross-harness hook; you implement path mapping/traversal protection |

Sources: each repo README; `modelcontextprotocol/servers/src/memory/README.md`; https://platform.claude.com/docs/en/agents-and-tools/tool-use/memory-tool.md; https://docs.claude-mem.ai/hooks-architecture.

Gap for BTK: no memory layer I verified is simultaneously (a) single local binary, (b) hook-driven auto-capture across many harnesses, (c) plain human-editable storage, and (d) prompt-cache-safe injection at session start. claude-mem is closest by hook coverage but is Node + LLM-provider-dependent + telemetry-on-by-default.

---

## 6. Token accounting

### 6.1 ccusage (ccusage/ccusage, MIT, 20,129★, pushed 2027-01-01)
Source: https://raw.githubusercontent.com/ryoppippi/ccusage/main/apps/ccusage/README.md **High**
- Reads local usage data from **20 coding-agent sources**: Claude Code, Codex, OpenCode, Amp, Droid, Codebuff, Cline, Hermes, pi-agent, Goose, OpenClaw, Kilo, Kimi, Qwen, GitHub Copilot CLI, Gemini CLI, Antigravity, Grok Build, ZCode, DeepSeek Harness.
- Commands: `npx ccusage@latest`, `daily|weekly|monthly|session|blocks|statusline`; per-agent e.g. `ccusage claude daily`, `ccusage codex daily`; `--offline`; Nix/bunx/pnpm dlx.
- Underlying data is each harness's local session/usage files (Claude Code JSONL transcripts under `~/.claude/projects`; Codex sessions — path not verified in the fetched text: **UNVERIFIED exact path**). Pricing database built in.

### 6.2 Provider usage fields
- **Anthropic** (prompt-caching docs): `usage.input_tokens`, `usage.output_tokens`, `usage.cache_creation_input_tokens`, `usage.cache_read_input_tokens`, plus `cache_creation` object breakdown. Total input = cache_read + cache_creation + input_tokens. **High**
- **OpenAI** (prompt-caching guide): `usage.input_tokens_details.cached_tokens`, and `usage.input_tokens_details.cache_write_tokens` "when available"; min cacheable length 1,024 tokens for GPT-5.6+; explicit mode `prompt_cache_options.mode = "explicit"` + `prompt_cache_breakpoint: {"mode":"explicit"}`; cache writes 1.25× (30-min) or 2.5× (12h min lifetime). **High**

### 6.3 OpenTelemetry GenAI semantic conventions
Source: https://opentelemetry.io/docs/specs/semconv/attributes-registry/gen-ai/ and `open-telemetry/semantic-conventions-genai` repo docs (cloned 2027-01-01). **High**
- Attributes include `gen_ai.usage.input_tokens`, `gen_ai.usage.output_tokens`, `gen_ai.usage.cache_read.input_tokens`, `gen_ai.usage.cache_creation.input_tokens` (registry name `gen_ai.usage.cache_creation.input_tokens`; Anthropic provider docs also reference `gen_ai.usage.cache_write.input_tokens`), `gen_ai.usage.reasoning.output_tokens`, `gen_ai.token.type`, plus agent/protocol attributes (`gen_ai.agent.id`, `gen_ai.conversation.id`, etc.).
- Provider refinement docs state: for Anthropic, `gen_ai.usage.cache_read.input_tokens` ↔ `usage.cache_read_input_tokens`, `gen_ai.usage.cache_write.input_tokens` ↔ `usage.cache_creation_input_tokens`, and `gen_ai.usage.input_tokens = input_tokens + cache_read + cache_creation`. For OpenAI, `gen_ai.usage.cache_read.input_tokens` ↔ `usage.input_tokens_details.cached_tokens`.
- Metrics: `gen_ai.client.inference.operation.*` / `gen_ai.client.inference.usage.cache_read.input_tokens` (development status) — naming has evolved from older `gen_ai.client.token.usage`; **flag: docs are `Development` status, expect churn.**
- LiteLLM spend tracking: SQLite/Postgres table `LiteLLM_SpendLogs` with `api_key` hash, `user`, `team_id`, model, spend; `x-litellm-response-cost` response header; budgets via `max_budget`/`budget_duration`; docs https://docs.litellm.ai/docs/proxy/cost_tracking **High**
- Codex token usage: read via ccusage `codex` source and ccusage `codex statusline` (native MCP statusline); raw Codex file path **UNVERIFIED**.

### 6.4 Measurement approach a local ledger can use
- Per-command saved tokens = estimated input tokens of raw output − emitted output (rtk uses `estimate_tokens` = bytes/4 on both sides and records both in `commands` table). For real billing, reconcile against provider-reported `usage` fields captured by the proxy: `input_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens` (Anthropic), `prompt_tokens`/`prompt_tokens_details.cached_tokens` (OpenAI), mapping into OTel names. Cache-hit ratio = `cache_read / (cache_read + cache_creation + uncached_input)`. Store request id, session id (attribution headers), model, tokens, cost and per-transform byte delta; never store content by default (rtk proxy does not; only CCR retains originals with TTL).

---

## 7. Auto-issue reporting precedent (brief)

- **Sentry issue grouping + fingerprint rules**: default grouping is derived from stack trace; fingerprint rules let a project assign/override a fingerprint per match, `{{ default }}` refines rather than replaces; dedupe integration collapses repeated events client-side. Sources: https://docs.sentry.io/concepts/data-management/event-grouping/fingerprint-rules/, https://docs.sentry.io/platforms/javascript/enriching-events/fingerprinting/, https://docs.sentry.io/platforms/javascript/configuration/integrations/dedupe/ **High** (docs read; "last updated July 27, 2026" on rule page).
- **`gh issue create`** (GitHub CLI manual, fetched): flags include `--title`, `--body`, `--body-file`, `--label`, `--assignee` (`@me`, `@copilot`), `--attach` (up to 50 files; bodies with relative image paths rewritten), `--project` (needs `project` scope via `gh auth refresh -s project`), returns issue URL on stdout. Source: https://cli.github.com/manual/gh_issue_create **High**. This is the mechanism a CLI would use to file auto-reports from local dogfooding.
- **Precedent in this ecosystem**: context-mode's privacy table documents `gh issue create` as one of the only network calls it makes — only when the user presses a key to send the debug report; `ctx_doctor` masks secret values before printing. Source: context-mode README "Security and privacy" **Medium**.
- **OpenTelemetry-based feedback**: no dedicated auto-issue reporter verified; OTel spans/events are the raw material (agent/protocol conventions) but filing/dedup is app-level. **UNVERIFIED** re concrete tool.

Design takeaway for BTK: dedupe key = hash of (error fingerprint / failing rule id / command class / version) stored in the local ledger, opt-in GitHub issue creation via `gh` or API token, payload scrubbed of content and secrets, one issue per fingerprint with a count in the body.

---

## 8. Cross-cutting gaps summary for BTK

1. **Single binary across all four layers**: rtk is closest (Rust single binary + separate proxy binary), but proxy is BUSL, Anthropic-only compression, no memory/compaction layer. Context-mode/squeez/claude-mem are Node/TS or JS workers; token-saver Python; tamp Node.
2. **Prompt-cache safety as a validated invariant**: only rtk enforces cache-stable rules at validation time (E010). Gateway products advertise caching features but I could not verify prefix-safety guarantees from source (**UNVERIFIED**).
3. **Memory+context**: crowded field (claude-mem 124k★, mem0 71k★, cognee, honcho, supermemory, basic-memory, mcp-memory-service, reference memory server). None of them is a local-first single binary with hook capture across harnesses plus Markdown/JSONL storage and prompt-cache-safe session-start injection.
4. **Corpus + auto-issue feedback**: no verified competitor auto-files deduped GitHub issues from a local ledger; Sentry-style fingerprinting + `gh issue create` is the established pattern.
5. **Verification**: no competitor uses Lean/TLA+ or fuzz-first integration testing; rtk's test regime is conventional `cargo test` + `#[ignore]` integration tests.

## 9. Source URL list (all fetched 2027-01-01)
- https://github.com/rtk-ai/rtk (cloned; README, Cargo.toml, src/**, engine/**, proxy/**, docs/**)
- https://api.github.com/repos/rtk-ai/rtk and /releases/latest
- https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh
- https://platform.claude.com/docs/en/build-with-claude/prompt-caching.md
- https://platform.claude.com/docs/en/build-with-claude/context-editing.md
- https://platform.claude.com/docs/en/build-with-claude/compaction.md
- https://platform.claude.com/docs/en/agents-and-tools/tool-use/memory-tool.md
- https://code.claude.com/docs/en/hooks.md
- https://developers.openai.com/api/docs/guides/context-management.md
- https://developers.openai.com/api/docs/guides/prompt-caching.md
- https://opentelemetry.io/docs/specs/semconv/attributes-registry/gen-ai/ (and cloned open-telemetry/semantic-conventions-genai)
- https://docs.litellm.ai/docs/anthropic_unified, /docs/proxy/cost_tracking, /docs/proxy/caching
- https://cli.github.com/manual/gh_issue_create
- https://docs.sentry.io/concepts/data-management/event-grouping/fingerprint-rules/
- https://docs.claude-mem.ai/hooks-architecture
- GitHub READMEs: ppgranger/token-saver, mksglu/context-mode, sliday/tamp, claudioemmanuel/squeez, mpecan/tokf, musistudio/claude-code-router (+ docs en/guides/install.md, agent-profile.md, index.md), maximhq/bifrost, BerriAI/litellm, Portkey-AI/gateway, Helicone/helicone, tensorzero/tensorzero, modelcontextprotocol/servers (src/memory), mem0ai/mem0, letta-ai/letta, getzep/graphiti, basicmachines-co/basic-memory, thedotmack/claude-mem, doobidoo/mcp-memory-service, supermemoryai/supermemory, topoteretes/cognee, plastic-labs/honcho, ryoppippi/ccusage (apps/ccusage), u-ichi/compact-plus, 9thDuck/claude-apcc, microsoft/LLMLingua, ccusage/ccusage
- GitHub API metadata for all above repos (stars/license/pushed_at as of 2027-01-01)
