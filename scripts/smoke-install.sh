#!/bin/sh
# End-to-end smoke test for scripts/install.sh.
#
# Builds a fake release from a local `btk` binary, runs the installer against a temporary HOME via
# BTK_RELEASE_BASE, and checks `btk version`, `btk doctor`, `btk gain --json` and that `btk init`
# finds the installed corpus. It also proves the installer fails closed on a checksum mismatch and
# (when the Blood toolchain is available) falls back to a source build when no release asset exists.
#
# Usage: sh scripts/smoke-install.sh [path-to-btk-binary]
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
BIN="${1:-}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say() { printf '%s\n' "$*"; }
fail() { printf 'smoke-install: %s\n' "$*" >&2; exit 1; }

platform() {
    case "$(uname -sm)" in
        "Linux x86_64") printf '%s\n' "linux-x86_64" ;;
        "Linux aarch64") printf '%s\n' "linux-arm64" ;;
        "Darwin x86_64") printf '%s\n' "macos-x86_64" ;;
        "Darwin arm64") printf '%s\n' "macos-arm64" ;;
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

PLATFORM="$(platform)" || fail "unsupported platform: $(uname -sm)"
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
if run_install "file://$TAMPERED" "$HOME_DIR/fail-bin" "$HOME_DIR/fail-data" > "$WORK/tamper.log" 2>&1; then
    fail "installer accepted a mismatched checksum"
fi
grep -q 'checksum mismatch' "$WORK/tamper.log" || {
    cat "$WORK/tamper.log" >&2
    fail "installer did not report a checksum mismatch"
}
[ ! -e "$HOME_DIR/fail-bin/btk" ] || fail "installer installed a binary despite the mismatch"
say "ok: installer fails closed on a checksum mismatch"

if command -v blood >/dev/null 2>&1 || [ -x "$HOME/.blood/bin/blood" ]; then
    EMPTY="$WORK/empty-release"
    mkdir -p "$EMPTY"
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
    [ -x "$FALLBACK_HOME/.local/bin/btk" ] || fail "source fallback did not install a binary"
    [ -f "$FALLBACK_HOME/.local/share/btk/capabilities.yaml" ] || fail "source fallback did not install the corpus"
    env HOME="$FALLBACK_HOME" XDG_CONFIG_HOME="$FALLBACK_HOME/.config" XDG_DATA_HOME="$FALLBACK_HOME/.local/share" \
        "$FALLBACK_HOME/.local/bin/btk" version >/dev/null
    say "ok: installer falls back to building from source when no release asset exists"
else
    say "note: blood not installed; skipping the source-fallback check"
fi

say "smoke-install: ok"
