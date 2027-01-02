# BTK architecture — the working spec

This is the contract every BTK layer codes against. It is intentionally small: one binary, one
ledger schema, one config file, one way to add a command. Every product layer below is shipped
and registered in `src/cli.blood`.

## 1. Module map

| Path | Namespace | Owns | Status |
|---|---|---|---|
| `src/main.blood` | `btk` | process entry: reads `argv`, calls `btk.cli.route`, writes the `Reply` | shipped |
| `src/cli.blood` | `btk.cli` | command routing, usage text, `Reply` type. No product logic | shipped |
| `src/core/` | `btk.core.*` | paths, config, token estimator, budget arithmetic, redaction, fingerprint, clock, `doctor` | shipped |
| `src/ledger/` | `btk.ledger` | append-only SQLite ledger, `ledger` utility, `gain` reporting | shipped |
| `src/corpus/` | `btk.corpus` | capability corpus parse/validate/coverage, compatibility-matrix generation | shipped |
| `src/exec/` | `btk.exec` | transparent command-output shaping | shipped |
| `src/proxy/` | `btk.proxy` | local prompt-cache-safe LLM gateway | shipped |
| `src/memory/` | `btk.memory` | harness-agnostic memory store, context assembly | shipped |
| `src/adapters/` | `btk.adapters` | harness detection, config installation, `init`, `uninstall` | shipped |
| `src/hooks/` | `btk.hooks` | `btk hook` event entry point (shaping and memory context) | shipped |
| `src/report/` | `btk.report` | opt-in, redacted, deduped defect reporting | shipped |
| `src/mcp/` | `btk.mcp` | stdio MCP server (recall, memory, context, gain) | shipped |
| `src/bench/` | `btk.bench` | benchmark corpus replay and savings report | shipped |
| `src/dedupe/` | `btk.dedupe` | session-scoped output deduplication | shipped |
| `src/launch.blood` | `btk.launch` | run a harness with the loopback proxy base URL for that child | shipped |

Core files (`src/core/`):

- `paths.blood` — XDG paths with a `BTK_HOME` override.
- `config.blood` — TOML config load/parse with defaults and typed errors.
- `tokens.blood` — the deterministic cheap token estimator.
- `budget.blood` — budget arithmetic and before/after clamping.
- `redact.blood` — home path, e-mail, secret masking.
- `fingerprint.blood` — stable content fingerprint over normalized text.
- `clock.blood` — injectable wall clock (`std.sys.Clock`).
- `doctor.blood` — `btk doctor`.

## 2. CLI command surface

