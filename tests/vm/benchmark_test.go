//go:build en

package vm_test

import (
	"testing"

	"github.com/deniskipeles/swalang/internal/builtins"
	"github.com/deniskipeles/swalang/internal/interpreter"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/internal/parser"
	"github.com/deniskipeles/swalang/internal/vm"
)

const factorialBenchmarkSource = `def factorial(n):
    if n <= 1:
        return 1
    return n * factorial(n - 1)

i = 0
total = 0
while i < 5000:
    total = total + factorial(12)
    i = i + 1
`

func BenchmarkVMFactorial(b *testing.B) {
	l := lexer.New(factorialBenchmarkSource)
	p := parser.New(l)
	program := p.ParseProgram()
	if errs := p.Errors(); len(errs) != 0 {
		b.Fatalf("parser errors: %v", errs)
	}
	comp := vm.NewCompiler()
	if err := comp.Compile(program); err != nil {
		b.Fatalf("compile error: %v", err)
	}
	bytecode := comp.Bytecode()

	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		machine := vm.NewWithGlobalsStoreAndDir(bytecode, make([]object.Object, vm.GlobalsSize), b.TempDir())
		machine.SetNativeModules(object.GetAllRegisteredModules())
		if err := machine.Run(); err != nil {
			b.Fatalf("VM execution failed: %v", err)
		}
	}
}

func BenchmarkInterpreterFactorial(b *testing.B) {
	l := lexer.New(factorialBenchmarkSource)
	p := parser.New(l)
	program := p.ParseProgram()
	if errs := p.Errors(); len(errs) != 0 {
		b.Fatalf("parser errors: %v", errs)
	}

	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		env := object.NewEnvironment()
		for name, builtin := range builtins.Builtins {
			env.Set(name, builtin)
		}
		for name, class := range object.BuiltinExceptionClasses {
			env.Set(name, class)
		}
		ctx := interpreter.NewInterpreterContext(env)
		if result := interpreter.Eval(program, ctx); object.IsError(result) {
			b.Fatalf("interpreter failed: %s", result.Inspect())
		}
	}
}
