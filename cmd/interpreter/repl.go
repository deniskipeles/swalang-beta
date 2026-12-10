package main

import (
	"bufio"
	"fmt"
	"os"
	"strings"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/interpreter"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/internal/parser"
	"github.com/deniskipeles/swalang/internal/stdlib/ffi"
)

type replLineReader struct {
	scanner *bufio.Scanner
	pending []string
}

func newREPLLineReader() *replLineReader {
	return &replLineReader{scanner: bufio.NewScanner(os.Stdin)}
}

func (r *replLineReader) nextLine(prompt string) (string, bool) {
	fmt.Fprint(os.Stderr, prompt)

	if len(r.pending) > 0 {
		line := r.pending[0]
		r.pending = r.pending[1:]
		return line, true
	}

	if !r.scanner.Scan() {
		if err := r.scanner.Err(); err != nil {
			fmt.Fprintf(os.Stderr, constants.CmdInterpreterReplReadErr, err)
		}
		return constants.EmptyString, false
	}
	return r.scanner.Text(), true
}

func (r *replLineReader) unread(lines []string) {
	if len(lines) == 0 {
		return
	}
	rest := append([]string{}, r.pending...)
	r.pending = append(append([]string{}, lines...), rest...)
}

func startREPL(env *object.Environment) {
	reader := newREPLLineReader()

	fmt.Println(constants.CmdInterpreterReplWelcome)
	fmt.Println(constants.CmdInterpreterReplExitInfo)

	mainCtx := interpreter.NewInterpreterContext(env)
	ffi.SetGlobalExecutionContext(mainCtx)

	for {
		source, ok := readREPLUnit(reader)
		if !ok {
			break
		}
		if strings.TrimSpace(source) == constants.EmptyString {
			continue
		}

		l := lexer.New(source)
		p := parser.New(l)
		program := p.ParseProgram()

		if len(p.Errors()) != 0 {
			printParserErrors(os.Stderr, p.Errors())
			continue
		}

		evaluated := interpreter.Eval(program, mainCtx)
		if evaluated != nil && evaluated.Type() == object.ERROR_OBJ {
			errObj := evaluated.(*object.Error)
			fmt.Fprintf(os.Stderr, constants.CmdInterpreterReplRuntimeErr, errObj.Message)
			continue
		}
		if evaluated != nil && evaluated.Type() != object.NULL_OBJ {
			fmt.Println(evaluated.Inspect())
		}
	}

	fmt.Println(constants.CmdInterpreterReplGoodbye)
}

func readREPLUnit(reader *replLineReader) (string, bool) {
	lines, ok := readREPLLogicalLine(reader, constants.CmdInterpreterReplPrompt)
	if !ok {
		return constants.EmptyString, false
	}

	all := append([]string{}, lines...)
	for replIsDecoratorOnly(replLogicalSource(all)) {
		next, ok := readREPLLogicalLine(reader, constants.CmdInterpreterReplContinuationPrompt)
		if !ok {
			break
		}
		switch replFirstTokenType(replLogicalSource(next)) {
		case lexer.AT, lexer.FUNCTION, lexer.CLASS, lexer.ASYNC:
			all = append(all, next...)
		default:
			reader.unread(next)
			return replLogicalSource(all), true
		}
	}

	source := replLogicalSource(all)
	if !replIsBlockHeader(source) {
		return source, true
	}

	stack := []int{replIndent(all[0])}
	for {
		logical, ok := readREPLLogicalLine(reader, constants.CmdInterpreterReplContinuationPrompt)
		if !ok {
			break
		}
		if len(logical) == 0 {
			continue
		}
		if strings.TrimSpace(logical[0]) == constants.EmptyString {
			break
		}

		lineSource := replLogicalSource(logical)
		indent := replIndent(logical[0])
		top := stack[len(stack)-1]

		if indent <= top {
			if indent == top && replIsContinuationKeyword(lineSource) {
				all = append(all, logical...)
				continue
			}
			for len(stack) > 0 && indent <= stack[len(stack)-1] {
				stack = stack[:len(stack)-1]
			}
			if len(stack) == 0 {
				reader.unread(logical)
				break
			}
		}

		all = append(all, logical...)
		if replIsBlockHeader(lineSource) {
			stack = append(stack, indent)
		}
	}

	return replLogicalSource(all), true
}

func readREPLLogicalLine(reader *replLineReader, prompt string) ([]string, bool) {
	first, ok := reader.nextLine(prompt)
	if !ok {
		return nil, false
	}

	lines := []string{first}
	for replNeedsContinuation(replLogicalSource(lines)) {
		next, ok := reader.nextLine(constants.CmdInterpreterReplContinuationPrompt)
		if !ok {
			break
		}
		lines = append(lines, next)
	}
	return replNormalizeContinuationIndent(lines), true
}

