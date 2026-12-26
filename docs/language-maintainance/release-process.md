# Release process

## Versioning

There is no version file. The version is derived from the git tag:

```bash
VERSION="${SWALANG_VERSION:-$(git describe --tags --always --dirty)}"
VERSION="${VERSION#v}"
```

So a release is "push a tag". Tags are `vMAJOR.MINOR.PATCH`; anything that does
not parse as `X.Y.Z` is replaced by `git describe` output, which means a
non-conforming tag produces artifact names like
`swalang-0.1.0-3-gab12cd-...`. Do not tag with a `-rc` suffix unless you want
that in the file names.

## What a release contains

Two language variants × three flavours, per platform:

* **languages**: `en`, `sw` (`SWALANG_LANGS`)
* **flavours** (`SWALANG_FLAVOURS`):
  * `minimal` — binaries and `stdlib/` only, no native libraries
  * `core` — everything except the UI, game and math libraries
  * `full` — everything in `bin/<platform>/`
* **platforms built in CI**: `linux/amd64`, `windows/amd64`
* **local-only platform**: `darwin/arm64`; macOS CI is disabled until the
  runner toolchain is fixed

Each archive is named `swalang-<version>-<label>-<lang>-<flavour>.<ext>`, where
`label` is `linux-x86_64`, `windows-x86_64` or, for local macOS builds,
`macos-arm64`.

| Platform | Extensions |
| --- | --- |
| Linux | `.tar.gz`, `.zip`, `.deb` |
| Windows | `.zip`, `.exe` (NSIS installer) |
| macOS | `.tar.gz`, `.zip`, `.pkg` (local builds only) |

Every stage directory also gets `install.sh` / `install.bat`, `README.md`,
`LICENSE` (when present) and `examples/<lang>/`.

The release also contains Swalang Studio, which bundles both languages and is
not split by flavour:

| Platform | Installer |
| --- | --- |
| Linux x86_64 | `.deb`, `.AppImage` |
| Windows x86_64 | NSIS `.exe` |
| macOS arm64 | `.dmg` (planned) |

The IDE installers are named
`swalang-studio-<version>-<label>[-setup].<ext>`.

## CI

`.github/workflows/build.yaml` runs on tags `v*` and on manual dispatch:

1. **prepare** — resolves the version from the tag.
2. **linux-windows** — installs system deps, zig, static libffi, native
   libraries and UI libraries, builds the VS Code extension, then runs
   `scripts/build-release.sh` for `linux/amd64 windows/amd64` and both languages.
3. **upload** — matrix over `label × lang × flavour × extension` with
   exclusions (`linux` has no `.exe`, `windows` has no `.tar.gz`/`.deb`), pulling
   from the cached `release_artifacts/`.
4. **studio-resources** — cross-builds the linux/amd64 and windows/amd64
   runtime payloads once on Ubuntu.
5. **studio-linux**, **studio-windows** — package the IDE from those payloads
   and upload `.deb`/AppImage and NSIS installers.
6. **upload-vsix** — uploads the VS Code extension.
7. **publish** — only for tag pushes; concatenates the artifacts, writes
   `checksums.txt` with `sha256sum`, and creates the GitHub Release.

The `macos` and `upload-macos` jobs are commented out in the workflow because
the macOS runner toolchain currently fails and prevents the rest of the release
from completing. Restore both jobs together with the `upload-macos` entry in
`publish.needs` once that build works.

If a build job succeeds but a single matrix entry fails, the release is still
published with the remaining artifacts (`fail-fast: false`). Check the artifact
count before announcing a release: the expected number is
`3 flavours × 2 languages × (3 linux + 2 windows)`, plus the three Studio
installers (`.deb`, AppImage, NSIS `.exe`).

## Local release build

```bash
scripts/setup/install-zig.sh
scripts/setup/cross-compile-libffi.sh
scripts/build-shared-libs.sh
scripts/build-ui-libs.sh

SWALANG_VERSION=0.1.0 scripts/build-release.sh
```

Environment overrides:

| Variable | Default | Effect |
| --- | --- | --- |
| `SWALANG_VERSION` | `git describe` | Version string in artifact names. |
| `SWALANG_OUT` | `release_artifacts` | Output directory. |
| `SWALANG_LANGS` | `en sw` | Languages to package. |
| `SWALANG_FLAVOURS` | `minimal core full` | Flavours to package. |
| `SWALANG_PLATFORMS` | host-dependent | Space-separated `goos/goarch` list. |
| `SWALANG_SKIP_DEPS` | `0` | `1` = fail instead of building libffi when `.deps/` is missing. |
| `SWALANG_NATIVE` | `0` | `1` = build native libraries from source for the host. |

The script skips platforms the host cannot build (`host_can_build`) and warns
instead of failing, so a Linux host produces Linux and Windows artifacts and a
macOS host produces macOS artifacts. CI currently runs only the Linux/Windows
build; macOS packaging is available from a macOS host but is not released from
CI.

## Release checklist

1. `go test -tags=en ./tests/...` and `go test -tags=sw ./tests/...` pass.
2. `go build -tags=en ./cmd/interpreter` and `-tags=sw` both compile (catches
   constants drift that the tests might not exercise).
3. The release notes mention any keyword or message rename — those are
   user-visible breaking changes for scripts, not just cosmetics.
4. Tag: `git tag v0.1.0 && git push origin v0.1.0`.
5. Watch the workflow; confirm `checksums.txt` and the artifact count.
6. Smoke-test one artifact per language: run `swalang examples/en/01_hello_world.py`
   from the unpacked archive with `SWALANG_STDLIB_PATH` pointing at the bundled
   `stdlib/`.

## Common release problems

| Symptom | Cause |
| --- | --- |
| Missing `.deb` or `.exe` | The corresponding upload matrix entry failed; re-run the job. |
| `swalang-<version>-<hash>-...` artifact names | The tag was not `vX.Y.Z`. |
| macOS artifacts absent | Expected: macOS CI is disabled until the runner toolchain is fixed. |
| `minimal` archive contains `lib/` | `copy_native_libs` was bypassed or `bin/<platform>` was empty. |
| Both languages behave like English | `-tags` was lost somewhere; check `build_binaries` and the artifact names. |
