//go:build sw

package constants_test

import (
	"testing"

	"github.com/deniskipeles/swalang/internal/constants"
)

func TestSwahiliLexerKeywords(t *testing.T) {
	cases := map[string]string{
		"False":    constants.LexerKeywordFalse,
		"None":     constants.LexerKeywordNone,
		"True":     constants.LexerKeywordTrue,
		"and":      constants.LexerKeywordAnd,
		"as":       constants.LexerKeywordAs,
		"assert":   constants.LexerKeywordAssert,
		"async":    constants.LexerKeywordAsync,
		"await":    constants.LexerKeywordAwait,
		"break":    constants.LexerKeywordBreak,
		"class":    constants.LexerKeywordClass,
		"continue": constants.LexerKeywordContinue,
		"def":      constants.LexerKeywordDef,
		"del":      constants.LexerKeywordDel,
		"elif":     constants.LexerKeywordElif,
		"else":     constants.LexerKeywordElse,
		"except":   constants.LexerKeywordExcept,
		"finally":  constants.LexerKeywordFinally,
		"for":      constants.LexerKeywordFor,
		"from":     constants.LexerKeywordFrom,
		"global":   constants.LexerKeywordGlobal,
		"if":       constants.LexerKeywordIf,
		"import":   constants.LexerKeywordImport,
		"in":       constants.LexerKeywordIn,
		"is":       constants.LexerKeywordIs,
		"lambda":   constants.LexerKeywordLambda,
		"nonlocal": constants.LexerKeywordNonlocal,
		"not":      constants.LexerKeywordNot,
		"or":       constants.LexerKeywordOr,
		"pass":     constants.LexerKeywordPass,
		"raise":    constants.LexerKeywordRaise,
		"return":   constants.LexerKeywordReturn,
		"try":      constants.LexerKeywordTry,
		"while":    constants.LexerKeywordWhile,
		"with":     constants.LexerKeywordWith,
		"yield":    constants.LexerKeywordYield,
	}

	want := map[string]string{
		"False":    "Uongo",
		"None":     "Tupu",
		"True":     "Kweli",
		"and":      "na",
		"as":       "kama",
		"assert":   "hakikisha",
		"async":    "sambamba",
		"await":    "subiri",
		"break":    "vunja",
		"class":    "ainisha",
		"continue": "endelea",
		"def":      "fafanua",
		"del":      "futa",
		"elif":     "ikiwaingine",
		"else":     "ingine",
		"except":   "isipokuwa",
		"finally":  "mwishowe",
		"for":      "kwa",
		"from":     "kutoka",
		"global":   "kote",
		"if":       "ikiwa",
		"import":   "leta",
		"in":       "katika",
		"is":       "ni",
		"lambda":   "lambda",
		"nonlocal": "siomitaa",
		"not":      "sio",
		"or":       "au",
		"pass":     "pita",
		"raise":    "ibua",
		"return":   "rudisha",
		"try":      "jaribu",
		"while":    "wakati",
		"with":     "pamoja",
		"yield":    "zalisha",
	}

	for english, got := range cases {
		if got != want[english] {
			t.Errorf("%s keyword = %q, want %q", english, got, want[english])
		}
	}
}

