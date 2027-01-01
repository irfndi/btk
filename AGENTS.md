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
- `src/cli.blood` — command routing and usage text, pure so it is testable.
- `src/ledger.blood` — the accounting helper the first property test guards.
- `src/*_tests.blood` — tests, sibling to the file they cover.
- `research/` — toolchain notes and the capability report.
- `.github/workflows/ci.yml` — installs Blood, then `blood check` / `blood test` / `blood build`.
- `scripts/install.sh` — the one-line installer skeleton.

## Conventions

- Errors are values: `fails { E }` where it can fail, no `panic` for input-dependent paths.
- Side-effectful code declares `needs { std.sys.Fs, ... }`; tests `provide` the layer they need.
- Property tests carry `(seed: u64, mut random: std.Tape)` and rely on shrinking.
- Keep product layers out of `src/cli.blood`; that file stays pure.
