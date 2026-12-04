package lsp

import (
	"fmt"
	"sort"
	"strings"
	"unicode"

	"github.com/deniskipeles/pylearn/internal/builtins"
	"github.com/deniskipeles/pylearn/internal/lexer"
	"github.com/deniskipeles/pylearn/internal/object"
)

type memberInfo struct {
	Name   string
	Kind   int
	Detail string
}

var genericObjectMembers = []memberInfo{
	{"__init__", CompletionMethod, "initialize object"},
	{"__str__", CompletionMethod, "return string representation"},
	{"__repr__", CompletionMethod, "return developer representation"},
	{"__len__", CompletionMethod, "return length"},
	{"__getitem__", CompletionMethod, "index object"},
	{"__setitem__", CompletionMethod, "assign item"},
	{"__delitem__", CompletionMethod, "delete item"},
	{"__iter__", CompletionMethod, "return iterator"},
	{"__next__", CompletionMethod, "return next item"},
	{"__contains__", CompletionMethod, "membership test"},
	{"__call__", CompletionMethod, "call object"},
	{"__eq__", CompletionMethod, "equality comparison"},
	{"__hash__", CompletionMethod, "hash value"},
	{"__enter__", CompletionMethod, "enter context manager"},
	{"__exit__", CompletionMethod, "exit context manager"},
}

