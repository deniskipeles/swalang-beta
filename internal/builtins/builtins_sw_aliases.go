//go:build sw

package builtins

import "github.com/deniskipeles/swalang/internal/object"

// English compatibility aliases for builtins renamed to Swahili.
func init() {
	registerBuiltin("format_str", &object.Builtin{Fn: pyFormatStringFunction, Name: "format_str"})
	registerBuiltin("open", &object.Builtin{Fn: pyOpenFn, Name: "open"})
}
