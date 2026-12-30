package lsp

import (
	"bufio"
	"encoding/json"
	"fmt"
	"io"
	"strconv"
	"strings"

	"github.com/deniskipeles/swalang/internal/constants"
)

type Server struct {
	documents   map[string]*Document
	modules     *moduleIndex
	out         io.Writer
	initialized bool
	shutdown    bool
	exit        bool
	rootURI     string
}

func NewServer(out io.Writer) *Server {
	return &Server{documents: make(map[string]*Document), modules: newModuleIndex(), out: out}
}

// Run serves LSP messages from in until the exit notification or EOF.
func Run(in io.Reader, out io.Writer) error {
	server := NewServer(out)
	reader := bufio.NewReader(in)
	for {
		body, err := readFrame(reader)
		if err != nil {
			if err == io.EOF {
				return nil
			}
			return err
		}
		if len(body) == 0 {
			continue
		}
		var message Message
		if err := json.Unmarshal(body, &message); err != nil {
			server.sendError(json.RawMessage("null"), ParseError, constants.LSPTextInvalidJSON+err.Error())
			continue
		}
		server.handleMessage(&message)
		if server.exit {
			return nil
		}
	}
}

func readFrame(reader *bufio.Reader) ([]byte, error) {
	length := -1
	for {
		line, err := reader.ReadString('\n')
		if err != nil {
			if err == io.EOF && line == "" {
				return nil, io.EOF
			}
			if err != io.EOF {
				return nil, err
			}
		}
		line = strings.TrimRight(line, "\r\n")
		if line == "" {
			break
		}
		if idx := strings.IndexByte(line, ':'); idx >= 0 {
			name := strings.ToLower(strings.TrimSpace(line[:idx]))
			value := strings.TrimSpace(line[idx+1:])
			if name == "content-length" {
				n, err := strconv.Atoi(value)
				if err != nil || n < 0 {
					return nil, fmt.Errorf(constants.LSPTextInvalidContentLengthQ, value)
				}
				length = n
			}
		}
		if err == io.EOF {
			break
		}
	}
	if length < 0 {
		return nil, fmt.Errorf(constants.LSPTextMissingContentLengthHeader)
	}
	body := make([]byte, length)
	if _, err := io.ReadFull(reader, body); err != nil {
		return nil, err
	}
	return body, nil
}