var builtinTypeMembers = map[string][]memberInfo{
	"str": {
		{"capitalize", CompletionMethod, "str.capitalize() -> str"},
		{"casefold", CompletionMethod, "str.casefold() -> str"},
		{"center", CompletionMethod, "str.center(width[, fillchar]) -> str"},
		{"count", CompletionMethod, "str.count(sub[, start[, end]]) -> int"},
		{"encode", CompletionMethod, "str.encode([encoding[, errors]]) -> bytes"},
		{"endswith", CompletionMethod, "str.endswith(suffix[, start[, end]]) -> bool"},
		{"find", CompletionMethod, "str.find(sub[, start[, end]]) -> int"},
		{"format", CompletionMethod, "str.format(*args, **kwargs) -> str"},
		{"index", CompletionMethod, "str.index(sub[, start[, end]]) -> int"},
		{"isalnum", CompletionMethod, "str.isalnum() -> bool"},
		{"isalpha", CompletionMethod, "str.isalpha() -> bool"},
		{"isdigit", CompletionMethod, "str.isdigit() -> bool"},
		{"islower", CompletionMethod, "str.islower() -> bool"},
		{"isspace", CompletionMethod, "str.isspace() -> bool"},
		{"isupper", CompletionMethod, "str.isupper() -> bool"},
		{"join", CompletionMethod, "str.join(iterable) -> str"},
		{"ljust", CompletionMethod, "str.ljust(width[, fillchar]) -> str"},
		{"lower", CompletionMethod, "str.lower() -> str"},
		{"lstrip", CompletionMethod, "str.lstrip([chars]) -> str"},
		{"partition", CompletionMethod, "str.partition(sep) -> tuple"},
		{"removeprefix", CompletionMethod, "str.removeprefix(prefix) -> str"},
		{"removesuffix", CompletionMethod, "str.removesuffix(suffix) -> str"},
		{"replace", CompletionMethod, "str.replace(old, new[, count]) -> str"},
		{"rfind", CompletionMethod, "str.rfind(sub[, start[, end]]) -> int"},
		{"rindex", CompletionMethod, "str.rindex(sub[, start[, end]]) -> int"},
		{"rjust", CompletionMethod, "str.rjust(width[, fillchar]) -> str"},
		{"rpartition", CompletionMethod, "str.rpartition(sep) -> tuple"},
		{"rsplit", CompletionMethod, "str.rsplit([sep[, maxsplit]]) -> list"},
		{"rstrip", CompletionMethod, "str.rstrip([chars]) -> str"},
		{"split", CompletionMethod, "str.split([sep[, maxsplit]]) -> list"},
		{"splitlines", CompletionMethod, "str.splitlines([keepends]) -> list"},
		{"startswith", CompletionMethod, "str.startswith(prefix[, start[, end]]) -> bool"},
		{"strip", CompletionMethod, "str.strip([chars]) -> str"},
		{"swapcase", CompletionMethod, "str.swapcase() -> str"},
		{"title", CompletionMethod, "str.title() -> str"},
		{"upper", CompletionMethod, "str.upper() -> str"},
		{"zfill", CompletionMethod, "str.zfill(width) -> str"},
	},
	"list": {
		{"append", CompletionMethod, "list.append(value) -> None"},
		{"clear", CompletionMethod, "list.clear() -> None"},
		{"copy", CompletionMethod, "list.copy() -> list"},
		{"count", CompletionMethod, "list.count(value) -> int"},
		{"extend", CompletionMethod, "list.extend(iterable) -> None"},
		{"index", CompletionMethod, "list.index(value[, start[, stop]]) -> int"},
		{"insert", CompletionMethod, "list.insert(index, value) -> None"},
		{"pop", CompletionMethod, "list.pop([index]) -> value"},
		{"remove", CompletionMethod, "list.remove(value) -> None"},
		{"reverse", CompletionMethod, "list.reverse() -> None"},
		{"sort", CompletionMethod, "list.sort(*, key=None, reverse=False) -> None"},
	},
	"tuple": {
		{"count", CompletionMethod, "tuple.count(value) -> int"},
		{"index", CompletionMethod, "tuple.index(value[, start[, stop]]) -> int"},
	},
	"dict": {
		{"clear", CompletionMethod, "dict.clear() -> None"},
		{"copy", CompletionMethod, "dict.copy() -> dict"},
		{"fromkeys", CompletionMethod, "dict.fromkeys(iterable[, value]) -> dict"},
		{"get", CompletionMethod, "dict.get(key[, default]) -> value"},
		{"items", CompletionMethod, "dict.items() -> view"},
		{"keys", CompletionMethod, "dict.keys() -> view"},
		{"pop", CompletionMethod, "dict.pop(key[, default]) -> value"},
		{"popitem", CompletionMethod, "dict.popitem() -> tuple"},
		{"setdefault", CompletionMethod, "dict.setdefault(key[, default]) -> value"},
		{"update", CompletionMethod, "dict.update([other]) -> None"},
		{"values", CompletionMethod, "dict.values() -> view"},
	},
	"set": {
		{"add", CompletionMethod, "set.add(value) -> None"},
		{"clear", CompletionMethod, "set.clear() -> None"},
		{"copy", CompletionMethod, "set.copy() -> set"},
		{"difference", CompletionMethod, "set.difference(*others) -> set"},
		{"discard", CompletionMethod, "set.discard(value) -> None"},
		{"intersection", CompletionMethod, "set.intersection(*others) -> set"},
		{"isdisjoint", CompletionMethod, "set.isdisjoint(other) -> bool"},
		{"issubset", CompletionMethod, "set.issubset(other) -> bool"},
		{"issuperset", CompletionMethod, "set.issuperset(other) -> bool"},
		{"pop", CompletionMethod, "set.pop() -> value"},
		{"remove", CompletionMethod, "set.remove(value) -> None"},
		{"symmetric_difference", CompletionMethod, "set.symmetric_difference(other) -> set"},
		{"union", CompletionMethod, "set.union(*others) -> set"},
		{"update", CompletionMethod, "set.update(*others) -> None"},
	},
	"int": {
		{"bit_length", CompletionMethod, "int.bit_length() -> int"},
		{"conjugate", CompletionMethod, "int.conjugate() -> int"},
		{"to_bytes", CompletionMethod, "int.to_bytes(length, byteorder[, signed]) -> bytes"},
	},
	"float": {
		{"as_integer_ratio", CompletionMethod, "float.as_integer_ratio() -> tuple"},
		{"conjugate", CompletionMethod, "float.conjugate() -> float"},
		{"is_integer", CompletionMethod, "float.is_integer() -> bool"},
	},
	"bytes": {
		{"decode", CompletionMethod, "bytes.decode([encoding[, errors]]) -> str"},
		{"hex", CompletionMethod, "bytes.hex() -> str"},
		{"split", CompletionMethod, "bytes.split([sep[, maxsplit]]) -> list"},
		{"strip", CompletionMethod, "bytes.strip([chars]) -> bytes"},
	},
	"file": {
		{"close", CompletionMethod, "file.close() -> None"},
		{"flush", CompletionMethod, "file.flush() -> None"},
		{"read", CompletionMethod, "file.read([size]) -> str"},
		{"readline", CompletionMethod, "file.readline([size]) -> str"},
		{"readlines", CompletionMethod, "file.readlines([hint]) -> list"},
		{"seek", CompletionMethod, "file.seek(offset[, whence]) -> int"},
		{"tell", CompletionMethod, "file.tell() -> int"},
		{"write", CompletionMethod, "file.write(text) -> int"},
		{"writelines", CompletionMethod, "file.writelines(lines) -> None"},
	},
}

