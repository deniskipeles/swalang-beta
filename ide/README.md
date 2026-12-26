# Swalang Studio

A desktop IDE for the [Swalang](../README.md) language, built with Tauri 2, React
and Monaco. It ships the language runtime inside the app, so it runs offline and
does not need a Go toolchain on the user's machine.

Bundled payload:

| What | Where (source) | Where (installed) |
| --- | --- | --- |
| Interpreter + VM, English keywords | `internal/`, tags `en` | `runtime/en/{interpreter,vm}/swalang` |
| Interpreter + VM, Swahili keywords | `internal/`, tags `sw` | `runtime/sw/{interpreter,vm}/swalang` |
| Standard library, English | `stdlib/` | `stdlib/` |
| Standard library, Swahili | `maktaba_sanifu/` | `maktaba_sanifu/` |
| Documentation | `docs/` | `docs/` |
| Example programs | `examples/` | `examples/` |
| Language servers, English and Swahili | `internal/lsp`, tags `en`/`sw` | `runtime/{en,sw}/lsp/swalang-lsp` |

## Features

- Monaco editor with a Swalang grammar derived from the lexer constants of both
  keyword sets, so English and Swahili files highlight identically.
- Real language server, the same `swalang-lsp` that the VS Code extension uses,
  speaking JSON-RPC over stdio to a Rust client. Diagnostics arrive as you type
  (debounced), and completion, hover, go to definition, references, document
  highlights, document/workspace symbols and rename are served by the server for
  the selected dialect. The status bar shows whether the server is up.
- Integrated terminal: a real PTY (`portable-pty`) running the user's shell in the
  project folder, rendered with xterm.js. ``Ctrl+` `` toggles the panel; the
  terminal keeps running while you edit and can be restarted or cleared.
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
  create and open files, `F1` or the **Swalang Docs** toolbar button opens the
  bundled documentation.
- `swalang-studio path/to/app.py` opens that file on startup, which makes the app
  usable as a file-association target.
- Both `.py` and `.sw`/`.swa` files can be opened and saved. The bundled
  examples sidebar lists both English and Swahili programs.

## Requirements

- Go 1.23+ (to build the runtimes) and a C toolchain: the runtimes use cgo.
- Rust 1.92+ and the Tauri system dependencies. On Debian/Ubuntu:
  `libgtk-3-dev libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev
  patchelf libxdo-dev file`. On Windows, install the Rust MSVC toolchain and
  WebView2; the Tauri CLI supplies NSIS.
- Node 20+ and npm.

## Quick start

```bash
cd ide
npm install
npm run resources      # builds four runtimes + two LSPs, copies both stdlibs/docs/examples
npm run tauri dev      # hot-reloading desktop app
```

`npm run resources` is idempotent; re-run it after changing Go code or docs.

Build an installable package:

```bash
npm run installers
```

On Linux this produces `release_artifacts/swalang-studio-<version>-linux-x86_64.deb`
and an AppImage; on Windows it produces a NSIS `*-setup.exe`. The raw Tauri
outputs remain under `src-tauri/target/release/bundle/`. macOS packaging is
planned; the same script already accepts `SWALANG_STUDIO_BUNDLES=dmg,app` on a
Mac host.

The release workflow builds the IDE from prebuilt runtime payloads so the
Windows installer is produced on a Windows runner and the Linux packages on
Ubuntu. See `../docs/swalang-dev/ide.md` for the design and packaging matrix.

## Tests

```bash
npm test                        # 50 frontend unit tests (vitest, jsdom)
cd src-tauri && cargo test      # 17 backend unit tests + 16 integration tests
```

The integration tests run the real bundled binaries. `tests/lsp_session.rs`
starts the language server and asserts completion, hover, symbols, Swahili
keywords and published diagnostics; `tests/terminal.rs` drives a PTY through
`bash -l` (echo, working directory, exit code, resize, close).
`tests/runtimes.rs` covers the runtimes: all four variants print hello in their own language, the interpreter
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
│   ├── lib/lsp.ts             # Monaco providers over the Rust LSP bridge
│   ├── lib/lspProtocol.ts     # LSP <-> Monaco conversions (unit tested)
│   ├── lib/output.ts          # ANSI stripping, line merging, error extraction
│   ├── lib/docs.ts            # doc sections, link rewriting, outline
│   └── components/            # toolbar, editor, output, terminal, explorer, docs, examples
└── src-tauri/
    ├── src/resources.rs       # locates the bundle, reports the four runtimes
    ├── src/runner.rs          # spawns a runtime, streams output over a Channel
    ├── src/fsapi.rs           # project folder, guarded file IO, scratch buffers
    ├── src/docs.rs            # docs index, page loading, search
    ├── src/examples.rs        # bundled example index
    ├── src/lsp.rs             # JSON-RPC client over stdio (Content-Length framing)
    ├── src/lsp_bridge.rs      # document sync, diagnostics channel, Tauri commands
    ├── src/terminal.rs        # PTY sessions streamed over a Channel
    ├── tests/runtimes.rs      # end-to-end tests against the real binaries
    ├── tests/lsp_session.rs   # language server over a real pipe
    └── tests/terminal.rs      # shell sessions over a real PTY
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
