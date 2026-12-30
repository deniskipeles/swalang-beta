// internal/vm/vm.go
package vm

import (
	"errors"
	"fmt"
	"math"
	"path/filepath"
	"sort"
	"strings"

	"github.com/deniskipeles/swalang/internal/builtins"
	consts "github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

// ... (Keep consts, VM Types, Frame, ExceptionHandler, VM struct) ...
const StackSize = 2048
const GlobalsSize = 4096
const MaxFrames = 1024

// --- VM-Specific Types (Closure, Class, Instance, BoundMethod) ---
// VM Closure holds *CompiledFunction
type Closure struct {
	Fn             *CompiledFunction // Points to the shared CompiledFunction
	Free           []object.Object
	Constants      []object.Object // <<< Add constants pool reference
	DeclaringClass *object.Class
}

func (c *Closure) Type() object.ObjectType { return object.FUNCTION_OBJ } // type() reports a function
func (c *Closure) Inspect() string         { return fmt.Sprintf(consts.VMErrVmClosureFnS, c.Fn.Inspect()) }
func (c *Closure) IsCallable() bool        { return true }

var _ object.Object = (*Closure)(nil)

// VM Class holds vm.Closure methods
type Class struct {
	Name    string
	Methods map[string]*Closure // Stores vm.Closure
	// TODO: Add Superclass *Class later
}

// VM Instance - separate from object.Instance
type Instance struct {
	Class *object.Class // Holds *vm.Class
	Env   *object.Environment
}

func (i *Instance) Type() object.ObjectType { return object.INSTANCE_OBJ } // Use base type name
func (i *Instance) SetObjectAttribute(name string, value object.Object) bool {
	if i.Env == nil {
		i.Env = object.NewEnvironment()
	}
	i.Env.Set(name, value)
	return true
}

func (i *Instance) SetExceptionArgs(args object.Object) {
	if i.Env == nil {
		i.Env = object.NewEnvironment()
	}
	i.Env.Set(consts.EXCEPTION_ARGS_ATTR, args)
}

func (i *Instance) GetExceptionArgs() object.Object {
	if i.Env == nil {
		return nil
	}
	args, _ := i.Env.Get(consts.EXCEPTION_ARGS_ATTR)
	return args
}

func (i *Instance) GetClass() *object.Class { return i.Class }
func (i *Instance) Inspect() string {
	return fmt.Sprintf(consts.INSTANCE_OBJECT_INSPECT_FORMAT, i.Class.Name, i)
}

func (i *Instance) GetObjectAttribute(ctx object.ExecutionContext, name string) (object.Object, bool) {
	if i.Env != nil {
		if value, ok := i.Env.Get(name); ok {
			return value, true
		}
	}
	if i.Class == nil {
		return nil, false
	}
	searchClasses := i.Class.MRO
	if len(searchClasses) == 0 {
		searchClasses = []*object.Class{i.Class}
	}
	for _, cls := range searchClasses {
		if cls.ClassVariables != nil {
			if value, ok := cls.ClassVariables.Get(name); ok {
				return bindClassVariable(i, value), true
			}
		}
		if methodObj, ok := cls.Methods[name]; ok {
			switch desc := methodObj.(type) {
			case *Closure:
				return &BoundMethod{Instance: i, Method: desc}, true
			case *object.Builtin:
				return &object.Builtin{
					Name:            desc.Name,
					AcceptsKeywords: desc.AcceptsKeywords,
					Fn: func(callCtx object.ExecutionContext, scriptProvidedArgs ...object.Object) object.Object {
						finalArgs := make([]object.Object, 1+len(scriptProvidedArgs))
						finalArgs[0] = i
						copy(finalArgs[1:], scriptProvidedArgs)
						return desc.Fn(callCtx, finalArgs...)
					},
				}, true
			case *object.StaticMethod:
				return desc.Function, true
			case *object.ClassMethod:
				if closure, isClosure := desc.Function.(*Closure); isClosure {
					return &BoundMethod{Instance: i.Class, Method: closure}, true
				}
				return desc.Function, true
			case *object.Property:
				if desc.FGet == nil {
					return object.NewError(consts.AttributeError, consts.VMErrUnreadableAttributeS, name), true
				}
				return ctx.Execute(desc.FGet, i), true
			default:
				return methodObj, true
			}
		}
	}
	return nil, false
}

var _ object.Object = (*Instance)(nil)

// VM BoundMethod holds vm.Closure
type BoundMethod struct {
	Instance object.Object // Can hold vm.Instance (usually)
	Method   *Closure      // Stores vm.Closure
}

func (bm *BoundMethod) Type() object.ObjectType { return VM_BOUND_METHOD_OBJ } // Use core type if available
func (bm *BoundMethod) Inspect() string {
	iname := "?"
	if bm.Instance != nil {
		iname = bm.Instance.Inspect()
	}
	mname := "?"
	if bm.Method != nil && bm.Method.Fn != nil { // Add nil check for Fn
		mname = bm.Method.Fn.Name
		if mname == "" {
			mname = consts.Method
		}
	}
	cname := "?"
	if inst, ok := bm.Instance.(*Instance); ok && inst.Class != nil {
		cname = inst.Class.Name
	}
	return fmt.Sprintf(consts.VMErrVmBoundMethodSSOfS, cname, mname, iname)
}

func (bm *BoundMethod) IsCallable() bool { return true }

var _ object.Object = (*BoundMethod)(nil)

func bindClassVariable(owner object.Object, value object.Object) object.Object {
	switch desc := value.(type) {
	case *object.ClassMethod:
		classOwner := owner
		if instance, ok := owner.(*Instance); ok {
			classOwner = instance.Class
		}
		if closure, ok := desc.Function.(*Closure); ok {
			return &BoundMethod{Instance: classOwner, Method: closure}
		}
		return desc.Function
	case *object.StaticMethod:
		return desc.Function
	}
	return value
}

// --- VM Frame holds vm.Closure ---
type Frame struct {
	cl          *Closure            // vm.Closure being executed in this frame
	ip          int                 // Instruction Pointer *within this frame's code* (Points to the *next* instruction to execute)
	basePointer int                 // Stack index *before* the first argument/local slot for this frame
	constants   []object.Object     // <<< Add constants specific to this frame's code
	Env         *object.Environment // <<< Add environment for this frame's globals
	superSelf   object.Object
	superClass  *object.Class
}

func NewFrame(cl *Closure, basePointer int, constants []object.Object, env *object.Environment) *Frame {
	if cl == nil {
		panic(consts.VMErrVMErrorAttemptedToCreateFrameWith)
	}
	// Basic validation - should constants always be non-nil?
	if constants == nil {
		constants = []object.Object{}
	}
	if debugEnabled {
		debugf(">>> DEBUG VM: NewFrame for '%s': Assigning constants (len %d) @ %p\n", cl.Fn.Name, len(constants), constants) // Log length and pointer address
	}
	return &Frame{cl: cl, ip: -1, basePointer: basePointer, constants: constants, Env: env} // Start IP at -1, first increment makes it 0
}
func (f *Frame) Instructions() Instructions {
	if f.cl == nil || f.cl.Fn == nil {
		panic(fmt.Sprintf(consts.VMErrVMErrorAttemptingToGetInstructionsFrom, f.basePointer))
	}
	return f.cl.Fn.Instructions
}

// --- NEW: Exception Handler Info ---
type ExceptionHandler struct {
	ExceptTargetIP    int // Instruction Pointer to jump to on exception
	FinallyTargetIP   int // Instruction Pointer for finally block (0 if none)
	StackPointerLevel int // SP before entering the try block
	FrameIndex        int // Frame index when handler was pushed
}

// --- VM Struct Definition ---
type VM struct {
	constants          []object.Object
	stack              []object.Object
	sp                 int // Points to the *next free slot*
	globals            []object.Object
	globalsRef         *[]object.Object
	globalNames        map[string]int
	frames             []*Frame
	frameIndex         int // Index of the *current* frame
	builtins           []*object.Builtin
	handlerStack       []*ExceptionHandler
	nativeModules      map[string]*object.Module
	moduleCache        map[string]object.Object // Cache[FullResolvedPath] -> Module or Error or Placeholder
	searchPaths        []string                 // sys.path equivalent
	currentlyImporting map[string]bool          // For circular import detection

	currentScriptDir string

	importer *Importer

	// nextGlobalIndex is shared with generator VMs and the importer so every
	// compilation unit receives a disjoint range of global slots.
	nextGlobalIndex *int

	yielded    bool
	yieldValue object.Object

	// Fields for super() call context, managed by VMContext
	superSelf  object.Object
	superClass *object.Class // <<< CHANGED TO object.Class
}

// --- Constructors and Setup ---
func NewVM(bytecode *Bytecode) *VM {
	mainFn := &CompiledFunction{Instructions: bytecode.Instructions, Name: "<main>", GlobalNames: bytecode.GlobalNames}
	mainClosure := &Closure{Fn: mainFn}
	mainFrame := NewFrame(mainClosure, 0, bytecode.Constants, nil)

	// Setup builtins deterministically
	builtinNames := make([]string, 0, len(builtins.Builtins))
	for name := range builtins.Builtins {
		builtinNames = append(builtinNames, name)
	}
	sort.Strings(builtinNames)
	builtinObjs := make([]*object.Builtin, len(builtinNames))
	for i, name := range builtinNames {
		builtinObjs[i] = builtins.Builtins[name]
	}

	frames := make([]*Frame, MaxFrames)
	frames[0] = mainFrame

	vm := &VM{
		constants:     bytecode.Constants,
		stack:         make([]object.Object, StackSize),
		sp:            0,
		globals:       make([]object.Object, GlobalsSize),
		globalNames:   bytecode.GlobalNames,
		frames:        frames,
		frameIndex:    0,
		builtins:      builtinObjs,
		handlerStack:  make([]*ExceptionHandler, 0, 16),
		nativeModules: make(map[string]*object.Module),
	}
	nextGlobal := nextGlobalSlot(bytecode.GlobalNames)
	vm.nextGlobalIndex = &nextGlobal
	// Pass path to main script if available (e.g. from command line args)
	var mainScriptPath string
	vm.initializeBuiltinGlobals()
	vm.importer = NewImporter(vm, mainScriptPath)
	vm.searchPaths = vm.importer.searchPaths
	return vm
}

func nextGlobalSlot(names map[string]int) int {
	next := 0
	for _, index := range names {
		if index+1 > next {
			next = index + 1
		}
	}
	return next
}

func (vm *VM) globalSlots() []object.Object {
	if vm.globalsRef != nil {
		return *vm.globalsRef
	}
	return vm.globals
}

func (vm *VM) setGlobalSlots(slots []object.Object) {
	vm.globals = slots
	if vm.globalsRef != nil {
		*vm.globalsRef = slots
	}
}

func (vm *VM) globalsRefPtr() *[]object.Object {
	if vm.globalsRef != nil {
		return vm.globalsRef
	}
	return &vm.globals
}

func (vm *VM) ensureGlobal(index int) {
	slots := vm.globalSlots()
	if index < len(slots) {
		return
	}
	newLen := len(slots) * 2
	if newLen <= index {
		newLen = index + 1
	}
	globals := make([]object.Object, newLen)
	copy(globals, slots)
	vm.setGlobalSlots(globals)
}

func (vm *VM) setGlobalName(name string, value object.Object) {
	index, ok := vm.globalNames[name]
	if !ok || index < 0 {
		return
	}
	vm.ensureGlobal(index)
	vm.globalSlots()[index] = value
}

// buildGlobalEnvironment materializes the VM's global slots as an environment
// for builtins that need a name view, such as globals().
func (vm *VM) buildGlobalEnvironment() *object.Environment {
	env := object.NewEnvironment()
	slots := vm.globalSlots()
	for name, index := range vm.globalNames {
		if index >= 0 && index < len(slots) && slots[index] != nil {
			env.Set(name, slots[index])
		}
	}
	return env
}

func (vm *VM) SetNativeModules(modules map[string]*object.Module) { vm.nativeModules = modules }

func (vm *VM) initializeBuiltinGlobals() {
	for name, index := range vm.globalNames {
		if class, ok := object.BuiltinExceptionClasses[name]; ok && index >= 0 {
			vm.ensureGlobal(index)
			vm.globalSlots()[index] = class
		}
	}
}

func NewWithGlobalsStore(bytecode *Bytecode, s []object.Object) *VM {
	vm := NewVM(bytecode)
	vm.setGlobalSlots(s)
	vm.initializeBuiltinGlobals()
	*vm.nextGlobalIndex = nextGlobalSlot(bytecode.GlobalNames)
	vm.setGlobalName("__name__", &object.String{Value: "__main__"})
	vm.setGlobalName(consts.DunderName, &object.String{Value: consts.DunderMain})
	return vm
}
func NewWithGlobalsStoreAndDir(bytecode *Bytecode, s []object.Object, scriptDir string) *VM {
	vm := NewVM(bytecode) // Start with base constructor
	vm.setGlobalSlots(s)
	vm.initializeBuiltinGlobals()
	vm.currentScriptDir = scriptDir // <<< SET THE FIELD
	vm.importer = NewImporter(vm, filepath.Join(scriptDir, "__main__"+consts.PyExtension))
	vm.searchPaths = vm.importer.searchPaths
	*vm.nextGlobalIndex = nextGlobalSlot(bytecode.GlobalNames)
	vm.setGlobalName("__name__", &object.String{Value: "__main__"})
	vm.setGlobalName(consts.DunderName, &object.String{Value: consts.DunderMain})
	vm.setGlobalName("__file__", &object.String{Value: scriptDir})
	return vm
}

// Add a helper for concise object inspection in logs
func objInspect(obj object.Object) string { // Keep this helper
	if obj == nil {
		return "<nil>"
	}
	insp := obj.Inspect()
	if len(insp) > 50 {
		insp = insp[:47] + "..."
	}
	return fmt.Sprintf(consts.VMErrSS, insp, obj.Type())
}
func (vm *VM) currentFrame() *Frame { // Keep this helper
	if vm.frameIndex < 0 || vm.frameIndex >= MaxFrames {
		panic(fmt.Sprintf(consts.VMErrVMErrorAccessingFrameWithInvalidIndex, vm.frameIndex))
	}
	frame := vm.frames[vm.frameIndex]
	if frame == nil {
		panic(fmt.Sprintf(consts.VMErrVMErrorCurrentFrameSlotIndexD, vm.frameIndex))
	}
	return frame
}

func (vm *VM) pushFrame(f *Frame) error { // Keep this helper
	if f == nil {
		panic(consts.VMErrVMErrorAttemptedToPushANil)
	}
	nextFrameIndex := vm.frameIndex + 1
	if nextFrameIndex >= MaxFrames {
		return fmt.Errorf(consts.VMErrStackOverflowMaxFramesExceededD, MaxFrames)
	}
	if debugEnabled {
		debugf(">>> DEBUG VM: pushFrame: Pushing Frame %d (%s), BP=%d. Old FrameIdx=%d\n", nextFrameIndex, f.cl.Fn.Name, f.basePointer, vm.frameIndex)
	}
	vm.frameIndex = nextFrameIndex
	vm.frames[vm.frameIndex] = f
	return nil
}

func (vm *VM) popFrame() *Frame { // Keep this helper
	if vm.frameIndex < 0 {
		panic(consts.VMErrVMErrorPoppingFrameBelowBase)
	}
	poppedFrame := vm.frames[vm.frameIndex]
	if poppedFrame == nil {
		panic(fmt.Sprintf(consts.VMErrVMErrorPoppedANilFrameFrom, vm.frameIndex))
	}
	poppedIndex := vm.frameIndex
	if debugEnabled {
		debugf(">>> DEBUG VM: popFrame: Popping Frame %d (%s), BP=%d. New FrameIdx=%d\n", vm.frameIndex, poppedFrame.cl.Fn.Name, poppedFrame.basePointer, vm.frameIndex-1)
	}
	for len(vm.handlerStack) > 0 {
		handler := vm.handlerStack[len(vm.handlerStack)-1]
		if handler.FrameIndex < poppedIndex {
			break
		}
		vm.handlerStack = vm.handlerStack[:len(vm.handlerStack)-1]
	}
	vm.frames[vm.frameIndex] = nil // Clear the slot
	vm.frameIndex--
	if vm.frameIndex >= 0 {
		if parent := vm.frames[vm.frameIndex]; parent != nil {
			vm.superSelf = parent.superSelf
			vm.superClass = parent.superClass
		} else {
			vm.superSelf, vm.superClass = nil, nil
		}
	} else {
		vm.superSelf, vm.superClass = nil, nil
	}
	return poppedFrame
}
func (vm *VM) push(o object.Object) error { // Keep this helper
	if vm.sp >= StackSize {
		return fmt.Errorf(consts.VMErrStackOverflowPushFailedSpDSize, vm.sp, StackSize)
	}
	if o == nil {
		o = object.NULL
	}
	vm.stack[vm.sp] = o
	vm.sp++
	return nil
}
func (vm *VM) pop() (object.Object, error) { // Keep this helper
	if vm.sp <= 0 {
		return nil, fmt.Errorf(consts.VMErrStackUnderflowPopFailedSpD, vm.sp)
	}
	vm.sp--
	o := vm.stack[vm.sp]
	vm.stack[vm.sp] = nil
	if o == nil {
		o = object.NULL
	}
	return o, nil
}
func (vm *VM) peek(offset int) (object.Object, error) { // Keep this helper
	peekIndex := vm.sp - 1 - offset
	if peekIndex < 0 {
		return nil, fmt.Errorf(consts.VMErrStackPeekFailedIndexD0Sp, peekIndex, vm.sp, offset)
	}
	if peekIndex >= StackSize {
		return nil, fmt.Errorf(consts.VMErrStackPeekFailedIndexDStackSizeD, peekIndex, StackSize, vm.sp, offset)
	}
	obj := vm.stack[peekIndex]
	if obj == nil {
		obj = object.NULL
	}
	return obj, nil
}
func (vm *VM) StackTop() (object.Object, error) { // Keep this helper
	if vm.sp == 0 {
		return object.NULL, nil
	}
	return vm.peek(0)
}
func (vm *VM) LastPoppedStackElem() object.Object { // Keep this helper
	top, _ := vm.StackTop()
	return top
}

func (vm *VM) isInstance(obj object.Object, classInfo object.Object) (bool, error) {
	if tuple, ok := classInfo.(*object.Tuple); ok {
		for _, candidate := range tuple.Elements {
			matched, err := vm.isInstance(obj, candidate)
			if err != nil {
				return false, err
			}
			if matched {
				return true, nil
			}
		}
		return false, nil
	}
	targetClass, ok := classInfo.(*object.Class)
	if !ok {
		return false, object.NewError(consts.TypeError, consts.VMErrIsinstanceArg2MustBeAClass, classInfo.Type())
	}
	if errObj, isErr := obj.(*object.Error); isErr {
		return errObj.ErrorClass == targetClass, nil
	}
	if _, isStopIter := obj.(*object.StopIterationError); isStopIter {
		return targetClass == object.StopIterationClass, nil
	}
	if objInstance, ok := obj.(*object.Instance); ok {
		if objInstance.Class == nil {
			return false, nil
		}
		for _, clsInMRO := range objInstance.Class.MRO {
			if clsInMRO == targetClass {
				return true, nil
			}
		}
		return false, nil
	}
	instance, ok := obj.(*Instance)
	if !ok {
		return false, nil
	}
	if instance.Class == nil || instance.Class.MRO == nil {
		return false, fmt.Errorf(consts.VMErrInternalErrorVmInstanceClassOrMRO)
	}
	for _, clsInMRO := range instance.Class.MRO {
		if clsInMRO == targetClass {
			return true, nil
		}
	}
	return false, nil
}

// --- runSingleCallbackFrame ---
// Executes instructions starting from the current IP of the *active* frame,
// continuing until the frame at `targetFrameIndex` is popped or an unhandled error occurs.
// Used by synchronous callbacks (e.g., builtins calling back into VM).
func (vm *VM) runSingleCallbackFrame(targetFrameIndex int) (runErr error) {
	if vm.frameIndex < targetFrameIndex || vm.frameIndex < 0 { // Add vm.frameIndex < 0 check
		if debugEnabled {
			debugf(">>> DEBUG VM: runSingleCallbackFrame detected invalid frame state (current: %d, target: %d)\n", vm.frameIndex, targetFrameIndex)
		}
		return object.NewError(consts.VMErrClassVMExecutionError, consts.VMErrExecutionContextInvalidOrAlreadyTerminated)
	}
	if debugEnabled {
		debugf(">>> DEBUG VM: runSingleCallbackFrame START for target frame %d (current %d)\n", targetFrameIndex, vm.frameIndex)
	}
	defer func() {
		if debugEnabled {
			debugf(">>> DEBUG VM: runSingleCallbackFrame END for target frame %d (current %d), runErr=%v\n", targetFrameIndex, vm.frameIndex, runErr)
		}
		if r := recover(); r != nil {
			runErr = object.NewError(consts.VMErrClassVMCallbackPanicError, consts.VMErrPanicRecoveredDuringCallbackExecutionV, r)
			if debugEnabled {
				debugf(">>> DEBUG VM: PANIC RECOVERED in runSingleCallbackFrame: %v\n", r)
			}
		}
	}()
	if vm.frameIndex < targetFrameIndex {
		return fmt.Errorf(consts.VMErrInternalErrorCallbackTargetFrameDAlready, targetFrameIndex, vm.frameIndex)
	}

runSingleFrameLoop:
	for vm.frameIndex >= targetFrameIndex { // Loop while target or inner frames are active
		currentFrame := vm.currentFrame()
		instructions := currentFrame.Instructions()
		ipToExecute := currentFrame.ip + 1
		if ipToExecute < 0 || ipToExecute >= len(instructions) {
			if debugEnabled {
				debugf(">>> DEBUG VM: runSingleCallbackFrame IP %d out of bounds [0, %d) for Frame %d (%s).\n", ipToExecute, len(instructions), vm.frameIndex, currentFrame.cl.Fn.Name)
			}
			if vm.frameIndex == targetFrameIndex {
				if debugEnabled {
					debugln(">>> DEBUG VM:   runSingleCallbackFrame reached end of target frame instructions.")
				}
				// This frame finished without returning, treat as implicit return NULL
				poppedFrame := vm.popFrame() // Pop the target frame
				basePointer := poppedFrame.basePointer
				if basePointer < 0 {
					runErr = fmt.Errorf(consts.VMErrInternalErrorInvalidBasepointerDForCallback, basePointer)
					break runSingleFrameLoop
				}
				if basePointer >= StackSize {
					runErr = fmt.Errorf(consts.VMErrInternalErrorBasepointerDOutOfBounds, basePointer)
					break runSingleFrameLoop
				}
				vm.stack[basePointer] = object.NULL // Place NULL at caller's expected result slot
				vm.sp = basePointer + 1             // Adjust SP
				runErr = nil                        // No actual error
			} else {
				runErr = fmt.Errorf(consts.VMErrInternalVmErrorIPWentOutOf, vm.frameIndex)
			}
			break runSingleFrameLoop
		}
		currentFrame.ip = ipToExecute
		op := Opcode(instructions[ipToExecute])
		opDef, err := Lookup(byte(op))
		if err != nil {
			runErr = fmt.Errorf(consts.VMErrInternalVmErrorUnknownOpcodeD, op)
			break runSingleFrameLoop
		}

		frameIdxBefore := vm.frameIndex
		ipBeforeExecute := ipToExecute
		opDefBeforeExecute := opDef

		ipWasSetByJump, execErr := vm.executeInstruction(currentFrame)

		// --- Handle Return Signals FIRST (within callback context) ---
		isReturnSignal := false
		if execErr != nil {
			if errors.Is(execErr, ErrReturnSignal) || errors.Is(execErr, ErrVoidReturnSignal) {
				isReturnSignal = true
				if debugEnabled {
					debugf(">>> DEBUG VM: runSingleCallbackFrame Return signal received from frame %d\n", frameIdxBefore)
				}
				// Pop the frame THAT signaled return
				// The return value is already placed correctly by executeInstruction
				vm.popFrame()
				// If the popped frame WAS the target frame, the callback is done.
				if frameIdxBefore == targetFrameIndex {
					if debugEnabled {
						debugln(">>> DEBUG VM:   runSingleCallbackFrame returned from target frame.")
					}
					runErr = nil // Callback finished successfully
					break runSingleFrameLoop
				}
				// If it was an inner frame, adjust caller's IP within the callback context
				if vm.frameIndex >= targetFrameIndex { // Ensure caller is still within callback scope
					callerFrame := vm.currentFrame()
					callOpDef := opDefBeforeExecute
					callInstructionWidth := 1
					if callOpDef != nil && callOpDef.Name == "OpCall" {
						for _, w := range callOpDef.OperandWidths {
							callInstructionWidth += w
						}
						callerFrame.ip = ipBeforeExecute + callInstructionWidth - 1
						if debugEnabled {
							debugf(">>> DEBUG VM: runSingleCallbackFrame Post-Return IP Adjust: Caller IP set to %d\n", callerFrame.ip)
						}
					} else {
						if debugEnabled {
							debugf(">>> DEBUG VM: runSingleCallbackFrame WARNING - Return signal but instruction at %d wasn't OpCall?\n", ipBeforeExecute)
						}
					}
				}
				execErr = nil               // Clear the signal error
				continue runSingleFrameLoop // Skip default IP advance
			}
		}

		// --- Handle REAL Execution Errors (within callback context) ---
		if execErr != nil {
			if debugEnabled {
				debugf(">>> DEBUG VM: runSingleCallbackFrame Instruction %s at IP=%d resulted in error: %v. Handling...\n", opDefBeforeExecute.Name, ipBeforeExecute, execErr)
			}
			var pyErrInstance error
			if errObj, ok := execErr.(error); ok {
				_, isObjErr := execErr.(*object.Error)
				_, isStopIterErr := execErr.(*object.StopIterationError)
				if isObjErr || isStopIterErr {
					pyErrInstance = errObj
				} else {
					pyErrInstance = object.NewError(consts.RuntimeError, consts.VMErrV, execErr)
				}
			} else {
				pyErrInstance = object.NewError(consts.InternalError, consts.VMErrUnknownNonErrorTypeReturnedTValue, execErr, execErr)
			}
			handlerFound := false
			// Only handle exceptions relevant to frames >= targetFrameIndex
			for len(vm.handlerStack) > 0 && vm.handlerStack[len(vm.handlerStack)-1].FrameIndex >= targetFrameIndex {
				handler := vm.handlerStack[len(vm.handlerStack)-1]
				vm.handlerStack = vm.handlerStack[:len(vm.handlerStack)-1]
				handlerFound = true
				if debugEnabled {
					debugf(">>> DEBUG VM: runSingleCallbackFrame found handler targeting frame %d, exceptIP=%d\n", handler.FrameIndex, handler.ExceptTargetIP)
				}
				for vm.frameIndex > handler.FrameIndex && vm.frameIndex >= targetFrameIndex {
					if vm.frameIndex < targetFrameIndex {
						runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorFrameIndexTargetDuring)
						break runSingleFrameLoop
					}
					if debugEnabled {
						debugf(">>> DEBUG VM: runSingleCallbackFrame unwinding frame %d for exception\n", vm.frameIndex)
					}
					vm.popFrame()
				}
				if vm.frameIndex != handler.FrameIndex {
					runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorFrameIndexMismatchAfter, handler.FrameIndex, vm.frameIndex)
					break runSingleFrameLoop
				}
				currentFrame = vm.currentFrame()
				if handler.StackPointerLevel < 0 || handler.StackPointerLevel > vm.sp {
					runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorInvalidSPLevelD, handler.StackPointerLevel, vm.sp)
					break runSingleFrameLoop
				}
				if debugEnabled {
					debugf(">>> DEBUG VM: runSingleCallbackFrame unwinding stack from SP %d to %d\n", vm.sp, handler.StackPointerLevel)
				}
				for i := handler.StackPointerLevel; i < vm.sp; i++ {
					vm.stack[i] = nil
				}
				vm.sp = handler.StackPointerLevel
				var pyErrorObject object.Object
				if objErr, ok := pyErrInstance.(object.Object); ok {
					pyErrorObject = objErr
				} else {
					pyErrorObject = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorCannotPushNonObject, pyErrInstance)
				}
				errPush := vm.push(pyErrorObject)
				if errPush != nil {
					runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorStackOverflowPushingException, errPush)
					break runSingleFrameLoop
				}
				if debugEnabled {
					debugf(">>> DEBUG VM: runSingleCallbackFrame pushed exception %s, Jumping to handler IP %d\n", objInspect(pyErrorObject), handler.ExceptTargetIP)
				}
				targetIP := handler.ExceptTargetIP
				if targetIP < 0 || targetIP >= len(currentFrame.Instructions()) {
					runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorInvalidExceptTargetIPDIn, targetIP)
					break runSingleFrameLoop
				}
				currentFrame.ip = targetIP - 1
				continue runSingleFrameLoop // Continue execution in the handler
			}
			if !handlerFound {
				if debugEnabled {
					debugln(">>> DEBUG VM:   runSingleCallbackFrame no handler found, propagating error")
				}
				runErr = pyErrInstance
				break runSingleFrameLoop
			}
		} // End Error Handling

		// --- Advance IP for NEXT cycle (if not handled by jump/return) ---
		if !ipWasSetByJump && !isReturnSignal {
			operandWidth := 0
			if opDefBeforeExecute != nil {
				for _, w := range opDefBeforeExecute.OperandWidths {
					operandWidth += w
				}
			}
			currentFrame.ip += operandWidth
			if debugEnabled {
				debugf(">>> DEBUG VM: runSingleCallbackFrame Normal Advance: IP set to %d\n", currentFrame.ip) // Optional noise reduction
			}
		}

	} // End callback execution loop

	return runErr
}

