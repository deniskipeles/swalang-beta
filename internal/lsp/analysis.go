package lsp

import (
	"reflect"
	"sort"
	"strings"

	"github.com/deniskipeles/swalang/internal/constants"

	"github.com/deniskipeles/swalang/internal/ast"
	"github.com/deniskipeles/swalang/internal/builtins"
	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/object"
)

const SymbolParameter = 27

type ScopeKind int

const (
	ScopeModule ScopeKind = iota
	ScopeFunction
	ScopeClass
	ScopeComprehension
)

type Scope struct {
	Range    Range
	Parent   *Scope
	Children []*Scope
	Symbols  map[string]*Symbol
	Kind     ScopeKind
	Owner    *Symbol
}

type ParameterInfo struct {
	Name    string
	Label   string
	Detail  string
	Default string
}

type Symbol struct {
	Name           string
	Kind           int
	Range          Range
	SelectionRange Range
	Detail         string
	Doc            string
	Scope          *Scope
	Members        map[string]*Symbol
	Params         []ParameterInfo
	Bases          []string
	InferredType   string
	InferredClass  *Symbol
	Module         string
}

type Occurrence struct {
	Name           string
	Range          Range
	Symbol         *Symbol
	Scope          *Scope
	IsDeclaration  bool
	Attribute      bool
	ReceiverExpr   string
	ReceiverType   string
	ReceiverSymbol *Symbol
}

type Analysis struct {
	Root              *Scope
	Scopes            []*Scope
	Symbols           []*Symbol
	Occurrences       []*Occurrence
	Tokens            []lexer.Token
	Program           *ast.Program
	ByName            map[string][]*Symbol
	Classes           map[string][]*Symbol
	StaticDiagnostics []Diagnostic
	Undefined         []Diagnostic
	HasStarImport     bool
}

func analyze(text string, program *ast.Program, tokens []lexer.Token) *Analysis {
	a := &Analysis{
		Tokens:  tokens,
		Program: program,
		ByName:  make(map[string][]*Symbol),
		Classes: make(map[string][]*Symbol),
	}
	w := &analyzer{
		a:     a,
		lines: linesOf(text),
	}
	root := &Scope{
		Range:   wholeDocumentRange(text),
		Symbols: make(map[string]*Symbol),
		Kind:    ScopeModule,
	}
	a.Root = root
	a.Scopes = append(a.Scopes, root)
	if program != nil {
		w.walkStatements(program.Statements, root)
	}
	a.finalize()
	a.findUndefined()
	return a
}

type analyzer struct {
	a             *Analysis
	lines         []string
	currentClass  *Symbol
	functionDepth int
	loopDepth     int
	asyncDepth    int
	exceptDepth   int
}

func (a *Analysis) newScope(r Range, parent *Scope, kind ScopeKind, owner *Symbol) *Scope {
	s := &Scope{Range: r, Parent: parent, Symbols: make(map[string]*Symbol), Kind: kind, Owner: owner}
	a.Scopes = append(a.Scopes, s)
	if parent != nil {
		parent.Children = append(parent.Children, s)
	}
	return s
}

func (a *Analysis) addSymbol(s *Symbol) {
	a.Symbols = append(a.Symbols, s)
	a.ByName[s.Name] = append(a.ByName[s.Name], s)
	if s.Kind == SymbolClass {
		a.Classes[s.Name] = append(a.Classes[s.Name], s)
	}
}

func (a *Analysis) addOccurrence(o *Occurrence) {
	a.Occurrences = append(a.Occurrences, o)
}

func (w *analyzer) define(name string, kind int, tok lexer.Token, scope *Scope, detail, doc string) *Symbol {
	sel := w.rangeFor(tok)
	endChar := sel.End.Character
	if sel.Start.Line >= 0 && sel.Start.Line < len(w.lines) {
		endChar = utf16Length(w.lines[sel.Start.Line])
	}
	s := &Symbol{
		Name: name, Kind: kind,
		Range:          Range{Start: sel.Start, End: Position{Line: sel.Start.Line, Character: endChar}},
		SelectionRange: sel,
		Detail:         detail,
		Doc:            doc,
		Scope:          scope,
	}
	scope.Symbols[name] = s
	w.a.addSymbol(s)
	w.a.addOccurrence(&Occurrence{Name: name, Range: sel, Symbol: s, Scope: scope, IsDeclaration: true})
	return s
}

