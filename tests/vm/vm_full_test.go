//go:build en

package vm_test

import (
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"github.com/deniskipeles/pylearn/internal/lexer"
	"github.com/deniskipeles/pylearn/internal/object"
	"github.com/deniskipeles/pylearn/internal/parser"
	"github.com/deniskipeles/pylearn/internal/stdlib/pysys"
	"github.com/deniskipeles/pylearn/internal/vm"

	_ "github.com/deniskipeles/pylearn/internal/stdlib/ffi3"
	_ "github.com/deniskipeles/pylearn/internal/stdlib/pyimportlib"
)

func TestMain(m *testing.M) {
	stdlib, err := filepath.Abs("../../stdlib")
	if err != nil {
		fmt.Fprintf(os.Stderr, "resolve stdlib path: %v\n", err)
		os.Exit(1)
	}
	os.Setenv("SWALANG_STDLIB_PATH", stdlib)
	pysys.InitializeSysModule(&object.List{Elements: []object.Object{&object.String{Value: "vm_test.py"}}})
	os.Exit(m.Run())
}

func runVM(t *testing.T, source string) {
	t.Helper()

	l := lexer.New(source)
	p := parser.New(l)
	program := p.ParseProgram()
	if errors := p.Errors(); len(errors) != 0 {
		t.Fatalf("parser errors for input:\n%s\n%v", source, errors)
	}

	comp := vm.NewCompiler()
	if err := comp.Compile(program); err != nil {
		t.Fatalf("compile error for input:\n%s\n%v", source, err)
	}

	machine := vm.NewWithGlobalsStoreAndDir(comp.Bytecode(), make([]object.Object, vm.GlobalsSize), t.TempDir())
	machine.SetNativeModules(object.GetAllRegisteredModules())
	if err := machine.Run(); err != nil {
		if pyErr, ok := err.(object.Object); ok && object.IsError(pyErr) {
			t.Fatalf("VM runtime error for input:\n%s\n%s", source, pyErr.Inspect())
		}
		t.Fatalf("VM execution failed for input:\n%s\n%v", source, err)
	}
}

func runVMTable(t *testing.T, tests []struct {
	name   string
	source string
}) {
	t.Helper()
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			runVM(t, tt.source)
		})
	}
}

func TestVMCoreLanguage(t *testing.T) {
	runVMTable(t, []struct {
		name   string
		source string
	}{
		{
			name: "arithmetic and precedence",
			source: `x = 1 + 2 * 3
y = (1 + 2) * 3
assert x + y == 16`,
		},
		{
			name: "recursive functions",
			source: `def fib(n):
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)
assert fib(10) == 55`,
		},
		{
			name: "closures",
			source: `def make_adder(x):
    def add(y):
        return x + y
    return add
assert make_adder(7)(5) == 12`,
		},
		{
			name: "collections",
			source: `d = {"a": 1, "b": 2}
assert d["a"] + len([1, 2, 3]) + (1, 2)[0] == 5
assert (1, 2, 3, 4)[1:3] == (2, 3)
assert [1] + [2, 3] == [1, 2, 3]`,
		},
		{
			name: "list methods",
			source: `values = [1, 2, 3]
values.append(4)
values.pop()
assert len(values) == 3`,
		},
		{
			name: "generators",
			source: `def squares(n):
    for i in range(n):
        yield i * i
assert sum(squares(4)) == 14`,
		},
		{
			name: "recursive factorial",
			source: `def factorial(n):
    if n <= 1:
        return 1
    return n * factorial(n - 1)
assert factorial(10) == 3628800`,
		},
		{
			name: "adjacent string literals",
			source: `name = "Asha"
assert f"habari {name} " f"raffiki" == "habari Asha raffiki"`,
		},
		{
			name: "parenthesized multiline conditional expression",
			source: `state = (
    1
    if True
    else 0
)
assert state == 1`,
		},
		{
			name: "parenthesized multiline single element tuple",
			source: `value = (
    1,
)
assert len(value) == 1 and value[0] == 1`,
		},
		{
			name: "method parameter shadows method name",
			source: `class Aligned:
    def align(self, align, x_ofs=0, y_ofs=0):
        return align + x_ofs + y_ofs
assert Aligned().align(1, 2, 3) == 6`,
		},
		{
			name: "parameter shadows builtin",
			source: `def first(len, list):
    return len + list
assert first(7, 3) == 10`,
		},
	})
}

