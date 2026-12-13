//go:build sw

package constants

// internal/lexer/token.go
const (
	LexerTokenFmtString   = "Token{Type: %s, Literal: %s, Line: %d, Column: %d}"
	LexerTokenQuoteFormat = "%q"
)

// internal/lexer/lexer.go
const (
	LexerIndentationTabError          = "kosa la tabo ya ujongezaji"
	LexerUnterminatedMultilineComment = "Maoni ya mistari mingi hayajakamilika"
	LexerIndentationDedentError       = "kosa la kupunguza ujongezaji"
	LexerUnterminatedStringOrBytes    = "Mfuatano wa herufi au baiti haujakamilika"
	LexerIllegalCharacter             = "herufi haramu" // Generic message for unrecognized char
)

// internal/lexer/token.go
const (
	LexerKeywordDef      = "fafanua"
	LexerKeywordTrue     = "Kweli"
	LexerKeywordFalse    = "Uongo"
	LexerKeywordIf       = "ikiwa"
	LexerKeywordElif     = "ikiwaingine"
	LexerKeywordElse     = "ingine"
	LexerKeywordReturn   = "rudisha"
	LexerKeywordFor      = "kwa"
	LexerKeywordWhile    = "wakati"
	LexerKeywordIn       = "katika"
	LexerKeywordAnd      = "na"
	LexerKeywordOr       = "au"
	LexerKeywordNot      = "sio"
	LexerKeywordNone     = "Tupu"
	LexerKeywordBreak    = "vunja"
	LexerKeywordContinue = "endelea"
	LexerKeywordClass    = "ainisha"
	LexerKeywordPass     = "pita"
	LexerKeywordImport   = "leta"
	LexerKeywordFrom     = "kutoka"
	LexerKeywordAs       = "kama"
	LexerKeywordTry      = "jaribu"
	LexerKeywordExcept   = "isipokuwa"
	LexerKeywordRaise    = "ibua"
	LexerKeywordFinally  = "mwishowe"
	LexerKeywordDel      = "futa"
	LexerKeywordGlobal   = "kote"
	LexerKeywordNonlocal = "siomitaa"
	LexerKeywordWith     = "pamoja"
	LexerKeywordAsync    = "sambamba"
	LexerKeywordAwait    = "subiri"
	LexerKeywordIs       = "ni"
	LexerKeywordYield    = "zalisha"
	LexerKeywordAssert   = "hakikisha"
	LexerKeywordLambda   = "lambda"
)

const (
	LexerTokenTypeIllegal = "ILLEGAL"
	LexerTokenTypeEOF     = "EOF"
	LexerTokenTypeIndent  = "INDENT"
	LexerTokenTypeDedent  = "DEDENT"
	LexerTokenTypeNewline = "NEWLINE"
	// Identifiers + Literals
	LexerTokenTypeIdent   = "IDENT"
	LexerTokenTypeInt     = "INT"
	LexerTokenTypeFloat   = "FLOAT"
	LexerTokenTypeString  = "STRING"
	LexerTokenTypeFString = "FSTRING"
	LexerTokenTypeBytes   = "BYTES"
	LexerTokenTypeBool    = "BOOL"

	LexerTokenTypeIs    = "is"
	LexerTokenTypeIsNot = "is not"
	LexerTokenTypeNotIn = "not in"

	LexerTokenTypeStar = "STAR" // <<< ADD THIS for 'import *' symbol
	// Keywords
	LexerTokenTypeFunction = "FUNCTION" // def
	LexerTokenTypeTrue     = "TRUE"     // True
	LexerTokenTypeFalse    = "FALSE"    // False
	LexerTokenTypeIf       = "IF"       // if
	LexerTokenTypeElif     = "ELIF"     // elif
	LexerTokenTypeElse     = "ELSE"     // else
	LexerTokenTypeReturn   = "RETURN"   // return
	LexerTokenTypeFor      = "FOR"      // for
	LexerTokenTypeWhile    = "WHILE"    // while
	LexerTokenTypeIn       = "IN"       // in
	LexerTokenTypeAnd      = "AND"      // and
	LexerTokenTypeOr       = "OR"       // or
	LexerTokenTypeNot      = "NOT"      // not
	LexerTokenTypeNil      = "NIL"      // None
	LexerTokenTypeBreak    = "BREAK"    // break
	LexerTokenTypeContinue = "CONTINUE" // continue
	LexerTokenTypeClass    = "CLASS"
	LexerTokenTypePass     = "PASS"
	LexerTokenTypeImport   = "IMPORT" // import
	LexerTokenTypeFrom     = "FROM"
	LexerTokenTypeAs       = "AS"
	LexerTokenTypeTry      = "TRY"
	LexerTokenTypeExcept   = "EXCEPT"
	LexerTokenTypeRaise    = "RAISE"
	LexerTokenTypeFinally  = "FINALLY"
	LexerTokenTypeDel      = "DEL"
	LexerTokenTypeGlobal   = "GLOBAL"
	LexerTokenTypeNonLocal = "NONLOCAL"
	LexerTokenTypeComment  = "COMMENT"
	LexerTokenTypeAsync    = "ASYNC"
	LexerTokenTypeAwait    = "AWAIT"
	LexerTokenTypeYield    = "YIELD"
	LexerTokenTypeWith     = "WITH"
	LexerTokenTypeAssert   = "ASSERT"
	LexerTokenTypeLambda   = "LAMBDA"
)
