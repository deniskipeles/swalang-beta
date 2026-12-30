package lsp

import (
	"fmt"
	"os"
	"path/filepath"
	"testing"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/lexer"
)

func writeTestModule(t *testing.T, dir string) {
	t.Helper()
	source := fmt.Sprintf("%s greet(name):\n    %s name\nvalue = 42\n", keywordFor(lexer.FUNCTION), keywordFor(lexer.RETURN))
	if err := os.WriteFile(filepath.Join(dir, "samplemod"+constants.DOT_Py), []byte(source), 0o644); err != nil {
		t.Fatal(err)
	}
}

func completionLabels(list CompletionList) map[string]CompletionItem {
	labels := make(map[string]CompletionItem)
	for _, item := range list.Items {
		labels[item.Label] = item
	}
	return labels
}

func TestCompletionImportModules(t *testing.T) {
	dir := t.TempDir()
	writeTestModule(t, dir)
	t.Setenv(constants.SWALANG_STDLIB_PATH_ENV, dir)

	text := constants.LexerKeywordImport + " samp"
	doc := parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	server := NewServer(nil)
	labels := completionLabels(server.completion(doc, Position{Line: 0, Character: len(text)}))

	if item, ok := labels["samplemod"]; !ok || item.Kind != CompletionModule {
		t.Fatalf("expected samplemod module completion, got %#v", item)
	}

	text = constants.LexerKeywordImport + " "
	doc = parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	labels = completionLabels(server.completion(doc, Position{Line: 0, Character: len(text)}))
	if _, ok := labels[constants.SYS_MODULE_NAME]; !ok {
		t.Fatalf("expected native sys module completion, got %#v", labels)
	}
}

func TestCompletionFromImportNames(t *testing.T) {
	dir := t.TempDir()
	writeTestModule(t, dir)
	t.Setenv(constants.SWALANG_STDLIB_PATH_ENV, dir)

	text := constants.LexerKeywordFrom + " samplemod " + constants.LexerKeywordImport + " gr"
	doc := parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	server := NewServer(nil)
	labels := completionLabels(server.completion(doc, Position{Line: 0, Character: len(text)}))

	if item, ok := labels["greet"]; !ok || item.Kind != CompletionFunction {
		t.Fatalf("expected greet import completion, got %#v", item)
	}
	if _, ok := labels["value"]; ok {
		t.Fatal("prefix filtering should hide value")
	}
}

func TestCompletionModuleMembers(t *testing.T) {
	dir := t.TempDir()
	writeTestModule(t, dir)
	t.Setenv(constants.SWALANG_STDLIB_PATH_ENV, dir)

	text := constants.LexerKeywordImport + " samplemod\nsamplemod.gr"
	doc := parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	server := NewServer(nil)
	labels := completionLabels(server.completion(doc, Position{Line: 1, Character: len("samplemod.gr")}))

	if item, ok := labels["greet"]; !ok || item.Kind != CompletionFunction {
		t.Fatalf("expected greet module member, got %#v", item)
	}
}

func TestCompletionAliasedModuleMembers(t *testing.T) {
	dir := t.TempDir()
	writeTestModule(t, dir)
	t.Setenv(constants.SWALANG_STDLIB_PATH_ENV, dir)

	text := constants.LexerKeywordImport + " samplemod " + constants.LexerKeywordAs + " sm\nsm.va"
	doc := parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	server := NewServer(nil)
	labels := completionLabels(server.completion(doc, Position{Line: 1, Character: len("sm.va")}))

	if item, ok := labels["value"]; !ok || item.Kind != CompletionVariable {
		t.Fatalf("expected value module member through alias, got %#v", item)
	}
}

func TestCompletionRealStdlibMembers(t *testing.T) {
	root := filepath.Join("..", "..", constants.STDLIB_DIR_NAME)
	if _, err := os.Stat(filepath.Join(root, "json", constants.Init_DOT_Py)); err != nil {
		t.Skip("standard library is not available")
	}
	t.Setenv(constants.SWALANG_STDLIB_PATH_ENV, root)

	text := constants.LexerKeywordImport + " json\njson.du"
	doc := parseDocument("file:///tmp/main"+constants.DOT_Py, text, 1)
	server := NewServer(nil)
	labels := completionLabels(server.completion(doc, Position{Line: 1, Character: len("json.du")}))

	if item, ok := labels["dumps"]; !ok || item.Kind != CompletionFunction {
		t.Fatalf("expected json.dumps completion, got %#v", item)
	}
}
