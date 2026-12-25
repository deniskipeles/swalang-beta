//go:build sw

package constants

const (
	ContextGoExecuteCall                                 = "__ita__"
	ContextGoExecuteTypeError                            = "Kosa la Aina"
	ContextGoExecuteReturnErrorValue1ObjectIsNotCallable = "kitu cha '%s' hakiwezi kuitwa"
)

// interpreter/apply.go
const (
	InterpreterApplyFunctionKwargMultipleValuesError           = "%s() imepokea thamani nyingi kwa hoja '%s'"
	InterpreterApplyFunctionUnexpectedKwargError               = "%s() imepokea hoja ya nenomsingi isiyotarajiwa '%s'"
	InterpreterApplyFunctionMissingPositionalArgError          = "%s() inakosa hoja 1 ya nafasi inayohitajika: '%s'"
	InterpreterApplyFunctionTooManyPositionalArgsError         = "%s() inachukua hoja %d za nafasi lakini %d zimetolewa"
	InterpreterApplyFunctionInitReturnNoneError                = "__anza__() inapaswa kurudisha Tupu, si %s"
	InterpreterApplyFunctionTakesNoArgumentsError              = "%s() haichukui hoja yoyote"
	InterpreterApplyFunctionBoundGoMethodTypeError             = "BoundGoMethod ina aina isiyo sahihi ya sampuli"
	InterpreterApplyFunctionUnsupportedNativeMethodType        = "Aina ya mbinu ya asili isiyoungwa mkono"
	InterpreterApplyFunctionUnexpectedKwargInBuiltin           = "%s() imepokea hoja ya nenomsingi isiyotarajiwa '%s'"
	InterpreterApplyFunctionObjectNotCallable                  = "kitu cha '%s' hakiwezi kuitwa"
	InterpreterApplyFunctionOrClassStopIterInstanceEnvSetValue = "value"
	InterpreterApplyFunctionOrClassGeneratorReturn             = "kurudi kwa jenereta"

	FunctionLiteralFunctionPlaceholder = "<kazi>"
)

// interpreter/async_setup.go
const (
	InterpreterAsyncSetupSleepArgCountError     = "async_builtins.sleep() inachukua hoja 1 (sekunde_za_muda)"
	InterpreterAsyncSetupSleepDurationTypeError = "muda wa async_builtins.sleep() lazima uwe nambari kamili"
	InterpreterAsyncSetupRuntimeNotInitialized  = "Mazingira ya sambamba ya Swalang hayajaanzishwa. Haiwezi kutumia aio.sleep."
	InterpreterAsyncSetupModulePath             = "<builtin_async>"

	BuiltinsAsyncBuiltinsModule        = "async_builtins"
	BuiltinsAsyncBuiltinsSleepFuncName = "async_builtins.sleep"
	BuiltinsSleepFuncName              = "sleep"
)

// interpreter/eval_await.go
const (
	AwaitUsedButNoAsyncRuntimeIsAvailable = "subiri imetumika, lakini hakuna mazingira ya sambamba yanayopatikana"
)

// interpreter/dynamic_loader.go
const (
	InterpreterDynamicLoaderLoadModulePathArgCountError = "load_module_from_path() inachukua hoja 1 kamili (njia), zimetolewa %d"
	InterpreterDynamicLoaderLoadModulePathArgTypeError  = "hoja ya load_module_from_path() lazima iwe maneno, si %s"
	InterpreterDynamicLoaderRelativePathError           = "Kosa la Uingizaji: haiwezi kutatua njia ya karibu '%s'; saraka ya hati ya sasa haijawekwa"
	InterpreterDynamicLoaderAbsPathError                = "Kosa la Uingizaji: haikuweza kubaini njia kamili ya '%s': %v"
	InterpreterDynamicLoaderDynamicModule               = "__dynamic_module__"
	InterpreterDynamicLoaderCircularImportPlaceholder   = "Kosa la Uingizaji: uingizaji wa mzunguko umegunduliwa kwa moduli katika njia '%s' (kishika nafasi kimepatikana)"
	InterpreterDynamicLoaderCircularImportBeingImported = "Kosa la Uingizaji: uingizaji wa mzunguko - moduli '%s' (%s) tayari inaingizwa (kishika nafasi kimepatikana)"
	InterpreterDynamicLoaderFailedToReadFile            = "Kosa la Uingizaji: imeshindwa kusoma moduli '%s' kutoka '%s': %v"
	InterpreterDynamicLoaderSyntaxErrorInModule         = "Kosa la Sintaksia katika moduli '%s' (%s):\n"
	InterpreterDynamicLoaderSyntaxErrorFormat           = "\t%s\n"
	InterpreterDynamicLoaderErrorExecutingModule        = "Kosa wakati wa utekelezaji wa moduli '%s' (%s): %s"

	ErrorDuringExecutionModule = "Kosa wakati wa utekelezaji wa moduli '%s'"
)