func (s *Server) completion(doc *Document, pos Position) CompletionList {
	items := make(map[string]CompletionItem)
	add := func(item CompletionItem) {
		if _, exists := items[item.Label]; exists {
			return
		}
		items[item.Label] = item
	}

	prefix, dot := completionContext(doc.Text, pos)
	scope := doc.Analysis.scopeAt(pos)
	if dot {
		receiver := receiverBeforeDot(doc.Text, pos)
		typ, class := inferReceiverFromText(doc.Analysis, scope, receiver)
		if class != nil {
			for _, member := range classMembers(doc.Analysis, class) {
				add(CompletionItem{
					Label: member.Name, Kind: completionKind(member.Kind),
					Detail: member.Detail, SortText: "0" + member.Name,
				})
			}
		} else if members, ok := builtinTypeMembers[typ]; ok {
			for _, member := range members {
				add(CompletionItem{
					Label: member.Name, Kind: member.Kind,
					Detail: member.Detail, SortText: "0" + member.Name,
				})
			}
		}
		for _, member := range genericObjectMembers {
			add(CompletionItem{
				Label: member.Name, Kind: member.Kind,
				Detail: member.Detail, SortText: "1" + member.Name,
			})
		}
		if len(items) == 0 {
			for _, members := range builtinTypeMembers {
				for _, member := range members {
					add(CompletionItem{Label: member.Name, Kind: member.Kind, Detail: member.Detail, SortText: "2" + member.Name})
				}
			}
		}
	} else {
		for name, sym := range doc.Analysis.visibleSymbols(pos) {
			add(CompletionItem{
				Label: name, Kind: completionKind(sym.Kind),
				Detail: sym.Detail, SortText: "0" + name,
			})
		}
		for name := range builtins.Builtins {
			add(CompletionItem{Label: name, Kind: CompletionFunction, Detail: "built-in function", SortText: "1" + name})
		}
		for name := range object.BuiltinExceptionClasses {
			add(CompletionItem{Label: name, Kind: CompletionClass, Detail: "built-in exception", SortText: "1" + name})
		}
		for keyword := range lexer.GetKeywords() {
			add(CompletionItem{Label: keyword, Kind: CompletionKeyword, Detail: "keyword", SortText: "2" + keyword})
		}
	}

	result := make([]CompletionItem, 0, len(items))
	for _, item := range items {
		if prefix != "" && !strings.HasPrefix(strings.ToLower(item.Label), strings.ToLower(prefix)) {
			continue
		}
		result = append(result, item)
	}
	sort.Slice(result, func(i, j int) bool {
		if result[i].SortText != result[j].SortText {
			return result[i].SortText < result[j].SortText
		}
		return result[i].Label < result[j].Label
	})
	return CompletionList{IsIncomplete: false, Items: result}
}

