package interpreter

import (
	"github.com/deniskipeles/swalang/internal/ast"
	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

// InterpreterContext holds the environment and other contextual information needed to evaluate code.
type InterpreterContext struct {
	Env *object.Environment

	// Fields for zero-argument super() calls
	superSelf  object.Object
	superClass *object.Class

	// InstructionPtr is used by generators to track where to resume execution.
	InstructionPtr int

	// SentInValue holds the value passed from a generator's .send() method.
	SentInValue object.Object

	// IsResuming is a flag used by the generator evaluation logic.
	// If true, it means the generator is being resumed from a yield,
	// and the `yield` expression should evaluate to `SentInValue`.
	// If false, it means the generator is running normally, and a
	// `yield` expression should pause the generator.
	IsResuming bool

	// ActiveIterators maps a for-loop AST node to its active iterator.
	// This is crucial for preserving iterator state across yield calls.
	ActiveIterators map[*ast.ForStatement]object.Iterator
	PendingForItem  map[*ast.ForStatement]object.Object // <<< NEW: store the item that was being processed when we yielded

	// BlockPtrs tracks the statement index where each block yielded so a
	// resumed generator continues inside compound statements instead of
	// re-running them from the start.
	BlockPtrs map[*ast.BlockStatement]int

	// ActiveException holds the currently active exception for bare 'raise' statements.
	ActiveException object.Object
}

// SetSuperContext sets the context for a subsequent super() call.
func (ic *InterpreterContext) SetSuperContext(self object.Object, class *object.Class) {
	ic.superSelf = self
	ic.superClass = class
}

// GetSuperSelf retrieves the 'self' object for a zero-argument super() call.
func (ic *InterpreterContext) GetSuperSelf() object.Object {
	return ic.superSelf
}

// GetSuperClass retrieves the '__class__' for a zero-argument super() call.
func (ic *InterpreterContext) GetSuperClass() *object.Class {
	return ic.superClass
}

// NewInterpreterContext creates a new, properly initialized InterpreterContext.
func NewInterpreterContext(env *object.Environment) *InterpreterContext {
	return &InterpreterContext{
		Env:             env,
		ActiveIterators: make(map[*ast.ForStatement]object.Iterator),
		PendingForItem:  make(map[*ast.ForStatement]object.Object), // <<< Initialize
		BlockPtrs:       make(map[*ast.BlockStatement]int),
	}
}

func (ic *InterpreterContext) NewChildContext(env *object.Environment) object.ExecutionContext {
	// Create the new context using the constructor
	newCtx := NewInterpreterContext(env)

	// Carry over the necessary fields from the parent
	newCtx.superSelf = ic.superSelf
	newCtx.superClass = ic.superClass
	newCtx.IsResuming = ic.IsResuming
	newCtx.ActiveException = ic.ActiveException
	// InstructionPtr starts at 0 for a new context.
	// ActiveIterators is already initialized by the constructor.

	return newCtx
}

// Execute implements the core.ExecutionContext interface for the interpreter.
func (ic *InterpreterContext) Execute(callable object.Object, args ...object.Object) object.Object {
	for {
		// First, check for standard callable types.
		switch c := callable.(type) {
		case *object.Function, *object.Builtin, *object.Class, *object.BoundMethod:
			// For these types, `applyFunctionOrClass` handles everything.
			return applyFunctionOrClass(ic, c, args, nil, object.NoToken)
		}

		// If not a standard type, check if it has a __call__ method.
		if getter, ok := callable.(object.AttributeGetter); ok {
			callMethod, found := getter.GetObjectAttribute(ic, constants.ContextGoExecuteCall)
			if found && callMethod != nil {
				callable = callMethod
				continue
			}
		}

		// If we're here, the object is not a standard callable and has no __call__ method.
		return object.NewError(constants.ContextGoExecuteTypeError, constants.ContextGoExecuteReturnErrorValue1ObjectIsNotCallable, callable.Type())
	}
}

// EvaluateASTNode evaluates a given AST node within a specified environment.
// If the environment is nil, it uses the context's current environment.
func (ic *InterpreterContext) EvaluateASTNode(node ast.Node, env *object.Environment) object.Object {
	evalCtx := ic
	// If a specific environment is provided, create a child context for it.
	// This ensures the super() context is maintained even when evaluating
	// an AST node in a different, temporary environment.
	if env != nil && env != ic.Env {
		evalCtx = ic.NewChildContext(env).(*InterpreterContext)
	}
	return Eval(node, evalCtx)
}

// GetCurrentEnvironment returns the environment associated with this context.
func (ic *InterpreterContext) GetCurrentEnvironment() *object.Environment {
	if ic == nil {
		return nil
	}
	return ic.Env
}

// GetGlobalEnvironment returns the outermost environment for globals().
func (ic *InterpreterContext) GetGlobalEnvironment() *object.Environment {
	if ic == nil || ic.Env == nil {
		return nil
	}
	return ic.Env.Root()
}

// GetAsyncRuntime provides access to the global async runtime.
func (ic *InterpreterContext) GetAsyncRuntime() object.AsyncRuntimeAPI {
	if SwalangAsyncRuntime == nil {
		return nil
	}
	return SwalangAsyncRuntime
}