// executeInstruction executes the instruction at currentFrame.ip.
// It modifies currentFrame.ip *only* for jumps.
// It returns ipWasSet=true if it handled control flow (jump, call, return),
// otherwise it returns ipWasSet=false.
// It also returns any execution error encountered.
// --- executeInstruction (using return signals) ---
// Used internally by executeInstruction to signal returns to the Run loop.
var ErrReturnSignal = errors.New("signal: return value")
var ErrVoidReturnSignal = errors.New("signal: void return")

func (vm *VM) executeInstruction(currentFrame *Frame) (ipWasSetByJump bool, execErr error) {
	ip := currentFrame.ip
	if currentFrame.cl == nil || currentFrame.cl.Fn == nil {
		return false, fmt.Errorf(consts.VMErrInternalVMErrorFrameHasNoFunction, ip)
	}
	instructions := currentFrame.cl.Fn.Instructions
	frameConstants := currentFrame.constants
	op := Opcode(instructions[ip])
	opDef := definitionsByOpcode[byte(op)]
	if opDef == nil {
		return false, fmt.Errorf(consts.VMErrInternalVMErrorUnknownOpcodeDAt, op, ip)
	}
	opName := opDef.Name

	ipWasSetByJump = false // Default: Run loop advances IP

	var readOperands [3]int
	operandsStr := ""
	if widths := opDef.OperandWidths; len(widths) > 0 {
		totalOperandBytes := operandBytesByOpcode[byte(op)]
		if ip+1+totalOperandBytes > len(instructions) {
			return false, fmt.Errorf(consts.VMErrSBoundsErrorReadingOperandsIpD, opDef.Name, ip, totalOperandBytes, len(instructions))
		}
		offset := ip + 1
		for i, w := range widths {
			switch w {
			case 1:
				readOperands[i] = int(instructions[offset])
			case 2:
				readOperands[i] = int(instructions[offset])<<8 | int(instructions[offset+1])
			default:
				return false, fmt.Errorf(consts.VMErrUnsupportedOperandWidthDForS, w, opDef.Name)
			}
			offset += w
		}
		if debugEnabled {
			switch len(widths) {
			case 1:
				operandsStr = fmt.Sprintf(" Operands: [%d]", readOperands[0])
			case 2:
				operandsStr = fmt.Sprintf(" Operands: [%d %d]", readOperands[0], readOperands[1])
			case 3:
				operandsStr = fmt.Sprintf(" Operands: [%d %d %d]", readOperands[0], readOperands[1], readOperands[2])
			}
		}
	}
	if debugEnabled {
		debugf(">>> DEBUG VM: Exec: Frame=%d(%s) IP=%d SP=%d Op=%s%s\n", vm.frameIndex, currentFrame.cl.Fn.Name, ip, vm.sp, opName, operandsStr)
	}

	switch op {
	// --- Constants and Literals ---
	case OpConstant:
		constIndex := readOperands[0]
		// <<< Use frameConstants >>>
		if int(constIndex) >= len(frameConstants) {
			execErr = fmt.Errorf(consts.VMErrInvalidConstantIndexDMaxD, constIndex, len(frameConstants)-1)
			break
		}
		constantValue := frameConstants[constIndex] // <<< Use frameConstants
		// if int(constIndex) >= len(vm.constants) { execErr = fmt.Errorf("invalid constant index %d (max %d)", constIndex, len(vm.constants)-1); break }
		// constantValue := vm.constants[constIndex]
		if debugEnabled {
			debugf("    Constant[%d] = %s\n", constIndex, objInspect(constantValue))
		}
		execErr = vm.push(constantValue)
	case OpTrue:
		execErr = vm.push(object.TRUE)
	case OpFalse:
		execErr = vm.push(object.FALSE)
	case OpNull:
		execErr = vm.push(object.NULL)
	// --- Stack Manipulation ---
	case OpPop:
		_, execErr = vm.pop()
	case OpDup:
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpDup)
			break
		}
		top, err := vm.peek(0)
		if err != nil {
			execErr = err
		} else {
			if debugEnabled {
				debugf("    OpDup: Duplicating %s\n", objInspect(top))
			}
			execErr = vm.push(top)
		}
	case OpDup2:
		if vm.sp < 2 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpDup2)
			break
		}
		first, second := vm.stack[vm.sp-2], vm.stack[vm.sp-1]
		if err := vm.push(first); err != nil {
			execErr = err
			break
		}
		execErr = vm.push(second)
	// --- Arithmetic, Comparison, Logical, Prefix ---
	case OpAdd, OpSubtract, OpMultiply, OpDivide, OpModulo, OpFloorDivide, OpPower,
		OpBitAnd, OpBitOr, OpBitXor, OpShiftLeft, OpShiftRight, OpIs, OpIsNot:
		execErr = vm.executeBinaryOperation(op)
	case OpEqual, OpNotEqual, OpGreaterThan, OpGreaterThanEqual, OpLesserThan, OpLesserThanEqual:
		execErr = vm.executeComparison(op)
	case OpIn:
		execErr = vm.executeInOperation()
	case OpBang:
		execErr = vm.executeBangOperator()
	case OpMinus, OpPos, OpBitwiseNot:
		execErr = vm.executeUnaryOperator(op)
	// --- Variable Access ---
	// case OpSetGlobal:
	// 	globalIndex := readOperands[0]
	// 	if vm.sp < 1 { execErr = fmt.Errorf("stack underflow for OpSetGlobal"); break }
	// 	val, err := vm.pop(); if err != nil { execErr = err; break }
	// 	if int(globalIndex) >= len(vm.globals) { execErr = fmt.Errorf("global index %d out of bounds (%d)", globalIndex, len(vm.globals)); break }
	// 	debugf("    SetGlobal[%d] = %s\n", globalIndex, objInspect(val));
	// 	vm.globals[globalIndex] = val
	case OpSetGlobal:
		globalIndex := readOperands[0] // Note: Index is relative to the *compiler's* global scope
		// globalName := "" // We need the name to set in the Env!

		// *** PROBLEM: OpSetGlobal only has an index, not the name! ***
		// We cannot easily use the frame's Env without knowing the *name*
		// that corresponds to the compiler's globalIndex.

		// --- TEMPORARY: Continue polluting vm.globals for modules ---
		// --- TODO: Redesign OpSetGlobal/Compiler to handle module envs ---
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetGlobal)
			break
		}
		val, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		vm.ensureGlobal(int(globalIndex))
		if debugEnabled {
			debugf("    SetGlobal (VM wide) [%d] = %s\n", globalIndex, objInspect(val))
		}
		vm.globalSlots()[globalIndex] = val
	// case OpGetGlobal:
	// 	globalIndex := readOperands[0]
	// 	if int(globalIndex) >= len(vm.globals) { execErr = fmt.Errorf("global index %d out of bounds (%d)", globalIndex, len(vm.globals)); break }
	// 	val := vm.globals[globalIndex]; if val == nil { val = object.NULL }
	// 	debugf("    GetGlobal[%d] = %s\n", globalIndex, objInspect(val));
	// 	execErr = vm.push(val)
	case OpGetGlobal:
		globalIndex := readOperands[0]
		// globalName := "" // Need name again!

		// --- TEMPORARY: Read from vm.globals ---
		// --- TODO: Redesign OpGetGlobal/Compiler ---
		vm.ensureGlobal(int(globalIndex))
		val := vm.globalSlots()[globalIndex]
		if val == nil {
			execErr = object.NewError(consts.NameError, consts.EvalExpressionsNameNotDefined, vm.globalNameForIndex(int(globalIndex)))
			break
		}
		if debugEnabled {
			debugf("    GetGlobal (VM wide) [%d] = %s\n", globalIndex, objInspect(val))
		}
		execErr = vm.push(val)
	case OpSetLocal:
		localIndex := readOperands[0]
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetLocal)
			break
		}
		val, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		targetSlot := currentFrame.basePointer + 1 + int(localIndex) // Use +1 offset
		if targetSlot < 0 || targetSlot >= StackSize {
			execErr = fmt.Errorf(consts.VMErrInvalidTargetSlotDForOpSetLocalBp, targetSlot, currentFrame.basePointer, localIndex)
			break
		}
		maxLocals := 0
		if currentFrame.cl != nil && currentFrame.cl.Fn != nil {
			maxLocals = currentFrame.cl.Fn.NumLocals
		}
		if targetSlot >= currentFrame.basePointer+1+maxLocals {
			execErr = fmt.Errorf(consts.VMErrInternalErrorOpSetLocalTargetSlotDBeyond, targetSlot, currentFrame.basePointer+1+maxLocals)
			break
		}
		if debugEnabled {
			debugf("    SetLocal[idx=%d, slot=%d] = %s (BP=%d)\n", localIndex, targetSlot, objInspect(val), currentFrame.basePointer)
		}
		vm.stack[targetSlot] = val
	case OpGetLocal:
		localIndex := readOperands[0]
		targetSlot := currentFrame.basePointer + 1 + int(localIndex) // Use +1 offset
		maxLocals := 0
		if currentFrame.cl != nil && currentFrame.cl.Fn != nil {
			maxLocals = currentFrame.cl.Fn.NumLocals
		}
		if int(localIndex) < 0 || int(localIndex) >= maxLocals {
			execErr = fmt.Errorf(consts.VMErrInternalErrorAccessingInvalidLocalIndexD, localIndex, maxLocals)
			break
		}
		if targetSlot < 0 || targetSlot >= StackSize {
			execErr = fmt.Errorf(consts.VMErrInternalErrorCalculatedInvalidStackSlotD, targetSlot, localIndex, currentFrame.basePointer)
			break
		}
		var val object.Object
		// Access slot directly, treat nil as NULL
		val = vm.stack[targetSlot]
		if val == nil {
			val = object.NULL
		}
		if debugEnabled {
			debugf("    GetLocal[idx=%d, slot=%d] -> %s (BP=%d)\n", localIndex, targetSlot, objInspect(val), currentFrame.basePointer)
		}
		execErr = vm.push(val)
	case OpSetFree:
		freeIndex := readOperands[0]
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetFree)
			break
		}
		val, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if currentFrame.cl == nil || int(freeIndex) >= len(currentFrame.cl.Free) {
			execErr = fmt.Errorf(consts.VMErrInvalidFreeVarIndexDLenD, freeIndex, len(currentFrame.cl.Free))
			break
		}
		if debugEnabled {
			debugf("    SetFree[%d] = %s\n", freeIndex, objInspect(val))
		}
		currentFrame.cl.Free[freeIndex] = val
	case OpGetFree:
		freeIndex := readOperands[0]
		if currentFrame.cl == nil || int(freeIndex) >= len(currentFrame.cl.Free) {
			execErr = fmt.Errorf(consts.VMErrInvalidFreeVarIndexDLenD, freeIndex, len(currentFrame.cl.Free))
			break
		}
		val := currentFrame.cl.Free[freeIndex]
		if val == nil {
			val = object.NULL
		}
		if debugEnabled {
			debugf("    GetFree[%d] = %s\n", freeIndex, objInspect(val))
		}
		execErr = vm.push(val)
	case OpGetBuiltin:
		builtinIndex := readOperands[0]
		if int(builtinIndex) >= len(vm.builtins) {
			execErr = fmt.Errorf(consts.VMErrInvalidBuiltinIndexD, builtinIndex)
			break
		}
		builtin := vm.builtins[builtinIndex]
		if debugEnabled {
			debugf("    GetBuiltin[%d] = %s\n", builtinIndex, objInspect(builtin))
		}
		execErr = vm.push(builtin)
	case OpGetCurrentClosure:
		execErr = vm.push(currentFrame.cl)
	case OpGetParentLocal:
		localIndex := readOperands[0]
		if vm.frameIndex < 1 {
			execErr = fmt.Errorf(consts.VMErrOpGetParentLocalUsedWithoutAParentFrame)
			break
		}
		parent := vm.frames[vm.frameIndex-1]
		slot := parent.basePointer + 1 + localIndex
		if slot < 0 || slot >= vm.sp {
			execErr = fmt.Errorf(consts.VMErrInvalidParentLocalSlotD, slot)
			break
		}
		value := vm.stack[slot]
		if value == nil {
			value = object.NULL
		}
		execErr = vm.push(value)
	// --- Collections ---
	case OpArray:
		numElements := readOperands[0]
		if vm.sp < numElements {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpArrayNeedDHave, numElements, vm.sp)
			break
		}
		if debugEnabled {
			debugf("    OpArray: Building list with %d elements from SP=%d\n", numElements, vm.sp)
		}
		elements, err := vm.buildCollection(vm.sp-numElements, vm.sp)
		if err != nil {
			execErr = err
			break
		}
		vm.sp -= numElements
		listObj := &object.List{Elements: elements}
		if debugEnabled {
			debugf("    OpArray: Pushing %s\n", objInspect(listObj))
		}
		execErr = vm.push(listObj)
	case OpTuple:
		numElements := readOperands[0]
		if vm.sp < numElements {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpTupleNeedDHave, numElements, vm.sp)
			break
		}
		if debugEnabled {
			debugf("    OpTuple: Building tuple with %d elements from SP=%d\n", numElements, vm.sp)
		}
		elements, err := vm.buildCollection(vm.sp-numElements, vm.sp)
		if err != nil {
			execErr = err
			break
		}
		vm.sp -= numElements
		tupleObj := &object.Tuple{Elements: elements}
		if debugEnabled {
			debugf("    OpTuple: Pushing %s\n", objInspect(tupleObj))
		}
		execErr = vm.push(tupleObj)
	case OpSet:
		numElements := readOperands[0]
		if vm.sp < numElements {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetNeedDHave, numElements, vm.sp)
			break
		}
		if debugEnabled {
			debugf("    OpSet: Building set with %d elements from SP=%d\n", numElements, vm.sp)
		}
		elementsSlice, err := vm.buildCollection(vm.sp-numElements, vm.sp)
		if err != nil {
			execErr = err
			break
		}
		vm.sp -= numElements
		set := &object.Set{Elements: make(map[object.HashKey]object.Object, numElements)}
		for _, elem := range elementsSlice {
			hashableElem, ok := elem.(object.Hashable)
			if !ok {
				execErr = object.NewError(consts.TypeError, consts.VMErrUnhashableTypeSInSetLiteral, elem.Type())
				break
			}
			hKey, hErr := hashableElem.HashKey()
			if hErr != nil {
				execErr = object.NewError(consts.TypeError, consts.VMErrFailedToHashElementForSetV, hErr)
				break
			}
			set.Elements[hKey] = elem
		}
		if execErr != nil {
			break
		}
		if debugEnabled {
			debugf("    OpSet: Pushing %s\n", objInspect(set))
		}
		execErr = vm.push(set)
	case OpHash:
		numPairs := readOperands[0]
		itemsNeeded := numPairs * 2
		if vm.sp < itemsNeeded {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpHashNeedDHave, itemsNeeded, vm.sp)
			break
		}
		if debugEnabled {
			debugf("    OpHash: Building dict with %d pairs from SP=%d\n", numPairs, vm.sp)
		}
		startIndex := vm.sp - itemsNeeded
		if startIndex < 0 {
			execErr = fmt.Errorf(consts.VMErrInternalErrorInvalidStartIndexBuildingHash)
			break
		}
		dictObj := &object.Dict{Pairs: make(map[object.HashKey]object.DictPair, numPairs)}
		for i := startIndex; i < vm.sp; i += 2 {
			key := vm.stack[i]
			value := vm.stack[i+1]
			hashableKey, ok := key.(object.Hashable)
			if !ok {
				execErr = object.NewError(consts.TypeError, consts.VMErrUnhashableTypeSAsDictKey, key.Type())
				break
			}
			hashKeyVal, err := hashableKey.HashKey()
			if err != nil {
				execErr = object.NewError(consts.TypeError, consts.VMErrFailedToHashKeyV, err)
				break
			}
			dictObj.SetPairHash(hashKeyVal, key, value)
		}
		if execErr != nil {
			break
		}
		for i := startIndex; i < vm.sp; i++ {
			vm.stack[i] = nil
		}
		vm.sp = startIndex
		if debugEnabled {
			debugf("    OpHash: Pushing %s\n", objInspect(dictObj))
		}
		execErr = vm.push(dictObj)
	case OpIndex:
		if vm.sp < 2 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpIndex)
			break
		}
		index, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		left, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpIndex: Collection=%s, Index=%s\n", objInspect(left), objInspect(index))
		}
		execErr = vm.executeIndexOperation(left, index)
	case OpSlice:
		execErr = vm.executeSliceOperation()
	case OpSetIndex:
		if vm.sp < 3 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetIndex)
			break
		}
		value, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		index, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		collection, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpSetIndex: Collection=%s, Index=%s, Value=%s\n", objInspect(collection), objInspect(index), objInspect(value))
		}
		execErr = vm.executeIndexAssignment(collection, index, value)
	case OpDelIndex:
		index, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		collection, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if deleter, ok := collection.(object.ItemDeleter); ok {
			if result := deleter.DeleteObjectItem(index); object.IsError(result) {
				execErr = object.AsError(result)
				if execErr == nil {
					execErr = fmt.Errorf("%s", result.Inspect())
				}
			}
			break
		}
		if list, ok := collection.(*object.List); ok {
			idxObj, ok := index.(*object.Integer)
			if !ok {
				execErr = object.NewError(consts.TypeError, consts.VMErrListIndicesMustBeIntegers)
				break
			}
			idx := int(idxObj.Value)
			if idx < 0 {
				idx += len(list.Elements)
			}
			if idx < 0 || idx >= len(list.Elements) {
				execErr = object.NewError(consts.IndexError, consts.EvalExpressionsListAssignmentIndexOutOfRange)
				break
			}
			list.Elements = append(list.Elements[:idx], list.Elements[idx+1:]...)
			break
		}
		execErr = object.NewError(consts.TypeError, consts.STRINGFORMATER_ObjectDoesNotSupportItemDeletion, collection.Type())
	case OpGetIter:
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpGetIter)
			break
		}
		iterable, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpGetIter: Getting iterator for %s\n", objInspect(iterable))
		}
		iterator, errIter := vm.getObjectIterator(iterable)
		if errIter != nil {
			execErr = errIter
			break
		}
		if debugEnabled {
			debugf("    OpGetIter: Pushing iterator %s\n", objInspect(iterator))
		}
		execErr = vm.push(iterator)
	// --- Attributes and Methods ---
	case OpGetAttribute:
		nameConstIdx := readOperands[0]
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpGetAttributeObject)
			break
		}
		// nameObj, ok := vm.constants[nameConstIdx].(*object.String); if !ok { execErr = fmt.Errorf("invalid attr name constant %d (not String)", nameConstIdx); break }
		nameObj, ok := frameConstants[nameConstIdx].(*object.String)
		if !ok {
			execErr = fmt.Errorf(consts.VMErrInvalidAttrNameConstantDNotString, nameConstIdx)
			break
		}
		obj, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpGetAttribute: Object=%s, AttrName=%q\n", objInspect(obj), nameObj.Value)
		}
		execErr = vm.executeGetAttribute(obj, nameObj.Value)
	case OpSetAttribute:
		nameConstIdx := readOperands[0]
		frameConstants := currentFrame.constants // Use correct pool

		if vm.sp < 2 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSetAttributeValueObject)
			break
		}

		// --- Resolve Attribute Name ---
		var attributeName string
		nameObj, ok := frameConstants[nameConstIdx].(*object.String)
		if !ok {
			execErr = fmt.Errorf(consts.VMErrInvalidAttrNameConstantDNotString2, nameConstIdx, vm.frameIndex)
			break
		}
		attributeName = nameObj.Value
		// --- End Resolve ---

		// Pop value and object
		value, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		obj, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}

		// Log using the resolved name
		if debugEnabled {
			debugf("    OpSetAttribute: Object=%s, AttrName=\"%s\", Value=%s\n", objInspect(obj), attributeName, objInspect(value))
		}

		// Call helper with the resolved *string* name
		execErr = vm.executeSetAttribute(obj, attributeName, value)
	// --- Functions, Closures, Classes ---
	// case OpClosure:
	// 	constIndex := readOperands[0]; numFree := readOperands[1]
	// 	// <<< Use frameConstants >>>
	//     compiledFn, ok := frameConstants[constIndex].(*CompiledFunction)
	//     if !ok {
	//         execErr = fmt.Errorf("constant %d is not a CompiledFunction", constIndex)
	//         break
	//     }
	// 	// compiledFn, ok := vm.constants[constIndex].(*CompiledFunction); if !ok { execErr = fmt.Errorf("constant %d is not a CompiledFunction", constIndex); break }
	// 	debugf("    OpClosure: Reading %d free vars (SP before pop: %d)\n", numFree, vm.sp);
	// 	if vm.sp < int(numFree) { execErr = fmt.Errorf("stack underflow popping free vars for closure (need %d, have %d)", numFree, vm.sp); break }
	// 	freeVars := make([]object.Object, numFree)
	// 	for i := int(numFree) - 1; i >= 0; i-- { freeVars[i], execErr = vm.pop(); if execErr != nil { execErr = fmt.Errorf("OpClosure pop free var error (index %d): %w", i, execErr); break } ;
	// 	debugf("    OpClosure: Popped free var %d: %s\n", i, objInspect(freeVars[i])) }
	// 	if execErr != nil { break }; closure := &Closure{Fn: compiledFn, Free: freeVars};
	// 	debugf("    OpClosure: Pushing %s\n", objInspect(closure));
	// 	execErr = vm.push(closure)
	case OpClosure:
		constIndex := readOperands[0]
		numFree := readOperands[1]
		frameConstants := currentFrame.constants // Get constants from the frame *creating* the closure

		compiledFn, ok := frameConstants[constIndex].(*CompiledFunction)
		if !ok {
			execErr = fmt.Errorf(consts.VMErrConstantDIsNotACompiledFunction, constIndex)
			break
		}
		if debugEnabled {
			debugf("    OpClosure: Reading %d free vars (SP before pop: %d)\n", numFree, vm.sp)
		}
		if vm.sp < int(numFree) {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowPoppingFreeVarsForClosure, numFree, vm.sp)
			break
		}
		freeVars := make([]object.Object, numFree)
		for i := int(numFree) - 1; i >= 0; i-- {
			freeVars[i], execErr = vm.pop()
			if execErr != nil {
				execErr = fmt.Errorf(consts.VMErrOpClosurePopFreeVarErrorIndexD, i, execErr)
				break
			}
			if debugEnabled {
				debugf("    OpClosure: Popped free var %d: %s\n", i, objInspect(freeVars[i]))
			}
		}
		if execErr != nil {
			break
		}

		// <<< Create closure with reference to the correct constants pool >>>
		if debugEnabled {
			debugf("    OpClosure: Creating closure for '%s' using constants pool (len %d) from frame %d\n", compiledFn.Name, len(frameConstants), vm.frameIndex)
		}
		closure := &Closure{Fn: compiledFn, Free: freeVars, Constants: frameConstants}

		if debugEnabled {
			debugf("    OpClosure: Pushing %s\n", objInspect(closure))
		}
		execErr = vm.push(closure)
	case OpBuildClass:
		numMethods := readOperands[0]
		numClassVars := readOperands[1]
		numBases := readOperands[2]
		itemsToPop := (numMethods+numClassVars)*2 + numBases + 1
		if vm.sp < itemsToPop {
			execErr = fmt.Errorf(consts.VMErrOpBuildClassStackUnderflowNeedDItemsHave, itemsToPop, vm.sp)
			break
		}
		methods := make(map[string]object.Object, numMethods)
		for i := 0; i < numMethods; i++ {
			closureObj, err := vm.pop()
			if err != nil {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassPopClosureErrW, err)
				break
			}
			nameObj, err := vm.pop()
			if err != nil {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassPopNameErrW, err)
				break
			}
			nameStr, ok := nameObj.(*object.String)
			if !ok {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassExpectedStringNameGotS, nameObj.Type())
				break
			}
			methods[nameStr.Value] = closureObj
		}
		if execErr != nil {
			break
		}
		classVars := make(map[string]object.Object, numClassVars)
		for i := 0; i < numClassVars; i++ {
			nameObj, err := vm.pop()
			if err != nil {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassPopClassVarNameErrW, err)
				break
			}
			nameStr, ok := nameObj.(*object.String)
			if !ok {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassExpectedStringClassVarNameGot, nameObj.Type())
				break
			}
			value, err := vm.pop()
			if err != nil {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassPopClassVarValueErrW, err)
				break
			}
			classVars[nameStr.Value] = value
		}
		if execErr != nil {
			break
		}
		superclasses := make([]*object.Class, 0, numBases+1)
		for i := 0; i < numBases; i++ {
			baseObj, err := vm.pop()
			if err != nil {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassPopBaseClassErrW, err)
				break
			}
			baseClass, ok := baseObj.(*object.Class)
			if !ok {
				execErr = fmt.Errorf(consts.VMErrOpBuildClassExpectedClassBaseGotS, baseObj.Type())
				break
			}
			superclasses = append([]*object.Class{baseClass}, superclasses...)
		}
		if execErr != nil {
			break
		}
		if len(superclasses) == 0 {
			superclasses = []*object.Class{object.ObjectClass}
		}
		classNameObj, err := vm.pop()
		if err != nil {
			execErr = fmt.Errorf(consts.VMErrOpBuildClassPopClassNameErrW, err)
			break
		}
		classNameStr, ok := classNameObj.(*object.String)
		if !ok {
			execErr = fmt.Errorf(consts.VMErrOpBuildClassExpectedStringClassNameGotS, classNameObj.Type())
			break
		}
		classEnv := object.NewEnvironment()
		for name, value := range classVars {
			classEnv.Set(name, value)
		}
		classObj := &object.Class{
			Name:           classNameStr.Value,
			Superclasses:   superclasses,
			Methods:        methods,
			ClassVariables: classEnv,
		}
		mro, errMRO := object.ComputeMRO(classObj, object.ObjectClass)
		if errMRO != nil {
			execErr = object.NewError(consts.TypeError, errMRO.Error())
			break
		}
		classObj.MRO = mro
		for _, methodObj := range methods {
			switch method := methodObj.(type) {
			case *Closure:
				method.DeclaringClass = classObj
			case *object.StaticMethod:
				if closure, ok := method.Function.(*Closure); ok {
					closure.DeclaringClass = classObj
				}
			case *object.ClassMethod:
				if closure, ok := method.Function.(*Closure); ok {
					closure.DeclaringClass = classObj
				}
			}
		}
		execErr = vm.push(classObj)
	case OpImportName:
		nameIndex := readOperands[0]
		moduleNameObj, ok := frameConstants[nameIndex].(*object.String)
		if !ok {
			return false, fmt.Errorf(consts.VMErrInvalidModuleNameConstantD, nameIndex)
		}
		moduleName := moduleNameObj.Value

		moduleObject, importErr := vm.importer.ImportModule(moduleName) // <<< Delegate

		if importErr != nil {
			// ImportModule returns Swalang error or Go error wrapped
			// Convert Go error if necessary
			if _, isPyErr := importErr.(*object.Error); !isPyErr {
				// If it's not already a Swalang Error, wrap it
				execErr = object.NewErrorFromGoErr(importErr) // Use helper to wrap
			} else {
				execErr = importErr // It was already a Swalang error
			}
		} else {
			execErr = vm.push(moduleObject) // Push the successfully imported module
		}
		// Import itself doesn't count as a jump, Run loop advances IP normally
		return false, execErr
	// --- Exception Handling ---
	case OpPushExceptionHandler:
		exceptTarget := readOperands[0]
		finallyTarget := readOperands[1]
		if exceptTarget < 0 || exceptTarget >= len(instructions) {
			execErr = fmt.Errorf(consts.VMErrInvalidExceptTargetDInOpPushExceptionHandler, exceptTarget)
			break
		}
		if finallyTarget != 0 && (finallyTarget < 0 || finallyTarget >= len(instructions)) {
			execErr = fmt.Errorf(consts.VMErrInvalidFinallyTargetDInOpPushExceptionHandler, finallyTarget)
			break
		}
		handler := &ExceptionHandler{ExceptTargetIP: exceptTarget, FinallyTargetIP: finallyTarget, StackPointerLevel: vm.sp, FrameIndex: vm.frameIndex}
		if debugEnabled {
			debugf("    OpPushExceptionHandler: ExceptIP=%d, FinallyIP=%d, SPLevel=%d, Frame=%d\n", exceptTarget, finallyTarget, vm.sp, vm.frameIndex)
		}
		vm.handlerStack = append(vm.handlerStack, handler)
	case OpPopExceptionHandler:
		if len(vm.handlerStack) == 0 {
			execErr = fmt.Errorf(consts.VMErrInternalVMErrorOpPopExceptionHandlerWithEmptyHandler)
			break
		}
		if debugEnabled {
			debugf("    OpPopExceptionHandler: Popping handler\n")
		}
		vm.handlerStack = vm.handlerStack[:len(vm.handlerStack)-1]
	case OpSwap:
		if vm.sp < 2 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpSwap)
			break
		}
		obj1, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		obj2, err := vm.pop()
		if err != nil {
			_ = vm.push(obj1)
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpSwap: Swapping %s and %s\n", objInspect(obj1), objInspect(obj2))
		}
		err = vm.push(obj1)
		if err != nil {
			execErr = err
			break
		}
		execErr = vm.push(obj2)
	case OpIsInstance:
		if vm.sp < 2 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpIsInstance)
			break
		}
		classInfo, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		obj, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpIsInstance: Checking if %s is instance of %s\n", objInspect(obj), objInspect(classInfo))
		}
		resultBool, err := vm.isInstance(obj, classInfo)
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("      Result: %t\n", resultBool)
		}
		if resultBool {
			err = vm.push(object.TRUE)
		} else {
			err = vm.push(object.FALSE)
		}
		execErr = err
	case OpRaise:
		if vm.sp < 1 {
			execErr = fmt.Errorf(consts.VMErrStackUnderflowForOpRaise)
			break
		}
		exceptionObj, err := vm.pop()
		if err != nil {
			execErr = err
			break
		}
		if debugEnabled {
			debugf("    OpRaise: Raising %s\n", objInspect(exceptionObj))
		}
		switch raised := exceptionObj.(type) {
		case *object.Error:
			execErr = raised
		case *object.StopIterationError:
			execErr = raised
		case *object.Instance:
			execErr = vm.errorFromExceptionInstance(raised)
		case *Instance:
			if raised.Class != nil {
				execErr = vm.errorFromExceptionInstance(&object.Instance{Class: raised.Class, Env: raised.Env})
			} else {
				execErr = object.NewError(consts.TypeError, consts.VMErrExceptionsMustDeriveFromBaseExceptionNotS, exceptionObj.Type())
			}
		case *object.Class:
			if isExceptionClass(raised) {
				execErr = &object.Error{ErrorClass: raised, Message: ""}
			} else {
				execErr = object.NewError(consts.TypeError, consts.VMErrExceptionsMustDeriveFromBaseExceptionNotS, exceptionObj.Type())
			}
		default:
			execErr = object.NewError(consts.TypeError, consts.VMErrExceptionsMustDeriveFromBaseExceptionNotS, exceptionObj.Type())
		}

	// --- Jumps (Modify IP directly, return ipWasSet=true) ---
	case OpJump:
		jumpPos := readOperands[0]
		if jumpPos < 0 || jumpPos >= len(instructions) {
			return true, fmt.Errorf(consts.VMErrOpJumpTargetDOutOfBounds0, jumpPos, len(instructions))
		}
		if debugEnabled {
			debugf("    OpJump: Jumping from IP %d to IP %d\n", ip, jumpPos)
		}
		currentFrame.ip = jumpPos - 1 // Set IP for *next* cycle calculation
		ipWasSetByJump = true
		return ipWasSetByJump, nil
	case OpJumpNotTruthy:
		jumpPos := readOperands[0]
		if jumpPos < 0 || jumpPos >= len(instructions) {
			return false, fmt.Errorf(consts.VMErrOpJumpNotTruthyTargetDOutOfBounds0, jumpPos, len(instructions))
		}
		if vm.sp < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowForOpJumpNotTruthyCondition)
		}
		condition, err := vm.pop()
		if err != nil {
			return false, err
		}
		isTrue := vm.isTruthy(condition)
		if debugEnabled {
			debugf("    OpJumpNotTruthy: Condition=%s (%t), Target IP=%d\n", objInspect(condition), !isTrue, jumpPos)
		}
		if !isTrue {
			if debugEnabled {
				debugf("        Jumping to %d\n", jumpPos)
			}
			currentFrame.ip = jumpPos - 1
			ipWasSetByJump = true
			return ipWasSetByJump, nil
		}
		// else: Fall through, ipWasSetByJump remains false
	case OpJumpIfTruthy:
		jumpPos := readOperands[0]
		if jumpPos < 0 || jumpPos >= len(instructions) {
			return false, fmt.Errorf(consts.VMErrOpJumpIfTruthyTargetDOutOfBounds0, jumpPos, len(instructions))
		}
		if vm.sp < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowForOpJumpIfTruthyCondition)
		}
		condition, err := vm.pop()
		if err != nil {
			return false, err
		}
		isTrue := vm.isTruthy(condition)
		if debugEnabled {
			debugf("    OpJumpIfTruthy: Condition=%s (%t), Target IP=%d\n", objInspect(condition), isTrue, jumpPos)
		}
		if isTrue {
			if debugEnabled {
				debugf("        Jumping to %d\n", jumpPos)
			}
			currentFrame.ip = jumpPos - 1
			ipWasSetByJump = true
			return ipWasSetByJump, nil
		}
		// else: Fall through, ipWasSetByJump remains false
	case OpForIter:
		jumpPos := readOperands[0]
		if jumpPos < 0 || jumpPos >= len(instructions) {
			return false, fmt.Errorf(consts.VMErrOpForIterTargetDOutOfBounds0, jumpPos, len(instructions))
		}
		if vm.sp < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowOpForIterRequiresIterator)
		}
		iterObj, err := vm.peek(0)
		if err != nil {
			return false, err
		}
		iterator, ok := iterObj.(object.Iterator)
		if !ok {
			return false, fmt.Errorf(consts.VMErrInternalVMErrorOpForIterExpectedIteratorGot, iterObj.Type())
		}
		nextVal, stop := iterator.Next()
		if debugEnabled {
			debugf("    OpForIter: Next() -> %s, Stop=%t, JumpTarget=%d\n", objInspect(nextVal), stop, jumpPos)
		}
		if stop {
			_, err = vm.pop()
			if err != nil {
				return false, err
			}
			if debugEnabled {
				debugf("        Iterator finished, jumping to %d\n", jumpPos)
			}
			currentFrame.ip = jumpPos - 1
			ipWasSetByJump = true
			return ipWasSetByJump, nil
		}
		err = vm.push(nextVal)
		if err != nil {
			return false, err
		}
		// else: Fall through (pushed value), ipWasSetByJump remains false

	case OpUnpackSequence:
		count := readOperands[0]
		seq, err := vm.pop()
		if err != nil {
			return false, err
		}

		var elements []object.Object
		switch s := seq.(type) {
		case *object.List:
			elements = s.Elements
		case *object.Tuple:
			elements = s.Elements
		default:
			return false, object.NewError(consts.TypeError, consts.VMErrSObjectIsNotIterable, seq.Type())
		}

		if len(elements) > count {
			return false, object.NewError(consts.ValueError, consts.TooManyValuesToUnpackExpected_NUMBERFORMATER, count)
		}
		if len(elements) < count {
			return false, object.NewError(consts.ValueError, consts.NotEnoughValuesToUnpackExpected_NUMBERFORMATER_Got_NUMBERFORMATER, count, len(elements))
		}

		// Push elements in reverse order
		for i := len(elements) - 1; i >= 0; i-- {
			if err := vm.push(elements[i]); err != nil {
				return false, err // Stack overflow
			}
		}

	// --- Calls & Returns (Frame change handles flow, DO NOT set ipWasSetByJump) ---
	case OpCall, OpCallKw:
		numArgs := readOperands[0]
		var kwargs *object.Dict
		if op == OpCallKw {
			kwargsObj, popErr := vm.pop()
			if popErr != nil {
				return false, fmt.Errorf(consts.VMErrStackUnderflowPoppingKeywordArgumentsW, popErr)
			}
			var ok bool
			kwargs, ok = kwargsObj.(*object.Dict)
			if !ok {
				return false, fmt.Errorf(consts.VMErrKeywordArgumentsMustBeADictGot, kwargsObj.Type())
			}
		}
		requiredOnStack := numArgs + 1
		if vm.sp < requiredOnStack {
			return false, fmt.Errorf(consts.VMErrStackUnderflowPreparingForOpCallNeedD, requiredOnStack, vm.sp)
		}
		callable, err := vm.peek(numArgs)
		if err != nil {
			return false, err
		}
		execErr = vm.dispatchCall(callable, numArgs, kwargs)
		return false, execErr
	case OpCallStar:
		total := readOperands[0]
		mask := readOperands[1]
		argsStart := vm.sp - total
		if argsStart < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowPreparingForOpCallStarNeedD, total+1, vm.sp)
		}
		callable := vm.stack[argsStart-1]
		flat := make([]object.Object, 0, total)
		for i := 0; i < total; i++ {
			arg := vm.stack[argsStart+i]
			if mask&(1<<i) == 0 {
				flat = append(flat, arg)
				continue
			}
			expanded, ok := expandStarArgument(arg)
			if !ok {
				return false, object.NewError(consts.TypeError, consts.VMErrArgumentAfterMustBeAnIterableNot, arg.Type())
			}
			flat = append(flat, expanded...)
		}
		vm.sp = argsStart - 1
		if err := vm.push(callable); err != nil {
			return false, err
		}
		for _, arg := range flat {
			if err := vm.push(arg); err != nil {
				return false, err
			}
		}
		execErr = vm.dispatchCall(callable, len(flat), nil)
		return false, execErr
	case OpCallStarKw:
		total := readOperands[0]
		mask := readOperands[1]
		kwargsObj, popErr := vm.pop()
		if popErr != nil {
			return false, fmt.Errorf(consts.VMErrStackUnderflowPoppingKeywordArgumentsW, popErr)
		}
		kwargs, ok := kwargsObj.(*object.Dict)
		if !ok {
			return false, fmt.Errorf(consts.VMErrKeywordArgumentsMustBeADictGot, kwargsObj.Type())
		}
		argsStart := vm.sp - total
		if argsStart < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowPreparingForOpCallStarKwNeedD, total+1, vm.sp)
		}
		callable := vm.stack[argsStart-1]
		flat := make([]object.Object, 0, total)
		for i := 0; i < total; i++ {
			arg := vm.stack[argsStart+i]
			if mask&(1<<i) == 0 {
				flat = append(flat, arg)
				continue
			}
			expanded, ok := expandStarArgument(arg)
			if !ok {
				return false, object.NewError(consts.TypeError, consts.VMErrArgumentAfterMustBeAnIterableNot, arg.Type())
			}
			flat = append(flat, expanded...)
		}
		vm.sp = argsStart - 1
		if err := vm.push(callable); err != nil {
			return false, err
		}
		for _, arg := range flat {
			if err := vm.push(arg); err != nil {
				return false, err
			}
		}
		execErr = vm.dispatchCall(callable, len(flat), kwargs)
		return false, execErr
	case OpDictMerge:
		srcObj, popErr := vm.pop()
		if popErr != nil {
			return false, fmt.Errorf(consts.VMErrStackUnderflowForOpDictMergeW, popErr)
		}
		src, ok := srcObj.(*object.Dict)
		if !ok {
			return false, object.NewError(consts.TypeError, consts.EvalExpressionsTypeErrorArgumentAfterStarStar, srcObj.Type())
		}
		dstObj, peekErr := vm.peek(0)
		if peekErr != nil {
			return false, peekErr
		}
		dst, ok := dstObj.(*object.Dict)
		if !ok {
			return false, object.NewError(consts.TypeError, consts.EvalExpressionsTypeErrorArgumentAfterStarStar, dstObj.Type())
		}
		for _, pair := range src.Pairs {
			dst.SetObjectItem(pair.Key, pair.Value)
		}
	case OpYield:
		value, err := vm.pop()
		if err != nil {
			return false, err
		}
		vm.yieldValue = value
		vm.yielded = true
		return false, nil
	case OpReturnValue:
		if vm.sp < 1 {
			return false, fmt.Errorf(consts.VMErrStackUnderflowForOpReturnValue)
		}
		returnValue, err := vm.pop()
		if err != nil {
			return false, err
		}
		if vm.frameIndex < 0 {
			return false, fmt.Errorf(consts.VMErrInternalErrorOpReturnValueWithNoFrameTo)
		}
		poppedFrame := vm.currentFrame() // Get frame *before* popping for context
		basePointer := poppedFrame.basePointer
		if basePointer < 0 {
			return false, fmt.Errorf(consts.VMErrInternalErrorInvalidBasepointerDForReturn, basePointer)
		}
		finalValue := returnValue
		// Handle __init__ return None -> self
		if poppedFrame.cl != nil && poppedFrame.cl.Fn != nil && poppedFrame.cl.Fn.Name == consts.DunderInit {
			selfSlot := basePointer + 1 // __init__'s first arg is self at BP+1
			if selfSlot >= 0 && selfSlot < StackSize {
				selfObj := vm.stack[selfSlot]
				if inst, ok := selfObj.(*Instance); ok {
					if returnValue != object.NULL {
						execErr = object.NewError(consts.TypeError, consts.VMErrInitShouldReturnNoneNotS, returnValue.Type())
					} else {
						finalValue = inst
						if debugEnabled {
							debugf("      Overriding return with 'self' instance: %s\n", objInspect(finalValue))
						}
					}
				} else {
					execErr = fmt.Errorf(consts.VMErrInternalVMErrorInitFrameExpectedInstance, selfSlot, selfObj)
				}
			} else {
				execErr = fmt.Errorf(consts.VMErrInternalVMErrorInitFrameInvalidSelf, selfSlot)
			}
			if execErr != nil {
				return false, execErr
			} // Return __init__ specific error
		}
		// Place return value at base pointer slot (overwriting func/closure)
		if basePointer >= StackSize {
			return false, fmt.Errorf(consts.VMErrInternalErrorBasepointerDOutOfBounds2, basePointer)
		}
		vm.stack[basePointer] = finalValue
		// Reset SP to point just AFTER the return value
		vm.sp = basePointer + 1
		if debugEnabled {
			debugf("    OpReturnValue: Prepared return value %s at slot %d. Signaling return.\n", objInspect(finalValue), basePointer)
		}
		return false, ErrReturnSignal // Use sentinel error, ipWasSetByJump is false
	case OpReturn: // Void return
		if vm.frameIndex < 0 {
			return false, fmt.Errorf(consts.VMErrInternalErrorOpReturnWithNoFrameTo)
		}
		poppedFrame := vm.currentFrame() // Get frame *before* popping
		basePointer := poppedFrame.basePointer
		if basePointer < 0 {
			return false, fmt.Errorf(consts.VMErrInternalErrorInvalidBasepointerDForReturn, basePointer)
		}
		var finalValue object.Object = object.NULL
		// Handle __init__ return None -> self
		if poppedFrame.cl != nil && poppedFrame.cl.Fn != nil && poppedFrame.cl.Fn.Name == consts.DunderInit {
			selfSlot := basePointer + 1 // __init__'s first arg is self at BP+1
			if selfSlot >= 0 && selfSlot < StackSize {
				selfObj := vm.stack[selfSlot]
				if inst, ok := selfObj.(*Instance); ok {
					finalValue = inst
					if debugEnabled {
						debugf("      Overriding return with 'self' instance: %s\n", objInspect(finalValue))
					}
				} else {
					execErr = fmt.Errorf(consts.VMErrInternalVMErrorInitFrameExpectedInstance, selfSlot, selfObj)
				}
			} else {
				execErr = fmt.Errorf(consts.VMErrInternalVMErrorInitFrameInvalidSelf, selfSlot)
			}
			if execErr != nil {
				return false, execErr
			} // Return __init__ specific error
		}
		// Place NULL/self at base pointer slot
		if basePointer >= StackSize {
			return false, fmt.Errorf(consts.VMErrInternalErrorBasepointerDOutOfBounds2, basePointer)
		}
		vm.stack[basePointer] = finalValue
		// Reset SP to point just AFTER the return value
		vm.sp = basePointer + 1
		if debugEnabled {
			debugf("    OpReturn: Prepared return value %s at slot %d. Signaling void return.\n", objInspect(finalValue), basePointer)
		}
		return false, ErrVoidReturnSignal // Use sentinel error, ipWasSetByJump is false

	default:
		execErr = fmt.Errorf(consts.VMErrUnknownUnhandledSExecuted, opName)
	} // End Opcode Switch

	// Return ipWasSetByJump=false and any error for normal instructions that fall through
	return ipWasSetByJump, execErr
}

