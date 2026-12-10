#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_DIR="$PROJECT_ROOT/.extensions"
BIN_DIR="$PROJECT_ROOT/bin"
MBEDTLS_DIR="$EXT_DIR/mbedtls"
export TFPSA_CMAKE="$MBEDTLS_DIR/tf-psa-crypto/core/CMakeLists.txt"

JOBS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1)"

if [ "${SWALANG_NATIVE:-0}" = "1" ]; then
    case "$(uname -s)" in
        Darwin*) TARGETS=("native-darwin") ;;
        *)       TARGETS=("native-linux") ;;
    esac
else
    TARGETS=("x86_64-linux-gnu.2.17" "x86_64-windows-gnu")
fi
if [ -n "${SWALANG_TARGETS:-}" ]; then
    read -r -a TARGETS <<< "$SWALANG_TARGETS"
fi

restore_tfpsa_cmake() {
    if [ -f "$TFPSA_CMAKE" ]; then
        git -C "$MBEDTLS_DIR/tf-psa-crypto" checkout core/CMakeLists.txt 2>/dev/null || true
    fi
}

trap restore_tfpsa_cmake EXIT

mkdir -p "$EXT_DIR"

echo "================================================="
echo "🛡️  Building Isolated MbedTLS FFI Dependency"
echo "================================================="

if [ ! -d "$MBEDTLS_DIR" ] || [ ! -f "$MBEDTLS_DIR/CMakeLists.txt" ]; then
    echo "📥 Cloning MbedTLS LTS (mbedtls-3.6.4)..."
    rm -rf "$MBEDTLS_DIR"
    git clone --depth 1 --branch mbedtls-3.6.4 \
        https://github.com/Mbed-TLS/mbedtls.git "$MBEDTLS_DIR"
        
    echo "🧹 Cleaning conflicting submodule directories..."
    rm -rf "$MBEDTLS_DIR/framework"
    
    echo "📥 Initializing submodules..."
    git -C "$MBEDTLS_DIR" submodule update --init --recursive
else
    echo "✔️  MbedTLS source already present. Ensuring version mbedtls-3.6.4..."
    git -C "$MBEDTLS_DIR" fetch origin tag mbedtls-3.6.4 --no-tags 2>/dev/null || true
    git -C "$MBEDTLS_DIR" checkout mbedtls-3.6.4 2>/dev/null || true
    
    [ ! -f "$MBEDTLS_DIR/framework/.git" ] && rm -rf "$MBEDTLS_DIR/framework"
    
    git -C "$MBEDTLS_DIR" submodule update --init --recursive 2>/dev/null || true
    restore_tfpsa_cmake
fi