func TestSwahiliBuiltinNames(t *testing.T) {
	cases := map[string]string{
		"print":        constants.BuiltinsPrintFuncName,
		"input":        constants.BuiltinsInputFuncName,
		"len":          constants.BuiltinsLenFuncName,
		"int":          constants.BuiltinsIntFuncName,
		"float":        constants.BuiltinsFloatFuncName,
		"str":          constants.BuiltinsStrFuncName,
		"bool":         constants.BuiltinsBoolFuncName,
		"list":         constants.BuiltinsListFuncName,
		"dict":         constants.BuiltinsDictFuncName,
		"tuple":        constants.BuiltinsTupleFuncName,
		"set":          constants.BuiltinsSetFuncName,
		"range":        constants.BuiltinsRangeFuncName,
		"abs":          constants.BuiltinsAbsFuncName,
		"round":        constants.BuiltinsRoundFuncName,
		"pow":          constants.BuiltinsPowFuncName,
		"divmod":       constants.BuiltinsDivmodFuncName,
		"sum":          constants.BuiltinsSumFuncName,
		"min":          constants.BuiltinsMinFuncName,
		"max":          constants.BuiltinsMaxFuncName,
		"isinstance":   constants.BuiltinsIsInstanceFuncName,
		"issubclass":   constants.BuiltinsIsSubclassFuncName,
		"id":           constants.BuiltinsIdFuncName,
		"iter":         constants.BuiltinsIterFuncName,
		"next":         constants.BuiltinsNextFuncName,
		"enumerate":    constants.BuiltinsEnumerateFuncName,
		"zip":          constants.BuiltinsZipFuncName,
		"map":          constants.BuiltinsMapFuncName,
		"filter":       constants.BuiltinsFilterFuncName,
		"reversed":     constants.BuiltinsReversedFuncName,
		"all":          constants.BuiltinsAllFuncName,
		"any":          constants.BuiltinsAnyFuncName,
		"sorted":       constants.BuiltinsSortedFuncName,
		"dir":          constants.BuiltinsDirFuncName,
		"vars":         constants.BuiltinsVarsFuncName,
		"globals":      constants.BuiltinsGlobalsFuncName,
		"locals":       constants.BuiltinsLocalsFuncName,
		"chr":          constants.BuiltinsChrFuncName,
		"ord":          constants.BuiltinsOrdFuncName,
		"repr":         constants.BuiltinsReprFuncName,
		"hasattr":      constants.BuiltinsHasAttrFuncName,
		"getattr":      constants.BuiltinsGetAttrFuncName,
		"setattr":      constants.BuiltinsSetAttrFuncName,
		"delattr":      constants.BuiltinsDelAttrFuncName,
		"callable":     constants.BuiltinsCallableFuncName,
		"type":         constants.BuiltinsTypeFuncName,
		"help":         constants.BuiltinsHelpFuncName,
		"ascii":        constants.BuiltinsAsciiFuncName,
		"format":       constants.BuiltinsFormatFuncName,
		"frozenset":    constants.BuiltinsFrozensetFuncName,
		"memoryview":   constants.BuiltinsMemoryViewFuncName,
		"complex":      constants.BuiltinsComplexFuncName,
		"bytes":        constants.BuiltinsBytesFuncName,
		"bytearray":    constants.BuiltinsByteArrayFuncName,
		"bin":          constants.BuiltinsBinFuncName,
		"oct":          constants.BuiltinsOctFuncName,
		"hex":          constants.BuiltinsHexFuncName,
		"hash":         constants.BuiltinsHashFuncName,
		"property":     constants.BuiltinsPropertyFuncName,
		"super":        constants.BuiltinsSuperFuncName,
		"staticmethod": constants.BuiltinsStaticMethodFuncName,
		"classmethod":  constants.BuiltinsClassMethodFuncName,
		"object":       constants.BuiltinsObjectFuncName,
	}

	want := map[string]string{
		"print":        "andika",
		"input":        "ingiza",
		"len":          "urefu",
		"int":          "nambakamili",
		"float":        "nambadesimali",
		"str":          "maneno",
		"bool":         "ukweli",
		"list":         "orodha",
		"dict":         "kamusi",
		"tuple":        "safu",
		"set":          "seti",
		"range":        "pengo",
		"abs":          "thamani_kamili",
		"round":        "viringisha",
		"pow":          "kipeo",
		"divmod":       "mgao_baki",
		"sum":          "jumla",
		"min":          "kiwango_chini",
		"max":          "kiwango_juu",
		"isinstance":   "ni_sampuli",
		"issubclass":   "ni_aina_dogo",
		"id":           "kitambulisho",
		"iter":         "rudia",
		"next":         "ifuatayo",
		"enumerate":    "orodhesha",
		"zip":          "unganisha",
		"map":          "ramani",
		"filter":       "chuja",
		"reversed":     "geuza",
		"all":          "zote",
		"any":          "yoyote",
		"sorted":       "panga",
		"dir":          "orodha_sifa",
		"vars":         "vigezo",
		"globals":      "vigezo_vya_jumla",
		"locals":       "vigezo_vya_ndani",
		"chr":          "herufi",
		"ord":          "nambari_ya_herufi",
		"repr":         "uwakilishi",
		"hasattr":      "ina_sifa",
		"getattr":      "pata_sifa",
		"setattr":      "weka_sifa",
		"delattr":      "futa_sifa",
		"callable":     "inayoitika",
		"type":         "aina",
		"help":         "msaidizi",
		"ascii":        "asiki",
		"format":       "umbiza",
		"frozenset":    "seti_ganda",
		"memoryview":   "tazama_kumbukumbu",
		"complex":      "changamano",
		"bytes":        "baiti",
		"bytearray":    "safu_ya_baiti",
		"bin":          "bainari",
		"oct":          "oktali",
		"hex":          "heksadesimali",
		"hash":         "heshi",
		"property":     "sifa",
		"super":        "bora",
		"staticmethod": "mbinu_tuli",
		"classmethod":  "mbinu_aina",
		"object":       "kitu",
	}

	for english, got := range cases {
		if got != want[english] {
			t.Errorf("%s builtin = %q, want %q", english, got, want[english])
		}
	}
}

