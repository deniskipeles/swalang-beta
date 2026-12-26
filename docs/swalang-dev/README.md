# Swalang internals (developer docs)

These pages are for people changing the Go implementation. If you want to write
Swalang programs, start with [`../introduction.md`](../introduction.md) and
[`../syntax.md`](../syntax.md) instead.

Language-level policy (which words are part of the language, how `en` and `sw`
are kept in step, how releases are cut) lives in
[`../language-maintainance/`](../language-maintainance/README.md).

## Where to start

| Page | Read it when |
| --- | --- |
| [architecture.md](architecture.md) | You need the map: pipeline stages, packages, the two engines. |
| [build-and-run.md](build-and-run.md) | You want a working binary, a script under the debugger, or a wasm build. |
| [object-model.md](object-model.md) | You are touching values, errors, attributes, or the dunder protocol. |
| [extending.md](extending.md) | You are adding a builtin, a method, a native module, or a keyword. |
| [testing.md](testing.md) | You are writing or running tests for any of the above. |
| [ide.md](ide.md) | You are changing Swalang Studio or its installers. |

## The one-minute version

Source text goes through the same front end in every entry point:

```
source → lexer → parser → ast → ┬→ interpreter (tree walking, cmd/interpreter)
                                └→ compiler → Bytecode → vm (cmd/vm)
```

Both back ends consume the same `ast` and the same `object` model, so a feature
is only "done" when it works in both. Values, errors, builtins and native
modules live in `internal/object` and `internal/builtins` and are shared by both
engines; `internal/interpreter` and `internal/vm` only differ in *how* they walk
or execute the program.

Every string a user can see comes from `internal/constants`, which exists in two
mutually exclusive variants selected by build tag:

```bash
go build -tags=en ./cmd/interpreter   # English keywords and messages
go build -tags=sw ./cmd/interpreter   # Swahili keywords and messages
```

There is no default: `internal/constants` has no untagged files, so a build
without `-tags=en` or `-tags=sw` fails with "build constraints exclude all Go
files".

## Ground rules that keep the tree healthy

1. Never hardcode a user-visible string. Add a constant to `*_en.go` and its
   `*_sw.go` twin (see [localisation.md](../language-maintainance/localisation.md)).
2. Never hardcode a keyword or a dunder name. Use `constants.LexerKeyword*` and
   `constants.Dunder*`, otherwise the `sw` build silently stops matching.
3. Prefer a shared helper over a per-engine copy. If `interpreter` and `vm` need
   the same semantics, put it in `internal/object` or `internal/builtins`.
4. Keep the interpreter standalone: it must not shell out to `python`, `curl`,
   `git` or any other process. Native behaviour comes from Go and libffi.