for target in "${TARGETS[@]}"; do
    is_windows=false
    is_native=false
    is_darwin=false
    folder_target="x86_64-linux"
    if [[ "$target" == native-* ]]; then
        is_native=true
    fi
    if [[ "$target" == *"windows"* ]]; then
        is_windows=true
        folder_target="x86_64-windows-gnu"
    elif $is_native && [[ "$target" == *darwin* ]] && [ "$(uname -m)" = "arm64" ]; then
        folder_target="arm64-darwin"
    elif [[ "$target" == *"aarch64"*"darwin"* || "$target" == *"arm64"*"darwin"* || "$target" == *"aarch64"*"macos"* || "$target" == *"arm64"*"macos"* ]]; then
        folder_target="arm64-darwin"
    elif [[ "$target" == *"darwin"* || "$target" == *"macos"* ]]; then
        folder_target="x86_64-darwin"
    fi
    if [[ "$target" == *"darwin"* || "$target" == *"macos"* || "$target" == native-darwin ]]; then
        is_darwin=true
    fi

    out_dir="$BIN_DIR/$folder_target/mbedtls"
    mkdir -p "$out_dir"
    build_dir="$MBEDTLS_DIR/build-$target"

    if ls "$out_dir"/*.so "$out_dir"/*.dll "$out_dir"/*.a "$out_dir"/*.dylib \
           1>/dev/null 2>&1; then
        echo "✔️  mbedtls for $target already built. Skipping."
        continue
    fi

    echo ""
    echo "🔨 Compiling mbedtls for $target..."

    if $is_windows; then
        restore_tfpsa_cmake

        if [ -f "$TFPSA_CMAKE" ]; then
            echo "🩹 Patching tf-psa-crypto: SHARED → STATIC for $target..."
            python3 - <<'PYEOF'
import sys, os, pathlib

path = pathlib.Path(os.environ["TFPSA_CMAKE"])
original = path.read_text()

if "add_library(${tfpsacrypto_target} SHARED" not in original:
    print("ℹ️  Already patched or upstream changed. Skipping.")
    sys.exit(0)

path.write_text(original.replace(
    "add_library(${tfpsacrypto_target} SHARED",
    "add_library(${tfpsacrypto_target} STATIC",
))
print("✅ Patch applied.")
PYEOF

            echo "🔍 Verifying patch..."
            grep -n "add_library.*tfpsacrypto" "$TFPSA_CMAKE"
        fi
    fi

    cmake_flags=(
        "-DCMAKE_BUILD_TYPE=MinSizeRel"
        "-DENABLE_TESTING=OFF"
        "-DENABLE_PROGRAMS=OFF"
        "-DMBEDTLS_FATAL_WARNINGS=OFF"
    )
    if $is_native; then
        if $is_darwin; then
            cmake_flags+=(
                "-DCMAKE_SHARED_LINKER_FLAGS=-Wl,-rpath,@loader_path"
                "-DCMAKE_INSTALL_NAME_DIR=@rpath"
                "-DCMAKE_BUILD_WITH_INSTALL_NAME_DIR=ON"
            )
        else
            cmake_flags+=("-DCMAKE_SHARED_LINKER_FLAGS=-Wl,-rpath,'\$ORIGIN'")
        fi
    else
        cmake_flags+=(
            "-DCMAKE_C_COMPILER=zig;cc;-target;$target"
            "-DCMAKE_CXX_COMPILER=zig;c++;-target;$target"
            "-DCMAKE_ASM_COMPILER=zig;cc;-target;$target"
            "-DCMAKE_SHARED_LINKER_FLAGS=-Wl,-rpath,'\$ORIGIN'"
        )
        if $is_darwin; then
            cmake_flags+=(
                "-DCMAKE_INSTALL_NAME_DIR=@rpath"
                "-DCMAKE_BUILD_WITH_INSTALL_NAME_DIR=ON"
            )
        elif [[ "$target" == *"linux"* ]]; then
            cmake_flags+=("-DCMAKE_SYSTEM_NAME=Linux" "-DCMAKE_SYSTEM_PROCESSOR=x86_64")
        fi
    fi

    if $is_windows; then
        cmake_flags+=(
            "-DCMAKE_SYSTEM_NAME=Windows"
            "-DCMAKE_C_FLAGS=-mno-stack-arg-probe -fno-stack-check"
            "-DUSE_SHARED_MBEDTLS_LIBRARY=OFF"
            "-DUSE_STATIC_MBEDTLS_LIBRARY=ON"
        )
    else
        cmake_flags+=(
            "-DUSE_SHARED_MBEDTLS_LIBRARY=ON"
            "-DUSE_STATIC_MBEDTLS_LIBRARY=OFF"
        )
    fi

    rm -rf "$build_dir"

    pushd "$MBEDTLS_DIR" > /dev/null
        cmake -B "$build_dir" "${cmake_flags[@]}"
        cmake --build "$build_dir" --parallel "$JOBS"
    popd > /dev/null

    if $is_windows; then
        echo "🔄 Restoring tf-psa-crypto/core/CMakeLists.txt..."
        restore_tfpsa_cmake

        declare -A seen_libs
        static_libs=()
        while IFS= read -r lib; do
            base="$(basename "$lib")"
            if [[ -z "${seen_libs[$base]+x}" ]]; then
                seen_libs[$base]=1
                static_libs+=("$lib")
            fi
        done < <(find "$build_dir" -name "libmbed*.a" | sort)
        unset seen_libs

        echo "🔗 Merging static libs into a single libmbedtls.dll..."
        echo "   libs: ${static_libs[*]}"

        zig cc -target "$target" -shared \
            -nodefaultlibs \
            -Wl,--whole-archive \
            "${static_libs[@]}" \
            -Wl,--no-whole-archive \
            -lkernel32 -lntdll -lws2_32 -lbcrypt \
            -o "$out_dir/libmbedtls.dll"

        echo "✅ libmbedtls.dll created."
    else
        find "$build_dir" \( \
            -name "libmbed*.so*" -o \
            -name "libmbed*.dylib*" -o \
            -name "libtfpsa*.so*" -o \
            -name "libtfpsa*.dylib*" \
        \) -not -type l -exec cp {} "$out_dir/" \;

        pushd "$out_dir" > /dev/null

        if $is_darwin; then
            for real in *.dylib.*; do
                [ -f "$real" ] || continue
                base="${real%%.dylib*}.dylib"
                [ -e "$base" ] || ln -sf "$real" "$base"
            done
            if [ ! -e libmbedcrypto.dylib ] && [ -e libtfpsacrypto.dylib ]; then
                ln -sf libtfpsacrypto.dylib libmbedcrypto.dylib
            fi
        fi

        # Step 2: SONAME intermediate symlinks
        for real in *.so.*.*; do
            [ -f "$real" ] || continue
            soname=$(readelf -d "$real" 2>/dev/null \
                | awk '/SONAME/ { gsub(/.*\[|\].*/, ""); print; exit }')
            if [[ -n "$soname" && "$soname" != "$real" && ! -e "$soname" ]]; then
                ln -sf "$real" "$soname"
            fi
        done

        # Step 3: bare .so symlinks
        for real in *.so.*.*; do
            [ -f "$real" ] || continue
            bare="${real%%.so*}.so"
            [ -e "$bare" ] || ln -sf "$real" "$bare"
        done

        popd > /dev/null

        # Step 4: recreate libmbedcrypto.so* aliases
        tfpsa_real=$(basename "$(ls "$out_dir"/libtfpsacrypto.so.*.* 2>/dev/null | head -1)")
        if [[ -n "$tfpsa_real" ]]; then
            pushd "$out_dir" > /dev/null
            while IFS= read -r link; do
                link_name=$(basename "$link")
                [[ -e "$link_name" ]] || ln -sf "$tfpsa_real" "$link_name"
            done < <(find "$build_dir" -name "libmbedcrypto.so*")
            popd > /dev/null
        fi
    fi

    echo "✅ Success for $target"
    echo "   └─ artifacts: $(ls "$out_dir" | tr '\n' ' ')"
done

echo ""
echo "🎉 Isolated MbedTLS build complete!"