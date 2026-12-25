package object

import (
	"fmt"
	"os"
	"strings"

	"github.com/deniskipeles/swalang/internal/constants"
)

// Error (Base Error Type)
// ExceptionArgsAccessor lets VM-owned instances participate in the builtin
// exception __init__/__str__ implementations.
type ExceptionArgsAccessor interface {
	SetExceptionArgs(Object)
	GetExceptionArgs() Object
}

type Error struct {
	Message      string
	Line, Column int
	ErrorClass   *Class // The Swalang class of the error (e.g., TypeError, ValueError)
	Instance     *Instance
}

func (e *Error) Type() ObjectType { return ERROR_OBJ }
func (e *Error) Inspect() string {
	className := constants.ErrorKeyword
	if e.ErrorClass != nil {
		className = e.ErrorClass.Name
	}
	return fmt.Sprintf(constants.OBJECT_ERROR_INSPECT_FORMAT, className, e.Message)
}
func (e *Error) Error() string      { return e.Message }
func (e *Error) GetMessage() string { return e.Message }

var _ Object = (*Error)(nil)
var _ error = (*Error)(nil)

var (
	// These will be initialized in init()
	BaseExceptionClass         *Class
	ExceptionClass             *Class
	TypeErrorClass             *Class
	ValueErrorClass            *Class
	NameErrorClass             *Class
	IndexErrorClass            *Class
	KeyErrorClass              *Class
	AttributeErrorClass        *Class
	ZeroDivisionErrorClass     *Class
	AssertionErrorClass        *Class
	ImportErrorClass           *Class
	ModuleNotFoundErrorClass   *Class
	ModuleImportErrorClass     *Class
	OSErrorClass               *Class
	JSONDecodeErrorClass       *Class
	JSONEncodeErrorClass       *Class
	InternalErrorClass         *Class
	InternalServerErrorClass   *Class
	AsyncHTTPHandlerErrorClass *Class

	WebSocketClosedErrorClass *Class
	WebSocketWriteErrorClass  *Class
	HTTPClientErrorClass      *Class
	HTTPServerErrorClass      *Class
	RequestErrorClass         *Class
	TimeoutErrorClass         *Class
	WebSocketReadErrorClass   *Class

	TemplateErrorClass       *Class
	NotImplementedErrorClass *Class
	RuntimeErrorClass        *Class
	MemoryErrorClass         *Class
	EOFErrorClass            *Class
	OverflowErrorClass       *Class
	CancelledErrorClass      *Class
	SyntaxErrorClass         *Class
	StopIterationClass       *Class
)

// Maps names to the class objects for easy lookup in NewError
var BuiltinExceptionClasses = make(map[string]*Class)

// AsError converts an exception instance into the internal Error wrapper used
// for control-flow propagation.
func AsError(obj Object) *Error {
	if err, ok := obj.(*Error); ok {
		return err
	}
	inst, ok := obj.(*Instance)
	if !ok {
		return nil
	}

	isException := false
	for _, cls := range inst.Class.MRO {
		if cls == BaseExceptionClass {
			isException = true
			break
		}
	}
	if !isException {
		return nil
	}

	message := inst.Inspect()
	if inst.Env != nil {
		if argsObj, found := inst.Env.Get(constants.EXCEPTION_ARGS_ATTR); found {
			if argsTuple, ok := argsObj.(*Tuple); ok && len(argsTuple.Elements) > 0 {
				if len(argsTuple.Elements) == 1 {
					if strVal, ok := argsTuple.Elements[0].(*String); ok {
						message = strVal.Value
					} else {
						message = argsTuple.Elements[0].Inspect()
					}
				} else {
					message = argsTuple.Inspect()
				}
			}
		}
	}

	return &Error{Message: message, ErrorClass: inst.Class, Instance: inst}
}