func (s *Server) handleMessage(message *Message) {
	hasID := len(message.ID) > 0 && string(message.ID) != "null"

	if message.Method == "" {
		if hasID {
			s.sendError(message.ID, InvalidRequest, constants.LSPTextMissingMethod)
		}
		return
	}

	if message.Method == "exit" {
		s.exit = true
		return
	}
	if message.Method == "initialize" {
		if s.initialized {
			if hasID {
				s.sendError(message.ID, InvalidRequest, constants.LSPTextServerIsAlreadyInitialized)
			}
			return
		}
		var params InitializeParams
		_ = json.Unmarshal(message.Params, &params)
		s.rootURI = params.RootURI
		if s.rootURI == "" && len(params.WorkspaceFolders) > 0 {
			s.rootURI = params.WorkspaceFolders[0].URI
		}
		s.initialized = true
		s.sendResponse(message.ID, s.initializeResult())
		return
	}
	if !s.initialized {
		if hasID {
			s.sendError(message.ID, ServerNotInitialized, constants.LSPTextServerNotInitialized)
		}
		return
	}
	if message.Method == "shutdown" {
		s.shutdown = true
		s.sendResponse(message.ID, nil)
		return
	}
	if s.shutdown {
		if hasID {
			s.sendError(message.ID, InvalidRequest, constants.LSPTextServerIsShuttingDown)
		}
		return
	}

	switch message.Method {
	case "initialized", "workspace/didChangeConfiguration", "workspace/didChangeWorkspaceFolders", "$/cancelRequest", "$/setTrace":
		return
	case "textDocument/didOpen":
		s.didOpen(message)
	case "textDocument/didChange":
		s.didChange(message)
	case "textDocument/didSave":
		s.didSave(message)
	case "textDocument/didClose":
		s.didClose(message)
	case "textDocument/completion":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			return s.completion(doc, pos)
		})
	case "textDocument/hover":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			if hover := s.hover(doc, pos); hover != nil {
				return hover
			}
			return nil
		})
	case "textDocument/definition":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			if locations := s.definition(doc, pos); len(locations) > 0 {
				return locations
			}
			return nil
		})
	case "textDocument/references":
		var params ReferenceParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, []Location{})
			return
		}
		s.sendResponse(message.ID, s.references(doc, params.Position, params.Context.IncludeDeclaration))
	case "textDocument/documentHighlight":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			return s.documentHighlights(doc, pos)
		})
	case "textDocument/documentSymbol":
		var params DocumentSymbolParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, []DocumentSymbol{})
			return
		}
		s.sendResponse(message.ID, s.documentSymbols(doc))
	case "workspace/symbol":
		var params WorkspaceSymbolParams
		if !s.decodeParams(message, &params) {
			return
		}
		s.sendResponse(message.ID, s.workspaceSymbols(params.Query))
	case "textDocument/prepareRename":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			if result := s.prepareRename(doc, pos); result != nil {
				return result
			}
			return nil
		})
	case "textDocument/rename":
		var params RenameParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendError(message.ID, InvalidParams, constants.LSPTextUnknownDocument)
			return
		}
		edit := s.rename(doc, params.Position, params.NewName)
		if edit == nil {
			s.sendError(message.ID, InvalidParams, constants.LSPTextCannotRenameSymbolTo+strconv.Quote(params.NewName))
			return
		}
		s.sendResponse(message.ID, edit)
	case "textDocument/signatureHelp":
		s.withDocumentPosition(message, func(doc *Document, pos Position) any {
			if help := s.signatureHelp(doc, pos); help != nil {
				return help
			}
			return nil
		})
	case "textDocument/semanticTokens/full":
		var params SemanticTokensParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, SemanticTokens{Data: []int{}})
			return
		}
		s.sendResponse(message.ID, s.semanticTokens(doc, nil))
	case "textDocument/semanticTokens/range":
		var params SemanticTokensRangeParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, SemanticTokens{Data: []int{}})
			return
		}
		s.sendResponse(message.ID, s.semanticTokens(doc, &params.Range))
	case "textDocument/foldingRange":
		var params FoldingRangeParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, []FoldingRange{})
			return
		}
		s.sendResponse(message.ID, s.foldingRanges(doc))
	case "textDocument/formatting":
		var params DocumentFormattingParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, []TextEdit{})
			return
		}
		s.sendResponse(message.ID, s.formatDocument(doc, params.Options))
	case "textDocument/rangeFormatting":
		var params DocumentRangeFormattingParams
		if !s.decodeParams(message, &params) {
			return
		}
		doc := s.documents[params.TextDocument.URI]
		if doc == nil {
			s.sendResponse(message.ID, []TextEdit{})
			return
		}
		s.sendResponse(message.ID, s.formatRange(doc, params.Range, params.Options))
	default:
		if hasID {
			s.sendError(message.ID, MethodNotFound, constants.LSPTextMethodNotFound+message.Method)
		}
	}
}

func (s *Server) initializeResult() InitializeResult {
	return InitializeResult{
		ServerInfo: ServerInfo{Name: "swalang-lsp", Version: "1.0.0"},
		Capabilities: ServerCapabilities{
			PositionEncoding: "utf-16",
			TextDocumentSync: TextDocumentSyncOptions{
				OpenClose: true,
				Change:    2,
				Save:      &SaveOptions{IncludeText: false},
			},
			CompletionProvider: &CompletionOptions{
				ResolveProvider:   false,
				TriggerCharacters: []string{".", "("},
			},
			HoverProvider:             true,
			DefinitionProvider:        true,
			ReferencesProvider:        true,
			DocumentHighlightProvider: true,
			DocumentSymbolProvider:    true,
			WorkspaceSymbolProvider:   true,
			RenameProvider:            RenameOptions{PrepareProvider: true},
			SignatureHelpProvider: &SignatureHelpOptions{
				TriggerCharacters:   []string{"(", ","},
				RetriggerCharacters: []string{","},
			},
			SemanticTokensProvider: &SemanticTokensOptions{
				Legend: semanticLegend(),
				Range:  true,
				Full:   true,
			},
			FoldingRangeProvider:            true,
			DocumentFormattingProvider:      true,
			DocumentRangeFormattingProvider: true,
		},
	}
}

