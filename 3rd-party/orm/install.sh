#!/usr/bin/env bash
# Install the pure-Swalang orm module without rebuilding SQLite.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODULES_DIR="${SWALANG_MODULES_DIR:-$ROOT/modules}"
SOURCE="$ROOT/modules/orm"
DEST="$MODULES_DIR/orm"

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

if [ ! -d "$SOURCE" ]; then
    echo "error: $SOURCE does not exist" >&2
    exit 1
fi

mkdir -p "$MODULES_DIR"
if [ "$DEST" != "$SOURCE" ]; then
    rm -rf "$DEST"
    mkdir -p "$DEST"
    cp -R "$SOURCE/." "$DEST/"
fi

echo "orm installed in $DEST"