func (vm *VM) Run() (runErr error) {
	// Defer panic recovery for the main run loop
	defer func() {
		if r := recover(); r != nil {
			// Create a Swalang error object from the panic
			runErr = object.NewError(consts.VMErrClassVMError, consts.VMErrPanicRecoveredInVMV, r)
			vm.frameIndex = -1 // Ensure termination
		}
	}()

runLoop:
	for {
		// --- 1. Termination Check ---
		if vm.frameIndex < 0 {
			break runLoop
		}

		// --- 3. Get Current State ---
		currentFrame := vm.frames[vm.frameIndex]
		if currentFrame == nil || currentFrame.cl == nil || currentFrame.cl.Fn == nil {
			runErr = fmt.Errorf(consts.VMErrInternalVMErrorInvalidCurrentFrameD, vm.frameIndex)
			vm.frameIndex = -1
			break runLoop
		}
		instructions := currentFrame.cl.Fn.Instructions

		// --- 4. Calculate IP for this cycle's execution ---
		ipToExecute := currentFrame.ip + 1

		// --- 5. Check IP Bounds ---
		if ipToExecute >= len(instructions) {
			vm.frameIndex = -1 // End of main script or a frame without a return
			break runLoop
		}

		// --- 6. Commit IP for this cycle ---
		currentFrame.ip = ipToExecute

		// --- Store state BEFORE execution might change it ---
		// frameIdxBefore := vm.frameIndex
		// ipBeforeExecute := ipToExecute

		// --- 8. Execute Instruction ---
		ipWasSetByJump, execErr := vm.executeInstruction(currentFrame)

		// --- 9. Handle Return Signals FIRST ---
		if execErr != nil {
			if errors.Is(execErr, ErrReturnSignal) || errors.Is(execErr, ErrVoidReturnSignal) {
				vm.popFrame()
				if vm.frameIndex < 0 {
					runErr = nil // Normal termination
					break runLoop
				}
				// After popping, the current frame is the caller. Its IP is still pointing
				// at the OpCall instruction. The normal IP advancement at the end of this
				// loop will correctly move past it. We don't need to do anything special here.
				continue runLoop
			}
		}

		// --- 10. Handle REAL Execution Errors ---
		if execErr != nil {
			pyErrInstance := object.NewErrorFromGoErr(execErr)
			handlerFound := false
			for len(vm.handlerStack) > 0 {
				handler := vm.handlerStack[len(vm.handlerStack)-1]
				if handler.FrameIndex > vm.frameIndex {
					runErr = object.NewError(consts.VMErrClassInternalVMError, consts.VMErrInternalVMErrorHandlerFrameIndexD, handler.FrameIndex, vm.frameIndex)
					vm.frameIndex = -1
					break runLoop
				}
				vm.handlerStack = vm.handlerStack[:len(vm.handlerStack)-1]
				handlerFound = true
				for vm.frameIndex > handler.FrameIndex {
					vm.popFrame()
				}
				currentFrame = vm.currentFrame()
				vm.sp = handler.StackPointerLevel
				_ = vm.push(object.AsExceptionInstance(pyErrInstance))
				currentFrame.ip = handler.ExceptTargetIP - 1
				continue runLoop
			}
			if !handlerFound {
				_, isStopIteration := execErr.(*object.StopIterationError)
				if isStopIteration || pyErrInstance.ErrorClass == object.StopIterationClass {
					runErr = nil
					vm.frameIndex = -1
					vm.sp = 0
					break runLoop
				}
				runErr = pyErrInstance
				vm.frameIndex = -1
				break runLoop
			}
		}

		// --- 11. Advance IP for NEXT cycle ---
		if !ipWasSetByJump {
			currentFrame.ip += operandBytesByOpcode[instructions[ipToExecute]]
		}
		if vm.yielded {
			break runLoop
		}
	} // End runLoop

	return runErr
}

