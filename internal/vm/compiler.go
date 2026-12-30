package vm

import (
	"encoding/binary"
	"fmt"
	"sort" // For sorting dict keys before compilation

	consts "github.com/deniskipeles/swalang/internal/constants"

	"github.com/deniskipeles/swalang/internal/ast"
	"github.com/deniskipeles/swalang/internal/builtins" // Need access to the builtins map/slice
	"github.com/deniskipeles/swalang/internal/object"
)

// CompilationScope holds the instructions and symbol information for a single scope (e.g., function body).
type CompilationScope struct {
	instructions        Instructions
	lastInstruction     EmittedInstruction
	previousInstruction EmittedInstruction
}

// Compiler takes an AST node and compiles it into Bytecode
type Compiler struct {
	constants []object.Object // Global constant pool for the entire compilation

	symbolTable *SymbolTable // Symbol table for tracking variables

	// Stack of scopes for managing nested functions/blocks
	scopes     []CompilationScope
	scopeIndex int

	// --- NEW: Loop Context ---
	loopCtx *LoopContext // Pointer to allow nil when not in loop

	lastSymbolTable *SymbolTable // Store the table for the last completed scope

	predeclaredGlobals bool
	constValues        map[string]object.Object

	// classBodyAliases exposes methods to class-body expressions without
	// leaking the names into the surrounding scope.
	classBodyAliases map[string]Symbol

	assignmentValueDepth int
	tempCounter          int
}

// --- NEW: Loop Context Struct ---
type LoopContext struct {
	// For 'continue': bytecode address of the loop's start (condition or iteration check)
	StartPos int
	// For 'break': list of bytecode addresses where OpJump instructions
	// were emitted for break statements, needing patching later.
	BreakPatchPositions []int
	// Optional: Track outer loop context for nested loops later
	Outer *LoopContext
}

// Bytecode holds the compiled instructions and constants
type Bytecode struct {
	Instructions Instructions
	Constants    []object.Object
	GlobalNames  map[string]int
}

// EmittedInstruction helps track positions for optimizations or patching later
type EmittedInstruction struct {
	Opcode   Opcode
	Position int
	// TODO: Add operand info if needed for complex patching/optimizations
}

// NewCompiler creates a compiler whose globals start at slot 0.
func NewCompiler() *Compiler {
	return newCompilerWithGlobalOffset(0)
}

// NewCompilerWithGlobalOffset creates a compiler whose global variables are
// allocated starting at offset. Imported modules use this so their globals
// never collide with the main program's globals.
func NewCompilerWithGlobalOffset(offset int) *Compiler {
	return newCompilerWithGlobalOffset(offset)
}

func newCompilerWithGlobalOffset(offset int) *Compiler {
	mainScope := CompilationScope{
		instructions:        Instructions{},
		lastInstruction:     EmittedInstruction{},
		previousInstruction: EmittedInstruction{},
	}

	symbolTable := NewSymbolTable()
	symbolTable.globalOffset = offset

	// Register built-ins in the symbol table
	// Assumes builtins package provides a way to get names/indices
	// For now, let's imagine a simple numbered registration
	// In a real scenario, you'd coordinate this with the VM's builtin handling.
	// for i, v := range object.Builtins { // Assuming object.Builtins is populated map or slice
	// 	symbolTable.DefineBuiltin(i, v.Name) // Need DefineBuiltin method
	// }

	// --- BEGIN FIX ---
	// Register built-ins in a deterministic order
	builtinNames := make([]string, 0, len(builtins.Builtins))
	for name := range builtins.Builtins {
		builtinNames = append(builtinNames, name)
	}
	sort.Strings(builtinNames) // Sort names alphabetically

	for i, name := range builtinNames {
		symbolTable.DefineBuiltin(i, name) // Use the index 'i'
	}
	exceptionNames := make([]string, 0, len(object.BuiltinExceptionClasses))
	for name := range object.BuiltinExceptionClasses {
		exceptionNames = append(exceptionNames, name)
	}
	sort.Strings(exceptionNames)
	for _, name := range exceptionNames {
		symbolTable.Define(name)
	}
	// Module metadata is available in every compilation unit. The VM fills
	// these slots before executing the unit.
	symbolTable.Define("__name__")
	symbolTable.Define("__file__")
	symbolTable.Define(consts.DunderName)
	symbolTable.Define(consts.DunderFile)
	// --- END FIX ---

	return &Compiler{
		constants:   []object.Object{},
		symbolTable: symbolTable,
		scopes:      []CompilationScope{mainScope},
		scopeIndex:  0,
		loopCtx:     nil, // Initially not in a loop
		constValues: make(map[string]object.Object),
	}
}

// --- NEW: Helper methods for loop context ---
func (c *Compiler) enterLoop(startPos int) {
	newCtx := &LoopContext{
		StartPos:            startPos,
		BreakPatchPositions: []int{},
		Outer:               c.loopCtx, // Link to outer loop if any
	}
	c.loopCtx = newCtx
}

func (c *Compiler) leaveLoop() *LoopContext {
	if c.loopCtx == nil {
		panic(consts.VMErrCompilerErrorLeaveLoopCalledWhenNotIn)
	}
	leavingCtx := c.loopCtx
	c.loopCtx = leavingCtx.Outer // Restore outer loop context
	return leavingCtx
}

// NewWithState allows creating a compiler with existing state (useful for REPL).
// func NewWithState(s *SymbolTable, constants []object.Object) *Compiler { ... } // TODO if needed

// --- compileFunction Helper ---
// Returns core.CompiledFunction and Symbols
func classBodyAssignment(stmt ast.Statement) (*ast.AssignStatement, bool) {
	switch s := stmt.(type) {
	case *ast.AssignStatement:
		return s, true
	case *ast.ExpressionStatement:
		if assign, ok := s.Expression.(*ast.AssignStatement); ok {
			return assign, true
		}
	}
	return nil, false
}

func (c *Compiler) compileFunction(node *ast.FunctionLiteral, name string) (*CompiledFunction, []Symbol, error) {
	c.enterScope()
	if name != "" {
		c.symbolTable.DefineFunctionName(name)
	}

	numParams := len(node.Parameters)
	paramNames := make([]string, 0, numParams)
	defaults := make([]object.Object, 0, numParams)
	for _, p := range node.Parameters {
		c.symbolTable.Define(p.Name.Value)
		paramNames = append(paramNames, p.Name.Value)
		if p.DefaultValue == nil {
			defaults = append(defaults, nil)
			continue
		}
		defaultValue := c.evalConstant(p.DefaultValue)
		if defaultValue == nil {
			defaultValue = &defaultExprValue{expr: p.DefaultValue, table: c.symbolTable.Outer}
		}
		defaults = append(defaults, defaultValue)
	}
	varArgName := ""
	if node.VarArgParam != nil {
		varArgName = node.VarArgParam.Value
		c.symbolTable.Define(varArgName)
	}
	kwArgName := ""
	if node.KwArgParam != nil {
		kwArgName = node.KwArgParam.Value
		c.symbolTable.Define(kwArgName)
	}

	// Compile the function body
	err := c.Compile(node.Body)
	if err != nil {
		c.leaveScope()
		return nil, nil, err
	}

	// Handle implicit return
	if c.lastInstructionIs(OpPop) {
		c.replaceLastPopWithReturn()
	}
	if !c.lastInstructionIs(OpReturnValue) && !c.lastInstructionIs(OpReturn) {
		c.emit(OpReturn)
	}

	freeSymbols := c.symbolTable.FreeSymbols
	numLocals := c.symbolTable.numDefinitions
	localNames := make([]string, numLocals)
	for name, symbol := range c.symbolTable.store {
		if symbol.Scope == LocalScope {
			localNames[symbol.Index] = name
		}
	}
	freeNames := make([]string, len(freeSymbols))
	for i, symbol := range freeSymbols {
		freeNames[i] = symbol.Name
	}
	globalNames := c.symbolTable.OuterMost().globalNames
	instructions := c.leaveScope()

	// Create the shared core.CompiledFunction object
	compiledFn := &CompiledFunction{
		Instructions:  instructions,
		NumLocals:     numLocals,
		NumParameters: numParams,
		Name:          name,
		ParamNames:    paramNames,
		LocalNames:    localNames,
		FreeNames:     freeNames,
		GlobalNames:   globalNames,
		Defaults:      defaults,
		VarArgName:    varArgName,
		KwArgName:     kwArgName,
		IsGenerator:   node.IsAsync || node.IsGenerator || nodeContainsYield(node.Body),
	}
	return compiledFn, freeSymbols, nil
}

func (c *Compiler) compileAugmentedOperator(operator string) (Opcode, bool) {
	switch operator {
	case "+=":
		return OpAdd, true
	case "-=":
		return OpSubtract, true
	case "*=":
		return OpMultiply, true
	case "/=":
		return OpDivide, true
	case "%=":
		return OpModulo, true
	default:
		return 0, false
	}
}

// compileAssignment emits code for both simple and augmented assignments.
// The target is compiled after the current value for augmented assignments so
// that index/attribute targets are evaluated only once.
func (c *Compiler) defineAssignmentTemp() Symbol {
	name := fmt.Sprintf("$assign:%d", c.tempCounter)
	c.tempCounter++
	return c.symbolTable.Define(name)
}

