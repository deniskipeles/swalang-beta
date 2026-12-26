#!/usr/bin/env python3
"""Keep the npm, Tauri and Cargo package versions in sync for a release."""
import json
import re
import sys
from pathlib import Path

if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?", sys.argv[1]):
    raise SystemExit("usage: set-version.py <semver>")
version = sys.argv[1]
ide = Path(__file__).resolve().parent.parent

package = ide / "package.json"
data = json.loads(package.read_text())
data["version"] = version
package.write_text(json.dumps(data, indent=2) + "\n")

lock = ide / "package-lock.json"
data = json.loads(lock.read_text())
data["version"] = version
data.setdefault("packages", {}).setdefault("", {})["version"] = version
lock.write_text(json.dumps(data, indent=2) + "\n")

tauri = ide / "src-tauri" / "tauri.conf.json"
data = json.loads(tauri.read_text())
data["version"] = version
tauri.write_text(json.dumps(data, indent=2) + "\n")

cargo = ide / "src-tauri" / "Cargo.toml"
text = cargo.read_text()
text, count = re.subn(
    r'(?m)^(\[package\][\s\S]*?^version\s*=\s*")[^"]+(")',
    rf"\g<1>{version}\g<2>",
    text,
    count=1,
)
if count != 1:
    raise SystemExit("could not update [package] version in Cargo.toml")
cargo.write_text(text)

cargo_lock = ide / "src-tauri" / "Cargo.lock"
text = cargo_lock.read_text()
text, count = re.subn(
    r'(?m)^(name = "swalang-studio"\nversion = ")[^"]+(")',
    rf"\g<1>{version}\g<2>",
    text,
    count=1,
)
if count != 1:
    raise SystemExit("could not update swalang-studio version in Cargo.lock")
cargo_lock.write_text(text)

print(f"Swalang Studio version set to {version}")
