# AGENTS.md

BTK is a Blood package: `package.blood` + `.blood` sources under `src/`.

## Commands

```sh
export PATH="$HOME/.blood/bin:$PATH"   # Blood toolchain, pin `toolchain:` in package.blood
blood check                            # typecheck
blood test                             # runs every test, including seeds 0-7 of property tests
blood build -o ./btk                   # native binary
./btk version
```

After changing a public signature run `blood check` first; `blood test` and `blood build` both fail
on a refused definition. `blood guide list` and `blood guide <topic>` are the language reference;
`blood map --sig 'std.*json*'` looks up stdlib signatures; `blood pkg search` searches the
first-party catalog before you hand-roll a helper.

## Repo map

- `src/main.blood` — the single entry point (`btk.main`), argument dispatch.
- `src/cli.blood` — command routing and usage text; one line per layer registers its `run`.
- `src/core/` — paths, config, token estimator, budget arithmetic, redaction, fingerprint, clock,
  `doctor` (`btk.core.*`).
- `src/ledger/` — bsqlite append-only ledger and `btk gain` reporting (`btk.ledger`).
- `src/corpus/` — `btk corpus validate|gen|coverage` over `corpus/capabilities.yaml`.
- `docs/architecture.md` — the working spec: command surface, layer contract, ledger schema,
  config, invariants, "How to add a layer".
- `src/*_tests.blood` — property and integration tests (the integration tests drive `./btk`).
- `research/` — toolchain notes and the capability report.
- `corpus/` — capability corpus (source of truth) and the generated compatibility matrix.
- `.github/workflows/ci.yml` — installs Blood, then `blood check` / `blood build` / `blood test`,
  corpus checks, a smoke run and the installer smoke test.
- `.github/workflows/release.yml` — builds native static Linux / macOS binaries on matching
  runners, writes `SHA256SUMS`, smoke-tests the installer, and publishes the release on a `v*` tag
  (`workflow_dispatch` is a dry run).
- `scripts/install.sh` — the one-line installer: verified release asset, Blood source fallback.
- `scripts/smoke-install.sh` — runs the installer against a fake release in a temporary HOME.

## BTK for agents

Run noisy shell commands through `btk exec -- <command>`, check savings with `btk gain`, and use
`btk memory add|search`, `btk context` and `btk report` when available. BTK fails open: if a BTK
command errors, run the original command. Full skill: `skills/btk/SKILL.md`.

## Conventions

- Errors are values: `fails { E }` where it can fail, no `panic` for input-dependent paths.
- Side-effectful code declares `needs { std.sys.Fs, ... }`; tests `provide` the layer they need.
- Property tests carry `(seed: u64, mut random: std.Tape)` and rely on shrinking.
- Keep product layers out of `src/cli.blood`; that file stays pure.