// CreateExceptionClass creates a class object for a built-in exception.
func CreateExceptionClass(name string, base *Class) *Class {
	methods := make(map[string]Object)

	// A Go-based __init__ that captures all arguments and stores them in `self.args`.
	exceptionInitFn := func(ctx ExecutionContext, args ...Object) Object {
		// args[0] is self, args[1:] are the messages passed to the exception
		if len(args) < 1 {
			return NewError(constants.TypeError, constants.INIT_REQUIRES_SELF_ARGUMENT)
		}
		if self, ok := args[0].(*Instance); ok {
			if self.Env == nil {
				self.Env = NewEnvironment()
			}
			self.Env.Set(constants.EXCEPTION_ARGS_ATTR, &Tuple{Elements: args[1:]})
			isOSError := false
			if OSErrorClass != nil && self.Class != nil {
				for _, cls := range self.Class.MRO {
					if cls == OSErrorClass {
						isOSError = true
						break
					}
				}
			}
			if isOSError && len(args) >= 3 {
				self.Env.Set(constants.OSERROR_ERRNO_ATTR, args[1])
				self.Env.Set(constants.OSERROR_STRERROR_ATTR, args[2])
				if len(args) >= 4 {
					self.Env.Set(constants.OSERROR_FILENAME_ATTR, args[3])
				}
			}
			return NULL
		}
		if accessor, ok := args[0].(ExceptionArgsAccessor); ok {
			accessor.SetExceptionArgs(&Tuple{Elements: args[1:]})
			return NULL
		}
		return NewError(constants.TypeError, constants.INIT_MUST_CALL_ON_AN_EXCEPTION_INSTANCE_NOT_OTHER, args[0].Type())
	}
	methods[constants.DunderInit] = &Builtin{Fn: exceptionInitFn, Name: name + constants.DotOperator + constants.DunderInit}

	// A Go-based __str__ that retrieves the message from `self.args`.
	exceptionStrFn := func(ctx ExecutionContext, args ...Object) Object {
		// args[0] is self
		if len(args) != 1 {
			return NewError(constants.TypeError, constants.STR_TAKES_EXACTLY_ONE_ARGUMENT__SELF)
		}
		var argsTupleObj Object
		if self, ok := args[0].(*Instance); ok {
			if self.Env != nil {
				argsTupleObj, _ = self.Env.Get(constants.EXCEPTION_ARGS_ATTR)
			}
		} else if accessor, ok := args[0].(ExceptionArgsAccessor); ok {
			argsTupleObj = accessor.GetExceptionArgs()
		} else {
			return NewError(constants.TypeError, constants.STR_MUST_BE_CALLED_ON_AN_EXCEPTION_INSTANCE_NOT_OTHER, args[0].Type())
		}
		if self, ok := args[0].(*Instance); ok && self.Env != nil {
			if errnoObj, found := self.Env.Get(constants.OSERROR_ERRNO_ATTR); found {
				msg := constants.OSERROR_ERRNO_PREFIX + errnoObj.Inspect() + constants.OSERROR_ERRNO_SUFFIX
				if strerrorObj, found := self.Env.Get(constants.OSERROR_STRERROR_ATTR); found {
					if s, ok := strerrorObj.(*String); ok {
						msg += constants.OSERROR_SPACE + s.Value
					} else {
						msg += constants.OSERROR_SPACE + strerrorObj.Inspect()
					}
				}
				if filenameObj, found := self.Env.Get(constants.OSERROR_FILENAME_ATTR); found && filenameObj != NULL {
					if s, ok := filenameObj.(*String); ok {
						msg += constants.OSERROR_FILENAME_SEP + s.Value + constants.OSERROR_SINGLE_QUOTE
					} else {
						msg += constants.OSERROR_FILENAME_SEP + filenameObj.Inspect() + constants.OSERROR_SINGLE_QUOTE
					}
				}
				return NewString(msg)
			}
		}
		if argsTupleObj == nil {
			return NewString(constants.EmptyString)
		}

		argsTuple, ok := argsTupleObj.(*Tuple)
		if !ok || len(argsTuple.Elements) == 0 {
			return NewString(constants.EmptyString)
		}

		// If there's only one argument, return its string representation.
		// This matches Python's behavior (e.g., str(Exception("msg")) -> "msg").
		if len(argsTuple.Elements) == 1 {
			firstArg := argsTuple.Elements[0]
			// If the argument was a string, return its raw value.
			if strVal, isStr := firstArg.(*String); isStr {
				return strVal
			}
			// For other types (like int), use their Inspect() representation.
			return NewString(firstArg.Inspect())
		}

		// If there are multiple arguments, return the string representation of the tuple.
		return NewString(argsTuple.Inspect())
	}
	methods[constants.DunderStr] = &Builtin{Fn: exceptionStrFn, Name: name + constants.DotOperator + constants.DunderStr}

	superclasses := []*Class{}
	if base != nil {
		superclasses = append(superclasses, base)
	} else if name != constants.BuiltinsObjectType && ObjectClass != nil {
		superclasses = append(superclasses, ObjectClass)
	}

	classObj := &Class{
		Name:           name,
		Superclasses:   superclasses,
		Methods:        methods,
		ClassVariables: NewEnvironment(),
	}

	mro, err := ComputeMRO(classObj, ObjectClass)
	if err != nil {
		fmt.Fprintf(os.Stderr, constants.EXCEPTION_MRO_COMPUTATION_FAILED, name, err)
		os.Exit(1)
	}
	classObj.MRO = mro

	return classObj
}

