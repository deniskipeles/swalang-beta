package lsp

import (
	"io/fs"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/parser"
)

type moduleExport struct {
	Name   string
	Kind   int
	Detail string
}

type moduleExportEntry struct {
	modTime time.Time
	size    int64
	exports []moduleExport
}

type moduleIndex struct {
	mu      sync.Mutex
	exports map[string]moduleExportEntry
}

func newModuleIndex() *moduleIndex {
	return &moduleIndex{exports: make(map[string]moduleExportEntry)}
}

const (
	importCompletionNone = iota
	importCompletionModules
	importCompletionNames
)

type importCompletionContext struct {
	mode   int
	module string
	prefix string
}

var skippedModuleDirs = map[string]bool{
	".git": true, ".deps": true, ".github": true,
	"node_modules": true, "target": true, "dist": true, "build": true,
	"release_artifacts": true, "bin": true, "examples": true, "docs": true,
	"tests": true, "testdata": true, "ide": true, "vscode-ext": true,
	"modules": true, "internal": true, "cmd": true, "scripts": true,
	"assets": true, "src-tauri": true,
}

func uriToPath(uri string) string {
	if !strings.HasPrefix(uri, "file://") {
		return ""
	}
	parsed, err := url.Parse(uri)
	if err != nil {
		return ""
	}
	path := parsed.Path
	if parsed.Host != "" && parsed.Host != "localhost" {
		path = "//" + parsed.Host + path
	}
	if len(path) >= 3 && path[0] == '/' && path[2] == ':' {
		path = path[1:]
	}
	return filepath.FromSlash(path)
}

func (s *Server) moduleRoots(doc *Document) []string {
	var roots []string
	seen := make(map[string]bool)
	add := func(path string) {
		if path == "" {
			return
		}
		if abs, err := filepath.Abs(path); err == nil {
			path = abs
		}
		path = filepath.Clean(path)
		if seen[path] {
			return
		}
		if info, err := os.Stat(path); err == nil && info.IsDir() {
			seen[path] = true
			roots = append(roots, path)
		}
	}
	addWithStdlib := func(path string) {
		add(path)
		add(filepath.Join(path, constants.STDLIB_DIR_NAME))
	}

	add(os.Getenv(constants.SWALANG_STDLIB_PATH_ENV))
	for _, path := range filepath.SplitList(os.Getenv("SWALANGPATH")) {
		add(path)
	}
	if doc != nil {
		if path := uriToPath(doc.URI); path != "" {
			add(filepath.Dir(path))
		}
	}
	if path := uriToPath(s.rootURI); path != "" {
		addWithStdlib(path)
	}
	if executable, err := os.Executable(); err == nil {
		dir := filepath.Dir(executable)
		add(dir)
		for depth := 0; depth < 5; depth++ {
			add(filepath.Join(dir, constants.STDLIB_DIR_NAME))
			parent := filepath.Dir(dir)
			if parent == dir {
				break
			}
			dir = parent
		}
	}
	if cwd, err := os.Getwd(); err == nil {
		addWithStdlib(cwd)
	}
	return roots
}

func modulePathFor(module string, roots []string) string {
	module = strings.TrimSpace(module)
	if module == "" {
		return ""
	}
	parts := strings.Split(module, constants.DotOperator)
	for _, part := range parts {
		if part == "" || strings.HasPrefix(part, "_") {
			return ""
		}
	}
	for _, root := range roots {
		var candidates []string
		if len(parts) == 1 {
			candidates = []string{
				filepath.Join(root, parts[0]+constants.DOT_Py),
				filepath.Join(root, parts[0], constants.Init_DOT_Py),
			}
		} else {
			base := filepath.Join(append([]string{root}, parts...)...)
			candidates = []string{
				base + constants.DOT_Py,
				filepath.Join(base, constants.Init_DOT_Py),
			}
		}
		for _, candidate := range candidates {
			if info, err := os.Stat(candidate); err == nil && !info.IsDir() {
				return candidate
			}
		}
	}
	return ""
}