// interpreter/eval_expressions.go
const (
	EvalExpressionsNameNotDefined                     = "jina '%s' halijafafanuliwa"
	EvalExpressionsPropagatedFromIsTruthy             = " (imeenezwa kutoka IsTruthy): %v"
	EvalExpressionsBadOperandTypeUnaryMinus           = "aina mbaya ya kisababishi kwa alama ya kinyume -: '%s'"
	EvalExpressionsBadOperandTypeUnaryPlus            = "aina mbaya ya kisababishi kwa alama ya chanya +: '%s'"
	EvalExpressionsUnknownPrefixOperator              = "kiendeshaji kiambishi awali kisichojulikana: %s"
	EvalExpressionsStrAttrNotCallable                 = "sifa '%s' ya aina %s haiwezi kuitwa"
	EvalExpressionsStrReturnedNonBool                 = "__ina__ ilirudisha kisicho ukweli (aina %s)"
	EvalExpressionsInStringRequiresString             = "'katika <maneno>' inahitaji maneno kama kisababishi cha kushoto, si %s"
	EvalExpressionsArgNotIterable                     = "hoja ya aina '%s' haiwezi kurudiwa kwa kiendeshaji 'katika' (au __ina__ haijafafanuliwa)"
	EvalExpressionsListIndexMustBeInteger             = "viashiria vya orodha lazima viwe nambari kamili, si %s"
	EvalExpressionsTupleIndexMustBeInteger            = "viashiria vya safu lazima viwe nambari kamili, si %s"
	EvalExpressionsBytesIndexMustBeInteger            = "viashiria vya baiti lazima viwe nambari kamili, si %s"
	EvalExpressionsStringIndexMustBeInteger           = "viashiria vya maneno lazima viwe nambari kamili, si %s"
	EvalExpressionsStringIndexOutOfRange              = "kiashiria cha maneno kiko nje ya mpaka"
	EvalExpressionsObjectNotSubscriptable             = "kitu cha '%s' hakiwezi kuwekewa alama za mabano"
	EvalExpressionsListIndexOutOfRange                = "kiashiria cha orodha kiko nje ya mpaka"
	EvalExpressionsTupleIndexOutOfRange               = "kiashiria cha safu kiko nje ya mpaka"
	EvalExpressionsBytesIndexOutOfRange               = "kiashiria cha baiti kiko nje ya mpaka"
	EvalExpressionsFailedToHashKey                    = "imeshindwa kuhesabu heshi ya ufunguo: %v"
	EvalExpressionsKeyError                           = "Kosa la Ufunguo: %s"
	EvalExpressionsListAssignmentIndexOutOfRange      = "kiashiria cha ugawaji wa orodha kiko nje ya mpaka"
	EvalExpressionsTupleDoesNotSupportItemAssignment  = "kitu cha 'safu' hakiungi mkono ugawaji wa vipengele"
	EvalExpressionsBytesDoesNotSupportItemAssignment  = "kitu cha 'baiti' hakiungi mkono ugawaji wa vipengele"
	EvalExpressionsStrDoesNotSupportItemAssignment    = "kitu cha 'maneno' hakiungi mkono ugawaji wa vipengele"
	EvalExpressionsObjectDoesNotSupportItemAssignment = "kitu cha '%s' hakiungi mkono ugawaji wa vipengele"
	EvalExpressionsComprehensionIfConditionError      = "kosa katika sharti la 'ikiwa' la ufahamu: %v"
	EvalExpressionsSetHashFailed                      = "imeshindwa kuhesabu heshi ya kipengele kwa seti: %v"
	EvalExpressionsZeroCannotBeRaisedNegativePower    = "0 haiwezi kuinuliwa kwa kipeo hasi"
	EvalExpressionsIntegerPowerResultTooLarge         = "matokeo ya kipeo cha nambari kamili ni makubwa mno kwa int64"
	EvalExpressionsDivisionByZero                     = "mgawanyiko kwa sifuri"
	EvalExpressionsIntegerModuloByZero                = "baki la nambari kamili kwa sifuri"
	EvalExpressionsFloatModuloRequiresMath            = "baki la object.Float linahitaji uingizaji wa math"
	EvalExpressionsStringUnsupportedOperandType       = "Kosa la Aina: aina ya kisababishi isiyoungwa mkono kwa %s: 'maneno' na 'maneno'"
	EvalExpressionsSyntaxErrorKeywordArgumentRepeated = "hoja ya nenomsingi '%s' imerudiwa"
	EvalExpressionsTypeErrorArgumentAfterStarStar     = "hoja baada ya ** lazima iwe ramani, si %s"
	EvalExpressionsTypeErrorKeywordsMustBeStrings     = "manenomsingi lazima yawe maneno (katika ramani ya **%s)"
	EvalExpressionsTypeErrorMultipleValuesKwarg       = "%s() imepokea thamani nyingi kwa hoja ya nenomsingi '%s'"
	EvalExpressionsPositionalArgFollowsKeywordArg     = "hoja ya nafasi inafuata hoja ya nenomsingi"
	EvalExpressionsTypeErrorUnsupportedOperandType    = "aina za visababishi zisizoungwa mkono kwa %s: '%s' na '%s'"
	EvalExpressionsTypeErrorCannotSetAttribute        = "kitu cha '%s' hakiwezi kuweka sifa '%s'"
	EvalExpressionsSyntaxErrorCannotAssignTo          = "haiwezi kugawia %s"
	EvalExpressionsObjectNotAwaitable                 = "kitu %s hakiwezi kusubiriwa"
	EvalExpressionsAsyncResultNilGoResult             = "AsyncResultWrapper ya Swalang ina GoAsyncResult iliyo nil"
	EvalExpressionsAwaitGoError                       = "(kutoka subiri): %v"
	EvalExpressionsAwaitUnexpectedGoType              = "(subiri): operesheni ya sambamba ya Go ilirudisha aina isiyo ya Swalang isiyotarajiwa %T"
	EvalExpressionsFloatDivisionByZero                = "mgawanyiko kwa sifuri"
	EvalExpressionsUnhashableType                     = "aina isiyoweza kuhesabiwa (unhashable): '%s'"
	EvalExpressionsFailedToHashElementForSet          = "imeshindwa kuhesabu heshi ya kipengele kwa seti: %v"
	EvalExpressionsBadOperandTypeForUnary_TILDE       = "aina mbaya ya kisababishi kwa ~: '%s'"
)

