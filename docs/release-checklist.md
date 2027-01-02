# Release checklist

Owner checklist for cutting a BTK release. The tag must match the version reported by
`./btk version` and `package.blood` (e.g. `v0.1.0`).

## Before tagging

1. `main` is green: `ci` and `verify` workflows pass on the release commit.
2. Every user-facing change has a changeset under `.changeset/`; the version PR from changesets
   has been merged so `package.blood`, `package.json` and the CLI agree.
3. Locally, with `export PATH="$HOME/.blood/bin:$PATH"`:

   ```sh
   blood check
   blood build -o ./btk
   BLOOD_NO_VERDICT_CACHE=1 blood test
   ./btk bench --corpus bench/corpus
   ./btk corpus validate && ./btk corpus coverage
   ./btk corpus gen --check && ./btk corpus docs --check
   sh scripts/smoke-install.sh ./btk < /dev/null
   ```

   If a Lean or TLA+ invariant changed, `verify` passes with no `sorryAx`.
4. Optional dry run: dispatch the `release` workflow on `main` with no inputs. It builds the same
   assets, runs the installer smoke test against the assembled bundle, and uploads
   `btk-release-dry-run` without creating a release.

## Tag and publish

```sh
VERSION="$(node -p 'require("./package.json").version')"
git tag -a "v$VERSION" -m "btk $VERSION"
git push origin "v$VERSION"
```

The pushed tag triggers `.github/workflows/release.yml`:

- Builds on `ubuntu-24.04` (x86_64 glibc), `ubuntu-24.04-arm` (aarch64 glibc) and `macos-15`
  (arm64, plus macOS x86_64 cross-built on the same Apple silicon runner because Blood publishes
  only a macOS arm64 toolchain).
- Verifies each binary reports `btk <version>` (macOS x86_64 via Rosetta when available, otherwise
  its Mach-O architecture), and that Linux binaries are ELF executables dynamically linked
  against `libc.so.6` with no dynamic OpenSSL/AWS-LC (`ldd`).
- Assembles `btk-linux-x86_64-glibc`, `btk-linux-arm64-glibc`, `btk-macos-arm64`,
  `btk-macos-x86_64`, `capabilities.yaml`, `SKILL.md` and `SHA256SUMS`.
- Runs `sha256sum -c SHA256SUMS`, installs the assembled bundle into a throwaway HOME with
  `scripts/install.sh`, and runs `btk version`, `btk doctor`, `btk gain --json`.
- Creates the GitHub release with all seven assets.

If a tag run fails before creating the release and the failure was in the workflow itself (not the
tagged code), fix the workflow on `main`, then dispatch `release` on `main` with
`release_tag=v<version>`. That builds the tagged tree with the fixed workflow and publishes the
release for the existing tag. Otherwise delete and re-push the tag after the fix.

## After the release exists

Verify the release from a clean throwaway HOME (no repo checkout, no `~/.blood`):

```sh
export HOME="$(mktemp -d)"
curl -fsSL https://raw.githubusercontent.com/irfndi/btk/main/scripts/install.sh | sh
~/.local/bin/btk version      # must equal the tag without the leading v
~/.local/bin/btk doctor
```

Check on the release page:

- Assets present: four `btk-*` binaries, `capabilities.yaml`, `SKILL.md`, `SHA256SUMS`.
- `SHA256SUMS` lists every asset and matches `sha256sum` of the downloaded files.
- Linux assets are ELF 64-bit dynamically linked glibc binaries (`file`, `ldd`); macOS assets are
  Mach-O for their advertised architecture.
- Corpus at `~/.local/share/btk/capabilities.yaml`, skill at
  `~/.local/share/btk/skills/btk/SKILL.md`.
- Installed binary exercises: `btk exec` on a noisy command and `--recall`, `btk gain --json`,
  `btk init --dry-run` in fake harness dirs, a JSON-RPC handshake with `btk mcp`,
  `btk report --dry-run`.
- A tampered `SHA256SUMS` or missing asset makes the installer fail closed.

Record the asset list, checksums and the commands run in the release verification report.