func (c *Compiler) compileAssignment(target ast.Expression, operator string, value ast.Expression) error {
	augOp, isAugmented := c.compileAugmentedOperator(operator)
	if operator != "=" && !isAugmented {
		return fmt.Errorf(consts.VMErrUnsupportedAssignmentOperatorS, operator)
	}
	nested := c.assignmentValueDepth > 0

	compileValue := func() error {
		if _, isAssignment := value.(*ast.AssignStatement); isAssignment {
			c.assignmentValueDepth++
			defer func() { c.assignmentValueDepth-- }()
		}
		if err := c.Compile(value); err != nil {
			return err
		}
		if isAugmented {
			c.emit(augOp)
		}
		return nil
	}

	switch targetNode := target.(type) {
	case *ast.Identifier:
		var symbol Symbol
		if isAugmented {
			resolved, ok := c.symbolTable.Resolve(targetNode.Value)
			if !ok {
				return fmt.Errorf(consts.VMErrUndefinedVariableS, targetNode.Value)
			}
			symbol = resolved
			c.loadSymbol(symbol)
		} else {
			symbol = c.symbolTable.Define(targetNode.Value)
		}
		if err := compileValue(); err != nil {
			return err
		}
		if nested {
			c.emit(OpDup)
		}
		c.storeSymbol(symbol)

	case *ast.DotExpression:
		if err := c.Compile(targetNode.Left); err != nil {
			return fmt.Errorf(consts.VMErrErrorCompilingObjectForAttributeAssignmentW, err)
		}
		if isAugmented {
			nameIndex := c.addConstant(&object.String{Value: targetNode.Identifier.Value})
			c.emit(OpGetAttribute, nameIndex)
		}
		if err := compileValue(); err != nil {
			return err
		}
		tempSymbol := Symbol{}
		if nested {
			tempSymbol = c.defineAssignmentTemp()
			c.emit(OpDup)
			c.storeSymbol(tempSymbol)
		}
		nameIndex := c.addConstant(&object.String{Value: targetNode.Identifier.Value})
		c.emit(OpSetAttribute, nameIndex)
		if nested {
			c.loadSymbol(tempSymbol)
		}

	case *ast.IndexExpression:
		if err := c.Compile(targetNode.Left); err != nil {
			return fmt.Errorf(consts.VMErrErrorCompilingCollectionForIndexAssignmentW, err)
		}
		if err := c.Compile(targetNode.Index); err != nil {
			return fmt.Errorf(consts.VMErrErrorCompilingIndexForIndexAssignmentW, err)
		}
		if isAugmented {
			c.emit(OpDup2)
			c.emit(OpIndex)
		}
		if err := compileValue(); err != nil {
			return err
		}
		tempSymbol := Symbol{}
		if nested {
			tempSymbol = c.defineAssignmentTemp()
			c.emit(OpDup)
			c.storeSymbol(tempSymbol)
		}
		c.emit(OpSetIndex)
		if nested {
			c.loadSymbol(tempSymbol)
		}

	case *ast.TupleLiteral:
		if isAugmented {
			return fmt.Errorf(consts.VMErrAugmentedAssignmentCannotTargetATuple)
		}
		if err := c.Compile(value); err != nil {
			return err
		}
		if nested {
			c.emit(OpDup)
		}
		c.emit(OpUnpackSequence, len(targetNode.Elements))
		for i := 0; i < len(targetNode.Elements); i++ {
			identifier, ok := targetNode.Elements[i].(*ast.Identifier)
			if !ok {
				return fmt.Errorf(consts.VMErrCannotAssignToTInTupleTarget, targetNode.Elements[i])
			}
			c.storeSymbol(c.symbolTable.Define(identifier.Value))
		}

	default:
		return fmt.Errorf(consts.VMErrInvalidAssignmentTargetCannotAssignToT, target)
	}
	return nil
}

