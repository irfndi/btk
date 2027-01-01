# Blood capability report for BTK

Toolchain: **blood 0.0.30** (`#b47e811c`, store vintage `#0a10e4f8`), installed from
`https://blood-lang.org/install.sh` on Linux x86-64 (Ubuntu 24.04, Clang 18.1.3) on 2027-01-01.
Upstream `anomalyco/blood` `dev` HEAD at that time: `5e83ffd7b95f7bbe7a68fa68eadb8ed0ace0b995`.
The installer ran clean in about four seconds (SHA-256 verified release archive, atomic publish to
`~/.blood`, no build from source needed).

Every "verified" row below was exercised on this machine in a throwaway Blood package
(`btkprobe`) with real `blood test` / `blood build` / `blood run` runs; nothing here is inferred
from docs alone unless the row says so.

## Summary

| Capability | Status | Evidence |
|---|---|---|
| HTTP server | Works | `http.serve(18080)` on a `@derive(http.Api)` service; `curl /ping` got `{"id":1,"text":"pong"}`, `/ping/9` got `404` |
| HTTP client (buffered) | Works | derived typed client over `http.Call.Loopback`; `http.Client` service with `Live`/`Reactor`/`Stub` layers documented in the package |
| SSE + streaming | Works | `http.SseWriter` frame + `http.SseParser` round trip passed; client streaming `http.HttpStream.{open,next_chunk,next_sse,for_each_sse,close}` and server `StreamAction.StartSse` + `SseHub` exist in 0.0.30 |
| JSON | Works | `std.json.encode`/`decode<T>` with `@derive(std.Json)` round-tripped a struct |
| Subprocess spawn, pipes, exit codes | Works | `std.sys.Process.run` returned `Exit.Code { code: 3 }` with stdout and stderr captured |
| Subprocess streaming pipes | Works | `std.sys.spawn_io` / `spawn_stdin` / `spawn_stdout_raw` with `read_stdout_within`, `wait_within`, `write_all`, `abort` |
| Subprocess timeout | Works | `std.sys.timeout(mut cmd, ns)` and `Command.timeout_ns`: the child is SIGKILLed and `Output.timed_out` is set |
| Signals | Works | `std.sys.Signals` service, `SignalWatcher`, `Signal.from_number/number`; `http.serve_on_signals` for graceful shutdown |
| Filesystem | Works | `std.sys.Fs` (`read_text`, `read`, `write`, `list`, `exists`, `make_dir_all`, `open`); `std.sys.MemFs` layer for tests; `std.r#test.TempDir` |
| Embedded storage (SQLite) | Works, pure Blood | `bsqlite`: `Database.open_memory_rw`, `CREATE TABLE`, parameterised `INSERT`/`SELECT` through `query_params` — no C, no FFI. Typed layer `sql.sqlite` on top |
| Hashing | Works, **unaudited** | `std.crypto.sha256("hello")` → `2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824`; Blake2b/SHA-1 also present. Blood's own docs flag all of `std.crypto` as unaudited |
| Regex | Works | `regex.Matcher.compile("[0-9]+", .{})` then `find_bytes_at` returned span `1..2` on `"a1 b22 c333"` |
| ANSI / terminal handling | Works | `ansi` package (`is_control`, `find_control`, `sequence_end`, `strip_into` with `Strip.All` / `Strip.KeepPairs`); `terminal` + `tui` for full-screen UI; both added and typechecked |
| Arg parsing | Works | `@derive(cli.Command)` + `cli.parse<Cli>(args)` compiled and parsed flags |
| Config parsing | Works | `toml` (parse, edit, format, preserves comments) and `config` (dotenv + TOML, secrets kept out of error text) added and typechecked |
| Static binaries | Works | `--target x86_64-unknown-linux-musl` produced a statically linked ELF after `apt install musl-tools` |
| Cross-compile | Works with a linker | `--target linux-arm64` produced an aarch64 ELF after `apt install gcc-aarch64-linux-gnu`; without it the link fails |
| Dependency manifest | Works | `package.blood` + `package.lock`; `blood pkg add` with `--caps`, `grants` for transitive deps, `blood pkg lock` verified 13 deps |
| GitHub Actions | Works | `.github/workflows/ci.yml` installs Blood with the vendor script and runs `blood check` / `blood test` / `blood build` on `ubuntu-24.04` |
| Property tests + shrinking | Works | `(seed: u64, mut random: std.Tape)` test ran seeds 0-7; a deliberately overflowing version shrank from a random draw to the minimal counterexample and printed a `--replay` token |
| `verify.spec` model checker | Works | probe model (an airlock) returned `.Proved` with the interlock and `.Violated` without it |
| FFI to C | Works | `extern service`, `@export`, `Link { c_sources, libs }`, `--emit staticlib|cdylib --emit-header`; documented and used by `tls.awslc`, not needed by any BTK layer below |

