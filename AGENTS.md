# Repository Agent Rules

## Keep the interpreter standalone

The Swalang interpreter and its standard library must remain standalone. Do not
introduce a runtime dependency on an external program or on Python's standard
library.

- Do not call `python`, `python3`, `curl`, `wget`, `git`, `unzip`, `zip`, or
  any other external process from Go code or from files under `stdlib/`.
- Do not use `os.system`, shell pipelines, or subprocess wrappers to perform
  work that belongs in the interpreter.
- Use the existing Swalang modules and FFI wrappers instead:
  - networking: `stdlib/http`
  - ZIP/DEFLATE and checksums: `stdlib/zlib`
  - filesystem and paths: `stdlib/os`
  - JSON: `stdlib/json` / `stdlib/cjson`
  - compression: `stdlib/zstd`, `stdlib/lzma`, `stdlib/zlib`
- If a required C capability is missing, extend the existing wrapper (for
  example `stdlib/zlib/__init__.py`) rather than shelling out to another
  tool.
- External tools are acceptable only for local development fixtures and
  tests, never in the shipped interpreter or standard library code paths.

## Build and test

```sh
export PATH=$HOME/tools/go/bin:$PATH
go build -tags=en ./...
go build -tags=sw ./...
go test -tags=en ./tests/...
go test -tags=sw ./tests/...
SWALANG_STDLIB_PATH=$PWD/stdlib ./bin/swalang <file>
```

VM integration coverage lives in `tests/vm` (separate `en` and `sw`
files). Magic-method lookups in the VM must use `constants.Dunder*`
rather than hardcoded English names so the `sw` build resolves
`__anza__`, `__maneno__`, and friends correctly.

## Swahili standard library (`maktaba_sanifu/`)

`stdlib/` is the English source of truth. `maktaba_sanifu/` is its Swahili
translation: every `.py` becomes `.sw` and `__init__.py` becomes
`__anza__.sw`. The `sw` build resolves `maktaba_sanifu/` automatically;
`SWALANG_STDLIB_PATH` can point at it when running from a source checkout.

- Regenerate with `python3 scripts/gen-sw-stdlib.py` after changing `stdlib/`.
- Do not hand-edit generated files; update the generator instead.
- Keep module-level protocols identical across both trees (module names,
  native-library paths, and `*English` dunder twins). Public API names and
  builtin method names are Swahili in `maktaba_sanifu/`; English aliases stay
  available for compatibility.
- English method names resolve through
  `internal/object/attribute_aliases_sw.go`; add new Swahili names there and
  to `scripts/gen-sw-stdlib.py` so generated code uses them.

Commit and push all completed changes.

## Swalang Studio (`ide/`)

`ide/` is a Tauri 2 desktop IDE (`swalang-studio`) that bundles all four
runtimes, both language servers (`swalang-lsp` for `en` and `sw`), `stdlib/`,
`maktaba_sanifu/`, `docs/`, and `examples/`.

- `npm install && npm run resources` rebuilds `runtime/{en,sw}/{interpreter,vm}`
  with `go build -tags`, copies the payloads (including `maktaba_sanifu/`) into
  `src-tauri/resources/`, and writes `runtime-manifest.json`. Re-run it after
  changing Go code or docs. Pass `--target windows/amd64 --out <dir>` to
  `scripts/prepare-resources.sh` to cross-build a payload for another platform.
- `npm run tauri dev` for the hot-reloading app. `npm run installers` produces a
  `.deb` and AppImage on Linux, or a NSIS `.exe` on Windows, and copies them to
  `release_artifacts/`. Raw Tauri output stays under
  `src-tauri/target/release/bundle/`.
- The release workflow builds IDE resources once on Linux, then packages them in
  `studio-linux` and `studio-windows` jobs. `ide/scripts/set-version.py` syncs
  the release version across npm, Tauri, and Cargo metadata.
- Tests: `npm test` (vitest, frontend logic), `npm run test:rust`
  (`cargo test`: command unit tests plus `src-tauri/tests/runtimes.rs`, which
  executes the four real binaries and compares interpreter/VM output). Set
  `SWALANG_REQUIRE_RUNTIMES=1` to fail instead of skipping when the bundle is
  absent.
- `ide/scripts/gen-keywords.py` regenerates `src/lib/keywords.generated.ts`
  from `internal/constants/keywords_{en,sw}.go` and `builtins_{en,sw}.go`, so
  editor highlighting follows the lexer tables, including Swahili builtin names
  such as `andika`, `urefu`, and `pengo`.
- The editor talks to the bundled `swalang-lsp` through `src-tauri/src/lsp.rs`
  (JSON-RPC over stdio, Content-Length framing) and `lsp_bridge.rs` (document
  sync, diagnostics channel, Tauri commands); Monaco providers live in
  `src/lib/lsp.ts`, and the LSP<->Monaco conversions in `src/lib/lspProtocol.ts`
  are unit tested without importing Monaco.
