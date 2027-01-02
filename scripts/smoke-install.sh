#!/bin/sh
# End-to-end smoke test for scripts/install.sh.
#
# Builds a fake release from a local `btk` binary, runs the installer against a temporary HOME via
# BTK_RELEASE_BASE, and checks `btk version`, `btk doctor`, `btk gain --json` and that `btk init`
# finds the installed corpus. It also proves the installer fails closed on a checksum mismatch,
# missing SHA256SUMS, missing asset entry and missing pinned release asset, and (when the Blood
# toolchain is available) falls back to a source build when no release asset exists.
#
# Usage: sh scripts/smoke-install.sh [path-to-btk-binary]
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
BIN="${1:-}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say() { printf '%s\n' "$*"; }
fail() { printf 'smoke-install: %s\n' "$*" >&2; exit 1; }

is_glibc() {
    if command -v getconf >/dev/null 2>&1 && getconf GNU_LIBC_VERSION 2>/dev/null | grep -q '^glibc [0-9]'; then
        return 0
    fi
    if command -v ldd >/dev/null 2>&1 && ldd --version 2>&1 | grep -qi 'gnu libc'; then
        return 0
    fi
    return 1
}

platform() {
    case "$(uname -s)" in
        Linux)
            case "$(uname -m)" in
                x86_64|amd64) arch=x86_64 ;;
                aarch64|arm64) arch=arm64 ;;
                *) return 1 ;;
            esac
            is_glibc || return 2
            printf '%s\n' "linux-$arch-glibc"
            ;;
        Darwin)
            case "$(uname -m)" in
                x86_64) printf '%s\n' "macos-x86_64" ;;
                arm64) printf '%s\n' "macos-arm64" ;;
                *) return 1 ;;
            esac
            ;;
        *) return 1 ;;
    esac
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        openssl dgst -sha256 "$1" | awk '{print $NF}'
    fi
}

if [ -z "$BIN" ]; then
    if [ -x "$ROOT/btk" ]; then
        BIN="$ROOT/btk"
    else
        export PATH="$PATH:$HOME/.blood/bin"
        command -v blood >/dev/null 2>&1 || fail "no binary given and blood is not installed"
        blood build -o "$WORK/btk" || fail "blood build failed"
        BIN="$WORK/btk"
    fi
fi
[ -x "$BIN" ] || fail "binary not executable: $BIN"

PLATFORM="$(platform)" || fail "unsupported platform for smoke test: $(uname -sm)"
ASSET="btk-$PLATFORM"
REL="$WORK/release"
mkdir -p "$REL"
cp "$BIN" "$REL/$ASSET"
cp "$ROOT/corpus/capabilities.yaml" "$REL/capabilities.yaml"
cp "$ROOT/skills/btk/SKILL.md" "$REL/SKILL.md"
( cd "$REL" && for f in "$ASSET" capabilities.yaml SKILL.md; do
    printf '%s  %s\n' "$(sha256_of "$f")" "$f"
done > SHA256SUMS )

HOME_DIR="$WORK/home"
DATA="$HOME_DIR/.local/share/btk"
mkdir -p "$HOME_DIR/.local/bin" "$DATA"

run_install() {
    base="$1"
    dest="$2"
    data="$3"
    env HOME="$HOME_DIR" \
        XDG_CONFIG_HOME="$HOME_DIR/.config" \
        XDG_DATA_HOME="$HOME_DIR/.local/share" \
        BTK_INSTALL_DIR="$dest" \
        BTK_DATA_DIR="$data" \
        BTK_RELEASE_BASE="$base" \
        sh "$ROOT/scripts/install.sh"
}

expect_fail() {
    label="$1"
    base="$2"
    dest="$3"
    data="$4"
    pattern="$5"
    if run_install "$base" "$dest" "$data" > "$WORK/fail.log" 2>&1; then
        fail "installer accepted invalid release: $label"
    fi
    grep -q "$pattern" "$WORK/fail.log" || {
        cat "$WORK/fail.log" >&2
        fail "installer failure for $label did not report: $pattern"
    }
    [ ! -e "$dest/btk" ] || fail "installer installed a binary for $label"
    say "ok: installer fails closed ($label)"
}

