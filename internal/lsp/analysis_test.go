package lsp

import (
	"fmt"
	"strings"
	"testing"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/lexer"
)

func keywordFor(tokenType lexer.TokenType) string {
	for literal, typ := range lexer.GetKeywords() {
		if typ == tokenType {
			return literal
		}
	}
	return ""
}

func samplePositions() (aPos, fieldPos, methodPos, callPos int) {
	lines := linesOf(sampleProgram)
	aPos = strings.Index(lines[8], "a.name")
	fieldPos = aPos + 2
	methodPos = strings.Index(lines[9], "speak")
	callPos = strings.Index(lines[9], "(") + 1
	return
}

var sampleProgram = fmt.Sprintf(`%s Animal:
    %s __init__(self, name):
        self.name = name

    %s speak(self):
        %s "hi"

a = Animal("Rex")
%s(a.name)
a.speak()
`, keywordFor(lexer.CLASS), keywordFor(lexer.FUNCTION), keywordFor(lexer.FUNCTION), keywordFor(lexer.RETURN), constants.BuiltinsPrintFuncName)

func TestAnalysisResolvesSymbolsAndMembers(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	aPos, fieldPos, methodPos, _ := samplePositions()
	if len(doc.Diagnostics) != 0 {
		t.Fatalf("unexpected diagnostics: %#v", doc.Diagnostics)
	}

	variable := doc.Analysis.occurrenceAt(Position{Line: 8, Character: aPos})
	if variable == nil || variable.Symbol == nil || variable.Symbol.Name != "a" {
		t.Fatalf("expected symbol a, got %#v", variable)
	}
	if variable.Symbol.InferredClass == nil || variable.Symbol.InferredClass.Name != "Animal" {
		t.Fatalf("expected inferred class Animal, got %#v", variable.Symbol.InferredClass)
	}

	field := doc.Analysis.occurrenceAt(Position{Line: 8, Character: fieldPos})
	if field == nil || field.Symbol == nil || field.Symbol.Name != "name" || field.Symbol.Kind != SymbolField {
		t.Fatalf("expected field name, got %#v", field)
	}

	method := doc.Analysis.occurrenceAt(Position{Line: 9, Character: methodPos})
	if method == nil || method.Symbol == nil || method.Symbol.Name != "speak" || method.Symbol.Kind != SymbolMethod {
		t.Fatalf("expected method speak, got %#v", method)
	}
}

func TestCompletionClassMembers(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	_, _, methodPos, _ := samplePositions()
	list := server.completion(doc, Position{Line: 9, Character: methodPos})
	byLabel := make(map[string]CompletionItem)
	for _, item := range list.Items {
		byLabel[item.Label] = item
	}
	if item, ok := byLabel["__init__"]; !ok || item.Kind != CompletionMethod {
		t.Fatalf("expected constructor completion, got %#v", item)
	}
	if item, ok := byLabel["name"]; !ok || item.Kind != CompletionField {
		t.Fatalf("expected field completion, got %#v", item)
	}
	if item, ok := byLabel["speak"]; !ok || item.Kind != CompletionMethod {
		t.Fatalf("expected method completion, got %#v", item)
	}
}

func TestHoverDefinitionReferencesRename(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	server.documents[doc.URI] = doc
	aPos, _, _, _ := samplePositions()
	pos := Position{Line: 8, Character: aPos}

	hover := server.hover(doc, pos)
	if hover == nil || hover.Contents.Kind != "markdown" || hover.Range == nil {
		t.Fatalf("expected hover, got %#v", hover)
	}

	definitions := server.definition(doc, pos)
	if len(definitions) != 1 || definitions[0].Range.Start.Line != 7 {
		t.Fatalf("expected definition at line 7, got %#v", definitions)
	}

	references := server.references(doc, pos, true)
	if len(references) != 3 {
		t.Fatalf("expected 3 references, got %#v", references)
	}

	highlights := server.documentHighlights(doc, pos)
	if len(highlights) != 3 || highlights[0].Kind != HighlightWrite {
		t.Fatalf("expected document highlights, got %#v", highlights)
	}

	edit := server.rename(doc, pos, "animal")
	if edit == nil || len(edit.Changes[doc.URI]) != 3 {
		t.Fatalf("expected rename edits, got %#v", edit)
	}
	if server.rename(doc, pos, "not valid") != nil {
		t.Fatal("expected invalid identifier rename to fail")
	}
}

func TestSignatureHelpSkipsSelf(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	_, _, _, callPos := samplePositions()
	help := server.signatureHelp(doc, Position{Line: 9, Character: callPos})
	if help == nil || len(help.Signatures) != 1 {
		t.Fatalf("expected signature help, got %#v", help)
	}
	if help.Signatures[0].Label != "speak()" {
		t.Fatalf("expected speak(), got %q", help.Signatures[0].Label)
	}
}

func TestConstructorSignatureUsesClassName(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	line := linesOf(sampleProgram)[7]
	pos := Position{Line: 7, Character: strings.Index(line, "(") + 1}
	help := server.signatureHelp(doc, pos)
	if help == nil || len(help.Signatures) != 1 {
		t.Fatalf("expected constructor signature help, got %#v", help)
	}
	if help.Signatures[0].Label != "Animal(name)" {
		t.Fatalf("expected Animal(name), got %q", help.Signatures[0].Label)
	}
}

func TestDocumentSymbolsAreHierarchical(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	symbols := server.documentSymbols(doc)
	if len(symbols) < 2 {
		t.Fatalf("expected class and variable symbols, got %#v", symbols)
	}
	var class *DocumentSymbol
	for i := range symbols {
		if symbols[i].Name == "Animal" {
			class = &symbols[i]
		}
	}
	if class == nil || class.Kind != SymbolClass {
		t.Fatalf("expected Animal class symbol, got %#v", symbols)
	}
	children := make(map[string]DocumentSymbol)
	for _, child := range class.Children {
		children[child.Name] = child
	}
	if children["__init__"].Kind != SymbolConstructor || children["speak"].Kind != SymbolMethod {
		t.Fatalf("expected constructor and method children, got %#v", class.Children)
	}
	if children["name"].Kind != SymbolField {
		t.Fatalf("expected field child, got %#v", class.Children)
	}
}

func TestSemanticTokensAndRange(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	tokens := server.semanticTokens(doc, nil)
	if len(tokens.Data) == 0 || len(tokens.Data)%5 != 0 {
		t.Fatalf("invalid semantic token data: %#v", tokens.Data)
	}
	subset := server.semanticTokens(doc, &Range{Start: Position{Line: 0, Character: 0}, End: Position{Line: 2, Character: 0}})
	if len(subset.Data) == 0 || len(subset.Data) > len(tokens.Data) {
		t.Fatalf("invalid range semantic token data: %#v", subset.Data)
	}
}

func TestFoldingRanges(t *testing.T) {
	doc := parseDocument("file:///tmp/test.py", sampleProgram, 1)
	server := NewServer(nil)
	ranges := server.foldingRanges(doc)
	if len(ranges) < 3 {
		t.Fatalf("expected class and method folding ranges, got %#v", ranges)
	}
	foundClass := false
	for _, folding := range ranges {
		if folding.StartLine == 0 && folding.EndLine == 5 {
			foundClass = true
		}
	}
	if !foundClass {
		t.Fatalf("expected class folding range, got %#v", ranges)
	}
}
