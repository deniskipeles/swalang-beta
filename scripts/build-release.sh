#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -x "$HOME/tools/go/bin/go" ]; then
    PATH="$HOME/tools/go/bin:$PATH"
fi
if ! command -v zig >/dev/null 2>&1 && [ -x /tmp/zig/zig ]; then
    PATH="/tmp/zig:$PATH"
fi
export PATH

OUT_DIR="${SWALANG_OUT:-$PROJECT_ROOT/release_artifacts}"
STAGE_DIR="$OUT_DIR/stage"
VERSION="${SWALANG_VERSION:-$(git -C "$PROJECT_ROOT" describe --tags --always --dirty 2>/dev/null || echo 0.1.0)}"
VERSION="${VERSION#v}"
LANGS="${SWALANG_LANGS:-en sw}"
FLAVOURS="${SWALANG_FLAVOURS:-minimal core full}"

HOST_OS="$(uname -s)"
HOST_ARCH="$(uname -m)"

case "$HOST_OS" in
    Linux*)  HOST_GOOS=linux ;;
    Darwin*) HOST_GOOS=darwin ;;
    MINGW*|MSYS*|CYGWIN*) HOST_GOOS=windows ;;
    *) HOST_GOOS=unknown ;;
esac

if [ -n "${SWALANG_PLATFORMS:-}" ]; then
    read -r -a PLATFORMS <<< "$SWALANG_PLATFORMS"
elif [ "$HOST_GOOS" = "darwin" ]; then
    case "$HOST_ARCH" in
        arm64) PLATFORMS=("darwin/arm64") ;;
        x86_64) PLATFORMS=("darwin/amd64") ;;
        *) PLATFORMS=("darwin/arm64") ;;
    esac
elif [ "$HOST_GOOS" = "windows" ]; then
    PLATFORMS=("windows/amd64")
else
    PLATFORMS=("linux/amd64" "windows/amd64")
fi

UI_LIBS="sdl2 lvgl nuklear"
GAME_LIBS="cglm miniaudio box2d jolt bullet"
MATH_LIBS="blis"

log()  { printf '%s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

need() {
    command -v "$1" >/dev/null 2>&1 || die "required tool '$1' not found"
}

platform_folder() {
    local goos="$1" goarch="$2"
    case "$goos/$goarch" in
        linux/amd64)    echo "x86_64-linux" ;;
        windows/amd64)  echo "x86_64-windows-gnu" ;;
        darwin/arm64)   echo "arm64-darwin" ;;
        darwin/amd64)   echo "x86_64-darwin" ;;
        *)              echo "${goarch}-${goos}" ;;
    esac
}

platform_label() {
    local goos="$1" goarch="$2"
    case "$goos/$goarch" in
        linux/amd64)    echo "linux-x86_64" ;;
        windows/amd64)  echo "windows-x86_64" ;;
        darwin/arm64)   echo "macos-arm64" ;;
        darwin/amd64)   echo "macos-x86_64" ;;
        *)              echo "${goos}-${goarch}" ;;
    esac
}

host_can_build() {
    local goos="$1"
    if [ "$goos" = "$HOST_GOOS" ]; then
        return 0
    fi
    case "$HOST_GOOS/$goos" in
        linux/windows|linux/linux) return 0 ;;
        *) return 1 ;;
    esac
}

ensure_libffi() {
    local goos="$1" goarch="$2"
    case "$goos/$goarch" in
        linux/amd64)   [ -d "$PROJECT_ROOT/.deps/out_linux_gnu" ] && return 0 ;;
        windows/amd64) [ -d "$PROJECT_ROOT/.deps/out_windows" ] && return 0 ;;
        darwin/arm64)  [ -d "$PROJECT_ROOT/.deps/out_darwin_arm64" ] && return 0 ;;
        darwin/amd64)  [ -d "$PROJECT_ROOT/.deps/out_darwin_x86_64" ] && return 0 ;;
    esac
    if [ "${SWALANG_SKIP_DEPS:-0}" = "1" ]; then
        return 1
    fi
    log "Building static libffi dependencies..."
    bash "$PROJECT_ROOT/scripts/setup/cross-compile-libffi.sh"
}