## Per-capability notes and gaps

### HTTP server + client, SSE and streaming

`http` is one package in 0.0.30 (`blood pkg add http --caps
Clock,Fs,Net,Process,Random,Scheduler`). Everything BTK's `proxy` layer needs exists: HTTP/1.1 and
HTTP/2, routing with path parameters, SSE framing in both directions, WebSocket upgrades,
streaming bodies over a `Reactor`, and in-process loopback testing (`http.Call.Loopback`,
`http.TestServer`) so proxy behaviour can be tested end to end without binding a port.

Gaps and cautions:

- The high-level `http.App` service answers with a complete `Response`; **streaming responses need
  the lower-level `StreamApp`/`Exchange` model** (`add_stream`, `StreamAction.StartSse`,
  `RouterBuilder.add_with_plan`). This is where the proxy will live, and it is the most
  API-heavy part of the codebase — budget for it.
- The `dev` branch docs describe `http.client` / `http.server` as separate packages. In 0.0.30
  they are merged into `http`; expect churn here on upgrade.
- TLS is opt-in with no default backend. For upstream HTTPS the options are `tls.awslc` +
  `crypto.awslc` (audited AWS-LC, `allow_ffi: true`, auto-downloaded), `tls.Unaudited` (pure
  Blood, unaudited — tests only) or `tls.Disabled`. **Decision for the proxy:** local harness
  traffic is plain HTTP on loopback, so BTK can ship `tls.Disabled` by default and add
  `tls.awslc` for upstream endpoints, failing open when TLS is unavailable.

### Subprocess: pipes, signals, timeouts

