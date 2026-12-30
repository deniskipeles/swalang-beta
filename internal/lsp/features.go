package lsp

import (
	"fmt"
	"sort"
	"strings"
	"unicode"

	"github.com/deniskipeles/swalang/internal/constants"

	"github.com/deniskipeles/swalang/internal/builtins"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
)

type memberInfo struct {
	Name   string
	Kind   int
	Detail string
}

var genericObjectMembers = []memberInfo{
	{"__init__", CompletionMethod, constants.LSPTextInitializeObject},
	{"__str__", CompletionMethod, constants.LSPTextReturnStringRepresentation},
	{"__repr__", CompletionMethod, constants.LSPTextReturnDeveloperRepresentation},
	{"__len__", CompletionMethod, constants.LSPTextReturnLength},
	{"__getitem__", CompletionMethod, constants.LSPTextIndexObject},
	{"__setitem__", CompletionMethod, constants.LSPTextAssignItem},
	{"__delitem__", CompletionMethod, constants.LSPTextDeleteItem},
	{"__iter__", CompletionMethod, constants.LSPTextReturnIterator},
	{"__next__", CompletionMethod, constants.LSPTextReturnNextItem},
	{"__contains__", CompletionMethod, constants.LSPTextMembershipTest},
	{"__call__", CompletionMethod, constants.LSPTextCallObject},
	{"__eq__", CompletionMethod, constants.LSPTextEqualityComparison},
	{"__hash__", CompletionMethod, constants.LSPTextHashValue},
	{"__enter__", CompletionMethod, constants.LSPTextEnterContextManager},
	{"__exit__", CompletionMethod, constants.LSPTextExitContextManager},
}

