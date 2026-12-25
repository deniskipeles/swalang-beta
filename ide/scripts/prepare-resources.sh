#!/usr/bin/env bash
# Build the Swalang runtimes and copy everything the IDE bundles into
# src-tauri/resources/. Idempotent: safe to re-run after changing the Go code.
set -euo pipefail

IDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$IDE_DIR/.." && pwd)"
RES="$IDE_DIR/src-tauri/resources"
GO_BIN="${GO:-$(command -v go || true)}"
if [[ -z "$GO_BIN" || ! -x "$GO_BIN" ]]; then
  echo "go toolchain not found; set GO=/path/to/go" >&2
  exit 1
fi

echo "==> keywords table"
python3 "$IDE_DIR/scripts/gen-keywords.py"

echo "==> swalang runtimes ($("$GO_BIN" version))"
mkdir -p "$RES/runtime"
for lang in en sw; do
  for engine in interpreter vm; do
    out="$RES/runtime/$lang/$engine/swalang"
    mkdir -p "$(dirname "$out")"
    CGO_ENABLED="${CGO_ENABLED:-1}" "$GO_BIN" build -tags="$lang" -trimpath -ldflags="-s -w" \
      -o "$out" "$REPO_ROOT/cmd/$engine"
    chmod +x "$out"
    echo "    $out"
  done
done

echo "==> swalang language servers"
for lang in en sw; do
  out="$RES/runtime/$lang/lsp/swalang-lsp"
  mkdir -p "$(dirname "$out")"
  CGO_ENABLED=0 "$GO_BIN" build -tags="$lang" -trimpath -ldflags="-s -w" \
    -o "$out" "$REPO_ROOT/cmd/lsp"
  chmod +x "$out"
  echo "    $out"
done

echo "==> stdlib, docs, examples"
rm -rf "$RES/stdlib" "$RES/maktaba_sanifu" "$RES/docs" "$RES/examples"
cp -r "$REPO_ROOT/stdlib" "$RES/stdlib"
cp -r "$REPO_ROOT/maktaba_sanifu" "$RES/maktaba_sanifu"
cp -r "$REPO_ROOT/docs" "$RES/docs"
cp -r "$REPO_ROOT/examples" "$RES/examples"
find "$RES" -name '__pycache__' -type d -prune -exec rm -rf {} +

echo "==> manifest"
python3 - "$RES" "$REPO_ROOT" <<'PY'
import hashlib, json, subprocess, sys, datetime
from pathlib import Path

res, repo = Path(sys.argv[1]), Path(sys.argv[2])
try:
    go = subprocess.run(["go", "version"], capture_output=True, text=True, check=True).stdout.strip()
except Exception:
    go = "unknown"
try:
    version = subprocess.run(["git", "-C", str(repo), "describe", "--tags", "--always", "--dirty"],
                             capture_output=True, text=True, check=True).stdout.strip()
except Exception:
    version = "unknown"

runtimes = []
for path in sorted(res.glob("runtime/*/*/swalang")):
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

du -sh "$RES"