func completionContext(text string, pos Position) (string, bool) {
	line := lineText(text, pos.Line)
	if pos.Character > len(line) {
		pos.Character = len(line)
	}
	before := line[:pos.Character]
	i := len(before)
	for i > 0 && isIdentifierRune(rune(before[i-1])) {
		i--
	}
	prefix := before[i:]
	j := i
	for j > 0 && (before[j-1] == ' ' || before[j-1] == '\t') {
		j--
	}
	return prefix, j > 0 && before[j-1] == '.'
}

func receiverBeforeDot(text string, pos Position) string {
	line := lineText(text, pos.Line)
	if pos.Character > len(line) {
		pos.Character = len(line)
	}
	before := strings.TrimRight(line[:pos.Character], " \t")
	dot := strings.LastIndex(before, ".")
	if dot < 0 {
		return ""
	}
	return strings.TrimSpace(before[:dot])
}

func inferReceiverFromText(a *Analysis, scope *Scope, receiver string) (string, *Symbol) {
	if receiver == "" {
		return "", nil
	}
	if receiver == "self" {
		for s := scope; s != nil; s = s.Parent {
			if s.Kind == ScopeClass && s.Owner != nil {
				return s.Owner.Name, s.Owner
			}
		}
	}
	if strings.HasSuffix(receiver, "()") {
		name := strings.TrimSpace(receiver[:len(receiver)-2])
		if idx := strings.LastIndexAny(name, ". "); idx >= 0 {
			name = name[idx+1:]
		}
		switch name {
		case "str", "int", "float", "bool", "list", "dict", "set", "tuple", "bytes":
			return name, nil
		}
		if class := a.findClass(name); class != nil {
			return class.Name, class
		}
		if sym := a.resolve(name, scope); sym != nil && sym.InferredClass != nil {
			return sym.InferredClass.Name, sym.InferredClass
		}
	}
	name := receiver
	if idx := strings.LastIndexAny(name, ". "); idx >= 0 {
		name = name[idx+1:]
	}
	if sym := a.resolve(name, scope); sym != nil {
		if sym.InferredClass != nil {
			return sym.InferredClass.Name, sym.InferredClass
		}
		if sym.InferredType != "" {
			return sym.InferredType, nil
		}
		if sym.Kind == SymbolClass {
			return sym.Name, sym
		}
	}
	return "", nil
}

func classMembers(a *Analysis, class *Symbol) []memberInfo {
	seen := make(map[*Symbol]bool)
	names := make(map[string]bool)
	var out []memberInfo
	var walk func(*Symbol)
	walk = func(current *Symbol) {
		if current == nil || seen[current] {
			return
		}
		seen[current] = true
		members := make([]*Symbol, 0, len(current.Members))
		for _, member := range current.Members {
			members = append(members, member)
		}
		sortSymbols(members)
		for _, member := range members {
			if names[member.Name] {
				continue
			}
			names[member.Name] = true
			kind := SymbolField
			if member.Kind == SymbolMethod || member.Kind == SymbolConstructor {
				kind = SymbolMethod
			}
			detail := member.Detail
			if detail == "" {
				detail = current.Name + "." + member.Name
			}
			out = append(out, memberInfo{Name: member.Name, Kind: kind, Detail: detail})
		}
		for _, baseName := range current.Bases {
			walk(a.findClass(baseName))
		}
	}
	walk(class)
	return out
}

func completionKind(kind int) int {
	switch kind {
	case SymbolClass:
		return CompletionClass
	case SymbolFunction:
		return CompletionFunction
	case SymbolMethod:
		return CompletionMethod
	case SymbolConstructor:
		return CompletionConstructor
	case SymbolField, SymbolProperty:
		return CompletionField
	case SymbolModule:
		return CompletionModule
	case SymbolConstant:
		return CompletionConstant
	default:
		return CompletionVariable
	}
}