var builtinTypeMembers = map[string][]memberInfo{
	"str": {
		{"capitalize", CompletionMethod, constants.LSPTextStrCapitalizeStr},
		{"casefold", CompletionMethod, constants.LSPTextStrCasefoldStr},
		{"center", CompletionMethod, constants.LSPTextStrCenterWidthFillcharStr},
		{"count", CompletionMethod, constants.LSPTextStrCountSubStartEndInt},
		{"encode", CompletionMethod, constants.LSPTextStrEncodeEncodingErrorsBytes},
		{"endswith", CompletionMethod, constants.LSPTextStrEndswithSuffixStartEndBool},
		{"find", CompletionMethod, constants.LSPTextStrFindSubStartEndInt},
		{"format", CompletionMethod, constants.LSPTextStrFormatArgsKwargsStr},
		{"index", CompletionMethod, constants.LSPTextStrIndexSubStartEndInt},
		{"isalnum", CompletionMethod, constants.LSPTextStrIsalnumBool},
		{"isalpha", CompletionMethod, constants.LSPTextStrIsalphaBool},
		{"isdigit", CompletionMethod, constants.LSPTextStrIsdigitBool},
		{"islower", CompletionMethod, constants.LSPTextStrIslowerBool},
		{"isspace", CompletionMethod, constants.LSPTextStrIsspaceBool},
		{"isupper", CompletionMethod, constants.LSPTextStrIsupperBool},
		{"join", CompletionMethod, constants.LSPTextStrJoinIterableStr},
		{"ljust", CompletionMethod, constants.LSPTextStrLjustWidthFillcharStr},
		{"lower", CompletionMethod, constants.LSPTextStrLowerStr},
		{"lstrip", CompletionMethod, constants.LSPTextStrLstripCharsStr},
		{"partition", CompletionMethod, constants.LSPTextStrPartitionSepTuple},
		{"removeprefix", CompletionMethod, constants.LSPTextStrRemoveprefixPrefixStr},
		{"removesuffix", CompletionMethod, constants.LSPTextStrRemovesuffixSuffixStr},
		{"replace", CompletionMethod, constants.LSPTextStrReplaceOldNewCountStr},
		{"rfind", CompletionMethod, constants.LSPTextStrRfindSubStartEndInt},
		{"rindex", CompletionMethod, constants.LSPTextStrRindexSubStartEndInt},
		{"rjust", CompletionMethod, constants.LSPTextStrRjustWidthFillcharStr},
		{"rpartition", CompletionMethod, constants.LSPTextStrRpartitionSepTuple},
		{"rsplit", CompletionMethod, constants.LSPTextStrRsplitSepMaxsplitList},
		{"rstrip", CompletionMethod, constants.LSPTextStrRstripCharsStr},
		{"split", CompletionMethod, constants.LSPTextStrSplitSepMaxsplitList},
		{"splitlines", CompletionMethod, constants.LSPTextStrSplitlinesKeependsList},
		{"startswith", CompletionMethod, constants.LSPTextStrStartswithPrefixStartEndBool},
		{"strip", CompletionMethod, constants.LSPTextStrStripCharsStr},
		{"swapcase", CompletionMethod, constants.LSPTextStrSwapcaseStr},
		{"title", CompletionMethod, constants.LSPTextStrTitleStr},
		{"upper", CompletionMethod, constants.LSPTextStrUpperStr},
		{"zfill", CompletionMethod, constants.LSPTextStrZfillWidthStr},
	},
	"list": {
		{"append", CompletionMethod, constants.LSPTextListAppendValueNone},
		{"clear", CompletionMethod, constants.LSPTextListClearNone},
		{"copy", CompletionMethod, constants.LSPTextListCopyList},
		{"count", CompletionMethod, constants.LSPTextListCountValueInt},
		{"extend", CompletionMethod, constants.LSPTextListExtendIterableNone},
		{"index", CompletionMethod, constants.LSPTextListIndexValueStartStopInt},
		{"insert", CompletionMethod, constants.LSPTextListInsertIndexValueNone},
		{"pop", CompletionMethod, constants.LSPTextListPopIndexValue},
		{"remove", CompletionMethod, constants.LSPTextListRemoveValueNone},
		{"reverse", CompletionMethod, constants.LSPTextListReverseNone},
		{"sort", CompletionMethod, constants.LSPTextListSortKeyNoneReverseFalseNone},
	},
	"tuple": {
		{"count", CompletionMethod, constants.LSPTextTupleCountValueInt},
		{"index", CompletionMethod, constants.LSPTextTupleIndexValueStartStopInt},
	},
	"dict": {
		{"clear", CompletionMethod, constants.LSPTextDictClearNone},
		{"copy", CompletionMethod, constants.LSPTextDictCopyDict},
		{"fromkeys", CompletionMethod, constants.LSPTextDictFromkeysIterableValueDict},
		{"get", CompletionMethod, constants.LSPTextDictGetKeyDefaultValue},
		{"items", CompletionMethod, constants.LSPTextDictItemsView},
		{"keys", CompletionMethod, constants.LSPTextDictKeysView},
		{"pop", CompletionMethod, constants.LSPTextDictPopKeyDefaultValue},
		{"popitem", CompletionMethod, constants.LSPTextDictPopitemTuple},
		{"setdefault", CompletionMethod, constants.LSPTextDictSetdefaultKeyDefaultValue},
		{"update", CompletionMethod, constants.LSPTextDictUpdateOtherNone},
		{"values", CompletionMethod, constants.LSPTextDictValuesView},
	},
	"set": {
		{"add", CompletionMethod, constants.LSPTextSetAddValueNone},
		{"clear", CompletionMethod, constants.LSPTextSetClearNone},
		{"copy", CompletionMethod, constants.LSPTextSetCopySet},
		{"difference", CompletionMethod, constants.LSPTextSetDifferenceOthersSet},
		{"discard", CompletionMethod, constants.LSPTextSetDiscardValueNone},
		{"intersection", CompletionMethod, constants.LSPTextSetIntersectionOthersSet},
		{"isdisjoint", CompletionMethod, constants.LSPTextSetIsdisjointOtherBool},
		{"issubset", CompletionMethod, constants.LSPTextSetIssubsetOtherBool},
		{"issuperset", CompletionMethod, constants.LSPTextSetIssupersetOtherBool},
		{"pop", CompletionMethod, constants.LSPTextSetPopValue},
		{"remove", CompletionMethod, constants.LSPTextSetRemoveValueNone},
		{"symmetric_difference", CompletionMethod, constants.LSPTextSetSymmetricDifferenceOtherSet},
		{"union", CompletionMethod, constants.LSPTextSetUnionOthersSet},
		{"update", CompletionMethod, constants.LSPTextSetUpdateOthersNone},
	},
	"int": {
		{"bit_length", CompletionMethod, constants.LSPTextIntBitLengthInt},
		{"conjugate", CompletionMethod, constants.LSPTextIntConjugateInt},
		{"to_bytes", CompletionMethod, constants.LSPTextIntToBytesLengthByteorderSignedBytes},
	},
	"float": {
		{"as_integer_ratio", CompletionMethod, constants.LSPTextFloatAsIntegerRatioTuple},
		{"conjugate", CompletionMethod, constants.LSPTextFloatConjugateFloat},
		{"is_integer", CompletionMethod, constants.LSPTextFloatIsIntegerBool},
	},
	"bytes": {
		{"decode", CompletionMethod, constants.LSPTextBytesDecodeEncodingErrorsStr},
		{"hex", CompletionMethod, constants.LSPTextBytesHexStr},
		{"split", CompletionMethod, constants.LSPTextBytesSplitSepMaxsplitList},
		{"strip", CompletionMethod, constants.LSPTextBytesStripCharsBytes},
	},
	"file": {
		{"close", CompletionMethod, constants.LSPTextFileCloseNone},
		{"flush", CompletionMethod, constants.LSPTextFileFlushNone},
		{"read", CompletionMethod, constants.LSPTextFileReadSizeStr},
		{"readline", CompletionMethod, constants.LSPTextFileReadlineSizeStr},
		{"readlines", CompletionMethod, constants.LSPTextFileReadlinesHintList},
		{"seek", CompletionMethod, constants.LSPTextFileSeekOffsetWhenceInt},
		{"tell", CompletionMethod, constants.LSPTextFileTellInt},
		{"write", CompletionMethod, constants.LSPTextFileWriteTextInt},
		{"writelines", CompletionMethod, constants.LSPTextFileWritelinesLinesNone},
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
		if module := s.importedModule(receiver, doc, scope); module != "" {
			for _, export := range s.moduleExports(module, doc) {
				add(CompletionItem{
					Label: export.Name, Kind: export.Kind,
					Detail: export.Detail, SortText: "0" + export.Name,
				})
			}
			return completionList(items, prefix)
		}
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
		importCtx := importContext(doc.Text, pos)
		if importCtx.mode == importCompletionModules {
			for _, name := range moduleNames(s.moduleRoots(doc)) {
				add(CompletionItem{
					Label: name, Kind: CompletionModule,
					Detail: constants.LSPTextStdlibModule, SortText: "0" + name,
				})
			}
			return completionList(items, prefix)
		}
		if importCtx.mode == importCompletionNames {
			for _, export := range s.moduleExports(importCtx.module, doc) {
				add(CompletionItem{
					Label: export.Name, Kind: export.Kind,
					Detail: export.Detail, SortText: "0" + export.Name,
				})
			}
			return completionList(items, prefix)
		}
		for name, sym := range doc.Analysis.visibleSymbols(pos) {
			add(CompletionItem{
				Label: name, Kind: completionKind(sym.Kind),
				Detail: sym.Detail, SortText: "0" + name,
			})
		}
		for name := range builtins.Builtins {
			add(CompletionItem{Label: name, Kind: CompletionFunction, Detail: constants.LSPTextBuiltInFunction, SortText: "1" + name})
		}
		for name := range object.BuiltinExceptionClasses {
			add(CompletionItem{Label: name, Kind: CompletionClass, Detail: constants.LSPTextBuiltInException, SortText: "1" + name})
		}
		for keyword := range lexer.GetKeywords() {
			add(CompletionItem{Label: keyword, Kind: CompletionKeyword, Detail: "keyword", SortText: "2" + keyword})
		}
		for _, snippet := range snippetCompletions() {
			add(snippet)
		}
	}

	return completionList(items, prefix)
}

