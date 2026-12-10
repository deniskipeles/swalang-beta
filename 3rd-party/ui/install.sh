#!/usr/bin/env bash
# Install the declarative UI toolkit into the Swalang module directory.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_DIR="${SWALANG_MODULES_DIR:-$ROOT/modules}/ui"
LINK=0

for arg in "$@"; do
    case "$arg" in
        --link|-l) LINK=1 ;;
        --help|-h)
            echo "usage: $0 [--link]"
            echo "  --link  create a symlink instead of copying the module"
            exit 0
            ;;
        *)
            echo "unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

mkdir -p "$(dirname "$DEST_DIR")"
rm -rf "$DEST_DIR"

if [ "$LINK" -eq 1 ]; then
    ln -s "$SOURCE_DIR" "$DEST_DIR"
    echo "Linked $DEST_DIR -> $SOURCE_DIR"
else
    mkdir -p "$DEST_DIR"
    cp -R "$SOURCE_DIR/." "$DEST_DIR/"
    rm -rf "$DEST_DIR/examples"
    echo "Installed ui into $DEST_DIR"
fi
