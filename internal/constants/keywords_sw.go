//go:build sw

package constants

// Common Keywords and Special Names
const (
	Self         = "nafsi"
	Internal     = "internal"
	Lambda       = "<lambda>"
	Method       = "<method>"
	NotKeyword   = "sio"
	AndKeyword   = "na"
	OrKeyword    = "au"
	IsKeyword    = "ni"
	IsNotKeyword = "ni sio"
	InKeyword    = "katika"
	NotInKeyword = "sio katika"
	NoneKeyword  = "Tupu"
	TrueKeyword  = "Kweli"
	FalseKeyword = "Uongo"
)

// keywords with spaces
const (
	IfKeywordWithSpace          = "if "
	ElseKeywordWithSpace        = "else "
	ElifKeywordWithSpace        = "elif "
	ElseKeywordWithColonNewline = "else:\n"
	ElifKeywordWithColonNewline = "elif:\n"
	ForKeywordWithSpace         = "for "
	WhileKeywordWithSpace       = "while "
	TryKeywordWithSpace         = "try "
	ExceptKeywordWithSpace      = "except "
	FinallyKeywordWithSpace     = "finally "
	WithKeywordWithSpace        = "with "
	YieldKeywordWithSpace       = "yield "
	RaiseKeywordWithSpace       = "raise "
	AssertKeywordWithSpace      = "assert "
	ImportKeywordWithSpace      = "import "
	FromKeywordWithSpace        = "from "
	AsKeywordWithSpace          = "as "
	PassKeywordWithSpace        = "pass "
	ContinueKeywordWithSpace    = "continue "
	BreakKeywordWithSpace       = "break "
	ReturnKeywordWithSpace      = "return "
	GlobalKeywordWithSpace      = "global "
	NonlocalKeywordWithSpace    = "nonlocal "
	DelKeywordWithSpace         = "del "
)

// Dunder (Magic) Method Names
const (
	DunderInit     = "__anza__"
	DunderStr      = "__maneno__"
	DunderRepr     = "__uwakilishi__"
	DunderCall     = "__ita__"
	DunderLen      = "__urefu__"
	DunderBool     = "__ukweli__"
	DunderContains = "__ina__"
	DunderIter     = "__rudia__"
	DunderNext     = "__ifuatazo__"
	DunderEnter    = "__ingia__"
	DunderExit     = "__toka__"
	DunderGetAttr  = "__pata_sifa__"
	DunderSetAttr  = "__weka_sifa__"
	DunderDelAttr  = "__futa_sifa__"
	DunderGetItem  = "__pata_kipengele__"
	DunderSetItem  = "__weka_kipengele__"
	DunderDelItem  = "__futa_kipengele__"
	DunderAwait    = "__subiri__"

	// math
	DunderAbs    = "__thamani_kamili__"
	DunderDivmod = "__mgao_baki__"
	DunderRound  = "__viringisha__"
	DunderSum    = "__jumla__"
	DunderMin    = "__kiwango_chini__"
	DunderMax    = "__kiwango_juu__"

	// Binary Ops
	DunderAdd        = "__jumlisha__"
	DunderSub        = "__toa__"
	DunderMul        = "__zidisha__"
	DunderTrueDiv    = "__gawa__"
	DunderMod        = "__baki__"
	DunderPow        = "__kipeo__"
	DunderOr         = "__au__"
	DunderAnd        = "__na__"
	DunderXor        = "__xor__"
	DunderIsInstance = "__ni_sampuli__" // Not used yet, but good to have

	// Reflected Binary Ops
	DunderRAdd     = "__rjumlisha__"
	DunderRSub     = "__rtoa__"
	DunderRMul     = "__rzidisha__"
	DunderRTrueDiv = "__rgawa__"
	DunderRMod     = "__rbaki__"
	DunderRPow     = "__rkipeo__"
	DunderROr      = "__rau__"
	DunderRAnd     = "__rna__"
	DunderRXor     = "__rxor__"

	// Comparison Ops
	DunderEq = "__sawa__"
	DunderNe = "__sio_sawa__"
	DunderLt = "__chini_ya__"
	DunderLe = "__chini_au_sawa__"
	DunderGt = "__juu_ya__"
	DunderGe = "__juu_au_sawa__"

	// Unary Ops
	DunderNeg = "__hasi__"
	DunderPos = "__chanya__"
)

const (
	DunderName        = "__jina__"
	DunderMain        = "__kuu__"
	DunderFile        = "__faili__"
	DunderNameEnglish = "__name__"
	DunderFileEnglish = "__file__"
	DunderMainEnglish = "__main__"
	DunderPackage     = "__package__"
	DunderDir         = "__orodha__"
	DunderFormat      = "__umbiza__"
	DunderDoc         = "__maelezo__"
	DunderHash        = "__heshi__"
)