`std.sys.Process.run(std.sys.command(prog))` returns `Output { status, stdout, stderr, timed_out,
elapsed_ms }` and reports a nonzero exit as the `std.sys.Nonzero` failure — which is exactly the
fail-open shape the `exec` layer needs (the child's exit code, stderr and signal all survive).
`spawn_io`/`spawn_stdin`/`spawn_stdout_raw` give incremental pipes with `read_within`/`wait_within`
deadlines, `abort` (SIGKILL), and `Command.timeout_ns`. `std.sys.Signals` watches SIGINT/SIGTERM.
Nothing missing.

### Storage

`bsqlite` is a complete pure-Blood SQLite 3 implementation (WAL, transactions, `RETURNING`,
typed params, `open_memory_rw` for tests); it needs no FFI and no C toolchain, so BTK's memory
store and token ledger can be one SQLite file. `sql.sqlite` adds a typed query layer.
Alternative if a file-based store is ever preferred: `std.sys.Fs` + `std.json`. Nothing missing.

### Hashing and crypto

`std.crypto` covers SHA-1/SHA-256/BLAKE2b/AES-GCM/BLAKE3 in pure Blood, which is enough for
fingerprinting, dedupe keys and integrity checks. **Blood's documentation explicitly says its
cryptography and TLS are unaudited and not for production.** BTK must use hashing only for
content-addressed dedupe over local data, never for a security claim, and should not rely on
`std.crypto` for anything an attacker controls. This is a caveat, not a blocker.

### Regex and terminal text

`regex` is a from-scratch engine (DFA/Pike VM with an Aho-Corasick prefilter, POSIX dialects,
SIMD paths) — it is the engine behind the site's "2.37× faster than ripgrep" claim, so BTK's
sorting and grouping rules can be pattern-driven. One trap: `Matcher.matches` is not a substring
search; use `find_bytes_at`/`captures`.

`ansi` detects and strips terminal control sequences (`Strip.All`, `Strip.KeepPairs`), which is
what the `exec` layer needs to preserve colour while capping output. `terminal` and `tui` exist
for a full-screen UI (they need `allow_ffi: true`) and are not needed for a CLI.

### CLI and config

`@derive(cli.Command)` gives flags, short names, defaults, `Option<T>` and help text, plus
`cli.help`/`cli.render_error`/`cli.complete` (shell completion). Parsing failures are a typed
`cli.Usage` error, so `btk` can print usage and exit 2.
Config: `toml` parses and edits TOML while keeping comments, and `config` layers `.env` + TOML
with secrets kept out of error messages. `btk` config can be a single TOML file under the user's
config directory; no gap.

### Binaries, targets and CI

The default Linux build is a 662 KB stripped ELF linking only libc. A static binary is one flag
away (`--target x86_64-unknown-linux-musl`, needs `musl-dev` on the build host). Cross-compiling
to `linux-arm64` works once a linker is present (`gcc-aarch64-linux-gnu`); GitHub's `ubuntu-24.04`
runner does not ship one, so **build each platform natively in a CI matrix rather than
cross-compiling**. macOS arm64/x64 targets are CI-tested upstream; Windows is experimental
(`windows-x64`, clang + lld-link + MSVC). BTK's charter already plans Windows via WSL/Git Bash.

Blood ships no GitHub Action of its own; the vendor `install.sh` is a POSIX script that needs
`curl` and `sha256sum`, both present on hosted runners. Our workflow does exactly that and the
steps (`blood check`, `blood test`, `blood build`, smoke run) pass locally.

### Property tests, shrinking and the model checker

This is the strongest part of the toolchain for BTK's "numbers or it didn't happen" rule:
property tests with automatic shrinking and `--replay` tokens are built into `blood test`, and
`pkg/verify` adds differential property checking, reachability tracking, simulation, and a real
finite-state model checker (`verify.spec` → `explore`/`liveness`/`conform`/`linearizable`, with
`fold()` symmetry reduction and `breaks()` mutation testing). The airlock probe proving and
violating as expected confirms the model checker works out of the box.
`pkg/verify` has to be added as a `test_deps` entry.

## Real blockers

None for the first wave. The risks to track:

1. **Pre-alpha churn.** No backward compatibility before 1.0; `http` package layout already
   differs between 0.0.30 and `dev`. Pin `toolchain: "0.0.30"` in `package.blood` and migrate with
   `blood rewrite --to X.Y.Z`.
2. **Unaudited crypto/TLS.** No security claims from `std.crypto`; upstream TLS needs
   `tls.awslc` (FFI) and is the one external native dependency any BTK layer might pull in.
3. **Streaming server API surface.** The proxy's streaming path goes through `StreamApp`/
   `Exchange`, not the simple `http.App`. It is supported and tested upstream, but it is the
   riskiest integration surface in the first wave.
4. **Windows.** Experimental in Blood; out of scope until after Linux/macOS.
5. **Cross-compilation needs host linkers.** Native per-platform CI is the answer.

## Workarounds for the gaps that remain

- No prebuilt Windows binary: ship Linux/macOS first, document WSL/Git Bash.
- No central package registry: BTK is one package inside one repo; internal modules need no
  publishing.
- No built-in sandbox for the `exec` layer: `std.sys.Process` + `spawn_*` give full control over
  pipes, signals and timeouts, so BTK implements its own supervision rather than relying on a
  language facility.
- Docs on `dev` ahead of the 0.0.30 release: read `blood guide` from the installed toolchain, not
  the website.
