//go:build sw

package constants

// Common Keywords and Special Names
const (
	Self         = "nafsi"
	Internal     = "internal"
	Lambda       = "<lambda>"
	Method       = "<mbinu>"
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
	IfKeywordWithSpace          = "ikiwa "
	ElseKeywordWithSpace        = "ingine "
	ElifKeywordWithSpace        = "ikiwaingine "
	ElseKeywordWithColonNewline = "ingine:\n"
	ElifKeywordWithColonNewline = "ikiwaingine:\n"
	ForKeywordWithSpace         = "kwa "
	WhileKeywordWithSpace       = "wakati "
	TryKeywordWithSpace         = "jaribu "
	ExceptKeywordWithSpace      = "isipokuwa "
	FinallyKeywordWithSpace     = "mwishowe "
	WithKeywordWithSpace        = "pamoja "
	YieldKeywordWithSpace       = "zalisha "
	RaiseKeywordWithSpace       = "ibua "
	AssertKeywordWithSpace      = "hakikisha "
	ImportKeywordWithSpace      = "leta "
	FromKeywordWithSpace        = "kutoka "
	AsKeywordWithSpace          = "kama "
	PassKeywordWithSpace        = "pita "
	ContinueKeywordWithSpace    = "endelea "
	BreakKeywordWithSpace       = "vunja "
	ReturnKeywordWithSpace      = "rudisha "
	GlobalKeywordWithSpace      = "kote "
	NonlocalKeywordWithSpace    = "siomitaa "
	DelKeywordWithSpace         = "futa "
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
	DunderNameEnglish = "__name__"
	DunderFileEnglish = "__file__"
	DunderMainEnglish = "__main__"
	DunderPackage     = "__kifurushi__"
	DunderMain        = "__kuu__"
	DunderFile        = "__faili__"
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
	BaseException         = "IsipokuwaMsingi"
	Exception             = "Isipokuwa"
	SyntaxError           = "Kosa la Sintaksia"
	TypeError             = "Kosa la Aina"
	InternalError         = "KosaLaNdani"
	InternalServerError   = "KosaLaSevaYaNdani"
	AsyncHTTPHandlerError = "KosaLaMshughulikiajiHTTPSambamba"
	ValueError            = "Kosa la Thamani"
	NameError             = "Kosa la Jina"
	IndexError            = "Kosa la Kiashiria"
	KeyError              = "Kosa la Ufunguo"
	AttributeError        = "Kosa la Sifa"
	ZeroDivisionError     = "Kosa la Mgawanyiko kwa Sifuri"
	AssertionError        = "Kosa la Kudai"
	ImportError           = "Kosa la Uingizaji"
	ModuleImportError     = "Kosa la Kuingiza Moduli"
	ModuleNotFoundError   = "Moduli Haijapatikana"

	OSError              = "KosaLaMfumo"
	NotImplementedError  = "KosaLaKutotekelezwa"
	RuntimeError         = "Kosa la Wakati wa Uendeshaji"
	EOFError             = "KosaLaMwishoWaFaili"
	OverflowError        = "KosaLaKufurika"
	CancelledError       = "KosaLaKughairiwa"
	JSONDecodeError      = "KosaLaKusimbuaJSON"
	JSONEncodeError      = "KosaLaKusimbaJSON"
	TemplateError        = "KosaLaKiolezo"
	StopIteration        = "KomeshaMarudio"
	HTTPClientError      = "KosaLaMtejaHTTP"
	HTTPServerError      = "KosaLaSevaHTTP"
	RequestError         = "KosaLaOmbi"
	TimeoutError         = "KosaLaMuda"
	WebSocketClosedError = "KosaLaWebSocketImefungwa"
	WebSocketWriteError  = "KosaLaUandishiWebSocket"
	WebSocketReadError   = "KosaLaUsomajiWebSocket"
)

// Common Error Message Formats
const (
	ErrWrongNumArgs            = "%s() inachukua hoja %d za nafasi lakini %d zimetolewa"
	ErrWrongNumArgsAtLeast     = "%s() inachukua angalau hoja %d (%d zimetolewa)"
	ErrWrongNumArgsBetween     = "%s() inachukua kati ya hoja %d hadi %d lakini %d zimetolewa"
	ErrWrongNumArgsExact       = "%s() inachukua hoja %d kamili (%d zimetolewa)"
	ErrUnsupportedOperand      = "aina ya kisababishi isiyoungwa mkono kwa %s: '%s' na '%s'"
	ErrUnsupportedUnaryOperand = "aina mbaya ya kisababishi kwa kiendeshaji cha kipekee %s: '%s'"
	ErrNotIterable             = "kitu cha '%s' hakiwezi kurudiwa"
	ErrNotSubscriptable        = "kitu cha '%s' hakiwezi kuwekewa alama za mabano"
	ErrNotCallable             = "kitu cha '%s' hakiwezi kuitwa"
	ErrNoAttribute             = "kitu cha '%s' hakina sifa '%s'"
	ErrUnhandledAttribute      = "kitu cha '%s' hakina sifa '%s'"
	ErrUnHashableType          = "aina isiyoweza kuhesabiwa (unhashable): '%s'"
	ErrMissingRequiredArg      = "%s() inakosa hoja 1 ya nafasi inayohitajika: '%s'"
	ErrUnexpectedKeywordArg    = "%s() imepokea hoja ya nenomsingi isiyotarajiwa '%s'"
	ErrIsinstanceArg2          = "hoja ya 2 ya ni_sampuli() lazima iwe aina au safu ya aina, si %s"
	ErrSubclassArg1            = "hoja ya 1 ya ni_aina_dogo() lazima iwe aina (class)"
	ErrSubclassArg2            = "hoja ya 2 ya ni_aina_dogo() lazima iwe aina au safu ya aina"
	ErrInternal                = "InternalError: %s"
)
