package builtins

import (
	"reflect" // For id()
	"sort"    // For deterministic dir() output
	"strings" // For getattr error message

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

// --- isinstance() ---
// --- isinstance() ---
// Accepts ExecutionContext (may be needed for future __instancecheck__)
func pyIsInstanceFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 2 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectIsInstanceArgCountError, len(args))
	}
	obj := args[0]
	classinfo := args[1]

	// --- THIS IS THE FIX ---
	// Check if classinfo is a tuple. If it is, iterate over it and check
	// against each type in the tuple.
	if classTuple, isTuple := classinfo.(*object.Tuple); isTuple {
		for _, typeInTuple := range classTuple.Elements {
			// Recursively call our own logic for each type in the tuple.
			// We can use a helper to avoid duplicating the main logic.
			isMatch, errObj := isInstanceCheckHelper(ctx, obj, typeInTuple)
			if errObj != nil {
				// If any check inside the tuple raises an error (e.g., it contains a non-type), propagate it.
				return errObj
			}
			if isMatch {
				// If we find a match with any type in the tuple, return True immediately.
				return object.TRUE
			}
		}
		// If the loop completes without finding a match, return False.
		return object.FALSE
	}
	// --- END OF FIX ---

	// If classinfo is not a tuple, proceed with the original logic.
	isMatch, errObj := isInstanceCheckHelper(ctx, obj, classinfo)
	if errObj != nil {
		return errObj
	}
	return object.NativeBoolToBooleanObject(isMatch)
}

// isInstanceCheckHelper contains the logic for checking a single type.
func isInstanceCheckHelper(ctx object.ExecutionContext, obj, classinfo object.Object) (bool, object.Object) {
	// Check against user-defined object.Class first
	if targetClass, ok := classinfo.(*object.Class); ok {
		// This uses the MRO, so it's the most robust check.
		isMatch, err := object.IsInstance(ctx, obj, targetClass)
		if err != nil {
			return false, err // Propagate internal errors from IsInstance
		}
		return isMatch, nil
	}

	// Handle built-in types by checking their *constructor* functions
	if builtinType, ok := classinfo.(*object.Builtin); ok {
		// checkBuiltinInstanceOf handles builtins like `int`, `str`, `list`, etc.
		result := checkBuiltinInstanceOf(obj, builtinType)
		return result == object.TRUE, nil
	}

	// If classinfo is some other kind of object that's not a type, it's an error.
	return false, object.NewError(constants.TypeError, constants.BuiltinsObjectIsInstanceArg2TypeError, classinfo.Type())
}

// Helper function to check if obj is an instance of a built-in type
// (No changes needed in this helper function)
func checkBuiltinInstanceOf(obj object.Object, builtinType *object.Builtin) object.Object {
	// In Swalang, we use the constructor functions (like `int`, `str`) as the type objects.
	// The `Name` field of the Builtin struct helps us identify them.
	switch builtinType.Name {
	// Standard Types
	case constants.BuiltinsStrFuncName:
		_, ok := obj.(*object.String)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsIntFuncName:
		_, ok := obj.(*object.Integer)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsBoolFuncName:
		_, ok := obj.(*object.Boolean)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsFloatFuncName:
		_, ok := obj.(*object.Float)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsListFuncName:
		_, ok := obj.(*object.List)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsDictFuncName:
		_, ok := obj.(*object.Dict)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsTupleFuncName:
		_, ok := obj.(*object.Tuple)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsSetFuncName:
		_, ok := obj.(*object.Set)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsBytesFuncName:
		_, ok := obj.(*object.Bytes)
		return object.NativeBoolToBooleanObject(ok)
	case constants.BuiltinsByteArrayFuncName:
		_, ok := obj.(*object.ByteArray)
		return object.NativeBoolToBooleanObject(ok)

	// In Python, everything is an instance of object.
	case constants.BuiltinsObjectFuncName:
		return object.TRUE
	case constants.BuiltinsTypeFuncName:
		_, ok := obj.(*object.Class)
		return object.NativeBoolToBooleanObject(ok)
	}
	return object.FALSE
}