cgo_env() {
    local goos="$1" goarch="$2"
    CGO_CFLAGS=""
    CGO_LDFLAGS=""
    case "$goos/$goarch" in
        linux/amd64)
            CC="zig cc -target x86_64-linux-gnu.2.17"
            CXX="zig c++ -target x86_64-linux-gnu.2.17"
            CGO_CFLAGS="-I$PROJECT_ROOT/.deps/out_linux_gnu/include"
            CGO_LDFLAGS="-L$PROJECT_ROOT/.deps/out_linux_gnu/lib"
            ;;
        windows/amd64)
            CC="zig cc -target x86_64-windows-gnu"
            CXX="zig c++ -target x86_64-windows-gnu"
            CGO_CFLAGS="-I$PROJECT_ROOT/.deps/out_windows/include"
            CGO_LDFLAGS="-L$PROJECT_ROOT/.deps/out_windows/lib"
            ;;
        darwin/arm64)
            CC="clang -arch arm64"
            CXX="clang++ -arch arm64"
            CGO_CFLAGS="-I$PROJECT_ROOT/.deps/out_darwin_arm64/include"
            CGO_LDFLAGS="-L$PROJECT_ROOT/.deps/out_darwin_arm64/lib"
            ;;
        darwin/amd64)
            CC="clang -arch x86_64"
            CXX="clang++ -arch x86_64"
            CGO_CFLAGS="-I$PROJECT_ROOT/.deps/out_darwin_x86_64/include"
            CGO_LDFLAGS="-L$PROJECT_ROOT/.deps/out_darwin_x86_64/lib"
            ;;
        *)
            die "unsupported platform $goos/$goarch"
            ;;
    esac
}

build_binaries() {
    local goos="$1" goarch="$2" lang="$3" dest="$4"
    local suffix=""
    [ "$goos" = "windows" ] && suffix=".exe"

    cgo_env "$goos" "$goarch"
    mkdir -p "$dest"

    GOOS="$goos" GOARCH="$goarch" CGO_ENABLED=1 \
        CC="$CC" CXX="$CXX" CGO_CFLAGS="$CGO_CFLAGS" CGO_LDFLAGS="$CGO_LDFLAGS" \
        go build -tags="$lang" -trimpath -ldflags="-s -w" \
        -o "$dest/swalang$suffix" ./cmd/interpreter

    GOOS="$goos" GOARCH="$goarch" CGO_ENABLED=0 \
        go build -tags="$lang" -trimpath -ldflags="-s -w" \
        -o "$dest/swalang-lsp$suffix" ./cmd/lsp

    GOOS="$goos" GOARCH="$goarch" CGO_ENABLED=0 \
        go build -tags="$lang" -trimpath -ldflags="-s -w" \
        -o "$dest/set-swalang$suffix" ./cmd/set-swalang
}