if ! run_install "file://$REL" "$HOME_DIR/.local/bin" "$DATA" > "$WORK/install.log" 2>&1; then
    cat "$WORK/install.log" >&2
    fail "installer failed on a valid release"
fi
cat "$WORK/install.log"

BTK="$HOME_DIR/.local/bin/btk"
[ -x "$BTK" ] || fail "btk binary was not installed"
[ -f "$DATA/capabilities.yaml" ] || fail "corpus was not installed"
[ -f "$DATA/skills/btk/SKILL.md" ] || fail "skill was not installed"

run_btk() {
    env HOME="$HOME_DIR" \
        XDG_CONFIG_HOME="$HOME_DIR/.config" \
        XDG_DATA_HOME="$HOME_DIR/.local/share" \
        "$BTK" "$@"
}

VERSION_OUT="$(run_btk version)"
case "$VERSION_OUT" in
    "btk "*) say "ok: $VERSION_OUT" ;;
    *) fail "unexpected version output: $VERSION_OUT" ;;
esac

DOCTOR_OUT="$(run_btk doctor)"
printf '%s\n' "$DOCTOR_OUT" | grep -q '^version:' || fail "btk doctor did not report a version"
say "ok: btk doctor"

GAIN_OUT="$(run_btk gain --json)"
printf '%s\n' "$GAIN_OUT" | grep -q '"saved":' || fail "btk gain --json did not return a report"
say "ok: btk gain --json"

INIT_OUT="$(cd "$HOME_DIR" && run_btk init --dry-run --json)"
printf '%s\n' "$INIT_OUT" | grep -q "\"corpus\":\"$DATA/capabilities.yaml\"" \
    || fail "btk init did not resolve the installed corpus: $INIT_OUT"
say "ok: btk init finds the installed corpus"

TAMPERED="$WORK/tampered"
cp -R "$REL" "$TAMPERED"
awk '{ if ($2 ~ /^btk-/) print "0000000000000000000000000000000000000000000000000000000000000000  " $2; else print }' \
    "$REL/SHA256SUMS" > "$TAMPERED/SHA256SUMS"
expect_fail "checksum mismatch" "file://$TAMPERED" "$HOME_DIR/fail-bin" "$HOME_DIR/fail-data" "checksum mismatch"

NOSUMS="$WORK/no-sums"
cp -R "$REL" "$NOSUMS"
rm "$NOSUMS/SHA256SUMS"
expect_fail "missing SHA256SUMS" "file://$NOSUMS" "$HOME_DIR/nosums-bin" "$HOME_DIR/nosums-data" "no SHA256SUMS"

NOENTRY="$WORK/no-entry"
cp -R "$REL" "$NOENTRY"
awk -v name="$ASSET" '$2 != name' "$REL/SHA256SUMS" > "$NOENTRY/SHA256SUMS"
expect_fail "missing asset entry" "file://$NOENTRY" "$HOME_DIR/noentry-bin" "$HOME_DIR/noentry-data" \
    "has no entry for $ASSET"

BADREL="$WORK/bad-runtime-release"
mkdir -p "$BADREL"
cat > "$BADREL/$ASSET" <<'EOF'
#!/bin/sh
exit 42
EOF
chmod 0755 "$BADREL/$ASSET"
cp "$ROOT/corpus/capabilities.yaml" "$BADREL/capabilities.yaml"
cp "$ROOT/skills/btk/SKILL.md" "$BADREL/SKILL.md"
( cd "$BADREL" && for f in "$ASSET" capabilities.yaml SKILL.md; do
    printf '%s  %s\n' "$(sha256_of "$f")" "$f"
done > SHA256SUMS )
expect_fail "runtime validation failure" "file://$BADREL" "$HOME_DIR/runtime-bin" "$HOME_DIR/runtime-data" "failed to run"