// --- issubclass() ---
// Accepts ExecutionContext (may be needed for future __subclasscheck__)
func pyIsSubclassFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 2 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectIsSubclassArgCountError, len(args))
	}

	class1, ok1 := args[0].(*object.Class)
	if !ok1 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectIsSubclassArg1TypeError)
	}

	if classTuple, isTuple := args[1].(*object.Tuple); isTuple {
		for _, candidate := range classTuple.Elements {
			result := pyIsSubclassFn(ctx, class1, candidate)
			if result == object.TRUE {
				return object.TRUE
			}
		}
		return object.FALSE
	}

	class2, ok2 := args[1].(*object.Class)
	if !ok2 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectIsSubclassArg2TypeError)
	}

	if class1 == class2 {
		return object.TRUE
	}
	for _, candidate := range class1.MRO {
		if candidate == class2 {
			return object.TRUE
		}
	}
	return object.FALSE
}

// --- id() ---
// Returns memory address of the Go object backing the Swalang object
// Accepts ExecutionContext (unused but required by signature)
func pyIdFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 1 {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectIdArgCountError, len(args))
	}
	// Use reflection to get the pointer address.
	// Note: Pointer address isn't guaranteed stable by Go GC.
	ptr := reflect.ValueOf(args[0]).Pointer()
	return &object.Integer{Value: int64(ptr)}
}

// --- hasattr() ---
// Accepts ExecutionContext (needed for potential __getattr__ call)
// Accepts ExecutionContext (needed for potential __getattr__ call)
func pyHasAttrFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 2 {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectHasattrArgCountError)
	}
	obj := args[0]
	nameObj, ok := args[1].(*object.String)
	if !ok {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectHasattrNameTypeError)
	}

	// We reuse the getattr logic but catch the AttributeError.
	result := pyGetAttrFn(ctx, obj, nameObj)

	if errResult, isErr := result.(*object.Error); isErr {
		// Check if the error is specifically an AttributeError.
		if errResult.ErrorClass == object.AttributeErrorClass {
			return object.FALSE // AttributeError means it doesn't have it
		}
		// Python's hasattr suppresses most errors. Return FALSE on any error for simplicity.
		return object.FALSE
	}

	// If no error occurred, the attribute exists
	return object.TRUE
}

// func pyHasAttrFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
// 	if len(args) != 2 {
// 		// Use object.NewError
// 		return object.NewError(constants.TypeError, constants.BuiltinsObjectHasattrArgCountError)
// 	}
// 	obj := args[0]
// 	nameObj, ok := args[1].(*object.String)
// 	if !ok {
// 		// Use object.NewError
// 		return object.NewError(constants.TypeError, constants.BuiltinsObjectHasattrNameTypeError)
// 	}
// 	name := nameObj.Value

// 	// --- Attempt getattr using a helper (avoids raising error) ---
// 	// We need a way to try getting the attribute without immediately failing.
// 	// Let's reuse the getattr logic but catch the AttributeError.
// 	result := pyGetAttrFn(ctx, obj, nameObj) // Pass nameObj directly

// 	if errResult, isErr := result.(*object.Error); isErr {
// 		// Check if the error message indicates AttributeError (fragile check)
// 		if strings.HasSuffix(errResult.Message, constants.SingleQuote+name+constants.SingleQuote) && strings.Contains(errResult.Message, constants.BuiltinsObjectHasNoAttribute) {
// 			return object.FALSE // AttributeError means it doesn't have it
// 		}
// 		// If it was some other error during attribute lookup, maybe propagate it?
// 		// Python's hasattr suppresses most errors. Let's return FALSE on any error for now.
// 		return object.FALSE
// 	}

// 	// If no error occurred, the attribute exists
// 	return object.TRUE
// }