func moduleNames(roots []string) []string {
	found := map[string]bool{constants.SYS_MODULE_NAME: true}
	add := func(relative string) {
		relative = strings.TrimSuffix(relative, constants.DOT_Py)
		parts := strings.Split(filepath.ToSlash(relative), "/")
		for _, part := range parts {
			if part == "" || strings.HasPrefix(part, "_") || part == "__anza__" || part == "__init__" {
				return
			}
		}
		found[strings.Join(parts, constants.DotOperator)] = true
	}

	for _, root := range roots {
		_ = filepath.WalkDir(root, func(path string, entry fs.DirEntry, err error) error {
			if err != nil {
				return nil
			}
			relative, relErr := filepath.Rel(root, path)
			if relErr != nil || relative == "." {
				return nil
			}
			depth := len(strings.Split(filepath.ToSlash(relative), "/"))
			if entry.IsDir() {
				name := entry.Name()
				stdlibDir := name == constants.STDLIB_DIR_NAME || name == "stdlib" || name == "maktaba_sanifu"
				if depth > 3 || skippedModuleDirs[name] || stdlibDir || strings.HasPrefix(name, ".") {
					return filepath.SkipDir
				}
				if info, statErr := os.Stat(filepath.Join(path, constants.Init_DOT_Py)); statErr == nil && !info.IsDir() {
					add(relative)
				}
				return nil
			}
			if depth > 3 || filepath.Ext(path) != constants.DOT_Py {
				return nil
			}
			base := strings.TrimSuffix(filepath.Base(path), constants.DOT_Py)
			if base == "__anza__" || base == "__init__" || strings.HasPrefix(base, "_") {
				return nil
			}
			add(relative)
			return nil
		})
	}

	names := make([]string, 0, len(found))
	for name := range found {
		names = append(names, name)
	}
	sort.Strings(names)
	return names
}

func (s *Server) moduleExports(module string, doc *Document) []moduleExport {
	module = strings.TrimSpace(module)
	if module == constants.SYS_MODULE_NAME {
		return []moduleExport{
			{Name: constants.SYS_ARGV_KEY, Kind: CompletionVariable, Detail: constants.LSPTextModuleMember},
			{Name: constants.SYS_EXIT_KEY, Kind: CompletionVariable, Detail: constants.LSPTextModuleMember},
			{Name: constants.SYS_PLATFORM_KEY, Kind: CompletionVariable, Detail: constants.LSPTextModuleMember},
		}
	}
	path := modulePathFor(module, s.moduleRoots(doc))
	if path == "" {
		return nil
	}
	return s.modules.exportsFor(path)
}

func (m *moduleIndex) exportsFor(path string) []moduleExport {
	info, err := os.Stat(path)
	if err != nil {
		return nil
	}
	m.mu.Lock()
	cached, ok := m.exports[path]
	m.mu.Unlock()
	if ok && cached.size == info.Size() && cached.modTime.Equal(info.ModTime()) {
		return cached.exports
	}

	source, err := os.ReadFile(path)
	if err != nil {
		return nil
	}
	exports := parseModuleExports(string(source))

	m.mu.Lock()
	m.exports[path] = moduleExportEntry{modTime: info.ModTime(), size: info.Size(), exports: exports}
	m.mu.Unlock()
	return exports
}

func parseModuleExports(source string) []moduleExport {
	l := lexer.New(source)
	p := parser.New(l)
	program := p.ParseProgram()
	analysis := analyze(source, program, lexAll(source))
	if analysis.Root == nil {
		return nil
	}
	names := make([]string, 0, len(analysis.Root.Symbols))
	for name := range analysis.Root.Symbols {
		if !strings.HasPrefix(name, "_") {
			names = append(names, name)
		}
	}
	sort.Strings(names)
	exports := make([]moduleExport, 0, len(names))
	for _, name := range names {
		sym := analysis.Root.Symbols[name]
		detail := sym.Detail
		if detail == "" {
			detail = constants.LSPTextModuleMember
		}
		exports = append(exports, moduleExport{Name: name, Kind: completionKind(sym.Kind), Detail: detail})
	}
	return exports
}