func (w *analyzer) rangeFor(tok lexer.Token) Range {
	r := tokenRange(tok)
	line := tok.Line - 1
	if line < 0 || line >= len(w.lines) || tok.Literal == "" {
		return r
	}
	literal := tok.Literal
	if idx := strings.IndexByte(literal, '\n'); idx >= 0 {
		literal = literal[:idx]
	}
	lineStr := w.lines[line]
	word := len(literal) > 0 && (literal[0] == '_' || (literal[0] >= 'a' && literal[0] <= 'z') || (literal[0] >= 'A' && literal[0] <= 'Z'))
	best, fallback := -1, -1
	fallbackDistance := 0
	for start := 0; start <= len(lineStr); {
		idx := strings.Index(lineStr[start:], literal)
		if idx < 0 {
			break
		}
		candidate := start + idx
		start = candidate + len(literal)
		if word && !wordBoundary(lineStr, candidate, len(literal)) {
			continue
		}
		distance := absInt(candidate - r.Start.Character)
		if fallback < 0 || distance < fallbackDistance {
			fallback, fallbackDistance = candidate, distance
		}
		if candidate >= r.Start.Character-1 {
			best = candidate
			break
		}
	}
	if best < 0 {
		best = fallback
	}
	if best >= 0 {
		r.Start.Character = best
		r.End.Character = best + utf16Length(literal)
	}
	return r
}

func wordBoundary(line string, start, length int) bool {
	if start > 0 && isIdentifierByte(line[start-1]) {
		return false
	}
	end := start + length
	if end < len(line) && isIdentifierByte(line[end]) {
		return false
	}
	return true
}

func isIdentifierByte(b byte) bool {
	return b == '_' || (b >= 'a' && b <= 'z') || (b >= 'A' && b <= 'Z') || (b >= '0' && b <= '9')
}

func absInt(n int) int {
	if n < 0 {
		return -n
	}
	return n
}

func (w *analyzer) use(ident *ast.Identifier, scope *Scope) {
	if ident == nil {
		return
	}
	w.a.addOccurrence(&Occurrence{Name: ident.Value, Range: w.rangeFor(ident.Token), Scope: scope})
}

func (w *analyzer) attribute(ident *ast.Identifier, left ast.Expression, scope *Scope, declaration bool, symbol *Symbol) {
	if ident == nil {
		return
	}
	recvType, recvSymbol := w.inferReceiver(left, scope)
	o := &Occurrence{
		Name: ident.Value, Range: w.rangeFor(ident.Token), Scope: scope,
		IsDeclaration: declaration, Attribute: true,
		ReceiverExpr: exprString(left), ReceiverType: recvType, ReceiverSymbol: recvSymbol,
		Symbol: symbol,
	}
	w.a.addOccurrence(o)
}

func (w *analyzer) walkStatements(stmts []ast.Statement, scope *Scope) {
	for _, stmt := range stmts {
		w.walkStatement(stmt, scope)
	}
}

