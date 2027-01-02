# BTK CLI reference

This page documents the command surface as the binary implements it. Run `btk <command> --help` on
any command for its built-in usage text. `btk help` lists the commands.

## Conventions

- Every command exits with `0` on success, `1` for a reported problem (invalid input the command
  checked, stale generated docs, a failed write, a failed harness verification), and `2` for a
  usage error (unknown command, unknown flag, missing argument).
- `btk` never panics on user input. On the hot path (`exec`, `hook`, `proxy`), failures degrade to
  pass-through or defaults and leave the harness command untouched.
- On exit code `0`, output goes to stdout. On a non-zero exit, a command's error text goes to
  stderr.
- `--flag value` is accepted by every command. `--flag=value` is accepted where the usage text
  shows it (see each command below); `btk exec` accepts only the separate form.
- Environment overrides: `BTK_HOME` relocates all state; `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and
  `XDG_CACHE_HOME` relocate individual roots; `BTK_HARNESS` and `BTK_SESSION` tag ledger rows;
  `BTK_CORPUS` sets the corpus path for `btk corpus`; `GITHUB_TOKEN` authenticates `btk report`.
- Paths with `BTK_HOME=/x`: config `x/config.toml`, ledger `x/ledger.db`, data `x/`
  (`recall/`, `memory.db`, `report.db`), cache `x/cache/`.

## `btk version`

```sh
btk version            # also: --version, -V
```

Prints `btk <version>`.

## `btk help`

```sh
btk help               # also: --help, -h
```

Prints the top-level command list.

## `btk doctor`

```sh
btk doctor [--json] [--verify]
```

Reports the version, config path and state (`ok` or `invalid: ...`), the ledger path and whether
it exists, and whether `BTK_HOME` is set. Exits `1` when the config is malformed, or when
`--verify` finds a failing wired harness.

- `--json` — emit one JSON object (`version`, `config`, `config_state`, `ledger`,
  `ledger_present`, `btk_home`, `verify`).
- `--verify` — for each detected and wired harness, check that the configured hook command or
  plugin path exists, that the `btk` binary resolves and is executable, and warn when settings
  files are group/world-readable. Runs a synthetic fail-open payload and a shaping round-trip in an
  isolated `BTK_HOME`. Prints a `verify:` block with `PASS`/`FAIL` per harness (or `verify` JSON).

## `btk gain`

```sh
btk gain [--since <N|30s|15m|24h|7d|2w>] [--harness <name>] [--json]
         [--export json|csv] [--daily] [--by-command]
```

Folds the append-only ledger into totals, per-command and per-session savings, and provider
cache-read/cache-write usage counters.

- `--since` — epoch seconds or a relative span (`30s`, `15m`, `24h`, `7d`, `2w`).
- `--harness <name>` — filter one harness id.
- `--json` — machine-readable report.
- `--export json|csv` — export the report and raw rows; `csv` includes daily and per-command
  sections when `--daily` / `--by-command` are set.
- `--daily`, `--by-command` — include daily and per-command breakdowns in text/CSV output.

## `btk ledger`

Internal utility used by layers and integration tests.

```sh
btk ledger path
btk ledger add --before <tokens> --after <tokens> --route <command>
               [--kind <kind>] [--harness <h>] [--session <s>] [--ts <unix>] [--json]
