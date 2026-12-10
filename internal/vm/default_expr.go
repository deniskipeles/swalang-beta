package vm

import (
	"github.com/deniskipeles/swalang/internal/ast"
	"github.com/deniskipeles/swalang/internal/object"
)

type defaultExprValue struct {
	expr  ast.Expression
	table *SymbolTable
}

func (d *defaultExprValue) Type() object.ObjectType { return "DEFAULT_EXPR" }
func (d *defaultExprValue) Inspect() string         { return "<default expression>" }

var _ object.Object = (*defaultExprValue)(nil)

func (vm *VM) evalDefault(d *defaultExprValue) object.Object {
	if d == nil || d.expr == nil {
		return object.NULL
	}
	return vm.evalDefaultExpr(d.expr, d.table)
}

func (vm *VM) evalDefaultExpr(expr ast.Expression, table *SymbolTable) object.Object {
	switch e := expr.(type) {
	case *ast.IntegerLiteral:
		return &object.Integer{Value: e.Value}
	case *ast.FloatLiteral:
		return &object.Float{Value: e.Value}
	case *ast.StringLiteral:
		return &object.String{Value: e.Value}
	case *ast.BooleanLiteral:
		return object.NativeBoolToBooleanObject(e.Value)
	case *ast.NilLiteral:
		return object.NULL
	case *ast.Identifier:
		if table == nil {
			return object.NULL
		}
		sym, ok := table.Resolve(e.Value)
		if !ok {
			return object.NULL
		}
		switch sym.Scope {
		case GlobalScope:
			slots := vm.globalSlots()
			if sym.Index >= 0 && sym.Index < len(slots) {
				return slots[sym.Index]
			}
		case BuiltinScope:
			if sym.Index >= 0 && sym.Index < len(vm.builtins) {
				return vm.builtins[sym.Index]
			}
		}
		return object.NULL
	case *ast.DotExpression:
		left := vm.evalDefaultExpr(e.Left, table)
		if left == nil || left == object.NULL {
			return object.NULL
		}
		start := vm.sp
		if err := vm.executeGetAttribute(left, e.Identifier.Value); err != nil {
			vm.sp = start
			return object.NULL
		}
		value, err := vm.pop()
		if err != nil {
			return object.NULL
		}
		return value
	case *ast.PrefixExpression:
		right := vm.evalDefaultExpr(e.Right, table)
		if right == nil {
			return object.NULL
		}
		switch e.Operator {
		case "-":
			switch v := right.(type) {
			case *object.Integer:
				return &object.Integer{Value: -v.Value}
			case *object.Float:
				return &object.Float{Value: -v.Value}
			}
		case "+":
			return right
		}
	case *ast.ListLiteral:
		elements := make([]object.Object, 0, len(e.Elements))
		for _, item := range e.Elements {
			elements = append(elements, vm.evalDefaultExpr(item, table))
		}
		return &object.List{Elements: elements}
	case *ast.TupleLiteral:
		elements := make([]object.Object, 0, len(e.Elements))
		for _, item := range e.Elements {
			elements = append(elements, vm.evalDefaultExpr(item, table))
		}
		return &object.Tuple{Elements: elements}
	}
	return object.NULL
}