func (s *Server) hover(doc *Document, pos Position) *Hover {
	occurrence := doc.Analysis.occurrenceAt(pos)
	if occurrence != nil {
		target := occurrence.Symbol
		if target == nil && occurrence.Attribute && occurrence.ReceiverSymbol != nil {
			target = doc.Analysis.findMember(occurrence.ReceiverSymbol, occurrence.Name, make(map[*Symbol]bool))
		}
		if target != nil {
			return &Hover{Contents: MarkupContent{Kind: "markdown", Value: hoverForSymbol(target)}, Range: &occurrence.Range}
		}
		if occurrence.Attribute {
			detail := "attribute `" + occurrence.Name + "`"
			if occurrence.ReceiverType != "" {
				detail += " of `" + occurrence.ReceiverType + "`"
			}
			return &Hover{Contents: MarkupContent{Kind: "markdown", Value: detail}, Range: &occurrence.Range}
		}
	}
	token := tokenAt(doc, pos)
	if token == nil {
		return nil
	}
	if _, ok := lexer.GetKeywords()[token.Literal]; ok {
		r := tokenRange(*token)
		return &Hover{Contents: MarkupContent{Kind: "markdown", Value: "Swalang keyword `" + token.Literal + "`"}, Range: &r}
	}
	if _, ok := builtins.Builtins[token.Literal]; ok {
		r := tokenRange(*token)
		return &Hover{Contents: MarkupContent{Kind: "markdown", Value: "Built-in function `" + token.Literal + "`"}, Range: &r}
	}
	return nil
}

func hoverForSymbol(sym *Symbol) string {
	kind := symbolKindName(sym.Kind)
	detail := sym.Detail
	if detail == "" {
		detail = sym.Name
	}
	var b strings.Builder
	b.WriteString("```swalang\n")
	b.WriteString(detail)
	b.WriteString("\n```\n\n")
	b.WriteString(kind)
	if sym.InferredClass != nil {
		b.WriteString(" · instance of `")
		b.WriteString(sym.InferredClass.Name)
		b.WriteString("`")
	} else if sym.InferredType != "" {
		b.WriteString(" · `")
		b.WriteString(sym.InferredType)
		b.WriteString("`")
	}
	if sym.Doc != "" {
		b.WriteString("\n\n")
		b.WriteString(sym.Doc)
	}
	return b.String()
}

func symbolKindName(kind int) string {
	switch kind {
	case SymbolClass:
		return "class"
	case SymbolFunction:
		return "function"
	case SymbolMethod:
		return "method"
	case SymbolConstructor:
		return "constructor"
	case SymbolField:
		return "field"
	case SymbolParameter:
		return "parameter"
	case SymbolModule:
		return "module"
	case SymbolConstant:
		return "constant"
	default:
		return "variable"
	}
}

func (s *Server) definition(doc *Document, pos Position) []Location {
	occurrence := doc.Analysis.occurrenceAt(pos)
	if occurrence == nil || occurrence.Symbol == nil {
		return nil
	}
	return []Location{{URI: doc.URI, Range: occurrence.Symbol.SelectionRange}}
}

func (s *Server) references(doc *Document, pos Position, includeDeclaration bool) []Location {
	occurrence := doc.Analysis.occurrenceAt(pos)
	if occurrence == nil || occurrence.Symbol == nil {
		return nil
	}
	target := occurrence.Symbol
	var locations []Location
	for _, current := range s.documents {
		for _, candidate := range current.Analysis.Occurrences {
			if candidate.Symbol != target {
				continue
			}
			if !includeDeclaration && candidate.IsDeclaration {
				continue
			}
			locations = append(locations, Location{URI: current.URI, Range: candidate.Range})
		}
	}
	sort.Slice(locations, func(i, j int) bool {
		if locations[i].URI != locations[j].URI {
			return locations[i].URI < locations[j].URI
		}
		return comparePosition(locations[i].Range.Start, locations[j].Range.Start) < 0
	})
	return locations
}

func (s *Server) documentHighlights(doc *Document, pos Position) []DocumentHighlight {
	occurrence := doc.Analysis.occurrenceAt(pos)
	if occurrence == nil || occurrence.Symbol == nil {
		return []DocumentHighlight{}
	}
	var highlights []DocumentHighlight
	for _, candidate := range doc.Analysis.Occurrences {
		if candidate.Symbol != occurrence.Symbol {
			continue
		}
		kind := HighlightRead
		if candidate.IsDeclaration {
			kind = HighlightWrite
		}
		highlights = append(highlights, DocumentHighlight{Range: candidate.Range, Kind: kind})
	}
	return highlights
}

