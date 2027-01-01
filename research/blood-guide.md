# Blood, condensed for BTK

Everything here was checked against **blood 0.0.30** (`blood 0.0.30 (#b47e811c, store vintage #0a10e4f8)`),
installed on Linux x86-64 on 2027-01-01 from
`https://blood-lang.org/install.sh` (releases of `anomalyco/blood`; upstream `dev` HEAD at that
moment was `5e83ffd7b95f7bbe7a68fa68eadb8ed0ace0b995`). Blood is early pre-alpha and has **no
backward-compatibility promise before 1.0**: expect to run `blood rewrite --to X.Y.Z`.

Full upstream references, offline: `blood guide list`, `blood guide <topic>`, `blood show
<symbol>`, `blood map --sig '<glob>'`, `blood pkg search`. The skill lives at
`~/.blood/toolchains/v0.0.30/share/skill/SKILL.md`; guides at `~/.blood/toolchains/v0.0.30/share/guide/`.

## Install

```sh
curl -fsSL https://blood-lang.org/install.sh | sh        # -> ~/.blood, SHA-256 verified, atomic
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

Needs Clang 16+ (18+ on Linux arm64; Apple Clang 17+ on macOS 15 arm64), glibc 2.27+, a Haswell/Zen
CPU or newer. Compiler output cache: `~/.cache/blood` (outside the repo). Pin the compiler per
repo with `toolchain: "0.0.30"` in `package.blood`; `blood toolchain install/use/default/list`
manage versions.

## A project

```
package.blood          # Package { name, version, entry, src?, deps, test_deps, grants, toolchain? }
package.lock           # pinned deps (commit it)
src/main.blood         # namespace btk; pub fn main() -> u8
src/cli_tests.blood    # sibling tests, auto-discovered
```

```blood
Package {
    name: "btk"
    version: "0.0.1"
    entry: "btk.main"
    src: "src"
    deps: [Dep { name: "regex", source: .Blood }]
    test_deps: [Dep { name: "verify", source: .Blood }]
    grants: [
        Grant { via: ["http", "schedule"], source: .Blood, caps: [.Clock] }
    ]
}
```

`blood new app` generates this layout plus a `.gitignore` and `AGENTS.md`.

### Daily verbs

| Verb | What it does |
|---|---|
| `blood check` | Typecheck; incremental, never edits files |
| `blood test [TARGET] [-k TEXT]` | Runs tests; exits **2** on zero matches |
| `blood build [ENTRY] -o OUT [--target T] [--emit exe\|staticlib\|cdylib\|dylib\|ir]` | Native binary |
| `blood run [ENTRY \| FILE] -- args` | Build and run |
| `blood lint [--fix]` | Lints |
| `blood map [--sig] [--docs]` / `blood show SYM` | Inspect the symbol table |
| `blood pkg add\|remove\|update\|lock\|fetch\|why\|info\|search` | Dependencies |
| `blood guide <topic>` | Language docs, offline |

## Syntax that trips you up

The 0.0.30 rules, in the order the compiler enforces them:

- `let x = 0` (locals are mutable; **no `let mut`**). `x += 1` works.
- Parameters borrow. Call sites say `f(mut x)` / `f(move x)` to lend exclusively or give ownership.
- `pub` exports; bare items are private. `priv` marks hidden fields inside a `pub` struct.
- `needs { ... }` lists services, `fails { ... }` lists errors, **in that order, after `-> T`**.
- `?` propagates, `??` gives a default, `catch { E.V { .. } => x }` handles. Every `fails` call
  needs one of them (even inside `try { f()? }`). There is no `.unwrap()`.
- Errors: `fail .Variant {}` for a struct error, `fail .Variant` for a unit enum variant.
- Options and results: `.Some(x)`, `.None`, `.Ok(x)`, `.Err(e)`; `if x is .Some(v)`,
  `let .Some(v) = x else { .. }`.
- `match` pipes: `match s { "a" | "b" => .. }`. Arms must be exhaustive.
- Strings: `"hi $name (${u.age + 1})"`, `s.push(t)` (not `push_str`), `s[a..b]` is a `str` view
  into `s`, `.clone()` to own it. Block strings `"""` start their text on the **next** line.
  `//` and `///` comments only (`/* */` is refused).
- Types: `u8 u16 u32 u64 i64 f64 bool str`, `Vec<T>`, `Map<K,V>`, `Set<T>`, `Option<T>`,
  `Result<T,E>`, `Box<T>`, `Shared<T>`, `buf<T>`. `std.u64.MAX`, `x.to_u64()` (no `as`).
- Loops: `for i in 0..n`, `1..=n`; `loop (i: u64 = 0) { .. continue(i + 1) }`.
- Closures: `xs.filter { x => x.ok }`; a stored `fn(..)` cannot capture.
- Generics: `fn f<T: Show>(x: T) -> str`; traits with `impl Trait for Type`.
- `@derive(Copy)`, `@derive(Eq, Hash, Ord)`, `@derive(std.Json)`, `@derive(cli.Command)`,
  `@derive(http.Api)`, `@derive(abi.C)`. `@prelude` brings `Vec Box Option Map Ordering NotFound`.
- One statement per line, no trailing `;` needed. `.clear()` to reuse a buffer.

## Effects: `needs`, `fails`, `provide`

A function declares the ambient services it uses and the failures it raises:

```blood
fn save_note(path: str, body: [u8]) -> u64
    needs { std.sys.Fs, std.sys.Clock }
    fails { std.sys.IoError } {
    let ts = std.sys.Clock.now()
    std.sys.Fs.write_atomic(path, body)?
    ts
}
```

Tests and `main` bind concrete layers with `provide { std.sys.Host } { ... }` or
`provide { std.sys.MemFs }`. That is how BTK gets deterministic tests of filesystem, clock, env,
random and network code without mocks. `std.sys.Process.run` reports a nonzero exit as the
`std.sys.Nonzero` failure, so a failing child is an error, not a crash.

## Ownership and memory

- No garbage collector. Values are uniquely owned; `box`/`Vec`/`str` buffers are 24 bytes with
  short-string inline storage; `Box<T>` is 8 bytes.
- Sharing uses `Shared<T>` (atomic refcount, `linear`), `Channel<T>`/`Sink<T>`, and `x.share()`
  inside a `fork { .. }` scope.
- Views (`[T]`, `str` slices, `view T`) do not keep the buffer alive; `.to_owned()` / `.to_vec()`
  copy out. `.clone()` on a view keeps the view.
- `linear` types must be consumed: `defer bsqlite.Database.close(move db)`.
- Buffers free after last use even if C holds the pointer; pin with `defer keep(v)` across FFI.
- Arithmetic traps on overflow in dev and release; use `checked_add` / `std.u64.saturating_mul`
  where input drives the numbers.

## stdlib map (`blood guide std` for the exact signatures)

- Text/bytes: `str`, `std.text` (`join`, `show`, `from_utf8`, `decode_char`), `std.bytes.Bytes`,
  `std.enc.{hex_str,hex_decode_vec,base64_*}`, `std.path`, `std.mime`, `std.url`, `std.compress`.
- Collections: `Vec`, `Map`, `Set`, `std.OrderedMap`, `std.SecureMap`, `std.sort`.
- System (`needs`): `std.sys.Fs`, `std.sys.Stdio`, `std.sys.Env`, `std.sys.Process`,
  `std.sys.Clock`, `std.sys.Signals`, `std.sys.Net`, `std.sys.Poll`, plus `std.sys.Host` as the
  aggregate live layer and `std.sys.MemFs`, `Clock.Test/Fixed`, `Env.Test`, `Stdio.Capture`,
  `Random.Fixed`, `Fs.Empty` for tests.
- Data: `std.json` (`encode`/`decode` with `@derive(std.Json)`, `Cursor` for streaming),
  `std.crypto` (SHA-1/SHA-256/BLAKE2b/AES-GCM, **unaudited**), `std.time`, `std.Log` + spans.
- Concurrency: `std.tasks` (`scope`, `fork`, `all`, `race`, `with_timeout`, `PoolTasks`),
  `std.sync` (`Mutex`, `Shared`, `SingleFlight`, atomics), `std.sim` (simulated host).
- CLI: `@derive(cli.Command)` + `cli.parse<T>(args)` (`blood map --sig 'cli.*'`).
- Tests: `std.r#test.TempDir`, `std.test.assert_eq`.

## Tests, property tests and shrinking

```blood
test "greets" { assert greet("blood") == "hello, blood" }

test "saving never over-claims" (seed: u64, mut random: std.Tape) {
    let before = random.pick(100_000u64)
    let after = random.pick(100_000u64)
    assert btk.ledger.saved(before, after) <= before
}
```

- A `(seed: u64)` test runs seeds 0-7; `(seed: u64, mut random: std.Tape)` draws inputs with
  `random.pick(n)`, `random.draw<T>()`, `uint_span`, `vec`.
- On failure the runner **shrinks** to a small counterexample and prints a `--replay bt1_...`
  token. This was observed live: an overflowing assertion shrank to `before=0, after=1`.
- Flags: `--seed`, `--seeds START:COUNT`, `--fuzz N|Ns`, `--replay TOKEN`, `--engine vm|native`,
  `--dev`/`--release`, `--guard`, `--asan`/`--tsan`, `--timeout`, `--slowest N`, `--trace`.
- Attributes: `@tag("slow")`, `@skip("why")`, `@timeout(ms: 500)`, `@target(os: "linux")`.
- `pkg/verify` adds `verify.property(seed:, trials:)`, `verify.compare` (differential shrinking),
  `verify.ReachTracker` (catches vacuous passes), and `sim_fs_cut_sweep` crash sweeps.
  Add it with `blood pkg add verify --test`.

## `verify.spec` model checking

Finite-state model checking is built in; a violation prints the shortest path to it.

```blood
@derive(Eq, Ord, Hash, Copy)
struct Lock { inner: bool, outer: bool }

@derive(Eq, Ord, Hash, Copy)
enum Act { AInner, BOuter, CInner, DOuter }

@derive(Copy)
struct LockModel { interlock: bool }

impl verify.Model<Lock, Act> for LockModel {
    fn init(m: Self, mut out: Vec<Lock>) { out.push(Lock { inner: false, outer: false }) }
    fn actions(m: Self, s: Lock, mut out: Vec<Act>) { /* enabled actions */ }
    fn step(m: Self, s: Lock, a: Act) -> Option<Lock> { /* None = refused */ }
    fn check(m: Self, s: Lock, mut broken: Vec<verify.FailureId>) {
        if s.inner && s.outer {
            broken.push(verify.FailureId.invariant("lock", verify.FailureKind.Custom("both-open")))
        }
    }
}

test "an interlocked airlock never has both doors open" {
    let report = verify.spec<LockModel, Lock, Act>(LockModel { interlock: true }).try_explore(.{ name: "airlock" })
    assert report.verdict is verify.Proof.Proved { .. }
}
```

Verified in this repo's probe: the safe model reports `.Proved`, the unsafe one `.Violated`.
Drivers: `explore`, `liveness`, `conform` (model vs. real system), `linearizable`, `simulate`,
`fold()` (symmetry reduction), `breaks()` (mutation gate). `--replay` tokens are shared with the
property-test tape.

## Build targets, static builds, cross-compile

`blood build [ENTRY] -o OUT --target <name>`:

| Target | Status | Verified here |
|---|---|---|
| `linux-x64` (default) | CI-tested, release | yes: 662 KB stripped ELF, links only libc |
| `x86_64-unknown-linux-musl` | cross-compile | yes: **statically linked** once `musl-dev` is installed |
| `linux-arm64` | cross-built in CI | yes: arm64 ELF once `gcc-aarch64-linux-gnu` provides the linker |
| `macos-arm64`, `macos-x64` | CI-tested (macOS 15 floor) | not on this host |
| `windows-x64`, `windows-arm64` | experimental | not tried |
| `wasm32-unknown`, `wasm32-wasi` | needs `wasm-ld` | not tried |

Notes: cross-links need a linker and sysroot for the target (`BLOOD_CC`, `BLOOD_MUSL_SYSROOT`);
a hosted GitHub runner does not carry an aarch64 linker, so build each platform natively instead
of cross-building. `--emit staticlib|cdylib|dylib|ir` exists; `--emit-header out.h` writes a C
header for `@export`s. `BLOOD_CPU=generic` targets older CPUs.

## Packaging and dependencies

- First-party catalog is offline: `blood pkg search [QUERY]`, `blood pkg show NAME`.
  `blood pkg add NAME` appends a `Dep`; the `.Blood` source is pinned to the compiler's `vX.Y.Z`
  tag and recorded in `package.lock`.
- Adding a package that wants host capabilities fails closed and prints what to add:
  `blood pkg add http --caps Clock,Fs,Net,Process,Random,Scheduler`, then paste the `Grant`s for
  transitive deps into `package.blood`. `blood pkg lock` verifies and pins.
  `--frozen` fails instead of fetching.
- Capability names: `.Fs .Net .Process .Env .Stdio .Tty .Clock .Random .Db .Scheduler`. A `Dep`'s
  `caps` bounds what it may reach; `grants` covers transitive deps.
- Library packages published to Git tags are added with
  `blood pkg add github:owner/repo@v1.0.0`. There is no central registry. `blood new mylib --lib`.
- `blood build --std-store DIR` seals the precompiled std for faster CI (advanced).

## FFI

- C: `extern service S { fn op(p: T) -> R = "c_symbol" }` plus `ffi: Ffi { symbols: ["op"] }`, and
  `Link { c_sources, libs, include_dirs, ld_flags }`. `@export("f")` / `@c_fn` export Blood
  functions to C; `--emit staticlib|cdylib --emit-header out.h` builds a C-consumable library.
- Pure-Blood packages need **no FFI**: `bsqlite` (SQLite) runs in pure Blood, `regex` is pure,
  `std.crypto` is pure. `http` on TLS needs a `crypto`/`tls` backend, and AWS-LC (`tls.awslc` +
  `crypto.awslc`, `allow_ffi: true`) is the audited binding to use.
- `abi.C` derives C declarations; `bind.Pack` derives binary encoding.
- `std.os.Libc` is FFI and is **not** available inside `std.sys.Host`; use `std.sys.*` services
  instead. `std.os.args()` is the exception (needs only `std.sys.Env`).
- Callbacks across FFI use `@objc_block` (Darwin) or `@indirect fn`; the FFI guide covers
  lifetime pinning (`defer keep(v)`).

## Pitfalls seen while building the skeleton

- `std.os.args()` does **not** include the program name: `args[0]` is the first argument.
- `blood test` exits `2` when the filter matches nothing.
- `regex.Matcher.matches` is not a substring search; use `find_bytes_at` / `captures` for "contains".
- `if` branches need a typed value: `if c { .Some(x) } else { .None }` annotates fine, a bare `.None`
  in a `let` with no annotation does not.
- A block string's text begins on the line after `"""`.
- A failing child process arrives as the `std.sys.Nonzero` failure, so `Process.run` needs `?`,
  `catch` or `try`.
- `let mut` is gone; `str` has `push`, not `push_str`; `dbg(x)` requires a value-returning context
  or `let _ = dbg(x)`.
- Docs on the `dev` branch describe `http.server` / `http.client` as separate packages; in 0.0.30
  `http` is one package (`blood pkg add http`) exposing everything.