func (w *analyzer) walkStatement(stmt ast.Statement, scope *Scope) {
	if stmt == nil {
		return
	}
	value := reflect.ValueOf(stmt)
	if value.Kind() == reflect.Ptr && value.IsNil() {
		return
	}
	switch s := stmt.(type) {
	case *ast.ExpressionStatement:
		w.walkExpr(s.Expression, scope)
	case *ast.ClassStatement:
		w.walkClass(s, scope)
	case *ast.AssignStatement:
		w.walkAssignment(s, scope)
	case *ast.LetStatement:
		if fn, ok := s.Value.(*ast.FunctionLiteral); ok && s.Name != nil {
			w.walkFunctionWithName(fn, scope, s.Name)
			return
		}
		w.walkExpr(s.Value, scope)
		if s.Name != nil {
			sym := w.define(s.Name.Value, SymbolVariable, s.Name.Token, scope, "variable", "")
			w.inferSymbol(sym, s.Value, scope)
		}
	case *ast.ReturnStatement:
		if w.functionDepth == 0 {
			w.staticDiag(s.Token, "return-outside-function", constants.LSPTextReturnOutsideFunction, SeverityError)
		}
		w.walkExpr(s.ReturnValue, scope)
	case *ast.AssertStatement:
		w.walkExpr(s.Condition, scope)
		w.walkExpr(s.Message, scope)
	case *ast.DelStatement:
		w.walkExpr(s.Target, scope)
	case *ast.GlobalStatement:
		for _, name := range s.Names {
			w.use(name, scope)
		}
	case *ast.IfStatement:
		w.walkExpr(s.Condition, scope)
		w.walkBlock(s.Consequence, scope)
		for _, elif := range s.ElifBlocks {
			w.walkExpr(elif.Condition, scope)
			w.walkBlock(elif.Consequence, scope)
		}
		w.walkBlock(s.Alternative, scope)
	case *ast.WhileStatement:
		w.walkExpr(s.Condition, scope)
		w.loopDepth++
		w.walkBlock(s.Body, scope)
		w.loopDepth--
	case *ast.ForStatement:
		w.walkExpr(s.Iterable, scope)
		itemType := w.inferIterable(s.Iterable, scope)
		if s.Variable != nil {
			sym := w.define(s.Variable.Value, SymbolVariable, s.Variable.Token, scope, constants.LSPTextLoopVariable, "")
			sym.InferredType = itemType
		}
		for _, variable := range s.Variables {
			sym := w.define(variable.Value, SymbolVariable, variable.Token, scope, constants.LSPTextLoopVariable, "")
			sym.InferredType = itemType
		}
		w.loopDepth++
		w.walkBlock(s.Body, scope)
		w.loopDepth--
	case *ast.BreakStatement:
		if w.loopDepth == 0 {
			w.staticDiag(s.Token, "break-outside-loop", constants.LSPTextBreakOutsideLoop, SeverityError)
		}
	case *ast.ContinueStatement:
		if w.loopDepth == 0 {
			w.staticDiag(s.Token, "continue-outside-loop", constants.LSPTextContinueOutsideLoop, SeverityError)
		}
	case *ast.WithStatement:
		w.walkExpr(s.ContextManager, scope)
		if s.TargetVariable != nil {
			w.define(s.TargetVariable.Value, SymbolVariable, s.TargetVariable.Token, scope, constants.LSPTextContextVariable, "")
		}
		w.walkBlock(s.Body, scope)
	case *ast.TryStatement:
		w.walkBlock(s.Body, scope)
		for _, handler := range s.Handlers {
			w.walkExpr(handler.Type, scope)
			if handler.Var != nil {
				w.define(handler.Var.Value, SymbolVariable, handler.Var.Token, scope, "exception", "")
			}
			w.exceptDepth++
			w.walkBlock(handler.Body, scope)
			w.exceptDepth--
		}
		w.walkBlock(s.Finally, scope)
	case *ast.RaiseStatement:
		if s.Exception == nil && w.exceptDepth == 0 {
			w.staticDiag(s.Token, "bare-raise-outside-except", constants.LSPTextNoActiveExceptionToReRaise, SeverityError)
		}
		w.walkExpr(s.Exception, scope)
	case *ast.ImportStatement:
		if s.Name != nil {
			name := s.Name.Value
			tok := s.Name.Token
			if s.Alias != nil {
				name = s.Alias.Value
				tok = s.Alias.Token
			}
			sym := w.define(name, SymbolModule, tok, scope, "module", "")
			sym.Module = s.Name.Value
		}
	case *ast.FromImportStatement:
		if s.ImportAll {
			w.a.HasStarImport = true
		}
		for _, pair := range s.Names {
			if pair.OriginalName == nil {
				continue
			}
			name := pair.OriginalName.Value
			tok := pair.OriginalName.Token
			if pair.Alias != nil {
				name = pair.Alias.Value
				tok = pair.Alias.Token
			}
			w.define(name, SymbolVariable, tok, scope, constants.LSPTextImportedName, "")
		}
	case *ast.BlockStatement:
		w.walkBlock(s, scope)
	}
}

func (w *analyzer) walkBlock(block *ast.BlockStatement, scope *Scope) {
	if block != nil {
		w.walkStatements(block.Statements, scope)
	}
}

