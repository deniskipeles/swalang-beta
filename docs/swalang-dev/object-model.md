# Object model

Everything a Swalang program can hold is an `object.Object`. The interface is
deliberately tiny, because the two engines must be able to pass values around
without knowing about each other:

```go
type Object interface {
    Type() ObjectType
    Inspect() string
}
```

`Type()` returns one of the tags in `internal/constants` (`OBJECT_TYPE_INTEGER`,
`OBJECT_TYPE_STRING`, …) so that equality of type tags is cheap and can be
switched on. `Inspect()` is the `repr`-style rendering used by error messages,
the REPL and `andika`.

## Families of objects

| Family | Examples |
| --- | --- |
| Scalars | `Integer`, `Float`, `Boolean`, `String`, `Bytes`, `Null` |
| Containers | `List`, `Tuple`, `Dict`, `Set` |
| Callables | `Builtin`, `CompiledFunction` (VM), `Function` (interpreter), `BoundMethod`, `Closure` |
| OO | `Class`, `Instance`, `Super`, `Property`, `StaticMethod`, `ClassMethod` |
| Control | `ReturnValue`, `BreakObject`, `ContinueObject`, `YieldValue`, `Error`, `StopIterationError` |
| Host | `File`, `Module`, `Pointer`, `AsyncResultWrapper`, plus the FFI types in `internal/stdlib/ffi` (`Library`, callback and struct wrappers) |
| Iteration | `Iterator` implementations, `EnumerateIterator`, `GenericIterator` |

Interpreter-only values (`ReturnValue`, `BreakObject`, `ContinueObject`, `YieldValue`) never
reach user code: `Eval` unwraps them at the statement level.

## Hashing

Anything usable as a dict key or set element implements:

```go
type Hashable interface {
    Object
    HashKey() (HashKey, error)
}
```

`HashKey` is `{Type ObjectType; Value uint64}`; the error is what produces
`unhashable type: '<name>'`. Containers that are mutable (list, dict, set) and
user instances without `__heshi__` return that error.

## Errors are objects, not panics

Runtime failures build an `*object.Error`:

```go
object.NewError(constants.TypeError, constants.BuiltinsCollectionsLenArgCountError, len(args))
object.NewErrorWithLocation(token, constants.SyntaxError, constants.ParserUnexpectedEOF)
```

`NewError` looks the class name up in `object.BuiltinExceptionClasses`, attaches
it as `ErrorClass`, and stores the formatted message. `Inspect()` then renders
`"<class>: <message>"`. If a message already starts with `"<Class>: "`, that
prefix is stripped so the class is not printed twice.

Rules that matter when you add a message:

* The class name argument is always a constant (`constants.TypeError`, …), never
  a literal.
* The format string is always a constant, and its `%` verbs must match the
  arguments exactly.
* If the error can be caught by `isipokuwa`/`except`, it must derive from
  `BaseException`; `object.AsExceptionInstance` synthesises an instance with
  `args = (message,)` for builtin errors.

`IsError(obj)` and `IsStopIteration(obj)` are the two predicates used all over
the engines; `NewErrorFromGoErr` adapts Go `error` values at the boundary.

## Environments and scopes

`object.Environment` is a chained map:

```go
type Environment struct {
    store       map[string]Object
    outer       *Environment
    globalNames map[string]bool
}
```

`Get` walks outward, `Set` writes into the current scope, `Update` writes into
the scope that already owns the name (that is how `kote`/`global` and closure
assignment work), `Delete` removes and reports whether the name existed.
`RegisterGlobal` marks a name so the VM's compiler can emit global access.

The tree-walking engine evaluates directly against an `*Environment`. The VM
compiles names into local slots, free variables and globals; `OpGetParentLocal`
and `OpSetFree` are the closure paths, and `OpSetGlobal`/`OpSetLocal` are the
ones to check when a name "disappears" in one engine only.

## Attributes and items

Dot access and subscript access are separate, small interfaces:

```go
type AttributeGetter interface {
    GetObjectAttribute(ctx ExecutionContext, name string) (Object, bool)
}
type AttributeSetter interface {
    SetObjectAttribute(name string, value Object) bool
}
type ItemGetter interface{ GetObjectItem(key Object) Object }
type ItemSetter interface{ SetObjectItem(key Object, value Object) Object }
```

Returning `false` from the attribute methods means "not mine", and the caller
falls back to class lookup and then to `__pata_sifa__`. Returning an `*Error`
means "mine, and it failed" — do not signal failure with `false`.

Builtin types implement `GetObjectAttribute` by building a `*Builtin` closure
that captures `self`, e.g. `internal/object/string_object.go`:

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
```

Method *names* stay in English across both languages (`append`, `keys`,
`startswith`); only the receiver prefix (`Orodha.`, `Kamusi.`, `Maneno.`) and
messages are localised.

## Dunders

Dunder names come from `internal/constants` (`DunderLen`, `DunderContains`,
`DunderEnter`, …) and must be used through the constants:

```go
lenObj, ok := getter.GetObjectAttribute(ctx, constants.DunderLen)
```

User-visible spellings differ per language (`__len__` vs `__urefu__`), and
`InfixOperatorToDunder` / `InfixOperatorToRDunder` in `keywords_*.go` map
operators to the reflected method names.

## Truthiness and comparison

`object.IsTruthy(ctx, obj)` implements `__ukweli__` / `__urefu__` fallback;
`object.BasicIsTruthy(obj)` is the no-context fast path used inside `IsTruthy`.
`object.CompareObjects(op, left, right, ctx)` handles `==`, `!=`, `<`, `<=`,
`>`, `>=` including numeric promotion, string and bool special cases, and the
dunder path. Both return `*Error` objects rather than Go errors.

## Iteration

`object.Iterator` is `Next() (Object, bool)` where `true` means "finished".
`OpForIter`/`for` loops call it; user classes participate through
`__rudia__` / `__ifuatazo__` (`__iter__` / `__next__`). Stop conditions are
signalled with `StopIteration`, which `IsStopIteration` recognises.
