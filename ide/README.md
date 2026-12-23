# Swalang Studio

A desktop IDE for the [Swalang](../README.md) language, built with Tauri 2, React
and Monaco. It ships the language runtime inside the app, so it runs offline and
does not need a Go toolchain on the user's machine.

Bundled payload:

| What | Where (source) | Where (installed) |
| --- | --- | --- |
| Interpreter + VM, English keywords | `internal/`, tags `en` | `runtime/en/{interpreter,vm}/swalang` |
| Interpreter + VM, Swahili keywords | `internal/`, tags `sw` | `runtime/sw/{interpreter,vm}/swalang` |
| Standard library | `stdlib/` | `stdlib/` |
| Documentation | `docs/` | `docs/` |
| Example programs | `examples/` | `examples/` |

## Features

- Monaco editor with a Swalang grammar derived from the lexer constants of both
  keyword sets, so English and Swahili files highlight identically.
- Swahili/English toggle and interpreter/VM toggle in the toolbar; the runtime is
  chosen per run and examples switch the language automatically.
- Streaming output panel: stdout and stderr are read incrementally (multi-byte
  UTF-8 safe), ANSI escapes are stripped, and error locations become editor
  markers on the reported line.
- Standard input box, Stop button, exit code and duration badges.
- Project explorer with engine-authored file reads and writes restricted to the
  opened folder (or paths the user picked in a dialog).
- Documentation browser with full-text search, table-of-contents, and internal
  link rewriting (`docs/`, `docs/swalang/`, `docs/swalang-dev/`,
  `docs/language-maintainance/`, `docs/stdlib/`).
- Bundled examples sidebar.
- Dark and light themes; `Ctrl+Enter` runs, `Ctrl+S` saves, `Ctrl+N`/`Ctrl+O`
  create and open files.

## Requirements

- Go 1.23+ (to build the runtimes) and a C toolchain: the runtimes use cgo.
- Rust 1.77+ and the Tauri system dependencies: on Debian/Ubuntu
  `libgtk-3-dev libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev
  patchelf libxdo-dev`.
- Node 20+ and npm.

## Quick start

```bash
cd ide
npm install
npm run resources      # builds the four runtimes and copies stdlib/docs/examples
npm run tauri dev      # hot-reloading desktop app
```

`npm run resources` is idempotent; re-run it after changing Go code or docs.

Build an installable package:

```bash
npm run tauri build    # writes src-tauri/target/release/bundle/deb/*.deb
```

## Tests

```bash
npm test                        # 38 frontend unit tests (vitest, jsdom)
cd src-tauri && cargo test      # 12 backend unit tests + 9 runtime integration tests
```

The integration tests in `src-tauri/tests/runtimes.rs` run the real bundled
binaries: all four variants print hello in their own language, the interpreter
and the VM produce identical output on a set of examples, the Swahili runtime
rejects English keywords, errors exit non-zero, stdin reaches `input()`, and the
docs/stdlib/manifest payloads are present with valid digests. They skip with a
notice when the bundle has not been built; set `SWALANG_REQUIRE_RUNTIMES=1` to
fail instead (use that in CI).

`npm run test:all` runs both suites.

## Architecture

```
ide/
├── scripts/
│   ├── prepare-resources.sh   # builds runtimes, copies payloads, writes manifest
│   ├── gen-keywords.py        # regenerates src/lib/keywords.generated.ts from Go constants
│   └── make-icon.py           # draws the app icon (no image libraries needed)
├── src/                       # React + Monaco frontend
│   ├── lib/api.ts             # typed bindings for the Rust commands
│   ├── lib/monaco.ts          # grammar, themes, completions
│   ├── lib/output.ts          # ANSI stripping, line merging, error extraction
│   ├── lib/docs.ts            # doc sections, link rewriting, outline
│   └── components/            # toolbar, editor, output, explorer, docs, examples
└── src-tauri/
    ├── src/resources.rs       # locates the bundle, reports the four runtimes
    ├── src/runner.rs          # spawns a runtime, streams output over a Channel
    ├── src/fsapi.rs           # project folder, guarded file IO, scratch buffers
    ├── src/docs.rs            # docs index, page loading, search
    ├── src/examples.rs        # bundled example index
    └── tests/runtimes.rs      # end-to-end tests against the real binaries
```

The runtime is resolved at startup from, in order: `SWALANG_IDE_RESOURCES`, the
installed resource directory, `src-tauri/resources` (development), or paths next
to the executable. Every run is spawned with `SWALANG_STDLIB_PATH` pointing at the
bundled stdlib and with the script's directory as the working directory, so
relative imports behave like the CLI.

## Known runtime divergences

The IDE drives whichever engine the user selects, so these differences are
visible in the output panel. They are runtime issues, not IDE issues, and the
parity test lists the affected examples explicitly:

- Negative-step slices (`value[::-1]`) return an empty result in the VM.
- Dictionary iteration order follows insertion order in the interpreter; the VM
  iterates differently.
- The VM reports runtime errors as `VM Runtime Error: <class>: <message>` without
  a source line, and rejects undefined names at compile time.
