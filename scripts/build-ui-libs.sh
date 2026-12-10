#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_DIR="$PROJECT_ROOT/.extensions"
BIN_DIR="$PROJECT_ROOT/bin"
JOBS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1)"

if [ "${SWALANG_NATIVE:-0}" = "1" ]; then
    case "$(uname -s)" in
        Darwin*) TARGETS=("native-darwin") ;;
        *)       TARGETS=("native-linux") ;;
    esac
else
    TARGETS=("native-linux" "x86_64-windows-gnu")
fi
if [ -n "${SWALANG_TARGETS:-}" ]; then
    read -r -a TARGETS <<< "$SWALANG_TARGETS"
fi

mkdir -p "$EXT_DIR"
cd "$EXT_DIR"

# ---------------------------------------------------------------------------
# zig rc shim — lives in a mktemp file for the duration of this script only.
# CMake calls the RC compiler as: <RC> <flags> -o <out> <in>
# zig rc expects:                  zig rc <in> -o <out>
# The shim reorders arguments. Cleaned up automatically on EXIT.
# ---------------------------------------------------------------------------
ZIG_RC_SHIM="$(mktemp /tmp/zig-rc-XXXXXX.sh)"
cat > "$ZIG_RC_SHIM" << 'EOF'
#!/bin/bash
set -euo pipefail

out=""
in=""
args=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        /fo|/Fo|-fo|-Fo)
            out="${2:?missing output}"
            shift 2
            ;;
        *)
            in="$1"
            shift
            ;;
    esac
done

# Convert .res → .obj
obj="${out%.res}.obj"

exec zig rc /fo"$obj" -- "$in"
EOF
chmod +x "$ZIG_RC_SHIM"
trap 'rm -f "$ZIG_RC_SHIM"' EXIT

echo "================================================="
echo "🎨 Downloading UI Library Sources..."
echo "================================================="

# 1. Nuklear
mkdir -p nuklear && cd nuklear
if [ ! -f "nuklear.h" ]; then
    wget -q "https://raw.githubusercontent.com/Immediate-Mode-UI/Nuklear/master/nuklear.h"
fi

cat << 'C_EOF' > nuklear_impl.c
#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_STANDARD_IO
#define NK_INCLUDE_STANDARD_VARARGS
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
#define NK_INCLUDE_DEFAULT_FONT
#define NK_IMPLEMENTATION
#include "nuklear.h"

/* Helpers used by stdlib/nuklear to render text without guessing C struct
 * offsets in Swalang.  The text command stores an nk_user_font pointer, whose
 * userdata points back to the owning nk_font. */
NK_API const struct nk_font_glyph*
swalang_nk_font_find_glyph(const struct nk_user_font *font, nk_rune codepoint)
{
    const struct nk_font *baked;
    if (!font || !font->userdata.ptr) return 0;
    baked = (const struct nk_font *)font->userdata.ptr;
    return nk_font_find_glyph(baked, codepoint);
}

NK_API const struct nk_user_font*
swalang_nk_font_user_font(const struct nk_font *font)
{
    return font ? &font->handle : 0;
}

NK_API int
swalang_nk_glyph_info(const struct nk_font_glyph *glyph, float *out)
{
    if (!glyph || !out) return 0;
    out[0] = glyph->x0;
    out[1] = glyph->y0;
    out[2] = glyph->x1;
    out[3] = glyph->y1;
    out[4] = glyph->w;
    out[5] = glyph->h;
    out[6] = glyph->xadvance;
    out[7] = glyph->u0;
    out[8] = glyph->v0;
    out[9] = glyph->u1;
    out[10] = glyph->v1;
    return 1;
}
C_EOF
cd ..

# 2. LVGL
if [ ! -d "lvgl" ]; then
    LVGL_VER="v9.5.0"
    git clone -b $LVGL_VER --depth 1 https://github.com/lvgl/lvgl.git lvgl
    cd lvgl
    cp lv_conf_template.h lv_conf.h
    sed -i 's/#if 0/#if 1/g' lv_conf.h
    cd ..