func TestVMClassesAndExceptions(t *testing.T) {
	runVMTable(t, []struct {
		name   string
		source string
	}{
		{
			name: "nested constructor and attribute assignment",
			source: `class Box:
    def __init__(self, value):
        self.value = value
    def get(self):
        return self.value
b = Box(Box(9))
assert b.get().get() == 9`,
		},
		{
			name: "inheritance and super",
			source: `class A:
    def who(self):
        return "A"
class B(A):
    def who(self):
        return "B" + super().who()
assert B().who() == "BA"`,
		},
		{
			name: "custom exception __init__",
			source: `class MyError(ValueError):
    def __init__(self, code):
        self.code = code
        super().__init__("bad")
try:
    raise MyError(7)
except MyError as error:
    assert error.code == 7`,
		},
		{
			name: "exception subclass without __init__ accepts args",
			source: `class Plain(Exception):
    pass
try:
    raise Plain("x")
except Plain as error:
    assert error.args[0] == "x"`,
		},
		{
			name: "assert statement",
			source: `try:
    assert False, "boom"
except AssertionError:
    pass
assert True`,
		},
		{
			name: "context manager",
			source: `class Ctx:
    def __enter__(self):
        return 5
    def __exit__(self, exc_type, exc_value, traceback):
        return False
with Ctx() as value:
    result = value + 1
assert result == 6`,
		},
	})
}

func TestVMBytesAndCalls(t *testing.T) {
	runVMTable(t, []struct {
		name   string
		source string
	}{
		{
			name: "bytes concatenation repetition slicing and equality",
			source: `value = b"ab" + b"cd"
value = value * 2
assert value[1:3] == b"bc"
assert value == b"abcdabcd"`,
		},
		{
			name: "keyword arguments",
			source: `def f(a, b=2, **kw):
    return a + b + kw["c"]
assert f(1, c=3) == 6`,
		},
		{
			name: "double star unpacking",
			source: `def f(a, b=2, **kw):
    return a + b + kw["c"]
assert f(1, **{"b": 5, "c": 7}) == 13`,
		},
		{
			name: "star unpacking",
			source: `def g(a, b, c):
    return a + b + c
assert g(*[1, 2, 3]) == 6`,
		},
		{
			name: "star and keyword unpacking together",
			source: `def h(a, b, c=0):
    return a + b + c
assert h(*[1, 2], c=4) == 7`,
		},
	})
}

func TestVMModulesDefaultsAndFileIO(t *testing.T) {
	t.Run("stdlib module import", func(t *testing.T) {
		runVM(t, `import os
assert os.path.basename("/tmp/example.txt") == "example.txt"`)
	})

	t.Run("native ffi module import", func(t *testing.T) {
		runVM(t, `import _ffi_native
assert _ffi_native.load_library != None`)
	})

	t.Run("non-literal default argument", func(t *testing.T) {
		runVM(t, `import os
def sepchar(value=os.sep):
    return value
assert sepchar() == os.sep`)
	})

	t.Run("module globals do not collide", func(t *testing.T) {
		runVM(t, `import os
import ffi
marker = 42
assert os.path.basename("/a/b") == "b"
assert marker == 42`)
	})

	t.Run("file round trip", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "vm_test.txt")
		runVM(t, fmt.Sprintf(`import os
path = %s
handle = open(path, "w")
handle.write("hello")
handle.close()
handle = open(path, "r")
data = handle.read()
handle.close()
os.remove(path)
assert data == "hello"`, strconv.Quote(path)))
	})
}
