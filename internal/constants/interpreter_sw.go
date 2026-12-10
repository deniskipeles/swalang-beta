//go:build sw

package constants

const (
	ContextGoExecuteCall                                 = "__ita__"
	ContextGoExecuteKosa la Aina                            = "Kosa la Aina"
	ContextGoExecuteReturnErrorValue1ObjectIsNotCallable = "'%s' object haiwezi kuitwa"
)

// interpreter/apply.go
const (
	InterpreterApplyFunctionKwargMultipleValuesError           = "%s() got multiple values for argument '%s'"
	InterpreterApplyFunctionUnexpectedKwargError               = "%s() got an unexpected keyword argument '%s'"
	InterpreterApplyFunctionMissingPositionalArgError          = "%s() missing 1 required positional argument: '%s'"
	InterpreterApplyFunctionTooManyPositionalArgsError         = "%s() takes %d positional arguments but %d were given"
	InterpreterApplyFunctionInitReturnNoneError                = "__anza__() should return None, not %s"
	InterpreterApplyFunctionTakesNoArgumentsError              = "%s() haichukui hoja yoyote"
	InterpreterApplyFunctionBoundGoMethodKosa la Aina             = "BoundGoMethod has incorrect instance type"
	InterpreterApplyFunctionUnsupportedNativeMethodType        = "Unsupported native method type"
	InterpreterApplyFunctionUnexpectedKwargInBuiltin           = "%s() got an unexpected keyword argument '%s'"
	InterpreterApplyFunctionObjectNotCallable                  = "'%s' object haiwezi kuitwa"
	InterpreterApplyFunctionOrClassStopIterInstanceEnvSetValue = "value"
	InterpreterApplyFunctionOrClassGeneratorReturn             = "generator return"

	FunctionLiteralFunctionPlaceholder = "<function>"
)

// interpreter/async_setup.go
const (
	InterpreterAsyncSetupSleepArgCountError     = "async_builtins.sleep() takes 1 argument (duration_seconds)"
	InterpreterAsyncSetupSleepDurationKosa la Aina = "async_builtins.sleep() duration lazima iwe nambari kamili"
	InterpreterAsyncSetupRuntimeNotInitialized  = "Swalang async runtime not initialized. Cannot use aio.sleep."
	InterpreterAsyncSetupModulePath             = "<builtin_async>"

	BuiltinsAsyncBuiltinsModule        = "async_builtins"
	BuiltinsAsyncBuiltinsSleepFuncName = "async_builtins.sleep"
	BuiltinsSleepFuncName              = "sleep"
)

// interpreter/eval_await.go
const (
	AwaitUsedButNoAsyncRuntimeIsAvailable = "await used, but no async runtime is available"
)

// interpreter/dynamic_loader.go
const (
	InterpreterDynamicLoaderLoadModulePathArgCountError = "load_module_from_path() takes exactly 1 argument (path), got %d"
	InterpreterDynamicLoaderLoadModulePathArgKosa la Aina  = "load_module_from_path() argument must be a string, not %s"
	InterpreterDynamicLoaderRelativePathError           = "Kosa la Uingizaji: cannot resolve relative path '%s'; current script directory not set"
	InterpreterDynamicLoaderAbsPathError                = "Kosa la Uingizaji: could not determine absolute path for '%s': %v"
	InterpreterDynamicLoaderDynamicModule               = "__dynamic_module__"
	InterpreterDynamicLoaderCircularImportPlaceholder   = "Kosa la Uingizaji: circular import detected for module at path '%s' (placeholder found)"
	InterpreterDynamicLoaderCircularImportBeingImported = "Kosa la Uingizaji: circular import - module '%s' (%s) is already being imported (placeholder found)"
	InterpreterDynamicLoaderFailedToReadFile            = "Kosa la Uingizaji: failed to read module '%s' from '%s': %v"
	InterpreterDynamicLoaderKosa la SintaksiaInModule         = "Kosa la Sintaksia in module '%s' (%s):\n"
	InterpreterDynamicLoaderKosa la SintaksiaFormat           = "\t%s\n"
	InterpreterDynamicLoaderErrorExecutingModule        = "Error during execution of module '%s' (%s): %s"

	ErrorDuringExecutionModule = "Error during execution of module '%s'"
)