// ... (Keep ALL other helper methods: executeBinaryOperation, executeComparison, etc.) ...
// Make sure executeBuiltin uses SynchronousVMContext as corrected before.

func (vm *VM) executeSliceOperation() error {
	stepObj, err := vm.pop()
	if err != nil {
		return err
	}
	stopObj, err := vm.pop()
	if err != nil {
		return err
	}
	startObj, err := vm.pop()
	if err != nil {
		return err
	}
	collection, err := vm.pop()
	if err != nil {
		return err
	}
	indexValue := func(obj object.Object, fallback int64) (int64, error) {
		if obj == nil || obj == object.NULL {
			return fallback, nil
		}
		i, ok := obj.(*object.Integer)
		if !ok {
			return 0, object.NewError(consts.TypeError, consts.VMErrSliceIndicesMustBeIntegersOrNone)
		}
		return i.Value, nil
	}
	var length int64
	switch c := collection.(type) {
	case *object.String:
		length = int64(len([]rune(c.Value)))
	case *object.List:
		length = int64(len(c.Elements))
	case *object.Tuple:
		length = int64(len(c.Elements))
	case *object.Bytes:
		length = int64(len(c.Value))
	default:
		return object.NewError(consts.TypeError, consts.EvalExpressionsObjectNotSubscriptable, collection.Type())
	}
	step, err := indexValue(stepObj, 1)
	if err != nil {
		return err
	}
	if step == 0 {
		return object.NewError(consts.ValueError, consts.InterpreterEvalSlicesStepCannotBeZeroError)
	}
	startDefault, stopDefault := int64(0), length
	if step < 0 {
		startDefault, stopDefault = length-1, -length-1
	}
	start, err := indexValue(startObj, startDefault)
	if err != nil {
		return err
	}
	stop, err := indexValue(stopObj, stopDefault)
	if err != nil {
		return err
	}
	if start < 0 {
		start += length
	}
	if stop < 0 {
		stop += length
	}
	if step > 0 {
		if start < 0 {
			start = 0
		}
		if start > length {
			start = length
		}
		if stop < 0 {
			stop = 0
		}
		if stop > length {
			stop = length
		}
	} else {
		if start < 0 {
			start = -1
		}
		if start >= length {
			start = length - 1
		}
		if stop < -1 {
			stop = -1
		}
		if stop >= length {
			stop = length - 1
		}
	}
	var indices []int64
	if step > 0 {
		for i := start; i < stop; i += step {
			indices = append(indices, i)
		}
	} else {
		for i := start; i > stop; i += step {
			indices = append(indices, i)
		}
	}
	switch c := collection.(type) {
	case *object.String:
		runes := []rune(c.Value)
		var b strings.Builder
		for _, i := range indices {
			b.WriteRune(runes[i])
		}
		return vm.push(&object.String{Value: b.String()})
	case *object.List:
		elements := make([]object.Object, 0, len(indices))
		for _, i := range indices {
			elements = append(elements, c.Elements[i])
		}
		return vm.push(&object.List{Elements: elements})
	case *object.Tuple:
		elements := make([]object.Object, 0, len(indices))
		for _, i := range indices {
			elements = append(elements, c.Elements[i])
		}
		return vm.push(&object.Tuple{Elements: elements})
	case *object.Bytes:
		value := make([]byte, 0, len(indices))
		for _, i := range indices {
			value = append(value, c.Value[i])
		}
		return vm.push(&object.Bytes{Value: value})
	}
	return nil
}

