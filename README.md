# Swalang

Swalang is a lightweight, Python-like programming language implemented in Go. It is designed for simplicity, ease of use, and seamless integration with C libraries through a powerful Foreign Function Interface (FFI).

## Features

- **Pythonic Syntax:** Familiar and clean syntax, making it easy to learn and write.
- **Async/Await:** Built-in support for asynchronous programming and cooperative multitasking.
- **Powerful FFI:** Call functions in shared libraries (.so, .dll, .dylib) directly from Swalang.
- **Standard Library:** Includes wrappers for popular C libraries like SDL2, LVGL, SQLite, Mongoose, and more.
- **Bundled Swalang Modules:** Pure-Swalang machine learning (`bliss`) and ORM (`orm`) modules.
- **Object-Oriented:** Supports classes, inheritance, and Python-style dunder methods.

## Documentation

Comprehensive documentation can be found in the [docs/](docs/) directory:

- [Introduction](docs/introduction.md)
- [Installation & Setup](docs/installation.md)
- [Syntax Guide](docs/syntax.md)
- [Async & Concurrency](docs/async_concurrency.md)
- [FFI Guide](docs/ffi_guide.md)
- [Standard Library Reference](docs/stdlib_reference.md)
- [GUI Development](docs/gui_development.md)
- [Web Services](docs/web_services.md)
- [Data Persistence](docs/data_persistence.md)
- [Building Applications](docs/building_applications.md)
- [Docker Images](docs/docker.md)
- [Contributing Guide](docs/contributing.md)
- [Developer Docs (internals)](docs/swalang-dev/README.md)
- [Language Maintenance](docs/language-maintainance/README.md)

## Quick Start

### Build the Interpreter

```bash
scripts/setup/install-zig.sh
scripts/build-shared-libs.sh
scripts/build-ui-libs.sh
scripts/build-interpreter.sh
```

To build release archives and installers for every supported platform and
language flavour, run the release script on each host OS:

```bash
# Linux host: builds Linux and Windows artifacts
scripts/build-release.sh

# macOS host: builds macOS artifacts from bin/arm64-darwin
scripts/build-release.sh
```

The artifacts are written to `release_artifacts/`. Each package is produced in
`minimal`, `core`, and `full` flavours, and in both `en` and `sw` language
variants. Linux gets `.deb` plus `.tar.gz`/`.zip`, Windows gets an NSIS `.exe`
plus `.zip`, and macOS gets a `.pkg` plus `.tar.gz`/`.zip`.

Docker images use the same language and flavour matrix:

```bash
scripts/build-docker.sh
docker run --rm swalang:en-minimal /opt/swalang/examples/en/01_hello_world.py
docker run --rm swalang:sw-minimal /opt/swalang/examples/sw/01_hello_world.sw
```

See [Docker Images](docs/docker.md) for tags, native-library requirements, and
publishing.

### Run a Script

```bash
./bin/swalang examples/en/01_hello_world.py
# Swahili build:
./bin/swalang examples/sw/01_hello_world.sw
```

## License

This project is licensed under the MIT License.
