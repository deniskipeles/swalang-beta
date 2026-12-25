//go:build sw

package interpreter_test

import (
	"fmt"
	"path/filepath"
	"testing"
)

func useSwahiliStdlib(t *testing.T) {
	t.Helper()
	stdlib, err := filepath.Abs("../../maktaba_sanifu")
	if err != nil {
		t.Fatalf("resolve stdlib path: %v", err)
	}
	t.Setenv("SWALANG_STDLIB_PATH", stdlib)
}

func TestSwahiliStdlibLoads(t *testing.T) {
	useSwahiliStdlib(t)

	for _, module := range []string{
		"cjson",
		"ffi",
		"install",
		"json",
		"os",
		"string_utils",
		"template",
		"time",
		"yyjson",
		"zlib",
	} {
		t.Run(module, func(t *testing.T) {
			evalSw(t, fmt.Sprintf("leta %s\n\"ok\"", module))
		})
	}
}

func TestSwahiliStdlibCoreBehaviour(t *testing.T) {
	useSwahiliStdlib(t)

	assertSwString(t, `leta json
json.dumps({"a": 1})`, `{"a": 1}`)
	assertSwString(t, `leta string_utils
string_utils.reverse("abc")`, "cba")
	assertSwBool(t, `leta string_utils
string_utils.is_palindrome("level")`, true)
	assertSwBool(t, `leta zlib
zlib.decompress(zlib.compress(b"swalang")) == b"swalang"`, true)
}