func (w *analyzer) walkAssignment(s *ast.AssignStatement, scope *Scope) {
	if ident, ok := s.Target.(*ast.Identifier); ok {
		if fn, ok := s.Value.(*ast.FunctionLiteral); ok {
			w.walkFunctionWithName(fn, scope, ident)
			return
		}
	}
	w.walkExpr(s.Value, scope)
	w.defineTarget(s.Target, s.Value, scope)
}

func (w *analyzer) defineTarget(target ast.Expression, value ast.Expression, scope *Scope) {
	switch t := target.(type) {
	case *ast.Identifier:
		sym := w.define(t.Value, SymbolVariable, t.Token, scope, "variable", "")
		w.inferSymbol(sym, value, scope)
	case *ast.TupleLiteral:
		var elements []ast.Expression
		if tuple, ok := value.(*ast.TupleLiteral); ok {
			elements = tuple.Elements
		}
		for i, element := range t.Elements {
			var elementValue ast.Expression
			if i < len(elements) {
				elementValue = elements[i]
			}
			w.defineTarget(element, elementValue, scope)
		}
	case *ast.ListLiteral:
		var elements []ast.Expression
		if list, ok := value.(*ast.ListLiteral); ok {
			elements = list.Elements
		}
		for i, element := range t.Elements {
			var elementValue ast.Expression
			if i < len(elements) {
				elementValue = elements[i]
			}
			w.defineTarget(element, elementValue, scope)
		}
	case *ast.DotExpression:
		w.walkExpr(t.Left, scope)
		if w.currentClass != nil && isSelfExpression(t.Left) {
			sel := w.rangeFor(t.Identifier.Token)
			endChar := sel.End.Character
			if sel.Start.Line >= 0 && sel.Start.Line < len(w.lines) {
				endChar = utf16Length(w.lines[sel.Start.Line])
			}
			field := &Symbol{
				Name: t.Identifier.Value, Kind: SymbolField,
				Range:          Range{Start: sel.Start, End: Position{Line: sel.Start.Line, Character: endChar}},
				SelectionRange: sel,
				Detail:         "field",
				Scope:          scope,
			}
			w.currentClass.Members[field.Name] = field
			w.a.addSymbol(field)
			w.attribute(t.Identifier, t.Left, scope, true, field)
		} else {
			w.attribute(t.Identifier, t.Left, scope, true, nil)
		}
	case *ast.IndexExpression:
		w.walkExpr(t.Left, scope)
		w.walkExpr(t.Index, scope)
	default:
		w.walkExpr(target, scope)
	}
}