func init() {
	if ObjectClass == nil {
		ObjectClass = &Class{Name: constants.BuiltinsObjectType, MRO: []*Class{}}
		ObjectClass.MRO = []*Class{ObjectClass}
	}

	// Hierarchy based on Python 3: object -> BaseException -> Exception -> ...
	BaseExceptionClass = CreateExceptionClass(constants.BaseException, ObjectClass)
	ExceptionClass = CreateExceptionClass(constants.Exception, BaseExceptionClass)

	// Standard Errors inherit from Exception
	SyntaxErrorClass = CreateExceptionClass(constants.SyntaxError, ExceptionClass)
	TypeErrorClass = CreateExceptionClass(constants.TypeError, ExceptionClass)
	ValueErrorClass = CreateExceptionClass(constants.ValueError, ExceptionClass)
	NameErrorClass = CreateExceptionClass(constants.NameError, ExceptionClass)
	IndexErrorClass = CreateExceptionClass(constants.IndexError, ExceptionClass)
	KeyErrorClass = CreateExceptionClass(constants.KeyError, IndexErrorClass) // KeyError inherits from IndexError
	AttributeErrorClass = CreateExceptionClass(constants.AttributeError, ExceptionClass)
	ZeroDivisionErrorClass = CreateExceptionClass(constants.ZeroDivisionError, ExceptionClass)
	AssertionErrorClass = CreateExceptionClass(constants.AssertionError, ExceptionClass)

	ImportErrorClass = CreateExceptionClass(constants.ImportError, ExceptionClass)
	ModuleNotFoundErrorClass = CreateExceptionClass(constants.ModuleNotFoundError, ExceptionClass)
	ModuleImportErrorClass = CreateExceptionClass(constants.ModuleImportError, ExceptionClass)
	OSErrorClass = CreateExceptionClass(constants.OSError, ExceptionClass)
	NotImplementedErrorClass = CreateExceptionClass(constants.NotImplementedError, ExceptionClass)
	RuntimeErrorClass = CreateExceptionClass(constants.RuntimeError, ExceptionClass)
	MemoryErrorClass = CreateExceptionClass(constants.MemoryError, ExceptionClass)
	EOFErrorClass = CreateExceptionClass(constants.EOFError, ExceptionClass)
	OverflowErrorClass = CreateExceptionClass(constants.OverflowError, ExceptionClass)
	CancelledErrorClass = CreateExceptionClass(constants.CancelledError, ExceptionClass)

	// websocket and http
	WebSocketClosedErrorClass = CreateExceptionClass(constants.WebSocketClosedError, ExceptionClass)
	WebSocketWriteErrorClass = CreateExceptionClass(constants.WebSocketWriteError, ExceptionClass)
	WebSocketReadErrorClass = CreateExceptionClass(constants.WebSocketReadError, ExceptionClass)
	HTTPClientErrorClass = CreateExceptionClass(constants.HTTPClientError, ExceptionClass)
	HTTPServerErrorClass = CreateExceptionClass(constants.HTTPServerError, ExceptionClass)
	RequestErrorClass = CreateExceptionClass(constants.RequestError, ExceptionClass)
	TimeoutErrorClass = CreateExceptionClass(constants.TimeoutError, ExceptionClass)

	// Custom errors for libraries
	JSONDecodeErrorClass = CreateExceptionClass(constants.JSONDecodeError, ValueErrorClass) // Subclass of ValueError
	JSONEncodeErrorClass = CreateExceptionClass(constants.JSONEncodeError, ValueErrorClass) // Subclass of ValueError
	InternalServerErrorClass = CreateExceptionClass(constants.InternalServerError, ExceptionClass)
	AsyncHTTPHandlerErrorClass = CreateExceptionClass(constants.AsyncHTTPHandlerError, ExceptionClass)
	TemplateErrorClass = CreateExceptionClass(constants.TemplateError, ExceptionClass)

	// Internal Error
	InternalErrorClass = CreateExceptionClass(constants.InternalError, ExceptionClass)
	// StopIteration is special, inherits directly from BaseException in Python 3
	StopIterationClass = CreateExceptionClass(constants.StopIteration, BaseExceptionClass)

	// Populate the lookup map
	BuiltinExceptionClasses[BaseExceptionClass.Name] = BaseExceptionClass
	BuiltinExceptionClasses[ExceptionClass.Name] = ExceptionClass
	BuiltinExceptionClasses[SyntaxErrorClass.Name] = SyntaxErrorClass
	BuiltinExceptionClasses[TypeErrorClass.Name] = TypeErrorClass
	BuiltinExceptionClasses[ValueErrorClass.Name] = ValueErrorClass
	BuiltinExceptionClasses[NameErrorClass.Name] = NameErrorClass
	BuiltinExceptionClasses[IndexErrorClass.Name] = IndexErrorClass
	BuiltinExceptionClasses[KeyErrorClass.Name] = KeyErrorClass
	BuiltinExceptionClasses[AttributeErrorClass.Name] = AttributeErrorClass
	BuiltinExceptionClasses[ZeroDivisionErrorClass.Name] = ZeroDivisionErrorClass
	BuiltinExceptionClasses[AssertionErrorClass.Name] = AssertionErrorClass
	BuiltinExceptionClasses[ImportErrorClass.Name] = ImportErrorClass
	BuiltinExceptionClasses[ModuleNotFoundErrorClass.Name] = ModuleNotFoundErrorClass
	BuiltinExceptionClasses[ModuleImportErrorClass.Name] = ModuleImportErrorClass
	BuiltinExceptionClasses[OSErrorClass.Name] = OSErrorClass
	BuiltinExceptionClasses[NotImplementedErrorClass.Name] = NotImplementedErrorClass
	BuiltinExceptionClasses[RuntimeErrorClass.Name] = RuntimeErrorClass
	BuiltinExceptionClasses[MemoryErrorClass.Name] = MemoryErrorClass
	BuiltinExceptionClasses[EOFErrorClass.Name] = EOFErrorClass
	BuiltinExceptionClasses[OverflowErrorClass.Name] = OverflowErrorClass
	BuiltinExceptionClasses[CancelledErrorClass.Name] = CancelledErrorClass
	BuiltinExceptionClasses[JSONDecodeErrorClass.Name] = JSONDecodeErrorClass
	BuiltinExceptionClasses[JSONEncodeErrorClass.Name] = JSONEncodeErrorClass
	BuiltinExceptionClasses[InternalServerErrorClass.Name] = InternalServerErrorClass
	BuiltinExceptionClasses[AsyncHTTPHandlerErrorClass.Name] = AsyncHTTPHandlerErrorClass
	BuiltinExceptionClasses[InternalErrorClass.Name] = InternalErrorClass
	BuiltinExceptionClasses[TemplateErrorClass.Name] = TemplateErrorClass
	BuiltinExceptionClasses[StopIterationClass.Name] = StopIterationClass

	// Localised exception names may contain spaces, which cannot be used as
	// identifiers. Register a CamelCase alias such as "KosaLaAina" so
	// programs can still catch those classes by name.
	names := make([]string, 0, len(BuiltinExceptionClasses))
	for name := range BuiltinExceptionClasses {
		names = append(names, name)
	}
	for _, name := range names {
		if alias := exceptionIdentifierAlias(name); alias != "" {
			BuiltinExceptionClasses[alias] = BuiltinExceptionClasses[name]
		}
	}

	// Keep the English names available in localised builds so programs and
	// libraries written with the canonical Python spelling keep working.
	englishAliases := map[string]*Class{
		"BaseException":         BaseExceptionClass,
		"Exception":             ExceptionClass,
		"SyntaxError":           SyntaxErrorClass,
		"TypeError":             TypeErrorClass,
		"ValueError":            ValueErrorClass,
		"NameError":             NameErrorClass,
		"IndexError":            IndexErrorClass,
		"KeyError":              KeyErrorClass,
		"AttributeError":        AttributeErrorClass,
		"ZeroDivisionError":     ZeroDivisionErrorClass,
		"AssertionError":        AssertionErrorClass,
		"ImportError":           ImportErrorClass,
		"ModuleImportError":     ModuleImportErrorClass,
		"ModuleNotFoundError":   ModuleNotFoundErrorClass,
		"RuntimeError":          RuntimeErrorClass,
		"OSError":               OSErrorClass,
		"NotImplementedError":   NotImplementedErrorClass,
		"EOFError":              EOFErrorClass,
		"OverflowError":         OverflowErrorClass,
		"CancelledError":        CancelledErrorClass,
		"JSONDecodeError":       JSONDecodeErrorClass,
		"JSONEncodeError":       JSONEncodeErrorClass,
		"InternalServerError":   InternalServerErrorClass,
		"AsyncHTTPHandlerError": AsyncHTTPHandlerErrorClass,
		"InternalError":         InternalErrorClass,
		"TemplateError":         TemplateErrorClass,
		"StopIteration":         StopIterationClass,
		"HTTPClientError":       HTTPClientErrorClass,
		"HTTPServerError":       HTTPServerErrorClass,
		"RequestError":          RequestErrorClass,
		"TimeoutError":          TimeoutErrorClass,
		"WebSocketClosedError":  WebSocketClosedErrorClass,
		"WebSocketWriteError":   WebSocketWriteErrorClass,
		"WebSocketReadError":    WebSocketReadErrorClass,
	}
	for name, class := range englishAliases {
		BuiltinExceptionClasses[name] = class
	}
	registerSwahiliExceptionAliases()

	// Update the singleton STOP_ITERATION error object with its class
	STOP_ITERATION.ErrorClass = StopIterationClass
}

func exceptionIdentifierAlias(name string) string {
	fields := strings.Fields(name)
	if len(fields) < 2 {
		return ""
	}
	var b strings.Builder
	for _, field := range fields {
		b.WriteString(strings.ToUpper(field[:1]))
		b.WriteString(field[1:])
	}
	return b.String()
}