```

- `path` prints the resolved ledger file.
- `add` writes one ledger row through the same constructor as every layer (clamps `after` to
  `before`, derives `saved`). `--before`, `--after` and `--route` are required. `--kind` defaults
  to `shaping`, `--session` to `default`, `--harness` to `cli`, `--ts` to now. `--json` prints the
  stored event. A failed write prints `could not write the ledger (fail-open)` and exits `1`.

## `btk exec`

```sh
btk exec [flags] -- <command...>
```

Runs one command and prints its stdout shaped for an agent (tests, builds, lint, git, search,
listing, docker, net, log, generic). The child's exit code, stderr and signal are preserved
(including `128 + signal` for signal exits). A child that cannot be started exits `127`; a child
killed by `--timeout` exits `124`. Flags must come before the command; everything from the first
bare word (or after `--`) belongs to the child.

- `--raw` — run the command and print stdout untouched.
- `--tee <file>` — also write the full untransformed stdout to `<file>`. When output is cut, the
  cut marker points at this file instead of the recall store.
- `--budget <bytes>` — cap for shaped stdout. Default: `[exec] max_output_bytes` from config when
  set, otherwise 16000. `0` disables the cap. Values below 256 are raised to 256 so the cut marker
  and recall pointer fit.
- `--kind <name>` — force a filter: `git-status`, `git-diff`, `git-log`, `git`, `test`, `build`,
  `lint`, `search`, `listing`, `docker`, `net`, `log`, `generic`.
- `--recall <id>` — print the stored original output for `<id>` (see also `btk recall <id>`).
- `--timeout <ms>` — kill the child after this many milliseconds (default `300000`; `0` disables).
- `-h`, `--help` — print usage.

Whenever shaping cuts output, the trailing line names a working recovery reference: a recall id
(`btk exec --recall <id>`) or the `--tee` path. If a recovery reference cannot be stored or does
not fit the budget, the output is left untouched (never expanded, never unrecoverable).

## `btk bypass`

```sh
btk bypass -- <command...>
```

Runs one command with no shaping, no truncation and no lossy summary. stdout, stderr and the exit
code pass through byte-for-byte. The full output volume is still recorded in the ledger as an
`exec.bypass` row with zero bytes saved.

## `btk recall`

```sh
btk recall <id>
btk recall --list
btk recall --prune
```

Prints a stored original output (a cut `btk exec` output or a pruned proxy tool result), lists the
store newest first with byte sizes and ages, or drops entries older than
`[recall] retention_days` (default 30) and over the `max_entries` (200) / `max_bytes` (64 MiB)
caps. A missing id exits `1`; an unknown flag exits `2`.

## `btk filters`

```sh
btk filters list
btk filters validate [path]
btk filters test <pack> [--file <p>] [--command <cmd>] [--kind <k>] [--budget <bytes>]
```

Inspect and verify TOML filter packs. Built-in packs live in the binary; custom packs are read from
the user config directory and then `.btk/filters/*.toml` in the project, replacing a pack with the
same name.

- `list` — list effective packs with provenance (`builtin`/`user`/`project`), state, kinds and
  command prefixes.
- `validate [path]` — validate one path, or the embedded, user and project packs; exits `1` with
  per-file errors on malformed packs.
- `test <pack>` — shape stdin or `--file` with one pack. `--command` supplies an argv string for
  classification, `--kind` forces a kind, `--budget` caps output (default: input length). Both
  `--flag value` and `--flag=value` are accepted.

## `btk memory`

```sh
btk memory add <text> [--kind k] [--tags a,b] [--harness h] [--session s] [--ttl secs] [--ts unix]
btk memory search <query> [--budget n] [--harness h] [--session s] [--json]
btk memory list [--kind k] [--limit n]
btk memory export [--format jsonl] [--out file]
btk memory prune [--older-than <span>]
btk memory ingest [--harness h] [--path p] [--since <span>]
btk memory merge <a.db> <b.db> [--out c.db]
```

Local harness-agnostic memory stored in `<data>/memory.db`.

- `add` — store a redacted record. Kind must be `fact`, `decision`, `observation`, `note` or
  `handoff` (default `note`). `--tags` is a comma-separated string; harness defaults to `user`;
  `--ttl` is a non-negative expiry in seconds (`0` = no expiry); `--ts` overrides the timestamp.
- `search` — rank matching records and fit them to `--budget` tokens (default 600). `--json`
  returns `{query, budget, tokens, count, items}`.
- `list` — print up to `--limit` (default 50) records, newest first, optionally filtered by kind.
- `export` — emit JSON Lines to stdout or `--out <file>` (atomic write). The only format is
  `jsonl`.
- `prune` — delete expired records and, with `--older-than`, records older than the span.
- `ingest` — import harness transcripts (`claude-code`, `codex`, `opencode`, `goose`, `zed`,
  `crush`, `cline`, or a path given with `--path`); malformed lines are counted and skipped.
- `merge` — merge two stores into `a.db` (or `--out`), deduplicated by content fingerprint.

## `btk context`

```sh
btk context [--budget n] [--harness h] [--session s] [--json]
btk context checkpoint [--session s] [--harness h]
btk context handoff [--session s] [--out file]
btk context resume [--session s]
```

Assembles a budgeted context block from the memory store (default 600 tokens; `--json` returns
`{budget, tokens, count, items}`). `checkpoint` saves a session checkpoint record and prints it;
`handoff` writes a handoff document to stdout or `--out`; `resume` prints the latest handoff for
the session (or a fresh handoff document when none exists).

## `btk proxy`

```sh
btk proxy [--port <p>] [--upstream anthropic=<url>] [--upstream openai=<url>]
          [--budget <n>] [--profile <name>] [--status]
```

Starts a loopback-only HTTP gateway for Anthropic Messages and OpenAI Chat Completions. It edits
only the cache-safe suffix after the provider's cache boundary (tool-result pruning, dedupe, caps,
trimming) and streams responses through unchanged. HTTPS upstreams use `tls.awslc`.

- `--port <p>` — override the loopback listener port (default 8787; `0`–`65535`).
- `--upstream anthropic=<url>` / `--upstream openai=<url>` — override the default upstream base
  URLs just for this process.
- `--budget <n>` — per-session token limit (`0` = unlimited).
- `--profile <name>` — apply `[proxy.profiles.<name>]` from the shared config.
- `--status` — print config/budget state and one budget line per session from the ledger; does
  not start the listener.

Configuration lives in `[proxy]` of `config.toml`: `port`, `anthropic_upstream`,
`openai_upstream`, `budget`, `budget_window_secs`, `budget_warn_pct`, `budget_cost_micros`,
`input_price_micros_per_mtok`, `output_price_micros_per_mtok`, edit rules (`enabled`, `prune`,
`dedupe`, `cap`, `window_messages`, `max_tool_result_bytes`, `trim_head_bytes`,
`trim_tail_bytes`, `openai_implicit_safe`, `cache_breakpoints`, `max_cache_breakpoints`,
`shape_tool_results`), `[proxy.upstreams.<name>]` (`kind`, `base_url`, `model`), and
`[proxy.routes]` (`"model" = "upstream"` or `{ upstream, model }`). Unknown keys and malformed
TOML fall back to defaults.

### `btk proxy service`

```sh
btk proxy service <install|uninstall|status|start|stop> [--port <p>] [--platform linux|macos]
                  [--dry-run]
```

Manages a user-level service for the loopback proxy: a systemd `--user` unit on Linux or a launchd
plist on macOS. The service always listens on `127.0.0.1` only. `install` writes and enables the
unit, `uninstall` stops and removes it, `status` reports the unit path and state, `start`/`stop`
control it. `--port` overrides the port for this unit; `--dry-run` prints what `install` would
write without writing.

## `btk launch`

```sh
btk launch <claude|codex|opencode> [args...]
```

Ensures the loopback proxy is healthy on `127.0.0.1:<[proxy] port>`, then runs the harness with
its base-URL environment variable set for that child only: `ANTHROPIC_BASE_URL` for `claude`,
`OPENAI_BASE_URL` for `codex`, `OPENCODE_BASE_URL` for `opencode`. If the proxy is not healthy the
harness is still launched, with a note on stderr and no environment override.

## `btk init`

```sh
btk init [--agent <id>]... [--all] [--mcp] [--dry-run] [--json] [--proxy] [--corpus <path>]
```

Detects installed coding-agent harnesses and wires BTK into them idempotently: hook entries,
a marker-fenced instruction block, skill/plugin files, and for harnesses with an adapter spec the
relevant hooks. Existing files are backed up once (`<file>.btk.bak`); new config files are `0600`;
existing file modes and symlinks are preserved; hardlinked files and dangling symlinks fail closed.

- `--agent <id>` — wire one harness id (repeatable). Supported ids: `claude-code`, `codex`,
  `gemini-cli`, `opencode`, `copilot-cli`, `factory-droid`, `grok-build`, `devin-local`,
  `qwen-code`, `auggie`, `kilo-code`, `cline`, `pi`, `hermes`, `openclaw`, `amp`, `goose`,
  `openhands`, `zed`, `continue`, `crush`, `aider`, `trae`.
- `--all` — wire every detected harness that has an adapter.
- `--mcp` — also register the BTK MCP server (`btk mcp`) in each harness's MCP config.
- `--proxy` — also point Claude Code, Codex and OpenCode at the loopback BTK proxy (127.0.0.1
  only), preserving existing secrets and permissions.
- `--dry-run` — show planned file changes without writing; raw file contents are not echoed.
- `--json` — machine-readable report.
- `--corpus <path>` — use an explicit capability corpus instead of `./corpus/capabilities.yaml` or
  the installed copy.

## `btk uninstall`

```sh
btk uninstall [--agent <id>]... [--all] [--dry-run] [--json]
```

Removes only BTK's own hook entries, instruction blocks, skill/plugin files and `--proxy`
base-URL wiring, plus the `btk` MCP server entry. Accepts the same harness-selection flags as
`init`.

## `btk hook`

```sh
btk hook <event> [--harness <h>]
```

Harness hook entry point. Reads a JSON payload on stdin and writes a JSON response on stdout.
It is fail-open by design: unknown events, malformed JSON, empty stdin and internal errors all
print `{}` and exit `0`, so the harness behaves as it did before BTK.

Recognized events: `PreToolUse`/`preToolUse`/`BeforeTool`/`beforeTool` (command rewrite where safe
and `[hooks] rewrite_enabled` is true), `PostToolUse`/`postToolUse`/`PostToolUseFailure`,
`AfterTool`/`afterTool`, `execute.after`, `SessionStart`, `UserPromptSubmit`, `PreCompact`,
`context`, and the model request bridge `BeforeModel`/`beforeModel`/`model.request`/`request`
(cache-safe request edit; `AfterModel` stays pass-through). `--harness <id>` selects the response
envelope and harness-specific behavior; without it the event name and payload shape decide.

## `btk report`

```sh
btk report [--dry-run] [--json] [--yes] [--repo <owner/repo>] [--labels a,b]
           [--title "..."] [--body "..."]
```

Packages one defect report from BTK's own recent failure state, redacts it locally, dedupes it by
fingerprint and enforces a daily cap. A failure signal is required: a recent ledger event whose
kind or route names an error/fail, or `<data>/last_hook_failure.txt`. Successful commands alone
report `nothing_to_report`. Nothing is filed unless `[report] enabled = true` in the config and
`--yes` is passed (or the interactive prompt is confirmed). `--title` and `--body` together build a
manual report with the same redaction, fingerprint and rate-limit pipeline.

- `--dry-run` — print exactly what would be filed and send nothing.
- `--json` — emit the report or result as JSON.
- `--yes` / `-y` — confirm filing without an interactive prompt.
- `--repo <owner/repo>` — target repository (config `[report] repo`, default `irfndi/btk`).
- `--labels a,b` — issue labels (config `[report] labels`, default `btk-report`).
- `--title` / `--body` — manual report fields, redacted locally.
- `GITHUB_TOKEN` — GitHub API token sent as `Authorization: Bearer` to `[report] api_base`
  (default `https://api.github.com`); never printed.

See [security.md](security.md) for the full opt-in and local-only flow.

## `btk corpus`

```sh
btk corpus validate [--file <path>]
btk corpus coverage [--file <path>]
btk corpus gen [--file <path>] [--stdout] [--check]
btk corpus docs [--file <path>] [--stdout] [--check]
```

Works on `corpus/capabilities.yaml` (override with `--file` or `BTK_CORPUS`).

- `validate` — schema, required fields, duplicate ids, known layers/harnesses, enum membership and
  evidence artefacts for implemented capabilities.
- `coverage` — every capability maps to evidence and (unless harness-independent) a harness
  mechanism; every implemented capability names a real evidence artefact.
- `gen` — regenerate `corpus/compatibility-matrix.md`; `--stdout` prints it; `--check` fails (`1`)
  when the checked-in file is stale.
- `docs` — regenerate `docs/capabilities.md` and keep the matrix in sync; `--stdout` prints the
  capabilities doc; `--check` fails when either generated file is stale.

## `btk bench`

```sh
btk bench [--corpus <dir>] [--json]
```

Replays the benchmark corpus (`bench/corpus` by default) and prints the token-savings table versus
raw, RTK and tokf, plus latency and invariants (`never_expand`, `exit_code_preserved`). Exits `1`
when an invariant fails. `--json` emits the raw report (headline: `overall.saved_pct_x10.btk`).

## `btk mcp`

```sh
btk mcp
```

Starts a stdio MCP server speaking JSON-RPC 2.0, one JSON object per line. Tools:
`btk_recall` (paginated recall retrieval by id), `btk_memory_search`, `btk_memory_add`,
`btk_context` and `btk_gain`. All tool output and stored memory is redacted; malformed frames
return clean JSON-RPC errors and never crash the server. `--help` prints a short usage summary.
