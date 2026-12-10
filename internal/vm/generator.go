package vm

import (
	"fmt"

	consts "github.com/deniskipeles/swalang/internal/constants"

	"github.com/deniskipeles/swalang/internal/object"
)

// newGeneratorVM creates an isolated execution context for a generator. It
// shares globals and the importer with the parent VM, but keeps its own stack
// and frame so execution can be suspended and resumed.
func (vm *VM) newGeneratorVM(cl *Closure, bound []object.Object) (*VM, error) {
	if len(bound) > cl.Fn.NumLocals {
		return nil, fmt.Errorf(consts.VMErrInternalCompilerErrorDBoundArgumentsExceed, len(bound), cl.Fn.NumLocals)
	}

	frames := make([]*Frame, MaxFrames)
	frame := NewFrame(cl, 0, cl.Constants, nil)
	frames[0] = frame

	child := &VM{
		constants:        cl.Constants,
		stack:            make([]object.Object, StackSize),
		sp:               0,
		globals:          vm.globalSlots(),
		globalsRef:       vm.globalsRefPtr(),
		globalNames:      vm.globalNames,
		frames:           frames,
		frameIndex:       0,
		builtins:         vm.builtins,
		handlerStack:     make([]*ExceptionHandler, 0, 16),
		nativeModules:    vm.nativeModules,
		searchPaths:      vm.searchPaths,
		currentScriptDir: vm.currentScriptDir,
		importer:         vm.importer,
		nextGlobalIndex:  vm.nextGlobalIndex,
		superSelf:        vm.superSelf,
		superClass:       vm.superClass,
	}

	// Slot zero is the frame's base pointer; locals start at slot one.
	child.stack[0] = object.NULL
	child.sp = 1
	for _, arg := range bound {
		if err := child.push(arg); err != nil {
			return nil, err
		}
	}
	for child.sp < cl.Fn.NumLocals+1 {
		if err := child.push(object.NULL); err != nil {
			return nil, err
		}
	}

	if cl.DeclaringClass != nil && len(bound) > 0 {
		frame.superSelf = bound[0]
		frame.superClass = cl.DeclaringClass
		child.superSelf = bound[0]
		child.superClass = cl.DeclaringClass
	}
	return child, nil
}

func (vm *VM) newGenerator(cl *Closure, bound []object.Object) (*object.Generator, error) {
	child, err := vm.newGeneratorVM(cl, bound)
	if err != nil {
		return nil, err
	}

	started := false
	gen := &object.Generator{Name: cl.Fn.Name}
	gen.SendFn = func(value object.Object) (object.Object, bool) {
		if started {
			if sentErr := object.AsError(value); sentErr != nil {
				return sentErr, true
			}
			if err := child.push(value); err != nil {
				return object.NewError(consts.RuntimeError, consts.VMErrGeneratorResumeFailedV, err), true
			}
		}
		started = true
		child.yielded = false
		runErr := child.Run()
		if child.yielded {
			return child.yieldValue, false
		}
		if runErr != nil {
			if pyErr, ok := runErr.(object.Object); ok {
				return pyErr, true
			}
			return object.NewError(consts.RuntimeError, consts.WEBSOCKET_WRITE_ERROR_MESSAGE, runErr), true
		}

		var result object.Object = object.NULL
		if child.sp > 0 {
			result = child.stack[0]
		}
		stop := object.NewError(consts.StopIteration, consts.VMErrGeneratorReturned)
		stop.Instance = &object.Instance{Class: stop.ErrorClass, Env: object.NewEnvironment()}
		stop.Instance.Env.Set(consts.InterpreterApplyFunctionOrClassStopIterInstanceEnvSetValue, result)
		return stop, true
	}
	return gen, nil
}