func (s *Server) documentSymbols(doc *Document) []DocumentSymbol {
	children := make(map[*Symbol][]*Symbol)
	var roots []*Symbol
	for _, sym := range doc.Analysis.Symbols {
		if sym.Kind == SymbolParameter {
			continue
		}
		parent := enclosingSymbol(sym)
		if parent != nil && parent != sym {
			children[parent] = append(children[parent], sym)
		} else {
			roots = append(roots, sym)
		}
	}
	var build func(*Symbol) DocumentSymbol
	build = func(sym *Symbol) DocumentSymbol {
		kind := sym.Kind
		if kind == SymbolParameter {
			kind = SymbolVariable
		}
		if kind > 26 {
			kind = SymbolVariable
		}
		out := DocumentSymbol{
			Name: sym.Name, Detail: sym.Detail, Kind: kind,
			Range: sym.Range, SelectionRange: sym.SelectionRange,
		}
		nested := children[sym]
		sortSymbols(nested)
		for _, child := range nested {
			out.Children = append(out.Children, build(child))
		}
		return out
	}
	sortSymbols(roots)
	out := make([]DocumentSymbol, 0, len(roots))
	for _, root := range roots {
		out = append(out, build(root))
	}
	return out
}

func enclosingSymbol(sym *Symbol) *Symbol {
	for scope := sym.Scope; scope != nil; scope = scope.Parent {
		if scope.Owner == nil || scope.Owner == sym {
			continue
		}
		if sym.Kind == SymbolField && scope.Kind != ScopeClass {
			continue
		}
		return scope.Owner
	}
	return nil
}

func (s *Server) workspaceSymbols(query string) []SymbolInformation {
	query = strings.ToLower(query)
	var out []SymbolInformation
	for _, doc := range s.documents {
		for _, sym := range doc.Analysis.Symbols {
			if sym.Kind == SymbolParameter {
				continue
			}
			if query != "" && !strings.Contains(strings.ToLower(sym.Name), query) {
				continue
			}
			container := ""
			if parent := enclosingSymbol(sym); parent != nil {
				container = parent.Name
			}
			out = append(out, SymbolInformation{
				Name: sym.Name, Kind: sym.Kind, ContainerName: container,
				Location: Location{URI: doc.URI, Range: sym.SelectionRange},
			})
		}
	}
	sort.Slice(out, func(i, j int) bool {
		if out[i].Name != out[j].Name {
			return out[i].Name < out[j].Name
		}
		return out[i].Location.URI < out[j].Location.URI
	})
	return out
}

func (s *Server) prepareRename(doc *Document, pos Position) *PrepareRenameResult {
	occurrence := doc.Analysis.occurrenceAt(pos)
	if occurrence == nil || occurrence.Symbol == nil {
		return nil
	}
	return &PrepareRenameResult{Range: occurrence.Range, Placeholder: occurrence.Symbol.Name}
}

func (s *Server) rename(doc *Document, pos Position, newName string) *WorkspaceEdit {
	if !isValidIdentifier(newName) {
		return nil
	}
	if _, keyword := lexer.GetKeywords()[newName]; keyword {
		return nil
	}
	locations := s.references(doc, pos, true)
	if len(locations) == 0 {
		return nil
	}
	changes := make(map[string][]TextEdit)
	for _, location := range locations {
		changes[location.URI] = append(changes[location.URI], TextEdit{Range: location.Range, NewText: newName})
	}
	return &WorkspaceEdit{Changes: changes}
}