func (vm *VM) executeBinaryOperation(op Opcode) error {
	right, err := vm.pop()
	if err != nil {
		return err
	}
	left, err := vm.pop()
	if err != nil {
		return err
	}

	if op == OpIs || op == OpIsNot {
		equal := left == right
		if op == OpIsNot {
			equal = !equal
		}
		return vm.push(object.NativeBoolToBooleanObject(equal))
	}

	if _, ok := left.(*object.Integer); ok {
		if _, ok := right.(*object.Integer); ok {
			return vm.executeBinaryIntegerOperation(op, left, right)
		}
	}
	if _, ok := left.(*object.String); ok {
		if _, ok := right.(*object.String); ok {
			return vm.executeBinaryStringOperation(op, left, right)
		}
	}
	if object.IsNumeric(left) && object.IsNumeric(right) {
		lF, rF := object.PromoteToFloats(left, right)
		return vm.executeBinaryFloatOperation(op, lF, rF)
	}

	if op == OpAdd {
		if l, ok := left.(*object.List); ok {
			if r, ok := right.(*object.List); ok {
				elements := make([]object.Object, 0, len(l.Elements)+len(r.Elements))
				elements = append(elements, l.Elements...)
				elements = append(elements, r.Elements...)
				return vm.push(&object.List{Elements: elements})
			}
		}
		if l, ok := left.(*object.Bytes); ok {
			if r, ok := right.(*object.Bytes); ok {
				value := make([]byte, 0, len(l.Value)+len(r.Value))
				value = append(value, l.Value...)
				value = append(value, r.Value...)
				return vm.push(&object.Bytes{Value: value})
			}
		}
	}

	if op == OpMultiply {
		if l, ok := left.(*object.String); ok {
			if r, ok := right.(*object.Integer); ok {
				if r.Value < 0 {
					r.Value = 0
				}
				return vm.push(&object.String{Value: strings.Repeat(l.Value, int(r.Value))})
			}
		}
		if l, ok := left.(*object.Integer); ok {
			if r, ok := right.(*object.String); ok {
				if l.Value < 0 {
					l.Value = 0
				}
				return vm.push(&object.String{Value: strings.Repeat(r.Value, int(l.Value))})
			}
		}
		if l, ok := left.(*object.List); ok {
			if r, ok := right.(*object.Integer); ok {
				elements := []object.Object{}
				for i := int64(0); i < r.Value; i++ {
					elements = append(elements, l.Elements...)
				}
				return vm.push(&object.List{Elements: elements})
			}
		}
		if l, ok := left.(*object.Bytes); ok {
			if r, ok := right.(*object.Integer); ok {
				if r.Value < 0 {
					r.Value = 0
				}
				value := make([]byte, 0, len(l.Value)*int(r.Value))
				for i := int64(0); i < r.Value; i++ {
					value = append(value, l.Value...)
				}
				return vm.push(&object.Bytes{Value: value})
			}
		}
		if l, ok := left.(*object.Integer); ok {
			if r, ok := right.(*object.Bytes); ok {
				if l.Value < 0 {
					l.Value = 0
				}
				value := make([]byte, 0, len(r.Value)*int(l.Value))
				for i := int64(0); i < l.Value; i++ {
					value = append(value, r.Value...)
				}
				return vm.push(&object.Bytes{Value: value})
			}
		}
	}

	if _, ok := left.(*Instance); ok {
		if methodName, ok := binaryDunderName(op); ok {
			if handled, result := vm.tryBinaryDunder(left, right, methodName); handled {
				if object.IsError(result) {
					return result.(error)
				}
				return vm.push(result)
			}
		}
	}

	return object.NewError(consts.TypeError, consts.EvalExpressionsTypeErrorUnsupportedOperandType, binaryOpDisplay(op), left.Type(), right.Type())
}

