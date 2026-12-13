# Testing

## Layout

| Directory | Contents | Build tag |
| --- | --- | --- |
| `tests/lexer` | Token streams, indentation, f-strings, bytes, error cases. | `en` / `sw` |
| `tests/parser` | AST shape, precedence, error recovery. | `en` / `sw` |
| `tests/interpreter` | Tree-walking semantics, OOP, CLI, stdlib regressions, full programs. | `en` / `sw` |
| `tests/vm` | Bytecode engine, modules, benchmarks. | `en` / `sw` |
| `tests/external` | Native libraries (`sdl2`, `lvgl`, `nuklear`, `orm`, `bliss`, wrappers). | `en` only |
| `tests/constants` | `constants_parity_test.go` (untagged) plus language-specific checks. | none / `sw` |
| `tests/helpers` | `Eval` helper that runs a source string through the interpreter. | none |

Every test file carries an explicit tag, so a run without `-tags` selects no
tests at all:

```bash
go test -tags=en ./tests/...     # English suite + parity test + external suite
go test -tags=sw ./tests/...     # Swahili suite + parity test
```

`tests/external` is deliberately `en`-only: the shared libraries are loaded by
the English stdlib, and several of those tests skip themselves when
`bin/<platform>/<lib>/` is empty, so a plain checkout passes without native
builds.

## The parity test

`tests/constants/constants_parity_test.go` is the guard rail for the two-language
constant files. It globs `internal/constants/*_en.go`, and for each one checks
that the `*_sw.go` twin declares exactly the same identifier set — both
directions:

```go
for name := range enNames {
    if !swNames[name] { t.Errorf("%s declares %s but %s does not", ...) }
}
for name := range swNames {
    if !enNames[name] { t.Errorf("%s declares %s but %s does not", ...) }
}
```

It is untagged, so it runs for both languages. It is the test that catches the
class of breakage where a translation pass rewrites identifiers (see
[localisation.md](../language-maintainance/localisation.md)).

## Running one thing

```bash
go test -tags=en ./tests/interpreter -run TestInterpreterOOP -v
go test -tags=sw ./tests/vm        -run TestSwahili -v
go test -tags=en ./tests/constants -v          # parity only, very fast
go test -tags=en -short ./tests/...            # skips subprocess/HTTP tests
```

## Benchmarks

`tests/vm/benchmark_test.go` holds the engine benchmarks:

```bash
go test -tags=en ./tests/vm -bench . -benchmem -run '^$'
```

Compare tree walking against bytecode on the same source when you touch the
compiler: benchmark numbers that move in opposite directions usually mean the
instruction sequence changed shape (extra `OpPop`, missed local slot, a call that
should have been `OpCallStar`).

## Writing a test

**Interpreter** — use the shared helper, which wires builtins, `sys`, `ffi` and a
fresh environment:

```go
func TestThing(t *testing.T) {
    result := helpers.Eval(t, `
vitu = [1, 2, 3]
vitu.append(4)
vitu
`)
    if result.Inspect() != "[1, 2, 3, 4]" { t.Fatalf("got %s", result.Inspect()) }
}
```

**VM** — `tests/vm/vm_full_test.go` has a local `runVM` that compiles and runs
source, failing on parser or compiler errors:

```go
func TestThing(t *testing.T) {
    runVM(t, `
vitu = [1, 2, 3]
vitu.append(4)
`)
}
```

When the same program must behave identically in both engines, write the case
twice (once in `tests/interpreter`, once in `tests/vm`) rather than sharing the
source through a table — the failure messages stay useful that way.

## Localisation tests

If you add a user-visible string, add a test that asserts on the *constant*, not
the literal:

```go
want := fmt.Sprintf(constants.BuiltinsCollectionsLenArgCountError, 2)
if !strings.Contains(err.Inspect(), want) {
    t.Fatalf("unexpected message: %s", err.Inspect())
}
```

Asserting on an English literal makes the `sw` suite fail for the wrong reason.
For `sw`-specific behaviour, add a `*_sw_test.go` file with `//go:build sw`.