| Command | Owner layer | Status | Purpose |
|---|---|---|---|
| `btk version` | `cli` | shipped | print `btk <version>` |
| `btk help` | `cli` | shipped | print usage |
| `btk doctor [--json] [--verify]` | `core` (+ `adapters`) | shipped | report version, config state, ledger path, `BTK_HOME`; `--verify` checks every wired harness |
| `btk gain [--since <N\|30s\|15m\|24h\|7d\|2w>] [--harness <name>] [--json]` | `ledger` | shipped | tokens saved per command and per session |
| `btk ledger <add\|path>` | `ledger` | shipped | write one event / print ledger path (used by layers and integration tests) |
| `btk corpus validate [--file <p>]` | `corpus` | shipped | schema + enum checks over `corpus/capabilities.yaml` |
| `btk corpus gen [--file <p>] [--stdout] [--check]` | `corpus` | shipped | regenerate `corpus/compatibility-matrix.md` deterministically (`--check` fails when stale) |
| `btk corpus coverage [--file <p>]` | `corpus` | shipped | fail when a capability has no evidence or harness mapping, or an implemented capability has no named evidence artefact |
| `btk corpus docs [--file <p>] [--check] [--stdout]` | `corpus` | shipped | regenerate `docs/capabilities.md` and the compatibility matrix; `--check` fails when either is stale |
| `btk bench [--corpus <dir>] [--json]` | `bench` | shipped | replay the benchmark corpus, compare savings and invariants |
| `btk init [--dry-run] [--mcp] [--proxy] ...` / `btk uninstall` | `adapters` | shipped | detect harnesses and install/remove wiring (23 adapter ids) |
| `btk hook <event> [--harness <h>]` | `hooks` | shipped | harness hook entry point |
| `btk exec [--] <command> [args]` | `exec` | shipped | run a command through output shaping |
| `btk bypass -- <command> [args]` | `exec` | shipped | run a command unfiltered, preserving stdout/stderr/exit and recording a zero-saved `exec.bypass` ledger row |
| `btk recall <id>` / `--list` / `--prune` | `exec` | shipped | print a stored original, list entries, apply TTL and caps |
| `btk filters <list|validate|test>` | `exec` | shipped | inspect, validate and test TOML filter packs |
| `btk proxy --port <p> ...` | `proxy` | shipped | local gateway for Anthropic/OpenAI-compatible traffic |
| `btk proxy service install\|uninstall\|status\|start\|stop` | `proxy` | shipped | user-level systemd/launchd unit for the loopback proxy |
| `btk launch <claude\|codex\|opencode> [args...]` | `launch` | shipped | run a harness with the loopback base URL exported to that child |
| `btk memory <add\|search\|...>` | `memory` | shipped | local session memory store |
| `btk context [--budget <n>]` / `checkpoint\|handoff\|resume` | `memory` | shipped | assemble budgeted context; checkpoint and resume |
| `btk report [--dry-run] [--json] [--yes]` | `reporting` | shipped | opt-in, redacted, deduped defect report |
| `btk mcp` | `mcp` | shipped | stdio JSON-RPC 2.0 MCP server with redacted recall, memory, context and gain tools |

Exit codes: `0` success, `1` a problem the command reported (validation failure, stale matrix,
ledger write failure), `2` usage error (unknown command, bad flag). Layers put their text in
`Reply.text`; `main` writes it to stdout on `0` and to stderr otherwise.

## 3. Subcommand contract — how to add a layer

A layer registers as `btk <name>` by:

1. Creating its module (e.g. `src/exec/exec.blood`, `namespace btk.exec`) with
   `pub fn run(args: [str]) -> btk.cli.Reply needs { std.sys.Env, std.sys.Fs, std.sys.Clock }`.
   `args` is the whole argument vector **including** `args[0]` (the command name), so one module
   can own several command names (as `btk.ledger.run` owns `gain` and `ledger`).
2. Adding **one line** to the `match name` in `src/cli.blood`:
   ```blood
   "exec" => btk.exec.run(args),
   ```
   Nothing else in `cli.blood`, `main.blood`, or `core` changes.
3. Adding parallel work under its own directory and its own integration test that drives the built
   binary with a temporary `BTK_HOME`.

Rules that keep layers independent:

- A layer never writes directly to stdout/stderr; it returns a `Reply`.
- A layer never opens the ledger itself; it calls `btk.ledger.append`/`record` and treats `None`
  as "fail-open, carry on".
- A layer keeps its own files under its own `src/<layer>/` directory. Shared helpers live in
  `src/core/` and are added only when a second layer needs them.
- A layer's capabilities are declared in `corpus/capabilities.yaml` first; regen the matrix with
  `btk corpus gen`.

## 4. Config

One TOML file: `~/.config/btk/config.toml` (`$XDG_CONFIG_HOME/btk/config.toml`), or
`$BTK_HOME/config.toml` when `BTK_HOME` is set. A missing file means defaults. A malformed file is
a typed error (`btk.core.config.ConfigError`) that `btk doctor` reports by path, line and column;
commands that do not need config still run.

```toml
[redaction]
secrets = true
emails = true
home = true

[ledger]
enabled = true

[exec]
max_output_bytes = 16000   # unused default 65536 behaves as unset; see below

[hooks]
rewrite_enabled = true          # PreToolUse/BeforeTool command rewriting
exclude_commands = ["git push"] # program names or argv prefixes that stay as typed

[recall]
retention_days = 30              # entries older than this are pruned on save/--prune
max_entries = 200                # keep at most this many entries (0 = unlimited)
max_bytes = 67108864             # keep the store under this many bytes (0 = unlimited)

[report]
enabled = false                  # opt-in defect reporting; disabled unless true
repo = "irfndi/btk"
labels = ["btk-report"]
max_per_day = 5
api_base = "https://api.github.com"
```

