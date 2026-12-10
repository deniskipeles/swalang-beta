//go:build js && wasm
// +build js,wasm

package main

import (
	"strings"
	"syscall/js"

	"github.com/deniskipeles/swalang/internal/builtins"
	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/interpreter"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/internal/parser"
	"github.com/deniskipeles/swalang/internal/stdlib/sys"
)

func run(this js.Value, args []js.Value) any {
	source := args[0].String()
	filename := args[1].String()

	var output strings.Builder
	argvList := &object.List{Elements: []object.Object{
		&object.String{Value: filename},
	}}
	sys.InitializeSysModule(argvList)
	interpreter.SetCurrentScriptDir(filename)

	l := lexer.New(source)
	p := parser.New(l)
	program := p.ParseProgram()

	if len(p.Errors()) > 0 {
		for _, err := range p.Errors() {
			output.WriteString(constants.CmdWasmSyntaxErrorPrefix + err + constants.CmdWasmNewline)
		}
		return js.ValueOf(output.String())
	}

	env := object.NewEnvironment()
	for name, builtin := range builtins.Builtins {
		env.Set(name, builtin)
	}

	// Capture output manually
	builtins.SetOutput(&output)

	// result := interpreter.Eval(program, env)
	// <<< FIX: Create the initial execution context for the main script
	mainCtx := &interpreter.InterpreterContext{Env: env}

	// Evaluate the program. This will define functions, including 'main_program'.
	result := interpreter.Eval(program, mainCtx) // <<< FIX: Pass mainCtx

	if errObj, ok := result.(*object.Error); ok {
		output.WriteString(constants.CmdWasmRuntimeErrorPrefix + errObj.Message + constants.CmdWasmNewline)
		return js.ValueOf(output.String())
	}

	// Optional: Show final result
	if result != nil && result.Type() != object.NULL_OBJ {
		output.WriteString(result.Inspect() + constants.CmdWasmNewline)
	}

	return js.ValueOf(output.String())
}

func main() {
	js.Global().Set(constants.CmdWasmRunFunctionName, js.FuncOf(run))
	select {} // Keep running
}
