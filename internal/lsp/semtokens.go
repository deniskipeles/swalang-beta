package lsp

import (
	"sort"
	"strings"

	"github.com/deniskipeles/swalang/internal/lexer"
)

const (
	tokenKeyword = iota
	tokenFunction
	tokenMethod
	tokenVariable
	tokenParameter
	tokenProperty
	tokenClass
	tokenString
	tokenNumber
	tokenOperator
	tokenComment
	tokenNamespace
	tokenDecorator
)

var semanticTokenTypes = []string{
	"keyword", "function", "method", "variable", "parameter", "property",
	"class", "string", "number", "operator", "comment", "namespace", "decorator",
}

func semanticLegend() SemanticTokensLegend {
	return SemanticTokensLegend{TokenTypes: semanticTokenTypes, TokenModifiers: []string{}}
}

type semanticSpan struct {
	line, char, length, typ int
}

func (s *Server) semanticTokens(doc *Document, filter *Range) SemanticTokens {
	spans := classifyTokens(doc)
	if filter != nil {
		filtered := spans[:0]
		for _, span := range spans {
			start := Position{Line: span.line, Character: span.char}
			end := Position{Line: span.line, Character: span.char + span.length}
			if comparePosition(end, filter.Start) < 0 || comparePosition(start, filter.End) > 0 {
				continue
			}
			filtered = append(filtered, span)
		}
		spans = filtered
	}
	sort.Slice(spans, func(i, j int) bool {
		if spans[i].line != spans[j].line {
			return spans[i].line < spans[j].line
		}
		if spans[i].char != spans[j].char {
			return spans[i].char < spans[j].char
		}
		return spans[i].length < spans[j].length
	})
	data := make([]int, 0, len(spans)*5)
	prevLine, prevChar := 0, 0
	for _, span := range spans {
		if span.length <= 0 {
			continue
		}
		deltaLine := span.line - prevLine
		deltaChar := span.char
		if deltaLine == 0 {
			deltaChar = span.char - prevChar
		}
		if deltaLine < 0 || deltaChar < 0 {
			continue
		}
		data = append(data, deltaLine, deltaChar, span.length, span.typ, 0)
		prevLine, prevChar = span.line, span.char
	}
	return SemanticTokens{Data: data}
}

func classifyTokens(doc *Document) []semanticSpan {
	var spans []semanticSpan
	seen := make(map[string]bool)
	add := func(line, char, length, typ int) {
		if length <= 0 || line < 0 || char < 0 {
			return
		}
		key := strings.Join([]string{itoa(line), itoa(char), itoa(length), itoa(typ)}, ":")
		if seen[key] {
			return
		}
		seen[key] = true
		spans = append(spans, semanticSpan{line: line, char: char, length: length, typ: typ})
	}
	for i, token := range doc.Tokens {
		if token.Type == lexer.NEWLINE || token.Type == lexer.INDENT || token.Type == lexer.DEDENT || token.Type == lexer.EOF || token.Type == lexer.ILLEGAL {
			continue
		}
		typ := -1
		if _, ok := lexer.GetKeywords()[token.Literal]; ok {
			typ = tokenKeyword
		} else {
			switch token.Type {
			case lexer.IDENT:
				typ = classifyIdentifier(doc, token, i)
			case lexer.STRING, lexer.FSTRING, lexer.BYTES:
				typ = tokenString
			case lexer.INT, lexer.FLOAT:
				typ = tokenNumber
			case lexer.COMMENT:
				typ = tokenComment
			case lexer.AT:
				typ = tokenDecorator
			default:
				if isOperatorToken(token.Type) {
					typ = tokenOperator
				}
			}
		}
		if typ < 0 {
			continue
		}
		literal := token.Literal
		if literal == "" {
			literal = string(token.Type)
		}
		parts := strings.Split(literal, "\n")
		startLine := token.Line - 1
		if startLine < 0 {
			startLine = 0
		}
		startChar := token.Column - 1
		if startChar < 0 {
			startChar = 0
		}
		for lineOffset, part := range parts {
			char := 0
			if lineOffset == 0 {
				char = startChar
			}
			part = strings.TrimSuffix(part, "\r")
			add(startLine+lineOffset, char, utf16Length(part), typ)
		}
	}
	return spans
}

func classifyIdentifier(doc *Document, token lexer.Token, index int) int {
	occurrence := doc.Analysis.occurrenceAt(tokenRange(token).Start)
	if occurrence != nil {
		if occurrence.Symbol != nil {
			return semanticTypeForSymbol(occurrence.Symbol, occurrence.Attribute)
		}
		if occurrence.Attribute {
			return tokenProperty
		}
	}
	if index > 0 {
		switch doc.Tokens[index-1].Type {
		case lexer.FUNCTION:
			return tokenFunction
		case lexer.CLASS:
			return tokenClass
		case lexer.DOT:
			return tokenProperty
		case lexer.AT:
			return tokenDecorator
		}
	}
	if index+1 < len(doc.Tokens) && doc.Tokens[index+1].Type == lexer.LPAREN {
		return tokenFunction
	}
	return tokenVariable
}

func semanticTypeForSymbol(sym *Symbol, attribute bool) int {
	switch sym.Kind {
	case SymbolFunction:
		return tokenFunction
	case SymbolMethod, SymbolConstructor:
		if attribute {
			return tokenMethod
		}
		return tokenMethod
	case SymbolClass:
		return tokenClass
	case SymbolParameter:
		return tokenParameter
	case SymbolField, SymbolProperty:
		return tokenProperty
	case SymbolModule:
		return tokenNamespace
	default:
		return tokenVariable
	}
}

func isOperatorToken(typ lexer.TokenType) bool {
	switch typ {
	case lexer.ASSIGN, lexer.PLUS, lexer.PLUS_EQ, lexer.MINUS, lexer.MINUS_EQ,
		lexer.BANG, lexer.ASTERISK, lexer.POW, lexer.SLASH, lexer.FLOOR_DIV,
		lexer.PERCENT, lexer.LT, lexer.GT, lexer.EQ, lexer.NOT_EQ, lexer.LT_EQ,
		lexer.GT_EQ, lexer.IS, lexer.IS_NOT, lexer.NOT_IN, lexer.BITWISE_AND,
		lexer.LSHIFT, lexer.RSHIFT, lexer.BITWISE_OR, lexer.BITWISE_XOR, lexer.BITWISE_NOT:
		return true
	}
	return false
}