// --- getattr() ---
// Accepts ExecutionContext (needed for __getattr__ and method binding)
// Updated to handle optional default value.
func pyGetAttrFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	var obj object.Object
	var nameObj *object.String
	var defaultVal object.Object
	var name string
	hasDefault := false
	// Use a generic placeholder token for errors originating from getattr logic itself
	errReportingToken := object.NoToken

	switch len(args) {
	case 2:
		obj = args[0]
		nameObjArg, ok := args[1].(*object.String)
		if !ok {
			// Error for wrong argument type to getattr itself
			return object.NewErrorWithLocation(errReportingToken, constants.TypeError, constants.BuiltinsObjectGetattrNameTypeError)
		}
		nameObj = nameObjArg
	case 3:
		obj = args[0]
		nameObjArg, ok := args[1].(*object.String)
		if !ok {
			return object.NewErrorWithLocation(errReportingToken, constants.TypeError, constants.BuiltinsObjectGetattrNameTypeError)
		}
		nameObj = nameObjArg
		defaultVal = args[2]
		hasDefault = true
	default:
		return object.NewErrorWithLocation(errReportingToken, constants.TypeError, constants.BuiltinsObjectGetattrArgCountError, len(args))
	}
	name = nameObj.Value

	var foundValue object.Object = nil

	// --- Primary Lookup: AttributeGetter interface ---
	if getter, isGetter := obj.(object.AttributeGetter); isGetter {
		attrVal, found := getter.GetObjectAttribute(ctx, name) // Pass context
		if found {
			if errObj, isActualError := attrVal.(*object.Error); isActualError {
				isSpecificAttributeError := strings.Contains(errObj.Message, constants.AttributeErrorColon) ||
					(strings.Contains(errObj.Message, constants.BuiltinsObjectHasNoAttribute) && strings.HasSuffix(errObj.Message, constants.SingleQuote+name+constants.SingleQuote))

				if hasDefault && isSpecificAttributeError {
					// Fall through to return defaultVal. foundValue remains nil.
				} else {
					return errObj // Propagate the error.
				}
			} else {
				foundValue = attrVal
			}
		}
	}
	// --- End AttributeGetter Lookup ---

	// --- Handle __getattr__ if attribute not found by AttributeGetter ---
	if foundValue == nil {
		if inst, isInst := obj.(*object.Instance); isInst && inst.Class != nil {
			var getattrDunderObj object.Object
			for _, cls := range inst.Class.MRO {
				if method, ok := cls.Methods[constants.DunderGetAttr]; ok {
					getattrDunderObj = method
					break
				}
			}
			if getattrDunderObj != nil {
				if getattrDunder, isFunc := getattrDunderObj.(*object.Function); isFunc {
					boundGetattr := &object.BoundMethod{Instance: inst, Method: getattrDunder}
					resultFromDunder := object.ApplyBoundMethod(ctx, boundGetattr, []object.Object{nameObj}, errReportingToken)
					if object.IsError(resultFromDunder) {
						if errObj, isActualError := resultFromDunder.(*object.Error); isActualError {
							isSpecificAttributeError := strings.Contains(errObj.Message, constants.AttributeErrorColon) ||
								(strings.Contains(errObj.Message, constants.BuiltinsObjectHasNoAttribute) && strings.HasSuffix(errObj.Message, constants.SingleQuote+name+constants.SingleQuote))
							if hasDefault && isSpecificAttributeError {
								// Fall through to return defaultVal. foundValue remains nil.
							} else {
								return resultFromDunder
							}
						} else {
							return resultFromDunder // Should not happen if IsError is true
						}
					} else {
						foundValue = resultFromDunder
					}
				}
			}
		}
	}
	// --- End __getattr__ Handling ---

	// --- Return Result ---
	if foundValue != nil {
		return foundValue
	} else if hasDefault {
		return defaultVal
	} else {
		typeName := string(obj.Type())
		if inst, ok := obj.(*object.Instance); ok && inst.Class != nil {
			typeName = inst.Class.Name
		}
		// The error is about 'obj' not having 'name', so errReportingToken (generic) is appropriate.
		return object.NewErrorWithLocation(errReportingToken, constants.AttributeError, constants.ErrNoAttribute, typeName, name)
	}
}