// interpreter/eval_expressions.go
const (
	EvalExpressionsNameNotDefined                     = "name '%s' halijafafanuliwa"
	EvalExpressionsPropagatedFromIsTruthy             = " (propagated from IsTruthy): %v"
	EvalExpressionsBadOperandTypeUnaryMinus           = "aina mbaya ya kisababishi kwa unary -: '%s'"
	EvalExpressionsBadOperandTypeUnaryPlus            = "aina mbaya ya kisababishi kwa unary +: '%s'"
	EvalExpressionsUnknownPrefixOperator              = "unknown prefix operator: %s"
	EvalExpressionsStrAttrNotCallable                 = "'%s' attribute of type %s haiwezi kuitwa"
	EvalExpressionsStrReturnedNonBool                 = "__ina__ returned non-bool (type %s)"
	EvalExpressionsInStringRequiresString             = "'in <string>' requires string as left operand, not %s"
	EvalExpressionsArgNotIterable                     = "argument of type '%s' is haiwezi kurudiwa for 'in' operator (or __ina__ not defined)"
	EvalExpressionsListIndexMustBeInteger             = "list indices lazima viwe nambari kamili, not %s"
	EvalExpressionsTupleIndexMustBeInteger            = "tuple indices lazima viwe nambari kamili, not %s"
	EvalExpressionsBytesIndexMustBeInteger            = "bytes indices lazima viwe nambari kamili, not %s"
	EvalExpressionsStringIndexMustBeInteger           = "string indices lazima viwe nambari kamili, not %s"
	EvalExpressionsStringIndexOutOfRange              = "string index nje ya mpaka"
	EvalExpressionsObjectNotSubscriptable             = "'%s' object is haiwezi kuwekewa alama za mabano"
	EvalExpressionsListIndexOutOfRange                = "list index nje ya mpaka"
	EvalExpressionsTupleIndexOutOfRange               = "tuple index nje ya mpaka"
	EvalExpressionsBytesIndexOutOfRange               = "bytes index nje ya mpaka"
	EvalExpressionsFailedToHashKey                    = "failed to hash key: %v"
	EvalExpressionsKosa la Ufunguo                           = "Kosa la Ufunguo: %s"
	EvalExpressionsListAssignmentIndexOutOfRange      = "list assignment index nje ya mpaka"
	EvalExpressionsTupleDoesNotSupportItemAssignment  = "'tuple' object does not support item assignment"
	EvalExpressionsBytesDoesNotSupportItemAssignment  = "'bytes' object does not support item assignment"
	EvalExpressionsStrDoesNotSupportItemAssignment    = "'str' object does not support item assignment"
	EvalExpressionsObjectDoesNotSupportItemAssignment = "'%s' object does not support item assignment"
	EvalExpressionsComprehensionIfConditionError      = "error in comprehension 'if' condition: %v"
	EvalExpressionsSetHashFailed                      = "failed to hash element for set: %v"
	EvalExpressionsZeroCannotBeRaisedNegativePower    = "0 cannot be raised to a negative power"
	EvalExpressionsIntegerPowerResultTooLarge         = "integer power result too large for int64"
	EvalExpressionsDivisionByZero                     = "mgawanyiko kwa sifuri"
	EvalExpressionsIntegerModuloByZero                = "integer modulo by zero"
	EvalExpressionsFloatModuloRequiresMath            = "object.Float modulo requires math import"
	EvalExpressionsStringUnsupportedOperandType       = "Kosa la Aina: aina ya kisababishi isiyoungwa mkono kwa %s: 'str' and 'str'"
	EvalExpressionsKosa la SintaksiaKeywordArgumentRepeated = "keyword argument '%s' repeated"
	EvalExpressionsKosa la AinaArgumentAfterStarStar     = "argument after ** must be a mapping, not %s"
	EvalExpressionsKosa la AinaKeywordsMustBeStrings     = "keywords must be strings (in **%s mapping)"
	EvalExpressionsKosa la AinaMultipleValuesKwarg       = "%s() got multiple values for keyword argument '%s'"
	EvalExpressionsPositionalArgFollowsKeywordArg     = "positional argument follows keyword argument"
	EvalExpressionsKosa la AinaUnsupportedOperandType    = "aina ya kisababishi isiyoungwa mkono kwa %s: '%s' and '%s'"
	EvalExpressionsKosa la AinaCannotSetAttribute        = "'%s' object cannot set attribute '%s'"
	EvalExpressionsKosa la SintaksiaCannotAssignTo          = "cannot assign to %s"
	EvalExpressionsObjectNotAwaitable                 = "object %s is not awaitable"
	EvalExpressionsAsyncResultNilGoResult             = "Swalang AsyncResultWrapper contains a nil GoAsyncResult"
	EvalExpressionsAwaitGoError                       = "(from await): %v"
	EvalExpressionsAwaitUnexpectedGoType              = "(await): Go async operation returned unexpected non-Swalang type %T"
	EvalExpressionsFloatDivisionByZero                = "mgawanyiko kwa sifuri"
	EvalExpressionsUnhashableType                     = "aina isiyoweza kuhesabiwa (unhashable): '%s'"
	EvalExpressionsFailedToHashElementForSet          = "failed to hash element for set: %v"
	EvalExpressionsBadOperandTypeForUnary_TILDE       = "aina mbaya ya kisababishi kwa unary ~: '%s'"
)