func (s *Server) didOpen(message *Message) {
	var params DidOpenTextDocumentParams
	if !s.decodeParams(message, &params) {
		return
	}
	doc := parseDocument(params.TextDocument.URI, params.TextDocument.Text, params.TextDocument.Version)
	s.documents[doc.URI] = doc
	s.publishDiagnostics(doc)
}

func (s *Server) didChange(message *Message) {
	var params DidChangeTextDocumentParams
	if !s.decodeParams(message, &params) {
		return
	}
	doc := s.documents[params.TextDocument.URI]
	if doc == nil {
		return
	}
	applyContentChanges(doc, params.ContentChanges)
	doc.Version = params.TextDocument.Version
	s.publishDiagnostics(doc)
}

func (s *Server) didSave(message *Message) {
	var params DidSaveTextDocumentParams
	if !s.decodeParams(message, &params) {
		return
	}
	doc := s.documents[params.TextDocument.URI]
	if doc == nil {
		return
	}
	if params.Text != nil && *params.Text != doc.Text {
		updated := parseDocument(doc.URI, *params.Text, doc.Version)
		s.documents[doc.URI] = updated
		doc = updated
	}
	s.publishDiagnostics(doc)
}

func (s *Server) didClose(message *Message) {
	var params DidCloseTextDocumentParams
	if !s.decodeParams(message, &params) {
		return
	}
	delete(s.documents, params.TextDocument.URI)
	s.sendNotification("textDocument/publishDiagnostics", PublishDiagnosticsParams{
		URI: params.TextDocument.URI, Diagnostics: []Diagnostic{},
	})
}

func (s *Server) publishDiagnostics(doc *Document) {
	diagnostics := doc.Diagnostics
	if diagnostics == nil {
		diagnostics = []Diagnostic{}
	}
	s.sendNotification("textDocument/publishDiagnostics", PublishDiagnosticsParams{
		URI: doc.URI, Version: doc.Version, Diagnostics: diagnostics,
	})
}

func (s *Server) withDocumentPosition(message *Message, handler func(*Document, Position) any) {
	var params TextDocumentPositionParams
	if !s.decodeParams(message, &params) {
		return
	}
	doc := s.documents[params.TextDocument.URI]
	if doc == nil {
		s.sendError(message.ID, InvalidParams, constants.LSPTextUnknownDocument2+params.TextDocument.URI)
		return
	}
	s.sendResponse(message.ID, handler(doc, params.Position))
}

func (s *Server) decodeParams(message *Message, target any) bool {
	if len(message.Params) == 0 {
		s.sendError(message.ID, InvalidParams, constants.LSPTextMissingParams)
		return false
	}
	if err := json.Unmarshal(message.Params, target); err != nil {
		s.sendError(message.ID, InvalidParams, constants.LSPTextInvalidParams+err.Error())
		return false
	}
	return true
}

func (s *Server) sendResponse(id json.RawMessage, result any) {
	payload := map[string]any{"jsonrpc": "2.0", "id": rawID(id), "result": result}
	s.write(payload)
}

func (s *Server) sendError(id json.RawMessage, code int, message string) {
	payload := map[string]any{
		"jsonrpc": "2.0",
		"id":      rawID(id),
		"error":   ResponseError{Code: code, Message: message},
	}
	s.write(payload)
}

func (s *Server) sendNotification(method string, params any) {
	s.write(map[string]any{"jsonrpc": "2.0", "method": method, "params": params})
}

func rawID(id json.RawMessage) json.RawMessage {
	if len(id) == 0 {
		return json.RawMessage("null")
	}
	return id
}

func (s *Server) write(payload any) {
	data, err := json.Marshal(payload)
	if err != nil {
		return
	}
	_, _ = fmt.Fprintf(s.out, "Content-Length: %d\r\nContent-Type: application/vscode-jsonrpc; charset=utf-8\r\n\r\n", len(data))
	_, _ = s.out.Write(data)
}