// --- setattr() ---
// Accepts ExecutionContext (needed for potential __setattr__)
func pySetAttrFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 3 {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectSetattrArgCountError)
	}
	obj := args[0]
	nameObj, ok := args[1].(*object.String)
	if !ok {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectSetattrNameTypeError)
	}
	value := args[2]
	name := nameObj.Value

	// --- Check for __setattr__ method ---
	// TODO: Implement __setattr__ lookup and call via context.
	// If __setattr__ exists, call it:
	// result := ctx.Execute(setattrMethod, nameObj, value)
	// if object.IsError(result) { return result }
	// return object.NULL // __setattr__ handles the setting

	// --- Default setattr behavior (if no __setattr__) ---
	if setter, ok := obj.(object.AttributeSetter); ok {
		setter.SetObjectAttribute(name, value)
		return object.NULL
	}
	// Simplification: Only allow setting on object.Instance for now
	instance, ok := obj.(*object.Instance)
	if !ok {
		// TODO: Allow setting on classes, modules?
		// Use object.NewError
		return object.NewError(constants.AttributeError, constants.BuiltinsObjectSetattrAttributeError, obj.Type(), name)
	}

	// Lazily initialize environment if needed
	if instance.Env == nil {
		instance.Env = object.NewEnvironment()
	}
	instance.Env.Set(name, value) // Set attribute directly on instance's env
	return object.NULL            // setattr returns None
}

// --- delattr() ---
// Accepts ExecutionContext (needed for potential __delattr__)
func pyDelAttrFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 2 {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectDelattrArgCountError)
	}
	obj := args[0]
	nameObj, ok := args[1].(*object.String)
	if !ok {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectDelattrNameTypeError)
	}
	name := nameObj.Value

	// --- Check for __delattr__ method ---
	// TODO: Implement __delattr__ lookup and call via context.
	// If __delattr__ exists, call it:
	// result := ctx.Execute(delattrMethod, nameObj)
	// if object.IsError(result) { return result }
	// return object.NULL // __delattr__ handles the deletion

	// --- Default delattr behavior (if no __delattr__) ---
	// Simplification: Only allow deleting from object.Instance env for now
	instance, ok := obj.(*object.Instance)
	if !ok {
		// Use object.NewError
		return object.NewError(constants.AttributeError, constants.BuiltinsObjectDelattrNotSupported, obj.Type())
	}

	// Try deleting from instance's environment
	// Requires an `Unset` or `Delete` method on Environment
	if instance.Env == nil { // Cannot delete if env doesn't exist
		return object.NewError(constants.AttributeError, constants.ErrorFormat, name)
	}
	deleted := instance.Env.Delete(name) // Assuming Env.Delete method exists and returns bool
	if !deleted {
		// Attribute didn't exist in the instance env
		return object.NewError(constants.AttributeError, constants.ErrorFormat, name)
	}

	return object.NULL // delattr returns None
}

// --- callable() ---
// Accepts ExecutionContext (needed for potential __call__ check on instances)
func pyCallableFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 1 {
		// Use object.NewError
		return object.NewError(constants.TypeError, constants.BuiltinsObjectCallableArgCountError, len(args))
	}
	obj := args[0]

	switch obj.(type) {
	case *object.Function:
		return object.TRUE
	case *object.Builtin:
		return object.TRUE
	case *object.Class: // object.Class is callable
		return object.TRUE
	// case *vm.Class: // vm.Class should also be callable
	//	return object.TRUE
	case *object.BoundMethod:
		return object.TRUE
	// case *vm.BoundMethod: // vm.BoundMethod should also be callable
	//	return object.TRUE
	case *object.Instance:
		// Check if the instance's class has a __call__ method
		// This requires access to the class definition.
		if inst, ok := obj.(*object.Instance); ok && inst.Class != nil {
			if _, methodOk := inst.Class.Methods[constants.DunderCall]; methodOk {
				return object.TRUE
			}
		}
		// case *vm.Instance: // Also check vm.Instance if distinct type
		//	if inst, ok := obj.(*vm.Instance); ok && inst.Class != nil {
		//		if _, methodOk := inst.Class.Methods["__call__"]; methodOk {
		//			return object.TRUE
		//		}
		//	}
	}
	if callable, ok := obj.(object.CallableObject); ok && callable.IsCallable() {
		return object.TRUE
	}
	return object.FALSE
}

// Swalang: property(fget=None, fset=None, fdel=None, doc=None)
func pyPropertyFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) > 4 {
		return object.NewError(constants.TypeError, constants.BuiltinsPropertyTakesAtMost4Arguments)
	}

	// This is a simplified implementation that only handles the first argument (fget),
	// which is the most common use case for the @property decorator.
	var fget, fset, fdel, doc object.Object = object.NULL, object.NULL, object.NULL, object.NULL

	if len(args) >= 1 {
		fget = args[0]
	}
	if len(args) >= 2 {
		fset = args[1]
	}
	if len(args) >= 3 {
		fdel = args[2]
	}
	if len(args) == 4 {
		doc = args[3]
	}

	// The decorated function is passed as the first argument.
	if fget != object.NULL && !object.IsCallable(fget) {
		return object.NewError(constants.TypeError, constants.BuiltinsPropertyFgetArgumentMustBeACallable)
	}

	return &object.Property{
		FGet: fget,
		FSet: fset,
		FDel: fdel,
		Doc:  doc,
	}
}