func (w *analyzer) walkExpr(expr ast.Expression, scope *Scope) {
	if expr == nil {
		return
	}
	switch e := expr.(type) {
	case *ast.Identifier:
		w.use(e, scope)
	case *ast.FunctionLiteral:
		w.walkFunction(e, scope)
	case *ast.LambdaLiteral:
		w.walkLambda(e, scope)
	case *ast.DotExpression:
		w.walkExpr(e.Left, scope)
		w.attribute(e.Identifier, e.Left, scope, false, nil)
	case *ast.CallExpression:
		w.walkExpr(e.Function, scope)
		for _, arg := range e.Arguments {
			w.walkExpr(arg, scope)
		}
	case *ast.ListLiteral:
		for _, element := range e.Elements {
			w.walkExpr(element, scope)
		}
	case *ast.TupleLiteral:
		for _, element := range e.Elements {
			w.walkExpr(element, scope)
		}
	case *ast.SetLiteral:
		for _, element := range e.Elements {
			w.walkExpr(element, scope)
		}
	case *ast.DictLiteral:
		for key, value := range e.Pairs {
			w.walkExpr(key, scope)
			w.walkExpr(value, scope)
		}
	case *ast.IndexExpression:
		w.walkExpr(e.Left, scope)
		w.walkExpr(e.Index, scope)
	case *ast.SliceExpression:
		w.walkExpr(e.Left, scope)
		w.walkExpr(e.Start, scope)
		w.walkExpr(e.Stop, scope)
		w.walkExpr(e.Step, scope)
	case *ast.PrefixExpression:
		w.walkExpr(e.Right, scope)
	case *ast.InfixExpression:
		w.walkExpr(e.Left, scope)
		w.walkExpr(e.Right, scope)
	case *ast.TernaryExpression:
		w.walkExpr(e.Condition, scope)
		w.walkExpr(e.ValueIfTrue, scope)
		w.walkExpr(e.ValueIfFalse, scope)
	case *ast.AwaitExpression:
		if w.asyncDepth == 0 {
			w.staticDiag(e.Token, "await-outside-async", constants.LSPTextAwaitOutsideAsyncFunction, SeverityError)
		}
		w.walkExpr(e.Expression, scope)
	case *ast.YieldExpression:
		if w.functionDepth == 0 {
			w.staticDiag(e.Token, "yield-outside-function", constants.LSPTextYieldOutsideFunction, SeverityError)
		}
		w.walkExpr(e.Value, scope)
	case *ast.KeywordArgument:
		w.walkExpr(e.Value, scope)
	case *ast.StarredArgument:
		w.walkExpr(e.Value, scope)
	case *ast.ListComprehension:
		w.walkExpr(e.Iterable, scope)
		comp := w.a.newScope(w.rangeFor(e.Token), scope, ScopeComprehension, nil)
		itemType := w.inferIterable(e.Iterable, scope)
		if e.Variable != nil {
			sym := w.define(e.Variable.Value, SymbolVariable, e.Variable.Token, comp, constants.LSPTextLoopVariable, "")
			sym.InferredType = itemType
		}
		w.walkExpr(e.Condition, comp)
		w.walkExpr(e.Element, comp)
	case *ast.SetComprehension:
		w.walkExpr(e.Iterable, scope)
		comp := w.a.newScope(w.rangeFor(e.Token), scope, ScopeComprehension, nil)
		itemType := w.inferIterable(e.Iterable, scope)
		if e.Variable != nil {
			sym := w.define(e.Variable.Value, SymbolVariable, e.Variable.Token, comp, constants.LSPTextLoopVariable, "")
			sym.InferredType = itemType
		}
		w.walkExpr(e.Condition, comp)
		w.walkExpr(e.Element, comp)
	case *ast.AssignStatement:
		w.walkAssignment(e, scope)
	}
}

func (w *analyzer) walkFunction(fl *ast.FunctionLiteral, scope *Scope) {
	w.walkFunctionWithName(fl, scope, fl.Name)
}

func (w *analyzer) walkFunctionWithName(fl *ast.FunctionLiteral, scope *Scope, name *ast.Identifier) {
	for _, decorator := range fl.Decorators {
		w.walkExpr(decorator, scope)
	}
	var sym *Symbol
	if name != nil {
		kind := SymbolFunction
		if scope.Kind == ScopeClass {
			kind = SymbolMethod
			if name.Value == "__init__" {
				kind = SymbolConstructor
			}
		}
		sym = w.define(name.Value, kind, name.Token, scope, "", "")
		sym.Params = parametersFor(fl)
		sym.Detail = functionDetail(name.Value, sym.Params)
		sym.Doc = docstringFor(fl.Body)
		sym.Range = w.blockRange(fl.Token.Line)
	}
	fscope := w.a.newScope(w.blockRange(fl.Token.Line), scope, ScopeFunction, sym)
	for _, param := range fl.Parameters {
		if param.Name != nil {
			ps := w.define(param.Name.Value, SymbolParameter, param.Name.Token, fscope, "parameter", "")
			_ = ps
		}
	}
	if fl.VarArgParam != nil {
		w.define(fl.VarArgParam.Value, SymbolParameter, fl.VarArgParam.Token, fscope, "parameter", "")
	}
	if fl.KwArgParam != nil {
		w.define(fl.KwArgParam.Value, SymbolParameter, fl.KwArgParam.Token, fscope, "parameter", "")
	}
	oldFunction, oldLoop, oldAsync := w.functionDepth, w.loopDepth, w.asyncDepth
	w.functionDepth++
	w.loopDepth = 0
	if fl.IsAsync {
		w.asyncDepth++
	} else {
		w.asyncDepth = 0
	}
	w.walkBlock(fl.Body, fscope)
	w.functionDepth, w.loopDepth, w.asyncDepth = oldFunction, oldLoop, oldAsync
}