func (vm *VM) tryBinaryDunder(left, right object.Object, methodName string) (bool, object.Object) {
	instance, ok := left.(*Instance)
	if !ok || instance.Class == nil {
		return false, nil
	}
	searchClasses := instance.Class.MRO
	if len(searchClasses) == 0 {
		searchClasses = []*object.Class{instance.Class}
	}
	for _, cls := range searchClasses {
		methodObj, found := cls.Methods[methodName]
		if !found {
			continue
		}
		methodClosure, isClosure := methodObj.(*Closure)
		if !isClosure {
			continue
		}
		ctx := &VMContext{vm: vm}
		return true, ctx.Execute(&BoundMethod{Instance: instance, Method: methodClosure}, right)
	}
	return false, nil
}

func binaryOpDisplay(op Opcode) string {
	switch op {
	case OpAdd:
		return "+"
	case OpSubtract:
		return "-"
	case OpMultiply:
		return "*"
	case OpDivide:
		return "/"
	case OpFloorDivide:
		return "//"
	case OpModulo:
		return "%"
	case OpPower:
		return "**"
	case OpBitAnd:
		return "&"
	case OpBitOr:
		return "|"
	case OpBitXor:
		return "^"
	case OpShiftLeft:
		return "<<"
	case OpShiftRight:
		return ">>"
	}
	return definitions[op].Name
}

func binaryDunderName(op Opcode) (string, bool) {
	switch op {
	case OpAdd:
		return consts.DunderAdd, true
	case OpSubtract:
		return consts.DunderSub, true
	case OpMultiply:
		return consts.DunderMul, true
	case OpDivide:
		return consts.DunderTrueDiv, true
	case OpFloorDivide:
		return "__floordiv__", true
	case OpModulo:
		return consts.DunderMod, true
	case OpPower:
		return consts.DunderPow, true
	case OpBitAnd:
		return consts.DunderAnd, true
	case OpBitOr:
		return consts.DunderOr, true
	case OpBitXor:
		return consts.DunderXor, true
	case OpShiftLeft:
		return "__lshift__", true
	case OpShiftRight:
		return "__rshift__", true
	default:
		return "", false
	}
}

func (vm *VM) executeBinaryIntegerOperation(op Opcode, left, right object.Object) error {
	lVal := left.(*object.Integer).Value
	rVal := right.(*object.Integer).Value
	var result int64
	switch op {
	case OpAdd:
		result = lVal + rVal
	case OpSubtract:
		result = lVal - rVal
	case OpMultiply:
		result = lVal * rVal
	case OpDivide:
		if rVal == 0 {
			return object.NewError(consts.ZeroDivisionError, consts.EvalExpressionsDivisionByZero) // Py Error
		}
		// Use push directly, return its error if stack overflows
		return vm.push(&object.Float{Value: float64(lVal) / float64(rVal)})
	case OpModulo:
		if rVal == 0 {
			return object.NewError(consts.ZeroDivisionError, consts.EvalExpressionsIntegerModuloByZero) // Py Error
		}
		// Use push directly, return its error if stack overflows
		return vm.push(&object.Integer{Value: lVal % rVal})
	case OpFloorDivide:
		if rVal == 0 {
			return object.NewError(consts.ZeroDivisionError, consts.VMErrIntegerDivisionByZero)
		}
		return vm.push(&object.Integer{Value: floorDivInt(lVal, rVal)})
	case OpPower:
		if rVal < 0 {
			return vm.push(&object.Float{Value: math.Pow(float64(lVal), float64(rVal))})
		}
		return vm.push(&object.Integer{Value: intPow(lVal, rVal)})
	case OpBitAnd:
		result = lVal & rVal
	case OpBitOr:
		result = lVal | rVal
	case OpBitXor:
		result = lVal ^ rVal
	case OpShiftLeft:
		result = lVal << uint64(rVal)
	case OpShiftRight:
		result = lVal >> uint64(rVal)
	default:
		return fmt.Errorf(consts.VMErrUnknownIntegerBinaryOperatorV, op) // Internal Go Error
	}
	// Use push for results, return its error if stack overflows
	return vm.push(&object.Integer{Value: result})
}

func floorDivInt(a, b int64) int64 {
	q := a / b
	if a%b != 0 && (a < 0) != (b < 0) {
		q--
	}
	return q
}

func intPow(base, exp int64) int64 {
	result := int64(1)
	for exp > 0 {
		if exp&1 == 1 {
			result *= base
		}
		base *= base
		exp >>= 1
	}
	return result
}

func (vm *VM) executeBinaryFloatOperation(op Opcode, left, right *object.Float) error {
	lVal := left.Value
	rVal := right.Value
	var result float64
	switch op {
	case OpAdd:
		result = lVal + rVal
	case OpSubtract:
		result = lVal - rVal
	case OpMultiply:
		result = lVal * rVal
	case OpDivide:
		if rVal == 0.0 {
			return object.NewError(consts.ZeroDivisionError, consts.VMErrFloatDivisionByZero) // Py Error
		}
		result = lVal / rVal
	case OpModulo:
		if rVal == 0.0 {
			return object.NewError(consts.ZeroDivisionError, consts.VMErrFloatModuloByZero)
		}
		result = math.Mod(lVal, rVal)
	case OpFloorDivide:
		if rVal == 0.0 {
			return object.NewError(consts.ZeroDivisionError, consts.VMErrFloatDivisionByZero)
		}
		result = math.Floor(lVal / rVal)
	case OpPower:
		result = math.Pow(lVal, rVal)
	default:
		return fmt.Errorf(consts.VMErrUnknownFloatBinaryOperatorV, op) // Internal Go Error
	}
	return vm.push(&object.Float{Value: result}) // Push float result
}

func (vm *VM) executeBinaryStringOperation(op Opcode, left, right object.Object) error {
	lVal := left.(*object.String).Value
	rVal := right.(*object.String).Value
	if op == OpAdd {
		return vm.push(&object.String{Value: lVal + rVal})
	}
	return object.NewError(consts.TypeError, consts.VMErrUnsupportedOperandTypeSForVStr, op)
}

// --- Comparison Ops ---

func (vm *VM) valuesEqual(left, right object.Object) bool {
	if left == nil || right == nil {
		return left == right
	}
	if object.IsNumeric(left) && object.IsNumeric(right) {
		l, r := object.PromoteToFloats(left, right)
		return l.Value == r.Value
	}
	switch l := left.(type) {
	case *object.String:
		r, ok := right.(*object.String)
		return ok && l.Value == r.Value
	case *object.Bytes:
		r, ok := right.(*object.Bytes)
		return ok && string(l.Value) == string(r.Value)
	case *object.Boolean:
		r, ok := right.(*object.Boolean)
		return ok && l.Value == r.Value
	case *object.Null:
		return right == object.NULL
	case *object.List:
		r, ok := right.(*object.List)
		if !ok || len(l.Elements) != len(r.Elements) {
			return false
		}
		for i := range l.Elements {
			if !vm.valuesEqual(l.Elements[i], r.Elements[i]) {
				return false
			}
		}
		return true
	case *object.Tuple:
		r, ok := right.(*object.Tuple)
		if !ok || len(l.Elements) != len(r.Elements) {
			return false
		}
		for i := range l.Elements {
			if !vm.valuesEqual(l.Elements[i], r.Elements[i]) {
				return false
			}
		}
		return true
	}
	return left == right
}

func (vm *VM) executeComparison(op Opcode) error {
	right, err := vm.pop()
	if err != nil {
		return err
	}
	left, err := vm.pop()
	if err != nil {
		return err
	}

	operator := ""
	switch op {
	case OpEqual:
		operator = consts.EqualsOperator
	case OpNotEqual:
		operator = consts.NotEqualsOperator
	case OpGreaterThan:
		operator = consts.GreaterThanOp
	case OpGreaterThanEqual:
		operator = consts.GreaterThanEqualsOp
	case OpLesserThan:
		operator = consts.LessThanOp
	case OpLesserThanEqual:
		operator = consts.LessThanEqualsOp
	default:
		return fmt.Errorf(consts.VMErrUnknownNumericComparisonV, op)
	}

	result := object.CompareObjects(operator, left, right, &VMContext{vm: vm})
	if object.IsError(result) {
		return result.(error)
	}
	return vm.push(result)
}

// --- Unary Ops ---
func (vm *VM) executeBangOperator() error {
	operand, err := vm.pop()
	if err != nil {
		return err
	}
	if vm.isTruthy(operand) {
		return vm.push(object.FALSE)
	}
	return vm.push(object.TRUE)
}

func (vm *VM) executeUnaryOperator(op Opcode) error {
	operand, err := vm.pop()
	if err != nil {
		return err
	}
	switch op {
	case OpMinus:
		switch opType := operand.(type) {
		case *object.Integer:
			return vm.push(&object.Integer{Value: -opType.Value})
		case *object.Float:
			return vm.push(&object.Float{Value: -opType.Value})
		default:
			return object.NewError(consts.TypeError, consts.VMErrBadOperandTypeForUnaryS, operand.Type())
		}
	case OpBitwiseNot:
		if i, ok := operand.(*object.Integer); ok {
			return vm.push(&object.Integer{Value: ^i.Value})
		}
		return object.NewError(consts.TypeError, consts.VMErrBadOperandTypeForUnaryS2, operand.Type())
	case OpPos:
		switch operand.Type() {
		case object.INTEGER_OBJ, object.FLOAT_OBJ:
			return vm.push(operand)
		default:
			return object.NewError(consts.TypeError, consts.VMErrBadOperandTypeForUnaryS3, operand.Type())
		}
	}
	return fmt.Errorf(consts.VMErrInternalVmErrorUnhandledUnaryOperatorV, op)
}

// --- Truthiness ---
func (vm *VM) isTruthy(obj object.Object) bool { // Simplified version for VM
	switch obj := obj.(type) {
	case *object.Boolean:
		return obj.Value
	case *object.Null:
		return false
	case *object.Integer:
		return obj.Value != 0
	case *object.Float:
		return obj.Value != 0.0
	case *object.String:
		return len(obj.Value) > 0
	case *object.List:
		return len(obj.Elements) > 0
	case *object.Tuple:
		return len(obj.Elements) > 0
	case *object.Dict:
		return len(obj.Pairs) > 0
	case *object.Set:
		return len(obj.Elements) > 0
	case *object.Bytes:
		return len(obj.Value) > 0
	default:
		return true // Other types are generally truthy
	}
}

// --- Collection Building ---
func (vm *VM) buildCollection(startIndex, endIndex int) ([]object.Object, error) {
	if startIndex < 0 || endIndex > vm.sp || startIndex > endIndex {
		return nil, fmt.Errorf(consts.VMErrInternalErrorInvalidIndicesForBuildCollection)
	}
	elements := make([]object.Object, endIndex-startIndex)
	copy(elements, vm.stack[startIndex:endIndex])
	return elements, nil
}

// --- Indexing / Attributes / Iterators ---
func (vm *VM) executeIndexOperation(left, index object.Object) error {
	switch l := left.(type) {
	case *object.List:
		idxObj, ok := index.(*object.Integer)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrListIndicesMustBeIntegers2)
		}
		return vm.executeListIndex(l, idxObj)
	case *object.Tuple:
		idxObj, ok := index.(*object.Integer)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrTupleIndicesMustBeIntegers)
		}
		return vm.executeTupleIndex(l, idxObj)
	case *object.Bytes:
		idxObj, ok := index.(*object.Integer)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrBytesIndicesMustBeIntegers)
		}
		return vm.executeBytesIndex(l, idxObj)
	case *object.String:
		idxObj, ok := index.(*object.Integer)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrStringIndicesMustBeIntegers)
		}
		return vm.executeStringIndex(l, idxObj)
	case *object.Dict:
		return vm.executeDictIndex(l, index)
	case *Instance:
		methodObj, found := l.GetObjectAttribute(&VMContext{vm: vm}, consts.DunderGetItem)
		if !found {
			return object.NewError(consts.TypeError, consts.VMErrSObjectIsNotSubscriptable, left.Type())
		}
		result := (&VMContext{vm: vm}).Execute(methodObj, index)
		if object.IsError(result) {
			return result.(error)
		}
		return vm.push(result)
	default:
		return object.NewError(consts.TypeError, consts.VMErrSObjectIsNotSubscriptable, left.Type())
	}
}
func (vm *VM) executeListIndex(list *object.List, index *object.Integer) error {
	idx := index.Value
	listLen := int64(len(list.Elements))
	if idx < 0 {
		idx += listLen
	}
	if idx < 0 || idx >= listLen {
		return object.NewError(consts.IndexError, consts.EvalExpressionsListIndexOutOfRange)
	}
	return vm.push(list.Elements[idx])
}
func (vm *VM) executeTupleIndex(tuple *object.Tuple, index *object.Integer) error {
	idx := index.Value
	tupleLen := int64(len(tuple.Elements))
	if idx < 0 {
		idx += tupleLen
	}
	if idx < 0 || idx >= tupleLen {
		return object.NewError(consts.IndexError, consts.EvalExpressionsTupleIndexOutOfRange)
	}
	return vm.push(tuple.Elements[idx])
}
func (vm *VM) executeBytesIndex(bytesObj *object.Bytes, index *object.Integer) error {
	idx := index.Value
	bytesLen := int64(len(bytesObj.Value))
	if idx < 0 {
		idx += bytesLen
	}
	if idx < 0 || idx >= bytesLen {
		return object.NewError(consts.IndexError, consts.EvalExpressionsBytesIndexOutOfRange)
	}
	return vm.push(&object.Integer{Value: int64(bytesObj.Value[idx])})
}
func (vm *VM) executeStringIndex(str *object.String, index *object.Integer) error {
	runes := []rune(str.Value)
	idx := index.Value
	strLen := int64(len(runes))
	if idx < 0 {
		idx += strLen
	}
	if idx < 0 || idx >= strLen {
		return object.NewError(consts.IndexError, consts.EvalExpressionsStringIndexOutOfRange)
	}
	return vm.push(&object.String{Value: string(runes[idx])})
}
func (vm *VM) executeDictIndex(dict *object.Dict, index object.Object) error {
	hashableKey, ok := index.(object.Hashable)
	if !ok {
		return object.NewError(consts.TypeError, consts.VMErrUnhashableTypeS, index.Type())
	}
	dictMapKey, err := hashableKey.HashKey()
	if err != nil {
		return object.NewError(consts.TypeError, consts.VMErrFailedToHashKeyV, err)
	}
	pair, ok := dict.Pairs[dictMapKey]
	if !ok {
		return object.NewError(consts.KeyError, consts.EvalExpressionsKeyError, index.Inspect())
	}
	return vm.push(pair.Value)
}