// interpreter/eval_slices.go
const (
	InterpreterEvalSlicesObjectNotSliceable        = "kitu cha '%s' hakiwezi kukatwa vipande"
	InterpreterEvalSlicesIndexTypeError            = "viashiria vya kipande lazima viwe nambari kamili au Tupu, si %s"
	InterpreterEvalSlicesStepCannotBeZeroError     = "hatua ya kipande haiwezi kuwa sifuri"
	InterpreterEvalSliceIndicesMustBeIntegersError = "viashiria vya kipande lazima viwe nambari kamili"
)

// interpreter/eval_statements.go
const (
	InterpreterEvalStatementsBreakOutsideLoop                               = "'%s' nje ya mzunguko"
	InterpreterEvalStatementsIsTruthyPropagatedError                        = " (imeenezwa kutoka IsTruthy): %v"
	InterpreterEvalStatementsUnpackTooManyValues                            = "thamani nyingi mno za kufungua (zilitarajiwa %d)"
	InterpreterEvalStatementsUnpackingError                                 = "kosa la kufungua: zilitarajiwa thamani %d, zimepatikana %d"
	InterpreterEvalStatementsNoLoopVariableSpecified                        = "hakuna kigezo cha mzunguko kilichobainishwa"
	InterpreterEvalStatementsSuperclassNotDefined                           = "darasa kuu '%s' halijafafanuliwa kwa darasa '%s'"
	InterpreterEvalStatementsSuperclassNotAClass                            = "darasa kuu '%s' kwa darasa '%s' si darasa (imepatikana %s)"
	InterpreterEvalStatementsObjectClassNotInitialized                      = "Darasa la msingi 'kitu' la Swalang halijaanzishwa."
	InterpreterEvalStatementsWithEnterAttributeError                        = "kitu cha '%s' hakina sifa '__ingia__'"
	InterpreterEvalStatementsWithEnterNotCallable                           = "__ingia__ ya kitu '%s' haiwezi kuitwa"
	InterpreterEvalStatementsWithExitAttributeError                         = "kitu cha '%s' hakina sifa '__toka__'"
	InterpreterEvalStatementsWithExitNotCallable                            = "__toka__ ya kitu '%s' haiwezi kuitwa"
	InterpreterEvalStatementsTruthinessOfExitError                          = "(kutathmini ukweli wa matokeo ya __toka__): %v"
	InterpreterEvalStatementsBareRaiseNotImplemented                        = "'ibua' tupu bado haijatekelezwa (na ni halali tu ndani ya kitalu cha isipokuwa)"
	InterpreterEvalStatementsExceptionsMustDerive                           = "hitilafu lazima zitokane na BaseException"
	InterpreterEvalStatementsExpectedIndentedBlock                          = "kitalu kilichojongezwa kilihitajika baada ya 'jaribu:'"
	InterpreterEvalStatementsExpectedExceptOrFinally                        = "kitalu cha 'isipokuwa' au 'mwishowe' kilihitajika baada ya mwili wa 'jaribu'"
	STRINGFORMATER_ObjectDoesNotSupportItemDeletion                         = "kitu cha '%s' hakiungi mkono ufutaji wa vipengele"
	InvalidDeletionTarget                                                   = "lengo la ufutaji batili"
	PropagatedFromIsTruthyInAssert_VERBFORMATER                             = "(imeenezwa kutoka IsTruthy katika hakikisha): %v"
	StrBuiltinName                                                          = "maneno"
	UnsupportedOperandTypesFor_STRINGFORMATER_STRINGFORMATER_STRINGFORMATER = "aina za visababishi zisizoungwa mkono kwa %s: '%s' na '%s'"
	NotEnoughValuesToUnpackExpected_NUMBERFORMATER_Got_NUMBERFORMATER       = "hakuna thamani za kutosha kufungua (zilitarajiwa %d, zimepatikana %d)"
	TooManyValuesToUnpackExpected_NUMBERFORMATER                            = "thamani nyingi mno za kufungua (zilitarajiwa %d)"
	STRINGFORMATER_ObectDoesNotSupportItemAssignment                        = "kitu cha '%s' hakiungi mkono ugawaji wa vipengele"
	STRINGFORMATER_ObectHasNoAttribute_STRINGFORMATER_OrCannotBeAssignedTo  = "kitu cha '%s' hakina sifa '%s' au hakiwezi kugawiwa"
	CannotAssignTo_STRINGFORMATER                                           = "haiwezi kugawia %s"
	InterpreterEvalRaiseStatementRuntimeErrorNoActiveExceptionToReraise     = "Kosa la Wakati wa Uendeshaji: Hakuna hitilafu hai ya kuibua tena"
)