// Compile is the main entry point for compilation
func (c *Compiler) Compile(node ast.Node) error {
	switch node := node.(type) {
	case *ast.Program:
		if !c.predeclaredGlobals {
			c.predeclareGlobals(node)
			c.predeclaredGlobals = true
		}
		for _, s := range node.Statements {
			err := c.Compile(s)
			if err != nil {
				return err
			}
		}
		// --- FIX: Add Implicit Return for Main Scope ---
		// After all statements in the main program are compiled,
		// add an OpReturn to ensure the main frame terminates correctly
		// and implicitly returns None.
		c.emit(OpReturn)

	case *ast.BlockStatement: // Process statements within the block
		for _, s := range node.Statements {
			err := c.Compile(s)
			if err != nil {
				return err
			}
		}

	case *ast.ExpressionStatement:
		_, isAssignment := node.Expression.(*ast.AssignStatement)

		err := c.Compile(node.Expression)
		if err != nil {
			return err
		}

		if !isAssignment {
			c.emit(OpPop)
		}

	// --- Literals ---
	case *ast.IntegerLiteral:
		integer := &object.Integer{Value: node.Value}
		c.emit(OpConstant, c.addConstant(integer))

	case *ast.FloatLiteral:
		float := &object.Float{Value: node.Value}
		c.emit(OpConstant, c.addConstant(float))

	case *ast.StringLiteral:
		str := &object.String{Value: node.Value}
		c.emit(OpConstant, c.addConstant(str))

	case *ast.BytesLiteral:
		bytesObj := &object.Bytes{Value: node.Value} // AST already has []byte
		c.emit(OpConstant, c.addConstant(bytesObj))

	case *ast.BooleanLiteral:
		if node.Value {
			c.emit(OpTrue)
		} else {
			c.emit(OpFalse)
		}

	case *ast.NilLiteral:
		c.emit(OpNull)

	// --- Prefix & Infix Expressions ---
	case *ast.PrefixExpression:
		err := c.Compile(node.Right)
		if err != nil {
			return err
		}
		switch node.Operator {
		case "-":
			c.emit(OpMinus)
		case "+":
			c.emit(OpPos) // Added OpPos
		case "~":
			c.emit(OpBitwiseNot)
		case "!":
			c.emit(OpBang) // Logical not
		case consts.NotKeyword:
			c.emit(OpBang) // Treat 'not' keyword same as '!'
		default:
			return fmt.Errorf(consts.EvalExpressionsUnknownPrefixOperator, node.Operator)
		}

	case *ast.TernaryExpression:
		if err := c.Compile(node.Condition); err != nil {
			return err
		}
		jumpNotTruthyPos := c.emit(OpJumpNotTruthy, 9999)
		if err := c.Compile(node.ValueIfTrue); err != nil {
			return err
		}
		jumpEndPos := c.emit(OpJump, 9999)
		c.changeOperand(jumpNotTruthyPos, 0, len(c.currentInstructions()))
		if err := c.Compile(node.ValueIfFalse); err != nil {
			return err
		}
		c.changeOperand(jumpEndPos, 0, len(c.currentInstructions()))

	case *ast.InfixExpression:
		// --- BEGIN FIX ---
		// Handle assignment explicitly if the operator is '='
		if node.Operator == "=" {
			// 1. Check if the left side is a valid target
			debugln(">>> Compiler: Handling Infix Assignment '='")
			var targetSymbol Symbol // Used only for Identifier targets
			isAttributeAssignment := false
			isIndexAssignment := false
			var attributeTargetNode *ast.DotExpression // Store the node for later use

			switch targetNode := node.Left.(type) {
			case *ast.Identifier:
				// Standard variable assignment: `name = value`
				targetSymbol = c.symbolTable.Define(targetNode.Value) // Define or update symbol
			case *ast.DotExpression:
				debugf("    Target is DotExpression: %s.%s\n", targetNode.Left, targetNode.Identifier)
				isAttributeAssignment = true
				attributeTargetNode = targetNode // <<< STORE the DotExpression node
				// Compile the object part first (e.g., compile 'self')
				err := c.Compile(targetNode.Left)
				if err != nil {
					return fmt.Errorf(consts.VMErrErrorCompilingObjectForAttributeAssignmentW, err)
				}
				debugf("    Compiled DotExpression Left part. SP should have [object].\n")
				// Attribute name ('factor') is handled *after* the value
			case *ast.IndexExpression:
				debugf("    Target is IndexExpression: %s[%s]\n", targetNode.Left, targetNode.Index)
				isIndexAssignment = true
				err := c.Compile(targetNode.Left)
				if err != nil {
					return fmt.Errorf(consts.VMErrErrorCompilingCollectionForIndexAssignmentW, err)
				}
				debugf("    Compiled IndexExpression Left part. SP should have [collection].\n")
				err = c.Compile(targetNode.Index)
				if err != nil {
					return fmt.Errorf(consts.VMErrErrorCompilingIndexForIndexAssignmentW, err)
				}
				debugf("    Compiled IndexExpression Index part. SP should have [collection, index].\n")
			default:
				// Invalid assignment target
				return fmt.Errorf(consts.VMErrInvalidAssignmentTargetCannotAssignToT, node.Left)
			}

			// 2. Compile the right-hand side value
			err := c.Compile(node.Right) // Compile the value expression
			if err != nil {
				return err
			}

			// 3. Emit Store Instruction
			if isAttributeAssignment {
				// <<< --- THIS IS THE FIX for DotExpression --- >>>
				if attributeTargetNode == nil { // Safety check
					return fmt.Errorf(consts.VMErrInternalCompilerErrorAttributeTargetNodeIsNilFor)
				}
				// Get the attribute name (e.g., "factor")
				attrName := attributeTargetNode.Identifier.Value
				debugf("    Adding constant for attribute name: %s\n", attrName) // LOG
				// Add the name string to the constant pool
				nameIndex := c.addConstant(&object.String{Value: attrName})
				debugf("    Added constant '%s' at index %d\n", attrName, nameIndex)
				debugf("    Emitting OpSetAttribute (NameIdx: %d, Name: %s)\n", nameIndex, attrName)
				// Emit the opcode with the constant index of the name
				c.emit(OpSetAttribute, nameIndex)
				// Stack after OpSetAttribute: [] (consumes object and value)
				// <<< --- END FIX --- >>>

			} else if isIndexAssignment {
				debugln("    Emitting OpSetIndex")
				c.emit(OpSetIndex)
				// Stack after OpSetIndex: [] (consumes collection, index, value)
			} else {
				// Must be identifier assignment
				debugf("    Storing symbol %s (Scope: %s, Index: %d)\n", targetSymbol.Name, targetSymbol.Scope, targetSymbol.Index)
				c.storeSymbol(targetSymbol) // Emits OpSetGlobal/Local etc.
				// Stack after OpSet*: [] (consumes value)
			}

			// Assignment itself doesn't push a result used by other expressions typically
			// If the assignment was part of an ExpressionStatement, OpPop will be added there.
			// Don't add OpPop here.

			return nil // Handled assignment, exit this case
		}
		// --- END FIX ---

		if node.Operator == consts.AndKeyword {
			// Logic: x and y
			// If x is Falsy, result is x.
			// If x is Truthy, result is y.

			// 1. Compile x
			err := c.Compile(node.Left)
			if err != nil {
				return err
			}
			// Stack: [x]

			// 2. Duplicate x
			c.emit(OpDup)
			// Stack: [x, x]

			// 3. Jump if the *top* copy of x is Falsy.
			// OpJumpNotTruthy pops the top element it tests.
			// If falsy, jumps to 'afterYLabel'. Stack at target: [original_falsy_x]
			jumpIfFalsePos_AND := c.emit(OpJumpNotTruthy, 9999)

			// 4. If x was True (didn't jump):
			// Stack: [original_truthy_x, truthy_x]. OpJumpNotTruthy popped the top one.
			// Stack: [original_truthy_x]. We don't want this x, we want y. Pop it.
			c.emit(OpPop)
			// Stack: []. Now compile y.
			err = c.Compile(node.Right) // Compile y
			if err != nil {
				return err
			}
			// Stack: [y]. This is the result for the 'true' path.

			// 5. Define the target label for the falsy jump from step 3
			afterYLabel_AND := len(c.currentInstructions())
			c.changeOperand(jumpIfFalsePos_AND, 0, afterYLabel_AND)
			// Execution lands here.
			// Stack: [original_falsy_x] (if x was false) OR [y] (if x was true).
			// The correct result is now on top of the stack.

			return nil // Handled 'and'

		} else if node.Operator == consts.OrKeyword {
			// Logic: x or y
			// If x is Truthy, result is x.
			// If x is Falsy, result is y.

			// 1. Compile x
			err := c.Compile(node.Left)
			if err != nil {
				return err
			}
			// Stack: [x]

			// 2. Duplicate x
			c.emit(OpDup)
			// Stack: [x, x]

			// 3. Jump if *top* x is Falsy.
			// OpJumpNotTruthy pops the top element it tests.
			// If falsy, jumps to 'afterXLabel'. Stack at target: [original_falsy_x]
			jumpIfFalsePos_OR := c.emit(OpJumpNotTruthy, 9999)

			// 4. If x was True (didn't jump):
			// Stack: [original_truthy_x, truthy_x]. OpJumpNotTruthy popped the top one.
			// Stack: [original_truthy_x]. This *is* the result for 'or'.
			// Jump over the 'y' evaluation part to the end.
			jumpEndPos_OR := c.emit(OpJump, 9999)

			// 5. Define the target label for the falsy jump from step 3
			afterXLabel_OR := len(c.currentInstructions())
			c.changeOperand(jumpIfFalsePos_OR, 0, afterXLabel_OR)
			// Execution lands here if x was false.
			// Stack: [original_falsy_x]. We don't want this, we want y. Pop it.
			c.emit(OpPop)
			// Stack: []. Now compile y.
			err = c.Compile(node.Right) // Compile y
			if err != nil {
				return err
			}
			// Stack: [y]. This is the result for the 'false' path.

			// 6. Define the end label (target for the jump in step 4)
			endLabel_OR := len(c.currentInstructions())
			c.changeOperand(jumpEndPos_OR, 0, endLabel_OR)
			// Execution lands here.
			// Stack: [original_truthy_x] (if x was true) OR [y] (if x was false).
			// The correct result is now on top of the stack.

			return nil // Handled 'or'
		}

		// --- Original Infix Logic (for +, -, *, ==, etc.) ---
		// Re-order for comparison operators < and <= etc. (optional optimization)
		err := c.Compile(node.Left)
		if err != nil {
			return err
		}
		err = c.Compile(node.Right)
		if err != nil {
			return err
		}

		switch node.Operator {
		case "+":
			c.emit(OpAdd)
		case "-":
			c.emit(OpSubtract)
		// ... rest of the non-assignment infix operators ...
		case "*":
			c.emit(OpMultiply)
		case "/":
			c.emit(OpDivide)
		case "%":
			c.emit(OpModulo)
		case "//":
			c.emit(OpFloorDivide)
		case "**":
			c.emit(OpPower)
		case "&":
			c.emit(OpBitAnd)
		case "|":
			c.emit(OpBitOr)
		case "^":
			c.emit(OpBitXor)
		case "<<":
			c.emit(OpShiftLeft)
		case ">>":
			c.emit(OpShiftRight)
		case "==":
			c.emit(OpEqual)
		case "!=":
			c.emit(OpNotEqual)
		case ">":
			c.emit(OpGreaterThan)
		case ">=":
			c.emit(OpGreaterThanEqual)
		case "<":
			c.emit(OpLesserThan)
		case "<=":
			c.emit(OpLesserThanEqual)
		case consts.InKeyword:
			c.emit(OpIn)
		case consts.NotInKeyword:
			c.emit(OpIn)   // First, check if it's 'in'
			c.emit(OpBang) // Then, negate the result
		case consts.IsKeyword:
			c.emit(OpIs)
		case consts.IsNotKeyword:
			c.emit(OpIsNot)
		default:
			// Should not happen if '=' is handled above
			return fmt.Errorf(consts.VMErrUnknownInfixOperatorPostAssignmentCheckS, node.Operator)
		}

	// --- Variables ---
	case *ast.Identifier:
		if symbol, ok := c.classBodyAliases[node.Value]; ok {
			c.loadSymbol(symbol)
			break
		}
		symbol, ok := c.symbolTable.Resolve(node.Value)
		if !ok {
			// Python resolves unknown names at runtime (NameError). Define the
			// name in the module scope so the VM can report the same error
			// instead of rejecting the program at compile time.
			symbol = c.symbolTable.OuterMost().Define(node.Value)
		}
		c.loadSymbol(symbol) // Emits appropriate Get instruction

	case *ast.LetStatement: // Assignment
		symbol := c.symbolTable.Define(node.Name.Value) // Define or update symbol
		err := c.Compile(node.Value)                    // Compile the value first
		if err != nil {
			return err
		}
		c.storeSymbol(symbol) // Emits appropriate Set instruction
		if c.scopeIndex == 0 && node.Name != nil {
			if constant := c.evalConstant(node.Value); constant != nil {
				c.constValues[node.Name.Value] = constant
			}
		}

	case *ast.AssignStatement:
		if c.scopeIndex == 0 && node.Operator == "=" {
			if identifier, ok := node.Target.(*ast.Identifier); ok {
				if constant := c.evalConstant(node.Value); constant != nil {
					c.constValues[identifier.Value] = constant
				}
			}
		}
		return c.compileAssignment(node.Target, node.Operator, node.Value)

	case *ast.DelStatement:
		switch target := node.Target.(type) {
		case *ast.Identifier:
			symbol, ok := c.symbolTable.Resolve(target.Value)
			if !ok {
				return fmt.Errorf(consts.VMErrUndefinedVariableS, target.Value)
			}
			c.emit(OpNull)
			c.storeSymbol(symbol)
		case *ast.IndexExpression:
			if err := c.Compile(target.Left); err != nil {
				return err
			}
			if err := c.Compile(target.Index); err != nil {
				return err
			}
			c.emit(OpDelIndex)
		default:
			return fmt.Errorf(consts.VMErrUnsupportedDelTargetT, node.Target)
		}

	case *ast.AssertStatement:
		if err := c.Compile(node.Condition); err != nil {
			return err
		}
		skipPos := c.emit(OpJumpIfTruthy, 9999)
		if node.Message != nil {
			call := &ast.CallExpression{
				Function:  &ast.Identifier{Value: consts.AssertionError},
				Arguments: []ast.Expression{node.Message},
			}
			if err := c.Compile(call); err != nil {
				return err
			}
		} else {
			c.emit(OpConstant, c.addConstant(object.NewError(consts.AssertionError, consts.VMErrAssertionFailed)))
		}
		c.emit(OpRaise)
		c.changeOperand(skipPos, 0, len(c.currentInstructions()))

	case *ast.IfStatement:
		// --- Compile IF part ---
		// 1. Compile the 'if' condition
		err := c.Compile(node.Condition)
		if err != nil {
			return err
		}
		// Stack: [..., if_condition_result]

		// 2. Emit OpJumpNotTruthy with placeholder for skipping 'if' body
		// Jumps if the 'if' condition is FALSE
		ifJumpNotTruthyPos := c.emit(OpJumpNotTruthy, 9999)
		// Stack: [] (OpJumpNotTruthy consumes the condition result)

		// 3. Compile the 'if' consequence block
		err = c.Compile(node.Consequence)
		if err != nil {
			return err
		}
		// // Ensure stack is clean after consequence (remove potential leftover value)
		// if !c.lastInstructionIs(OpReturnValue) && !c.lastInstructionIs(OpReturn) { // Added check
		// 	c.emit(OpPop)
		// }

		// 4. Emit OpJump to skip over 'elif'/'else' blocks (placeholder)
		// This jump executes ONLY if the 'if' consequence was executed.
		ifEndJumpPos := c.emit(OpJump, 9999)

		// 5. Patch the 'if' jump: OpJumpNotTruthy jumps here if condition was false
		afterIfConsequencePos := len(c.currentInstructions())
		c.changeOperand(ifJumpNotTruthyPos, 0, afterIfConsequencePos)

		// --- Compile ELIF parts ---
		elifEndJumpPositions := []int{} // Store end jump positions for each elif block

		for _, elifBlock := range node.ElifBlocks {
			// Position where this elif block starts execution
			// currentElifStartPos := len(c.currentInstructions())

			// 1. Compile the 'elif' condition
			err = c.Compile(elifBlock.Condition)
			if err != nil {
				return err
			}
			// Stack: [..., elif_condition_result]

			// 2. Emit OpJumpNotTruthy for this elif (placeholder)
			// Jumps if the 'elif' condition is FALSE
			elifJumpNotTruthyPos := c.emit(OpJumpNotTruthy, 9999)
			// Stack: []

			// 3. Compile the 'elif' consequence block
			err = c.Compile(elifBlock.Consequence)
			if err != nil {
				return err
			}
			// if !c.lastInstructionIs(OpReturnValue) && !c.lastInstructionIs(OpReturn) { // Added check
			// 	c.emit(OpPop) // Clean up stack
			// }

			// 4. Emit OpJump to skip remaining elif/else (placeholder)
			// Executes if this elif consequence ran
			elifEndJumpPos := c.emit(OpJump, 9999)
			elifEndJumpPositions = append(elifEndJumpPositions, elifEndJumpPos)

			// 5. Patch the 'elif' jump: OpJumpNotTruthy jumps here if condition was false
			afterElifConsequencePos := len(c.currentInstructions())
			c.changeOperand(elifJumpNotTruthyPos, 0, afterElifConsequencePos)
		}

		// --- Compile ELSE part (if exists) ---
		if node.Alternative != nil {
			// Position where else block starts (target for last if/elif jump)
			// This is the current position.

			// Compile the 'else' block
			err = c.Compile(node.Alternative)
			if err != nil {
				return err
			}
			// if !c.lastInstructionIs(OpReturnValue) && !c.lastInstructionIs(OpReturn) { // Added check
			// 	c.emit(OpPop) // Clean up stack
			// }

		} else {
			// If there's no 'else' block, and all if/elif conditions were false,
			// execution jumps to the end. We don't need to explicitly push NULL here,
			// as the VM stack should be empty if no block executed and popped its condition.
			// If the entire if/elif/else was an ExpressionStatement, the outer
			// OpPop would handle it. If it's just a statement, nothing needs to be pushed.
		}

		// --- Patch END Jumps ---
		// Position after the entire if/elif/else structure
		afterAllPos := len(c.currentInstructions())

		// Patch the jump from the 'if' consequence
		c.changeOperand(ifEndJumpPos, 0, afterAllPos)

		// Patch the jumps from each 'elif' consequence
		for _, pos := range elifEndJumpPositions {
			c.changeOperand(pos, 0, afterAllPos)
		}

	case *ast.ReturnStatement:
		if node.ReturnValue == nil { // `return` (implicitly None)
			c.emit(OpReturn) // Special opcode for returning Null
		} else {
			err := c.Compile(node.ReturnValue)
			if err != nil {
				return err
			}
			c.emit(OpReturnValue) // Return value on top of stack
		}

	// --- Collections ---
	case *ast.ListLiteral:
		for _, el := range node.Elements {
			err := c.Compile(el)
			if err != nil {
				return err
			}
		}
		c.emit(OpArray, len(node.Elements))

	case *ast.TupleLiteral:
		for _, el := range node.Elements {
			err := c.Compile(el)
			if err != nil {
				return err
			}
		}
		c.emit(OpTuple, len(node.Elements))

	case *ast.SetLiteral:
		for _, el := range node.Elements {
			err := c.Compile(el)
			if err != nil {
				return err
			}
		}
		c.emit(OpSet, len(node.Elements))

	case *ast.DictLiteral:
		// Sort keys for deterministic compilation/hashing order
		keys := node.Keys
		if len(keys) == 0 {
			for k := range node.Pairs {
				keys = append(keys, k)
			}
			sort.Slice(keys, func(i, j int) bool {
				return keys[i].String() < keys[j].String() // Simple string comparison of AST nodes
			})
		}

		for _, k := range keys {
			v := node.Pairs[k]
			err := c.Compile(k) // Push key
			if err != nil {
				return err
			}
			err = c.Compile(v) // Push value
			if err != nil {
				return err
			}
		}
		c.emit(OpHash, len(node.Pairs)) // Emit with number of key-value PAIRS

	case *ast.SliceExpression:
		if err := c.Compile(node.Left); err != nil {
			return err
		}
		for _, part := range []ast.Expression{node.Start, node.Stop, node.Step} {
			if part == nil {
				c.emit(OpNull)
				continue
			}
			if err := c.Compile(part); err != nil {
				return err
			}
		}
		c.emit(OpSlice)

	case *ast.IndexExpression: // e.g., my_list[index]
		err := c.Compile(node.Left) // Collection
		if err != nil {
			return err
		}
		err = c.Compile(node.Index) // Index
		if err != nil {
			return err
		}
		c.emit(OpIndex)

	// --- Attribute Access ---
	case *ast.DotExpression: // e.g., object.attribute
		err := c.Compile(node.Left) // Compile the object
		if err != nil {
			return err
		}
		nameIndex := c.addConstant(&object.String{Value: node.Identifier.Value}) // Add name to constants
		c.emit(OpGetAttribute, nameIndex)                                        // Emit GetAttribute

	// --- Function Calls ---
	case *ast.CallExpression:
		if err := c.Compile(node.Function); err != nil {
			return err
		}

		positional := make([]ast.Expression, 0, len(node.Arguments))
		keywords := make([]*ast.KeywordArgument, 0)
		kwUnpacks := make([]ast.Expression, 0)
		starMask := 0
		for _, arg := range node.Arguments {
			switch value := arg.(type) {
			case *ast.KeywordArgument:
				keywords = append(keywords, value)
			case *ast.StarredArgument:
				if value.IsKwUnpack {
					kwUnpacks = append(kwUnpacks, value.Value)
					continue
				}
				starMask |= 1 << len(positional)
				positional = append(positional, value.Value)
			default:
				positional = append(positional, arg)
			}
		}

		for _, arg := range positional {
			if err := c.Compile(arg); err != nil {
				return err
			}
		}

		if starMask != 0 && len(keywords) == 0 && len(kwUnpacks) == 0 {
			c.emit(OpCallStar, len(positional), starMask)
			break
		}

		if len(keywords) == 0 && len(kwUnpacks) == 0 {
			c.emit(OpCall, len(positional))
			break
		}

		for _, keyword := range keywords {
			nameIndex := c.addConstant(&object.String{Value: keyword.Name.Value})
			c.emit(OpConstant, nameIndex)
			if err := c.Compile(keyword.Value); err != nil {
				return err
			}
		}
		c.emit(OpHash, len(keywords))
		for _, expr := range kwUnpacks {
			if err := c.Compile(expr); err != nil {
				return err
			}
			c.emit(OpDictMerge)
		}
		if starMask != 0 {
			c.emit(OpCallStarKw, len(positional), starMask)
		} else {
			c.emit(OpCallKw, len(positional))
		}

	case *ast.YieldExpression:
		if node.Value != nil {
			if err := c.Compile(node.Value); err != nil {
				return err
			}
		} else {
			c.emit(OpNull)
		}
		c.emit(OpYield)

	case *ast.AwaitExpression:
		if err := c.Compile(node.Expression); err != nil {
			return err
		}
		c.emit(OpYield)

	case *ast.GlobalStatement:
		root := c.symbolTable.OuterMost()
		for _, name := range node.Names {
			symbol, ok := root.store[name.Value]
			if !ok {
				symbol = root.Define(name.Value)
			}
			c.symbolTable.store[name.Value] = symbol
		}

	case *ast.WithStatement:
		return c.compileWithStatement(node)

	// --- Imports ---
	case *ast.ImportStatement:
		moduleName := node.Name.Value
		nameIndex := c.addConstant(&object.String{Value: moduleName})
		c.emit(OpImportName, nameIndex)
		boundName := moduleName
		if node.Alias != nil {
			boundName = node.Alias.Value
		}
		symbol := c.symbolTable.Define(boundName)
		c.storeSymbol(symbol)

	case *ast.FromImportStatement:
		moduleName, ok := modulePathName(node.ModulePath)
		if !ok {
			return fmt.Errorf(consts.VMErrUnsupportedFromImportModulePathT, node.ModulePath)
		}
		nameIndex := c.addConstant(&object.String{Value: moduleName})
		c.emit(OpImportName, nameIndex)
		moduleSymbol := c.symbolTable.Define("__imported_module")
		c.storeSymbol(moduleSymbol)
		for _, pair := range node.Names {
			c.loadSymbol(moduleSymbol)
			attrIndex := c.addConstant(&object.String{Value: pair.OriginalName.Value})
			c.emit(OpGetAttribute, attrIndex)
			boundName := pair.OriginalName.Value
			if pair.Alias != nil {
				boundName = pair.Alias.Value
			}
			symbol := c.symbolTable.Define(boundName)
			c.storeSymbol(symbol)
		}

	case *ast.LambdaLiteral:
		body := &ast.BlockStatement{
			Statements: []ast.Statement{
				&ast.ReturnStatement{ReturnValue: node.Body},
			},
		}
		literal := &ast.FunctionLiteral{
			Token:      node.Token,
			Parameters: node.Parameters,
			Body:       body,
		}
		compiledFn, freeSymbols, err := c.compileFunction(literal, consts.Lambda)
		if err != nil {
			return err
		}
		fnConstIdx := c.addConstant(compiledFn)
		for _, s := range freeSymbols {
			c.loadSymbol(s)
		}
		c.emit(OpClosure, fnConstIdx, len(freeSymbols))

	// --- Placeholders for unsupported/complex features ---
	case *ast.FunctionLiteral: // Standalone functions or lambdas
		funcName := ""
		if node.Name != nil {
			funcName = node.Name.Value
		}
		compiledFn, freeSymbols, err := c.compileFunction(node, funcName) // Use helper
		if err != nil {
			return err
		}
		fnConstIdx := c.addConstant(compiledFn) // Add core.CompiledFunction
		for _, s := range freeSymbols {
			c.loadSymbol(s)
		} // Load free vars
		c.emit(OpClosure, fnConstIdx, len(freeSymbols)) // Emit OpClosure

	// ... make sure the *ast.LetStatement case still exists ...
	// It will compile the FunctionLiteral (which emits OpClosure)
	// and then storeSymbol will emit OpSetGlobal/Local for the function name.
	case *ast.ClassStatement:
		className := node.Name.Value
		nameConstIdx := c.addConstant(&object.String{Value: className})

		// --- Push Class Name FIRST ---
		debugf(">>> Compiler: Pushing Class Name Constant: %s (idx %d)\n", className, nameConstIdx)
		c.emit(OpConstant, nameConstIdx)
		// Stack Runtime Goal: [..., ClassNameString]

		for _, base := range node.Superclasses {
			if err := c.Compile(base); err != nil {
				return fmt.Errorf(consts.VMErrErrorCompilingBaseClassSW, base.String(), err)
			}
		}

		classSymbol := c.symbolTable.Define(className)
		numMethods := 0
		numClassVars := 0
		classBodyAliases := make(map[string]Symbol)
		type classMember struct {
			name    string
			symbol  Symbol
			nameIdx int
		}
		var methods []classMember
		var classVars []classMember
		// Compile methods first so class-body expressions can refer to them.
		debugf(">>> Compiler: Starting method compilation for class %s\n", className)
		for _, stmt := range node.Body.Statements {
			// Expect methods to be defined via LetStatement(Name, FunctionLiteral) due to parser
			if letStmt, ok := stmt.(*ast.LetStatement); ok {
				if fnLit, okLit := letStmt.Value.(*ast.FunctionLiteral); okLit {
					methodName := letStmt.Name.Value
					debugf(">>> Compiler: Compiling method: %s\n", methodName)
					if fnLit.Name == nil {
						fnLit.Name = letStmt.Name
					}
					if fnLit.Name.Value != methodName {
						return fmt.Errorf(consts.VMErrInternalCompilerErrorMismatchedASTNamesFor, methodName)
					}

					compiledFn, freeSymbols, err := c.compileFunction(fnLit, methodName)
					if err != nil {
						return fmt.Errorf(consts.VMErrErrorCompilingMethodSW, methodName, err)
					}
					fnConstIdx := c.addConstant(compiledFn)
					debugf("    Compiled method %s -> core.CompiledFunction constIdx=%d\n", methodName, fnConstIdx)

					if len(freeSymbols) > 0 {
						debugf("    Loading %d free vars for method %s\n", len(freeSymbols), methodName)
						for _, s := range freeSymbols {
							c.loadSymbol(s)
						}
					}

					for _, decorator := range fnLit.Decorators {
						if err := c.Compile(decorator); err != nil {
							return fmt.Errorf(consts.VMErrErrorCompilingDecoratorForMethodSW, methodName, err)
						}
					}

					debugf("    Emitting OpClosure for method '%s' (fnIdx %d, free %d)\n", methodName, fnConstIdx, len(freeSymbols))
					c.emit(OpClosure, fnConstIdx, len(freeSymbols))
					for range fnLit.Decorators {
						c.emit(OpCall, 1)
					}

					methodSymbol := c.symbolTable.Define("$class:" + className + ":" + methodName)
					classBodyAliases[methodName] = methodSymbol
					c.storeSymbol(methodSymbol)
					methods = append(methods, classMember{
						name:    methodName,
						symbol:  methodSymbol,
						nameIdx: c.addConstant(&object.String{Value: methodName}),
					})
				} else {
					c.classBodyAliases = classBodyAliases
					err := c.Compile(letStmt.Value)
					c.classBodyAliases = nil
					if err != nil {
						return fmt.Errorf(consts.VMErrErrorCompilingClassVariableSW, letStmt.Name.Value, err)
					}
					varSymbol := c.symbolTable.Define("$class:" + className + ":var:" + letStmt.Name.Value)
					classBodyAliases[letStmt.Name.Value] = varSymbol
					c.storeSymbol(varSymbol)
					classVars = append(classVars, classMember{
						name:    letStmt.Name.Value,
						symbol:  varSymbol,
						nameIdx: c.addConstant(&object.String{Value: letStmt.Name.Value}),
					})
				}
			} else if assignStmt, ok := classBodyAssignment(stmt); ok {
				if ident, ok := assignStmt.Target.(*ast.Identifier); ok && assignStmt.Operator == "=" {
					c.classBodyAliases = classBodyAliases
					err := c.Compile(assignStmt.Value)
					c.classBodyAliases = nil
					if err != nil {
						return fmt.Errorf(consts.VMErrErrorCompilingClassVariableSW, ident.Value, err)
					}
					varSymbol := c.symbolTable.Define("$class:" + className + ":var:" + ident.Value)
					classBodyAliases[ident.Value] = varSymbol
					c.storeSymbol(varSymbol)
					classVars = append(classVars, classMember{
						name:    ident.Value,
						symbol:  varSymbol,
						nameIdx: c.addConstant(&object.String{Value: ident.Value}),
					})
					continue
				}
				debugf(consts.VMErrWarningCompilerIgnoringStatementInClassBody, stmt)
			} else if _, isPass := stmt.(*ast.PassStatement); !isPass {
				debugf(consts.VMErrWarningCompilerIgnoringNonAssignmentNonDef, stmt)
			}
		}

		// OpBuildClass pops class variables first and methods last.
		for _, member := range classVars {
			c.loadSymbol(member.symbol)
			c.emit(OpConstant, member.nameIdx)
		}
		for _, member := range methods {
			c.emit(OpConstant, member.nameIdx)
			c.loadSymbol(member.symbol)
		}
		numMethods = len(methods)
		numClassVars = len(classVars)
		debugf(">>> Compiler: Finished method compilation for class %s. Found %d methods.\n", className, numMethods)

		// Emit OpBuildClass (operand is number of methods pushed)
		debugf(">>> Compiler: Emitting OpBuildClass(%d)\n", numMethods)
		c.emit(OpBuildClass, numMethods, numClassVars, len(node.Superclasses))
		// Stack Runtime Goal after OpBuildClass: [..., VmClassObject]

		// Store the resulting Class object in the outer scope
		debugf(">>> Compiler: Storing class %s using symbol %+v\n", className, classSymbol)
		c.storeSymbol(classSymbol) // Emit OpSetGlobal/Local

	case *ast.ListComprehension:
		// Compile the comprehension as a hidden function that is immediately called.
		// The hidden function takes the iterable as its only argument.
		err := c.compileComprehension(
			"<listcomp>",
			node.Element,
			node.Variable,
			node.Iterable,
			node.Condition,
			OpArray,
			"append",
		)
		if err != nil {
			return err
		}

	case *ast.SetComprehension:
		// Compile the comprehension as a hidden function that is immediately called.
		// The hidden function takes the iterable as its only argument.
		err := c.compileComprehension(
			"<setcomp>",
			node.Element,
			node.Variable,
			node.Iterable,
			node.Condition,
			OpSet,
			"add",
		)
		if err != nil {
			return err
		}

	case *ast.ForStatement:
		// 1. Compile the iterable expression
		err := c.Compile(node.Iterable)
		if err != nil {
			return err
		}
		// Stack: [..., iterable_object]

		// 2. Emit OpGetIter to get the iterator
		c.emit(OpGetIter)
		// Stack: [..., iterator_object]

		// --- Loop Setup ---
		// 3. Mark the start of the loop iteration logic (target for continue)
		loopStartPos := len(c.currentInstructions())

		// 4. Emit OpForIter with a placeholder jump offset (for loop exhaustion)
		opForIterPos := c.emit(OpForIter, 9999)
		// If continues: Stack: [..., iterator_object, next_item]
		// If exhausted: Jumps to afterLoopPos (defined below), pops iterator

		// --- Enter Loop Context ---
		c.enterLoop(loopStartPos) // Provide the 'continue' target address
		// --------------------------

		// --- Assignment Logic ---
		if len(node.Variables) > 0 {
			// 5a. Unpack multiple variables
			numVars := len(node.Variables)
			c.emit(OpUnpackSequence, numVars)
			// Stack: [..., iterator_object, var_N, ..., var_1, var_0]

			for i := 0; i < numVars; i++ {

				symbol := c.symbolTable.Define(node.Variables[i].Value)
				c.storeSymbol(symbol)
			}
			// Stack: [..., iterator_object]
		} else if node.Variable != nil {
			// 5b. Define the single loop variable
			symbol := c.symbolTable.Define(node.Variable.Value)

			// 6b. Emit instruction to store the next_item into the loop variable
			c.storeSymbol(symbol) // Pops next_item
			// Stack: [..., iterator_object]
		} else {
			// Should not happen with a valid parser
			return fmt.Errorf(consts.VMErrInternalCompilerErrorForStatementHasNoLoop)
		}
		// --- End Assignment ---

		// --- Compile Body (Now inside loop context) ---
		// 7. Compile the loop body. break/continue will use c.loopCtx.
		err = c.Compile(node.Body)
		if err != nil {
			// Important: Leave loop context even if body compilation fails,
			// otherwise subsequent code might think it's still in a loop.
			_ = c.leaveLoop() // Discard context data on error
			return err
		}
		// --------------------------------------------

		// --- Loop Continuation ---
		// 8. Emit jump back to the start of the loop iteration (to OpForIter)
		c.emit(OpJump, loopStartPos)

		// --- Loop Exit & Patching ---
		// 9. Mark the position *after* the loop (target for OpForIter jump on exhaustion AND break jumps)
		afterLoopPos := len(c.currentInstructions())

		// 10. Patch the OpForIter jump offset to point after the loop
		c.changeOperand(opForIterPos, 0, afterLoopPos)

		// --- Leave Loop Context and Patch Breaks ---
		// 11. Pop the loop context and patch any break jumps emitted within the body
		leavingCtx := c.leaveLoop()
		for _, breakJumpPos := range leavingCtx.BreakPatchPositions {
			c.changeOperand(breakJumpPos, 0, afterLoopPos) // Patch breaks to jump after the loop
		}
		// -------------------------------------------

	case *ast.WhileStatement:
		conditionPos := len(c.currentInstructions()) // Target for continue/loop jump

		// --- Enter Loop Context ---
		c.enterLoop(conditionPos)
		// --------------------------

		err := c.Compile(node.Condition)
		if err != nil { /* c.leaveLoop(); */
			return err
		} // Handle error
		jumpNotTruthyPos := c.emit(OpJumpNotTruthy, 9999)

		// --- Compile Body (Now inside loop context) ---
		err = c.Compile(node.Body)
		if err != nil { /* c.leaveLoop(); */
			return err
		} // Handle error
		// --------------------------------------------

		// --- Jump back ---
		c.emit(OpJump, conditionPos)

		afterLoopPos := len(c.currentInstructions())
		c.changeOperand(jumpNotTruthyPos, 0, afterLoopPos)

		// --- Leave Loop Context and Patch Breaks ---
		leavingCtx := c.leaveLoop()
		afterLoopJumpTarget := len(c.currentInstructions()) // Breaks jump here
		for _, breakJumpPos := range leavingCtx.BreakPatchPositions {
			c.changeOperand(breakJumpPos, 0, afterLoopJumpTarget)
		}

	case *ast.PassStatement:
		// No operation needed
		break // Do nothing

	// case *ast.TryStatement:
	// 	// Requires OpSetupExcept, OpPopBlock, complex jump patching
	// 	return fmt.Errorf("compilation for 'try...except' not yet implemented")

	case *ast.RaiseStatement:
		if node.Exception != nil {
			if err := c.Compile(node.Exception); err != nil {
				return err
			}
		}
		c.emit(OpRaise)

	case *ast.TryStatement:
		if node.Finally != nil {
			return c.compileTryFinally(node)
		}
		// --- Compile Try Block ---
		// 1. Emit OpPushExceptionHandler with placeholder targets
		// Target 1: Where to jump if an exception occurs in the 'try' body (start of except block logic)
		// Target 2: Where 'finally' block starts (0 for now, as 'finally' not implemented)
		pushHandlerPos := c.emit(OpPushExceptionHandler, 9999, 0) // except_target=9999, finally_target=0

		// 2. Compile the 'try' block body
		err := c.Compile(node.Body)
		if err != nil {
			return err
		} // Error during compilation of try body

		// 3. Emit OpPopExceptionHandler (signals end of protected block *if no error*)
		c.emit(OpPopExceptionHandler)

		// 4. Emit OpJump to skip over all 'except' blocks if 'try' was successful
		afterTryJumpPos := c.emit(OpJump, 9999) // Placeholder end target

		// --- Compile Except Blocks ---
		// 5. Mark the start of the 'except' block execution path (target for jump-on-error)
		exceptStartPos := len(c.currentInstructions())
		// Patch the first operand (except_target) of OpPushExceptionHandler
		c.changeOperand(pushHandlerPos, 0, exceptStartPos) // Change operand at index 0 (operand 1)

		// This code path is only entered if the VM jumped here due to an exception.
		// The VM is expected to have placed the exception object on the stack.

		handlerEndJumpPositions := []int{} // Store jumps from end of each successful handler

		if len(node.Handlers) == 0 {
			// If there are no handlers, we still need something at the exceptStartPos.
			// We need to re-raise the exception.
			c.emit(OpRaise) // Assume OpRaise pops the exception and propagates it
		} else {
			for _, handler := range node.Handlers {
				// Each handler section starts here.
				// We need to check if the current exception matches this handler.
				var jumpToNextHandlerPos = -1

				if handler.Type != nil {

					// b. We need the VM to perform the check. Let's assume the VM implicitly
					//    checks the pushed type against the caught exception (which is below it).
					//    A dedicated opcode would be cleaner, but let's try without first.
					//    We'll emit OpJumpNotTruthy, assuming the VM leaves True/False on stack
					//    after an *implicit* check. This is fragile.
					//    *** REVISION: Let's add an opcode for clarity ***
					//    Okay, let's stick without a dedicated opcode for now and refine VM logic.
					//    Assume VM leaves True/False after implicit check.

					//    *** Let's refine the VM approach instead: ***
					//    The VM will handle matching. We just compile the handler body.
					//    The jump logic needs careful thought.

					//    *** Alternative Compiler Strategy: ***
					//    Emit code to get the type of the exception on stack, compare with handler type.
					//    This requires runtime type() and ==. Let's avoid this for now.

					//    *** Simplest VM-Assisted Approach: ***
					//    The VM jumps to exceptStartPos. The code here needs to figure out which handler runs.
					//    Maybe OpPushExceptionHandler should push *multiple* targets, one per handler? Complex.

					//    *** Let's stick to the linear check: ***
					//    Assume exception is on stack [..., exc_obj]
					c.emit(OpDup)
					err = c.Compile(handler.Type) // Compile type class. Stack: [..., exc_obj, exc_obj, TypeClass]
					if err != nil {
						return err
					}
					c.emit(OpIsInstance) // Pops TypeClass and the duplicate exception, leaving the original exception.
					// Stack: [..., bool_result]
					jumpToNextHandlerPos = c.emit(OpJumpNotTruthy, 9999) // Jumps if NO match
					// If matched: Stack: [] (OpJumpNotTruthy pops)
				}
				// If handler.Type was nil (bare except), we don't emit type checks; it always matches.

				// --- Handler Body Execution ---
				// If we are here, the exception matched (or it was a bare except).
				// The exception object is *still* on the stack if we didn't emit checks,
				// or consumed if checks were emitted.
				// Let's simplify: Assume VM makes exception available.

				if handler.Var != nil {
					// TODO: Emit code to somehow get the exception object and store it
					// Option 1: VM pushes it before jumping here. We just store it.
					// Option 2: A special opcode OpLoadCaughtException pushes it.
					// Let's assume Option 1 for now.
					symbol := c.symbolTable.Define(handler.Var.Value)
					c.storeSymbol(symbol) // Pops the exception object from stack
				} else {
					// If no 'as e', pop the exception object the VM put on the stack
					c.emit(OpPop)
				}

				// Compile the handler body
				err = c.Compile(handler.Body)
				if err != nil {
					return err
				}

				// After handler body, pop its exception handler marker
				// c.emit(OpPopExceptionHandler) // Pop the handler pushed by OpPushExceptionHandler

				// Jump past all other handlers and the potential re-raise
				handlerEndJump := c.emit(OpJump, 9999) // Placeholder end target
				handlerEndJumpPositions = append(handlerEndJumpPositions, handlerEndJump)

				// --- Patching for Type Check ---
				if jumpToNextHandlerPos != -1 {
					// Mark the position for the *next* handler check
					nextHandlerPos := len(c.currentInstructions())
					c.changeOperand(jumpToNextHandlerPos, 0, nextHandlerPos) // Patch jump if type didn't match
				}
			} // End loop through handlers

			// If execution reaches here, no handler matched. Re-raise.
			c.emit(OpRaise)
		} // End if len(handlers) > 0

		// --- End Jump Patching ---
		// Mark the position after the entire try...except structure
		endPos := len(c.currentInstructions())
		// Patch the jump from the successful 'try' block
		c.changeOperand(afterTryJumpPos, 0, endPos)
		// Patch jumps from the end of each successful 'except' handler
		for _, jumpPos := range handlerEndJumpPositions {
			c.changeOperand(jumpPos, 0, endPos)
		}

	case *ast.BreakStatement:
		// Check if inside a loop
		if c.loopCtx == nil {
			// Use the break token for location info
			return fmt.Errorf(consts.VMErrLineDDBreakOutsideLoop, node.Token.Line, node.Token.Column)
		}

		// Emit OpJump with placeholder, store position for later patching
		breakJumpPos := c.emit(OpJump, 9999)
		c.loopCtx.BreakPatchPositions = append(c.loopCtx.BreakPatchPositions, breakJumpPos)

	case *ast.ContinueStatement:
		// Check if inside a loop
		if c.loopCtx == nil {
			// Use the continue token for location info
			return fmt.Errorf(consts.VMErrLineDDContinueOutsideLoop, node.Token.Line, node.Token.Column)
		}

		// Emit OpJump to the stored start position of the current loop
		// NOTE: We assume the stack is clean *before* the continue statement
		// executes. If 'continue' could follow an expression whose value
		// needs popping, we'd emit OpPop before OpJump here. For simplicity,
		// assume stack is clean (e.g., `if cond: continue`).
		c.emit(OpJump, c.loopCtx.StartPos)

	default:
		return fmt.Errorf(consts.VMErrUnsupportedNodeTypeForCompilationT, node)
	}
	return nil
}

