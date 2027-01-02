# Security and privacy

BTK is local-first. It stores state on your machine, does not phone home, and only talks to the
network when you point it at an upstream (the proxy) or explicitly ask it to file a report. This
page describes exactly what is written where, what can leave the machine, and the limits of the
guarantees.

## What BTK stores locally

All paths are under `$BTK_HOME` when set, otherwise the XDG defaults (`~/.config/btk`,
`~/.local/share/btk`, `~/.cache/btk`).

| Store | Location | Contents | Redaction |
|---|---|---|---|
| Config | `~/.config/btk/config.toml` | your settings | n/a (you write it) |
| Ledger | `~/.local/share/btk/ledger.db` | one SQLite row per shaping/proxy/hook event: timestamp, harness, session id, route string, kind, token counts and saved tokens | route strings are not rewritten; keep secrets out of command lines as you normally would |
| Memory | `~/.local/share/btk/memory.db` | records added with `btk memory add`, assembled context, checkpoints and handoffs, ingested transcript items | redacted before storage (`btk.core.redact`) |
| Recall store | `~/.local/share/btk/recall/<id>.out` | the full, **untransformed** output of a shaped command (up to the retention/cap limits) | **not redacted** — it is the original bytes, kept so `btk recall <id>` / `--recall` works |
| Report state | `~/.local/share/btk/report.db` | report fingerprints, send state, issue URLs, daily counters | n/a (redacted excerpt is not stored here) |
| Hook failure hint | `~/.local/share/btk/last_hook_failure.txt` | last hook failure excerpt read by `btk report` | redacted when the report is built |
| Cache | `~/.cache/btk/` | temporary verification/ingest work, removed when done | n/a |

Things to know:

- The **recall store keeps original command output** so recovery is byte-exact. If a command
  printed a secret, that secret is in the recall entry until it ages out (`[recall] retention_days`,
  default 30 days) or is pruned (`btk recall --prune`, `max_entries` 200, `max_bytes` 64 MiB).
  Use `--tee` only to a path you control, and keep the recall directory private to your user.
- **Redaction is best-effort, not a security boundary.** `btk.core.redact` masks `$HOME`, e-mail
  addresses, known key prefixes (`sk-`, `ghp_`, `AKIA`, …), long hex blobs, `Bearer <token>` and
  `key=value` credentials before memory writes, hook-failure excerpts, MCP tool output and reports.
  It can miss arbitrary secrets; never paste secrets into `btk memory`, `btk report --body`, or a
  command line you expect to be recorded.
- BTK does not encrypt its local stores. Protect them with your OS account and disk permissions.
- Shares: the ledger, memory store, recall store, report state and config never leave the machine
  unless you copy them yourself.

## What never leaves the machine

- The ledger, memory store, recall store, config, report database and generated reports stay local.
- `btk gain`, `btk doctor`, `btk exec`, `btk bypass`, `btk recall`, `btk filters`, `btk memory`,
  `btk context`, `btk corpus`, `btk bench`, `btk hook` and `btk mcp` make no network requests.
- There is no telemetry, analytics, update check or usage upload.
- `btk memory ingest` only reads local harness transcript files that you or the selected harness
  point it at.

The two commands that can use the network are:

- **`btk proxy`** — forwards model requests from your harness to the configured upstream
  (`anthropic_upstream`, `openai_upstream`, or `[proxy.upstreams.<name>]`). It edits only the
  cache-safe suffix of the request (after the provider cache boundary); responses stream through
  unchanged. The listener binds to `127.0.0.1` only and has no authentication, so any local
  process can use it — do not expose it with a port forward. Point it at upstreams you trust. A
  cache-safe edit can prune, dedupe or cap tool results; cut tool results carry a recall id and
  the original stays in your local recall store.
- **`btk report`** — only when you opt in (see below). It sends one redacted defect report to the
  GitHub API (`[report] api_base`, default `https://api.github.com`) using `GITHUB_TOKEN`.

The installer downloads release assets from GitHub (checksum-verified, failing closed on a
mismatch); `curl | sh` is a network fetch you initiate.

## Report opt-in flow

Reporting is off by default. `btk report` refuses with
`reporting is disabled (set [report] enabled = true in the config)` until you add:

```toml
[report]
enabled = true
# optional: repo = "irfndi/btk", labels = ["btk-report"], max_per_day = 5,
#           api_base = "https://api.github.com"
```

When enabled, the flow is:

1. **A failure signal is required.** BTK looks at the last 7 days of the ledger for an event whose
   kind or route names an error/fail, and at `<data>/last_hook_failure.txt`. Successful commands
   alone produce `nothing_to_report`. Or pass both `--title` and `--body` for a manual report.
2. **Local redaction and clipping.** The title, route, kind, harness and excerpt are passed through
   the redaction rules and clipped (800-byte automatic excerpt, 120-byte title, 8 KiB manual body)
   before anything else happens.
3. **Fingerprint dedupe.** A SHA-256 fingerprint of the normalized signature is stored in
   `report.db`; the same defect is filed at most once (at-most-once is also modelled in TLA+).
4. **Daily cap.** `[report] max_per_day` (default 5) limits filings per day.
5. **Explicit confirmation.** Nothing is sent unless you pass `--yes` (or confirm the interactive
   prompt); `--dry-run` prints exactly what would be filed and sends nothing.
6. **One API call.** BTK posts a GitHub issue (`POST /repos/<repo>/issues`) with the label set and
   the redacted body, using `GITHUB_TOKEN` as `Authorization: Bearer`. The token is never printed.

If `GITHUB_TOKEN` is missing, output is `GITHUB_TOKEN is not set; nothing was filed` and the
process exits `1`. The report body itself states which fields were redacted.

## File permissions and config edits

`btk init`, `btk uninstall` and `btk init --mcp` modify harness config files carefully:

- New config/settings files are created `0600`.
- Existing files keep their current permission bits and symlink targets; writes are atomic so a
  chmod failure leaves the old file intact.
- Existing files are backed up once as `<file>.btk.bak` before the first change.
- Hardlinks and dangling symlinks fail closed (in both dry-run and apply) rather than risk
  overwriting a shared or missing target.
- `--dry-run` and `--json` never echo raw config or instruction contents.
- `btk doctor --verify` warns when a harness settings file is group/world readable instead of
  `0600`.

## Cryptographic limits

BTK uses Blood's `std.crypto` for SHA-256 fingerprints and FNV-1a for recall ids. These primitives
are **unaudited** and are used for dedupe, content addressing and report fingerprints only — they
are not a security boundary, and the recall id is not a cryptographic secret. The proxy's HTTPS
upstream connection uses the pinned `tls.awslc` FFI package, which is early and unaudited; the
loopback listener itself is plain HTTP (local only). Do not treat BTK's local stores as
tamper-proof against other processes running as your user.

## Fail-open behaviour and safety

On the hot path a BTK error never blocks or alters your command: hook errors, timeouts, malformed
JSON, bad config and a missing binary leave stdout/stderr, the exit code and the signal untouched;
`btk exec` preserves the child's exit code and stderr and only cuts output with a working recovery
reference (`btk recall <id>` or `--tee`); `btk bypass` passes everything through byte-for-byte.
See [cli.md](cli.md) and [architecture.md](architecture.md) for the full contract.
