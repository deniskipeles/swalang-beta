# Build and run

## Toolchain

* Go **1.23.x** (`go.mod` declares `go 1.23.0` and `toolchain go1.23.10`).
* A C toolchain plus libffi headers for the `ffi` package.
  `scripts/setup/cross-compile-libffi.sh` produces the static libffi used for
  release builds.
* Optional: `zig` (`scripts/setup/install-zig.sh`) for the glibc-2.17 cross
  builds, and `cmake`/`make` for the native libraries in `bin/<platform>/`.

If your Go lives outside `PATH`:

```bash
export PATH="$HOME/tools/go/bin:$PATH"
go version   # go1.23.10
```

## Build tags are mandatory

`internal/constants` contains only tagged files, so **every** build and test
command needs `-tags=en` or `-tags=sw`:

```bash
go build ./cmd/interpreter            # fails: build constraints exclude all Go files
go build -tags=en ./cmd/interpreter   # English keywords + messages
go build -tags=sw ./cmd/interpreter   # Swahili keywords + messages
```

The tag also selects the keyword table, so a `sw` binary cannot parse `def` and
an `en` binary cannot parse `fafanua`. Standard-library files in `stdlib/` are
written in English and are only usable from `en` builds.

## Binaries

| Command | What it is |
| --- | --- |
| `cmd/interpreter` | Tree-walking interpreter and REPL. This is the `swalang` binary. |
| `cmd/vm` | Bytecode compiler + VM, no REPL. Useful for A/B-ing semantics. |
| `cmd/lsp` | Language server over stdio (`swalang-lsp`). |
| `cmd/set-swalang` | Interactive helper that appends the Swalang directory to `PATH` (`~/.bash_profile`, `~/.zshrc`, `~/.profile`; `setx` + user `PATH` on Windows). |
| `cmd/wasm` | `js/wasm` build of the interpreter for the browser playground. |

```bash
# Interpreter (en) into ./bin, as scripts/build-interpreter.sh does
go build -tags=en -o bin/swalang ./cmd/interpreter

# Swahili variant next to it
go build -tags=sw -o bin/swalang-sw ./cmd/interpreter

# Bytecode VM and tooling
go build -tags=en -o /tmp/swalang-vm   ./cmd/vm
go build -tags=en -o bin/swalang-lsp   ./cmd/lsp
go build -tags=en -o bin/set-swalang   ./cmd/set-swalang

# Browser build
GOOS=js GOARCH=wasm go build -tags=en -o swalang.wasm ./cmd/wasm
```

The full release path (native libs, installers, per-language, per-flavour
archives) is `scripts/build-release.sh`; see
[../language-maintainance/release-process.md](../language-maintainance/release-process.md).

## Running programs

```bash
./bin/swalang examples/en/01_hello_world.py          # script
./bin/swalang                                        # REPL (Ctrl+D to exit)
./bin/swalang -m orm                                 # run a module as __main__
./bin/swalang get install orm                        # install a bundled module
./bin/swalang script.py arg1 arg2                    # argv is visible via sys.argv
```

Exit codes: `0` success, `1` parse/compile/runtime error (a traceback is printed
to stderr), `2` bad `-m` usage.

## Environment variables

| Variable | Used by | Meaning |
| --- | --- | --- |
| `SWALANG_STDLIB_PATH` | import resolution | Root of the pure-Swalang stdlib. Set it when running from a source checkout: `SWALANG_STDLIB_PATH=$PWD/stdlib`. |
| `SWALANG_PLUGIN_PATH` | import resolution | Extra directory searched for native plugins (`*.so` / `*.dll`). |
| `SWALANG_PREFIX` | installers | Installation prefix used by the generated `install.sh` / `install.bat`. |
| `SDL_VIDEODRIVER=dummy` | `stdlib/sdl2`, `stdlib/lvgl` | Headless mode for GUI smoke tests. |
| `SWALANG_VERSION`, `SWALANG_LANGS`, `SWALANG_FLAVOURS`, `SWALANG_PLATFORMS` | `scripts/build-release.sh` | Release matrix overrides. |

A typical source-tree invocation:

```bash
SDL_VIDEODRIVER=dummy SWALANG_STDLIB_PATH=$PWD/stdlib ./bin/swalang script.py
```

## Native libraries

Shared libraries are built into `bin/<platform>/<name>/`, e.g.
`bin/x86_64-linux/sdl2/libSDL2-2.0.so.0`. Swalang code reaches them through
`_ffi.load_library(...)`; nothing links them at build time. Build them with:

```bash
scripts/build-shared-libs.sh   # sqlite, zlib, zstd, lzma, pcre2, mongoose, ...
scripts/build-ui-libs.sh       # sdl2, lvgl, nuklear
scripts/build-game-libs.sh     # cglm, miniaudio, box2d, jolt, bullet
scripts/build-math-libs.sh     # blis
```

## Common build failures

| Symptom | Cause |
| --- | --- |
| `build constraints exclude all Go files` | Missing `-tags=en` / `-tags=sw`. |
| `undefined: constants.SomeName` | A constant exists in one language file but not the other. Run `go test -tags=en ./tests/constants/` (see [testing.md](testing.md)). |
| `undefined: constants.BuiltinsCollectionsRangeArgErrorKosa la Aina` | A previous search/replace mangled identifiers in a `*_sw.go`. Regenerate from `*_en.go` (see [localisation.md](../language-maintainance/localisation.md)). |
| `cannot find -lffi` | libffi headers/library missing; run `scripts/setup/cross-compile-libffi.sh`. |
| `no required module provides package ...` | Run `go mod download`; `3rd-party/` needs `git submodule update --init --recursive`. |