// Bytecode returns the compiled bytecode for the main scope.
func (c *Compiler) Bytecode() *Bytecode {
	return &Bytecode{
		Instructions: c.scopes[c.scopeIndex].instructions,
		Constants:    c.constants,
		GlobalNames:  c.symbolTable.OuterMost().globalNames,
	}
}

// --- Helper Methods ---

// addConstant adds an object to the *global* constant pool and returns its index.
func (c *Compiler) addConstant(obj object.Object) int {
	c.constants = append(c.constants, obj)
	return len(c.constants) - 1
}

// emit generates bytecode instructions and adds them to the *current* scope.
func (c *Compiler) emit(op Opcode, operands ...int) int {
	ins := Make(op, operands...)
	pos := c.addInstruction(ins)
	c.setLastInstruction(op, pos)
	return pos
}

// addInstruction appends instructions to the *current* scope's byte
func (c *Compiler) addInstruction(ins []byte) int {
	posNewInstruction := len(c.currentInstructions())
	c.scopes[c.scopeIndex].instructions = append(c.currentInstructions(), ins...)
	return posNewInstruction
}

// setLastInstruction updates tracking info for the *current* scope.
func (c *Compiler) setLastInstruction(op Opcode, pos int) {
	previous := c.scopes[c.scopeIndex].lastInstruction
	last := EmittedInstruction{Opcode: op, Position: pos}
	c.scopes[c.scopeIndex].previousInstruction = previous
	c.scopes[c.scopeIndex].lastInstruction = last
}