copy_native_libs() {
    local platform_dir="$1" flavour="$2" dest="$3"
    local src="$PROJECT_ROOT/bin/$platform_dir"
    [ -d "$src" ] || { warn "native libraries not found for $platform_dir"; return 0; }

    mkdir -p "$dest/lib"
    local libs=()
    for entry in "$src"/*; do
        [ -d "$entry" ] || continue
        local name
        name="$(basename "$entry")"
        case "$flavour" in
            minimal) continue ;;
            core)
                [[ " $UI_LIBS $GAME_LIBS $MATH_LIBS " == *" $name "* ]] && continue
                ;;
            full) ;;
        esac
        libs+=("$name")
        mkdir -p "$dest/lib/$name"
        find "$entry" -maxdepth 1 \( -type f -o -type l \) \
            ! -name '*.pdb' ! -name '*.lib' ! -name '*.a' \
            -exec cp -a {} "$dest/lib/$name/" \;
    done
    if [ ${#libs[@]} -eq 0 ]; then
        rmdir "$dest/lib" 2>/dev/null || true
    fi
}

write_installers() {
    local stage="$1" goos="$2"
    if [ "$goos" = "windows" ]; then
        cat > "$stage/install.bat" <<'BAT'
@echo off
setlocal
set "PREFIX=%LOCALAPPDATA%\Swalang"
if not "%SWALANG_PREFIX%"=="" set "PREFIX=%SWALANG_PREFIX%"
xcopy /E /I /Y "%~dp0bin" "%PREFIX%\bin" >nul
if exist "%~dp0stdlib" xcopy /E /I /Y "%~dp0stdlib" "%PREFIX%\stdlib" >nul
if exist "%~dp0maktaba_sanifu" xcopy /E /I /Y "%~dp0maktaba_sanifu" "%PREFIX%\maktaba_sanifu" >nul
if exist "%~dp0lib" xcopy /E /I /Y "%~dp0lib" "%PREFIX%\lib" >nul
echo.
echo Swalang installed to %PREFIX%
echo Add %PREFIX%\bin to PATH to run swalang from any directory.
endlocal
BAT
    else
        cat > "$stage/install.sh" <<'SH'
#!/bin/sh
set -e
PREFIX="${SWALANG_PREFIX:-$HOME/.local/swalang}"
BINDIR="${SWALANG_BIN_DIR:-$HOME/.local/bin}"
SRC="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
mkdir -p "$PREFIX/bin" "$PREFIX/stdlib" "$PREFIX/lib" "$BINDIR"
cp -R "$SRC/bin/." "$PREFIX/bin/"
if [ -d "$SRC/stdlib" ]; then
    mkdir -p "$PREFIX/stdlib"
    cp -R "$SRC/stdlib/." "$PREFIX/stdlib/"
fi
if [ -d "$SRC/maktaba_sanifu" ]; then
    mkdir -p "$PREFIX/maktaba_sanifu"
    cp -R "$SRC/maktaba_sanifu/." "$PREFIX/maktaba_sanifu/"
fi
[ -d "$SRC/lib" ] && cp -R "$SRC/lib/." "$PREFIX/lib/"
chmod +x "$PREFIX/bin/swalang" 2>/dev/null || true
chmod +x "$PREFIX/bin/swalang-lsp" 2>/dev/null || true
chmod +x "$PREFIX/bin/set-swalang" 2>/dev/null || true
ln -sf "$PREFIX/bin/swalang" "$BINDIR/swalang"
ln -sf "$PREFIX/bin/swalang-lsp" "$BINDIR/swalang-lsp"
ln -sf "$PREFIX/bin/set-swalang" "$BINDIR/set-swalang"
echo "Swalang installed to $PREFIX"
echo "Ensure $BINDIR is on your PATH."
SH
        chmod +x "$stage/install.sh"
        if [ "$goos" = "darwin" ]; then
            cp "$stage/install.sh" "$stage/install.command"
            chmod +x "$stage/install.command"
        fi
    fi
}

package_zip() {
    local stage="$1" out="$2"
    need zip
    (cd "$stage" && zip -qr "$out" .)
}

package_tar() {
    local stage="$1" out="$2"
    tar -czf "$out" -C "$stage" .
}

package_deb() {
    local stage="$1" out="$2" lang="$3" flavour="$4"
    command -v dpkg-deb >/dev/null 2>&1 || { warn "dpkg-deb not found; skipping $out"; return 0; }
    local root
    root="$(mktemp -d)"
    mkdir -p "$root/DEBIAN" "$root/opt/swalang" "$root/usr/bin"
    cp -a "$stage"/. "$root/opt/swalang"/
    for tool in swalang swalang-lsp set-swalang; do
        ln -sf "/opt/swalang/bin/$tool" "$root/usr/bin/$tool"
    done
    cat > "$root/DEBIAN/control" <<EOF
Package: swalang-${lang}-${flavour}
Version: ${VERSION}
Section: devel
Priority: optional
Architecture: amd64
Maintainer: Swalang Maintainers <maintainers@swalang.dev>
Description: Swalang ${lang} ${flavour} installation
 A Python-like language implemented in Go with a foreign function interface.
EOF
    dpkg-deb --build --root-owner-group "$root" "$out" >/dev/null
    rm -rf "$root"
}

package_nsis() {
    local stage="$1" out="$2" lang="$3" flavour="$4"
    command -v makensis >/dev/null 2>&1 || { warn "makensis not found; skipping $out"; return 0; }
    local script
    script="$(mktemp /tmp/swalang-XXXXXX.nsi)"
    cat > "$script" <<NSIS
Unicode true
!include "MUI2.nsh"
Name "Swalang ${lang} ${flavour}"
OutFile "${out}"
InstallDir "\$PROGRAMFILES64\\Swalang"
RequestExecutionLevel admin
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
Section "Install"
  SetOutPath "\$INSTDIR"
  File /r "${stage}/*"
  WriteUninstaller "\$INSTDIR\\uninstall.exe"
  WriteRegStr HKLM "Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Swalang-${lang}-${flavour}" "DisplayName" "Swalang ${lang} ${flavour}"
  WriteRegStr HKLM "Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Swalang-${lang}-${flavour}" "UninstallString" "\$INSTDIR\\uninstall.exe"
SectionEnd
Section "Uninstall"
  RMDir /r "\$INSTDIR"
  DeleteRegKey HKLM "Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Swalang-${lang}-${flavour}"
SectionEnd
NSIS
    makensis -V2 "$script" >/dev/null
    rm -f "$script"
}

package_pkg() {
    local stage="$1" out="$2" lang="$3" flavour="$4"
    command -v pkgbuild >/dev/null 2>&1 || { warn "pkgbuild not found; skipping $out"; return 0; }
    pkgbuild --root "$stage" \
        --identifier "dev.swalang.${lang}.${flavour}" \
        --version "$VERSION" \
        --install-location "/opt/swalang" \
        "$out" >/dev/null
}

main() {
    need go
    mkdir -p "$OUT_DIR" "$STAGE_DIR"

    local built=0
    for platform in "${PLATFORMS[@]}"; do
        local goos="${platform%/*}"
        local goarch="${platform#*/}"
        if ! host_can_build "$goos"; then
            warn "skipping $goos/$goarch: cross-build not supported on $HOST_OS (run this script on $goos)"
            continue
        fi
        if ! ensure_libffi "$goos" "$goarch"; then
            warn "skipping $goos/$goarch: libffi dependencies missing (set SWALANG_SKIP_DEPS=0)"
            continue
        fi

        local label
        label="$(platform_label "$goos" "$goarch")"
        local pdir
        pdir="$(platform_folder "$goos" "$goarch")"

        for lang in $LANGS; do
            for flavour in $FLAVOURS; do
                local name="swalang-${VERSION}-${label}-${lang}-${flavour}"
                local stage="$STAGE_DIR/$name"
                local stdlib_name="stdlib"
                [ "$lang" = "sw" ] && stdlib_name="maktaba_sanifu"
                log "==> $name"
                rm -rf "$stage"
                mkdir -p "$stage/bin" "$stage/$stdlib_name"
                build_binaries "$goos" "$goarch" "$lang" "$stage/bin"
                cp -a "$PROJECT_ROOT/$stdlib_name"/. "$stage/$stdlib_name"/
                cp "$PROJECT_ROOT/README.md" "$stage/README.md"
                [ -f "$PROJECT_ROOT/LICENSE" ] && cp "$PROJECT_ROOT/LICENSE" "$stage/LICENSE"
                if [ -d "$PROJECT_ROOT/examples/$lang" ]; then
                    mkdir -p "$stage/examples"
                    cp -a "$PROJECT_ROOT/examples/$lang" "$stage/examples/$lang"
                fi
                copy_native_libs "$pdir" "$flavour" "$stage"
                write_installers "$stage" "$goos"

                package_zip "$stage" "$OUT_DIR/$name.zip"
                if [ "$goos" != "windows" ]; then
                    package_tar "$stage" "$OUT_DIR/$name.tar.gz"
                fi
                case "$goos" in
                    linux)   package_deb "$stage" "$OUT_DIR/$name.deb" "$lang" "$flavour" ;;
                    windows) package_nsis "$stage" "$OUT_DIR/$name.exe" "$lang" "$flavour" ;;
                    darwin)  package_pkg "$stage" "$OUT_DIR/$name.pkg" "$lang" "$flavour" ;;
                esac
                built=$((built + 1))
            done
        done
    done

    if [ "$built" -eq 0 ]; then
        die "no artifacts were built"
    fi

    if command -v sha256sum >/dev/null 2>&1; then
        (cd "$OUT_DIR" && sha256sum ./*.zip ./*.tar.gz ./*.deb ./*.exe ./*.pkg 2>/dev/null > checksums.txt || true)
    elif command -v shasum >/dev/null 2>&1; then
        (cd "$OUT_DIR" && shasum -a 256 ./*.zip ./*.tar.gz ./*.deb ./*.exe ./*.pkg 2>/dev/null > checksums.txt || true)
    fi

    log ""
    log "Artifacts written to $OUT_DIR"
    ls -1 "$OUT_DIR"
}

main "$@"