EXPECTED="$WORK/existing-btk"
cat > "$EXPECTED" <<'EOF'
#!/bin/sh
echo existing-btk
EOF
chmod 0755 "$EXPECTED"
mkdir -p "$HOME_DIR/preserve-bin"
cp "$EXPECTED" "$HOME_DIR/preserve-bin/btk"
if run_install "file://$BADREL" "$HOME_DIR/preserve-bin" "$HOME_DIR/preserve-data" > "$WORK/preserve.log" 2>&1; then
    fail "installer accepted a binary that failed runtime validation"
fi
grep -q "failed to run" "$WORK/preserve.log" || {
    cat "$WORK/preserve.log" >&2
    fail "runtime validation failure did not report the validation error"
}
cmp -s "$EXPECTED" "$HOME_DIR/preserve-bin/btk" || fail "runtime validation failure replaced an existing btk"
say "ok: runtime validation failure preserves an existing btk"

EMPTY="$WORK/empty-release"
mkdir -p "$EMPTY"
if env HOME="$HOME_DIR" \
    XDG_CONFIG_HOME="$HOME_DIR/.config" \
    XDG_DATA_HOME="$HOME_DIR/.local/share" \
    BTK_INSTALL_DIR="$HOME_DIR/pinned-bin" \
    BTK_DATA_DIR="$HOME_DIR/pinned-data" \
    BTK_VERSION="v0.0.0" \
    BTK_RELEASE_BASE="file://$EMPTY" \
    sh "$ROOT/scripts/install.sh" > "$WORK/pinned.log" 2>&1; then
    fail "installer fell back to source for a pinned missing release"
fi
grep -q "no release asset $ASSET for v0.0.0" "$WORK/pinned.log" || {
    cat "$WORK/pinned.log" >&2
    fail "pinned missing release did not report the missing asset"
}
[ ! -e "$HOME_DIR/pinned-bin/btk" ] || fail "installer installed a binary for a pinned missing release"
say "ok: pinned missing release fails without a source fallback"

if command -v blood >/dev/null 2>&1 || [ -x "$HOME/.blood/bin/blood" ]; then
    FALLBACK_HOME="$WORK/fallback-home"
    mkdir -p "$FALLBACK_HOME"
    if ! env HOME="$FALLBACK_HOME" \
        XDG_CONFIG_HOME="$FALLBACK_HOME/.config" \
        XDG_DATA_HOME="$FALLBACK_HOME/.local/share" \
        PATH="$PATH:$HOME/.blood/bin" \
        BTK_INSTALL_DIR="$FALLBACK_HOME/.local/bin" \
        BTK_DATA_DIR="$FALLBACK_HOME/.local/share/btk" \
        BTK_RELEASE_BASE="file://$EMPTY" \
        BTK_SOURCE_DIR="$ROOT" \
        sh "$ROOT/scripts/install.sh" > "$WORK/fallback.log" 2>&1; then
        cat "$WORK/fallback.log" >&2
        fail "installer source fallback failed"
    fi
    grep -q 'built btk from source' "$WORK/fallback.log" || {
        cat "$WORK/fallback.log" >&2
        fail "source fallback did not report how the binary was built"
    }
    [ -x "$FALLBACK_HOME/.local/bin/btk" ] || fail "source fallback did not install a binary"
    [ -f "$FALLBACK_HOME/.local/share/btk/capabilities.yaml" ] || fail "source fallback did not install the corpus"
    [ -f "$FALLBACK_HOME/.local/share/btk/skills/btk/SKILL.md" ] || fail "source fallback did not install the skill"
    env HOME="$FALLBACK_HOME" XDG_CONFIG_HOME="$FALLBACK_HOME/.config" XDG_DATA_HOME="$FALLBACK_HOME/.local/share" \
        "$FALLBACK_HOME/.local/bin/btk" version >/dev/null
    say "ok: installer falls back to building from source when no release asset exists"
else
    say "note: blood not installed; skipping the source-fallback check"
fi

say "smoke-install: ok"