// lastInstructionIs checks the last emitted instruction in the *current* scope.
func (c *Compiler) lastInstructionIs(op Opcode) bool {
	if len(c.currentInstructions()) == 0 {
		return false
	}
	return c.scopes[c.scopeIndex].lastInstruction.Opcode == op
}

// removeLastPop removes the last instruction if it was OpPop in the *current* scope.
func (c *Compiler) removeLastPop() {
	if c.lastInstructionIs(OpPop) {
		last := c.scopes[c.scopeIndex].lastInstruction
		c.scopes[c.scopeIndex].instructions = c.currentInstructions()[:last.Position]
		c.scopes[c.scopeIndex].lastInstruction = c.scopes[c.scopeIndex].previousInstruction
	}
}

// currentInstructions gets the instructions for the current compilation scope.
func (c *Compiler) currentInstructions() Instructions {
	return c.scopes[c.scopeIndex].instructions
}

// enterScope creates a new compilation scope (e.g., for functions).
func (c *Compiler) enterScope() {
	scope := CompilationScope{
		instructions:        Instructions{},
		lastInstruction:     EmittedInstruction{},
		previousInstruction: EmittedInstruction{},
	}
	c.scopes = append(c.scopes, scope)
	c.scopeIndex++
	// Create and push a new symbol table for the nested scope
	c.symbolTable = NewEnclosedSymbolTable(c.symbolTable)
}

