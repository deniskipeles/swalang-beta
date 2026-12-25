# Compatibility

Swalang has two axes that must stay compatible, and one that need not.

| Axis | Must match? |
| --- | --- |
| Language variant: `en` vs `sw` | **Semantics yes**, spelling no. The same program logic must behave identically; only keywords and messages differ. |
| Engine: tree-walking vs bytecode | **Yes.** `cmd/interpreter` and `cmd/vm` are two implementations of one language. |
| Internal representation | No. Instructions, frames and environments are free to differ. |

## Language variants

Both variants are compiled from the same source tree with a different
`internal/constants` variant. Therefore:

* Every AST node, token type, opcode and object type tag is shared. A `sw`
  program produces the same AST shape as the `en` program with keywords
  substituted.
* `InfixOperatorToDunder` / `InfixOperatorToRDunder` map the same operators to
  per-language dunder names, so `1 + 2` never involves a dunder lookup.
* Error *classes* are the same set; only their names and messages differ. Catching
  an exception by its `sw` name (`isipokuwa Kosa la Aina:`) must work exactly like
  `except TypeError:`.

Consequences worth remembering:

* A `sw` binary cannot parse `def`, and an `en` binary cannot parse `fafanua`.
  There is no runtime language switch and no alias table.
* `stdlib/` is written in English and `maktaba_sanifu/` is its Swahili
  translation. The `sw` build looks for `maktaba_sanifu/`, `.sw` modules and
  `__anza__.sw` package entry files; the `en` build looks for `stdlib/`, `.py`
  modules and `__init__.py` package entry files. `scripts/gen-sw-stdlib.py`
  regenerates `maktaba_sanifu/` from `stdlib/` after either side changes.
  Builtin names and method names are Swahili in the `sw` build; English
  spellings are compatibility aliases, not the primary vocabulary.
* Because messages differ, tests must assert on `constants.*` values, never on
  English literals (see [testing.md](../swalang-dev/testing.md)).

## Engines

The reference implementation for semantics is `internal/interpreter`. The VM must
produce the same observable behaviour: same values, same `Inspect()` output, same
error class, same exit code.

Areas where the two engines are implemented separately, and therefore drift most
easily:

| Area | Tree walking | Bytecode |
| --- | --- | --- |
| Scoping/closures | `Environment` chain | symbol table, `OpGetLocal`, `OpGetParentLocal`, `OpSetFree` |
| Function calls | `applyFunctionOrClass` | `OpCall`, `OpCallStar`, `OpCallStarKw` |
| Loops | `evalForStatement` | `OpForIter`, `OpJump` |
| Exceptions | `evalTryStatement` | `OpPushExceptionHandler`, `OpPopExceptionHandler` |
| Generators | `YieldValue` + resume | generator frames |
| `with` | interpreter context manager path | synthesised `__enter__`/`__exit__` calls |

When you change one side, run the same program through both binaries:

```bash
./bin/swalang script.py && /tmp/swalang-vm script.py
```

## Known deviations

Tracked so they are not rediscovered as bugs. All of them predate the current
constant files and are independent of the translation work.

| Deviation | Impact |
| --- | --- |
| `internal/vm` hardcodes English dunders (`__enter__`, `__exit__`, `__contains__`, `__call__`, `__name__`, `__file__`, reflected operator names) while `internal/object` uses `constants.Dunder*`. | In the `sw` build, user classes that define `__ingia__`/`__toka__` are not found by `with` on the VM path; operator overloading through reflected names is English-only. |
| `internal/lsp` hardcodes `"self"`, `"__init__"`, `"__name__"`, `"__file__"`, `"__doc__"` and an English dunder completion list. | Diagnostics and completions in `sw` files look for names that `sw` code does not use. |
| `internal/vm/vm.go` builds `GenericIterator{Source: "list"}` / `"range"` instead of `constants.ITERATOR_SOURCE_*`. | Display-only: `<list_iterator object at …>` in `sw`. |
| `DunderXor` / `DunderRXor` remain `__xor__` / `__rxor__`. | Not covered by `docs/swalang/keywords_mapping.md`; harmless until the mapping adds a term. |

Fixing the dunder rows is mechanical: replace the literal with the matching
`constants.Dunder*` and run the `sw` suite. Do it as one focused change — mixing
it into a message translation makes both reviews harder.

## Changing a keyword

A keyword rename is a breaking change for every program written in that language
variant. There is no alias mechanism, so old spellings stop parsing.

* Rename in `internal/constants/*_en.go` or `*_sw.go` **only** — the token type,
  parser and AST are shared and must not change.
* Grep the tree for the old spelling in `stdlib/`, `modules/`, `examples/` and
  `tests/`; all of them are source code that must be updated in the same commit.
* Add or update the `*_sw_test.go` / `*_test.go` case that parses the keyword.
* Mention it in the release notes; a parser error is the first thing users hit.

## Changing a message

Safe by comparison, but still user-visible:

* Keep the class prefix consistent with the constant passed to
  `object.NewError`; do not repeat it in the message.
* Keep the `%` verbs identical — a mismatch is a `%!d(string=…)` at run time, not
  a compile error.
* If the message is asserted in a test, update the assertion to use the constant.
