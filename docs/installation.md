# Installation & Setup

This guide will help you set up the Swalang development environment and build the interpreter from source.

## Prerequisites

- **Go:** Version 1.23 or later.
- **Wget:** To download C library source code.
- **Git:** For cloning the repository.
- **Zig:** Swalang uses `zig cc` as a cross-compiler for its C dependencies.

## Setup Steps

### 1. Install Zig

Swalang provides a script to install the required version of Zig:

```bash
scripts/setup/install-zig.sh
```

### 2. Build Shared Libraries

Download and build the core C libraries (mongoose, mbedtls, pcre2, yyjson, libuv, xz):

```bash
scripts/build-shared-libs.sh
```

### 3. Build UI Libraries

Build the UI-related C libraries (SDL2, LVGL, Nuklear):

```bash
scripts/build-ui-libs.sh
```

On Linux, SDL2 builds against the host X11/Wayland headers. Install
`libx11-dev`, `libxext-dev`, `libxrandr-dev`, `libxkbcommon-dev`, and
`libwayland-dev` (plus `libasound2-dev` for audio) before running this step.

### 4. Build the Swalang Interpreter

Finally, build the Swalang interpreter binary:

```bash
scripts/build-interpreter.sh
```

The resulting binary will be located at `bin/swalang` (or `bin/swalang.exe` on Windows).

### 5. Build Release Archives and Installers

`scripts/build-release.sh` builds installable packages for each supported
platform. Run it on a Linux host for Linux and Windows artifacts, and on a
macOS host for macOS artifacts:

```bash
# Linux host
SWALANG_PLATFORMS="linux/amd64 windows/amd64" scripts/build-release.sh

# macOS host (build the native libraries first)
SWALANG_PLATFORMS="darwin/arm64" scripts/build-release.sh
```

The script builds both language variants (`en` and `sw`) and three installation
flavours by default:

- `minimal` - interpreter, LSP, setup tool, and standard library.
- `core` - adds non-UI native libraries.
- `full` - adds all available native libraries, including SDL2, LVGL, and
  Nuklear.

Artifacts are written to `release_artifacts/`. Linux receives `.deb`,
`.tar.gz`, and `.zip` files, Windows receives an NSIS `.exe` and `.zip`, and
macOS receives a `.pkg`, `.tar.gz`, and `.zip`. Every archive also contains an
`install.sh`, `install.command`, or `install.bat` helper.

GitHub Actions uploads every package file as a separate workflow artifact and
attaches it to the release individually. Downloading the Windows installer does
not pull Linux or macOS archives, and downloading one language/flavour does not
pull the others.

Useful environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `SWALANG_PLATFORMS` | Host-dependent | Space-separated `os/arch` list. |
| `SWALANG_LANGS` | `en sw` | Language build tags. |
| `SWALANG_FLAVOURS` | `minimal core full` | Installation flavours. |
| `SWALANG_OUT` | `release_artifacts` | Output directory. |
| `SWALANG_VERSION` | `git describe` | Package version. |
| `SWALANG_NATIVE` | `0` | Use the host C compiler in the native library scripts. |
| `SWALANG_SKIP_DEPS` | `0` | Skip automatic libffi builds. |

## Docker Images

Docker images are built in the same `en`/`sw` languages and `minimal`, `core`,
and `full` flavours as the release archives:

```bash
scripts/build-docker.sh
docker run --rm swalang:en-minimal /opt/swalang/examples/en/01_hello_world.py
docker run --rm swalang:sw-full /opt/swalang/examples/sw/01_hello_world.sw
```

Set `SWALANG_DOCKER_PUSH=1` and `SWALANG_DOCKER_REPO=ghcr.io/<owner>/swalang`
to publish the matrix. See [Docker Images](docker.md) for tags, native-library
requirements, and Compose usage.

## Verifying the Installation

Run the "Hello World" example to ensure everything is working correctly:

```bash
./bin/swalang examples/en/01_hello_world.py
# Swahili build:
./bin/swalang examples/sw/01_hello_world.sw
```

## Troubleshooting

- **Build Tag Error:** If you are running tests manually using `go test`, ensure you include the `-tags="en"` tag (e.g., `go test -tags="en" ./...`).
- **Missing Shared Libraries:** Ensure the `bin/` directory contains the `.so` or `.dll` files generated during the build steps. The FFI system searches these locations by default.
