package lsp

import (
	"bufio"
	"bytes"
	"encoding/json"
	"fmt"
	"strings"
	"testing"
)

func encodeFrame(value any) []byte {
	data, err := json.Marshal(value)
	if err != nil {
		panic(err)
	}
	return []byte(fmt.Sprintf("Content-Length: %d\r\n\r\n%s", len(data), data))
}

func decodeFrames(t *testing.T, data []byte) []Message {
	t.Helper()
	reader := bufio.NewReader(bytes.NewReader(data))
	var messages []Message
	for {
		body, err := readFrame(reader)
		if err != nil {
			break
		}
		var message Message
		if err := json.Unmarshal(body, &message); err != nil {
			t.Fatalf("decode frame: %v", err)
		}
		messages = append(messages, message)
	}
	return messages
}

func TestIncrementalChangesAndUTF16(t *testing.T) {
	doc := parseDocument("file:///tmp/change.py", "name = \"Rex\"\nprint(name)\n", 1)
	applyContentChanges(doc, []ContentChange{{
		Range: &Range{Start: Position{Line: 0, Character: 8}, End: Position{Line: 0, Character: 11}},
		Text:  "Milo",
	}})
	if doc.Text != "name = \"Milo\"\nprint(name)\n" {
		t.Fatalf("unexpected incremental text: %q", doc.Text)
	}

	doc = parseDocument("file:///tmp/emoji.py", "x = \"😀\"\ny = 1\n", 1)
	applyContentChanges(doc, []ContentChange{{
		Range: &Range{Start: Position{Line: 0, Character: 5}, End: Position{Line: 0, Character: 7}},
		Text:  "ok",
	}})
	if doc.Text != "x = \"ok\"\ny = 1\n" {
		t.Fatalf("unexpected UTF-16 edit result: %q", doc.Text)
	}
}

func TestDiagnosticsForSyntaxAndUndefinedNames(t *testing.T) {
	doc := parseDocument("file:///tmp/bad.py", "def broken(\n", 1)
	if len(doc.Diagnostics) == 0 {
		t.Fatal("expected syntax diagnostics")
	}
	for _, diagnostic := range doc.Diagnostics {
		if diagnostic.Severity != SeverityError {
			t.Fatalf("expected error diagnostic, got %#v", diagnostic)
		}
	}

	doc = parseDocument("file:///tmp/undefined.py", "value = missing_name + 1\n", 1)
	found := false
	for _, diagnostic := range doc.Diagnostics {
		if diagnostic.Code == "undefined-name" && strings.Contains(diagnostic.Message, "missing_name") {
			found = true
		}
	}
	if !found {
		t.Fatalf("expected undefined-name diagnostic, got %#v", doc.Diagnostics)
	}
}

func TestFormatting(t *testing.T) {
	doc := parseDocument("file:///tmp/format.py", "x = 1   \n\n\n\ny = 2\t\n", 1)
	server := NewServer(nil)
	edits := server.formatDocument(doc, FormattingOptions{TabSize: 4, InsertSpaces: true})
	if len(edits) != 1 {
		t.Fatalf("expected one formatting edit, got %#v", edits)
	}
	if edits[0].NewText != "x = 1\n\n\ny = 2\n" {
		t.Fatalf("unexpected formatted text: %q", edits[0].NewText)
	}
}

func TestServerLifecycleAndRequests(t *testing.T) {
	text := sampleProgram
	input := bytes.Join([][]byte{
		encodeFrame(map[string]any{"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": map[string]any{"rootUri": "file:///tmp", "capabilities": map[string]any{}}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "method": "initialized", "params": map[string]any{}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "method": "textDocument/didOpen", "params": map[string]any{
			"textDocument": map[string]any{"uri": "file:///tmp/test.py", "languageId": "swalang", "version": 1, "text": text},
		}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "id": 2, "method": "textDocument/completion", "params": map[string]any{
			"textDocument": map[string]any{"uri": "file:///tmp/test.py"},
			"position":     map[string]any{"line": 9, "character": 2},
		}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "id": 3, "method": "textDocument/documentSymbol", "params": map[string]any{
			"textDocument": map[string]any{"uri": "file:///tmp/test.py"},
		}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "id": 4, "method": "shutdown", "params": map[string]any{}}),
		encodeFrame(map[string]any{"jsonrpc": "2.0", "method": "exit", "params": map[string]any{}}),
	}, nil)

	var output bytes.Buffer
	if err := Run(bytes.NewReader(input), &output); err != nil {
		t.Fatalf("run server: %v", err)
	}
	messages := decodeFrames(t, output.Bytes())
	if len(messages) < 4 {
		t.Fatalf("expected lifecycle messages, got %#v", messages)
	}
	if messages[0].Error != nil {
		t.Fatalf("initialize failed: %#v", messages[0].Error)
	}
	var init InitializeResult
	if err := json.Unmarshal(messages[0].Result, &init); err != nil {
		t.Fatalf("decode initialize result: %v", err)
	}
	if init.Capabilities.HoverProvider != true || init.Capabilities.SemanticTokensProvider == nil {
		t.Fatalf("unexpected capabilities: %#v", init.Capabilities)
	}

	var diagnostics PublishDiagnosticsParams
	if err := json.Unmarshal(messages[1].Params, &diagnostics); err != nil {
		t.Fatalf("decode diagnostics: %v", err)
	}
	if diagnostics.URI != "file:///tmp/test.py" {
		t.Fatalf("unexpected diagnostics uri: %#v", diagnostics)
	}

	var completion CompletionList
	if err := json.Unmarshal(messages[2].Result, &completion); err != nil {
		t.Fatalf("decode completion: %v", err)
	}
	if len(completion.Items) == 0 {
		t.Fatal("expected completion items")
	}

	var symbols []DocumentSymbol
	if err := json.Unmarshal(messages[3].Result, &symbols); err != nil {
		t.Fatalf("decode document symbols: %v", err)
	}
	if len(symbols) == 0 {
		t.Fatal("expected document symbols")
	}
}

func TestUnknownMethodReturnsError(t *testing.T) {
	var output bytes.Buffer
	server := NewServer(&output)
	server.initialized = true
	server.handleMessage(&Message{
		JSONRPC: "2.0", ID: json.RawMessage("7"), Method: "textDocument/doesNotExist",
		Params: json.RawMessage("{}"),
	})
	messages := decodeFrames(t, output.Bytes())
	if len(messages) != 1 || messages[0].Error == nil || messages[0].Error.Code != MethodNotFound {
		t.Fatalf("expected method-not-found response, got %#v", messages)
	}
}