// --- PLACEHOLDERS for complex object functions ---
// Update signatures to accept context

func objectNames(obj object.Object) []string {
	seen := make(map[string]bool)
	add := func(name string) { seen[name] = true }
	addClass := func(class *object.Class) {
		if class == nil {
			return
		}
		for _, current := range class.MRO {
			for name := range current.Methods {
				add(name)
			}
			if current.ClassVariables != nil {
				for name := range current.ClassVariables.Items() {
					add(name)
				}
			}
		}
	}

	switch value := obj.(type) {
	case *object.Instance:
		if value.Env != nil {
			for name := range value.Env.Items() {
				add(name)
			}
		}
		addClass(value.Class)
	case *object.Class:
		addClass(value)
	case *object.Module:
		if value.Env != nil {
			for name := range value.Env.Items() {
				add(name)
			}
		}
	case *object.Dict:
		for _, pair := range value.Pairs {
			add(pair.Key.Inspect())
		}
		for _, name := range []string{
			constants.DictGetMethodName,
			constants.DictKeysMethodName,
			constants.DictValuesMethodName,
			constants.DictItemsMethodName,
			constants.DictUpdateMethodName,
			constants.DunderLen,
			constants.DunderContains,
		} {
			add(name)
		}
	case *object.String:
		for _, name := range []string{
			constants.STRING_UPPER_METHOD_NAME,
			constants.STRING_LOWER_METHOD_NAME,
			constants.STRING_STARTSWITH_METHOD_NAME,
			constants.STRING_SPLIT_METHOD_NAME,
			constants.STRING_JOIN_METHOD_NAME,
			constants.STRING_STRIP_METHOD_NAME,
			constants.STRING_LSTRIP_METHOD_NAME,
			constants.STRING_RSTRIP_METHOD_NAME,
			constants.STRING_ENDSWITH_METHOD_NAME,
			constants.STRING_REPLACE_METHOD_NAME,
			constants.STRING_FIND_METHOD_NAME,
			constants.STRING_ENCODE_METHOD_NAME,
			constants.STRING_FORMAT_METHOD_NAME,
			constants.DunderLen,
			constants.DunderContains,
			constants.DunderMul,
			constants.DunderRMul,
		} {
			add(name)
		}
	case *object.List:
		for _, name := range []string{
			constants.LIST_APPEND_METHOD_NAME,
			constants.LIST_EXTEND_METHOD_NAME,
			constants.LIST_INSERT_METHOD_NAME,
			constants.LIST_POP_METHOD_NAME,
			constants.LIST_REMOVE_METHOD_NAME,
			constants.LIST_INDEX_METHOD_NAME,
			constants.LIST_COUNT_METHOD_NAME,
			constants.DunderLen,
			constants.DunderAdd,
			constants.DunderMul,
			constants.DunderRMul,
			constants.DunderContains,
		} {
			add(name)
		}
	case *object.Tuple:
		for _, name := range []string{
			constants.TUPLE_COUNT_METHOD_NAME,
			constants.TUPLE_INDEX_METHOD_NAME,
			constants.DunderLen,
			constants.DunderAdd,
			constants.DunderMul,
			constants.DunderRMul,
			constants.DunderContains,
		} {
			add(name)
		}
	case *object.Set:
		for _, name := range []string{
			constants.SET_ADD_METHOD_NAME,
			constants.SET_REMOVE_METHOD_NAME,
			constants.SET_DISCARD_METHOD_NAME,
			constants.SET_POP_METHOD_NAME,
			constants.SET_CLEAR_METHOD_NAME,
			constants.SET_UNION_METHOD_NAME,
			constants.SET_INTERSECTION_METHOD_NAME,
			constants.SET_DIFFERENCE_METHOD_NAME,
			constants.SET_SYMMETRIC_DIFFERENCE_METHOD_NAME,
			constants.SET_ISSUBSET_METHOD_NAME,
			constants.SET_ISSUPERSET_METHOD_NAME,
			constants.DunderLen,
			constants.DunderContains,
		} {
			add(name)
		}
	case *object.Bytes:
		for _, name := range []string{
			constants.DunderContains,
			constants.OBJECT_BYTES_DECODE_METHOD_NAME,
			constants.OBJECT_BYTES_JOIN_METHOD_NAME,
			constants.DunderMul,
			constants.DunderRMul,
		} {
			add(name)
		}
	}

	names := make([]string, 0, len(seen))
	for name := range seen {
		names = append(names, name)
	}
	sort.Strings(names)
	return names
}