fi

rm -rf lvgl/examples lvgl/demos
find lvgl -name "CMakeLists.txt" \
    -exec sed -i 's/add_library(thorvg SHARED/add_library(thorvg STATIC/g' {} \;

# 3. SDL2
if [ ! -d "sdl2" ]; then
    SDL_VER="2.30.2"
    wget -q "https://github.com/libsdl-org/SDL/releases/download/release-${SDL_VER}/SDL2-${SDL_VER}.tar.gz"
    tar -xf "SDL2-${SDL_VER}.tar.gz"
    mv "SDL2-${SDL_VER}" sdl2
    rm "SDL2-${SDL_VER}.tar.gz"

    find sdl2 -name "version.rc" -delete
    find sdl2 -name "CMakeLists.txt" -exec sed -i '/version.rc/d' {} \;
fi

echo "✔️ UI Sources downloaded and prepared."

build_lib() {
    local lib_name=$1
    local target=$2

    local is_native=false
    local is_darwin=false
    local folder_target="x86_64-linux"
    if [[ "$target" == native-* ]]; then
        is_native=true
    fi
    if [[ "$target" == *"windows"* ]]; then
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

    local out_dir="$BIN_DIR/$folder_target/$lib_name"
    mkdir -p "$out_dir"

    if ls "$out_dir"/*.so "$out_dir"/*.dll "$out_dir"/*.dylib 1>/dev/null 2>&1; then
        echo "✔️ $lib_name for $target already exists. Skipping."
        return
    fi

    echo "🔨 Building $lib_name for $target..."
    pushd "$EXT_DIR/$lib_name" > /dev/null

    local cmake_flags=()
    local extra_c_flags=""
    local cc_cmd="${CC:-cc}"
    local cxx_cmd="${CXX:-c++}"

    if $is_native; then
        cmake_flags+=("-DCMAKE_BUILD_TYPE=Release")
    else
        cmake_flags+=(
            "-DCMAKE_C_COMPILER=zig;cc;-target;$target"
            "-DCMAKE_CXX_COMPILER=zig;c++;-target;$target"
            "-DCMAKE_ASM_COMPILER=zig;cc;-target;$target"
            "-DCMAKE_BUILD_TYPE=Release"
        )
        cc_cmd="zig cc -target $target"
        cxx_cmd="zig c++ -target $target"
    fi

    if [[ "$target" == *"windows"* ]]; then
        cmake_flags+=("-DCMAKE_SYSTEM_NAME=Windows")
        extra_c_flags="-lws2_32 -lgdi32 -luser32 -limm32 -lole32 -loleaut32 -lshell32 -lversion -luuid -lwinmm"
    elif $is_darwin; then
        cmake_flags+=(
            "-DCMAKE_INSTALL_NAME_DIR=@rpath"
            "-DCMAKE_BUILD_WITH_INSTALL_NAME_DIR=ON"
        )
        if ! $is_native; then
            cmake_flags+=(
                "-DCMAKE_SYSTEM_NAME=Darwin"
                "-DCMAKE_INSTALL_NAME_TOOL=/bin/true"
                "-DCMAKE_OTOOL=/bin/true"
                "-DCMAKE_OBJC_COMPILER=zig;cc;-target;$target"
                "-DCMAKE_OBJCXX_COMPILER=zig;c++;-target;$target"
            )
        fi
        extra_c_flags="-pthread"
    elif [[ "$target" == *"linux"* ]] && ! $is_native; then
        cmake_flags+=("-DCMAKE_SYSTEM_NAME=Linux" "-DCMAKE_SYSTEM_PROCESSOR=x86_64")
        extra_c_flags="-pthread -lm"
    else
        extra_c_flags="-pthread -lm"
    fi

    case $lib_name in
        nuklear)
            local out_file="libnuklear.so"
            if [[ "$target" == *"windows"* ]]; then
                out_file="nuklear.dll"
            elif [[ "$target" == *"darwin"* || "$target" == *"macos"* ]]; then
                out_file="libnuklear.dylib"
            fi
            if $is_darwin; then
                $cc_cmd -dynamiclib -fPIC -Wl,-install_name,@rpath/libnuklear.dylib \
                    -o "$out_dir/$out_file" nuklear_impl.c -O3 $extra_c_flags
            else
                $cc_cmd -shared -fPIC -o "$out_dir/$out_file" \
                    nuklear_impl.c -O3 $extra_c_flags
            fi
            ;;

        lvgl)
            rm -rf build-$target
            local lvgl_flags=(
                "${cmake_flags[@]}"
                "-DBUILD_SHARED_LIBS=ON"
                "-DLV_BUILD_EXAMPLES=0"   # <-- add this
                "-DLV_BUILD_DEMOS=0"      # <-- add this
            )
            if [[ "$target" == *"windows"* || "$target" == *"darwin"* || "$target" == *"macos"* ]]; then
                lvgl_flags+=(
                    "-DLV_USE_THORVG=0"
                    "-DCONFIG_LV_USE_THORVG_INTERNAL=n"
                    "-DCONFIG_LV_USE_VECTOR_GRAPHIC=n"
                )
            fi
            cmake -B build-$target "${lvgl_flags[@]}"
            cmake --build build-$target --target lvgl --parallel "$JOBS"
            find build-$target \( -name "liblvgl.so*" -o -name "liblvgl.dll" -o -name "liblvgl.dylib*" \) \
                -exec cp {} "$out_dir/" \;
            ;;

        sdl2)
            rm -rf build-$target
            local sdl_flags=(
                "${cmake_flags[@]}"
                "-DSDL_STATIC=OFF"
                "-DSDL_SHARED=ON"
            )
            if [[ "$target" == *"windows"* ]]; then
                sdl_flags+=(
                    "-DSDL_LIBC=ON"
                    "-DSDL_GCC_ATOMICS=OFF"
                    # ZIG_RC_SHIM is a mktemp file created at script start,
                    # auto-deleted on EXIT — no external wrapper file needed
                    "-DCMAKE_RC_COMPILER=$ZIG_RC_SHIM"
                )
            fi
            cmake -B build-$target "${sdl_flags[@]}"
            cmake --build build-$target --target SDL2 --parallel "$JOBS"
            find build-$target \( -name "libSDL2*.so*" -o -name "*SDL2*.dll" -o -name "libSDL2*.dylib*" \) \
                -exec cp {} "$out_dir/" \;
            if $is_darwin; then
                pushd "$out_dir" > /dev/null
                real="$(ls libSDL2-*.dylib 2>/dev/null | head -1)"
                if [ -n "$real" ]; then
                    ln -sf "$real" libSDL2-2.0.dylib
                    ln -sf "$real" libSDL2.dylib
                fi
                popd > /dev/null
            fi
            ;;
    esac

    if [[ "$target" == *"linux"* ]]; then
        pushd "$out_dir" > /dev/null
        for f in *.so.*; do
            [ -e "$f" ] || continue
            base="${f%%.so*}.so"
            [ -L "$base" ] || ln -sf "$f" "$base"
        done
        popd > /dev/null
    fi

    popd > /dev/null
    echo "✅ $lib_name for $target done."
    echo "   └─ artifacts: $(ls "$out_dir" | tr '\n' ' ')"
}

LIBS=("nuklear" "lvgl" "sdl2")


for target in "${TARGETS[@]}"; do
    for lib in "${LIBS[@]}"; do
        build_lib "$lib" "$target"
    done
done

echo ""
echo "✅ All UI shared libraries built successfully → $BIN_DIR"