func (s *Server) signatureHelp(doc *Document, pos Position) *SignatureHelp {
	tokens := significantTokens(doc.Tokens)
	openIndex := -1
	var stack []int
	for i, token := range tokens {
		if comparePosition(tokenStart(token), pos) >= 0 {
			break
		}
		switch token.Type {
		case lexer.LPAREN:
			stack = append(stack, i)
		case lexer.RPAREN:
			if len(stack) > 0 {
				stack = stack[:len(stack)-1]
			}
		}
	}
	if len(stack) > 0 {
		openIndex = stack[len(stack)-1]
	}
	if openIndex <= 0 {
		return nil
	}
	calleeToken := tokens[openIndex-1]
	if calleeToken.Type != lexer.IDENT {
		return nil
	}
	if openIndex >= 2 && (tokens[openIndex-2].Type == lexer.FUNCTION || tokens[openIndex-2].Type == lexer.CLASS) {
		return nil
	}
	occurrence := doc.Analysis.occurrenceAt(tokenRange(calleeToken).Start)
	if occurrence == nil || occurrence.Symbol == nil {
		return nil
	}
	target := occurrence.Symbol
	displayName := target.Name
	if target.Kind == SymbolClass {
		if init := doc.Analysis.findMember(target, "__init__", make(map[*Symbol]bool)); init != nil {
			target = init
		}
	}
	if len(target.Params) == 0 {
		return nil
	}
	params := make([]ParameterInformation, 0, len(target.Params))
	labels := make([]string, 0, len(target.Params))
	for i, param := range target.Params {
		if i == 0 && (param.Name == "self" || param.Name == "cls") && (target.Kind == SymbolMethod || target.Kind == SymbolConstructor) {
			continue
		}
		params = append(params, ParameterInformation{Label: param.Label})
		labels = append(labels, param.Label)
	}
	signature := displayName + "(" + strings.Join(labels, ", ") + ")"
	active := 0
	parenDepth, bracketDepth, braceDepth := 1, 0, 0
	for i := openIndex + 1; i < len(tokens); i++ {
		token := tokens[i]
		if comparePosition(tokenStart(token), pos) >= 0 {
			break
		}
		switch token.Type {
		case lexer.LPAREN:
			parenDepth++
		case lexer.RPAREN:
			parenDepth--
		case lexer.LBRACKET:
			bracketDepth++
		case lexer.RBRACKET:
			bracketDepth--
		case lexer.LBRACE:
			braceDepth++
		case lexer.RBRACE:
			braceDepth--
		case lexer.COMMA:
			if parenDepth == 1 && bracketDepth == 0 && braceDepth == 0 {
				active++
			}
		}
	}
	if active >= len(params) {
		active = len(params) - 1
	}
	if active < 0 {
		active = 0
	}
	return &SignatureHelp{
		Signatures: []SignatureInformation{{
			Label: signature, Documentation: target.Doc, Parameters: params,
		}},
		ActiveSignature: 0, ActiveParameter: active,
	}
}

func significantTokens(tokens []lexer.Token) []lexer.Token {
	out := make([]lexer.Token, 0, len(tokens))
	for _, token := range tokens {
		switch token.Type {
		case lexer.NEWLINE, lexer.INDENT, lexer.DEDENT, lexer.EOF, lexer.COMMENT:
			continue
		}
		out = append(out, token)
	}
	return out
}

func (s *Server) foldingRanges(doc *Document) []FoldingRange {
	lines := linesOf(doc.Text)
	var ranges []FoldingRange
	seen := make(map[string]bool)
	add := func(start, end int, kind string) {
		if end <= start {
			return
		}
		key := fmt.Sprintf("%d:%d:%s", start, end, kind)
		if seen[key] {
			return
		}
		seen[key] = true
		ranges = append(ranges, FoldingRange{StartLine: start, EndLine: end, Kind: kind})
	}
	for i, line := range lines {
		if isBlankOrComment(line) {
			continue
		}
		end := blockEndLine(lines, i, lineIndent(line))
		if end > i {
			add(i, end, "region")
		}
	}
	for i := 0; i < len(lines); {
		if !strings.HasPrefix(strings.TrimSpace(lines[i]), "#") {
			i++
			continue
		}
		start := i
		for i+1 < len(lines) && strings.HasPrefix(strings.TrimSpace(lines[i+1]), "#") {
			i++
		}
		add(start, i, "comment")
		i++
	}
	for _, token := range doc.Tokens {
		if !strings.Contains(token.Literal, "\n") {
			continue
		}
		if token.Type == lexer.STRING || token.Type == lexer.FSTRING || token.Type == lexer.BYTES || token.Type == lexer.COMMENT {
			start := token.Line - 1
			end := start + strings.Count(token.Literal, "\n")
			add(start, end, "region")
		}
	}
	sort.Slice(ranges, func(i, j int) bool {
		if ranges[i].StartLine != ranges[j].StartLine {
			return ranges[i].StartLine < ranges[j].StartLine
		}
		return ranges[i].EndLine < ranges[j].EndLine
	})
	return ranges
}