`[hooks] rewrite_enabled` defaults to `true`; a malformed config disables rewriting (fail-open) so
the harness runs the original command. `exclude_commands` matches a program name or an argv prefix.

`[exec] max_output_bytes` is the default stdout budget for `btk exec` (16000 when the key is not
set — the config default `65536` is treated as unset); `--budget` overrides it, `0` disables the
cap, and values below 256 are raised to 256 so the truncation marker and recall pointer always
fit.

`[proxy]` configures the local gateway. Unknown keys and malformed TOML fall back to defaults, so
the gateway always starts:

```toml
[proxy]
port = 8787                       # loopback listener port
anthropic_upstream = "https://api.anthropic.com"
openai_upstream = "https://api.openai.com"   # any OpenAI-compatible base (OpenRouter, Ollama, vLLM, ...)
budget = 0                        # per-session token limit, 0 = unlimited
budget_window_secs = 0            # rolling window in seconds, 0 = whole session
budget_warn_pct = 80              # percent of either limit that tightens pruning
budget_cost_micros = 0            # per-session cost limit in micro-dollars, 0 = unlimited
input_price_micros_per_mtok = 0   # micro-dollars per million input tokens
output_price_micros_per_mtok = 0  # micro-dollars per million output tokens

[proxy.upstreams.openrouter]      # named provider, selected by [proxy.routes]
kind = "openai-compatible"        # anthropic | openai | openai-compatible
base_url = "https://openrouter.ai/api"
model = "openai/gpt-4o-mini"      # optional model rewrite for requests routed here

[proxy.upstreams.ollama]
kind = "openai"
base_url = "http://127.0.0.1:11434/v1"

[proxy.routes]                    # requested model -> upstream (string or inline table)
"claude-haiku-4-5" = "openrouter"
"heavy-reads" = { upstream = "ollama", model = "llama3.1" }

[proxy.profiles.cheap]            # [proxy.profiles.<name>] overrides any key above
budget = 50000
```

Budget policy: at `budget_warn_pct` of either limit the gateway tightens pruning on the same
cache-safe editor path (`window_messages <= 4`, `max_tool_result_bytes <= 1024`, all safe edits
on) and keeps forwarding. At the hard token or cost limit it refuses the request with a clear
`429` naming the session, limit, used amount and window, and records the refusal in the ledger.
`btk proxy --status` prints the active budget line (`budget token_limit=... cost_limit=... window=...`)
and one `budget <session> used_tokens=... used_cost_micros=... state=ok|warn-squeeze|over-refuse`
line per session, computed from ledger usage events within the window.

Model routing is fail-open: an unknown model, a missing upstream, a provider kind that does not
match the request API, or any parse failure forwards the original body to the default upstream.
Where a harness exposes a native request hook (`gemini-cli` `BeforeModel`, or the generic
`model.request`/`beforeModel` command bridge), `btk hook` runs payloads through the same
cache-safe editor and records a `proxy.hook_edit` ledger row; `AfterModel` stays passthrough.

Paths:

| Setting | Default | With `BTK_HOME=/x` |
|---|---|---|
| config | `$XDG_CONFIG_HOME/btk/config.toml` (or `~/.config/btk/config.toml`) | `/x/config.toml` |
| ledger | `$XDG_DATA_HOME/btk/ledger.db` (or `~/.local/share/btk/ledger.db`) | `/x/ledger.db` |
| data dir | `$XDG_DATA_HOME/btk` | `/x` |
| recall | `<data>/recall/<id>.out` | `/x/recall/<id>.out` |
| cache | `$XDG_CACHE_HOME/btk` (or `~/.cache/btk`) | `/x/cache` |

## 5. Ledger schema (final)