func (vm *VM) executeIndexAssignment(collection, index, value object.Object) error {
	switch coll := collection.(type) {
	case *object.List:
		idxObj, ok := index.(*object.Integer)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrListIndicesMustBeIntegers2)
		}
		idx := idxObj.Value
		listLen := int64(len(coll.Elements))
		if idx < 0 {
			idx += listLen
		}
		if idx < 0 || idx >= listLen {
			return object.NewError(consts.IndexError, consts.EvalExpressionsListAssignmentIndexOutOfRange)
		}
		coll.Elements[idx] = value
		return nil
	case *object.Dict:
		key, ok := index.(object.Hashable)
		if !ok {
			return object.NewError(consts.TypeError, consts.VMErrUnhashableTypeS, index.Type())
		}
		hashKeyVal, err := key.HashKey()
		if err != nil {
			return object.NewError(consts.TypeError, consts.VMErrFailedToHashKeyV, err)
		}
		coll.SetPairHash(hashKeyVal, index, value)
		return nil
	case *Instance:
		methodObj, found := coll.GetObjectAttribute(&VMContext{vm: vm}, consts.DunderSetItem)
		if !found {
			return object.NewError(consts.TypeError, consts.VMErrSObjectDoesNotSupportItemAssignment, collection.Type())
		}
		result := (&VMContext{vm: vm}).Execute(methodObj, index, value)
		if object.IsError(result) {
			return result.(error)
		}
		return nil
	case *object.Tuple, *object.Bytes, *object.String:
		return object.NewError(consts.TypeError, consts.VMErrSObjectDoesNotSupportItemAssignment, collection.Type())
	default:
		return object.NewError(consts.TypeError, consts.VMErrSObjectDoesNotSupportItemAssignment, collection.Type())
	}
}

func (vm *VM) globalNameForIndex(index int) string {
	if frame := vm.currentFrame(); frame != nil && frame.cl != nil && frame.cl.Fn != nil {
		for name, candidate := range frame.cl.Fn.GlobalNames {
			if candidate == index {
				return name
			}
		}
	}
	for name, candidate := range vm.globalNames {
		if candidate == index {
			return name
		}
	}
	return fmt.Sprintf("#%d", index)
}

func (vm *VM) executeGetAttribute(obj object.Object, attrName string) error {
	if closure, ok := obj.(*Closure); ok {
		if attrName == consts.FUNCTION_GET_ATTR_NAME_ATTR || attrName == "__name__" || attrName == "__jina__" {
			name := consts.Lambda
			if closure.Fn != nil && closure.Fn.Name != "" {
				name = closure.Fn.Name
			}
			return vm.push(&object.String{Value: name})
		}
	}
	if superObj, ok := obj.(*object.Super); ok {
		start := 0
		if superObj.TargetType != nil && superObj.TargetType.MRO != nil {
			for i, cls := range superObj.TargetType.MRO {
				if cls == superObj.StartClass {
					start = i + 1
					break
				}
			}
			for _, cls := range superObj.TargetType.MRO[start:] {
				if cls.ClassVariables != nil {
					if val, found := cls.ClassVariables.Get(attrName); found {
						return vm.push(bindClassVariable(superObj.SelfInstance, val))
					}
				}
				if methodObj, found := cls.Methods[attrName]; found {
					switch desc := methodObj.(type) {
					case *Closure:
						return vm.push(&BoundMethod{Instance: superObj.SelfInstance, Method: desc})
					case *object.Builtin:
						self := superObj.SelfInstance
						return vm.push(&object.Builtin{
							Name:            desc.Name,
							AcceptsKeywords: desc.AcceptsKeywords,
							Fn: func(callCtx object.ExecutionContext, scriptProvidedArgs ...object.Object) object.Object {
								finalArgs := make([]object.Object, 1+len(scriptProvidedArgs))
								finalArgs[0] = self
								copy(finalArgs[1:], scriptProvidedArgs)
								return desc.Fn(callCtx, finalArgs...)
							},
						})
					case *object.StaticMethod:
						return vm.push(desc.Function)
					case *object.ClassMethod:
						if closure, ok := desc.Function.(*Closure); ok {
							return vm.push(&BoundMethod{Instance: superObj.TargetType, Method: closure})
						}
						return vm.push(desc.Function)
					}
				}
			}
		}
		return object.NewError(consts.AttributeError, consts.VMErrSuperObjectHasNoAttributeS, attrName)
	}

	if class, ok := obj.(*object.Class); ok {
		if attrName == consts.CLASS_OBJECT_DUNDER_NAME_ATTR || attrName == consts.CLASS_OBJECT_NAME_ATTR || attrName == "__name__" || attrName == "__jina__" || attrName == "jina" {
			return vm.push(&object.String{Value: class.Name})
		}
		searchClasses := class.MRO
		if len(searchClasses) == 0 {
			searchClasses = []*object.Class{class}
		}
		for _, cls := range searchClasses {
			if cls.ClassVariables != nil {
				if val, found := cls.ClassVariables.Get(attrName); found {
					return vm.push(bindClassVariable(class, val))
				}
			}
			if methodObj, found := cls.Methods[attrName]; found {
				if attrName == consts.DunderNew {
					if builtin, ok := methodObj.(*object.Builtin); ok && builtin.Name == consts.OBJECT_NEW_BUILTIN_NAME {
						return vm.push(&object.Builtin{
							Name: consts.OBJECT_NEW_BUILTIN_NAME,
							Fn: func(ctx object.ExecutionContext, args ...object.Object) object.Object {
								if len(args) < 1 {
									return object.NewError(consts.TypeError, consts.OBJECT_NEW_ARG_COUNT_ERROR)
								}
								cls, ok := args[0].(*object.Class)
								if !ok {
									return object.NewError(consts.TypeError, consts.OBJECT_NEW_TYPE_ERROR)
								}
								return &Instance{Class: cls, Env: object.NewEnvironment()}
							},
						})
					}
				}
				switch desc := methodObj.(type) {
				case *object.StaticMethod:
					return vm.push(desc.Function)
				case *object.ClassMethod:
					if closure, isClosure := desc.Function.(*Closure); isClosure {
						return vm.push(&BoundMethod{Instance: class, Method: closure})
					}
					return vm.push(desc.Function)
				case *Closure:
					return vm.push(desc)
				default:
					return vm.push(methodObj)
				}
			}
		}
		return object.NewError(consts.AttributeError, consts.VMErrTypeObjectSHasNoAttributeS, class.Name, attrName)
	}

	// --- 1. Try the AttributeGetter interface first ---
	if getter, ok := obj.(object.AttributeGetter); ok {
		ctx := &VMContext{vm: vm}
		attrVal, found := getter.GetObjectAttribute(ctx, attrName)
		if !found {
			if alias := object.TranslateAttributeName(attrName); alias != attrName {
				attrVal, found = getter.GetObjectAttribute(ctx, alias)
			}
		}
		if found {
			if object.IsError(attrVal) {
				return attrVal.(error)
			}
			return vm.push(attrVal)
		}
	}

	// --- 2. super() attribute lookup ---
	if superObj, ok := obj.(*object.Super); ok {
		start := 0
		if superObj.TargetType != nil {
			if superObj.TargetType.MRO != nil {
				for i, cls := range superObj.TargetType.MRO {
					if cls == superObj.StartClass {
						start = i + 1
						break
					}
				}
			}
		}
		var search []*object.Class
		if superObj.TargetType != nil && superObj.TargetType.MRO != nil {
			search = superObj.TargetType.MRO[start:]
		} else if superObj.StartClass != nil {
			search = superObj.StartClass.MRO
		}
		for _, cls := range search {
			if cls.ClassVariables != nil {
				if val, found := cls.ClassVariables.Get(attrName); found {
					return vm.push(bindClassVariable(superObj.SelfInstance, val))
				}
			}
			if methodObj, found := cls.Methods[attrName]; found {
				switch desc := methodObj.(type) {
				case *Closure:
					return vm.push(&BoundMethod{Instance: superObj.SelfInstance, Method: desc})
				case *object.Builtin:
					self := superObj.SelfInstance
					return vm.push(&object.Builtin{
						Name:            desc.Name,
						AcceptsKeywords: desc.AcceptsKeywords,
						Fn: func(callCtx object.ExecutionContext, scriptProvidedArgs ...object.Object) object.Object {
							finalArgs := make([]object.Object, 1+len(scriptProvidedArgs))
							finalArgs[0] = self
							copy(finalArgs[1:], scriptProvidedArgs)
							return desc.Fn(callCtx, finalArgs...)
						},
					})
				case *object.StaticMethod:
					return vm.push(desc.Function)
				case *object.ClassMethod:
					if closure, ok := desc.Function.(*Closure); ok {
						return vm.push(&BoundMethod{Instance: superObj.SelfInstance, Method: closure})
					}
					return vm.push(desc.Function)
				}
			}
		}
		return object.NewError(consts.AttributeError, consts.VMErrSuperObjectHasNoAttributeS, attrName)
	}

	// --- 3. Specific Handling for vm.Instance (User Classes) ---
	if instance, ok := obj.(*Instance); ok {
		// a. Check instance dictionary
		if instance.Env != nil {
			if val, found := instance.Env.Get(attrName); found {
				return vm.push(val)
			}
		}
		// b. Check class methods
		vmClass := instance.Class
		if vmClass == nil {
			return fmt.Errorf(consts.VMErrInternalErrorVmInstanceHasNilClass)
		}

		searchClasses := vmClass.MRO
		if len(searchClasses) == 0 {
			searchClasses = []*object.Class{vmClass}
		}
		for _, cls := range searchClasses {
			if cls.ClassVariables != nil {
				if val, found := cls.ClassVariables.Get(attrName); found {
					return vm.push(bindClassVariable(instance, val))
				}
			}
			if methodObj, methodOk := cls.Methods[attrName]; methodOk {
				if methodClosure, isClosure := methodObj.(*Closure); isClosure {
					return vm.push(&BoundMethod{Instance: instance, Method: methodClosure})
				}
			}
		}
		for _, cls := range searchClasses {
			methodObj, found := cls.Methods[consts.DunderGetAttr]
			if !found {
				continue
			}
			methodClosure, ok := methodObj.(*Closure)
			if !ok {
				continue
			}
			bound := &BoundMethod{Instance: instance, Method: methodClosure}
			if err := vm.push(bound); err != nil {
				return err
			}
			if err := vm.push(&object.String{Value: attrName}); err != nil {
				return err
			}
			return vm.callBoundMethodWithKwargs(bound, 1, nil)
		}
		return object.NewError(consts.AttributeError, consts.VMErrSObjectHasNoAttributeS, vmClass.Name, attrName)
	}

	// --- 3. Fallback Error ---
	return object.NewError(consts.AttributeError, consts.VMErrTypeSHasNoAttributeSOr, obj.Type(), attrName)
}

// --- executeSetAttribute (Uses string name) ---
func (vm *VM) executeSetAttribute(obj object.Object, attrName string, value object.Object) error { // Takes string name
	// --- 1. Try the AttributeSetter interface first ---
	if setter, ok := obj.(object.AttributeSetter); ok {
		handled := setter.SetObjectAttribute(attrName, value) // Pass string name
		if handled {
			return nil
		}
	}

	// --- 2. Specific Handling for vm.Instance ---
	if instance, ok := obj.(*Instance); ok {
		if instance.Env == nil {
			instance.Env = object.NewEnvironment()
		}
		instance.Env.Set(attrName, value) // Use string name for Env key
		return nil
	}

	// --- 3. Fallback Error ---
	return object.NewError(consts.AttributeError, consts.VMErrTypeSDoesNotSupportAttributeAssignment, obj.Type(), attrName)
}

func (vm *VM) getObjectIterator(obj object.Object) (object.Iterator, error) {
	if inst, ok := obj.(*Instance); ok {
		if _, methodOk := inst.Class.Methods[consts.DunderIter]; methodOk {
			return nil, object.NewError(consts.NotImplementedError, consts.VMErrVmOpGetIterDoesnTSupportUserDefined)
		}
	}
	switch o := obj.(type) {
	case *object.List:
		return vm.newListIterator(o), nil
	case *object.Tuple:
		return vm.newTupleIterator(o), nil
	case *object.String:
		return vm.newStringIterator(o), nil
	case *object.Range:
		return vm.newRangeIterator(o), nil
	case *object.Dict:
		return vm.newDictIterator(o), nil
	case *object.Bytes:
		return vm.newBytesIterator(o), nil
	case *object.Set:
		return vm.newSetIterator(o), nil
	}
	if iterator, isIter := obj.(object.Iterator); isIter {
		return iterator, nil
	}
	return nil, object.NewError(consts.TypeError, consts.VMErrSObjectIsNotIterable, obj.Type())
}
func (vm *VM) newListIterator(list *object.List) *object.GenericIterator {
	idx := 0
	return &object.GenericIterator{Source: "list", NextFn: func() (object.Object, bool) {
		if idx >= len(list.Elements) {
			return nil, true
		}
		elem := list.Elements[idx]
		idx++
		return elem, false
	}}
}
func (vm *VM) newTupleIterator(tuple *object.Tuple) *object.GenericIterator {
	idx := 0
	return &object.GenericIterator{Source: "tuple", NextFn: func() (object.Object, bool) {
		if idx >= len(tuple.Elements) {
			return nil, true
		}
		elem := tuple.Elements[idx]
		idx++
		return elem, false
	}}
}
func (vm *VM) newStringIterator(str *object.String) *object.GenericIterator {
	runes := []rune(str.Value)
	idx := 0
	return &object.GenericIterator{Source: "string", NextFn: func() (object.Object, bool) {
		if idx >= len(runes) {
			return nil, true
		}
		r := runes[idx]
		idx++
		return &object.String{Value: string(r)}, false
	}}
}
func (vm *VM) newRangeIterator(r *object.Range) *object.GenericIterator {
	current, step, stop := r.Start, r.Step, r.Stop
	finished := (step == 0) || (step > 0 && current >= stop) || (step < 0 && current <= stop)
	return &object.GenericIterator{Source: "range", NextFn: func() (object.Object, bool) {
		if finished {
			return nil, true
		}
		val := current
		current += step
		if (step > 0 && current >= stop) || (step < 0 && current <= stop) {
			finished = true
		}
		return &object.Integer{Value: val}, false
	}}
}
func expandStarArgument(arg object.Object) ([]object.Object, bool) {
	switch sequence := arg.(type) {
	case *object.List:
		return sequence.Elements, true
	case *object.Tuple:
		return sequence.Elements, true
	case *object.Dict:
		keys := sequence.OrderedHashKeys()
		values := make([]object.Object, 0, len(keys))
		for _, hash := range keys {
			values = append(values, sequence.Pairs[hash].Key)
		}
		return values, true
	case *object.String:
		runes := []rune(sequence.Value)
		values := make([]object.Object, 0, len(runes))
		for _, r := range runes {
			values = append(values, &object.String{Value: string(r)})
		}
		return values, true
	case *object.Bytes:
		values := make([]object.Object, 0, len(sequence.Value))
		for _, b := range sequence.Value {
			values = append(values, &object.Integer{Value: int64(b)})
		}
		return values, true
	case *object.Set:
		values := make([]object.Object, 0, len(sequence.Elements))
		for _, value := range sequence.Elements {
			values = append(values, value)
		}
		sort.Slice(values, func(i, j int) bool { return values[i].Inspect() < values[j].Inspect() })
		return values, true
	case *object.Range:
		values := make([]object.Object, 0)
		if sequence.Step > 0 {
			for i := sequence.Start; i < sequence.Stop; i += sequence.Step {
				values = append(values, &object.Integer{Value: i})
			}
		} else if sequence.Step < 0 {
			for i := sequence.Start; i > sequence.Stop; i += sequence.Step {
				values = append(values, &object.Integer{Value: i})
			}
		}
		return values, true
	}
	return nil, false
}

