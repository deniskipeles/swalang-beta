//go:build sw

package vm_test

import (
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/internal/parser"
	"github.com/deniskipeles/swalang/internal/stdlib/sys"
	"github.com/deniskipeles/swalang/internal/vm"

	_ "github.com/deniskipeles/swalang/internal/stdlib/ffi"
	_ "github.com/deniskipeles/swalang/internal/stdlib/importlib"
)

func TestMain(m *testing.M) {
	stdlib, err := filepath.Abs("../../maktaba_sanifu")
	if err != nil {
		fmt.Fprintf(os.Stderr, "resolve stdlib path: %v\n", err)
		os.Exit(1)
	}
	os.Setenv("SWALANG_STDLIB_PATH", stdlib)
	sys.InitializeSysModule(&object.List{Elements: []object.Object{&object.String{Value: "vm_test.py"}}})
	os.Exit(m.Run())
}

func runVM(t *testing.T, source string) {
	t.Helper()
	runVMInDir(t, source, t.TempDir())
}

func runVMInDir(t *testing.T, source, scriptDir string) {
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

	machine := vm.NewWithGlobalsStoreAndDir(comp.Bytecode(), make([]object.Object, vm.GlobalsSize), scriptDir)
	machine.SetNativeModules(object.GetAllRegisteredModules())
	if err := machine.Run(); err != nil {
		if pyErr, ok := err.(object.Object); ok && object.IsError(pyErr) {
			t.Fatalf("VM runtime error for input:\n%s\n%s", source, pyErr.Inspect())
		}
		t.Fatalf("VM execution failed for input:\n%s\n%v", source, err)
	}
}

func TestVMSwahiliCoreLanguage(t *testing.T) {
	tests := []struct {
		name   string
		source string
	}{
		{
			name: "arithmetic and precedence",
			source: `x = 1 + 2 * 3
y = (1 + 2) * 3
hakikisha x + y == 16`,
		},
		{
			name: "recursive functions",
			source: `fafanua fib(n):
    ikiwa n < 2:
        rudisha n
    rudisha fib(n - 1) + fib(n - 2)
hakikisha fib(10) == 55`,
		},
		{
			name: "closures",
			source: `fafanua make_adder(x):
    fafanua add(y):
        rudisha x + y
    rudisha add
hakikisha make_adder(7)(5) == 12`,
		},
		{
			name: "generators",
			source: `fafanua squares(n):
    kwa i katika pengo(n):
        zalisha i * i
hakikisha jumla(squares(4)) == 14`,
		},
		{
			name: "adjacent string literals",
			source: `name = "Asha"
hakikisha f"habari {name} " f"raffiki" == "habari Asha raffiki"`,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			runVM(t, tt.source)
		})
	}
}

func TestVMSwahiliClassesAndExceptions(t *testing.T) {
	tests := []struct {
		name   string
		source string
	}{
		{
			name: "nested constructor and attribute assignment",
			source: `ainisha Box:
    fafanua __anza__(nafsi, value):
        nafsi.value = value
    fafanua get(nafsi):
        rudisha nafsi.value
b = Box(Box(9))
hakikisha b.get().get() == 9`,
		},
		{
			name: "inheritance and bora",
			source: `ainisha A:
    fafanua who(nafsi):
        rudisha "A"
ainisha B(A):
    fafanua who(nafsi):
        rudisha "B" + bora().who()
hakikisha B().who() == "BA"`,
		},
		{
			name: "custom exception __init__",
			source: `ainisha MyError(ValueError):
    fafanua __anza__(nafsi, code):
        nafsi.code = code
        bora().__anza__("bad")
jaribu:
    ibua MyError(7)
isipokuwa MyError kama error:
    hakikisha error.code == 7`,
		},
		{
			name: "exception subclass without __init__ accepts args",
			source: `ainisha Plain(Exception):
    pita
jaribu:
    ibua Plain("x")
isipokuwa Plain kama error:
    hakikisha error.args[0] == "x"`,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			runVM(t, tt.source)
		})
	}
}

func TestVMSwahiliModulesDefaultsAndFileIO(t *testing.T) {
	t.Run("module import and non-literal default argument", func(t *testing.T) {
		dir := t.TempDir()
		if err := os.WriteFile(filepath.Join(dir, "defaults.sw"), []byte("THAMANI = 7\n"), 0o644); err != nil {
			t.Fatalf("write module: %v", err)
		}
		runVMInDir(t, `leta defaults
fafanua sepchar(value=defaults.THAMANI):
    rudisha value
hakikisha sepchar() == 7`, dir)
	})

	t.Run("star and keyword unpacking together", func(t *testing.T) {
		runVM(t, `fafanua h(a, b, c=0):
    rudisha a + b + c
hakikisha h(*[1, 2], c=4) == 7`)
	})

	t.Run("double star unpacking", func(t *testing.T) {
		runVM(t, `fafanua f(a, b=2, **kw):
    rudisha a + b + kw["c"]
hakikisha f(1, **{"b": 5, "c": 7}) == 13`)
	})

	t.Run("file round trip", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "vm_test.txt")
		runVM(t, fmt.Sprintf(`path = %s
handle = open(path, "w")
handle.write("habari")
handle.close()
handle = open(path, "r")
data = handle.read()
handle.close()
hakikisha data == "habari"`, strconv.Quote(path)))
	})
}
