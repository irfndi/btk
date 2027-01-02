#!/bin/sh
# btk one-line installer.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/irfndi/btk/main/scripts/install.sh | sh
#
# Detects the OS/arch (and requires glibc on Linux), downloads the matching release asset from
# GitHub, verifies it against the release's SHA256SUMS (failing closed on a missing or mismatched
# checksum), and falls back to building from source with the Blood toolchain when no release asset
# exists for this platform. Installs `btk` into $BTK_INSTALL_DIR (default ~/.local/bin), the
# capability corpus into $BTK_DATA_DIR/capabilities.yaml and the skill into
# $BTK_DATA_DIR/skills/btk/SKILL.md, then prints `btk init` as the next step.
#
# Linux release assets are dynamically linked against glibc and built on Ubuntu 24.04. musl
# distributions (Alpine) are not supported yet because the pinned crypto.awslc/tls.awslc packages
# publish no musl archive.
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
error() {
    printf 'btk-install: %s\n' "$1" >&2
    shift
    for line in "$@"; do
        printf '  %s\n' "$line" >&2
    done
}
die() {
    error "$@"
    exit 1
}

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

clang_hint() {
    if [ "$(uname -s)" = "Darwin" ]; then
        printf '%s\n' "install Clang 16+ with: xcode-select --install"
    elif command -v apt-get >/dev/null 2>&1; then
        printf '%s\n' "install Clang 16+ with: sudo apt-get update && sudo apt-get install -y clang"
    elif command -v dnf >/dev/null 2>&1; then
        printf '%s\n' "install Clang 16+ with: sudo dnf install -y clang"
    elif command -v yum >/dev/null 2>&1; then
        printf '%s\n' "install Clang 16+ with: sudo yum install -y clang"
    elif command -v pacman >/dev/null 2>&1; then
        printf '%s\n' "install Clang 16+ with: sudo pacman -S --needed clang"
    else
        printf '%s\n' "install Clang 16+ with your system package manager"
    fi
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
    staged="$(mktemp "$INSTALL_DIR/.btk.tmp.XXXXXX")" || die "could not stage btk in $INSTALL_DIR"
    if ! cp "$bin_src" "$staged"; then
        rm -f "$staged"
        die "could not copy btk into $INSTALL_DIR"
    fi
    if ! chmod 0755 "$staged"; then
        rm -f "$staged"
        die "could not make staged btk executable in $INSTALL_DIR"
    fi
    if ! "$staged" version >/dev/null 2>&1; then
        rm -f "$staged"
        die "staged btk binary failed to run on this system" \
            "prebuilt Linux binaries require glibc (built on Ubuntu 24.04); on older glibc or musl, build from source with Blood and Clang"
    fi
    if ! mv -f "$staged" "$INSTALL_DIR/btk"; then
        rm -f "$staged"
        die "could not install btk at $INSTALL_DIR/btk"
    fi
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

if PLATFORM="$(platform)"; then
    :
else
    PLATFORM_RC=$?
    if [ "$PLATFORM_RC" -eq 2 ]; then
        die "unsupported Linux libc for $(uname -m): prebuilt btk binaries require glibc; musl is not supported" \
            "the pinned crypto.awslc/tls.awslc packages publish no musl archive" \
            "use a glibc-based distribution (Ubuntu 24.04+, Debian, Fedora)"
    fi
    die "unsupported platform: $(uname -sm)"
fi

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

HAVE_CURL=0
if command -v curl >/dev/null 2>&1; then
    HAVE_CURL=1
fi

# 1. Prebuilt release binary for this platform, verified against the release checksums.
if [ "$HAVE_CURL" -eq 1 ] && fetch "$BASE/$ASSET" "$TMP/btk" && [ -s "$TMP/btk" ]; then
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
    if [ "$HAVE_CURL" -eq 0 ]; then
        die "curl is required to download release $VERSION"
    fi
    die "no release asset $ASSET for $VERSION"
fi

if [ "$HAVE_CURL" -eq 0 ]; then
    say "note: curl not found; skipping prebuilt release download"
fi

# 2. No release binary: build from source with Blood.
say "no release binary available for $PLATFORM; building from source"
if [ -n "${BTK_SOURCE_DIR:-}" ] && [ ! -d "$BTK_SOURCE_DIR" ]; then
    die "BTK_SOURCE_DIR is not a directory: $BTK_SOURCE_DIR"
fi
if ! command -v blood >/dev/null 2>&1 && [ -x "$BLOOD_HOME/bin/blood" ]; then
    PATH="$BLOOD_HOME/bin:$PATH"
    export PATH
fi
MISSING=0
if ! command -v blood >/dev/null 2>&1; then
    MISSING=1
    error "Blood is required to build btk from source, but 'blood' was not found" \
        "install Blood 0.0.30 (pinned in package.blood): curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.30" \
        "then add it to PATH: export PATH=\"$BLOOD_HOME/bin:\$PATH\""
fi
if ! command -v clang >/dev/null 2>&1 && [ -z "${BLOOD_CC:-}" ]; then
    MISSING=1
    error "Clang 16+ is required to build btk from source, but 'clang' was not found" \
        "$(clang_hint)" \
        "alternatively set BLOOD_CC to a Clang 16+ driver"
fi
if [ -z "${BTK_SOURCE_DIR:-}" ] && ! command -v git >/dev/null 2>&1; then
    MISSING=1
    error "git is required to clone $REPO for a source build, but 'git' was not found" \
        "install git with your package manager, or set BTK_SOURCE_DIR to an existing checkout"
fi
[ "$MISSING" -eq 0 ] || exit 1

if [ -n "${BTK_SOURCE_DIR:-}" ]; then
    SRC="$BTK_SOURCE_DIR"
else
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
    if ! git clone --depth 1 "$@" -- "$SOURCE_URL" "$SRC" >/dev/null 2>&1; then
        die "clone of $REPO failed" \
            "check network access or set BTK_SOURCE_DIR to an existing checkout"
    fi
fi
[ -f "$SRC/package.blood" ] || die "source checkout not found at $SRC (missing package.blood)"
( cd "$SRC" && blood build -o "$TMP/btk-bin" ) || die "blood build failed"
[ -x "$TMP/btk-bin" ] || die "blood build did not produce an executable binary"
say "built btk from source (no release checksum to verify)"
install_files "$TMP/btk-bin" "$SRC/corpus/capabilities.yaml" "$SRC/skills/btk/SKILL.md"