func completionList(items map[string]CompletionItem, prefix string) CompletionList {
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

// snippetCompletions returns LSP snippets in the keyword set of this build.
// InsertTextFormat 2 tells clients to expand ${1:...} placeholders.
func snippetCompletions() []CompletionItem {
	def := constants.LexerKeywordDef
	class := constants.LexerKeywordClass
	ifKw := constants.LexerKeywordIf
	elifKw := constants.LexerKeywordElif
	elseKw := constants.LexerKeywordElse
	forKw := constants.LexerKeywordFor
	inKw := constants.LexerKeywordIn
	whileKw := constants.LexerKeywordWhile
	tryKw := constants.LexerKeywordTry
	exceptKw := constants.LexerKeywordExcept
	finallyKw := constants.LexerKeywordFinally
	withKw := constants.LexerKeywordWith
	importKw := constants.LexerKeywordImport
	fromKw := constants.LexerKeywordFrom
	asKw := constants.LexerKeywordAs
	asyncKw := constants.LexerKeywordAsync

	return []CompletionItem{
		{
			Label: def, Kind: CompletionSnippet, Detail: "function", SortText: "3" + def,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:name}(${2:args}):\n\t$0", def),
		},
		{
			Label: class, Kind: CompletionSnippet, Detail: "class with constructor", SortText: "3" + class,
			InsertTextFormat: 2,
			InsertText:       fmt.Sprintf("%s ${1:Name}(${2:object}):\n\t%s %s(%s, ${3:args}):\n\t\t$0", class, def, constants.DunderInit, constants.Self),
		},
		{
			Label: ifKw, Kind: CompletionSnippet, Detail: "if/elif/else block", SortText: "3" + ifKw,
			InsertTextFormat: 2,
			InsertText:       fmt.Sprintf("%s ${1:condition}:\n\t$2\n%s ${3:other}:\n\t$4\n%s:\n\t$0", ifKw, elifKw, elseKw),
		},
		{
			Label: forKw, Kind: CompletionSnippet, Detail: "for loop", SortText: "3" + forKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:item} %s ${2:items}:\n\t$0", forKw, inKw),
		},
		{
			Label: whileKw, Kind: CompletionSnippet, Detail: "while loop", SortText: "3" + whileKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:condition}:\n\t$0", whileKw),
		},
		{
			Label: tryKw, Kind: CompletionSnippet, Detail: "try/except/finally block", SortText: "3" + tryKw,
			InsertTextFormat: 2,
			InsertText:       fmt.Sprintf("%s:\n\t$1\n%s ${2:Exception} %s ${3:error}:\n\t$4\n%s:\n\t$0", tryKw, exceptKw, asKw, finallyKw),
		},
		{
			Label: withKw, Kind: CompletionSnippet, Detail: "context manager", SortText: "3" + withKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:open(path, \"r\")} %s ${2:handle}:\n\t$0", withKw, asKw),
		},
		{
			Label: importKw, Kind: CompletionSnippet, Detail: "import module", SortText: "3" + importKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:module}", importKw),
		},
		{
			Label: fromKw, Kind: CompletionSnippet, Detail: "from module import name", SortText: "3" + fromKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s ${1:module} %s ${2:name}", fromKw, importKw),
		},
		{
			Label: asyncKw, Kind: CompletionSnippet, Detail: "async function", SortText: "3" + asyncKw,
			InsertTextFormat: 2, InsertText: fmt.Sprintf("%s %s ${1:name}(${2:args}):\n\t$0", asyncKw, def),
		},
		{
			Label: "main", Kind: CompletionSnippet, Detail: "main guard", SortText: "3main",
			InsertTextFormat: 2,
			InsertText:       fmt.Sprintf("%s %s == \"%s\":\n\t$0", ifKw, constants.DunderName, constants.DunderMain),
		},
	}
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
			detail := constants.LSPTextAttribute + occurrence.Name + "`"
			if occurrence.ReceiverType != "" {
				detail += constants.LSPTextOf + occurrence.ReceiverType + "`"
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
		return &Hover{Contents: MarkupContent{Kind: "markdown", Value: constants.LSPTextSwalangKeyword + token.Literal + "`"}, Range: &r}
	}
	if _, ok := builtins.Builtins[token.Literal]; ok {
		r := tokenRange(*token)
		return &Hover{Contents: MarkupContent{Kind: "markdown", Value: constants.LSPTextBuiltInFunction2 + token.Literal + "`"}, Range: &r}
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
		b.WriteString(constants.LSPTextInstanceOf2)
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