func (vm *VM) newDictIterator(dict *object.Dict) *object.GenericIterator {
	keys := dict.OrderedHashKeys()
	idx := 0
	return &object.GenericIterator{Source: "dict_keys", NextFn: func() (object.Object, bool) {
		if idx >= len(keys) {
			return nil, true
		}
		keyHash := keys[idx]
		idx++
		pair, ok := dict.Pairs[keyHash]
		if !ok {
			return object.NewError(consts.InternalError, consts.VMErrKeyDisappearedDuringDictIteration), true
		}
		return pair.Key, false
	}}
}
func (vm *VM) newBytesIterator(b *object.Bytes) *object.GenericIterator {
	idx := 0
	return &object.GenericIterator{Source: "bytes", NextFn: func() (object.Object, bool) {
		if idx >= len(b.Value) {
			return nil, true
		}
		byteVal := b.Value[idx]
		idx++
		return &object.Integer{Value: int64(byteVal)}, false
	}}
}
func (vm *VM) newSetIterator(s *object.Set) *object.GenericIterator {
	elems := make([]object.Object, 0, len(s.Elements))
	idx := 0
	for _, elem := range s.Elements {
		elems = append(elems, elem)
	}
	sort.Slice(elems, func(i, j int) bool { return elems[i].Inspect() < elems[j].Inspect() })
	return &object.GenericIterator{Source: "set", NextFn: func() (object.Object, bool) {
		if idx >= len(elems) {
			return nil, true
		}
		elem := elems[idx]
		idx++
		return elem, false
	}}
}

func (vm *VM) dispatchCall(callable object.Object, numArgs int, kwargs *object.Dict) error {
	switch callee := callable.(type) {
	case *Closure:
		return vm.callClosureWithKwargs(callee, numArgs, kwargs)
	case *object.Builtin:
		return vm.callBuiltinWithKwargs(callee, numArgs, kwargs)
	case *object.Class:
		return vm.callClassWithKwargs(callee, numArgs, kwargs)
	case *BoundMethod:
		return vm.callBoundMethodWithKwargs(callee, numArgs, kwargs)
	case *Instance:
		methodObj, found := callee.GetObjectAttribute(&VMContext{vm: vm}, consts.DunderCall)
		if !found {
			return object.NewError(consts.TypeError, consts.VMErrSObjectIsNotCallable, callee.Type())
		}
		if bound, ok := methodObj.(*BoundMethod); ok {
			return vm.callBoundMethodWithKwargs(bound, numArgs, kwargs)
		}
		if closure, ok := methodObj.(*Closure); ok {
			return vm.callClosureWithKwargs(closure, numArgs, kwargs)
		}
		return object.NewError(consts.TypeError, consts.VMErrSObjectIsNotCallable, methodObj.Type())
	default:
		if getter, ok := callee.(object.AttributeGetter); ok {
			methodObj, found := getter.GetObjectAttribute(&VMContext{vm: vm}, consts.DunderCall)
			if found {
				switch method := methodObj.(type) {
				case *object.Builtin:
					return vm.callBuiltinWithKwargs(method, numArgs, kwargs)
				case *Closure:
					return vm.callClosureWithKwargs(method, numArgs, kwargs)
				case *BoundMethod:
					return vm.callBoundMethodWithKwargs(method, numArgs, kwargs)
				}
			}
		}
		return object.NewError(consts.TypeError, consts.VMErrSObjectIsNotCallable, callee.Type())
	}
}

func (vm *VM) callBuiltin(builtin *object.Builtin, numArgs int) error {
	return vm.callBuiltinWithKwargs(builtin, numArgs, nil)
}

func (vm *VM) callBuiltinWithKwargs(builtin *object.Builtin, numArgs int, kwargs *object.Dict) error {
	argsSliceStart := vm.sp - numArgs
	if argsSliceStart < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowCalculatingArgsStartForBuiltin, vm.sp, numArgs)
	}
	builtinSlot := argsSliceStart - 1
	if builtinSlot < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowLocatingBuiltinForCallSp, vm.sp, numArgs)
	}

	args := make([]object.Object, numArgs)
	copy(args, vm.stack[argsSliceStart:vm.sp])

	vm.sp = builtinSlot
	for i := vm.sp; i < argsSliceStart+numArgs; i++ {
		vm.stack[i] = nil
	}

	if kwargs != nil && len(kwargs.Pairs) > 0 {
		if builtin.AcceptsKeywords == nil {
			return object.NewError(consts.TypeError, consts.VMErrSGotAnUnexpectedKeywordArgument, builtin.Name)
		}
		for _, pair := range kwargs.Pairs {
			key, ok := pair.Key.(*object.String)
			if !ok || !builtin.AcceptsKeywords[key.Value] {
				name := "<keyword>"
				if ok {
					name = key.Value
				}
				return object.NewError(consts.TypeError, consts.InterpreterApplyFunctionUnexpectedKwargError, builtin.Name, name)
			}
		}
		args = append(args, kwargs)
	}

	syncCtx := &VMContext{vm: vm}
	result := builtin.Fn(syncCtx, args...)

	if pyErr, ok := result.(object.Object); ok && object.IsError(pyErr) {
		return pyErr.(error)
	}

	errPush := vm.push(result)
	if errPush != nil {
		return fmt.Errorf(consts.VMErrCallBuiltinPushResultErrorW, errPush)
	}
	return nil
}

func (vm *VM) errorFromExceptionInstance(instance *object.Instance) *object.Error {
	message := instance.Inspect()
	if method, found := instance.GetObjectAttribute(&VMContext{vm: vm}, consts.DunderStr); found && !object.IsError(method) {
		if result := (&VMContext{vm: vm}).Execute(method); !object.IsError(result) {
			if str, ok := result.(*object.String); ok {
				message = str.Value
			}
		}
	}
	return &object.Error{Message: message, ErrorClass: instance.Class, Instance: instance}
}

func isExceptionClass(class *object.Class) bool {
	if class == nil {
		return false
	}
	if class == object.BaseExceptionClass {
		return true
	}
	for _, base := range class.MRO {
		if base == object.BaseExceptionClass {
			return true
		}
	}
	return false
}

func (vm *VM) callClass(class *object.Class, numArgs int) error {
	return vm.callClassWithKwargs(class, numArgs, nil)
}

func (vm *VM) callClassWithKwargs(class *object.Class, numArgs int, kwargs *object.Dict) error {
	argsSliceStart := vm.sp - numArgs
	classSlot := argsSliceStart - 1
	if classSlot < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowLocatingClassObjectForCall)
	}

	instance := &Instance{Class: class, Env: object.NewEnvironment()}
	vm.stack[classSlot] = instance

	args := make([]object.Object, numArgs)
	copy(args, vm.stack[argsSliceStart:vm.sp])
	for i := classSlot + 1; i < argsSliceStart+numArgs; i++ {
		vm.stack[i] = nil
	}
	vm.sp = classSlot + 1

	var initMethodObj object.Object
	initExists := false
	searchClasses := class.MRO
	if len(searchClasses) == 0 {
		searchClasses = []*object.Class{class}
	}
	for _, cls := range searchClasses {
		if m, ok := cls.Methods[consts.DunderInit]; ok {
			initMethodObj = m
			initExists = true
			break
		}
	}
	var initMethodClosure *Closure
	if initExists {
		initMethodClosure, initExists = initMethodObj.(*Closure)
	}

	if !initExists && isExceptionClass(class) {
		instance.Env.Set(consts.EXCEPTION_ARGS_ATTR, &object.Tuple{Elements: args})
		return nil
	}

	if !initExists {
		if numArgs > 0 || (kwargs != nil && len(kwargs.Pairs) > 0) {
			vm.sp = classSlot
			vm.stack[vm.sp] = nil
			return object.NewError(consts.TypeError, consts.VMErrSTakesNoArgumentsWhenInitIs, class.Name, numArgs)
		}
		return nil
	}

	vm.stack[classSlot] = initMethodClosure
	if err := vm.push(instance); err != nil {
		vm.sp = classSlot
		return fmt.Errorf(consts.VMErrStackOverflowPushingSelfForInitW, err)
	}
	for i, arg := range args {
		if err := vm.push(arg); err != nil {
			vm.sp = classSlot + 1
			return fmt.Errorf(consts.VMErrStackOverflowPushingArgDForInit, i, err)
		}
	}
	if err := vm.callClosureWithKwargs(initMethodClosure, numArgs+1, kwargs); err != nil {
		vm.sp = classSlot + 1
		return fmt.Errorf(consts.VMErrErrorSettingUpInitCallW, err)
	}
	if frame := vm.currentFrame(); frame != nil {
		declaringClass := initMethodClosure.DeclaringClass
		if declaringClass == nil {
			declaringClass = class
		}
		frame.superSelf = instance
		frame.superClass = declaringClass
		vm.superSelf = instance
		vm.superClass = declaringClass
	}
	return nil
}

func (vm *VM) bindArguments(fn *CompiledFunction, args []object.Object, kwargs *object.Dict) ([]object.Object, error) {
	funcName := fn.Name
	if funcName == "" {
		funcName = consts.Lambda
	}
	fixedCount := len(fn.ParamNames)
	if fixedCount == 0 && fn.NumParameters > 0 {
		fixedCount = fn.NumParameters
	}
	if len(args) > fixedCount && fn.VarArgName == "" {
		return nil, object.NewError(consts.TypeError, consts.VMErrSTakesDPositionalArgumentsButD, funcName, fixedCount, len(args))
	}

	bound := make([]object.Object, fixedCount)
	for i := 0; i < fixedCount; i++ {
		if i < len(args) {
			bound[i] = args[i]
		} else if i < len(fn.Defaults) && fn.Defaults[i] != nil {
			if d, ok := fn.Defaults[i].(*defaultExprValue); ok {
				bound[i] = vm.evalDefault(d)
			} else {
				bound[i] = fn.Defaults[i]
			}
		}
	}

	extraKwargs := &object.Dict{}
	if kwargs != nil {
		for _, hash := range kwargs.OrderedHashKeys() {
			pair := kwargs.Pairs[hash]
			key, ok := pair.Key.(*object.String)
			if !ok {
				return nil, object.NewError(consts.TypeError, consts.VMErrKeywordsMustBeStrings)
			}
			matched := false
			for i, name := range fn.ParamNames {
				if name != key.Value {
					continue
				}
				if i < len(args) {
					return nil, object.NewError(consts.TypeError, consts.VMErrSGotMultipleValuesForArgumentS, funcName, key.Value)
				}
				bound[i] = pair.Value
				matched = true
				break
			}
			if matched {
				continue
			}
			if fn.KwArgName == "" {
				return nil, object.NewError(consts.TypeError, consts.VMErrSGotAnUnexpectedKeywordArgumentS, funcName, key.Value)
			}
			hashKey, _ := key.HashKey()
			extraKwargs.SetPairHash(hashKey, pair.Key, pair.Value)
		}
	}

	for i := 0; i < fixedCount; i++ {
		if bound[i] == nil {
			name := fmt.Sprintf("%d", i+1)
			if i < len(fn.ParamNames) {
				name = fn.ParamNames[i]
			}
			return nil, object.NewError(consts.TypeError, consts.InterpreterApplyFunctionMissingPositionalArgError, funcName, name)
		}
	}

	if fn.VarArgName != "" {
		extras := []object.Object{}
		if len(args) > fixedCount {
			extras = append(extras, args[fixedCount:]...)
		}
		bound = append(bound, &object.List{Elements: extras})
	}
	if fn.KwArgName != "" {
		bound = append(bound, extraKwargs)
	}
	return bound, nil
}

// --- callClosure ---
func (vm *VM) callClosure(cl *Closure, numArgs int) error {
	return vm.callClosureWithKwargs(cl, numArgs, nil)
}

func (vm *VM) callClosureWithKwargs(cl *Closure, numArgs int, kwargs *object.Dict) error {
	if cl == nil || cl.Fn == nil {
		return fmt.Errorf(consts.VMErrInternalVmErrorCallClosureCalledWithNil)
	}

	argsStart := vm.sp - numArgs
	if argsStart < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowCalculatingBasePointerForCall, vm.sp, numArgs)
	}
	args := make([]object.Object, numArgs)
	copy(args, vm.stack[argsStart:vm.sp])

	bound, err := vm.bindArguments(cl.Fn, args, kwargs)
	if err != nil {
		return err
	}

	if cl.Fn.IsGenerator {
		if argsStart < 1 {
			return fmt.Errorf(consts.VMErrStackUnderflowCreatingGenerator)
		}
		gen, genErr := vm.newGenerator(cl, bound)
		if genErr != nil {
			return genErr
		}
		vm.sp = argsStart - 1
		return vm.push(gen)
	}

	vm.sp = argsStart
	for _, arg := range bound {
		if err := vm.push(arg); err != nil {
			return fmt.Errorf(consts.VMErrStackOverflowPushingBoundArgumentW, err)
		}
	}

	basePointer := argsStart - 1
	if basePointer < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowCalculatingBasePointerForCall, vm.sp, len(bound))
	}

	frameConstants := cl.Constants
	if frameConstants == nil {
		frameConstants = vm.constants
	}
	newFrame := NewFrame(cl, basePointer, frameConstants, nil)
	if err := vm.pushFrame(newFrame); err != nil {
		return err
	}

	numNewLocalsToAllocate := cl.Fn.NumLocals - len(bound)
	if numNewLocalsToAllocate < 0 {
		vm.popFrame()
		return fmt.Errorf(consts.VMErrInternalCompilerErrorNumLocalsDBoundArguments, cl.Fn.NumLocals, len(bound), cl.Fn.Name)
	}
	for i := 0; i < numNewLocalsToAllocate; i++ {
		if err := vm.push(object.NULL); err != nil {
			vm.popFrame()
			vm.sp = basePointer + len(bound) + 1
			return fmt.Errorf(consts.VMErrStackOverflowAllocatingLocalsW, err)
		}
	}
	return nil
}

func (vm *VM) callBoundMethod(boundMethod *BoundMethod, numArgs int) error {
	return vm.callBoundMethodWithKwargs(boundMethod, numArgs, nil)
}

func (vm *VM) callBoundMethodWithKwargs(boundMethod *BoundMethod, numArgs int, kwargs *object.Dict) error {
	methodClosure := boundMethod.Method
	instance := boundMethod.Instance
	argsSliceStart := vm.sp - numArgs
	if argsSliceStart < 0 || argsSliceStart-1 < 0 {
		return fmt.Errorf(consts.VMErrStackUnderflowPreparingForBoundMethodCall)
	}
	args := make([]object.Object, numArgs)
	copy(args, vm.stack[argsSliceStart:vm.sp])
	vm.sp = argsSliceStart - 1

	if err := vm.push(methodClosure); err != nil {
		vm.sp = argsSliceStart - 1
		return fmt.Errorf(consts.VMErrStackOverflowPushingMethodClosureW, err)
	}
	if err := vm.push(instance); err != nil {
		vm.sp = argsSliceStart - 1
		vm.pop()
		return fmt.Errorf(consts.VMErrStackOverflowPushingSelfForMethodCall, err)
	}
	for _, arg := range args {
		if err := vm.push(arg); err != nil {
			vm.sp = argsSliceStart - 1
			return fmt.Errorf(consts.VMErrStackOverflowPushingArgsForMethodCall, err)
		}
	}
	if err := vm.callClosureWithKwargs(methodClosure, numArgs+1, kwargs); err != nil {
		vm.sp = argsSliceStart - 1
		return fmt.Errorf(consts.VMErrErrorDuringBoundMethodCallSetupW, err)
	}
	if methodClosure.Fn.IsGenerator {
		return nil
	}
	if frame := vm.currentFrame(); frame != nil {
		if inst, ok := instance.(*Instance); ok {
			declaringClass := methodClosure.DeclaringClass
			if declaringClass == nil {
				declaringClass = inst.Class
			}
			frame.superSelf = instance
			frame.superClass = declaringClass
			vm.superSelf = instance
			vm.superClass = declaringClass
		}
	}
	return nil
}
