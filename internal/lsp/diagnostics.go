package lsp

import (
	"regexp"
	"strconv"
	"strings"

	"github.com/deniskipeles/pylearn/internal/constants"

	"github.com/deniskipeles/pylearn/internal/lexer"
)

var parserErrorPosition = regexp.MustCompile(`line[ =](\d+)[:,](\d+)`)

func diagnosticsFor(doc *Document) []Diagnostic {
	var diagnostics []Diagnostic
	seen := make(map[string]bool)
	add := func(d Diagnostic) {
		key := d.Message + ":" + positionKey(d.Range.Start)
		if seen[key] {
			return
		}
		seen[key] = true
		diagnostics = append(diagnostics, d)
	}

	for _, token := range doc.Tokens {
		if token.Type != lexer.ILLEGAL {
			continue
		}
		message := strings.TrimSpace(token.Literal)
		if message == "" {
			message = constants.LSPTextInvalidToken
		}
		add(Diagnostic{
			Range: tokenRange(token), Severity: SeverityError, Code: "invalid-token",
			Source: "swalang", Message: message,
		})
	}

	for _, errText := range doc.ParseErrors {
		line, col := 0, 0
		message := strings.TrimSpace(errText)
		if match := parserErrorPosition.FindStringSubmatch(errText); len(match) >= 3 {
			if n, err := strconv.Atoi(match[1]); err == nil && n > 0 {
				line = n - 1
			}
			if n, err := strconv.Atoi(match[2]); err == nil && n > 0 {
				col = n - 1
			}
			if idx := strings.Index(errText, ":"); idx >= 0 && idx+1 < len(errText) {
				candidate := strings.TrimSpace(errText[idx+1:])
				if candidate != "" {
					message = candidate
				}
			}
		}
		end := col + 1
		if text := lineText(doc.Text, line); col < len(text) {
			end = col + 1
		}
		add(Diagnostic{
			Range:    Range{Start: Position{Line: line, Character: col}, End: Position{Line: line, Character: end}},
			Severity: SeverityError, Code: "syntax-error", Source: "swalang", Message: message,
		})
	}

	for _, diagnostic := range doc.Analysis.StaticDiagnostics {
		add(diagnostic)
	}
	if len(doc.ParseErrors) == 0 {
		for _, diagnostic := range doc.Analysis.Undefined {
			add(diagnostic)
		}
	}
	return diagnostics
}
