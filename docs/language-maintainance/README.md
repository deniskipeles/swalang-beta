# Language maintenance

These pages are about the *language* rather than the Go code: which words and
messages are part of it, how the two language variants stay in sync, and how a
version gets shipped.

For the implementation itself (pipeline, object model, how to add a builtin or a
keyword) see [`../swalang-dev/`](../swalang-dev/README.md).

## Index

| Page | Answers |
| --- | --- |
| [localisation.md](localisation.md) | How `*_en.go` and `*_sw.go` relate, what may be translated, how to regenerate and verify. |
| [release-process.md](release-process.md) | Versioning, tags, CI matrix, flavours, artifacts, local release builds. |
| [compatibility.md](compatibility.md) | What must behave identically across languages and engines, and where it currently does not. |

## The three decisions that govern everything

1. **Keywords are the language, identifiers are not.** A user writes `fafanua`
   or `def`, never `LexerKeywordDef`. Go identifiers, struct fields, JSON keys,
   protocol tags and C type names never change with the language.
2. **Messages are prose.** Anything a user reads — errors, warnings, help text,
   REPL banners — is translated, and lives in `internal/constants`.
3. **Two files, one shape.** Every `foo_en.go` has a `foo_sw.go` declaring the
   same identifiers in the same order, differing only in string values. The
   parity test enforces the identifiers; review enforces the rest.

## Quick audit

```bash
# every _en.go has a _sw.go with the same identifiers
go test -tags=en ./tests/constants -run TestLanguageConstantParity -v

# build both variants (this is what catches a mangled identifier)
go build -tags=en ./cmd/interpreter && go build -tags=sw ./cmd/interpreter

# how much of the Swahili side is actually translated
grep -c '=' internal/constants/*_sw.go | sort
```

## Review checklist for a translation change

- [ ] Identifiers are byte-identical to the `_en.go` twin (no `...Kosa la Aina`
      suffixes on Go names).
- [ ] Format verbs (`%s`, `%d`, `%v`, `%q`, `%w`, `%T`, `%02x`, …) are preserved
      verbatim, in the same order.
- [ ] Protocol values are untouched: type tags, opcodes, codec names, C types,
      paths, header names, method names.
- [ ] Term pairs follow [`../swalang/keywords_mapping.md`](../swalang/keywords_mapping.md).
- [ ] Both `-tags=en` and `-tags=sw` builds compile.
