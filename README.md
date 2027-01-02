# BTK — Blood Token Killer

One binary, one install line, any harness: BTK makes coding-agent sessions cheaper, longer-lived
and faster without changing how you work.

BTK is written entirely in [Blood](https://blood-lang.org) ([anomalyco/blood](https://github.com/anomalyco/blood))
and ships as a single `btk` binary. It shapes noisy command output (`exec`), runs a
prompt-cache-safe local gateway for LLM traffic (`proxy`), keeps a local harness-agnostic memory
and budgeted context store (`memory`, `context`), and wires itself into each harness through hooks,
an instruction block and a skill (`init`, `hook`, `adapters`). Everything on the hot path fails
open: if BTK errors, the harness behaves exactly as it did before.

> **Status: pre-alpha.** Built against Blood **0.0.30**, which is itself pre-alpha. No backward
> compatibility is promised before Blood 1.0; the toolchain version is pinned in
> [`package.blood`](package.blood).

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/irfndi/btk/main/scripts/install.sh | sh
btk init
```

The installer detects Linux x86_64/aarch64 (glibc) or macOS arm64/x86_64, downloads the matching
release asset (`btk-linux-x86_64-glibc`, `btk-linux-arm64-glibc`, `btk-macos-arm64`,
`btk-macos-x86_64`), verifies its SHA-256 against the release's `SHA256SUMS` and **fails closed**
on a missing or mismatched checksum, then installs:

| What | Default location | Override |
|---|---|---|
| `btk` binary | `~/.local/bin/btk` | `BTK_INSTALL_DIR` |
| capability corpus | `~/.local/share/btk/capabilities.yaml` | `BTK_DATA_DIR` / `XDG_DATA_HOME` |
| agent skill | `~/.local/share/btk/skills/btk/SKILL.md` | `BTK_DATA_DIR` / `XDG_DATA_HOME` |

`btk init` reads the corpus from `./corpus/capabilities.yaml` or the installed copy and wires the
detected harnesses. Pin a release with `BTK_VERSION=v0.0.1`, or point at a mirror with
`BTK_RELEASE_BASE`. If no release asset exists for the platform (including before the first
release is published), the installer falls back to building from source with Blood — that path
needs `git`, Blood 0.0.30 and Clang 16+ (see [Build from source](#build-from-source)).

The prebuilt Linux binaries are dynamically linked against glibc and built natively on Ubuntu
24.04, so they need a glibc as new as Ubuntu 24.04's (use Ubuntu 24.04+ or an equivalent distro).
musl distributions such as Alpine are not supported yet: the pinned `crypto.awslc`/`tls.awslc`
packages publish no musl archive, so neither the release assets nor the source fallback target
musl.

If `~/.local/bin` is not on your `PATH`, add it or run `~/.local/bin/btk init`. The installer
prints `next: btk init` when it finishes.

### Releasing (owner)

The `release` workflow builds all four targets natively on matching runners (`ubuntu-24.04`,
`ubuntu-24.04-arm`, `macos-15`, `macos-15-intel`; no cross-compile linker needed), with Linux
binaries dynamically linked against glibc rather than static musl. It generates `SHA256SUMS`,
smoke-tests the installer against the assembled assets and attaches the binaries, checksums,
corpus and skill to the GitHub release. `workflow_dispatch` is a dry run that builds and verifies
everything and uploads the assembled bundle as a workflow artifact without creating a release.
Release tags are built from the tagged commit; the repository default branch must be `main` so
normal clones and the Actions UI see the current tree.

For user-facing changes, add a [changeset](.changeset/README.md). Changesets opens a version PR;
merging that PR updates the version and changelog but does not tag or publish a release. When
ready, the owner pushes a `v<version>` tag on the release commit to trigger the release workflow.
The tag must match the CLI version reported by `./btk version` (and `package.blood`).
The repository must allow GitHub Actions to create pull requests under **Settings → Actions → General**.

## How it works

- **`exec`** runs a shell command, classifies its output (tests, builds, lint, git, search,
  listing, docker, net, generic) and prints the same signal with fewer tokens. The child's exit
  code, stderr and signal are preserved; cut output keeps a recall id (`btk exec --recall <id>`).
  Customize the extra shaping rules with [TOML filter packs](filters/).
- **`proxy`** is a loopback-only HTTP gateway for Anthropic Messages and OpenAI Chat
  Completions. It edits only the cache-safe suffix after the cache boundary (dedupe, prune, cap
  tool results) and streams pass-through responses unchanged.
- **`memory` + `context`** keep a local SQLite store: add/search/list/export/prune notes, ingest
  Claude/opencode transcripts, assemble a budgeted context block, and checkpoint/handoff/resume a
  session.
- **`adapters`** detect installed harnesses from `corpus/capabilities.yaml` (binary, config dir,
  env signals) and install BTK into them; `uninstall` removes only BTK's own entries.
- **`ledger` + `gain`** record every shaping/compression event in an append-only SQLite ledger
  (`~/.local/share/btk/ledger.db`) and summarise tokens saved per command and session.
- **`corpus`** validates the capability corpus, generates the compatibility matrix and
  `docs/capabilities.md`, and gates implemented capabilities on named evidence artefacts.

### Per harness

1. `btk init` reads the harness registry from `corpus/capabilities.yaml` (installed copy when the
   repo is not the current directory) and detects which harnesses are present.
2. For each harness with an adapter it merges hook entries into the harness settings, appends or
   replaces a marker-fenced block (`<!-- btk:begin -->` … `<!-- btk:end -->`) in the harness
   instruction file, and writes `skills/btk/SKILL.md` into the harness skill directory. Every
   modified existing file is backed up once as `<file>.btk.bak`.
3. Hooks call `btk hook <event> --harness <id>`: session/prompt events inject budgeted memory
   context, post-tool events shape tool output within budget, and pre-compaction events save a
   checkpoint. Unknown or malformed payloads pass through unchanged.

| Harness | Wiring on `main` | Verified by |
|---|---|---|
| Claude Code | hook adapter (`~/.claude/settings.json`, `CLAUDE.md`, skill): session, prompt, output and compaction events | `src/adapters_tests.blood` (init, idempotent rerun, uninstall, hooks) |
| OpenAI Codex CLI | hook adapter (`~/.codex/hooks.json`, `AGENTS.md`, skill); requires trusting BTK via `/hooks` | `src/adapters_tests.blood` |
| Gemini CLI | hook adapter (`~/.gemini/settings.json`, `GEMINI.md`, skill): `AfterTool`, `BeforeModel`, `AfterModel` | `src/adapters_tests.blood` |
| opencode | V2 plugin (`~/.config/opencode/plugins/btk.ts`), `AGENTS.md`, skill | `src/adapters_tests.blood` |
| GitHub Copilot CLI | hook adapter (`~/.copilot/hooks/btk.json`, instructions, skill) | `src/adapters_tests.blood` |
| Qwen Code | Gemini-style hook adapter (`~/.qwen/settings.json`, `QWEN.md`, skill) | `src/adapters_tests.blood` |
| Factory Droid, Devin Local, Auggie | hook adapter writes lifecycle hooks, instruction block and skill; no documented output-replace field, so tool-output shaping stays neutral and the block points at `btk exec --` | `src/adapters_tests.blood` |
| Grok Build | Agents Window hooks (`~/.cursor/hooks.json`, flat camelCase), rules and skill; MCP tool-output rewrite only | `src/adapters_tests.blood` |
| Kilo Code | TypeScript plugin (`~/.config/kilo/plugin/btk.ts`), `AGENTS.md`, skill | `src/adapters/spec.blood` (shape covered by adapter tests) |
| Cline, Amp, goose, OpenHands, Zed, Continue, Crush, Aider, Trae | rules/skill-only fallback: instruction block tells the agent to prefer `btk exec --` and `btk memory` | `src/adapters_tests.blood` |
| Remaining tier-2/tier-3 harnesses in the corpus | detection only; `btk init` notes "no adapter yet" | `corpus/capabilities.yaml`, `research/harnesses.md` |

Live sessions were not exercised against each vendor product; the adapter tests drive the built
binary with temporary homes and realistic configs/hook payloads.

## Commands

| Command | What it does | Status on `main` |
|---|---|---|
| `btk version` | print `btk <version>` | shipped |
| `btk doctor [--json]` | check version, config, ledger path and `BTK_HOME` | shipped |
| `btk gain [--since <span\|ts>] [--harness <h>] [--json]` | tokens saved per command and per session | shipped |
| `btk exec [--raw] [--tee <file>] [--budget <bytes>] [--kind <name>] [--recall <id>] [--timeout <ms>] -- <command...>` | run a command through transparent output shaping | shipped |
| `btk recall <id>` / `btk recall --list` / `btk recall --prune` | print a stored full output, list entries, or apply the TTL/caps | shipped |
| `btk proxy [--port <p>] [--upstream anthropic=<url>] [--upstream openai=<url>] [--budget <n>] [--profile <name>] [--status]` | loopback HTTP gateway for Anthropic/OpenAI traffic | shipped (loopback listener plain HTTP; HTTPS upstreams via `tls.awslc`) |
| `btk proxy service install\|uninstall\|status\|start\|stop` | user-level systemd --user unit or launchd plist for the loopback proxy | shipped |
| `btk launch <claude\|codex\|opencode> [args...]` | ensure the loopback proxy is healthy, export its base URL to that child only, then exec the harness | shipped |
| `btk memory <add\|search\|list\|export\|prune\|ingest\|merge>` | local harness-agnostic memory store | shipped |
| `btk context [--budget <n>] [--harness <h>] [--session <s>] [--json]` / `context checkpoint\|handoff\|resume` | assemble budgeted context; checkpoint and resume sessions | shipped |
| `btk init [--agent <id>]... [--all] [--dry-run] [--json] [--proxy]` / `btk uninstall ...` | detect installed harnesses and wire/remove BTK (`--proxy` adds loopback base URLs) | shipped (20 supported harness ids: hook, plugin and rules-only adapters) |
| `btk hook <event> [--harness <h>]` | harness hook entry point (fail-open JSON on stdin/stdout) | shipped |
| `btk report [--dry-run] [--json] [--yes] [--repo <owner/repo>] [--labels a,b]` | opt-in, redacted, deduped defect report filed through the GitHub API | shipped (disabled by default; `--dry-run` never sends) |
| `btk corpus validate\|coverage\|gen\|docs [--check] [--file <p>]` | validate corpus, check coverage (implemented capabilities need named evidence artefacts), regenerate the compatibility matrix and `docs/capabilities.md` | shipped |
| `btk ledger add\|path` | internal utility used by tests and layers | shipped |

`btk help` prints the same surface. Exit codes: `0` success, `1` reported problem, `2` usage error.

## For coding agents

If you are an agent in a repository or harness using BTK:

- Prefer `btk exec -- <command>` for noisy commands (tests, builds, logs, `git status`,
  `git diff`, `rg`). Output is shaped; the exit code is preserved.
- Check savings with `btk gain` (add `--json` for machine-readable output).
- Use `btk memory add <text>` / `btk memory search <query>` and `btk context [--budget <n>]` to
  recall facts across sessions.
- BTK fails open: if any `btk` command errors or is missing, run the original command and keep
  working. Never paste secrets into `btk memory`; BTK redacts what it can but is not a security
  boundary.

The full agent skill is [`skills/btk/SKILL.md`](skills/btk/SKILL.md); `btk init` installs it into
each wired harness's skill directory. `btk init` also injects this block into the harness
instruction file:

```markdown
<!-- btk:begin -->
## BTK (Blood Token Killer)

BTK is wired into this harness. Prefer `btk exec -- <command>` for noisy commands and run
`btk gain` to see tokens saved. Essential commands: `btk exec`, `btk gain`, `btk memory add`,
`btk memory search`, `btk context`, `btk report`.

Skill: `<harness skill path>`
<!-- btk:end -->
```

## What is verified, and by what

| Area | Proof |
|---|---|
| Typecheck, build, all tests | `.github/workflows/ci.yml`: `blood check`, `blood build`, `blood test`, corpus checks, smoke run, installer smoke test |
| CLI routing and usage | `src/cli_tests.blood` (version, unknown command exit 2, help surface) |
| Tokens, budget, conservation, fingerprint, redaction, config | `src/core_tests.blood` (property tests, seeds 0–7, shrinking) |
| Ledger and gain reporting | `src/ledger_tests.blood` (conservation property, real-binary integration, corrupt-ledger recovery) |
| Exec shaping | `src/exec_tests.blood` (budget, idempotence, random bytes, classification properties) and `src/exec_e2e_tests.blood` (recorded fixtures through the built binary) |
| Proxy cache safety and streaming | `src/proxy_tests.blood` (cache boundary, valid JSON, dedupe/prune markers, profiles) and `src/proxy_e2e_tests.blood` (SSE streaming, pass-through, suffix-only edits) |
| Reporting | `src/report_tests.blood` (local GitHub API stub: exact request shape, secret/home/email redaction, fingerprint dedupe, daily cap, opt-in gate, dry run) |
| Memory and context | `src/memory_tests.blood` (merge laws, random ingest, redaction, budget cap, ingest/search/export/prune e2e, checkpoint/resume, cross-store merge) |
| Adapters, init, hooks | `src/adapters_tests.blood` (claude-code, codex, gemini-cli, opencode init/idempotency/uninstall; landscape adapter shapes; hook rewriting; fail-open on garbage payloads; lifecycle memory injection) |
| Corpus | `src/corpus_tests.blood` (validation, coverage gate on evidence artefacts, deterministic matrix and `docs/capabilities.md`, malformed-corpus reporting) |
| Replay corpus | `src/replay_e2e_tests.blood` (recorded hook payloads under `tests/fixtures/replay/` through `btk hook`, command output fixtures through `btk exec` and `--recall`) |
| Formal invariants | `verify/lean` (accounting conservation, shaping budget/exit/subseq, cache prefix, memory merge; CI rejects `sorryAx`) and `verify/tla` (ledger crash recovery, proxy cache state machine, report at-most-once, concurrent store writers), run by `.github/workflows/verify.yml` |
| Installer and release assets | `scripts/smoke-install.sh` (fake release in a temp HOME: `version`, `doctor`, `gain --json`, `init` corpus lookup, checksum-mismatch/missing-checksum/unlisted-entry fail-closed, pinned missing asset, source fallback) and `.github/workflows/release.yml` (native glibc/macOS builds, dynamic glibc check on Linux, SHA256SUMS verification, assembled-release smoke test) |

Not yet proven: live HTTPS calls to real model providers, live end-to-end sessions inside each
vendor harness, Windows, and the still-planned parts of the corpus (PreToolUse command rewrites,
MCP registration, proxy base-URL wiring, `btk doctor` live hook verification, ledger export).

## Caveats

- **Blood is pre-alpha** (`0.0.30`, pinned). Language and package APIs can change; upgrade with
  `blood rewrite --to X.Y.Z` and expect churn in packages such as `http`.
- **Unaudited crypto and TLS.** Blood's `std.crypto` (including SHA-256, used for fingerprints,
  dedupe keys and checksums) is unaudited and is not a security boundary. The proxy listener is
  plain HTTP on loopback; HTTPS upstreams use `tls.awslc` (FFI), which is early and unaudited and
  is covered by loopback e2e tests against plain stubs rather than against live providers.
- **Harness support is uneven.** Twenty harness ids have an adapter: eleven hook/plugin adapters
  and nine rules/skill-only fallbacks. The rest of the corpus is detection-only, and the corpus
  records the confidence of every per-harness mechanism claim.
- **Cross-compilation needs a host linker.** Release builds therefore run natively on matching
  runners (`ubuntu-24.04`, `ubuntu-24.04-arm`, `macos-15`, `macos-15-intel`). Linux release
  binaries are dynamically linked against glibc (`linux-x64`/`linux-arm64`), not static musl:
  `crypto.awslc` and `tls.awslc` declare prebuilt AWS-LC archives only for `linux-x64`,
  `linux-arm64`, macOS, Windows, iOS and Android, so `--target x86_64-unknown-linux-musl` fails
  with `package 'crypto.awslc' declares no prebuilt native archive for target` until upstream
  publishes a musl archive. macOS binaries are native.
- **Windows is out of scope for now**; WSL and Git Bash are the planned path.

## Build from source

```sh
curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.30   # Blood toolchain (pinned in package.blood)
export PATH="$HOME/.blood/bin:$PATH"
sudo apt-get update && sudo apt-get install -y git clang   # Debian/Ubuntu; clang 16+
blood check && blood test && blood build -o ./btk
./btk version
```

Blood needs Clang 16+ (Clang 18+ on Linux arm64 and non-Windows arm64 macOS). Linux builds link
glibc dynamically; the prebuilt release assets are built on Ubuntu 24.04, so older glibc systems
should build from source. musl is currently unsupported because the pinned AWS-LC packages ship no
musl archive.

## Documentation

- [docs/architecture.md](docs/architecture.md) — layer contract, command surface, ledger schema,
  config, invariants, how to add a layer
- [corpus/capabilities.yaml](corpus/capabilities.yaml) — capability corpus (source of truth)
- [docs/capabilities.md](docs/capabilities.md) — generated capability tables per layer with
  status, evidence types and real evidence artefacts
- [corpus/compatibility-matrix.md](corpus/compatibility-matrix.md) — generated harness × capability
  matrix
- [skills/btk/SKILL.md](skills/btk/SKILL.md) — agent skill
- [research/harnesses.md](research/harnesses.md) — harness extension-point research
- [research/blood-capability-report.md](research/blood-capability-report.md) — what Blood 0.0.30
  can and cannot do for BTK
- [research/blood-guide.md](research/blood-guide.md) — condensed Blood language notes
- [verify/README.md](verify/README.md) — Lean 4 and TLA+ obligations

## License

MIT — see [LICENSE](LICENSE).
