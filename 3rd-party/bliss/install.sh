#!/usr/bin/env bash
# Install the pure-Swalang bliss machine-learning module into modules/bliss.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODULES_DIR="${SWALANG_MODULES_DIR:-$ROOT/modules}"
DEST="$MODULES_DIR/bliss"
SOURCE="$ROOT/modules/bliss"
TARBALL_URL="${SWALANG_BLISS_URL:-https://github.com/deniskipeles/swalang-beta/archive/refs/heads/main.tar.gz}"

for arg in "$@"; do
    case "$arg" in
        --help|-h)
            echo "usage: $0"
            exit 0
            ;;
        *)
            echo "unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

mkdir -p "$MODULES_DIR"

if [ ! -d "$SOURCE" ]; then
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    echo "Downloading bliss from $TARBALL_URL"
    if command -v curl >/dev/null 2>&1; then
        curl -fL "$TARBALL_URL" -o "$tmp/source.tar.gz"
    elif command -v wget >/dev/null 2>&1; then
        wget -q "$TARBALL_URL" -O "$tmp/source.tar.gz"
    else
        echo "error: curl or wget is required" >&2
        exit 1
    fi
    tar -xf "$tmp/source.tar.gz" -C "$tmp"
    SOURCE="$(find "$tmp" -type d -path '*/modules/bliss' -print -quit)"
fi

if [ -z "$SOURCE" ] || [ ! -d "$SOURCE" ]; then
    echo "error: could not locate the bliss module" >&2
    exit 1
fi

if [ "$DEST" != "$SOURCE" ]; then
    rm -rf "$DEST"
    mkdir -p "$DEST"
    cp -R "$SOURCE/." "$DEST/"
fi

echo "bliss installed in $DEST"
