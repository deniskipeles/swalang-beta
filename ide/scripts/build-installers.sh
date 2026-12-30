#!/usr/bin/env bash
# Build the native Swalang Studio installer(s) for the host platform and copy
# them to release_artifacts/ with release-friendly names.
#
# Linux:   .deb + .AppImage
# Windows: NSIS .exe
# macOS:   .dmg (enabled later, once the macOS runtime payload is released)
set -euo pipefail

IDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$IDE_DIR/.." && pwd)"
OUT_DIR="${SWALANG_OUT:-$REPO_ROOT/release_artifacts}"
VERSION="${SWALANG_VERSION:-$(cd "$IDE_DIR" && node -p "require('./src-tauri/tauri.conf.json').version")}"

if [ ! -d "$IDE_DIR/src-tauri/resources/runtime" ]; then
  echo "runtime resources are missing; run 'npm run resources' from ide/ first" >&2
  exit 1
fi
if [ ! -d "$IDE_DIR/node_modules" ]; then
  echo "JavaScript dependencies are missing; run 'npm ci' from ide/ first" >&2
  exit 1
fi

case "$(uname -s)" in
  Linux*)
    BUNDLES="${SWALANG_STUDIO_BUNDLES:-deb,appimage}"
    LABEL="linux-x86_64"
    # linuxdeploy is itself an AppImage; run it without FUSE on CI runners.
    export APPIMAGE_EXTRACT_AND_RUN="${APPIMAGE_EXTRACT_AND_RUN:-1}"
    native_libs="$IDE_DIR/src-tauri/resources/native/linux-x86_64"
    if [ -d "$native_libs" ]; then
      export LD_LIBRARY_PATH="$native_libs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    fi
    ;;
  MINGW*|MSYS*|CYGWIN*)
    BUNDLES="${SWALANG_STUDIO_BUNDLES:-nsis}"
    LABEL="windows-x86_64"
    ;;
  Darwin*)
    BUNDLES="${SWALANG_STUDIO_BUNDLES:-dmg,app}"
    if [ "$(uname -m)" = "arm64" ]; then LABEL="macos-arm64"; else LABEL="macos-x86_64"; fi
    ;;
  *)
    echo "unsupported host: $(uname -s)" >&2
    exit 1
    ;;
esac

mkdir -p "$OUT_DIR"
echo "==> Swalang Studio $VERSION ($BUNDLES)"
(cd "$IDE_DIR" && npm run tauri build -- --bundles "$BUNDLES")

bundle_dir="$IDE_DIR/src-tauri/target/release/bundle"
case "$LABEL" in
  linux-*)
    case ",$BUNDLES," in
      *,deb,*) cp "$(ls -t "$bundle_dir"/deb/*.deb | head -n1)" "$OUT_DIR/swalang-studio-${VERSION}-${LABEL}.deb" ;;
    esac
    case ",$BUNDLES," in
      *,appimage,*) cp "$(ls -t "$bundle_dir"/appimage/*.AppImage | head -n1)" "$OUT_DIR/swalang-studio-${VERSION}-${LABEL}.AppImage" ;;
    esac
    ;;
  windows-*)
    cp "$(ls -t "$bundle_dir"/nsis/*-setup.exe | head -n1)" "$OUT_DIR/swalang-studio-${VERSION}-${LABEL}-setup.exe"
    ;;
  macos-*)
    case ",$BUNDLES," in
      *,dmg,*) cp "$(ls -t "$bundle_dir"/dmg/*.dmg | head -n1)" "$OUT_DIR/swalang-studio-${VERSION}-${LABEL}.dmg" ;;
    esac
    case ",$BUNDLES," in
      *,app,*) (cd "$bundle_dir"/macos && tar -czf "$OUT_DIR/swalang-studio-${VERSION}-${LABEL}.app.tar.gz" ./*.app) ;;
    esac
    ;;
esac

echo "==> installer artifacts"
ls -lh "$OUT_DIR"/swalang-studio-* 2>/dev/null || true