// interpreter/eval_slices.go
const (
	InterpreterEvalSlicesObjectNotSliceable        = "'%s' object is not sliceable"
	InterpreterEvalSlicesIndexKosa la Aina            = "slice indices lazima viwe nambari kamili or None, not %s"
	InterpreterEvalSlicesStepCannotBeZeroError     = "slice step cannot be zero"
	InterpreterEvalSliceIndicesMustBeIntegersError = "slice indices lazima viwe nambari kamili"
)

// interpreter/eval_statements.go
const (
	InterpreterEvalStatementsBreakOutsideLoop                               = "'%s' outside loop"
	InterpreterEvalStatementsIsTruthyPropagatedError                        = " (propagated from IsTruthy): %v"
	InterpreterEvalStatementsUnpackTooManyValues                            = "too many values to unpack (expected %d)"
	InterpreterEvalStatementsUnpackingError                                 = "unpacking error: expected %d values, got %d"
	InterpreterEvalStatementsNoLoopVariableSpecified                        = "no loop variable specified"
	InterpreterEvalStatementsSuperclassNotDefined                           = "superclass '%s' not defined for class '%s'"
	InterpreterEvalStatementsSuperclassNotAClass                            = "superclass '%s' for class '%s' is not a class (got %s)"
	InterpreterEvalStatementsObjectClassNotInitialized                      = "Swalang's root 'object' class not initialized."
	InterpreterEvalStatementsWithEnterKosa la Sifa                        = "'%s' object has no attribute '__ingia__'"
	InterpreterEvalStatementsWithEnterNotCallable                           = "'%s' object's __ingia__ haiwezi kuitwa"
	InterpreterEvalStatementsWithExitKosa la Sifa                         = "'%s' object has no attribute '__toka__'"
	InterpreterEvalStatementsWithExitNotCallable                            = "'%s' object's __toka__ haiwezi kuitwa"
	InterpreterEvalStatementsTruthinessOfExitError                          = "(evaluating truthiness of __toka__ result): %v"
	InterpreterEvalStatementsBareRaiseNotImplemented                        = "bare 'raise' is not yet implemented (and only valid inside an except block)"
	InterpreterEvalStatementsExceptionsMustDerive                           = "exceptions must derive from BaseException"
	InterpreterEvalStatementsExpectedIndentedBlock                          = "expected indented block after 'try:'"
	InterpreterEvalStatementsExpectedExceptOrFinally                        = "expected 'except' or 'finally' block after 'try' body"
	STRINGFORMATER_ObjectDoesNotSupportItemDeletion                         = "'%s' object does not support item deletion"
	InvalidDeletionTarget                                                   = "invalid deletion target"
	PropagatedFromIsTruthyInAssert_VERBFORMATER                             = "(propagated from IsTruthy in assert): %v"
	StrBuiltinName                                                          = "maneno"
	UnsupportedOperandTypesFor_STRINGFORMATER_STRINGFORMATER_STRINGFORMATER = "aina ya kisababishi isiyoungwa mkono kwa %s: '%s' and '%s'"
	NotEnoughValuesToUnpackExpected_NUMBERFORMATER_Got_NUMBERFORMATER       = "not enough values to unpack (expected %d, got %d)"
	TooManyValuesToUnpackExpected_NUMBERFORMATER                            = "too many values to unpack (expected %d)"
	STRINGFORMATER_ObectDoesNotSupportItemAssignment                        = "'%s' object does not support item assignment"
	STRINGFORMATER_ObectHasNoAttribute_STRINGFORMATER_OrCannotBeAssignedTo  = "'%s' object has no attribute '%s' or cannot be assigned to"
	CannotAssignTo_STRINGFORMATER                                           = "cannot assign to %s"
	InterpreterEvalRaiseStatementKosa la Wakati wa UendeshajiNoActiveExceptionToReraise     = "Kosa la Wakati wa Uendeshaji: No active exception to reraise"
)

