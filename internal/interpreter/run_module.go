package interpreter

import (
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"

	"github.com/deniskipeles/pylearn/internal/builtins"
	"github.com/deniskipeles/pylearn/internal/constants"
	"github.com/deniskipeles/pylearn/internal/lexer"
	"github.com/deniskipeles/pylearn/internal/object"
	"github.com/deniskipeles/pylearn/internal/parser"
	"github.com/deniskipeles/pylearn/internal/stdlib/ffi3"
	"github.com/deniskipeles/pylearn/internal/stdlib/pysys"
)

// RunModuleAsMain implements `swalang -m MODULE [ARGS...]`.
func RunModuleAsMain(moduleName string, args []string) int {
	modulePath, err := resolveModuleForMain(moduleName)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		return 1
	}

	absPath, err := filepath.Abs(modulePath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "swalang: could not resolve module path %s: %v\n", modulePath, err)
		return 1
	}

	sourceBytes, err := ioutil.ReadFile(absPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "swalang: could not read module %s: %v\n", absPath, err)
		return 1
	}

	argv := make([]object.Object, 0, len(args)+1)
	argv = append(argv, &object.String{Value: absPath})
	for _, arg := range args {
		argv = append(argv, &object.String{Value: arg})
	}
	pysys.InitializeSysModule(&object.List{Elements: argv})

	env := object.NewEnvironment()
	for name, builtin := range builtins.Builtins {
		env.Set(name, builtin)
	}
	for name, class := range object.BuiltinExceptionClasses {
		env.Set(name, class)
	}

	// The English and Swahili keyword sets use different dunder spellings.
	// Set both so a module runs correctly under either build tag.
	env.Set(constants.DunderName, &object.String{Value: constants.DunderMain})
	env.Set("__name__", &object.String{Value: "__main__"})
	env.Set(constants.DunderFile, &object.String{Value: absPath})
	env.Set("__file__", &object.String{Value: absPath})
	env.Set("__package__", &object.String{Value: ""})

	l := lexer.New(string(sourceBytes))
	p := parser.New(l)
	program := p.ParseProgram()
	if len(p.Errors()) != 0 {
		fmt.Fprintln(os.Stderr, constants.CmdInterpreterMainParserErrorsEncountered)
		for _, msg := range p.Errors() {
			fmt.Fprintf(os.Stderr, constants.CmdInterpreterMainParserErrorFormat, msg)
		}
		return 1
	}

	moduleObj := &object.Module{Name: moduleName, Path: absPath, Env: env}
	moduleCacheMutex.Lock()
	moduleCache[absPath] = moduleObj
	moduleCacheMutex.Unlock()

	SetCurrentScriptDir(absPath)
	mainCtx := NewInterpreterContext(env)
	ffi3.SetGlobalExecutionContext(mainCtx)
	evaluated := Eval(program, mainCtx)

	if evaluated != nil && evaluated.Type() == object.ERROR_OBJ {
		errObj := evaluated.(*object.Error)
		fmt.Fprintf(os.Stderr, constants.CmdInterpreterMainTracebackHeader)
		if errObj.Line > 0 {
			fmt.Fprintf(os.Stderr, constants.CmdInterpreterMainFileAndLineFormat, absPath, errObj.Line)
		}
		fmt.Fprintf(os.Stderr, constants.CmdInterpreterMainErrorMessageFormat, errObj.Message)
		return 1
	}

	return 0
}

func resolveModuleForMain(moduleName string) (string, error) {
	if moduleName == "" {
		return "", fmt.Errorf("swalang: -m requires a module name")
	}

	if strings.HasSuffix(moduleName, constants.DOT_Py) || strings.ContainsAny(moduleName, "/\\") {
		if info, err := os.Stat(moduleName); err == nil {
			if !info.IsDir() {
				return moduleName, nil
			}
			initPath := filepath.Join(moduleName, "__init__.py")
			if _, initErr := os.Stat(initPath); initErr == nil {
				return initPath, nil
			}
		}
	}

	foundPath, _ := findModuleInPaths(moduleName, getModuleSearchPaths())
	if foundPath == "" {
		return "", fmt.Errorf(constants.NoModuleNamed_STRINGFORMATER, moduleName)
	}
	return foundPath, nil
}