func replLogicalSource(lines []string) string {
	var out []string
	for i := 0; i < len(lines); i++ {
		line := lines[i]
		for strings.HasSuffix(strings.TrimRight(line, " \t"), "\\") && i+1 < len(lines) {
			line = strings.TrimSuffix(strings.TrimRight(line, " \t"), "\\") + " " + strings.TrimLeft(lines[i+1], " \t")
			i++
		}
		out = append(out, line)
	}
	return strings.Join(out, "\n") + "\n"
}

func replIndent(line string) int {
	column := 0
	for _, r := range line {
		switch r {
		case ' ':
			column++
		case '\t':
			column += 8 - column%8
		default:
			return column
		}
	}
	return column
}

type replScanState struct {
	brackets  []rune
	quote     rune
	triple    bool
	escaped   bool
	inComment bool
}

func (s *replScanState) scan(source string) {
	runes := []rune(source)
	for i := 0; i < len(runes); i++ {
		c := runes[i]
		if s.inComment {
			if c == '\n' {
				s.inComment = false
			}
			continue
		}
		if s.quote != 0 {
			if s.escaped {
				s.escaped = false
				continue
			}
			if c == '\\' {
				s.escaped = true
				continue
			}
			if s.triple {
				if c == s.quote && i+2 < len(runes) && runes[i+1] == s.quote && runes[i+2] == s.quote {
					s.quote = 0
					s.triple = false
					i += 2
				}
				continue
			}
			if c == s.quote {
				s.quote = 0
			}
			continue
		}

		if c == '#' {
			s.inComment = true
			continue
		}
		if c == '"' || c == '\'' {
			if i+2 < len(runes) && runes[i+1] == c && runes[i+2] == c {
				s.quote = c
				s.triple = true
				i += 2
			} else {
				s.quote = c
				s.triple = false
			}
			continue
		}

		switch c {
		case '(', '[', '{':
			s.brackets = append(s.brackets, c)
		case ')', ']', '}':
			if len(s.brackets) > 0 {
				s.brackets = s.brackets[:len(s.brackets)-1]
			}
		}
	}
}

func replNeedsContinuation(source string) bool {
	var state replScanState
	state.scan(source)
	if state.quote != 0 || len(state.brackets) > 0 {
		return true
	}
	return strings.HasSuffix(strings.TrimRight(source, " \t\r\n"), "\\")
}

func replNormalizeContinuationIndent(lines []string) []string {
	out := append([]string{}, lines...)
	if len(out) == 0 {
		return out
	}

	baseIndent := out[0][:len(out[0])-len(strings.TrimLeft(out[0], " \t"))]
	var state replScanState
	for i, line := range out {
		if i > 0 && state.quote == 0 && len(state.brackets) > 0 {
			out[i] = baseIndent + strings.TrimLeft(line, " \t")
		}
		state.scan(out[i] + "\n")
	}
	return out
}

func replSignificantTokens(source string) []lexer.Token {
	l := lexer.New(source)
	var tokens []lexer.Token
	for {
		tok := l.NextToken()
		if tok.Type == lexer.EOF {
			break
		}
		if tok.Type == lexer.NEWLINE || tok.Type == lexer.INDENT || tok.Type == lexer.DEDENT {
			continue
		}
		tokens = append(tokens, tok)
	}
	return tokens
}

func replFirstTokenType(source string) lexer.TokenType {
	tokens := replSignificantTokens(source)
	if len(tokens) == 0 {
		return lexer.EOF
	}
	return tokens[0].Type
}

func replIsDecoratorOnly(source string) bool {
	tokens := replSignificantTokens(source)
	if len(tokens) == 0 || tokens[0].Type != lexer.AT {
		return false
	}
	for _, tok := range tokens {
		if tok.Type == lexer.FUNCTION || tok.Type == lexer.CLASS {
			return false
		}
	}
	return true
}

func replIsBlockHeader(source string) bool {
	tokens := replSignificantTokens(source)
	if len(tokens) == 0 {
		return false
	}

	i := 0
	for i < len(tokens) && tokens[i].Type == lexer.AT {
		i++
		for i < len(tokens) && tokens[i].Type != lexer.FUNCTION && tokens[i].Type != lexer.CLASS && tokens[i].Type != lexer.ASYNC {
			i++
		}
	}
	if i < len(tokens) && tokens[i].Type == lexer.ASYNC {
		i++
	}
	if i >= len(tokens) {
		return false
	}

	switch tokens[i].Type {
	case lexer.IF, lexer.ELIF, lexer.ELSE, lexer.FOR, lexer.WHILE,
		lexer.FUNCTION, lexer.CLASS, lexer.TRY, lexer.EXCEPT, lexer.FINALLY, lexer.WITH:
		return tokens[len(tokens)-1].Type == lexer.COLON
	default:
		return false
	}
}

func replIsContinuationKeyword(source string) bool {
	tokens := replSignificantTokens(source)
	if len(tokens) == 0 {
		return false
	}
	switch tokens[0].Type {
	case lexer.ELIF, lexer.ELSE, lexer.EXCEPT, lexer.FINALLY:
		return true
	default:
		return false
	}
}