func namesToObject(names []string) object.Object {
	elements := make([]object.Object, 0, len(names))
	for _, name := range names {
		elements = append(elements, &object.String{Value: name})
	}
	return &object.List{Elements: elements}
}

func environmentNames(env *object.Environment) []string {
	names := make([]string, 0)
	if env == nil {
		return names
	}
	for name := range env.Items() {
		names = append(names, name)
	}
	sort.Strings(names)
	return names
}

func pyDirFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) > 1 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectDirArgCountError, len(args))
	}
	if len(args) == 0 {
		return namesToObject(environmentNames(ctx.GetCurrentEnvironment()))
	}
	return namesToObject(objectNames(args[0]))
}

func pyVarsFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) > 1 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectVarsArgCountError, len(args))
	}
	if len(args) == 0 {
		env := ctx.GetCurrentEnvironment()
		if env == nil {
			return object.NewDict(map[string]object.Object{})
		}
		return object.NewDict(env.Items())
	}
	switch value := args[0].(type) {
	case *object.Instance:
		if value.Env == nil {
			return object.NewDict(map[string]object.Object{})
		}
		return object.NewDict(value.Env.Items())
	case *object.Class:
		if value.ClassVariables == nil {
			return object.NewDict(map[string]object.Object{})
		}
		return object.NewDict(value.ClassVariables.Items())
	case *object.Module:
		if value.Env == nil {
			return object.NewDict(map[string]object.Object{})
		}
		return object.NewDict(value.Env.Items())
	default:
		return object.NewError(constants.TypeError, constants.BuiltinsObjectVarsMissingDictError)
	}
}

func pyGlobalsFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	env := ctx.GetGlobalEnvironment()
	if env == nil {
		return object.NewDict(map[string]object.Object{})
	}
	return object.NewDict(env.Items())
}

func pyLocalsFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	env := ctx.GetCurrentEnvironment()
	if env == nil {
		return object.NewDict(map[string]object.Object{})
	}
	return object.NewDict(env.Items())
}

// This implementation is HIGHLY dependent on how the interpreter/VM can provide
func pySuperFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	numArgs := len(args)

	var startClassArg *object.Class
	var selfInstanceArg object.Object

	if numArgs == 0 {
		// --- ZERO-ARGUMENT SUPER() LOGIC ---
		selfInstanceArg = ctx.GetSuperSelf()
		startClassArg = ctx.GetSuperClass()

		if selfInstanceArg == nil || startClassArg == nil {
			return object.NewError(constants.RuntimeError, constants.BuiltinsObjectSuperNoArgsNoContextError)
		}

	} else if numArgs == 2 {
		// --- TWO-ARGUMENT SUPER(TYPE, OBJ) LOGIC ---
		typeArg, okType := args[0].(*object.Class)
		if !okType {
			return object.NewError(constants.TypeError, constants.BuiltinsObjectSuperFirstArgTypeError)
		}
		startClassArg = typeArg
		selfInstanceArg = args[1] // This is the 'self' or 'cls' for the super call

	} else {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectSuperArgCountError, numArgs)
	}

	// --- VALIDATION AND SUPER OBJECT CREATION ---
	var targetTypeForMRO *object.Class
	if provider, isProvider := selfInstanceArg.(object.ClassProvider); isProvider {
		if provider.GetClass() == nil {
			return object.NewError(constants.RuntimeError, constants.BuiltinsObjectSuperInstanceHasNoClass)
		}
		targetTypeForMRO = provider.GetClass()
	} else if inst, isInst := selfInstanceArg.(*object.Instance); isInst {
		if inst.Class == nil {
			return object.NewError(constants.RuntimeError, constants.BuiltinsObjectSuperInstanceHasNoClass)
		}
		targetTypeForMRO = inst.Class
	} else if cls, isCls := selfInstanceArg.(*object.Class); isCls {
		targetTypeForMRO = cls
	} else {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectSuperSecondArgTypeError, selfInstanceArg.Type())
	}

	// Create and return the Super object which will be used for attribute lookup.
	return &object.Super{
		SelfInstance: selfInstanceArg,
		StartClass:   startClassArg,
		TargetType:   targetTypeForMRO,
	}
}

func pyStaticMethodFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 1 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectStaticMethodArgCountError, len(args))
	}
	// The argument must be a callable, typically a Swalang function.
	// For simplicity, we'll expect an object.Function for now.
	// Python's staticmethod can wrap other callables too.
	return &object.StaticMethod{Function: args[0]}
}

func pyClassMethodFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 1 {
		return object.NewError(constants.TypeError, constants.BuiltinsObjectClassMethodArgCountError, len(args))
	}
	return &object.ClassMethod{Function: args[0]}
}

// --- Registration ---
// Ensure function signatures match object.BuiltinFunction
func pyObjectFn(ctx object.ExecutionContext, args ...object.Object) object.Object {
	if len(args) != 0 {
		return object.NewError(constants.TypeError, constants.ErrWrongNumArgs, constants.BuiltinsObjectFuncName, 0, len(args))
	}
	return &object.Instance{Class: object.ObjectClass, Env: object.NewEnvironment()}
}

func init() {
	registerBuiltin(constants.BuiltinsObjectFuncName, &object.Builtin{Name: constants.BuiltinsObjectFuncName, Fn: pyObjectFn})
	registerBuiltin(constants.BuiltinsIsInstanceFuncName, &object.Builtin{Fn: pyIsInstanceFn})
	registerBuiltin(constants.BuiltinsIsSubclassFuncName, &object.Builtin{Fn: pyIsSubclassFn})
	registerBuiltin(constants.BuiltinsIdFuncName, &object.Builtin{Fn: pyIdFn})
	registerBuiltin(constants.BuiltinsHasAttrFuncName, &object.Builtin{Fn: pyHasAttrFn})
	registerBuiltin(constants.BuiltinsGetAttrFuncName, &object.Builtin{Fn: pyGetAttrFn})
	registerBuiltin(constants.BuiltinsSetAttrFuncName, &object.Builtin{Fn: pySetAttrFn})
	registerBuiltin(constants.BuiltinsDelAttrFuncName, &object.Builtin{Fn: pyDelAttrFn})
	registerBuiltin(constants.BuiltinsCallableFuncName, &object.Builtin{Fn: pyCallableFn})
	// registerBuiltin(constants.BuiltinsPropertyFuncName, &object.Builtin{Fn: pyPropertyFn})
	registerBuiltin(constants.BuiltinsPropertyFuncName, &object.Builtin{Name: constants.BuiltinsPropertyFuncName, Fn: pyPropertyFn})

	// Placeholders
	registerBuiltin(constants.BuiltinsDirFuncName, &object.Builtin{Fn: pyDirFn})
	registerBuiltin(constants.BuiltinsVarsFuncName, &object.Builtin{Fn: pyVarsFn})
	registerBuiltin(constants.BuiltinsGlobalsFuncName, &object.Builtin{Fn: pyGlobalsFn})
	registerBuiltin(constants.BuiltinsLocalsFuncName, &object.Builtin{Fn: pyLocalsFn})
	registerBuiltin(constants.BuiltinsSuperFuncName, &object.Builtin{Fn: pySuperFn, Name: constants.BuiltinsSuperFuncName})
	registerBuiltin(constants.BuiltinsStaticMethodFuncName, &object.Builtin{Fn: pyStaticMethodFn, Name: constants.BuiltinsStaticMethodFuncName})
	registerBuiltin(constants.BuiltinsClassMethodFuncName, &object.Builtin{Fn: pyClassMethodFn, Name: constants.BuiltinsClassMethodFuncName})
}
