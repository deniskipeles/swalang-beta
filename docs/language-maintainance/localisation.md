# Localisation of `internal/constants`

Swalang ships in two language variants. The variant is chosen at compile time by
a build tag, not at run time:

```bash
go build -tags=en ./cmd/interpreter   # def / class / None
go build -tags=sw ./cmd/interpreter   # fafanua / ainisha / Tupu
```

## Layout

`internal/constants` contains thirteen pairs of files:

```
all_en.go          all_sw.go
ast_en.go          ast_sw.go
asyncruntime_*.go  builtins_*.go   cmd_*.go     interpreter_*.go
keywords_*.go      lexer_*.go      lsp_*.go     object_*.go
parser_*.go        stdlib_*.go     vm_*.go
```

Each pair is guarded by `//go:build en` / `//go:build sw`, and there is no
untagged fallback — a build without a tag fails on purpose, so nobody can ship a
binary whose language was decided by accident.

The `en` file is the **source of truth** for structure: declarations, block
layout, comments, identifier names and ordering. The `sw` file is the same file
with different string values.

## What is translated and what is not

| Kind of value | Translated? | Examples |
| --- | --- | --- |
| Error / warning / info messages | **yes** | `TypeError` messages, parser diagnostics, traceback headers |
| User-facing names: keywords, builtins, dunders, exception classes | **yes** | `def`→`fafanua`, `len`→`urefu`, `__len__`→`__urefu__` |
| REPL banners, help text, usage strings | **yes** | `CmdInterpreterReplWelcome`, `CmdVMUsageFormat` |
| Method names on builtin types | **no** | `append`, `keys`, `startswith`, `read`, `decode` |
| Type tags and opcodes | **no** | `"INTEGER"`, `"OpConstant"`, `"SUPER"`, `"INSTANCE"` |
| Token-type names used for debugging | **no** | `"ILLEGAL"`, `"IDENT"` |
| Codec / C / ABI names | **no** | `"utf-8"`, `"int64"`, `"c_int"`, `"void*"` |
| Filesystem and module paths | **no** | `"stdlib"`, `"_ffi"`, `"swalang_importlib"` |
| Protocol strings | **no** | HTTP header names, JSON keys, `"__main__"`/`"__file__"` English twins |
| Method prefixes | **yes** | `Orodha.`, `Kamusi.`, `Faili.`, `Maneno.`, `safu.`, `seti.` |

The rule of thumb: if a *program* could observe the value as an identifier it must
type, it is protocol and stays English; if only a *human* reads it, it is prose
and gets translated.

Some values exist in both forms on purpose, with an `…English` twin
(`DunderNameEnglish = "__name__"`, `DunderMainEnglish = "__main__"`). Keep the
twins byte-identical to their English originals — they are what imported
third-party code matches against.

## Terminology

The authoritative table is [`../swalang/keywords_mapping.md`](../swalang/keywords_mapping.md).
Use it, do not invent synonyms. The parts that come up in messages:

| English | Swahili | English | Swahili |
| --- | --- | --- | --- |
| None / null | `Tupu` | True / False | `Kweli` / `Uongo` |
| function | `kazi` | argument | `hoja` |
| object | `kitu` | instance | `sampuli` |
| class | `darasa` / `ainisha` (keyword) | attribute | `sifa` |
| type | `aina` | index | `kipengele` |
| list | `orodha` | dictionary | `kamusi` |
| string | `maneno` | integer | `nambakamili` |
| float | `nambadesimali` | length | `urefu` |
| expected | `inatarajiwa` | received / got | `imepokea` |
| cannot / is not | `haiwezi` / `si` | not found | `haijapatikana` |
| unsupported | `haitumiki` | must be | `lazima iwe` |

Formatting conventions that must survive translation:

* Keep `'%s'` quoting around interpolated names — it makes messages parseable.
* Keep the trailing period policy of the source string (many have none).
* Do not translate the class prefix that `object.NewError` adds; it is derived
  from the class constant (`Kosa la Aina: ...`).
* Keep `%w` last and unwrapped; it carries a wrapped Go error.

## Never search/replace an `_sw.go` file

A blind substitution over the whole file also rewrites **identifiers**, and the
identifiers of many constants embed the English error word:

```go
BuiltinsCollectionsRangeArgTypeError = "pengo(): hoja ya 'start' lazima iwe nambakamili, imepokea %s"
```

A regex keyed on `TypeError` turns the identifier into
`BuiltinsCollectionsRangeArgErrorKosa la Aina`, which is not a valid Go
identifier and deletes a name the rest of the tree imports. That is exactly how
the previous translation pass broke the `sw` build: 24 constants disappeared and
several more became unparsable.

Also note that a plain replace of the *value* text can corrupt unrelated
constants that legitimately contain the same substring (`TypeError` appears
inside `BuiltinExceptionClasses`, class names and messages).

## The safe procedure

1. Read the `_en.go` twin. Do not read the `_sw.go` file you are about to write.
2. Build a translation map keyed by **identifier**, not by string.
3. Emit each line, copying everything except the string literal.
4. Verify (next section), then build both tags.