func (s *Server) formatDocument(doc *Document, options FormattingOptions) []TextEdit {
	formatted := formatText(doc.Text, options)
	if formatted == doc.Text {
		return nil
	}
	return []TextEdit{{Range: wholeDocumentRange(doc.Text), NewText: formatted}}
}

func (s *Server) formatRange(doc *Document, requested Range, options FormattingOptions) []TextEdit {
	lines := linesOf(doc.Text)
	if requested.Start.Line < 0 {
		requested.Start.Line = 0
	}
	if requested.End.Line >= len(lines) {
		requested.End.Line = len(lines) - 1
	}
	if requested.Start.Line > requested.End.Line || requested.Start.Line >= len(lines) {
		return nil
	}
	startLine := requested.Start.Line
	endLine := requested.End.Line
	segment := strings.Join(lines[startLine:endLine+1], "\n")
	formatted := formatText(segment, options)
	formatted = strings.TrimSuffix(formatted, "\n")
	if formatted == segment {
		return nil
	}
	return []TextEdit{{
		Range: Range{
			Start: Position{Line: startLine, Character: 0},
			End:   Position{Line: endLine, Character: utf16Length(lines[endLine])},
		},
		NewText: formatted,
	}}
}

func formatText(text string, options FormattingOptions) string {
	tabSize := options.TabSize
	if tabSize <= 0 {
		tabSize = 4
	}
	lines := linesOf(text)
	for i, line := range lines {
		line = strings.TrimRight(line, " \t")
		if options.InsertSpaces {
			leading := 0
			for leading < len(line) && line[leading] == '\t' {
				leading++
			}
			if leading > 0 {
				line = strings.Repeat(" ", leading*tabSize) + line[leading:]
			}
		}
		lines[i] = line
	}
	for len(lines) > 0 && lines[len(lines)-1] == "" {
		lines = lines[:len(lines)-1]
	}
	compacted := make([]string, 0, len(lines))
	blank := 0
	for _, line := range lines {
		if line == "" {
			blank++
			if blank > 2 {
				continue
			}
		} else {
			blank = 0
		}
		compacted = append(compacted, line)
	}
	if len(compacted) == 0 {
		return ""
	}
	return strings.Join(compacted, "\n") + "\n"
}

func tokenAt(doc *Document, pos Position) *lexer.Token {
	var best *lexer.Token
	for i := range doc.Tokens {
		token := &doc.Tokens[i]
		if token.Type == lexer.NEWLINE || token.Type == lexer.INDENT || token.Type == lexer.DEDENT || token.Type == lexer.EOF {
			continue
		}
		if containsPositionInclusive(tokenRange(*token), pos) {
			if best == nil || rangeContains(bestRange(*best), tokenRange(*token)) {
				best = token
			}
		}
	}
	return best
}

func bestRange(token lexer.Token) Range {
	return tokenRange(token)
}

func isValidIdentifier(name string) bool {
	if name == "" {
		return false
	}
	for i, r := range name {
		if i == 0 {
			if r != '_' && !unicode.IsLetter(r) {
				return false
			}
			continue
		}
		if r != '_' && !unicode.IsLetter(r) && !unicode.IsDigit(r) {
			return false
		}
	}
	return true
}

func isIdentifierRune(r rune) bool {
	return r == '_' || unicode.IsLetter(r) || unicode.IsDigit(r)
}
