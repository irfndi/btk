#!/bin/sh
# btk one-line installer.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/irfndi/btk/main/scripts/install.sh | sh
#
# Detects the OS/arch, downloads the matching release asset from GitHub, verifies it against the
# release's SHA256SUMS (failing closed on a missing or mismatched checksum), and falls back to
# building from source with the Blood toolchain when no release asset exists for this platform.
# Installs `btk` into $BTK_INSTALL_DIR (default ~/.local/bin), the capability corpus into
# $BTK_DATA_DIR/capabilities.yaml and the skill into $BTK_DATA_DIR/skills/btk/SKILL.md, then
# prints `btk init` as the next step.
#
# Overrides:
#   BTK_REPO         GitHub owner/repo (default irfndi/btk)
#   BTK_VERSION      release tag, e.g. v0.0.1 (default: latest)
#   BTK_INSTALL_DIR  binary destination (default ~/.local/bin)
#   BTK_DATA_DIR     data directory (default ${XDG_DATA_HOME:-$HOME/.local/share}/btk)
#   BTK_RELEASE_BASE override the release download base URL (mirrors and tests)
#   BTK_SOURCE_DIR   build from an existing checkout instead of cloning
#   BTK_SOURCE_URL   git URL for the source fallback (default https://github.com/$BTK_REPO.git)
#   BTK_SOURCE_REF   branch or tag to clone (default main for irfndi/btk, remote HEAD otherwise)
#   BLOOD_HOME       Blood toolchain location (default ~/.blood)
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

# fetch URL DEST: quiet download, non-zero when the URL is missing or unreachable.
fetch() {
    curl -fsSL --connect-timeout 10 --max-time 300 "$1" -o "$2" 2>/dev/null
}

# verify_sum FILE NAME SHA256SUMS: fail closed when NAME is unlisted or its hash differs.
verify_sum() {
    file="$1"
    name="$2"
    sums="$3"
    expected="$(awk -v name="$name" '$2 == name || $2 == "*" name { print $1; exit }' "$sums")"
    [ -n "$expected" ] || die "SHA256SUMS has no entry for $name; refusing to install unverified bytes"
    actual="$(sha256_of "$file")" || die "no SHA-256 tool (sha256sum/shasum/openssl) found"
    [ "$expected" = "$actual" ] || die "checksum mismatch for $name: expected $expected, got $actual"
    say "verified $name (sha256 $actual)"
}

install_files() {
    bin_src="$1"
    corpus_src="${2:-}"
    skill_src="${3:-}"
    mkdir -p "$INSTALL_DIR"
    cp "$bin_src" "$INSTALL_DIR/btk"
    chmod 0755 "$INSTALL_DIR/btk"
    if [ -n "$corpus_src" ] && [ -f "$corpus_src" ]; then
        mkdir -p "$DATA_DIR"
        cp "$corpus_src" "$DATA_DIR/capabilities.yaml"
        say "installed corpus $DATA_DIR/capabilities.yaml"
    fi
    if [ -n "$skill_src" ] && [ -f "$skill_src" ]; then
        mkdir -p "$DATA_DIR/skills/btk"
        cp "$skill_src" "$DATA_DIR/skills/btk/SKILL.md"
        say "installed skill $DATA_DIR/skills/btk/SKILL.md"
    fi
    say "installed $INSTALL_DIR/btk ($PLATFORM)"
    case ":$PATH:" in
        *":$INSTALL_DIR:"*) ;;
        *) say "note: $INSTALL_DIR is not on your PATH; add it or run $INSTALL_DIR/btk" ;;
    esac
    say "next: btk init"
}

command -v curl >/dev/null 2>&1 || die "curl is required"

PLATFORM="$(platform)" || die "unsupported platform: $(uname -sm)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [ -n "${BTK_RELEASE_BASE:-}" ]; then
    BASE="$BTK_RELEASE_BASE"
elif [ "$VERSION" = "latest" ]; then
    BASE="https://github.com/$REPO/releases/latest/download"
else
    BASE="https://github.com/$REPO/releases/download/$VERSION"
fi

ASSET="btk-$PLATFORM"

# 1. Prebuilt release binary for this platform, verified against the release checksums.
if fetch "$BASE/$ASSET" "$TMP/btk" && [ -s "$TMP/btk" ]; then
    if ! fetch "$BASE/SHA256SUMS" "$TMP/SHA256SUMS" || [ ! -s "$TMP/SHA256SUMS" ]; then
        die "release $VERSION has $ASSET but no SHA256SUMS; refusing to install unverified bytes"
    fi
    verify_sum "$TMP/btk" "$ASSET" "$TMP/SHA256SUMS"
    chmod 0755 "$TMP/btk"

    CORPUS=""
    SKILL=""
    if fetch "$BASE/capabilities.yaml" "$TMP/capabilities.yaml" && [ -s "$TMP/capabilities.yaml" ]; then
        verify_sum "$TMP/capabilities.yaml" "capabilities.yaml" "$TMP/SHA256SUMS"
        CORPUS="$TMP/capabilities.yaml"
    else
        say "note: release does not include capabilities.yaml; btk init will need the corpus on disk"
    fi
    if fetch "$BASE/SKILL.md" "$TMP/SKILL.md" && [ -s "$TMP/SKILL.md" ]; then
        verify_sum "$TMP/SKILL.md" "SKILL.md" "$TMP/SHA256SUMS"
        SKILL="$TMP/SKILL.md"
    else
        say "note: release does not include SKILL.md"
    fi

    install_files "$TMP/btk" "$CORPUS" "$SKILL"
    exit 0
fi

if [ "$VERSION" != "latest" ]; then
    die "no release asset $ASSET for $VERSION"
fi

# 2. No release binary: build from source with Blood.
say "no published release binary for $PLATFORM; building from source"
if ! command -v blood >/dev/null 2>&1 && [ -x "$BLOOD_HOME/bin/blood" ]; then
    PATH="$BLOOD_HOME/bin:$PATH"
    export PATH
fi
command -v blood >/dev/null 2>&1 || die "Blood is missing: curl -fsSL https://blood-lang.org/install.sh | sh"
command -v clang >/dev/null 2>&1 || die "Clang 16+ is required to build btk"

if [ -n "${BTK_SOURCE_DIR:-}" ]; then
    SRC="$BTK_SOURCE_DIR"
else
    command -v git >/dev/null 2>&1 || die "git is required to build from source"
    SRC="$TMP/btk-src"
    SOURCE_URL="${BTK_SOURCE_URL:-https://github.com/$REPO.git}"
    SOURCE_REF="${BTK_SOURCE_REF:-}"
    if [ -z "$SOURCE_REF" ] && [ "$SOURCE_URL" = "https://github.com/irfndi/btk.git" ]; then
        SOURCE_REF=main
    fi
    set --
    if [ -n "$SOURCE_REF" ]; then
        set -- --branch "$SOURCE_REF"
    fi
    git clone --depth 1 "$@" -- "$SOURCE_URL" "$SRC" >/dev/null 2>&1 || die "clone of $REPO failed"
fi
( cd "$SRC" && blood build -o "$TMP/btk-bin" ) || die "blood build failed"
say "built btk from source (no release checksum to verify)"
install_files "$TMP/btk-bin" "$SRC/corpus/capabilities.yaml" "$SRC/skills/btk/SKILL.md"
