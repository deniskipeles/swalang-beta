# Extending the language

Six recipes, in increasing order of blast radius. Every one of them ends with
"run both engines", because a change that only works in one back end is a bug.

## 1. Add a builtin function

Builtins are a global map (`internal/builtins/builtins_collections.go`):

```go
var Builtins = make(map[string]*object.Builtin)

func registerBuiltin(name string, builtin *object.Builtin) {
    if _, exists := Builtins[name]; exists {
        panic(constants.BuiltinsCommonDuplicateRegistration + name)
    }
    Builtins[name] = builtin
}

func pyLenFn(ctx object.ExecutionContext, args ...object.Object) object.Object { ... }

func init() {
    registerBuiltin(constants.BuiltinsLenFuncName, &object.Builtin{Fn: pyLenFn})
}
```

Checklist:

1. Add `BuiltinsXxxFuncName` to `internal/constants/builtins_en.go` **and**
   `builtins_sw.go` (same identifier, localised value — see
   [localisation.md](../language-maintainance/localisation.md)).
2. Add every message the function can emit as its own constant pair.
3. Return `*object.Error` via `object.NewError(constants.TypeError, ...)`; never
   return a Go `error` and never `panic`.
4. If it accepts keyword arguments, fill `AcceptsKeywords` on the `*Builtin`.
5. Add a table test next to the existing ones in `tests/interpreter` and
   `tests/vm`.

## 2. Add a method to a builtin type

Methods are produced by the receiver's `GetObjectAttribute`, not by the global
map. Follow `internal/object/string_object.go`:

```go
makeStringMethod := func(methodName string, goFn BuiltinFunction) *Builtin {
    return &Builtin{
        Name: constants.STRING_METHOD_PREFIX + methodName,
        Fn: func(callCtx ExecutionContext, scriptProvidedArgs ...Object) Object {
            args := append([]Object{s}, scriptProvidedArgs...)
            return goFn(callCtx, args...)
        },
    }
}

switch name {
case constants.STRING_UPPER_METHOD_NAME:
    return makeStringMethod(constants.STRING_UPPER_METHOD_NAME, pyStringUpperFn), true
}
```

The `switch` must return `false` for unknown names so class lookup and
`__pata_sifa__` still run. Keep the method *name* English (`append`, `split`) and
localise only the prefix constant and messages.

## 3. Add a native (Go) module

Create `internal/stdlib/<name>/module.go` following `internal/stdlib/sys`:

```go
func InitializeXxxModule() {
    env := object.NewEnvironment()
    env.Set(constants.XXX_SOMETHING_KEY, SomeBuiltin)
    mod := &object.Module{
        Name: constants.XXX_MODULE_NAME,
        Path: constants.XXX_MODULE_BUILTIN_PATH,
        Env:  env,
    }
    object.RegisterNativeModule(constants.XXX_MODULE_NAME, mod)
}
```

Then call it from `cmd/interpreter/main.go` (and `cmd/vm/main.go` if the module
should exist there too) **before** parsing the script. `object.RegisterNativeModule`
panics on a duplicate name, which is intentional: the registry is process-wide.

If the module needs to call back into user code, take an
`object.ExecutionContext` (`ffi.SetGlobalExecutionContext` shows the pattern used
by `_ffi`).

## 4. Add a keyword or statement

This is the one change that touches every layer. Work top-down and keep the
`en`/`sw` pair in sync as you go:

| Step | File |
| --- | --- |
| Keyword spelling(s) | `internal/constants/lexer_en.go` + `lexer_sw.go` (`LexerKeywordXxx`) |
| Token type name | `internal/constants/lexer_en.go` + `lexer_sw.go` (`LexerTokenTypeXxx`) |
| Token constant | `internal/lexer/token.go` (`Xxx TokenType = constants.LexerTokenTypeXxx`) |
| Keyword map | `internal/lexer/token.go` (`keywords` map) |
| AST node | `internal/ast/ast.go` (struct, `TokenLiteral`, `String`) |
| Parse function | `internal/parser/parser.go` (+ `parseStatement`/prefix/infix table) |
| Tree-walking eval | `internal/interpreter/eval_statements.go` or `eval_expressions.go` |
| Bytecode | `internal/vm/code.go` (`OpXxx`, `definitions`, operand widths) |
| Compile | `internal/vm/compiler.go` (`case *ast.XxxStatement:`) |
| Execute | `internal/vm/vm.go` (`case OpXxx:` in `Run`) |

Rules:

* Use `constants.LexerKeywordXxx` in the lexer map — a literal `"def"` will not
  match in the `sw` build.
* If the node introduces a block, remember `INDENT`/`DEDENT` are real tokens and
  the parser expects `parseBlockStatement`.
* Register the opcode in `definitions` (`internal/vm/code.go`) with its operand
  widths; `Instructions.String()` (the disassembler) and
  `(*Compiler).changeOperand` both read that table.
* If the statement can `return`/`break`/`continue`, decide explicitly how it
  interacts with `OpPushExceptionHandler`.

## 5. Add an exception class

1. Add the name constant pair (`keywords_en.go` / `keywords_sw.go`).
2. Register the class in `internal/object/exceptions.go` (`init`, next to
   `TypeErrorClass` and friends) and add it to `BuiltinExceptionClasses`.
3. If it carries extra attributes, mirror `ImportError`'s instance wiring.
4. Add a `tests/interpreter` case that raises and catches it by name, plus one
   that checks the message format.

## 6. Add a pure-Swalang standard-library module

No Go change is needed. Create `stdlib/<name>/__init__.py`, write it in English
(it is only loadable from `en` builds today), and document it in
`docs/stdlib_reference.md`. `import` will find it through `SWALANG_STDLIB_PATH`.
Bundled third-party packages live in `modules/` instead.

## Definition of done

```bash
go build -tags=en ./cmd/interpreter && go build -tags=sw ./cmd/interpreter
go build -tags=en ./cmd/vm          && go build -tags=sw ./cmd/vm
go test  -tags=en ./tests/...       && go test  -tags=sw ./tests/...
```

Plus a manual run of the same script through `./bin/swalang` (tree walking) and
`/tmp/swalang-vm` (bytecode) to confirm both engines agree.
