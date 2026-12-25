//go:build sw

package builtins

import (
	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

// English compatibility aliases for builtins renamed to Swahili.
func init() {
	registerBuiltin("format_str", &object.Builtin{Fn: pyFormatStringFunction, Name: "format_str"})
	registerBuiltin("open", &object.Builtin{Fn: pyOpenFn, Name: "open"})
	registerBuiltin("iter", &object.Builtin{Fn: pyIterFn, Name: "iter"})
	registerBuiltin("next", &object.Builtin{Fn: pyNextFn, Name: "next"})
	registerBuiltin("enumerate", &object.Builtin{
		Name:            "enumerate",
		Fn:              pyEnumerateFn,
		AcceptsKeywords: map[string]bool{constants.BuiltinsStartParam: true},
	})
	registerBuiltin("zip", &object.Builtin{Fn: pyZipFn, Name: "zip"})
	registerBuiltin("map", &object.Builtin{Fn: pyMapFn, Name: "map"})
	registerBuiltin("filter", &object.Builtin{Fn: pyFilterFn, Name: "filter"})
	registerBuiltin("reversed", &object.Builtin{Fn: pyReversedFn, Name: "reversed"})
	registerBuiltin("sorted", &object.Builtin{
		Name:            "sorted",
		Fn:              pySortedFn,
		AcceptsKeywords: map[string]bool{constants.BuiltinsKeyParam: true, constants.BuiltinsReverseParam: true},
	})
	registerBuiltin("all", &object.Builtin{Fn: pyAllFn, Name: "all"})
	registerBuiltin("any", &object.Builtin{Fn: pyAnyFn, Name: "any"})
	registerBuiltin("id", &object.Builtin{Fn: pyIdFn, Name: "id"})
	registerBuiltin("dir", &object.Builtin{Fn: pyDirFn, Name: "dir"})
	registerBuiltin("vars", &object.Builtin{Fn: pyVarsFn, Name: "vars"})
	registerBuiltin("globals", &object.Builtin{Fn: pyGlobalsFn, Name: "globals"})
	registerBuiltin("locals", &object.Builtin{Fn: pyLocalsFn, Name: "locals"})
	registerBuiltin("chr", &object.Builtin{Fn: pyChrFn, Name: "chr"})
	registerBuiltin("ord", &object.Builtin{Fn: pyOrdFn, Name: "ord"})
	registerBuiltin("repr", &object.Builtin{Fn: pyReprFn, Name: "repr"})
}
