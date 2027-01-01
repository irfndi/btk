#!/bin/sh
# btk one-line installer.
#
# Usage: curl -fsSL https://btk.dev/install.sh | sh
#
# Detects the OS/arch, tries the matching GitHub release asset (SHA-256 verified before
# installing), and falls back to building from source with the Blood toolchain when no release
# binary is published for this platform. Installs `btk` into $BTK_INSTALL_DIR (default
# ~/.local/bin) and the harness registry corpus into $BTK_DATA_DIR (default
# ~/.local/share/btk/capabilities.yaml). Prints `btk init` as the next step.
set -eu

REPO="${BTK_REPO:-irfndi/btk}"
VERSION="${BTK_VERSION:-latest}"
INSTALL_DIR="${BTK_INSTALL_DIR:-$HOME/.local/bin}"
DATA_DIR="${BTK_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/btk}"
BLOOD_HOME="${BLOOD_HOME:-$HOME/.blood}"

say() { printf '%s\n' "$*"; }
die() { printf 'btk-install: %s\n' "$*" >&2; exit 1; }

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
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$1" | awk '{print $NF}'
    else
        return 1
    fi
}

install_files() {
    bin_src="$1"
    corpus_src="${2:-}"
    mkdir -p "$INSTALL_DIR"
    cp "$bin_src" "$INSTALL_DIR/btk"
    chmod 0755 "$INSTALL_DIR/btk"
    if [ -n "$corpus_src" ] && [ -f "$corpus_src" ]; then
        mkdir -p "$DATA_DIR"
        cp "$corpus_src" "$DATA_DIR/capabilities.yaml"
    fi
    say "installed $INSTALL_DIR/btk ($PLATFORM)"
    case ":$PATH:" in
        *":$INSTALL_DIR:"*) ;;
        *) say "note: $INSTALL_DIR is not on your PATH; add it to use \`btk\` directly" ;;
    esac
    say "next: btk init"
}

PLATFORM="$(platform)" || die "unsupported platform: $(uname -sm)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. Try a published release binary for this platform.
if [ "$VERSION" = "latest" ]; then
    BASE="https://github.com/$REPO/releases/latest/download"
else
    BASE="https://github.com/$REPO/releases/download/$VERSION"
fi

ASSET="btk-$PLATFORM"
if curl -fsSL --connect-timeout 10 --max-time 120 "$BASE/$ASSET" -o "$TMP/btk" 2>/dev/null && [ -s "$TMP/btk" ]; then
    if ! curl -fsSL --connect-timeout 10 "$BASE/$ASSET.sha256" -o "$TMP/btk.sha256" 2>/dev/null || [ ! -s "$TMP/btk.sha256" ]; then
        die "release $VERSION has a binary but no $ASSET.sha256; refusing to install unverified bytes"
    fi
    EXPECTED="$(awk '{print $1}' "$TMP/btk.sha256")"
    ACTUAL="$(sha256_of "$TMP/btk")" || die "no SHA-256 tool (sha256sum/shasum/openssl) found"
    [ "$EXPECTED" = "$ACTUAL" ] || die "checksum mismatch for $ASSET: expected $EXPECTED, got $ACTUAL"
    say "verified $ASSET (sha256 $ACTUAL)"
    if curl -fsSL --connect-timeout 10 --max-time 60 "$BASE/capabilities.yaml" -o "$TMP/capabilities.yaml" 2>/dev/null; then
        install_files "$TMP/btk" "$TMP/capabilities.yaml"
    else
        say "note: release did not include capabilities.yaml; btk init will need the corpus on disk"
        install_files "$TMP/btk" ""
    fi
    exit 0
fi

if [ "$VERSION" != "latest" ]; then
    die "no release asset $ASSET for $VERSION (unset BTK_VERSION to build from source)"
fi

# 2. No release binary: build from source with Blood.
say "no published release binary for $PLATFORM; building from source"
command -v git >/dev/null 2>&1 || die "git is required to build from source"
if ! command -v blood >/dev/null 2>&1 && [ -x "$BLOOD_HOME/bin/blood" ]; then
    PATH="$BLOOD_HOME/bin:$PATH"
    export PATH
fi
command -v blood >/dev/null 2>&1 || die "Blood is missing: curl -fsSL https://blood-lang.org/install.sh | sh"
command -v clang >/dev/null 2>&1 || die "Clang 16+ is required to build btk"
git clone --depth 1 "https://github.com/$REPO.git" "$TMP/btk-src" >/dev/null 2>&1 || die "clone of $REPO failed"
( cd "$TMP/btk-src" && blood build -o "$TMP/btk-bin" ) || die "blood build failed"
say "built btk from source (no release checksum to verify)"
install_files "$TMP/btk-bin" "$TMP/btk-src/corpus/capabilities.yaml"
