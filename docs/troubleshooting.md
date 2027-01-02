# Troubleshooting

Start with the health check:

```sh
btk doctor
btk doctor --verify
btk doctor --json
```

`btk doctor` prints the config path and state, the ledger path and whether it exists, and whether
`BTK_HOME` is set. It exits `1` when the config is malformed; a missing config or ledger is normal.
`btk doctor --verify` checks each detected and wired harness (hook command or plugin file present,
`btk` binary executable, settings-file permissions, synthetic fail-open and shaping round-trip in
an isolated `BTK_HOME`) and exits `1` if any wired harness fails.

Run the same commands with a clean HOME to separate a BTK problem from local config:

```sh
env -i HOME=/tmp/btk-clean PATH="$HOME/.local/bin:/usr/bin:/bin" btk doctor
```

## Where BTK keeps its files

Default paths follow XDG (`~` is your home directory):

| What | Default | Notes |
|---|---|---|
| config | `~/.config/btk/config.toml` | missing file = defaults |
| ledger | `~/.local/share/btk/ledger.db` | SQLite, append-only events |
| memory | `~/.local/share/btk/memory.db` | SQLite, records |
| recall store | `~/.local/share/btk/recall/<id>.out` | full originals for `btk recall` |
| report state | `~/.local/share/btk/report.db` | fingerprints, daily cap, sent URLs |
| hook failure hint | `~/.local/share/btk/last_hook_failure.txt` | read by `btk report` |
| cache | `~/.cache/btk/` | temporary verification/ingest work |

With `BTK_HOME=/x`, all of the data locations move under `/x`: config `/x/config.toml`, ledger
`/x/ledger.db`, memory `/x/memory.db`, recall `/x/recall/`, report `/x/report.db`, cache `/x/cache`.
`BTK_HOME` wins over `XDG_*` variables. `btk ledger path` and `btk doctor` print the resolved
paths. If you expected data under `~/.local/share/btk` but `BTK_HOME` is exported in your shell
profile, `btk gain` will look empty there — check `btk doctor` first.

## Hook not firing

Symptoms: agent sessions show no shaping savings, `btk gain` stays empty, or the harness never
runs `btk hook`.

1. Confirm BTK is wired for that harness: run `btk init --dry-run` and inspect the planned ops, then
   `btk init` (or `btk init --agent <id>`). Existing files are backed up as `<file>.btk.bak`.
2. Run `btk doctor --verify`. A harness reported as `PASS` is wired and its hook command resolves
   the `btk` binary. A `FAIL` entry prints the command/plugin path, binary check and diagnostics.
3. Check the harness trusts the hook:
   - Codex CLI: open `codex`, run `/hooks`, and trust BTK (or start with
     `--dangerously-bypass-hook-trust`).
   - Gemini CLI: project hooks changed on disk are untrusted until approved; user settings hooks
     apply directly.
   - opencode / Kilo Code / Pi / Hermes / OpenClaw: restart the harness after `btk init` so it
     loads the generated plugin (`openclaw` also needs
     `openclaw plugins install --link ~/.openclaw/plugins/btk --force && openclaw plugins enable btk`).
   - Cline: restart Cline (or `cline hub plugins --reload btk`).
4. Test the hook by hand. The hook always fails open and prints `{}` when it has nothing to do:

   ```sh
   printf '{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"ls"},"tool_response":{"stdout":"ok"}}' \
     | btk hook PostToolUse --harness claude-code
   ```

   An empty object is a valid no-op response. Malformed JSON or unknown events also print `{}` and
   exit `0` by design; they never break the harness command.
5. Command rewriting is on by default under `[hooks] rewrite_enabled = true`. If commands are
   being wrapped unexpectedly, set `rewrite_enabled = false` or list program prefixes in
   `exclude_commands`. A malformed config disables rewriting (fail-open) and commands run as typed.
6. If the binary moved or was reinstalled elsewhere, re-run `btk init` so hook commands point at
   the new absolute path.

## Proxy not reached

Symptoms: requests fail with a connection error after `btk init --proxy` or `btk launch`, or
`btk proxy --status` shows no traffic.

1. Make sure the listener is running: `btk proxy` in a terminal, or
   `btk proxy service install && btk proxy service start`. Check `btk proxy service status`.
2. Verify the port matches your config (`[proxy] port`, default `8787`) and that the harness was
   pointed at `http://127.0.0.1:<port>` by `btk init --proxy`, or launch through
   `btk launch <claude|codex|opencode>`. The proxy binds loopback only; it is not reachable from
   other machines by design.
3. A harness may keep an existing base-URL environment variable. `btk launch` sets the base URL
   for that child only; if you start the harness directly, export the variable yourself
   (`ANTHROPIC_BASE_URL`, `OPENAI_BASE_URL` or `OPENCODE_BASE_URL`). `btk launch` still runs the
   harness when the proxy is unhealthy, with a note on stderr and no override.
4. Check upstream connectivity: the default Anthropic/OpenAI upstreams are reached over HTTPS via
   `tls.awslc`; if a custom upstream is an internal HTTP service, configure it under
   `[proxy.upstreams.<name>]` with `kind` and `base_url` and route the model to it in
   `[proxy.routes]`. Unknown models, missing upstreams and parse failures fall back to the default
   upstream.