// leaveScope pops the current compilation scope and returns its instructions.
func (c *Compiler) leaveScope() Instructions {
	instructions := c.currentInstructions()

	c.lastSymbolTable = c.symbolTable // Store table *before* popping

	c.scopes = c.scopes[:len(c.scopes)-1]
	c.scopeIndex--
	// Pop the symbol table
	c.symbolTable = c.symbolTable.Outer
	return instructions
}

// GetFinalSymbolTable returns the symbol table of the *last completed scope*.
// This is typically the outermost scope after compilation finishes.
func (c *Compiler) GetFinalSymbolTable() *SymbolTable {
	if c.symbolTable != nil {
		return c.symbolTable
	}
	return c.lastSymbolTable
}

// GetNumDefinitions returns the number of definitions from the
// symbol table of the *last completed scope* (usually the main program
// or the last function compiled).
// GetNumDefinitions still uses the logic based on the stored table
func (c *Compiler) GetNumDefinitions() int {
	st := c.GetFinalSymbolTable() // Use the new getter
	if st != nil {
		return st.numDefinitions
	}
	return 0
}

// compileComprehension is a generic helper to compile list/set/dict comprehensions.
func (c *Compiler) compileComprehension(
	compName string,
	element ast.Expression,
	variable *ast.Identifier,
	iterable ast.Expression,
	condition ast.Expression,
	collectionOp Opcode, // OpArray, OpSet, OpHash
	addMethodName string, // "append" for lists, "add" for sets
) error {
	// 1. Compile the comprehension's logic into a function that takes the iterable as an argument.
	c.enterScope()
	c.symbolTable.DefineFunctionName(compName)
	c.symbolTable.Define("_iterable_arg") // This becomes local variable 0 in the new scope

	// a. Create the empty result collection and store it in a local.
	c.emit(collectionOp, 0)
	resultSymbol := c.symbolTable.Define("_result") // This becomes local variable 1
	c.storeSymbol(resultSymbol)

	// b. Get the iterator from the iterable argument (which is local 0).
	iterableSymbol, _ := c.symbolTable.Resolve("_iterable_arg")
	c.loadSymbol(iterableSymbol)
	c.emit(OpGetIter)

	// c. The main loop setup.
	loopStartPos := len(c.currentInstructions())
	opForIterPos := c.emit(OpForIter, 9999) // Pops iterator on finish and jumps to afterLoopPos.

	// d. Inside the loop, store the iterated value in the loop variable.
	loopVarSymbol := c.symbolTable.Define(variable.Value) // This becomes local variable 2
	c.storeSymbol(loopVarSymbol)                          // Pops item from `OpForIter`

	// e. Handle the optional `if` condition.
	var jumpPastAddPos = -1
	if condition != nil {
		err := c.Compile(condition)
		if err != nil {
			c.leaveScope()
			return err
		}
		jumpPastAddPos = c.emit(OpJumpNotTruthy, 9999) // If false, jump over the add logic.
	}

	// f. The logic to add the element to the collection.
	addNameIdx := c.addConstant(&object.String{Value: addMethodName})
	c.loadSymbol(resultSymbol)         // Push the result collection.
	c.emit(OpGetAttribute, addNameIdx) // Get its `append` or `add` method.
	err := c.Compile(element)          // Compile and push the element to add.
	if err != nil {
		c.leaveScope()
		return err
	}
	c.emit(OpCall, 1) // Call the add/append method.
	c.emit(OpPop)     // Pop the `None` result from the method call.

	// g. Patch the `if` jump (if it exists).
	if condition != nil {
		afterAddPos := len(c.currentInstructions())
		c.changeOperand(jumpPastAddPos, 0, afterAddPos)
	}

	// h. Jump back to the start of the loop.
	c.emit(OpJump, loopStartPos)

	// i. Patch the `for` loop's exit jump to land here.
	afterLoopPos := len(c.currentInstructions())
	c.changeOperand(opForIterPos, 0, afterLoopPos)

	// j. Return the final collection from the hidden function.
	c.loadSymbol(resultSymbol)
	c.emit(OpReturnValue)
	// --- End of hidden function body ---

	// 2. Finalize the compiled function object.
	freeSymbols := c.symbolTable.FreeSymbols
	numLocals := c.symbolTable.numDefinitions
	instructions := c.leaveScope()

	compiledFn := &CompiledFunction{
		Instructions:  instructions,
		NumLocals:     numLocals,
		NumParameters: 1, // Takes one argument: the iterable
		Name:          compName,
	}
	fnConstIdx := c.addConstant(compiledFn)

	// 3. In the outer scope, emit code to create the closure for the hidden function.
	for _, s := range freeSymbols {
		c.loadSymbol(s)
	}
	c.emit(OpClosure, fnConstIdx, len(freeSymbols)) // Pushes the closure onto the stack.

	// 4. Now, compile the iterable expression, pushing the iterable object onto the stack.
	err = c.Compile(iterable)
	if err != nil {
		return err
	}
	// Runtime stack is now: [..., closure, iterable]

	// 5. Call the closure with the iterable as its argument.
	c.emit(OpCall, 1)
	// The result (the final collection) is now on top of the stack.

	return nil
}

