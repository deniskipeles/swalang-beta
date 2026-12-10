#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEPS_DIR="$PROJECT_ROOT/.deps"
FFI_SRC="$DEPS_DIR/libffi-3.4.6"

HOST_OS="$(uname -s)"
case "$HOST_OS" in
    Linux*)  HOST_OS=linux ;;
    Darwin*) HOST_OS=darwin ;;
    *)       echo "Unsupported host: $HOST_OS" >&2; exit 1 ;;
esac

mkdir -p "$DEPS_DIR"
cd "$DEPS_DIR"

if [ ! -d "$FFI_SRC" ]; then
    echo "📥 Downloading libffi source..."
    curl -LO https://github.com/libffi/libffi/releases/download/v3.4.6/libffi-3.4.6.tar.gz
    tar -xf libffi-3.4.6.tar.gz
fi

build_ffi() {
    local name="$1"
    local host="$2"
    local cc="$3"
    local cxx="$4"
    local prefix="$5"

    echo "🔨 Building static libffi for $name..."
    mkdir -p "$prefix"
    cd "$FFI_SRC"
    make distclean >/dev/null 2>&1 || true
    CC="$cc" CXX="$cxx" ./configure --host="$host" --enable-static --disable-shared --prefix="$prefix"
    make -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)"
    make install
    cd "$DEPS_DIR"
}

if [ -n "${SWALANG_FFI_TARGETS:-}" ]; then
    read -r -a TARGETS <<< "$SWALANG_FFI_TARGETS"
elif [ "$HOST_OS" = "darwin" ]; then
    TARGETS=("darwin-arm64" "darwin-x86_64")
else
    TARGETS=("windows" "linux")
fi

for target in "${TARGETS[@]}"; do
    case "$target" in
        windows)
            build_ffi "Windows x86_64" "x86_64-w64-mingw32" \
                "zig cc -target x86_64-windows-gnu" \
                "zig c++ -target x86_64-windows-gnu" \
                "$DEPS_DIR/out_windows"
            ;;
        linux)
            build_ffi "Linux x86_64 (glibc 2.17)" "x86_64-linux-gnu" \
                "zig cc -target x86_64-linux-gnu.2.17" \
                "zig c++ -target x86_64-linux-gnu.2.17" \
                "$DEPS_DIR/out_linux_gnu"
            ;;
        darwin-arm64)
            build_ffi "macOS arm64" "aarch64-apple-darwin" \
                "clang -arch arm64" \
                "clang++ -arch arm64" \
                "$DEPS_DIR/out_darwin_arm64"
            ;;
        darwin-x86_64)
            build_ffi "macOS x86_64" "x86_64-apple-darwin" \
                "clang -arch x86_64" \
                "clang++ -arch x86_64" \
                "$DEPS_DIR/out_darwin_x86_64"
            ;;
        *)
            echo "Unknown libffi target: $target" >&2
            exit 1
            ;;
    esac
done

echo "✅ libffi built successfully for: ${TARGETS[*]}"