func (w *analyzer) walkLambda(ll *ast.LambdaLiteral, scope *Scope) {
	lscope := w.a.newScope(w.rangeFor(ll.Token), scope, ScopeFunction, nil)
	for _, param := range ll.Parameters {
		if param.Name != nil {
			w.define(param.Name.Value, SymbolParameter, param.Name.Token, lscope, "parameter", "")
		}
	}
	oldFunction, oldLoop := w.functionDepth, w.loopDepth
	w.functionDepth++
	w.loopDepth = 0
	w.walkExpr(ll.Body, lscope)
	w.functionDepth, w.loopDepth = oldFunction, oldLoop
}

func (w *analyzer) walkClass(cs *ast.ClassStatement, scope *Scope) {
	for _, decorator := range cs.Decorators {
		w.walkExpr(decorator, scope)
	}
	var sym *Symbol
	if cs.Name != nil {
		sym = w.define(cs.Name.Value, SymbolClass, cs.Name.Token, scope, "class", docstringFor(cs.Body))
		sym.Detail = constants.AstClassStatementClassKeyword + cs.Name.Value
		sym.Range = w.blockRange(cs.Token.Line)
		for _, base := range cs.Superclasses {
			sym.Bases = append(sym.Bases, base.String())
			w.walkExpr(base, scope)
		}
	}
	cscope := w.a.newScope(w.blockRange(cs.Token.Line), scope, ScopeClass, sym)
	if sym != nil {
		sym.Members = cscope.Symbols
	}
	oldClass := w.currentClass
	w.currentClass = sym
	w.walkBlock(cs.Body, cscope)
	w.currentClass = oldClass
}

func (w *analyzer) blockRange(headerLine int) Range {
	line := headerLine - 1
	if line < 0 {
		line = 0
	}
	indent := 0
	if line < len(w.lines) {
		indent = lineIndent(w.lines[line])
	}
	end := blockEndLine(w.lines, line, indent)
	endChar := 0
	if end >= 0 && end < len(w.lines) {
		endChar = utf16Length(w.lines[end])
	}
	return Range{Start: Position{Line: line, Character: 0}, End: Position{Line: end, Character: endChar}}
}

func (w *analyzer) staticDiag(tok lexer.Token, code, message string, severity int) {
	w.a.StaticDiagnostics = append(w.a.StaticDiagnostics, Diagnostic{
		Range: w.rangeFor(tok), Severity: severity, Code: code, Source: "swalang", Message: message,
	})
}

func (w *analyzer) inferSymbol(sym *Symbol, value ast.Expression, scope *Scope) {
	if sym == nil || value == nil {
		return
	}
	sym.InferredType, sym.InferredClass = w.inferExpr(value, scope)
	if sym.InferredClass != nil {
		sym.Detail = constants.LSPTextInstanceOf + sym.InferredClass.Name
	} else if sym.InferredType != "" {
		sym.Detail = sym.InferredType
	}
}