// interpreter/interpreter.go
const (
	InterpreterEvalParamDefaultError                                          = "Error evaluating default for parameter '%s': %s"
	InterpreterEvalObjectNotAwaitable                                         = "object %s is not awaitable"
	InterpreterEvalAsyncResultNilGoError                                      = "Swalang AsyncResultWrapper contains a nil GoAsyncResult"
	InterpreterEvalAwaitFromAwaitError                                        = "(from await): %v"
	InterpreterEvalAwaitGoReturnError                                         = "(await): Go async operation returned unexpected non-Swalang type %T"
	InterpreterEvalKosa la SintaksiaNode                                            = "evaluation not implemented for AST node type %T"
	ErrorEvaluatingDefaultForParameter_STRINGFORMATER_InLambda_STRINGFORMATER = "Error evaluating default for parameter '%s' in lambda: %s"
)

// interpreter/modules.go
const (
	InterpreterModulesWarnAbsolutePath                                                           = "Warning: could not get absolute path for %s: %v\n"
	InterpreterModulesComplexKosa la Uingizaji                                                         = "complex module paths in 'from' import not yet supported (e.g., 'from a.b import c')"
	InterpreterModulesLoadedNotModuleError                                                       = "InternalError: loaded module '%s' is not a Module object (type %s)"
	InterpreterModulesImportKosa la Jina                                                            = "Kosa la Uingizaji: cannot import name '%s' from module '%s'"
	InterpreterModulesCannotDetermineCWD                                                         = "cannot determine current directory to resolve module '%s'"
	InterpreterModulesNoModuleFoundPathResolution                                                = "hakuna moduli yenye jina '%s' (path resolution failed: %s)"
	InterpreterModulesCircularImportDetected                                                     = "Circular import detected for module '%s' at %s"
	InterpreterModulesCircularImportBeingImported                                                = "circular import - module '%s' (%s) is already being imported"
	InterpreterModulesNoModuleFoundFileNotFound                                                  = "hakuna moduli yenye jina '%s' (file not found: %s)"
	InterpreterModulesCouldNotReadModule                                                         = "Could not read module '%s' from '%s': %v"
	InterpreterModulesKosa la SintaksiaImportedModule                                                  = "Kosa la Sintaksia in imported module '%s' (%s):\n"
	InterpreterModulesKosa la SintaksiaFormat                                                          = "\t%s\n"
	InterpreterModulesErrorImportModuleFull                                                      = "Error during import of module '%s' (%s): %s"
	InterpreterModulesErrorImportModuleLine                                                      = "Error during import of module '%s' (File \"%s\", line %d): %s"
	WarningFoundPluginFor_STRINGFORMATER_At_STRINGFORMATER_ButFailedToLoad_VERBFORMATER_NEXTLINE = "Warning: Found plugin for '%s' at '%s' but failed to load: %v\n"
	NoModuleNamed_STRINGFORMATER                                                                 = "hakuna moduli yenye jina '%s'"
	CouldNotDetermineAbsolutePathForModule_STRINGFORMATER                                        = "Could not determine absolute path for module '%s'"

	Init_DOT_Py                   = "__init__.py"
	DOT_Py                        = ".py"
	PluginPathEnvironmentVariable = "SWALANG_PLUGIN_PATH"
	PluginsDirectory              = "plugins"
	DOT_OurLanguageDirectory      = ".swalang"

	USR_SLASH_LOCAL_SLASH_LIB_SLASH_OurLanguageDirectory_SLASH_PLUGINS = "/usr/local/lib/swalang/plugins"
	ModulesDirectoryForThirdPartyPackagesInstalled                     = "modules"
	LibDirectoryForProjectSpecificModules                              = "lib"
)

// Standard Library Path (from interpreter/stdlib_path.go)
const (
	SWALANG_STDLIB_PATH_ENV       = "SWALANG_STDLIB_PATH"
	STDLIB_DIR_NAME               = "stdlib"
	STDLIB_LIB_FALLBACK_PATH      = "lib/stdlib"
	STDLIB_INTERNAL_FALLBACK_PATH = "internal/stdlib"
)

// internal/interpreter/run_module.go
const (
	InterpreterRunModuleResolvePathError = "swalang: could not resolve module path %s: %v\n"
	InterpreterRunModuleReadError        = "swalang: could not read module %s: %v\n"
	InterpreterRunModuleSlashBackslash   = "/\\"
	GoModFileName                        = "go.mod"
	PluginFileExtension                  = ".so"
)
