package vm

import (
	"fmt"
	"reflect"

	"github.com/deniskipeles/swalang/internal/ast"
	consts "github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

// predeclareGlobals binds every module-level name before any body is compiled.
// Python resolves globals at call time, so a function may refer to a name that
// is defined later in the module.
func (c *Compiler) predeclareGlobals(program *ast.Program) {
	for _, stmt := range program.Statements {
		switch s := stmt.(type) {
		case *ast.LetStatement:
			if s.Name != nil {
				c.symbolTable.Define(s.Name.Value)
			}
		case *ast.AssignStatement:
			c.predeclareTarget(s.Target)
		case *ast.ExpressionStatement:
			if assign, ok := s.Expression.(*ast.AssignStatement); ok {
				c.predeclareTarget(assign.Target)
			}
		case *ast.ClassStatement:
			if s.Name != nil {
				c.symbolTable.Define(s.Name.Value)
			}
		case *ast.ImportStatement:
			name := s.Name.Value
			if s.Alias != nil {
				name = s.Alias.Value
			}
			c.symbolTable.Define(name)
		case *ast.FromImportStatement:
			for _, pair := range s.Names {
				name := pair.OriginalName.Value
				if pair.Alias != nil {
					name = pair.Alias.Value
				}
				c.symbolTable.Define(name)
			}
		case *ast.GlobalStatement:
			for _, name := range s.Names {
				c.symbolTable.Define(name.Value)
			}
		}
	}
}

func (c *Compiler) predeclareTarget(target ast.Expression) {
	switch t := target.(type) {
	case *ast.Identifier:
		c.symbolTable.Define(t.Value)
	case *ast.TupleLiteral:
		for _, element := range t.Elements {
			c.predeclareTarget(element)
		}
	case *ast.ListLiteral:
		for _, element := range t.Elements {
			c.predeclareTarget(element)
		}
	}
}

// evalConstant folds literals and constants that are already known at compile
// time. Default parameter values use this because they are stored in the
// compiled function rather than re-evaluated at every call.
func (c *Compiler) evalConstant(expr ast.Expression) object.Object {
	switch value := expr.(type) {
	case *ast.IntegerLiteral:
		return &object.Integer{Value: value.Value}
	case *ast.FloatLiteral:
		return &object.Float{Value: value.Value}
	case *ast.StringLiteral:
		return &object.String{Value: value.Value}
	case *ast.BytesLiteral:
		return &object.Bytes{Value: value.Value}
	case *ast.BooleanLiteral:
		return object.NativeBoolToBooleanObject(value.Value)
	case *ast.NilLiteral:
		return object.NULL
	case *ast.Identifier:
		if constant, ok := c.constValues[value.Value]; ok {
			return constant
		}
	case *ast.PrefixExpression:
		operand := c.evalConstant(value.Right)
		switch number := operand.(type) {
		case *object.Integer:
			switch value.Operator {
			case "-":
				return &object.Integer{Value: -number.Value}
			case "+":
				return number
			case "~":
				return &object.Integer{Value: ^number.Value}
			}
		case *object.Float:
			if value.Operator == "-" {
				return &object.Float{Value: -number.Value}
			}
		}
	case *ast.InfixExpression:
		left := c.evalConstant(value.Left)
		right := c.evalConstant(value.Right)
		if l, ok := left.(*object.Integer); ok {
			if r, ok := right.(*object.Integer); ok {
				switch value.Operator {
				case "|":
					return &object.Integer{Value: l.Value | r.Value}
				case "&":
					return &object.Integer{Value: l.Value & r.Value}
				case "^":
					return &object.Integer{Value: l.Value ^ r.Value}
				case "<<":
					return &object.Integer{Value: l.Value << uint64(r.Value)}
				case ">>":
					return &object.Integer{Value: l.Value >> uint64(r.Value)}
				case "+":
					return &object.Integer{Value: l.Value + r.Value}
				case "-":
					return &object.Integer{Value: l.Value - r.Value}
				case "*":
					return &object.Integer{Value: l.Value * r.Value}
				}
			}
		}
	case *ast.ListLiteral:
		elements := make([]object.Object, 0, len(value.Elements))
		for _, element := range value.Elements {
			constant := c.evalConstant(element)
			if constant == nil {
				return nil
			}
			elements = append(elements, constant)
		}
		return &object.List{Elements: elements}
	case *ast.TupleLiteral:
		elements := make([]object.Object, 0, len(value.Elements))
		for _, element := range value.Elements {
			constant := c.evalConstant(element)
			if constant == nil {
				return nil
			}
			elements = append(elements, constant)
		}
		return &object.Tuple{Elements: elements}
	}
	return nil
}

func modulePathName(expr ast.Expression) (string, bool) {
	switch n := expr.(type) {
	case *ast.Identifier:
		return n.Value, true
	case *ast.DotExpression:
		left, ok := modulePathName(n.Left)
		if !ok {
			return "", false
		}
		return left + "." + n.Identifier.Value, true
	case *ast.StringLiteral:
		return n.Value, true
	}
	return "", false
}

// nodeContainsYield reports whether a function body suspends execution. Nested
// function and class bodies are deliberately not traversed.
func nodeContainsYield(node ast.Node) bool {
	if node == nil {
		return false
	}
	if value := reflect.ValueOf(node); value.Kind() == reflect.Ptr && value.IsNil() {
		return false
	}

	switch n := node.(type) {
	case *ast.YieldExpression:
		return true
	case *ast.Program:
		for _, stmt := range n.Statements {
			if nodeContainsYield(stmt) {
				return true
			}
		}
	case *ast.BlockStatement:
		for _, stmt := range n.Statements {
			if nodeContainsYield(stmt) {
				return true
			}
		}
	case *ast.ExpressionStatement:
		return nodeContainsYield(n.Expression)
	case *ast.LetStatement:
		return nodeContainsYield(n.Value)
	case *ast.AssignStatement:
		return nodeContainsYield(n.Target) || nodeContainsYield(n.Value)
	case *ast.ReturnStatement:
		return nodeContainsYield(n.ReturnValue)
	case *ast.IfStatement:
		if nodeContainsYield(n.Condition) || nodeContainsYield(n.Consequence) {
			return true
		}
		for _, eb := range n.ElifBlocks {
			if nodeContainsYield(eb.Condition) || nodeContainsYield(eb.Consequence) {
				return true
			}
		}
		return nodeContainsYield(n.Alternative)
	case *ast.WhileStatement:
		return nodeContainsYield(n.Condition) || nodeContainsYield(n.Body)
	case *ast.ForStatement:
		return nodeContainsYield(n.Iterable) || nodeContainsYield(n.Body)
	case *ast.WithStatement:
		return nodeContainsYield(n.ContextManager) || nodeContainsYield(n.Body)
	case *ast.TryStatement:
		if nodeContainsYield(n.Body) || nodeContainsYield(n.Finally) {
			return true
		}
		for _, handler := range n.Handlers {
			if nodeContainsYield(handler.Type) || nodeContainsYield(handler.Body) {
				return true
			}
		}
	case *ast.RaiseStatement:
		return nodeContainsYield(n.Exception)
	case *ast.PrefixExpression:
		return nodeContainsYield(n.Right)
	case *ast.InfixExpression:
		return nodeContainsYield(n.Left) || nodeContainsYield(n.Right)
	case *ast.DotExpression:
		return nodeContainsYield(n.Left)
	case *ast.IndexExpression:
		return nodeContainsYield(n.Left) || nodeContainsYield(n.Index)
	case *ast.SliceExpression:
		return nodeContainsYield(n.Left) || nodeContainsYield(n.Start) ||
			nodeContainsYield(n.Stop) || nodeContainsYield(n.Step)
	case *ast.CallExpression:
		if nodeContainsYield(n.Function) {
			return true
		}
		for _, arg := range n.Arguments {
			if nodeContainsYield(arg) {
				return true
			}
		}
	case *ast.AwaitExpression:
		return nodeContainsYield(n.Expression)
	case *ast.TernaryExpression:
		return nodeContainsYield(n.ValueIfTrue) || nodeContainsYield(n.Condition) ||
			nodeContainsYield(n.ValueIfFalse)
	case *ast.ListLiteral:
		for _, el := range n.Elements {
			if nodeContainsYield(el) {
				return true
			}
		}
	case *ast.TupleLiteral:
		for _, el := range n.Elements {
			if nodeContainsYield(el) {
				return true
			}
		}
	case *ast.DictLiteral:
		for k, v := range n.Pairs {
			if nodeContainsYield(k) || nodeContainsYield(v) {
				return true
			}
		}
	case *ast.SetLiteral:
		for _, el := range n.Elements {
			if nodeContainsYield(el) {
				return true
			}
		}
	case *ast.ListComprehension:
		return nodeContainsYield(n.Element) || nodeContainsYield(n.Iterable) || nodeContainsYield(n.Condition)
	case *ast.SetComprehension:
		return nodeContainsYield(n.Element) || nodeContainsYield(n.Iterable) || nodeContainsYield(n.Condition)
	case *ast.KeywordArgument:
		return nodeContainsYield(n.Value)
	case *ast.StarredArgument:
		return nodeContainsYield(n.Value)
	case *ast.FunctionLiteral, *ast.ClassStatement:
		return false
	}
	return false
}

func (c *Compiler) compileTryFinally(node *ast.TryStatement) error {
	excName := "__finally_exception"
	for i := 1; ; i++ {
		if _, exists := c.symbolTable.store[excName]; !exists {
			break
		}
		excName = fmt.Sprintf("__finally_exception_%d", i)
	}
	excSymbol := c.symbolTable.Define(excName)

	pushHandlerPos := c.emit(OpPushExceptionHandler, 9999, 0)
	if err := c.Compile(node.Body); err != nil {
		return err
	}
	c.emit(OpPopExceptionHandler)

	if err := c.Compile(node.Finally); err != nil {
		return err
	}
	afterTryJumpPos := c.emit(OpJump, 9999)

	exceptStartPos := len(c.currentInstructions())
	c.changeOperand(pushHandlerPos, 0, exceptStartPos)

	handlerEndJumps := []int{}
	if len(node.Handlers) == 0 {
		c.storeSymbol(excSymbol)
		if err := c.Compile(node.Finally); err != nil {
			return err
		}
		c.loadSymbol(excSymbol)
		c.emit(OpRaise)
	} else {
		for _, handler := range node.Handlers {
			nextHandlerJump := -1
			if handler.Type != nil {
				c.emit(OpDup)
				if err := c.Compile(handler.Type); err != nil {
					return err
				}
				c.emit(OpIsInstance)
				nextHandlerJump = c.emit(OpJumpNotTruthy, 9999)
			}
			if handler.Var != nil {
				c.storeSymbol(c.symbolTable.Define(handler.Var.Value))
			} else {
				c.emit(OpPop)
			}
			if err := c.Compile(handler.Body); err != nil {
				return err
			}
			if err := c.Compile(node.Finally); err != nil {
				return err
			}
			handlerEndJumps = append(handlerEndJumps, c.emit(OpJump, 9999))
			if nextHandlerJump != -1 {
				c.changeOperand(nextHandlerJump, 0, len(c.currentInstructions()))
			}
		}
		c.storeSymbol(excSymbol)
		if err := c.Compile(node.Finally); err != nil {
			return err
		}
		c.loadSymbol(excSymbol)
		c.emit(OpRaise)
	}

	endPos := len(c.currentInstructions())
	c.changeOperand(afterTryJumpPos, 0, endPos)
	for _, jumpPos := range handlerEndJumps {
		c.changeOperand(jumpPos, 0, endPos)
	}
	return nil
}

func (c *Compiler) compileWithStatement(node *ast.WithStatement) error {
	managerName := "__with_manager"
	for i := 1; ; i++ {
		if _, exists := c.symbolTable.store[managerName]; !exists {
			break
		}
		managerName = fmt.Sprintf("__with_manager_%d", i)
	}
	manager := c.symbolTable.Define(managerName)
	if err := c.Compile(node.ContextManager); err != nil {
		return err
	}
	c.storeSymbol(manager)

	enterCall := &ast.CallExpression{
		Function: &ast.DotExpression{
			Left:       &ast.Identifier{Value: managerName},
			Identifier: &ast.Identifier{Value: consts.DunderEnter},
		},
	}
	if err := c.Compile(enterCall); err != nil {
		return err
	}
	if node.TargetVariable != nil {
		c.storeSymbol(c.symbolTable.Define(node.TargetVariable.Value))
	} else {
		c.emit(OpPop)
	}

	exitCall := &ast.ExpressionStatement{Expression: &ast.CallExpression{
		Function: &ast.DotExpression{
			Left:       &ast.Identifier{Value: managerName},
			Identifier: &ast.Identifier{Value: consts.DunderExit},
		},
		Arguments: []ast.Expression{
			&ast.NilLiteral{},
			&ast.NilLiteral{},
			&ast.NilLiteral{},
		},
	}}
	return c.Compile(&ast.TryStatement{
		Body:    node.Body,
		Finally: &ast.BlockStatement{Statements: []ast.Statement{exitCall}},
	})
}