func TestSwahiliDunderNames(t *testing.T) {
	cases := map[string]string{
		"__init__":     constants.DunderInit,
		"__new__":      constants.DunderNew,
		"__str__":      constants.DunderStr,
		"__repr__":     constants.DunderRepr,
		"__call__":     constants.DunderCall,
		"__len__":      constants.DunderLen,
		"__bool__":     constants.DunderBool,
		"__hash__":     constants.DunderHash,
		"__contains__": constants.DunderContains,
		"__iter__":     constants.DunderIter,
		"__next__":     constants.DunderNext,
		"__getitem__":  constants.DunderGetItem,
		"__setitem__":  constants.DunderSetItem,
		"__delitem__":  constants.DunderDelItem,
		"__enter__":    constants.DunderEnter,
		"__exit__":     constants.DunderExit,
		"__getattr__":  constants.DunderGetAttr,
		"__setattr__":  constants.DunderSetAttr,
		"__delattr__":  constants.DunderDelAttr,
		"__await__":    constants.DunderAwait,
		"__abs__":      constants.DunderAbs,
		"__round__":    constants.DunderRound,
		"__add__":      constants.DunderAdd,
		"__radd__":     constants.DunderRAdd,
		"__sub__":      constants.DunderSub,
		"__rsub__":     constants.DunderRSub,
		"__mul__":      constants.DunderMul,
		"__rmul__":     constants.DunderRMul,
		"__truediv__":  constants.DunderTrueDiv,
		"__mod__":      constants.DunderMod,
		"__pow__":      constants.DunderPow,
		"__eq__":       constants.DunderEq,
		"__ne__":       constants.DunderNe,
		"__lt__":       constants.DunderLt,
		"__le__":       constants.DunderLe,
		"__gt__":       constants.DunderGt,
		"__ge__":       constants.DunderGe,
		"__name__":     constants.DunderName,
		"__main__":     constants.DunderMain,
		"__file__":     constants.DunderFile,
		"__doc__":      constants.DunderDoc,
	}

	want := map[string]string{
		"__init__":     "__anza__",
		"__new__":      "__tengeneza__",
		"__str__":      "__maneno__",
		"__repr__":     "__uwakilishi__",
		"__call__":     "__ita__",
		"__len__":      "__urefu__",
		"__bool__":     "__ukweli__",
		"__hash__":     "__heshi__",
		"__contains__": "__ina__",
		"__iter__":     "__rudia__",
		"__next__":     "__ifuatazo__",
		"__getitem__":  "__pata_kipengele__",
		"__setitem__":  "__weka_kipengele__",
		"__delitem__":  "__futa_kipengele__",
		"__enter__":    "__ingia__",
		"__exit__":     "__toka__",
		"__getattr__":  "__pata_sifa__",
		"__setattr__":  "__weka_sifa__",
		"__delattr__":  "__futa_sifa__",
		"__await__":    "__subiri__",
		"__abs__":      "__thamani_kamili__",
		"__round__":    "__viringisha__",
		"__add__":      "__jumlisha__",
		"__radd__":     "__rjumlisha__",
		"__sub__":      "__toa__",
		"__rsub__":     "__rtoa__",
		"__mul__":      "__zidisha__",
		"__rmul__":     "__rzidisha__",
		"__truediv__":  "__gawa__",
		"__mod__":      "__baki__",
		"__pow__":      "__kipeo__",
		"__eq__":       "__sawa__",
		"__ne__":       "__sio_sawa__",
		"__lt__":       "__chini_ya__",
		"__le__":       "__chini_au_sawa__",
		"__gt__":       "__juu_ya__",
		"__ge__":       "__juu_au_sawa__",
		"__name__":     "__jina__",
		"__main__":     "__kuu__",
		"__file__":     "__faili__",
		"__doc__":      "__maelezo__",
	}

	for english, got := range cases {
		if got != want[english] {
			t.Errorf("%s dunder = %q, want %q", english, got, want[english])
		}
	}
}

func TestSwahiliOperatorDunderMap(t *testing.T) {
	cases := map[string]string{
		"+":  constants.DunderAdd,
		"-":  constants.DunderSub,
		"*":  constants.DunderMul,
		"/":  constants.DunderTrueDiv,
		"%":  constants.DunderMod,
		"**": constants.DunderPow,
		"==": constants.DunderEq,
		"!=": constants.DunderNe,
		"<":  constants.DunderLt,
		"<=": constants.DunderLe,
		">":  constants.DunderGt,
		">=": constants.DunderGe,
	}

	for op, got := range cases {
		if mapped := constants.InfixOperatorToDunder[op]; mapped != got {
			t.Errorf("operator %q maps to %q, want %q", op, mapped, got)
		}
	}
}

func TestSwahiliObjectClassNames(t *testing.T) {
	if constants.OBJECT_CLASS_NAME != "kitu" {
		t.Errorf("OBJECT_CLASS_NAME = %q, want %q", constants.OBJECT_CLASS_NAME, "kitu")
	}
	if constants.BuiltinsObjectType != "kitu" {
		t.Errorf("BuiltinsObjectType = %q, want %q", constants.BuiltinsObjectType, "kitu")
	}
}
