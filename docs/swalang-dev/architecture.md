# Architecture

Swalang is a single Go module (`github.com/deniskipeles/swalang`) with a shared
front end, a shared object model, and two interchangeable back ends.

## Pipeline

```
             ┌──────────────┐   ┌──────────────┐   ┌───────────┐
 source ────▶│  internal/   │──▶│  internal/   │──▶│ internal/ │
 (UTF-8)     │   lexer      │   │   parser     │   │    ast    │
             └──────────────┘   └──────────────┘   └─────┬─────┘
                                                         │
                        ┌────────────────────────────────┴───────────────────┐
                        │                                                    │
                 ┌──────▼────────────┐                             ┌─────────▼─────────┐
                 │ internal/         │                             │ internal/vm       │
                 │ interpreter       │                             │ Compiler→Bytecode │
                 │ (tree walking)    │                             │ + VM              │
                 └──────┬────────────┘                             └─────────┬─────────┘
                        │                                                    │
                        └───────────────┬────────────────────────────────────┘
                                        │
                              ┌─────────▼─────────┐
                              │ internal/object   │  values, classes,
                              │ internal/builtins │  errors, builtins
                              └───────────────────┘
```

`lexer` is hand written and indentation sensitive: it emits `INDENT` / `DEDENT`
tokens, which is why the parser can treat blocks like statements rather than
needing a separate grammar layer. `parser` is a Pratt parser (prefix, infix and
postfix parse functions) and accumulates recoverable errors in `p.Errors()`.

## Packages

| Package | Responsibility |
| --- | --- |
| `internal/constants` | Every user-visible string, keyword, dunder, opcode name and message. Split into `*_en.go` / `*_sw.go` behind the `en` / `sw` build tags. |
| `internal/lexer` | Tokens, keyword table, indentation handling, string/bytes/f-string scanning. |
| `internal/parser` | AST construction, precedence, error recovery. |
| `internal/ast` | Node types and `String()` / `TokenLiteral()` round-tripping. |
| `internal/object` | Runtime values (`Object`), `Environment`, classes/instances, exceptions, iterators, files, modules, pointers, attribute and dunder dispatch. |
| `internal/builtins` | The global builtin table (`builtins.Builtins`), one file per area (collections, math, io, object, string, types, iter, fstring, debug). |
| `internal/interpreter` | Tree-walking evaluator: `Eval(node, ctx)`, statement and expression evaluation, module loading, REPL support. |
| `internal/vm` | Bytecode compiler, instruction set, `VM.Run()`, call frames, generators, closures, module execution. |
| `internal/stdlib/{sys,platform,ffi,importlib}` | Native (Go) modules injected into the interpreter: `sys`, `_ffi`, platform/dynamic loading, `swalang_importlib`. |
| `internal/asyncruntime` | Cooperative scheduler and event loop used by `asyncio`-style code. |
| `internal/lsp` | Language server: document store, analysis, completions, hover, rename, diagnostics. |
| `stdlib/` | Pure-Swalang standard library (`asyncio`, `json`, `http`, `sdl2`, `lvgl`, `sqlite`, `zlib`, …), loaded from `SWALANG_STDLIB_PATH`. |
| `modules/` | Bundled pure-Swalang packages (`bliss`, `orm`). |

## The two back ends

Both take an `*ast.Program` and produce an `object.Object`.

**Tree walking** (`cmd/interpreter`, also `cmd/wasm`):

```go
l := lexer.New(source)
p := parser.New(l)
program := p.ParseProgram()          // check p.Errors()
ctx := interpreter.NewInterpreterContext(...)
result := interpreter.Eval(program, ctx)
```

This path keeps interpreter-only values in play: `RETURN_VALUE`, `BREAK`,
`CONTINUE`, `YieldValue`. It is the reference implementation for semantics.

**Bytecode** (`cmd/vm`):

```go
comp := vm.NewCompiler()
comp.Compile(program)
bytecode := comp.Bytecode()          // Instructions + Constants + GlobalNames
machine := vm.NewVM(bytecode)
machine.Run()
```

The compiler resolves scopes up front (`predeclareGlobals`, symbol table, free
variables) and emits instructions with fixed operand widths (uint8/uint16).
`OpSetLocal`, `OpGetParentLocal`, `OpCall`, `OpCallStar`, `OpCallStarKw`,
`OpBuildClass`, `OpForIter`, `OpPushExceptionHandler` and friends are the
interesting ones when you debug a mismatch.

Because both back ends share `object`, `builtins` and `constants`, a change to a
builtin or an error message lands in both engines at once. A change to control
flow or scoping has to be made twice — once in `internal/interpreter`, once in
`internal/vm` (compiler *and* VM).

## Execution contexts

`object.ExecutionContext` is the seam that lets shared code (builtins, object
methods) call back into whichever engine is running:

```go
type ExecutionContext interface {
    Execute(callable Object, args ...Object) Object
    EvaluateASTNode(node ast.Node, env *Environment) Object
    GetAsyncRuntime() AsyncRuntimeAPI
    GetCurrentEnvironment() *Environment
    NewChildContext(env *Environment) ExecutionContext
    // ...
}
```

`internal/interpreter` and `internal/vm` each implement it. If a builtin needs to
call user code (`__len__`, a comparator, a context manager), it goes through this
interface, never through a concrete engine type.

## Modules and imports

`import` first consults the native module registry (`sys`, `_ffi`,
`swalang_importlib`), then tries to load a Go plugin from `SWALANG_PLUGIN_PATH`
(a plugin registers itself, so the registry is checked again). Only then does it
look for a source file, in this order: the stdlib root (`SWALANG_STDLIB_PATH`,
else `stdlib` or `maktaba_sanifu` next to the executable, `./stdlib` or
`./maktaba_sanifu`, `lib/stdlib` or `lib/maktaba_sanifu`, `internal/stdlib` or
`internal/maktaba_sanifu`), `modules/` (installed third-party packages), `lib/`
(project modules), the directory of the current script, and the working
directory. The `en` build resolves `.py` files; the `sw` build resolves `.sw`
files.

Pure-Swalang modules are lexed and parsed at import time by
`internal/interpreter`'s dynamic loader, which also sets `__jina__` / `__faili__`
(and the `*English` twins) in the module environment.

## Native boundary

`internal/stdlib/ffi` wraps libffi: primitive and struct/union layouts, pointers,
callbacks, and marshalling between Swalang objects and C. Everything else that
touches the host (`sqlite`, `zlib`, `sdl2`, …) goes through that layer from
Swalang code in `stdlib/`, not through direct Go bindings. This is why the
interpreter can stay a single static binary plus shared libraries.

## Async

`internal/asyncruntime` owns the event loop. `sambamba`/`subiri` (async/await)
produce and consume `AsyncResult` objects; the interpreter has dedicated
`eval_await.go` and `async_setup.go` paths, and the VM has generator and
callback-resume machinery. Go-side async work is registered by name
(`AsyncRuntimeGoAsyncFunctionNotFound` reports a missing registration).