// Dunder Method Mapping from Operators
var InfixOperatorToDunder = map[string]string{
	"+":  DunderAdd,
	"-":  DunderSub,
	"*":  DunderMul,
	"**": DunderPow,
	"/":  DunderTrueDiv,
	"%":  DunderMod,
	"==": DunderEq,
	"!=": DunderNe,
	"<":  DunderLt,
	"<=": DunderLe,
	">":  DunderGt,
	">=": DunderGe,
	"|":  DunderOr,
	"&":  DunderAnd,
	"^":  DunderXor,
}

var InfixOperatorToRDunder = map[string]string{
	"+":  DunderRAdd,
	"-":  DunderRSub,
	"*":  DunderRMul,
	"**": DunderRPow,
	"/":  DunderRTrueDiv,
	"%":  DunderRMod,
	"|":  DunderROr,
	"&":  DunderRAnd,
	"^":  DunderRXor,
}

var PrefixOperatorToDunder = map[string]string{
	"-":   DunderNeg,
	"+":   DunderPos,
	"not": DunderBool,
}

// Built-in Exception Names
const (
	BaseException         = "BaseException"
	Exception             = "Exception"
	Kosa la Sintaksia           = "Kosa la Sintaksia"
	Kosa la Aina             = "Kosa la Aina"
	InternalError         = "InternalError"
	InternalServerError   = "InternalServerError"
	AsyncHTTPHandlerError = "AsyncHTTPHandlerError"
	Kosa la Thamani            = "Kosa la Thamani"
	Kosa la Jina             = "Kosa la Jina"
	Kosa la Kiashiria            = "Kosa la Kiashiria"
	Kosa la Ufunguo              = "Kosa la Ufunguo"
	Kosa la Sifa        = "Kosa la Sifa"
	Kosa la Mgawanyiko kwa Sifuri     = "Kosa la Mgawanyiko kwa Sifuri"
	Kosa la Kudai        = "Kosa la Kudai"
	Kosa la Uingizaji           = "Kosa la Uingizaji"
	ModuleKosa la Uingizaji     = "ModuleKosa la Uingizaji"
	Moduli Haijapatikana   = "Moduli Haijapatikana"

	OSError              = "OSError"
	NotImplementedError  = "NotImplementedError"
	Kosa la Wakati wa Uendeshaji         = "Kosa la Wakati wa Uendeshaji"
	EOFError             = "EOFError"
	OverflowError        = "OverflowError"
	CancelledError       = "CancelledError"
	JSONDecodeError      = "JSONDecodeError"
	JSONEncodeError      = "JSONEncodeError"
	TemplateError        = "TemplateError"
	StopIteration        = "StopIteration"
	HTTPClientError      = "HTTPClientError"
	HTTPServerError      = "HTTPServerError"
	RequestError         = "RequestError"
	TimeoutError         = "TimeoutError"
	WebSocketClosedError = "WebSocketClosedError"
	WebSocketWriteError  = "WebSocketWriteError"
	WebSocketReadError   = "WebSocketReadError"
)

// Common Error Message Formats
const (
	ErrWrongNumArgs            = "%s() takes %d positional arguments but %d were given"
	ErrWrongNumArgsAtLeast     = "%s() takes at least %d arguments (%d given)"
	ErrWrongNumArgsBetween     = "%s() takes from %d to %d arguments but %d were given"
	ErrWrongNumArgsExact       = "%s() takes exactly %d arguments (%d given)"
	ErrUnsupportedOperand      = "aina ya kisababishi isiyoungwa mkono kwa %s: '%s' and '%s'"
	ErrUnsupportedUnaryOperand = "aina mbaya ya kisababishi kwa unary %s: '%s'"
	ErrNotIterable             = "'%s' object is haiwezi kurudiwa"
	ErrNotSubscriptable        = "'%s' object is haiwezi kuwekewa alama za mabano"
	ErrNotCallable             = "'%s' object haiwezi kuitwa"
	ErrNoAttribute             = "'%s' object has no attribute '%s'"
	ErrUnhandledAttribute      = "'%s' object has no attribute '%s'"
	ErrUnHashableType          = "aina isiyoweza kuhesabiwa (unhashable): '%s'"
	ErrMissingRequiredArg      = "%s() missing 1 required positional argument: '%s'"
	ErrUnexpectedKeywordArg    = "%s() got an unexpected keyword argument '%s'"
	ErrIsinstanceArg2          = "isinstance() arg 2 must be a type or tuple of types, not %s"
	ErrSubclassArg1            = "issubclass() arg 1 must be a class"
	ErrSubclassArg2            = "issubclass() arg 2 must be a class or tuple of classes"
	ErrInternal                = "InternalError: %s"
)