func (w *analyzer) inferExpr(expr ast.Expression, scope *Scope) (string, *Symbol) {
	switch e := expr.(type) {
	case *ast.StringLiteral:
		return "str", nil
	case *ast.IntegerLiteral:
		return "int", nil
	case *ast.FloatLiteral:
		return "float", nil
	case *ast.BooleanLiteral:
		return "bool", nil
	case *ast.BytesLiteral:
		return "bytes", nil
	case *ast.NilLiteral:
		return constants.BuiltinsNoneType, nil
	case *ast.ListLiteral:
		return "list", nil
	case *ast.TupleLiteral:
		return "tuple", nil
	case *ast.DictLiteral:
		return "dict", nil
	case *ast.SetLiteral:
		return "set", nil
	case *ast.LambdaLiteral, *ast.FunctionLiteral:
		return "function", nil
	case *ast.Identifier:
		if sym := w.a.resolve(e.Value, scope); sym != nil {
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
	case *ast.CallExpression:
		name := exprString(e.Function)
		switch name {
		case "str", "int", "float", "bool", "list", "dict", "set", "tuple", "bytes":
			return name, nil
		}
		if ident, ok := e.Function.(*ast.Identifier); ok {
			if sym := w.a.resolve(ident.Value, scope); sym != nil && sym.Kind == SymbolClass {
				return sym.Name, sym
			}
		}
		if sym := w.a.resolve(name, scope); sym != nil && sym.Kind == SymbolClass {
			return sym.Name, sym
		}
	}
	return "", nil
}

func (w *analyzer) inferIterable(expr ast.Expression, scope *Scope) string {
	switch e := expr.(type) {
	case *ast.StringLiteral:
		return "str"
	case *ast.ListLiteral:
		if len(e.Elements) > 0 {
			t, _ := w.inferExpr(e.Elements[0], scope)
			return t
		}
		return ""
	case *ast.TupleLiteral:
		if len(e.Elements) > 0 {
			t, _ := w.inferExpr(e.Elements[0], scope)
			return t
		}
		return ""
	case *ast.CallExpression:
		switch exprString(e.Function) {
		case "range":
			return "int"
		case "enumerate":
			return "tuple"
		case "zip":
			return "tuple"
		case "list", "tuple", "sorted", "reversed":
			return ""
		}
	}
	return ""
}

func (w *analyzer) inferReceiver(expr ast.Expression, scope *Scope) (string, *Symbol) {
	if expr == nil {
		return "", nil
	}
	if isSelfExpression(expr) {
		if w.currentClass != nil {
			return w.currentClass.Name, w.currentClass
		}
	}
	switch e := expr.(type) {
	case *ast.Identifier:
		if sym := w.a.resolve(e.Value, scope); sym != nil {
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
	case *ast.CallExpression:
		return w.inferExpr(e, scope)
	case *ast.StringLiteral:
		return "str", nil
	case *ast.IntegerLiteral:
		return "int", nil
	case *ast.FloatLiteral:
		return "float", nil
	case *ast.ListLiteral:
		return "list", nil
	case *ast.DictLiteral:
		return "dict", nil
	case *ast.SetLiteral:
		return "set", nil
	case *ast.TupleLiteral:
		return "tuple", nil
	}
	return "", nil
}

func (a *Analysis) resolve(name string, scope *Scope) *Symbol {
	for s := scope; s != nil; s = s.Parent {
		if sym := s.Symbols[name]; sym != nil {
			return sym
		}
	}
	return nil
}

func (a *Analysis) findClass(name string) *Symbol {
	classes := a.Classes[name]
	if len(classes) == 0 {
		return nil
	}
	return classes[0]
}

func (a *Analysis) findMember(class *Symbol, name string, seen map[*Symbol]bool) *Symbol {
	if class == nil || seen[class] {
		return nil
	}
	seen[class] = true
	if class.Members != nil {
		if member := class.Members[name]; member != nil {
			return member
		}
	}
	for _, baseName := range class.Bases {
		if base := a.findClass(baseName); base != nil {
			if member := a.findMember(base, name, seen); member != nil {
				return member
			}
		}
	}
	return nil
}

func (a *Analysis) finalize() {
	for _, occurrence := range a.Occurrences {
		if occurrence.IsDeclaration {
			continue
		}
		if occurrence.Attribute {
			if occurrence.ReceiverSymbol != nil {
				occurrence.Symbol = a.findMember(occurrence.ReceiverSymbol, occurrence.Name, make(map[*Symbol]bool))
			}
			continue
		}
		occurrence.Symbol = a.resolve(occurrence.Name, occurrence.Scope)
	}
}

func (a *Analysis) findUndefined() {
	known := make(map[string]bool)
	for name := range builtins.Builtins {
		known[name] = true
	}
	for name := range object.BuiltinExceptionClasses {
		known[name] = true
	}
	for name := range lexer.GetKeywords() {
		known[name] = true
	}
	for _, sym := range a.Symbols {
		known[sym.Name] = true
	}
	known["__name__"] = true
	known["__file__"] = true
	known["__doc__"] = true
	if a.HasStarImport {
		return
	}
	seen := make(map[string]bool)
	for _, occurrence := range a.Occurrences {
		if occurrence.Attribute || occurrence.IsDeclaration || occurrence.Symbol != nil {
			continue
		}
		if known[occurrence.Name] {
			continue
		}
		if strings.HasPrefix(occurrence.Name, "__") && strings.HasSuffix(occurrence.Name, "__") {
			continue
		}
		key := occurrence.Name + ":" + positionKey(occurrence.Range.Start)
		if seen[key] {
			continue
		}
		seen[key] = true
		a.Undefined = append(a.Undefined, Diagnostic{
			Range: occurrence.Range, Severity: SeverityWarning, Code: "undefined-name",
			Source: "swalang", Message: constants.LSPTextUndefinedName + occurrence.Name + "'",
		})
	}
}

func (a *Analysis) occurrenceAt(pos Position) *Occurrence {
	var best *Occurrence
	for _, occurrence := range a.Occurrences {
		if containsPosition(occurrence.Range, pos) {
			if best == nil || rangeContains(best.Range, occurrence.Range) {
				best = occurrence
			}
		}
	}
	return best
}

func (a *Analysis) symbolAt(pos Position) *Symbol {
	if occurrence := a.occurrenceAt(pos); occurrence != nil {
		return occurrence.Symbol
	}
	return nil
}

func (a *Analysis) scopeAt(pos Position) *Scope {
	var best *Scope
	for _, scope := range a.Scopes {
		if containsPositionInclusive(scope.Range, pos) {
			if best == nil || rangeContains(best.Range, scope.Range) {
				best = scope
			}
		}
	}
	if best == nil {
		best = a.Root
	}
	return best
}

func (a *Analysis) visibleSymbols(pos Position) map[string]*Symbol {
	visible := make(map[string]*Symbol)
	var chain []*Scope
	for scope := a.scopeAt(pos); scope != nil; scope = scope.Parent {
		chain = append(chain, scope)
	}
	for i := len(chain) - 1; i >= 0; i-- {
		for name, sym := range chain[i].Symbols {
			visible[name] = sym
		}
	}
	return visible
}

func parametersFor(fl *ast.FunctionLiteral) []ParameterInfo {
	var params []ParameterInfo
	for _, param := range fl.Parameters {
		if param.Name == nil {
			continue
		}
		info := ParameterInfo{Name: param.Name.Value, Label: param.Name.Value, Detail: "parameter"}
		if param.DefaultValue != nil {
			info.Default = param.DefaultValue.String()
			info.Label += "=" + info.Default
		}
		params = append(params, info)
	}
	if fl.VarArgParam != nil {
		params = append(params, ParameterInfo{Name: fl.VarArgParam.Value, Label: "*" + fl.VarArgParam.Value, Detail: constants.LSPTextVariadicParameter})
	}
	if fl.KwArgParam != nil {
		params = append(params, ParameterInfo{Name: fl.KwArgParam.Value, Label: "**" + fl.KwArgParam.Value, Detail: constants.LSPTextKeywordParameter})
	}
	return params
}

func functionDetail(name string, params []ParameterInfo) string {
	labels := make([]string, 0, len(params))
	for _, param := range params {
		labels = append(labels, param.Label)
	}
	return constants.FUNCTION_INSPECT_DEF_KEYWORD + name + "(" + strings.Join(labels, ", ") + ")"
}

func docstringFor(block *ast.BlockStatement) string {
	if block == nil || len(block.Statements) == 0 {
		return ""
	}
	exprStmt, ok := block.Statements[0].(*ast.ExpressionStatement)
	if !ok {
		return ""
	}
	literal, ok := exprStmt.Expression.(*ast.StringLiteral)
	if !ok {
		return ""
	}
	return strings.TrimSpace(literal.Value)
}

func isSelfExpression(expr ast.Expression) bool {
	ident, ok := expr.(*ast.Identifier)
	return ok && ident.Value == "self"
}

func exprString(expr ast.Expression) string {
	if expr == nil {
		return ""
	}
	return expr.String()
}

func positionKey(pos Position) string {
	return strings.Join([]string{itoa(pos.Line), itoa(pos.Character)}, ":")
}

func itoa(n int) string {
	if n == 0 {
		return "0"
	}
	neg := n < 0
	if neg {
		n = -n
	}
	var buf [20]byte
	i := len(buf)
	for n > 0 {
		i--
		buf[i] = byte('0' + n%10)
		n /= 10
	}
	if neg {
		i--
		buf[i] = '-'
	}
	return string(buf[i:])
}

func sortSymbols(symbols []*Symbol) {
	sort.SliceStable(symbols, func(i, j int) bool {
		return comparePosition(symbols[i].SelectionRange.Start, symbols[j].SelectionRange.Start) < 0
	})
}