One SQLite database, pure-Blood `bsqlite`, no FFI. Every shaping/compression event is one row.

```sql
CREATE TABLE events (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    ts INTEGER NOT NULL,                -- unix seconds (injectable clock)
    harness TEXT NOT NULL,              -- claude-code, codex, ...
    session_id TEXT NOT NULL,
    route TEXT NOT NULL,                -- the command / route that was shaped
    kind TEXT NOT NULL,                 -- shaping step kind, e.g. exec.filter, proxy.prune
    tokens_before INTEGER NOT NULL CHECK (tokens_before >= 0),
    tokens_after INTEGER NOT NULL CHECK (tokens_after >= 0),
    saved INTEGER NOT NULL CHECK (saved >= 0),
    CHECK (saved = CASE WHEN tokens_before >= tokens_after
                        THEN tokens_before - tokens_after ELSE 0 END)
);
CREATE INDEX events_ts ON events(ts);
CREATE INDEX events_harness ON events(harness);
```

Write path (`btk.ledger.append_at`): create parent directory, open `bsqlite.Database.open_rw`,
apply schema (`CREATE TABLE IF NOT EXISTS`), then one `BEGIN IMMEDIATE` → `INSERT` → `COMMIT`
transaction. A failed open, a corrupt file, or a failed transaction is moved aside
(`ledger.db.corrupt-<ts>`) and retried once; if it still fails the call returns `None` and the
layer proceeds untouched. Reads (`query_at`) never repair; a missing or corrupt database reads as
an empty list.

`btk.ledger.event(...)` is the only constructor: it clamps `tokens_after` to `tokens_before` and
derives `saved`, so no layer can write a row that breaks conservation.

`btk gain` reads the ledger and folds it into per-route (`commands`) and per-session
(`session_list`) summaries plus totals; `--since` accepts an epoch timestamp or a span (`30s`,
`15m`, `24h`, `7d`, `2w`), `--harness` filters one harness, `--json` prints the report struct.

## 6. Core interfaces other layers code against

- **Token estimator** — `btk.core.tokens.estimate(text: str) -> u64` =
  `ceil(UTF-8 bytes / 4)`, `0` for empty; `estimate_bytes(n)` for known sizes. Deterministic,
  monotonic in byte length, non-negative. All layers count with this and nothing else.
- **Budget** — `btk.core.budget`: `new(limit)`, `remaining(b)`, `fits(b, n)`, `charge(b, n)`,
  `clamp_after(before, after)`, `saved(before, after)`. Never negative, never above the limit.
- **Redaction** — `btk.core.redact.text(s)` (all rules), or `redact.home(s, home)`,
  `redact.emails(s)`, `redact.secrets(s)`. Masks known key prefixes (`sk-`, `ghp_`, `AKIA`, …),
  long hex blobs, `Bearer <token>`, `key=value` credentials, e-mail addresses, and `$HOME`.
- **Fingerprint** — `btk.core.fingerprint.content(s)` = SHA-256 hex of `normalize(s)`
  (CRLF→LF, trailing whitespace dropped, blank-line runs collapsed, single trailing newline). For
  dedupe only; `std.crypto` is unaudited and never a security boundary.
- **Clock** — `btk.core.clock.now_secs()` / `now_ms()` read `std.sys.Clock`; tests provide
  `std.sys.Clock.Fixed` and get `0`.
- **Config** — `btk.core.config.load()` (typed `ConfigError`) and `btk.core.config.defaults()`.
- **Paths** — `btk.core.paths.resolve()` returns `Paths { config_file, data_dir, ledger_file,
  cache_dir }`.

## 7. Error and fail-open convention

- Errors are values: `fails { E }` with a typed enum; no `panic` on input-dependent paths.
- Anything on the hot path of a harness (shaping, proxy, hooks) degrades to passthrough. A
  failed ledger write returns `None` and is dropped; a corrupt ledger is moved aside; a missing
  config means defaults.
- CLI-facing failures are converted to a `Reply` with `code = 1` and one clear line; usage
  problems are `code = 2`. The process exits with that code and never crashes on user input.
