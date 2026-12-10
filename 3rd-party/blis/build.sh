#!/usr/bin/env bash
# Download and build BLIS as a shared library for the requested targets.
# Compiled artifacts are written to bin/<platform>/blis and are not committed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEPS_DIR="${SWALANG_DEPS_DIR:-$ROOT/.deps}"
BIN_DIR="${SWALANG_BIN_DIR:-$ROOT/bin}"
BLIS_VERSION="${BLIS_VERSION:-1.0}"
SRC_DIR="$DEPS_DIR/blis-$BLIS_VERSION"
ARCHIVE="$DEPS_DIR/blis-$BLIS_VERSION.tar.gz"
FORCE=0

for arg in "$@"; do
    case "$arg" in
        --force|-f) FORCE=1 ;;
        --help|-h)
            echo "usage: $0 [--force]"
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
    download "https://github.com/flame/blis/archive/refs/tags/${BLIS_VERSION}.tar.gz" "$ARCHIVE"
    echo "Extracting BLIS ${BLIS_VERSION}"
    tar -xf "$ARCHIVE" -C "$DEPS_DIR"
fi

for target in "${TARGETS[@]}"; do
    folder="$(target_folder "$target")"
    out_dir="$BIN_DIR/$folder/blis"
    mkdir -p "$out_dir"

    if [ "$FORCE" -eq 0 ] && ls "$out_dir"/*.so "$out_dir"/*.dll "$out_dir"/*.dylib >/dev/null 2>&1; then
        echo "BLIS for $target already exists; skipping"
        continue
    fi

    echo "Building BLIS for $target"
    pushd "$SRC_DIR" >/dev/null

    # BLIS builds in-tree, so clean between targets.
    make distclean >/dev/null 2>&1 || true
    rm -rf "install-$target"

    CC="zig cc -target $target" \
    CXX="zig c++ -target $target" \
    AR="zig ar" \
    RANLIB="zig ranlib" \
        ./configure \
            --prefix="$PWD/install-$target" \
            --enable-shared \
            --disable-static \
            --enable-threading=openmp \
            generic

    make -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)"
    make install

    find "install-$target/lib" \
        \( -name "libblis.so*" -o -name "libblis.dylib" -o -name "libblis.dll" -o -name "blis.dll" \) \
        -exec cp -a {} "$out_dir/" \;

    popd >/dev/null

    if [[ "$target" == *linux* ]]; then
        pushd "$out_dir" >/dev/null
        for f in *.so.*; do
            [ -e "$f" ] || continue
            base="${f%%.so*}.so"
            [ -L "$base" ] || ln -sf "$f" "$base"
        done
        popd >/dev/null
    fi

    echo "BLIS for $target written to $out_dir"
done