// changeOperand modifies a specific operand of an instruction at a given position.
// opPos: The starting byte position of the instruction in the byte
// operandIndex: The zero-based index of the operand within the instruction to modify (0 for first, 1 for second, etc.).
// newValue: The new integer value for the operand.
func (c *Compiler) changeOperand(opPos int, operandIndex int, newValue int) {
	instructions := c.currentInstructions()

	// 1. Basic Bounds Check for opPos
	if opPos < 0 || opPos >= len(instructions) {
		panic(fmt.Sprintf(consts.VMErrChangeOperandInvalidOpPosDInstructionLengthD, opPos, len(instructions)))
	}

	op := Opcode(instructions[opPos])
	def, err := Lookup(byte(op)) // Get Definition and error
	if err != nil {
		panic(fmt.Sprintf(consts.VMErrChangeOperandErrorLookingUpOpcodeDAt, op, opPos, err))
	}

	// 2. Check if the operandIndex is valid for this opcode
	if operandIndex < 0 || operandIndex >= len(def.OperandWidths) {
		panic(fmt.Sprintf(consts.VMErrChangeOperandInvalidOperandIndexDForOpcode,
			operandIndex, def.Name, len(def.OperandWidths)))
	}

	// 3. Calculate the byte offset within the instruction for the target operand
	operandOffset := 1 // Start after the opcode byte itself
	for i := 0; i < operandIndex; i++ {
		operandOffset += def.OperandWidths[i] // Add widths of preceding operands
	}

	// 4. Get the width (in bytes) of the target operand
	operandWidth := def.OperandWidths[operandIndex]

	// 5. Check bounds for writing the operand
	writeStartPos := opPos + operandOffset
	writeEndPos := writeStartPos + operandWidth
	if writeEndPos > len(instructions) {
		panic(fmt.Sprintf(consts.VMErrChangeOperandCalculatedWritePositionDDIs,
			writeStartPos, writeEndPos, def.Name, opPos, len(instructions)))
	}

	// 6. Write the new value based on the operand width
	switch operandWidth {
	case 1: // uint8
		if newValue < 0 || newValue > 255 {
			panic(fmt.Sprintf(consts.VMErrChangeOperandNewValueDOutOfRange, newValue, operandIndex, def.Name))
		}
		instructions[writeStartPos] = byte(newValue)
	case 2: // uint16
		if newValue < 0 || newValue > 65535 {
			panic(fmt.Sprintf(consts.VMErrChangeOperandNewValueDOutOfRange2, newValue, operandIndex, def.Name))
		}
		binary.BigEndian.PutUint16(instructions[writeStartPos:writeEndPos], uint16(newValue))
	// Add case 4 for uint32 etc. if needed later
	default:
		// Panic if an unsupported operand width is defined
		panic(fmt.Sprintf(consts.VMErrChangeOperandUnsupportedOperandWidthDDefinedFor, operandWidth, def.Name))
	}
}