5. `btk proxy --status` reads `[proxy]` config and prints budget lines per session from the ledger.
   If the listener is not running, the budget refusal (`429`) never appears; with a token/cost
   budget hit, the proxy refuses the request naming the session, limit, used amount and window and
   records the refusal in the ledger.
6. Choose an explicit free port for `[proxy] port` and the harness base URLs; `--port` overrides
   it only for that process or the installed service.

## Ledger location / empty `btk gain`

`btk gain` reads the ledger at `$BTK_HOME/ledger.db` or `$XDG_DATA_HOME/btk/ledger.db`. If it
prints zeros:

- Run `btk ledger path` and check the file exists.
- Check `btk doctor` for `BTK_HOME` and config state. A malformed config does not stop the ledger,
  but `[ledger] enabled = false` disables new rows.
- Shaping only records a row when output was actually shaped (or `btk bypass` was used). A command
  that prints little or is already small records nothing.
- A corrupt ledger is moved aside to `ledger.db.corrupt-<ts>` and retried once; if the write still
  fails the result is dropped (fail-open). Look for `.corrupt-*` files next to the ledger.
- `btk gain` reads with any `--harness` filter; clear filters with `--since 0` and no `--harness`.

## Recall ids are missing

When `btk exec` cuts output it prints a recall id such as `btk exec --recall <id>`. The original is
stored under `<data>/recall/<id>.out`. Ids expire after `[recall] retention_days` (default 30) and
are capped by `max_entries` (200) and `max_bytes` (64 MiB); `btk recall --prune` applies the caps
immediately. If the store cannot be written, BTK leaves the shaped output uncut rather than emit a
pointer that does not resolve. Use `--tee <file>` when you need a stable path instead of the store.

## Config errors

A malformed `config.toml` is reported by `btk doctor` as `invalid: line L, column C: ...`.
`btk exec` keeps the built-in budget and prints the diagnostic on stderr; `btk hook` disables
command rewriting and stays neutral; `btk proxy` and `btk report` fall back to safe defaults. Fix
the reported line/column or move the file aside (`mv ~/.config/btk/config.toml{,.bak}`) to return
to defaults. `btk init` and `btk uninstall` preserve the file mode and symlink, and create new
files `0600`; hardlinked config files and dangling symlinks are refused rather than overwritten.

## Memory and context issues

- `btk memory search` returns nothing: check the kind/query words and whether `BTK_HOME` moved the
  store; `btk memory list --limit 10` shows stored records.
- `btk memory ingest` reports malformed lines: those transcript lines are skipped, not fatal.
  Point `--path` at the specific session file or directory if auto-detection misses a harness.
- `btk context` output is empty when the memory store has no records; the context block is
  budgeted (default 600 tokens).
- `btk memory merge` writes into the first database unless `--out` is given; keep a copy before
  merging.

## Reporting issues

`btk report` does nothing unless reporting is opt-in. Add `[report] enabled = true` to the config
and supply `GITHUB_TOKEN`; pass `--yes` (or confirm the prompt) to file. `btk report --dry-run`
prints the exact redacted payload without sending it. If you see `nothing_to_report`, there was no
recent failure signal (a ledger row whose kind/route names an error/fail, or
`last_hook_failure.txt`). If you see `skipped duplicate fingerprint`, that defect was already
filed; if you see the daily cap message, wait a day or raise `[report] max_per_day`. Use
`--title`/`--body` for a manual report when no automatic failure signal exists.

## MCP server issues

`btk mcp` speaks newline-delimited JSON-RPC on stdio and is meant to be spawned by the harness.
If your harness does not see the tools, re-run `btk init --mcp`, check its MCP config for the
`btk` entry, and confirm the configured path is the absolute `btk` binary. Malformed frames return
JSON-RPC errors instead of crashing; `btk mcp --help` prints the tool list.

## Filter packs

`btk filters list` shows effective packs and where each came from. A custom pack at
`~/.config/btk/filters/<name>.toml` or `.btk/filters/<name>.toml` shadows a built-in pack with the
same name. Run `btk filters validate` to see per-path errors; a malformed pack is ignored and the
built-in behavior stays in place. `btk filters test <pack> --command 'pytest -q' --file out.txt`
shapes a sample through one pack without running the command.

## Installer and upgrade problems

- The installer verifies `SHA256SUMS` and fails closed on a missing or mismatched checksum; it does
  not install an unverified binary.
- Linux binaries need glibc as new as Ubuntu 24.04's; musl distributions such as Alpine are not
  supported because the pinned AWS-LC packages publish no musl archive. Build from source on an
  older glibc system or use the source fallback.
- If no release asset exists (including before the first tagged release), the installer falls
  back to building from source; that needs `git`, Blood 0.0.30 and Clang 16+.
- After upgrading the binary, run `btk doctor --verify` and re-run `btk init` if the binary path
  changed. See [upgrading.md](upgrading.md).

## Benchmarks

`btk bench` needs the repository's `bench/corpus` directory (or `--corpus <dir>`). It exits `1`
when `never_expand` or `exit_code_preserved` fails, which indicates a shaping regression rather
than a missing harness. `btk bench --json` gives the machine-readable report; see
[../bench/README.md](../bench/README.md) for the methodology and pinned baselines.
