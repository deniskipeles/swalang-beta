//go:build en

package interpreter_test

import (
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/deniskipeles/pylearn/tests/helpers"
)

func useRepositoryStdlib(t *testing.T) {
	t.Helper()
	stdlib, err := filepath.Abs("../../stdlib")
	if err != nil {
		t.Fatalf("resolve stdlib path: %v", err)
	}
	if _, err := os.Stat(stdlib); err != nil {
		t.Fatalf("stdlib directory not found at %s: %v", stdlib, err)
	}
	t.Setenv("SWALANG_STDLIB_PATH", stdlib)
}

func evalString(t *testing.T, input, want string) {
	t.Helper()
	useRepositoryStdlib(t)
	evaluated := helpers.Eval(t, input)
	helpers.TestStringObject(t, evaluated, want)
}

func TestBuiltinExceptionsAreCatchable(t *testing.T) {
	tests := []struct {
		name  string
		input string
		want  string
	}{
		{
			name: "ValueError",
			input: `try:
    int("bad")
except ValueError as error:
    "caught " + str(error)
`,
			want: `caught invalid literal for int() with base 10: "bad"`,
		},
		{
			name: "IndexError",
			input: `try:
    [][0]
except IndexError as error:
    "caught " + str(error)
`,
			want: "caught list index out of range",
		},
		{
			name: "KeyError",
			input: `try:
    {}["missing"]
except KeyError as error:
    "caught " + str(error)
`,
			want: `caught "missing"`,
		},
		{
			name: "ZeroDivisionError",
			input: `try:
    1 / 0
except ZeroDivisionError as error:
    "caught " + str(error)
`,
			want: "caught division by zero",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			evalString(t, tt.input, tt.want)
		})
	}
}

func TestWithStatementSuppressesAndBinds(t *testing.T) {
	evalString(t, `class Suppress:
    def __enter__(self):
        return "bound"
    def __exit__(self, exc_type, exc_value, traceback):
        return True

with Suppress() as value:
    raise ValueError("boom")
"suppressed " + value
`, "suppressed bound")

	evalString(t, `class Keep:
    def __enter__(self):
        return self
    def __exit__(self, exc_type, exc_value, traceback):
        return False

try:
    with Keep():
        raise ValueError("kept")
except ValueError as error:
    "leaked " + str(error)
`, "leaked kept")
}

func TestDirVarsGlobalsLocals(t *testing.T) {
	evalString(t, `x = 1
y = "two"
def f(a, b=2):
    local = a + b
    return locals()

assert globals()["x"] == 1
assert locals()["y"] == "two"
assert "x" in dir()
assert vars()["x"] == 1
assert f(3)["local"] == 5
assert "append" in dir([])
assert "upper" in dir("abc")
assert "get" in dir({})
"ok"
`, "ok")
}

func TestJSONStdlib(t *testing.T) {
	evalString(t, `import json

assert json.dumps(None) == "null"
assert json.dumps(True) == "true"
assert json.dumps([1, 2, 3]) == "[1, 2, 3]"
assert json.dumps({"a": 1}) == '{"a": 1}'
assert json.dumps({"b": 2, "a": 1}, sort_keys=True) == '{"a": 1, "b": 2}'
assert json.dumps({"a": 1, "b": [1, 2]}, indent=2) == '{\n  "a": 1,\n  "b": [\n    1,\n    2\n  ]\n}'
assert json.backends()[0] == "cjson"
assert json.dumps("é") == '"\\u00e9"'
assert json.dumps("é", ensure_ascii=False) == '"é"'
assert json.loads('{"a": [1, 2], "b": true}')["a"][1] == 2
assert json.loads("null") == None
assert json.loads(json.dumps({"a": [1, {"b": "c"}]}))["a"][1]["b"] == "c"

def encode(obj):
    return "custom"

assert json.dumps(object(), default=encode) == '"custom"'

try:
    json.loads("{bad}")
    raise AssertionError("expected JSONDecodeError")
except json.JSONDecodeError:
    pass

"ok"
`, "ok")
}

func TestTestFrameworkDecoratorsAndRaises(t *testing.T) {
	input := `import test
from test import TestCase

class SampleTests(TestCase):
    @test.skip("not ready")
    def test_skipped(self):
        self.fail("should not run")

    @test.skipIf(True, "condition true")
    def test_skipped_if(self):
        self.fail("should not run")

    @test.expectedFailure
    def test_expected_failure(self):
        self.assertEqual(1, 2)

    def test_raises_context(self):
        with test.raises(ValueError) as caught:
            raise ValueError("code 42")
        assert "42" in str(caught.exception)

    def test_assert_raises_regex(self):
        def boom():
            raise ValueError("code 99")
        self.assertRaisesRegex(ValueError, "99", boom)

result = test.run_tests(globals())
assert result.tests_run == 5
assert result.skipped == 2
assert result.expected_failures == 1
assert result.failures == 0
assert result.errors == 0
assert result.wasSuccessful()
result.summary()
`
	useRepositoryStdlib(t)
	evaluated := helpers.Eval(t, input)
	helpers.TestStringObject(t, evaluated, "ran 5 test(s): 0 failure(s), 0 error(s), 2 skipped, 1 expected failure(s), 0 unexpected success(es)")
}

func TestTestFrameworkUnexpectedSuccess(t *testing.T) {
	input := `import test
from test import TestCase

class SampleTests(TestCase):
    @test.expectedFailure
    def test_unexpected_success(self):
        self.assertEqual(1, 1)

result = test.run_tests(globals())
assert result.tests_run == 1
assert result.unexpected_successes == 1
assert not result.wasSuccessful()
result.summary()
`
	useRepositoryStdlib(t)
	evaluated := helpers.Eval(t, input)
	helpers.TestStringObject(t, evaluated, "ran 1 test(s): 0 failure(s), 0 error(s), 0 skipped, 0 expected failure(s), 1 unexpected success(es)")
}

func TestHTTPResponseHelpers(t *testing.T) {
	evalString(t, `import http

ok = http.ClientResponse(200, {"Content-Type": "application/json"}, '{"message": "hi"}')
assert ok.status_code == 200
assert ok.ok
assert ok.json()["message"] == "hi"

missing = http.ClientResponse(404, {}, '{"error": "not found"}')
assert missing.status_code == 404
assert not missing.ok
assert missing.json()["error"] == "not found"

try:
    missing.raise_for_status()
    raise AssertionError("expected HttpError")
except http.HttpError as error:
    assert error.status_code == 404

"ok"
`, "ok")
}

func TestFFIStandardLibraryFunctions(t *testing.T) {
	input := `import ffi

pointer = ffi.malloc(16)
ffi.memset(pointer, 0, 16)
ffi.free(pointer)
assert ffi.memset is not None
assert ffi.printf is not None
"ok"
`
	useRepositoryStdlib(t)
	evaluated := helpers.Eval(t, input)
	if strings.Contains(evaluated.Inspect(), "could not be loaded") {
		t.Skip("libc is unavailable on this platform")
	}
	helpers.TestStringObject(t, evaluated, "ok")
}
