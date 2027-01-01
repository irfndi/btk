#!/bin/sh
# btk one-line installer (skeleton).
#
# Usage: curl -fsSL https://btk.dev/install.sh | sh
#
# Resolves the release for this platform, verifies it, and installs `btk` into
# $BTK_INSTALL_DIR (default: $HOME/.local/bin). Until a release exists, it builds from source
# with Blood instead, which needs the Blood toolchain and Clang on PATH.
set -eu

REPO="${BTK_REPO:-irfndi/btk}"
VERSION="${BTK_VERSION:-latest}"
INSTALL_DIR="${BTK_INSTALL_DIR:-$HOME/.local/bin}"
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

PLATFORM="$(platform)" || die "unsupported platform: $(uname -sm)"

if [ "$VERSION" = "latest" ]; then
    say "btk: no published releases yet; installing from source"
    command -v git >/dev/null 2>&1 || die "git is required to build from source"
    command -v blood >/dev/null 2>&1 || export PATH="$BLOOD_HOME/bin:$PATH"
    command -v blood >/dev/null 2>&1 || die "Blood is missing: curl -fsSL https://blood-lang.org/install.sh | sh"
    command -v clang >/dev/null 2>&1 || die "Clang 16+ is required to build btk"
    src="$(mktemp -d)"
    trap 'rm -rf "$src"' EXIT
    git clone --depth 1 "https://github.com/$REPO.git" "$src/btk" >/dev/null 2>&1 || die "clone of $REPO failed"
    ( cd "$src/btk" && blood build -o "$src/btk-bin" ) || die "blood build failed"
    mkdir -p "$INSTALL_DIR"
    cp "$src/btk-bin" "$INSTALL_DIR/btk"
    chmod +x "$INSTALL_DIR/btk"
    say "installed $INSTALL_DIR/btk ($PLATFORM)"
    say "next: btk init"
    exit 0
fi

# Prebuilt release path: filled in once btk publishes its first release.
die "no prebuilt release for $VERSION yet (unset BTK_VERSION to build from source)"
