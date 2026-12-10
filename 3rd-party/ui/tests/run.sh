#!/usr/bin/env bash
# Run the UI smoke test against the interpreter in this repository.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
BIN="${SWALANG_BIN:-$ROOT/bin/swalang}"
TMP="$(mktemp -d "$ROOT/.ui-smoke-XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cp -R "$ROOT/3rd-party/ui" "$TMP/ui"
cp "$ROOT/3rd-party/ui/tests/smoke.py" "$TMP/smoke.py"

cd "$ROOT"
SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}" \
SWALANG_STDLIB_PATH="${SWALANG_STDLIB_PATH:-$ROOT/stdlib}" \
    "$BIN" "$TMP/smoke.py"
