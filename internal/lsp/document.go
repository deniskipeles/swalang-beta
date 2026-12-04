package lsp

import (
	"sort"
	"strings"
	"unicode/utf8"

	"github.com/deniskipeles/pylearn/internal/ast"
	"github.com/deniskipeles/pylearn/internal/lexer"
	"github.com/deniskipeles/pylearn/internal/parser"
)

type Document struct {
	URI         string
	Text        string
	Version     int
	Program     *ast.Program
	Tokens      []lexer.Token
	Analysis    *Analysis
	ParseErrors []string
	Diagnostics []Diagnostic
}

func parseDocument(uri, text string, version int) *Document {
	l := lexer.New(text)
	p := parser.New(l)
	program := p.ParseProgram()
	tokens := lexAll(text)
	analysis := analyze(text, program, tokens)
	doc := &Document{
		URI: uri, Text: text, Version: version,
		Program: program, Tokens: tokens, Analysis: analysis,
		ParseErrors: p.Errors(),
	}
	doc.Diagnostics = diagnosticsFor(doc)
	return doc
}

func lexAll(text string) []lexer.Token {
	l := lexer.New(text)
	var tokens []lexer.Token
	for i := 0; i < len(text)*4+1024; i++ {
		tok := l.NextToken()
		tokens = append(tokens, tok)
		if tok.Type == lexer.EOF {
			break
		}
	}
	normalizeTokenPositions(tokens, text)
	return tokens
}

func normalizeTokenPositions(tokens []lexer.Token, text string) {
	cursor := 0
	for i := range tokens {
		tok := &tokens[i]
		switch tok.Type {
		case lexer.INDENT, lexer.DEDENT, lexer.NEWLINE, lexer.EOF:
			continue
		}
		literal := tok.Literal
		if literal == "" {
			literal = string(tok.Type)
		}
		idx := strings.Index(text[cursor:], literal)
		if idx < 0 {
			continue
		}
		start := cursor + idx
		pos := offsetToPosition(text, start)
		tok.Line = pos.Line + 1
		tok.Column = pos.Character + 1
		cursor = start + len(literal)
	}
}

func applyContentChanges(doc *Document, changes []ContentChange) {
	text := doc.Text
	for _, change := range changes {
		if change.Range == nil {
			text = change.Text
			continue
		}
		start := positionToOffset(text, change.Range.Start)
		end := positionToOffset(text, change.Range.End)
		if start > end {
			start, end = end, start
		}
		text = text[:start] + change.Text + text[end:]
	}
	doc.Text = text
	doc.Tokens = lexAll(text)
	p := parser.New(lexer.New(text))
	doc.Program = p.ParseProgram()
	doc.ParseErrors = p.Errors()
	doc.Analysis = analyze(text, doc.Program, doc.Tokens)
	doc.Diagnostics = diagnosticsFor(doc)
}

func positionToOffset(text string, pos Position) int {
	if pos.Line < 0 {
		pos.Line = 0
	}
	if pos.Character < 0 {
		pos.Character = 0
	}
	lineStart := 0
	for line := 0; line < pos.Line; line++ {
		idx := strings.IndexByte(text[lineStart:], '\n')
		if idx < 0 {
			return len(text)
		}
		lineStart += idx + 1
	}
	lineEnd := len(text)
	if idx := strings.IndexByte(text[lineStart:], '\n'); idx >= 0 {
		lineEnd = lineStart + idx
	}
	if lineEnd > lineStart && text[lineEnd-1] == '\r' {
		lineEnd--
	}
	units := 0
	for i := lineStart; i < lineEnd; {
		r, size := utf8.DecodeRuneInString(text[i:])
		w := 1
		if r > 0xFFFF {
			w = 2
		}
		if units+w > pos.Character {
			return i
		}
		units += w
		i += size
	}
	return lineEnd
}

func offsetToPosition(text string, offset int) Position {
	if offset < 0 {
		offset = 0
	}
	if offset > len(text) {
		offset = len(text)
	}
	line, character := 0, 0
	for i := 0; i < offset; {
		r, size := utf8.DecodeRuneInString(text[i:])
		if i+size > offset {
			break
		}
		if r == '\n' {
			line++
			character = 0
		} else if r != '\r' {
			if r > 0xFFFF {
				character += 2
			} else {
				character++
			}
		}
		i += size
	}
	return Position{Line: line, Character: character}
}