// replaceLastPopWithReturn replaces the last OpPop with OpReturn.
func (c *Compiler) replaceLastPopWithReturn() {
	lastPos := c.scopes[c.scopeIndex].lastInstruction.Position
	c.replaceInstruction(lastPos, Make(OpReturn)) // Assumes OpPop and OpReturn have same length (0 operands)
	// Update last instruction tracking
	c.scopes[c.scopeIndex].lastInstruction.Opcode = OpReturn
}

// replaceInstruction replaces bytecode at a given position.
// NOTE: This basic version assumes newInstruction has the same length as replaced one.
func (c *Compiler) replaceInstruction(pos int, newInstruction []byte) {
	ins := c.currentInstructions()
	for i := 0; i < len(newInstruction); i++ {
		if pos+i < len(ins) {
			ins[pos+i] = newInstruction[i]
		} else {
			// This case should ideally not happen if replacing same-length opcodes
			panic(consts.VMErrReplaceInstructionResultedInOutOfBoundsWrite)
		}
	}
}

// loadSymbol emits the correct Get opcode based on the symbol's scope.
func (c *Compiler) loadSymbol(s Symbol) {
	switch s.Scope {
	case GlobalScope:
		c.emit(OpGetGlobal, s.Index)
	case LocalScope:
		c.emit(OpGetLocal, s.Index)
	case BuiltinScope:
		c.emit(OpGetBuiltin, s.Index)
	case FreeScope:
		c.emit(OpGetFree, s.Index)
	case FunctionScope:
		c.emit(OpGetCurrentClosure)
	case ParentLocalScope:
		c.emit(OpGetParentLocal, s.Index)
	default:
		// Should not happen if symbol table is correct
		panic(fmt.Sprintf(consts.VMErrUnknownSymbolScopeSForS, s.Scope, s.Name))
	}
}

// storeSymbol emits the correct Set opcode based on the symbol's scope.
func (c *Compiler) storeSymbol(s Symbol) {
	switch s.Scope {
	case GlobalScope:
		c.emit(OpSetGlobal, s.Index)
	case LocalScope:
		c.emit(OpSetLocal, s.Index)
	case FreeScope:
		c.emit(OpSetFree, s.Index)
	default:
		// Cannot store to Builtin or Function scopes
		panic(fmt.Sprintf(consts.VMErrCannotStoreSymbolWithScopeSFor, s.Scope, s.Name))
	}
}

// --- Symbol Table (Enhanced for Scopes) ---

// Symbol represents a variable or function name in a scope.
type Symbol struct {
	Name  string
	Scope SymbolScope
	Index int // Index within its scope (local index, global index, builtin index, free index)
}

// SymbolScope indicates where a symbol is defined.
type SymbolScope string

const (
	GlobalScope      SymbolScope = "GLOBAL"
	LocalScope       SymbolScope = "LOCAL"
	BuiltinScope     SymbolScope = "BUILTIN"
	FreeScope        SymbolScope = "FREE"
	FunctionScope    SymbolScope = "FUNCTION" // For the function's own name
	ParentLocalScope SymbolScope = "PARENT_LOCAL"
)

// SymbolTable manages symbols for a single scope.
type SymbolTable struct {
	Outer          *SymbolTable      // Enclosing scope's table
	store          map[string]Symbol // Symbols defined in *this* scope
	numDefinitions int               // Count of symbols defined *in this scope*
	FreeSymbols    []Symbol          // List of free variables used in this scope
	globalNames    map[string]int    // Names defined in the outermost scope
	globalOffset   int               // First VM global slot owned by this compilation unit
}

// Add necessary getters/methods to SymbolTable if fields aren't exported
func (s *SymbolTable) NumDefinitions() int { return s.numDefinitions } // Example Getter

// Add method to get the root/outermost scope's table
func (s *SymbolTable) OuterMost() *SymbolTable {
	current := s
	for current.Outer != nil {
		current = current.Outer
	}
	return current
}

// Add method to expose the store for iteration (read-only copy recommended)
func (s *SymbolTable) Store() map[string]Symbol {
	// Return a copy to prevent external modification? Or trust caller?
	// For importer, direct access might be okay, but copy is safer.
	storeCopy := make(map[string]Symbol, len(s.store))
	for k, v := range s.store {
		storeCopy[k] = v
	}
	return storeCopy
	// return s.store // Direct access (less safe)
}

// NewSymbolTable creates a root symbol table.
func NewSymbolTable() *SymbolTable {
	s := make(map[string]Symbol)
	free := []Symbol{}
	return &SymbolTable{store: s, FreeSymbols: free, globalNames: make(map[string]int)}
}

// NewEnclosedSymbolTable creates a nested symbol table.
func NewEnclosedSymbolTable(outer *SymbolTable) *SymbolTable {
	s := NewSymbolTable()
	s.Outer = outer
	return s
}

// Define creates a new symbol in the *current* scope.
func (s *SymbolTable) Define(name string) Symbol {
	// --- BEGIN FIX ---
	// Check if symbol already exists in the *current* scope's store
	symbol, ok := s.store[name]
	if ok && (symbol.Scope == LocalScope || symbol.Scope == GlobalScope) {
		return symbol
	}
	// --- END FIX ---
	scope := GlobalScope
	index := s.numDefinitions
	if s.Outer != nil {
		scope = LocalScope // Assume non-global scope is local
	} else {
		index = s.globalOffset + s.numDefinitions
	}
	symbol = Symbol{Name: name, Scope: scope, Index: index}
	s.store[name] = symbol
	if scope == GlobalScope {
		s.globalNames[name] = symbol.Index
	}
	s.numDefinitions++
	// // --- ADD DEBUG ---
	// debugf("<<< DEFINE >>> Name=%s, Scope=%s, Index=%d, Table=%p\n", name, symbol.Scope, symbol.Index, s)
	// // debugf("  Store contents: %v\n", s.store) // Optional: Print whole map
	// // --- END DEBUG ---
	return symbol
}

// DefineBuiltin defines a built-in name (always in the outermost/global scope ideally).
func (s *SymbolTable) DefineWithScope(name string, scope SymbolScope, index int) Symbol {
	symbol := Symbol{Name: name, Scope: scope, Index: index}
	s.store[name] = symbol
	return symbol
}

func (s *SymbolTable) DefineBuiltin(index int, name string) Symbol {
	symbol := Symbol{Name: name, Scope: BuiltinScope, Index: index}
	s.store[name] = symbol // Store in the current table (assumed global for builtins)
	return symbol
}

// DefineFunctionName defines the name for the function itself in its own scope.
// func (s *SymbolTable) DefineFunctionName(name string) Symbol { ... } // TODO if needed
// --- Add DefineFunctionName to SymbolTable ---
// (Optional, but good practice for allowing recursive calls)
func (s *SymbolTable) DefineFunctionName(name string) Symbol {
	symbol := Symbol{Name: name, Scope: FunctionScope, Index: 0} // Index 0 for function name scope
	s.store[name] = symbol
	// Note: This does NOT increment numDefinitions for locals
	return symbol
}

// --- REVISED Resolve ---
func (s *SymbolTable) Resolve(name string) (Symbol, bool) {
	// // --- ADD DEBUG ---
	// debugf("<<< RESOLVE >>> Name=%s, Table=%p\n", name, s)
	// // debugf("  Store contents: %v\n", s.store) // Optional: Print whole map
	// // --- END DEBUG ---

	// Try finding in the current scope's store first.
	obj, ok := s.store[name]
	if ok {
		// --- ADD CHECK FOR FUNCTION SCOPE ---
		// Don't mark the function's own name as free within its body
		if obj.Scope == FunctionScope {
			return obj, true // Found the function's own name
		}
		// --- END CHECK ---
		return obj, true // Found locally (could be local, global defined here, builtin defined here, free defined here)
	}

	// If not in local store, and we are in the global scope, it's undefined.
	if s.Outer == nil {
		return obj, false // Not defined globally or as a builtin in this table
	}

	// --- Resolve in Outer Scope (for Local/Free Variables) ---
	// Recursively resolve in the outer scope.
	outerObj, outerOk := s.Outer.Resolve(name)
	if !outerOk {
		return outerObj, false // Not found anywhere up the chain
	}

	// If the object found in the outer scope is Global or Builtin, return it directly.
	// It doesn't become "Free" in the current scope. These scopes are directly accessible.
	if outerObj.Scope == GlobalScope || outerObj.Scope == BuiltinScope {
		return outerObj, true
	}

	// --- Define as Free Variable ---
	// If found in an outer scope and it's NOT Global/Builtin,
	// it means it's a local variable of an enclosing function scope.
	// Therefore, it's a "Free" variable in *this* current scope.
	// We need to define it as such in the *current* scope's table
	// so that the compiler knows to load it using OpGetFree.
	freeSymbol := s.defineFree(outerObj) // defineFree adds it to s.FreeSymbols and s.store
	return freeSymbol, true
}

// --- REVISED defineFree ---
// defineFree adds a resolved outer symbol to the current scope's FreeSymbols list
// and adds a corresponding FreeScope entry to the local store for faster lookups.
func (s *SymbolTable) defineFree(original Symbol) Symbol {
	// Check if already defined as free in this scope
	if existingSymbol, ok := s.store[original.Name]; ok && existingSymbol.Scope == FreeScope {
		return existingSymbol // Already marked as free here
	}

	// Add original symbol to FreeSymbols list for the current scope
	s.FreeSymbols = append(s.FreeSymbols, original)

	// Create a new Symbol entry in the *current* scope's store,
	// marking it as FreeScope and giving it an index within FreeSymbols.
	symbol := Symbol{
		Name:  original.Name,
		Scope: FreeScope,              // Mark it as Free for the current scope
		Index: len(s.FreeSymbols) - 1, // Index in the FreeSymbols slice
	}
	s.store[original.Name] = symbol // Add to *this* scope's store for quick future lookups

	return symbol
}