- Secrets never leave the machine; redaction is applied before any report or log text leaves a
  layer.

## 8. Corpus tooling

`corpus/capabilities.yaml` is the single source of truth (schema version 1). The Blood commands
replace the Python generator:

- `btk corpus validate` — schema version, required fields, duplicate ids, known layer/harness,
  enum membership for status/evidence/support/confidence, mechanism + source present per entry,
  and an `evidence_refs` artefact for every implemented capability.
- `btk corpus coverage` — every capability maps to evidence, and (unless `harness_independent`)
  to at least one harness mechanism; every implemented capability must name at least one real
  evidence artefact (test file, Lean theorem, TLA+ module or fixture) in `evidence_refs`.
- `btk corpus gen` — renders `corpus/compatibility-matrix.md` byte-for-byte deterministically;
  `--check` fails when the checked-in file is stale (used by CI).
- `btk corpus docs` — renders `docs/capabilities.md` (human table per layer with status, promise,
  evidence types and artefacts) and keeps `corpus/compatibility-matrix.md` in sync; `--check`
  fails when either generated file is stale (used by CI).

Corpus path defaults to `corpus/capabilities.yaml` (override with `--file` or `BTK_CORPUS`),
so run corpus commands from the repository root.

## 9. Invariants (formally modelled)

1. **Ledger conservation** — for every row `saved = tokens_before - tokens_after`, `saved >= 0`,
   `tokens_after <= tokens_before`; summing rows, total saved equals total before minus total
   after. Enforced by the constructor, SQLite `CHECK` constraints and `btk gain` arithmetic.
2. **Non-negative budgets** — `remaining >= 0`, `used <= limit`, charging never lowers `used`,
   spending never exceeds the limit.
3. **Fail-open** — a broken component (missing/corrupt ledger, bad config, unavailable writer)
   degrades to passthrough/defaults and never blocks the harness or loses its output.
4. **Deterministic compression** — the same input and config yield the same output and the same
   token estimate; the estimator is monotonic and total.
5. **Corpus determinism** — the same YAML yields the same matrix bytes; validation fails closed
   on unknown enums, harnesses or layers.

## 10. Verification

- Property tests (`src/core_tests.blood`, `src/ledger_tests.blood`, `src/exec_tests.blood`,
  `src/fuzz_tests.blood`): budget bounds, token estimator determinism/monotonicity, conservation,
  fingerprint normalization idempotence, shaping never-expand and fail-open on random bytes.
- Integration tests (`src/ledger_tests.blood`): build/run the real binary against a temporary
  `BTK_HOME`, write ledger rows, check `btk gain` / `btk gain --json` / `--harness` / `--since`,
  `btk doctor`, and recovery from a corrupt ledger file.
- Corpus tests (`src/corpus_tests.blood`): the repo corpus validates, coverage is clean, the
  generated matrix and `docs/capabilities.md` equal the checked-in files, implemented capabilities
  require an evidence artefact, and malformed corpora report every problem.
- Replay tests (`src/replay_e2e_tests.blood`): recorded hook payloads and command outputs under
  `tests/fixtures/replay/` are replayed through the built binary (`btk hook`, `btk exec`).
- Rewrite, filter-pack, MCP, proxy and recall e2e tests: `src/rewrite_tests.blood`,
  `src/exec_filters_tests.blood`, `src/exec_packs_tests.blood`, `src/mcp_tests.blood`,
  `src/proxy_e2e_tests.blood`, `src/proxy_retrieve_e2e_tests.blood`,
  `src/recall_proxy_ux_e2e_tests.blood`.
- Formal verification: `verify/lean` (sorry-free Lean proofs checked in CI) and `verify/tla`
  (TLA+ model checks with `irfndi/tla-blood`) in `.github/workflows/verify.yml`.
- CI runs `blood check`, `blood build`, `blood test`, plus `btk corpus validate`, `btk corpus
  coverage`, `btk corpus gen --check`, `btk corpus docs --check`, `btk bench --corpus bench/corpus`
  and a smoke run.