// interpreter/interpreter.go
const (
	InterpreterEvalParamDefaultError                                          = "Kosa kutathmini thamani chaguomsingi ya kigezo '%s': %s"
	InterpreterEvalObjectNotAwaitable                                         = "kitu %s hakiwezi kusubiriwa"
	InterpreterEvalAsyncResultNilGoError                                      = "AsyncResultWrapper ya Swalang ina GoAsyncResult iliyo nil"
	InterpreterEvalAwaitFromAwaitError                                        = "(kutoka subiri): %v"
	InterpreterEvalAwaitGoReturnError                                         = "(subiri): operesheni ya sambamba ya Go ilirudisha aina isiyo ya Swalang isiyotarajiwa %T"
	InterpreterEvalSyntaxErrorNode                                            = "tathmini haijatekelezwa kwa aina ya nodi ya AST %T"
	ErrorEvaluatingDefaultForParameter_STRINGFORMATER_InLambda_STRINGFORMATER = "Kosa kutathmini thamani chaguomsingi ya kigezo '%s' katika lambda: %s"
)

// interpreter/modules.go
const (
	InterpreterModulesWarnAbsolutePath                                                           = "Onyo: haikuweza kupata njia kamili ya %s: %v\n"
	InterpreterModulesComplexImportError                                                         = "njia changamano za moduli katika uingizaji wa 'kutoka' bado hazijaungwa mkono (mfano, 'kutoka a.b leta c')"
	InterpreterModulesLoadedNotModuleError                                                       = "InternalError: moduli iliyopakiwa '%s' si kitu cha Moduli (aina %s)"
	InterpreterModulesImportNameError                                                            = "Kosa la Uingizaji: haiwezi kuleta jina '%s' kutoka kwa moduli '%s'"
	InterpreterModulesCannotDetermineCWD                                                         = "haiwezi kubaini saraka ya sasa ili kutatua moduli '%s'"
	InterpreterModulesNoModuleFoundPathResolution                                                = "Hakuna moduli yenye jina '%s' (utatuzi wa njia umeshindwa: %s)"
	InterpreterModulesCircularImportDetected                                                     = "Uingizaji wa mzunguko umegunduliwa kwa moduli '%s' katika %s"
	InterpreterModulesCircularImportBeingImported                                                = "uingizaji wa mzunguko - moduli '%s' (%s) tayari inaingizwa"
	InterpreterModulesNoModuleFoundFileNotFound                                                  = "Hakuna moduli yenye jina '%s' (faili haikupatikana: %s)"
	InterpreterModulesCouldNotReadModule                                                         = "Haikuweza kusoma moduli '%s' kutoka '%s': %v"
	InterpreterModulesSyntaxErrorImportedModule                                                  = "Kosa la Sintaksia katika moduli iliyoletwa '%s' (%s):\n"
	InterpreterModulesSyntaxErrorFormat                                                          = "\t%s\n"
	InterpreterModulesErrorImportModuleFull                                                      = "Kosa wakati wa kuingiza moduli '%s' (%s): %s"
	InterpreterModulesErrorImportModuleLine                                                      = "Kosa wakati wa kuingiza moduli '%s' (Faili \"%s\", mstari %d): %s"
	WarningFoundPluginFor_STRINGFORMATER_At_STRINGFORMATER_ButFailedToLoad_VERBFORMATER_NEXTLINE = "Onyo: Imepata programu-jalizi ya '%s' katika '%s' lakini ikashindwa kupakia: %v\n"
	NoModuleNamed_STRINGFORMATER                                                                 = "Hakuna moduli yenye jina '%s'"
	CouldNotDetermineAbsolutePathForModule_STRINGFORMATER                                        = "Haikuweza kubaini njia kamili ya moduli '%s'"

	Init_DOT_Py                   = "__init__.sw"
	DOT_Py                        = ".sw"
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
	STDLIB_DIR_NAME               = "maktaba_sanifu"
	STDLIB_LIB_FALLBACK_PATH      = "lib/maktaba_sanifu"
	STDLIB_INTERNAL_FALLBACK_PATH = "internal/maktaba_sanifu"
)

// internal/interpreter/run_module.go
const (
	InterpreterRunModuleResolvePathError = "swalang: haikuweza kutatua njia ya moduli %s: %v\n"
	InterpreterRunModuleReadError        = "swalang: haikuweza kusoma moduli %s: %v\n"
	InterpreterRunModuleSlashBackslash   = "/\\"
	GoModFileName                        = "go.mod"
	PluginFileExtension                  = ".so"
)
