#!/usr/bin/env bash
# Build the SQLite native backend used by the pure-Swalang orm module.
# Compiled artifacts are written to bin/<platform>/sqlite3 and are not committed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEPS_DIR="${SWALANG_DEPS_DIR:-$ROOT/.deps}"
BIN_DIR="${SWALANG_BIN_DIR:-$ROOT/bin}"
MODULES_DIR="${SWALANG_MODULES_DIR:-$ROOT/modules}"
SQLITE_VERSION="${SQLITE_VERSION:-3450300}"
SQLITE_YEAR="${SQLITE_YEAR:-2024}"
SRC_DIR="$DEPS_DIR/sqlite-autoconf-$SQLITE_VERSION"
ARCHIVE="$DEPS_DIR/sqlite-autoconf-$SQLITE_VERSION.tar.gz"
FORCE=0
INSTALL_MODULE=1

for arg in "$@"; do
    case "$arg" in
        --force|-f) FORCE=1 ;;
        --no-module) INSTALL_MODULE=0 ;;
        --help|-h)
            echo "usage: $0 [--force] [--no-module]"
            exit 0
            ;;
        *)
            echo "unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

if [ -n "${SWALANG_TARGETS:-}" ]; then
    read -r -a TARGETS <<< "$SWALANG_TARGETS"
else
    TARGETS=("x86_64-linux-gnu.2.17" "x86_64-windows-gnu")
fi

download() {
    local url="$1"
    local dest="$2"
    mkdir -p "$(dirname "$dest")"
    if [ -f "$dest" ]; then
        return 0
    fi
    echo "Downloading $url"
    if command -v curl >/dev/null 2>&1; then
        curl -fL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -q "$url" -O "$dest"
    else
        echo "error: curl or wget is required" >&2
        exit 1
    fi
}

target_folder() {
    case "$1" in
        *windows*) echo "x86_64-windows-gnu" ;;
        *aarch64*darwin*|*arm64*darwin*|*aarch64*macos*|*arm64*macos*) echo "arm64-darwin" ;;
        *darwin*|*macos*) echo "x86_64-darwin" ;;
        *) echo "x86_64-linux" ;;
    esac
}

if ! command -v zig >/dev/null 2>&1; then
    echo "error: zig is required; run scripts/setup/install-zig.sh first" >&2
    exit 1
fi

if [ ! -d "$SRC_DIR" ]; then
    download "https://www.sqlite.org/$SQLITE_YEAR/sqlite-autoconf-$SQLITE_VERSION.tar.gz" "$ARCHIVE"
    echo "Extracting SQLite $SQLITE_VERSION"
    tar -xf "$ARCHIVE" -C "$DEPS_DIR"
fi

for target in "${TARGETS[@]}"; do
    folder="$(target_folder "$target")"
    out_dir="$BIN_DIR/$folder/sqlite3"
    mkdir -p "$out_dir"

    if [ "$FORCE" -eq 0 ] && ls "$out_dir"/*.so "$out_dir"/*.dll "$out_dir"/*.dylib >/dev/null 2>&1; then
        echo "SQLite for $target already exists; skipping"
        continue
    fi

    echo "Building SQLite for $target"
    cc="zig cc -target $target"
    src="$SRC_DIR/sqlite3.c"
    flags=(-O3 -DSQLITE_THREADSAFE=1 -DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_JSON1)

    case "$target" in
        *windows*)
            "$cc" -shared -o "$out_dir/sqlite3.dll" "$src" "${flags[@]}"
            ;;
        *darwin*|*macos*)
            "$cc" -dynamiclib -Wl,-install_name,@rpath/libsqlite3.dylib \
                -o "$out_dir/libsqlite3.dylib" "$src" "${flags[@]}"
            ;;
        *)
            "$cc" -shared -fPIC -o "$out_dir/libsqlite3.so" "$src" "${flags[@]}" -ldl -lpthread
            ;;
    esac

    echo "SQLite for $target written to $out_dir"
done

if [ "$INSTALL_MODULE" -eq 1 ]; then
    source_module="$ROOT/modules/orm"
    destination="$MODULES_DIR/orm"
    if [ -d "$source_module" ] && [ "$destination" != "$source_module" ]; then
        echo "Installing orm module into $destination"
        mkdir -p "$destination"
        cp -R "$source_module/." "$destination/"
    fi
fi