func tokenStart(tok lexer.Token) Position {
	line := tok.Line - 1
	col := tok.Column - 1
	if line < 0 {
		line = 0
	}
	if col < 0 {
		col = 0
	}
	return Position{Line: line, Character: col}
}

func tokenRange(tok lexer.Token) Range {
	start := tokenStart(tok)
	length := tokenDisplayLength(tok)
	return Range{Start: start, End: Position{Line: start.Line, Character: start.Character + length}}
}

func tokenDisplayLength(tok lexer.Token) int {
	if tok.Type == lexer.NEWLINE || tok.Type == lexer.INDENT || tok.Type == lexer.DEDENT || tok.Type == lexer.EOF {
		return 0
	}
	lit := tok.Literal
	if lit == "" {
		lit = string(tok.Type)
	}
	lines := strings.Split(lit, "\n")
	if len(lines) > 1 {
		return utf16Length(lines[0])
	}
	n := utf16Length(lit)
	if n == 0 {
		return 1
	}
	return n
}

func utf16Length(s string) int {
	n := 0
	for _, r := range s {
		if r > 0xFFFF {
			n += 2
		} else {
			n++
		}
	}
	return n
}

func containsPosition(r Range, pos Position) bool {
	if pos.Line < r.Start.Line || pos.Line > r.End.Line {
		return false
	}
	if pos.Line == r.Start.Line && pos.Character < r.Start.Character {
		return false
	}
	if pos.Line == r.End.Line && pos.Character >= r.End.Character && r.End.Character > r.Start.Character {
		return false
	}
	return true
}

func containsPositionInclusive(r Range, pos Position) bool {
	if pos.Line < r.Start.Line || pos.Line > r.End.Line {
		return false
	}
	if pos.Line == r.Start.Line && pos.Character < r.Start.Character {
		return false
	}
	if pos.Line == r.End.Line && pos.Character > r.End.Character {
		return false
	}
	return true
}

func comparePosition(a, b Position) int {
	if a.Line != b.Line {
		if a.Line < b.Line {
			return -1
		}
		return 1
	}
	if a.Character < b.Character {
		return -1
	}
	if a.Character > b.Character {
		return 1
	}
	return 0
}

func rangeContains(outer, inner Range) bool {
	return comparePosition(outer.Start, inner.Start) <= 0 && comparePosition(inner.End, outer.End) <= 0
}

func sortRanges(ranges []Range) {
	sort.Slice(ranges, func(i, j int) bool {
		c := comparePosition(ranges[i].Start, ranges[j].Start)
		if c != 0 {
			return c < 0
		}
		return comparePosition(ranges[i].End, ranges[j].End) < 0
	})
}

func linesOf(text string) []string {
	return strings.Split(strings.ReplaceAll(text, "\r\n", "\n"), "\n")
}

func lineText(text string, line int) string {
	lines := linesOf(text)
	if line < 0 || line >= len(lines) {
		return ""
	}
	return lines[line]
}

func lineIndent(line string) int {
	n := 0
	for _, r := range line {
		switch r {
		case ' ':
			n++
		case '\t':
			n += 4
		default:
			return n
		}
	}
	return n
}

func isBlankOrComment(line string) bool {
	trimmed := strings.TrimSpace(line)
	return trimmed == "" || strings.HasPrefix(trimmed, "#")
}

// blockEndLine returns the inclusive zero-based end line of an indented suite.
func blockEndLine(lines []string, headerLine, headerIndent int) int {
	if headerLine < 0 || headerLine >= len(lines) {
		return headerLine
	}
	bodyStart := headerLine + 1
	for bodyStart < len(lines) && strings.TrimSpace(lines[bodyStart]) == "" {
		bodyStart++
	}
	if bodyStart >= len(lines) || lineIndent(lines[bodyStart]) <= headerIndent {
		return headerLine
	}
	end := bodyStart
	for i := bodyStart + 1; i < len(lines); i++ {
		if strings.TrimSpace(lines[i]) == "" || strings.HasPrefix(strings.TrimSpace(lines[i]), "#") {
			continue
		}
		if lineIndent(lines[i]) <= headerIndent {
			break
		}
		end = i
	}
	return end
}

func wholeDocumentRange(text string) Range {
	lines := linesOf(text)
	if len(lines) == 0 {
		return Range{}
	}
	last := len(lines) - 1
	return Range{Start: Position{Line: 0, Character: 0}, End: Position{Line: last, Character: utf16Length(lines[last])}}
}