- The integrated terminal (`src-tauri/src/terminal.rs`) uses `portable-pty` and
  streams through a Tauri `Channel`; the UI is xterm.js in
  `src/components/TerminalPane.tsx`. Panel tabs are Output/Terminal, `Ctrl+` `
  toggles them.
- Verification without a display server: `Xvfb :99` + `xdotool key` reaches the
  webview (pointer events are dropped, so click-driven flows cannot be tested),
  `import -window <id>` + `tesseract` reads the rendered UI, and the app takes a
  file argument (`swalang-studio path/to/app.py`) so a document opens on startup
  and the LSP can be observed with `pgrep -af swalang-lsp`.
- Generated artifacts (`src-tauri/resources/`, `dist/`, `src-tauri/target/`) are
  git-ignored; never commit binaries.

## Release packaging

- Run `scripts/build-release.sh` on Linux to produce Linux and Windows
  packages, and on macOS with `SWALANG_NATIVE=1` for macOS packages.
- Default flavours are `minimal`, `core`, and `full`; default languages are
  `en` and `sw`.
- `build-shared-libs.sh` cross-compiles Linux and Windows libraries with Zig.
- `build-ui-libs.sh` builds Linux libraries with the host compiler (host glibc),
  Windows libraries with Zig, and macOS libraries with the host compiler when
  `SWALANG_NATIVE=1`.
- Keep UI libraries in `bin/<platform>/{sdl2,lvgl,nuklear}`. The `full`
  flavour copies them; `core` deliberately excludes them.
- Release artifacts go to `release_artifacts/` and include `.deb`, `.tar.gz`,
  `.zip`, `.exe`, and `.pkg` variants as appropriate.

## Docker images

- `Dockerfile` builds `linux/amd64` images with `SWALANG_LANG=en|sw` and
  `SWALANG_FLAVOUR=minimal|core|full`. It copies native libraries from
  `bin/x86_64-linux`; an absent directory is allowed.
- `scripts/build-docker.sh` builds the full language/flavour matrix and tags
  `<repo>:<version>-<lang>-<flavour>` plus moving tags. Set
  `SWALANG_DOCKER_PUSH=1` to push with buildx.
- `docker-compose.yml` exposes one service per flavour. Use
  `SWALANG_LANG=sw SWALANG_STDLIB_DIR=maktaba_sanifu` for the Swahili images.
- `.github/workflows/docker.yaml` builds the native libraries, then publishes
  the images to GHCR on version tags.
- Keep `SWALANG_STDLIB_PATH` and `LD_LIBRARY_PATH` working for both languages;
  images run with `/opt/swalang` as the working directory.

## Bundled third-party modules

- `modules/bliss/` is a pure-Swalang machine-learning toolkit (matrices,
  preprocessing, metrics, linear/KNN/naive-Bayes/MLP models, k-means,
  datasets, cross-validation).
- `modules/orm/` is a pure-Swalang ORM backed by `sqlite` (models, typed
  fields, foreign keys, query sets, filters, transactions).
- Module tests live in `tests/external/{bliss,orm}_module_test.go` and
  `tests/vm/modules_test.go`. The VM tests set `SWALANGPATH` to the project
  `modules/` directory.
- Keep these modules compatible with both the interpreter and the VM:
  - Do not use scientific-notation literals (`1e-9`); the lexer does not
    support them. Write `0.000000001` or `float("inf")`.
  - Avoid `self.__class__` and `cls.__name__`; the VM class object has no
    `__name__`. Use `type(self)` and the `_class_name()` helper in `orm`.
  - Dict iteration order is not stable in the VM. Sort by an explicit
    sequence number (as `orm.Field` does) instead of relying on `_fields`
    insertion order.
  - The VM's `with` implementation calls `__exit__(None, None, None)` even
    when the body raises. Use explicit `begin()` / `commit()` / `rollback()`
    for transaction tests that must run on both engines.

## Third-party recipes and UI toolkit

- `3rd-party/blis/build.sh` downloads BLIS and builds shared libraries into
  `bin/<platform>/blis`; no compiled artifacts are committed.
- `3rd-party/orm/build.sh` downloads SQLite, builds it into
  `bin/<platform>/sqlite3`, and installs the pure-Swalang `orm` module.
  `3rd-party/orm/install.sh` installs only the module.
- `3rd-party/bliss/install.sh` installs the pure-Swalang `bliss` module.
- `3rd-party/ui/` is a declarative UI toolkit over `lvgl` and `sdl2`.
  Install it with `3rd-party/ui/install.sh`; run its headless smoke test with
  `3rd-party/ui/tests/run.sh` (uses `SDL_VIDEODRIVER=dummy`).
- `Styles` objects are lazy and may be created before `lvgl.init()`.  Avoid
  wrapping chained style calls in multi-line parentheses; Swalang parses that
  as a tuple.
- LVGL getters return Swalang strings, not bytes; use the `_text_value` helper
  in `stdlib/lvgl/__init__.py` rather than calling `.decode()` directly.

## Localisation of `internal/constants` (en / sw builds)

- `*_en.go` is the source of truth. Every `*_sw.go` must declare **exactly the
  same Go identifiers in the same order**; only string *values* change.
- Never run a search/replace over an `_sw.go` file: it also rewrites
  identifiers (`...TypeError`, `...ImportError`, `...SyntaxError`) and breaks
  `go build -tags sw`. Regenerate from `_en.go` instead, substituting values by
  identifier.
- Values that are protocol, not prose, stay identical to `_en.go`: opcode and
  object-type tags, token-type names, codec names, C/FFI type names, library
  paths, HTTP header/attribute names, and the `*English` dunder variants.
  Builtin method names are translated in `_sw.go` (`append` -> `ongeza`,
  `split` -> `gawa`); English names remain available through the alias map.
- Check any change with: identical identifier list per file, identical
  non-assignment lines, identical `%` verb multiset per constant, and no
  English prose left in values.
- `internal/vm`, `internal/lsp` and `internal/compiler` still hardcode English
  dunders (`__init__`, `__enter__`, `__exit__`, `__contains__`, `self`), while
  `internal/object` reads them from constants. That mismatch predates the
  localisation work and is the next thing to unify for the `sw` build.