func (s *Server) importedModule(receiver string, doc *Document, scope *Scope) string {
	name := strings.TrimSpace(receiver)
	if idx := strings.LastIndexAny(name, ". "); idx >= 0 {
		name = name[idx+1:]
	}
	if sym := doc.Analysis.resolve(name, scope); sym != nil && sym.Kind == SymbolModule && sym.Module != "" {
		return sym.Module
	}
	candidate := strings.TrimSpace(receiver)
	if candidate == "" || strings.ContainsAny(candidate, " ()[]{}") {
		return ""
	}
	if candidate == constants.SYS_MODULE_NAME || modulePathFor(candidate, s.moduleRoots(doc)) != "" {
		return candidate
	}
	return ""
}

func importContext(text string, pos Position) importCompletionContext {
	line := lineText(text, pos.Line)
	if pos.Character > len(line) {
		pos.Character = len(line)
	}
	before := line[:pos.Character]
	importIndex := lastKeywordIndex(before, constants.LexerKeywordImport)
	fromIndex := lastKeywordIndex(before, constants.LexerKeywordFrom)

	if fromIndex >= 0 && (importIndex < 0 || fromIndex < importIndex) {
		rest := before[fromIndex+len(constants.LexerKeywordFrom):]
		if relative := firstKeywordIndex(rest, constants.LexerKeywordImport); relative >= 0 {
			module := strings.TrimSpace(rest[:relative])
			names := rest[relative+len(constants.LexerKeywordImport):]
			if idx := strings.LastIndex(names, constants.CommaOperator); idx >= 0 {
				names = names[idx+1:]
			}
			if containsKeyword(names, constants.LexerKeywordAs) {
				return importCompletionContext{mode: importCompletionNone}
			}
			return importCompletionContext{mode: importCompletionNames, module: module, prefix: completionToken(names)}
		}
		return importCompletionContext{mode: importCompletionModules, prefix: completionToken(rest)}
	}
	if importIndex >= 0 {
		rest := before[importIndex+len(constants.LexerKeywordImport):]
		if idx := strings.LastIndex(rest, constants.CommaOperator); idx >= 0 {
			rest = rest[idx+1:]
		}
		if containsKeyword(rest, constants.LexerKeywordAs) {
			return importCompletionContext{mode: importCompletionNone}
		}
		return importCompletionContext{mode: importCompletionModules, prefix: completionToken(rest)}
	}
	return importCompletionContext{mode: importCompletionNone}
}

func completionToken(text string) string {
	text = strings.TrimRight(text, " \t")
	start := len(text)
	for start > 0 {
		r := rune(text[start-1])
		if !isIdentifierRune(r) && r != '.' {
			break
		}
		start--
	}
	return text[start:]
}

func lastKeywordIndex(text, keyword string) int {
	for offset := len(text); offset > 0; {
		idx := strings.LastIndex(text[:offset], keyword)
		if idx < 0 {
			return -1
		}
		if keywordBoundary(text, idx, len(keyword)) {
			return idx
		}
		offset = idx
	}
	return -1
}

func firstKeywordIndex(text, keyword string) int {
	for offset := 0; offset < len(text); {
		idx := strings.Index(text[offset:], keyword)
		if idx < 0 {
			return -1
		}
		idx += offset
		if keywordBoundary(text, idx, len(keyword)) {
			return idx
		}
		offset = idx + len(keyword)
	}
	return -1
}

func containsKeyword(text, keyword string) bool {
	return firstKeywordIndex(text, keyword) >= 0
}

func keywordBoundary(text string, start, length int) bool {
	if start > 0 && isIdentifierRune(rune(text[start-1])) {
		return false
	}
	end := start + length
	return end >= len(text) || !isIdentifierRune(rune(text[end]))
}
