# Upgrading and versioning

## Version scheme

BTK's version is reported by `btk version`, stored in `package.blood`, `package.json` and
`src/cli.blood` (kept in sync by `scripts/sync-version.sh`), and is the tag used for releases
(`v<version>`). The current release line is `0.1.0`. The repository is pre-alpha: no backward
compatibility is promised before Blood 1.0, and the Blood toolchain itself is pinned
(`toolchain: "0.0.30"` in `package.blood`) because the language and its package APIs are still
pre-alpha.

Releases are cut by the owner pushing a `v<version>` tag on the release commit; the tag must match
`btk version`. Merging a changesets version PR updates the changelog and version files but does
not publish anything. User-facing changes carry a `.changeset/*.md` entry so they appear in
[CHANGELOG.md](../CHANGELOG.md).

## Upgrading the binary

Installed with the one-line installer:

```sh
curl -fsSL https://raw.githubusercontent.com/irfndi/btk/main/scripts/install.sh | sh
```

Pin a specific release with `BTK_VERSION=v0.2.0` (or point at a mirror with `BTK_RELEASE_BASE`).
The installer verifies the release's `SHA256SUMS` and fails closed on a missing or mismatched
checksum; it never installs unverified bytes.

Built from source:

```sh
curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.30
export PATH="$HOME/.blood/bin:$PATH"
git fetch origin main && git checkout origin/main   # or your own branch
blood check && blood test && blood build -o ./btk
./btk version
```

If the pinned Blood version changes in `package.blood`, install that version first: run
`blood check` after bumping, and expect churn in packages such as `http` (see the upgrade guide
Blood prints at install time, and `blood rewrite --to X.Y.Z` for large jumps).

## After updating

1. Run `btk doctor` to confirm the config and ledger paths (especially if `BTK_HOME` or XDG
   variables are set in your shell).
2. Run `btk doctor --verify` to check that every wired harness still finds the `btk` binary and
   that its hooks/plugins respond. If you see `binary: ...` failures, the old binary path is
   wired into the harness config.
3. If the binary moved or the new version adds adapters/MCP entries, re-run `btk init` (or
   `btk init --mcp` / `btk init --proxy`) for the affected harnesses. Init is idempotent and
   preserves existing config permissions, symlinks and secrets.
4. Run `btk gain` to confirm your ledger is still readable. A corrupt or moved ledger is
   quarantined as `ledger.db.corrupt-<ts>` and a new one is created; `btk gain` never crashes on
   it.

## Data and config compatibility

- **Config:** unknown keys are ignored and missing keys take defaults, so an older or newer config
  stays usable. `btk doctor` reports a malformed file with path, line and column; the other
  commands fall back to safe defaults (for example, rewriting is disabled and the proxy starts with
  defaults). Recall limits can be written under `[recall]` or, for older configs, `[exec]`.
- **Ledger, memory and report databases:** SQLite files with a schema version; the memory store
  records its version in `PRAGMA user_version`. Older databases are migrated in place on open.
  Back up `$BTK_HOME` (or `~/.local/share/btk`) before a major upgrade if you care about history.
- **Recall store:** content-addressed files under `<data>/recall/`; old entries remain readable
  across upgrades until they expire or are pruned.
- **Generated files:** `docs/capabilities.md` and `corpus/compatibility-matrix.md` are generated
  from `corpus/capabilities.yaml`. After changing the corpus, run `./btk corpus docs` (and
  `./btk corpus gen`) and commit the result; CI runs `--check` on both.
- **Harness configs:** backed up once as `<file>.btk.bak`; uninstall removes only BTK's own
  entries. If a harness format changes upstream, re-running `btk init` reconciles it.

## Downgrading and rolling back

The installer overwrites `~/.local/bin/btk` atomically after validation. To roll back, install the
previous release with `BTK_VERSION=v<old>`. Local stores are not encrypted and are forward-readable
by the version that wrote them; if you downgrade across a schema change, keep a copy of the data
directory and run `btk doctor` plus `btk gain` afterwards to verify.

## Deprecations

There is no deprecation policy yet while the project is pre-alpha. Breaking changes are called out
in the changeset and [CHANGELOG.md](../CHANGELOG.md). If an old flag stops working, `btk help` and
`btk <command> --help` show the current surface, and [cli.md](cli.md) is the reference.
