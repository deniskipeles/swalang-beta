#!/usr/bin/env bash
# Build the Swalang runtimes and copy everything the IDE bundles into a
# resource directory. Idempotent: safe to re-run after changing the Go code.
#
# By default this targets the host and writes to src-tauri/resources. CI uses
# --target and --out to prepare Linux and Windows payloads from one Linux job;
# pass CC/CXX/CGO_CFLAGS/CGO_LDFLAGS for the cross toolchain.
set -euo pipefail

IDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$IDE_DIR/.." && pwd)"
RES="$IDE_DIR/src-tauri/resources"
TARGET=""
GO_BIN="${GO:-$(command -v go || true)}"

usage() {
  cat <<'USAGE'
usage: prepare-resources.sh [--target <os>/<arch>] [--out <directory>]

  --target  Go target for the runtimes, e.g. linux/amd64 (default: host)
  --out     destination for runtime/, stdlib/, docs/, examples/ and manifest
            (default: ide/src-tauri/resources)

Cross builds honour GO, CC, CXX, CGO_ENABLED, CGO_CFLAGS and CGO_LDFLAGS.
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --target)
      TARGET="${2:?--target needs <os>/<arch>}"
      shift 2
      ;;
    --out)
      RES="${2:?--out needs a directory}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$GO_BIN" || ! -x "$GO_BIN" ]]; then
  echo "go toolchain not found; set GO=/path/to/go" >&2
  exit 1
fi
PYTHON_BIN="${PYTHON:-}"
if [ -z "$PYTHON_BIN" ]; then
  if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN=python3
  elif command -v python >/dev/null 2>&1; then
    PYTHON_BIN=python
  else
    echo "python3 or python is required for the keyword table and resource manifest" >&2
    exit 1
  fi
fi

if [ -z "$TARGET" ]; then
  TARGET="$("$GO_BIN" env GOOS)/$("$GO_BIN" env GOARCH)"
fi
if [[ "$TARGET" != */* ]]; then
  echo "invalid target '$TARGET'; expected <os>/<arch>" >&2
  exit 2
fi

GOOS="${TARGET%/*}"
GOARCH="${TARGET#*/}"
CGO_ENABLED_BUILD="${CGO_ENABLED:-1}"
EXE=""
if [ "$GOOS" = "windows" ]; then
  EXE=".exe"
fi

echo "==> keywords table"
"$PYTHON_BIN" "$IDE_DIR/scripts/gen-keywords.py"

echo "==> swalang runtimes ($("$GO_BIN" version)) for $GOOS/$GOARCH"
mkdir -p "$RES/runtime"
for lang in en sw; do
  for engine in interpreter vm; do
    out="$RES/runtime/$lang/$engine/swalang$EXE"
    mkdir -p "$(dirname "$out")"
    GOOS="$GOOS" GOARCH="$GOARCH" CGO_ENABLED="$CGO_ENABLED_BUILD" \
      "$GO_BIN" build -tags="$lang" -trimpath -ldflags="-s -w" \
      -o "$out" "$REPO_ROOT/cmd/$engine"
    if [ "$GOOS" != "windows" ]; then
      chmod +x "$out"
    fi
    echo "    $out"
  done
done

echo "==> swalang language servers"
for lang in en sw; do
  out="$RES/runtime/$lang/lsp/swalang-lsp$EXE"
  mkdir -p "$(dirname "$out")"
  GOOS="$GOOS" GOARCH="$GOARCH" CGO_ENABLED=0 \
    "$GO_BIN" build -tags="$lang" -trimpath -ldflags="-s -w" \
    -o "$out" "$REPO_ROOT/cmd/lsp"
  if [ "$GOOS" != "windows" ]; then
    chmod +x "$out"
  fi
  echo "    $out"
done

echo "==> stdlib, docs, examples"
rm -rf "$RES/stdlib" "$RES/maktaba_sanifu" "$RES/docs" "$RES/examples"
cp -r "$REPO_ROOT/stdlib" "$RES/stdlib"
cp -r "$REPO_ROOT/maktaba_sanifu" "$RES/maktaba_sanifu"
cp -r "$REPO_ROOT/docs" "$RES/docs"
cp -r "$REPO_ROOT/examples" "$RES/examples"
find "$RES" -name '__pycache__' -type d -prune -exec rm -rf {} +
chmod -R a+rX "$RES"

echo "==> native libraries"
native_src=""
native_label=""
case "$GOOS/$GOARCH" in
  linux/amd64) native_src="x86_64-linux"; native_label="linux-x86_64" ;;
  windows/amd64) native_src="x86_64-windows-gnu"; native_label="windows-x86_64" ;;
  darwin/arm64) native_src="arm64-darwin"; native_label="macos-arm64" ;;
  darwin/amd64) native_src="x86_64-darwin"; native_label="macos-x86_64" ;;
esac
if [ -n "$native_src" ] && [ -d "$REPO_ROOT/bin/$native_src" ]; then
  native_dest="$RES/native/$native_label"
  rm -rf "$native_dest"
  mkdir -p "$native_dest"
  find "$REPO_ROOT/bin/$native_src" \( -type f -o -type l \) \
    \( -name '*.so' -o -name '*.so.*' -o -name '*.dll' -o -name '*.dylib' \) \
    -exec cp -L {} "$native_dest/" \;
  echo "    $native_dest"
else
  echo "    no native libraries under bin/${native_src:-$GOOS-$GOARCH}; the runtime will rely on system libraries"
fi

echo "==> manifest"
"$PYTHON_BIN" - "$RES" "$REPO_ROOT" "$GO_BIN" "${SWALANG_VERSION:-}" <<'PY'
import hashlib, json, subprocess, sys, datetime
from pathlib import Path

res, repo, go_bin = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
release_version = sys.argv[4] if len(sys.argv) > 4 else ""
try:
    go = subprocess.run([go_bin, "version"], capture_output=True, text=True, check=True).stdout.strip()
except Exception:
    go = "unknown"
if release_version:
    version = release_version
else:
    try:
        version = subprocess.run(["git", "-C", str(repo), "describe", "--tags", "--always", "--dirty"],
                                 capture_output=True, text=True, check=True).stdout.strip()
    except Exception:
        version = "unknown"

runtimes = []
for engine in ("interpreter", "vm"):
    for path in sorted(res.glob(f"runtime/*/{engine}/swalang*")):
        if not path.is_file():
            continue
        rel = path.relative_to(res)
        runtimes.append({
            "language": rel.parts[1],
            "engine": rel.parts[2],
            "file": rel.as_posix(),
            "size": path.stat().st_size,
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        })

servers = []
for path in sorted(res.glob("runtime/*/lsp/swalang-lsp*")):
    if not path.is_file():
        continue
    rel = path.relative_to(res)
    servers.append({
        "language": rel.parts[1],
        "file": rel.as_posix(),
        "size": path.stat().st_size,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
    })

manifest = {
    "product": "Swalang Studio",
    "swalangVersion": version,
    "builtAt": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "goVersion": go,
    "runtimes": runtimes,
    "languageServers": servers,
}
(res / "runtime-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
print(f"    {len(runtimes)} runtimes, {len(servers)} language servers, version {version}")
PY

du -sh "$RES" 2>/dev/null || true