A minimal, reusable generator (it rewrites the build tag to `sw` and copies
every other non-assignment line verbatim):

```python
import re

DECL = re.compile(r'^(\s*)([A-Za-z_][A-Za-z0-9_]*)(\s*=\s*)"((?:[^"\\]|\\.)*)"(.*)$')

ESCAPES = {'n': '\n', 't': '\t', 'r': '\r', '"': '"', '\\': '\\', "'": "'"}

def unquote(body):
    out, i = [], 0
    while i < len(body):
        if body[i] != '\\':
            out.append(body[i]); i += 1; continue
        c = body[i + 1]
        if c in ESCAPES:
            out.append(ESCAPES[c]); i += 2
        elif c == 'x':
            out.append(chr(int(body[i + 2:i + 4], 16))); i += 4
        elif c == 'u':
            out.append(chr(int(body[i + 2:i + 6], 16))); i += 6
        else:
            raise SystemExit(f'unsupported escape \\{c}')
    return ''.join(out)

def quote(s):
    s = s.replace('\\', '\\\\').replace('"', '\\"')
    return '"' + s.replace('\n', '\\n').replace('\t', '\\t').replace('\r', '\\r') + '"'

def regenerate(en_path, sw_path, translations):
    out = []
    for line in open(en_path, encoding='utf-8'):
        if line.startswith('//go:build'):
            out.append('//go:build sw\n'); continue
        m = DECL.match(line.rstrip('\n'))
        if not m:
            out.append(line); continue
        indent, name, eq, body, tail = m.groups()
        text = translations.get(name, unquote(body))
        out.append(f'{indent}{name}{eq}{quote(text)}{tail}\n')
    open(sw_path, 'w', encoding='utf-8').write(''.join(out))
```

`translations` is `{'BuiltinsCollectionsLenArgCountError': 'urefu(): inatarajiwa hoja 1, imepokea %d', ...}`.
Values not in the map keep their English text, which is the correct default for
protocol constants.

## Verification

Run this from the repository root after any change to a `*_sw.go` file. It
checks identifier parity *and order*, and that every constant keeps the same
multiset of `%` verbs:

```python
import glob, os, re

DECL = re.compile(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"((?:[^"\\]|\\.)*)"')
VERB = re.compile(r'%(?:%|[-+ #0]*\d*(?:\.\d+)?[bcdeEfFgGopqstTvxXw])')

def values(path):
    found = {}
    for line in open(path, encoding='utf-8'):
        m = DECL.match(line)
        if m:
            found[m.group(1)] = m.group(2)
    return found

problems = 0
for en in sorted(glob.glob('internal/constants/*_en.go')):
    sw = en[:-len('_en.go')] + '_sw.go'
    if not os.path.exists(sw):
        print('missing twin:', sw); problems += 1; continue
    a, b = values(en), values(sw)
    if list(a) != list(b):
        print('names/order differ:', os.path.basename(sw)); problems += 1
    for name, text in a.items():
        if name in b and sorted(VERB.findall(text)) != sorted(VERB.findall(b[name])):
            print('verb mismatch:', os.path.basename(sw), name); problems += 1
print('problems:', problems)
```

Expected output is `problems: 0`.

Two more checks worth running by hand:

```bash
# same number of lines in each pair: proves no block was merged or dropped
wc -l internal/constants/*_en.go internal/constants/*_sw.go

# no English prose left in values (heuristic: common English words in quotes)
grep -nE '= ".*\b(the|and|is|not|must|cannot|expected|received|object|value)\b' internal/constants/*_sw.go
```

The grep is a heuristic: protocol values such as `"the"`-containing header names
are legitimate hits, so read the matches rather than trusting the count.

## Known gaps

These are outside `internal/constants` and are tracked here so the next
localisation pass does not have to rediscover them:

| Where | What |
| --- | --- |
| `internal/vm/compiler_helpers.go` | synthesises `Identifier{Value: "__enter__"}` / `"__exit__"` for `with`, while `object.FileEnterDunderMethodName` is `__ingia__` in `sw`. |
| `internal/vm/vm.go`, `context.go`, `excute_collections.go`, `modules.go`, `compiler.go` | hardcoded `__name__`, `__file__`, `__call__`, `__contains__` and reflected operator names (`__floordiv__`, `__lshift__`, …). |
| `internal/lsp/analysis.go`, `features.go` | hardcoded `"self"`, `"__init__"`, `"__name__"`, `"__file__"`, `"__doc__"` and the English dunder completion list. |
| `internal/vm/vm.go` | `GenericIterator{Source: "list"}` / `"range"` instead of `constants.ITERATOR_SOURCE_*` (display only). |

Until those are switched to constants, the `sw` build has a mixed protocol: the
object layer looks for `__urefu__`, the VM's reflected-operator path looks for
`__len__`. Fixing it is mechanical — replace the literals with the matching
`constants.Dunder*` — but it must be done in one pass and verified with the `sw`
test suite, not as part of a message translation.
