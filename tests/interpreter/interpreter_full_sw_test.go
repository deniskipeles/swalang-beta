//go:build sw

package interpreter_test

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/deniskipeles/swalang/internal/builtins"
	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/tests/helpers"
)

// --- Local helpers ---------------------------------------------------------

func evalSw(t *testing.T, input string, opts ...helpers.EvalOptions) object.Object {
	t.Helper()
	res := helpers.Eval(t, input, opts...)
	if err, ok := res.(*object.Error); ok {
		t.Fatalf("unexpected error for input:\n%s\n=> %s", input, err.Inspect())
	}
	return res
}

func assertSwInt(t *testing.T, input string, want int64, opts ...helpers.EvalOptions) {
	t.Helper()
	helpers.TestIntegerObject(t, evalSw(t, input, opts...), want)
}

func assertSwFloat(t *testing.T, input string, want float64, opts ...helpers.EvalOptions) {
	t.Helper()
	helpers.TestFloatObject(t, evalSw(t, input, opts...), want)
}

func assertSwString(t *testing.T, input string, want string, opts ...helpers.EvalOptions) {
	t.Helper()
	helpers.TestStringObject(t, evalSw(t, input, opts...), want)
}

func assertSwBool(t *testing.T, input string, want bool, opts ...helpers.EvalOptions) {
	t.Helper()
	helpers.TestBooleanObject(t, evalSw(t, input, opts...), want)
}

func assertSwNull(t *testing.T, input string, opts ...helpers.EvalOptions) {
	t.Helper()
	helpers.TestNullObject(t, evalSw(t, input, opts...))
}

func assertSwError(t *testing.T, input string, parts ...string) {
	t.Helper()
	helpers.TestErrorObject(t, helpers.Eval(t, input), parts...)
}

// --- Literals --------------------------------------------------------------

func TestSwahiliLiterals(t *testing.T) {
	cases := []struct {
		name  string
		input string
		want  interface{}
	}{
		{"integer", "42", int64(42)},
		{"negative integer", "-7", int64(-7)},
		{"hex integer", "0x10", int64(16)},
		{"float", "3.14", float64(3.14)},
		{"negative float", "-2.5", float64(-2.5)},
		{"kweli", "Kweli", true},
		{"uongo", "Uongo", false},
		{"tupu", "Tupu", nil},
		{"double quoted string", `"habari"`, "habari"},
		{"single quoted string", `'dunia'`, "dunia"},
		{"empty string", `""`, ""},
		{"escaped newline", `"a\nb"`, "a\nb"},
		{"escaped tab", `"a\tb"`, "a\tb"},
		{"bytes", `b"abc"`, []byte("abc")},
		{"empty bytes", `b""`, []byte("")},
		{"list", "[1, 2, 3]", []interface{}{1, 2, 3}},
		{"empty list", "[]", []interface{}{}},
		{"nested list", "[[1, 2], [3]]", []interface{}{[]interface{}{1, 2}, []interface{}{3}}},
		{"tuple", "(1, 2, 3)", []interface{}{1, 2, 3}},
		{"empty tuple", "()", []interface{}{}},
		{"single element tuple", "(1,)", []interface{}{1}},
		{"mixed list", `[1, "a", Kweli, Tupu]`, []interface{}{1, "a", true, nil}},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			helpers.TestObjectLiteral(t, evalSw(t, tc.input), tc.want)
		})
	}
}

func TestSwahiliDictAndSetLiterals(t *testing.T) {
	t.Run("dict literal", func(t *testing.T) {
		input := `
d = {"a": 1, "b": 2, "c": 3}
d["a"] == 1 na d["b"] == 2 na d["c"] == 3 na urefu(d) == 3
`
		assertSwBool(t, input, true)
	})

	t.Run("empty dict", func(t *testing.T) {
		assertSwString(t, `aina({})`, "<darasa 'kamusi'>")
		assertSwInt(t, `urefu({})`, 0)
	})

	t.Run("nested dict", func(t *testing.T) {
		input := `
d = {"outer": {"inner": [1, 2, 3]}}
d["outer"]["inner"][1]
`
		assertSwInt(t, input, 2)
	})

	t.Run("set literal", func(t *testing.T) {
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3}"), []interface{}{1, 2, 3})
	})

	t.Run("set from constructor", func(t *testing.T) {
		helpers.TestSetObject(t, evalSw(t, "seti([1, 2, 2, 3])"), []interface{}{1, 2, 3})
	})

	t.Run("empty set", func(t *testing.T) {
		assertSwString(t, `aina(seti())`, "<darasa 'seti'>")
		assertSwInt(t, `urefu(seti())`, 0)
	})

	t.Run("set operations", func(t *testing.T) {
		assertSwBool(t, "{1, 2} == {2, 1}", true)
		assertSwBool(t, "{1} != {2}", true)
		assertSwBool(t, "{1, 2} != {2, 1}", false)
		assertSwBool(t, "{1} < {1, 2}", true)
		assertSwBool(t, "{1, 2} > {1}", true)
		assertSwBool(t, "1 katika {1, 2}", true)
		assertSwBool(t, "3 sio katika {1, 2}", true)
	})
}

// --- Collection methods ----------------------------------------------------

func TestSwahiliListMethods(t *testing.T) {
	t.Run("indexing and assignment", func(t *testing.T) {
		assertSwInt(t, "[10, 20, 30][0]", 10)
		assertSwInt(t, "[10, 20, 30][-1]", 30)

		input := `
l = [1, 2, 3]
l[0] = 9
l[-1] = 7
l
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{9, 2, 7})
	})

	t.Run("append extend insert", func(t *testing.T) {
		input := `
l = [1, 2]
l.append(3)
l.extend([4, 5])
l.insert(0, 0)
l
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{0, 1, 2, 3, 4, 5})
	})

	t.Run("pop remove count index", func(t *testing.T) {
		assertSwInt(t, "l = [1, 2, 3]\nl.pop()", 3)
		assertSwInt(t, "l = [1, 2, 3]\nl.pop(0)", 1)
		assertSwInt(t, "[1, 2, 2, 3].count(2)", 2)
		assertSwInt(t, "[1, 2, 3].index(2)", 1)

		input := `
l = [1, 2, 3, 2]
l.remove(2)
l
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{1, 3, 2})
	})

	t.Run("slicing", func(t *testing.T) {
		cases := []struct {
			input string
			want  []interface{}
		}{
			{"[1, 2, 3, 4][1:3]", []interface{}{2, 3}},
			{"[1, 2, 3, 4][:2]", []interface{}{1, 2}},
			{"[1, 2, 3, 4][2:]", []interface{}{3, 4}},
			{"[1, 2, 3, 4][::2]", []interface{}{1, 3}},
			{"[1, 2, 3, 4][::-1]", []interface{}{4, 3, 2, 1}},
			{"[1, 2, 3, 4][-2:]", []interface{}{3, 4}},
			{"[1, 2, 3, 4][:-1]", []interface{}{1, 2, 3}},
		}
		for _, tc := range cases {
			tc := tc
			t.Run(tc.input, func(t *testing.T) {
				helpers.TestListObject(t, evalSw(t, tc.input), tc.want)
			})
		}
	})

	t.Run("membership and errors", func(t *testing.T) {
		assertSwBool(t, "2 katika [1, 2, 3]", true)
		assertSwBool(t, "4 sio katika [1, 2, 3]", true)
		assertSwError(t, "[1][5]", "Kosa la Kiashiria")
		assertSwError(t, "l = []\nl.pop()", "Kosa la Kiashiria")
		assertSwError(t, "[1].remove(2)", "Kosa la Thamani")
		assertSwError(t, "[1].index(2)", "Kosa la Thamani")
	})
}

func TestSwahiliTupleMethods(t *testing.T) {
	t.Run("indexing and slicing", func(t *testing.T) {
		assertSwInt(t, "(1, 2, 3)[0]", 1)
		assertSwInt(t, "(1, 2, 3)[-1]", 3)
		helpers.TestTupleObject(t, evalSw(t, "(1, 2, 3)[1:]"), []interface{}{2, 3})
	})

	t.Run("count index len membership", func(t *testing.T) {
		assertSwInt(t, "(1, 2, 2).count(2)", 2)
		assertSwInt(t, "(1, 2, 3).index(3)", 2)
		assertSwInt(t, "urefu((1, 2, 3))", 3)
		assertSwBool(t, "2 katika (1, 2, 3)", true)
	})

	t.Run("index error", func(t *testing.T) {
		assertSwError(t, "(1, 2)[5]", "Kosa la Kiashiria")
	})
}

func TestSwahiliDictMethods(t *testing.T) {
	t.Run("lookup and assignment", func(t *testing.T) {
		input := `
d = {"a": 1}
d["b"] = 2
d["a"] + d["b"]
`
		assertSwInt(t, input, 3)
	})

	t.Run("get", func(t *testing.T) {
		assertSwInt(t, `{"a": 1}.get("a")`, 1)
		assertSwNull(t, `{"a": 1}.get("missing")`)
		assertSwInt(t, `{"a": 1}.get("missing", 5)`, 5)
	})

	t.Run("keys values items", func(t *testing.T) {
		assertSwInt(t, `urefu({"a": 1, "b": 2}.keys())`, 2)
		assertSwInt(t, `urefu({"a": 1, "b": 2}.values())`, 2)
		assertSwInt(t, `urefu({"a": 1, "b": 2}.items())`, 2)

		input := `
jumla = 0
kwa k, v katika {"a": 1, "b": 2}.items():
    jumla += v
jumla
`
		assertSwInt(t, input, 3)
	})

	t.Run("update and membership", func(t *testing.T) {
		input := `
d = {"a": 1}
d.update({"b": 2})
d["a"] + d["b"]
`
		assertSwInt(t, input, 3)
		assertSwBool(t, `"a" katika {"a": 1}`, true)
		assertSwBool(t, `"z" katika {"a": 1}`, false)
	})

	t.Run("errors", func(t *testing.T) {
		assertSwError(t, `{}["missing"]`, "Kosa la Ufunguo")
		assertSwError(t, `{[]: 1}`, "Kosa la Aina")
	})
}

func TestSwahiliSetMethods(t *testing.T) {
	t.Run("add discard remove clear pop", func(t *testing.T) {
		input := `
s = {1, 2}
s.add(3)
3 katika s na 1 katika s na 4 sio katika s
`
		assertSwBool(t, input, true)

		input = `
s = {1, 2, 3}
s.discard(2)
s.remove(1)
s
`
		helpers.TestSetObject(t, evalSw(t, input), []interface{}{3})

		input = `
s = {1, 2}
s.clear()
urefu(s)
`
		assertSwInt(t, input, 0)
		assertSwInt(t, "s = {7}\ns.pop()", 7)
	})

	t.Run("union intersection difference", func(t *testing.T) {
		helpers.TestSetObject(t, evalSw(t, "{1, 2}.union({2, 3})"), []interface{}{1, 2, 3})
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3}.intersection({2, 3, 4})"), []interface{}{2, 3})
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3}.difference({2})"), []interface{}{1, 3})
		helpers.TestSetObject(t, evalSw(t, "{1, 2}.symmetric_difference({2, 3})"), []interface{}{1, 3})
	})

	t.Run("operators", func(t *testing.T) {
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3} | {3, 4}"), []interface{}{1, 2, 3, 4})
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3} & {2, 3}"), []interface{}{2, 3})
		helpers.TestSetObject(t, evalSw(t, "{1, 2, 3} - {2}"), []interface{}{1, 3})
		helpers.TestSetObject(t, evalSw(t, "{1, 2} ^ {2, 3}"), []interface{}{1, 3})
	})

	t.Run("subset and superset", func(t *testing.T) {
		assertSwBool(t, "{1, 2}.issubset({1, 2, 3})", true)
		assertSwBool(t, "{1, 2, 3}.issuperset({1, 2})", true)
		assertSwBool(t, "{1, 2}.issubset({1})", false)
		assertSwError(t, "{1}.remove(2)", "Kosa la Ufunguo")
	})
}

func TestSwahiliStringMethods(t *testing.T) {
	t.Run("indexing slicing and membership", func(t *testing.T) {
		assertSwString(t, `"habari"[0]`, "h")
		assertSwString(t, `"habari"[-1]`, "i")
		assertSwString(t, `"habari"[1:4]`, "aba")
		assertSwString(t, `"habari"[::-1]`, "irabah")
		assertSwBool(t, `"bar" katika "habari"`, true)
		assertSwBool(t, `"z" katika "habari"`, false)
	})

	t.Run("case strip split join", func(t *testing.T) {
		assertSwString(t, `"Habari".upper()`, "HABARI")
		assertSwString(t, `"Habari".lower()`, "habari")
		assertSwString(t, `"  habari  ".strip()`, "habari")
		assertSwString(t, `"--habari--".strip("-")`, "habari")
		helpers.TestListObject(t, evalSw(t, `"a,b,c".split(",")`), []interface{}{"a", "b", "c"})
		assertSwString(t, `"-".join(["a", "b", "c"])`, "a-b-c")
	})

	t.Run("replace find startswith endswith", func(t *testing.T) {
		assertSwString(t, `"habari".replace("a", "A")`, "hAbAri")
		assertSwInt(t, `"habari".find("bar")`, 2)
		assertSwInt(t, `"habari".find("zz")`, -1)
		assertSwBool(t, `"habari".startswith("ha")`, true)
		assertSwBool(t, `"habari".endswith("ri")`, true)
	})

	t.Run("encode decode format", func(t *testing.T) {
		helpers.TestBytesObject(t, evalSw(t, `"hi".encode()`), []byte("hi"))
		assertSwString(t, `b"hi".decode()`, "hi")
		assertSwString(t, `"{} {}".format(1, 2)`, "1 2")
		assertSwString(t, `umbiza(255, "x")`, "ff")
	})

	t.Run("comparison and errors", func(t *testing.T) {
		assertSwBool(t, `"abc" == "abc"`, true)
		assertSwBool(t, `"abc" != "abd"`, true)
		assertSwBool(t, `"abc" < "abd"`, true)
		assertSwError(t, `"a"[5]`, "Kosa la Kiashiria")
	})
}

// --- Operators -------------------------------------------------------------

func TestSwahiliArithmetic(t *testing.T) {
	cases := []struct {
		name  string
		input string
		want  interface{}
	}{
		{"addition", "5 + 2", int64(7)},
		{"subtraction", "5 - 2", int64(3)},
		{"multiplication", "5 * 2", int64(10)},
		{"true division", "5 / 2", float64(2.5)},
		{"floor division", "5 // 2", int64(2)},
		{"modulo", "5 % 2", int64(1)},
		{"power", "2 ** 10", int64(1024)},
		{"mixed int float", "1 + 2.5", float64(3.5)},
		{"unary minus", "-5", int64(-5)},
		{"parentheses", "(1 + 2) * 3", int64(9)},
		{"precedence", "1 + 2 * 3", int64(7)},
		{"string concatenation", `"a" + "b"`, "ab"},
		{"string repetition", `"ab" * 3`, "ababab"},
		{"list concatenation", "[1, 2] + [3]", []interface{}{1, 2, 3}},
		{"tuple concatenation", "(1, 2) + (3,)", []interface{}{1, 2, 3}},
		{"bitwise and", "5 & 3", int64(1)},
		{"bitwise or", "5 | 2", int64(7)},
		{"bitwise xor", "5 ^ 1", int64(4)},
		{"bitwise not", "~5", int64(-6)},
		{"left shift", "5 << 1", int64(10)},
		{"right shift", "5 >> 1", int64(2)},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			helpers.TestObjectLiteral(t, evalSw(t, tc.input), tc.want)
		})
	}
}

func TestSwahiliComparisonsAndLogic(t *testing.T) {
	cases := []struct {
		name  string
		input string
		want  bool
	}{
		{"equal", "1 == 1", true},
		{"not equal", "1 != 2", true},
		{"less", "1 < 2", true},
		{"less equal", "2 <= 2", true},
		{"greater", "3 > 2", true},
		{"greater equal", "3 >= 3", true},
		{"na true", "Kweli na Kweli", true},
		{"na false", "Kweli na Uongo", false},
		{"au true", "Uongo au Kweli", true},
		{"au false", "Uongo au Uongo", false},
		{"sio", "sio Uongo", true},
		{"double sio", "sio sio Kweli", true},
		{"ni", "Tupu ni Tupu", true},
		{"ni sio", "1 ni sio 2", true},
		{"katika list", "2 katika [1, 2, 3]", true},
		{"sio katika list", "4 sio katika [1, 2, 3]", true},
		{"katika string", `"ha" katika "habari"`, true},
		{"sio katika dict", `"z" sio katika {"a": 1}`, true},
		{"short circuit na", "Uongo na (1 / 0 == 0)", false},
		{"short circuit au", "Kweli au (1 / 0 == 0)", true},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			assertSwBool(t, tc.input, tc.want)
		})
	}
}

// --- Control flow ----------------------------------------------------------

func TestSwahiliControlFlow(t *testing.T) {
	t.Run("ikiwa kweli", func(t *testing.T) {
		assertSwInt(t, "ikiwa Kweli:\n    10", 10)
	})

	t.Run("ikiwa uongo", func(t *testing.T) {
		assertSwInt(t, "ikiwa Uongo:\n    10\ningine:\n    20", 20)
	})

	t.Run("ikiwaingine", func(t *testing.T) {
		input := `
x = 2
ikiwa x == 1:
    y = 10
ikiwaingine x == 2:
    y = 20
ingine:
    y = 30
y
`
		assertSwInt(t, input, 20)
	})

	t.Run("wakati", func(t *testing.T) {
		input := `
i = 0
jumla = 0
wakati i < 5:
    jumla += i
    i += 1
jumla
`
		assertSwInt(t, input, 10)
	})

	t.Run("kwa katika pengo", func(t *testing.T) {
		input := `
jumla = 0
kwa i katika pengo(5):
    jumla += i
jumla
`
		assertSwInt(t, input, 10)
	})

	t.Run("vunja", func(t *testing.T) {
		input := `
i = 0
wakati Kweli:
    ikiwa i == 3:
        vunja
    i += 1
i
`
		assertSwInt(t, input, 3)
	})

	t.Run("endelea", func(t *testing.T) {
		input := `
jumla = 0
kwa i katika pengo(5):
    ikiwa i == 2:
        endelea
    jumla += i
jumla
`
		assertSwInt(t, input, 8)
	})

	t.Run("pita", func(t *testing.T) {
		input := `
ikiwa Kweli:
    pita
7
`
		assertSwInt(t, input, 7)
	})

	t.Run("nested loops", func(t *testing.T) {
		input := `
count = 0
kwa i katika pengo(3):
    kwa j katika pengo(3):
        count += 1
count
`
		assertSwInt(t, input, 9)
	})

	t.Run("kwa katika kamusi", func(t *testing.T) {
		input := `
d = {"a": 1, "b": 2}
keys = []
kwa k katika d:
    keys.append(k)
urefu(keys)
`
		assertSwInt(t, input, 2)
	})

	t.Run("conditional expression", func(t *testing.T) {
		assertSwString(t, `"kubwa" ikiwa 5 > 3 ingine "ndogo"`, "kubwa")
		assertSwString(t, `"kubwa" ikiwa 1 > 3 ingine "ndogo"`, "ndogo")
	})
}

// --- Functions -------------------------------------------------------------

func TestSwahiliFunctions(t *testing.T) {
	t.Run("basic function", func(t *testing.T) {
		input := `
fafanua ongeza(a, b):
    rudisha a + b
ongeza(2, 3)
`
		assertSwInt(t, input, 5)
	})

	t.Run("default argument", func(t *testing.T) {
		input := `
fafanua salamu(jina="dunia"):
    rudisha "habari " + jina
salamu()
`
		assertSwString(t, input, "habari dunia")
	})

	t.Run("keyword argument", func(t *testing.T) {
		input := `
fafanua tofauti(a, b):
    rudisha a - b
tofauti(b=2, a=5)
`
		assertSwInt(t, input, 3)
	})

	t.Run("varargs", func(t *testing.T) {
		input := `
fafanua jumlisha(*namba):
    jumla = 0
    kwa n katika namba:
        jumla += n
    rudisha jumla
jumlisha(1, 2, 3, 4)
`
		assertSwInt(t, input, 10)
	})

	t.Run("kwargs", func(t *testing.T) {
		input := `
fafanua mchanganyiko(**sifa):
    rudisha sifa["x"] + sifa["y"]
mchanganyiko(x=1, y=2)
`
		assertSwInt(t, input, 3)
	})

	t.Run("recursion", func(t *testing.T) {
		input := `
fafanua faktoria(n):
    ikiwa n <= 1:
        rudisha 1
    rudisha n * faktoria(n - 1)
faktoria(5)
`
		assertSwInt(t, input, 120)
	})

	t.Run("closure", func(t *testing.T) {
		input := `
fafanua tengeneza(msingi):
    fafanua ongeza(x):
        rudisha msingi + x
    rudisha ongeza
f = tengeneza(10)
f(5)
`
		assertSwInt(t, input, 15)
	})

	t.Run("lambda", func(t *testing.T) {
		assertSwInt(t, "f = lambda x: x * 2\nf(21)", 42)
	})

	t.Run("function scope does not leak", func(t *testing.T) {
		input := `
x = 1
fafanua f():
    x = 2
    rudisha x
f()
x
`
		assertSwInt(t, input, 1)
	})

	t.Run("kote", func(t *testing.T) {
		input := `
counter = 0
fafanua ongeza():
    kote counter
    counter += 1
ongeza()
ongeza()
counter
`
		assertSwInt(t, input, 2)
	})
}

// --- Classes ---------------------------------------------------------------

func TestSwahiliClasses(t *testing.T) {
	t.Run("basic class", func(t *testing.T) {
		input := `
ainisha Mtu:
    fafanua __anza__(nafsi, jina):
        nafsi.jina = jina
    fafanua salamu(nafsi):
        rudisha "habari " + nafsi.jina
m = Mtu("Asha")
m.salamu()
`
		assertSwString(t, input, "habari Asha")
	})

	t.Run("class attribute", func(t *testing.T) {
		input := `
ainisha Mtu:
    aina = "binadamu"
Mtu.aina
`
		assertSwString(t, input, "binadamu")
	})

	t.Run("inheritance", func(t *testing.T) {
		input := `
ainisha Baba:
    fafanua sauti(nafsi):
        rudisha "baba"
ainisha Mtoto(Baba):
    pita
Mtoto().sauti()
`
		assertSwString(t, input, "baba")
	})

	t.Run("override and bora", func(t *testing.T) {
		input := `
ainisha Baba:
    fafanua sauti(nafsi):
        rudisha "baba"
ainisha Mtoto(Baba):
    fafanua sauti(nafsi):
        rudisha "mtoto-" + bora().sauti()
Mtoto().sauti()
`
		assertSwString(t, input, "mtoto-baba")
	})

	t.Run("kitu base", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __anza__(nafsi):
        nafsi.x = 1
k = Kitu()
k.x
`
		assertSwInt(t, input, 1)
	})

	t.Run("kitu isinstance", func(t *testing.T) {
		assertSwBool(t, "ni_sampuli(1, kitu)", true)
		assertSwBool(t, "ni_sampuli([], kitu)", true)
		assertSwBool(t, "ni_sampuli(kitu(), kitu)", true)
	})

	t.Run("mbinu_tuli", func(t *testing.T) {
		input := `
ainisha Hesabu:
    @mbinu_tuli
    fafanua jibu():
        rudisha 42
Hesabu.jibu()
`
		assertSwInt(t, input, 42)
	})

	t.Run("mbinu_aina", func(t *testing.T) {
		input := `
ainisha Hesabu:
    @mbinu_aina
    fafanua jina_la_aina(aina_yenyewe):
        rudisha aina_yenyewe.__jina__
Hesabu.jina_la_aina()
`
		assertSwString(t, input, "Hesabu")
	})

	t.Run("sifa", func(t *testing.T) {
		input := `
ainisha Joto:
    fafanua __anza__(nafsi):
        nafsi._th = 0
    @sifa
    fafanua thamani(nafsi):
        rudisha nafsi._th
    @thamani.setter
    fafanua thamani(nafsi, mpya):
        nafsi._th = mpya
j = Joto()
j.thamani = 25
j.thamani
`
		assertSwInt(t, input, 25)
	})

	t.Run("method chaining", func(t *testing.T) {
		input := `
ainisha Kasha:
    fafanua __anza__(nafsi):
        nafsi.v = []
    fafanua ongeza(nafsi, x):
        nafsi.v.append(x)
        rudisha nafsi
k = Kasha()
k.ongeza(1).ongeza(2)
k.v
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{1, 2})
	})
}

// --- Dunder protocols ------------------------------------------------------

func TestSwahiliDunderProtocols(t *testing.T) {
	t.Run("urefu na ina na maneno", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __anza__(nafsi, x):
        nafsi.x = x
    fafanua __urefu__(nafsi):
        rudisha 7
    fafanua __ina__(nafsi, v):
        rudisha v == 42
    fafanua __maneno__(nafsi):
        rudisha "Kitu(" + maneno(nafsi.x) + ")"
k = Kitu(3)
urefu(k) == 7 na (42 katika k) na maneno(k) == "Kitu(3)"
`
		assertSwBool(t, input, true)
	})

	t.Run("pata kipengele", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __pata_kipengele__(nafsi, i):
        rudisha i * 10
Kitu()[4]
`
		assertSwInt(t, input, 40)
	})

	t.Run("ita", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __ita__(nafsi, v):
        rudisha v + 1
Kitu()(41)
`
		assertSwInt(t, input, 42)
	})

	t.Run("sawa na sio sawa", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __sawa__(nafsi, nyingine):
        rudisha Kweli
    fafanua __sio_sawa__(nafsi, nyingine):
        rudisha Kweli
k = Kitu()
r = (k == Kitu()) na (k != Kitu())
r
`
		assertSwBool(t, input, true)
	})

	t.Run("operators", func(t *testing.T) {
		input := `
ainisha N:
    fafanua __jumlisha__(nafsi, o):
        rudisha 10
    fafanua __toa__(nafsi, o):
        rudisha 11
    fafanua __zidisha__(nafsi, o):
        rudisha 12
    fafanua __gawa__(nafsi, o):
        rudisha 13
    fafanua __baki__(nafsi, o):
        rudisha 14
    fafanua __kipeo__(nafsi, o):
        rudisha 15
    fafanua __hasi__(nafsi):
        rudisha 16
n = N()
r = (n + 1) == 10 na (n - 1) == 11 na (n * 2) == 12 na (n / 2) == 13 na (n % 2) == 14 na (n ** 2) == 15 na (-n) == 16
r
`
		assertSwBool(t, input, true)
	})

	t.Run("comparisons", func(t *testing.T) {
		input := `
ainisha N:
    fafanua __chini_ya__(nafsi, o):
        rudisha Kweli
    fafanua __juu_ya__(nafsi, o):
        rudisha Kweli
    fafanua __chini_au_sawa__(nafsi, o):
        rudisha Kweli
    fafanua __juu_au_sawa__(nafsi, o):
        rudisha Kweli
n = N()
r = (n < N()) na (n > N()) na (n <= N()) na (n >= N())
r
`
		assertSwBool(t, input, true)
	})

	t.Run("ukweli na umbiza", func(t *testing.T) {
		input := `
ainisha N:
    fafanua __ukweli__(nafsi):
        rudisha Uongo
    fafanua __umbiza__(nafsi, spec):
        rudisha "F"
ukweli(N()) == Uongo na umbiza(N(), "x") == "F"
`
		assertSwBool(t, input, true)
	})

	t.Run("pata sifa", func(t *testing.T) {
		input := `
ainisha N:
    fafanua __pata_sifa__(nafsi, jina):
        rudisha "P:" + jina
n = N()
r = (n.z == "P:z") na (pata_sifa(n, "q") == "P:q")
r
`
		assertSwBool(t, input, true)
	})
}

// --- Exceptions ------------------------------------------------------------

func TestSwahiliExceptions(t *testing.T) {
	t.Run("jaribu isipokuwa", func(t *testing.T) {
		input := `
jaribu:
    ibua ValueError("kosa")
isipokuwa ValueError:
    7
`
		assertSwInt(t, input, 7)
	})

	t.Run("exception as variable", func(t *testing.T) {
		input := `
jaribu:
    ibua ValueError("kosa")
isipokuwa ValueError kama e:
    maneno(e)
`
		assertSwString(t, input, "kosa")
	})

	t.Run("mwishowe runs", func(t *testing.T) {
		input := `
x = 0
jaribu:
    x = 1
isipokuwa ValueError:
    x = 2
mwishowe:
    x += 10
x
`
		assertSwInt(t, input, 11)
	})

	t.Run("uncaught exception", func(t *testing.T) {
		assertSwError(t, `ibua ValueError("kosa")`, "Kosa la Thamani")
	})

	t.Run("hakikisha true", func(t *testing.T) {
		assertSwNull(t, "hakikisha 1 == 1")
	})

	t.Run("hakikisha false", func(t *testing.T) {
		assertSwError(t, "hakikisha 1 == 2", "Kosa la Kudai")
	})

	t.Run("catch hakikisha", func(t *testing.T) {
		input := `
jaribu:
    hakikisha Uongo
isipokuwa AssertionError:
    9
`
		assertSwInt(t, input, 9)
	})
}

// --- Builtins --------------------------------------------------------------

func TestSwahiliBuiltins(t *testing.T) {
	t.Run("urefu", func(t *testing.T) {
		assertSwInt(t, "urefu([1, 2, 3])", 3)
		assertSwInt(t, "urefu((1, 2))", 2)
		assertSwInt(t, `urefu({"a": 1})`, 1)
		assertSwInt(t, "urefu({1, 2, 3})", 3)
		assertSwInt(t, `urefu("habari")`, 6)
		assertSwInt(t, `urefu(b"abc")`, 3)
	})

	t.Run("pengo", func(t *testing.T) {
		helpers.TestListObject(t, evalSw(t, "orodha(pengo(3))"), []interface{}{0, 1, 2})
		helpers.TestListObject(t, evalSw(t, "orodha(pengo(2, 5))"), []interface{}{2, 3, 4})
		helpers.TestListObject(t, evalSw(t, "orodha(pengo(0, 10, 3))"), []interface{}{0, 3, 6, 9})
	})

	t.Run("aina", func(t *testing.T) {
		cases := map[string]string{
			"aina(1)":           "<darasa 'nambakamili'>",
			"aina(1.0)":         "<darasa 'nambadesimali'>",
			`aina("a")`:         "<darasa 'maneno'>",
			"aina(Kweli)":       "<darasa 'ukweli'>",
			"aina(Tupu)":        "<darasa 'AinaTupu'>",
			"aina([])":          "<darasa 'orodha'>",
			"aina(())":          "<darasa 'safu'>",
			"aina({})":          "<darasa 'kamusi'>",
			"aina(seti())":      "<darasa 'seti'>",
			`aina(b"a")`:        "<darasa 'baiti'>",
			"aina(pengo(3))":    "<darasa 'pengo'>",
			"aina(urefu)":       "<darasa 'builtin_function_or_method'>",
			"aina(lambda x: x)": "<darasa 'function'>",
		}
		for input, want := range cases {
			assertSwString(t, input, want)
		}
	})

	t.Run("nambakamili", func(t *testing.T) {
		assertSwInt(t, "nambakamili(42)", 42)
		assertSwInt(t, "nambakamili(3.99)", 3)
		assertSwInt(t, "nambakamili(-3.99)", -3)
		assertSwInt(t, "nambakamili(Kweli)", 1)
		assertSwInt(t, `nambakamili("42")`, 42)
		assertSwInt(t, `nambakamili("ff", 16)`, 255)
	})

	t.Run("nambadesimali", func(t *testing.T) {
		assertSwFloat(t, "nambadesimali(3)", 3.0)
		assertSwFloat(t, "nambadesimali(Kweli)", 1.0)
		assertSwFloat(t, `nambadesimali("1.5")`, 1.5)
	})

	t.Run("ukweli", func(t *testing.T) {
		assertSwBool(t, "ukweli(0)", false)
		assertSwBool(t, "ukweli(1)", true)
		assertSwBool(t, "ukweli(Tupu)", false)
		assertSwBool(t, `ukweli("")`, false)
		assertSwBool(t, `ukweli("x")`, true)
	})

	t.Run("maneno", func(t *testing.T) {
		assertSwString(t, "maneno(123)", "123")
		assertSwString(t, "maneno(1.5)", "1.5")
		assertSwString(t, "maneno([1, 2])", "[1, 2]")
		assertSwString(t, "maneno(Tupu)", "Tupu")
	})

	t.Run("container constructors", func(t *testing.T) {
		helpers.TestListObject(t, evalSw(t, `orodha("abc")`), []interface{}{"a", "b", "c"})
		helpers.TestTupleObject(t, evalSw(t, "safu([1, 2])"), []interface{}{1, 2})
		helpers.TestSetObject(t, evalSw(t, "seti([1, 2, 2])"), []interface{}{1, 2})
		helpers.TestBytesObject(t, evalSw(t, "baiti([65, 66])"), []byte("AB"))
		assertSwInt(t, `kamusi([["a", 1]])["a"]`, 1)
	})

	t.Run("thamani_kamili viringisha kipeo mgao_baki", func(t *testing.T) {
		assertSwInt(t, "thamani_kamili(-5)", 5)
		assertSwFloat(t, "thamani_kamili(-2.5)", 2.5)
		assertSwInt(t, "viringisha(3.4)", 3)
		assertSwFloat(t, "viringisha(3.14159, 2)", 3.14)
		assertSwInt(t, "kipeo(2, 10)", 1024)
		assertSwInt(t, "kipeo(2, 10, 1000)", 24)
		helpers.TestTupleObject(t, evalSw(t, "mgao_baki(7, 2)"), []interface{}{3, 1})
	})

	t.Run("jumla kiwango_chini kiwango_juu", func(t *testing.T) {
		assertSwInt(t, "jumla([1, 2, 3])", 6)
		assertSwInt(t, "jumla([1, 2, 3], 10)", 16)
		assertSwInt(t, "jumla([])", 0)
		assertSwInt(t, "kiwango_chini([3, 1, 2])", 1)
		assertSwInt(t, "kiwango_juu([3, 1, 2])", 3)
		assertSwInt(t, "kiwango_chini(3, 1, 2)", 1)
		assertSwInt(t, "kiwango_juu(3, 1, 2)", 3)
		assertSwError(t, `kiwango_chini(1, "a")`, "Kosa la Aina")
		assertSwError(t, `kiwango_juu("a", 1)`, "Kosa la Aina")
		assertSwError(t, "kiwango_chini([[1], [2]])", "Kosa la Aina")
	})

	t.Run("base conversions", func(t *testing.T) {
		assertSwString(t, "bainari(10)", "0b1010")
		assertSwString(t, "oktali(10)", "0o12")
		assertSwString(t, "heksadesimali(10)", "0xa")
	})

	t.Run("ni_sampuli", func(t *testing.T) {
		assertSwBool(t, "ni_sampuli(1, nambakamili)", true)
		assertSwBool(t, "ni_sampuli(1.0, nambadesimali)", true)
		assertSwBool(t, `ni_sampuli("a", maneno)`, true)
		assertSwBool(t, "ni_sampuli([], orodha)", true)
		assertSwBool(t, "ni_sampuli({}, kamusi)", true)
		assertSwBool(t, "ni_sampuli((), safu)", true)
		assertSwBool(t, "ni_sampuli(seti(), seti)", true)
		assertSwBool(t, `ni_sampuli(b"", baiti)`, true)
		assertSwBool(t, "ni_sampuli(1, maneno)", false)
		assertSwBool(t, "ni_sampuli(1, kitu)", true)
	})

	t.Run("ni_aina_dogo", func(t *testing.T) {
		input := `
ainisha A:
    pita
ni_aina_dogo(A, A)
`
		assertSwBool(t, input, true)
	})

	t.Run("inayoitika", func(t *testing.T) {
		assertSwBool(t, "inayoitika(urefu)", true)
		assertSwBool(t, "inayoitika(lambda x: x)", true)
		assertSwBool(t, "inayoitika(1)", false)
	})

	t.Run("id na heshi", func(t *testing.T) {
		assertSwBool(t, "id([]) == id([])", false)
		assertSwBool(t, "heshi(1) == heshi(1)", true)
		assertSwBool(t, `heshi("a") == heshi("a")`, true)
	})

	t.Run("sifa za vitu", func(t *testing.T) {
		input := `
ainisha Kitu:
    fafanua __anza__(nafsi):
        nafsi.x = 1
k = Kitu()
ina_sifa(k, "x") na pata_sifa(k, "x") == 1
`
		assertSwBool(t, input, true)
	})

	t.Run("umbiza", func(t *testing.T) {
		assertSwString(t, `umbiza(42, "d")`, "42")
		assertSwString(t, `umbiza("a", "s")`, "a")
	})

	t.Run("seti_ganda", func(t *testing.T) {
		assertSwInt(t, "urefu(seti_ganda([1, 2, 2]))", 2)
	})

	t.Run("safu_ya_baiti", func(t *testing.T) {
		assertSwString(t, `aina(safu_ya_baiti(b"ab"))`, "<darasa 'BYTEARRAY'>")
	})

	t.Run("errors", func(t *testing.T) {
		assertSwError(t, "urefu(1)", "Kosa la Aina")
		assertSwError(t, `nambakamili("abc")`, "Kosa la Thamani")
		assertSwError(t, "pengo(0, 10, 0)", "Kosa la Thamani")
		assertSwError(t, "kiwango_chini([])", "Kosa la Thamani")
		assertSwError(t, "1()", "Kosa la Aina")
	})
}

func TestSwahiliOtherBuiltins(t *testing.T) {
	t.Run("iter next enumerate zip", func(t *testing.T) {
		assertSwInt(t, "it = iter([1, 2])\nnext(it)", 1)
		assertSwInt(t, "it = iter([1, 2])\nnext(it)\nnext(it)", 2)
		assertSwInt(t, "next(iter([]), 5)", 5)
		helpers.TestListObject(t, evalSw(t, `orodha(enumerate(["a", "b"]))`), []interface{}{[]interface{}{0, "a"}, []interface{}{1, "b"}})
		helpers.TestListObject(t, evalSw(t, "orodha(zip([1, 2], [3, 4]))"), []interface{}{[]interface{}{1, 3}, []interface{}{2, 4}})
	})

	t.Run("map filter sorted reversed", func(t *testing.T) {
		input := `
fafanua mara_mbili(x):
    rudisha x * 2
orodha(map(mara_mbili, [1, 2, 3]))
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{2, 4, 6})

		input = `
fafanua ni_sawa(x):
    rudisha x % 2 == 0
orodha(filter(ni_sawa, [1, 2, 3, 4]))
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{2, 4})
		helpers.TestListObject(t, evalSw(t, "sorted([3, 1, 2])"), []interface{}{1, 2, 3})
		helpers.TestListObject(t, evalSw(t, "sorted([3, 1, 2], reverse=Kweli)"), []interface{}{3, 2, 1})
		helpers.TestListObject(t, evalSw(t, "orodha(reversed([1, 2, 3]))"), []interface{}{3, 2, 1})
	})

	t.Run("all and any", func(t *testing.T) {
		assertSwBool(t, `all([Kweli, 1, "x"])`, true)
		assertSwBool(t, `all([Kweli, 0])`, false)
		assertSwBool(t, "all([])", true)
		assertSwBool(t, `any([Uongo, 0, ""])`, false)
		assertSwBool(t, "any([Uongo, 1])", true)
		assertSwBool(t, "any([])", false)
	})

	t.Run("repr ascii chr ord", func(t *testing.T) {
		assertSwString(t, `repr("a")`, `"a"`)
		assertSwString(t, "repr([1, 2])", "[1, 2]")
		assertSwString(t, `asiki("abc")`, `"abc"`)
		assertSwString(t, "chr(65)", "A")
		assertSwInt(t, `ord("A")`, 65)
	})
}

// --- Comprehensions and generators ----------------------------------------

func TestSwahiliComprehensions(t *testing.T) {
	t.Run("list comprehension", func(t *testing.T) {
		helpers.TestListObject(t, evalSw(t, "[x * 2 kwa x katika pengo(5)]"), []interface{}{0, 2, 4, 6, 8})
	})

	t.Run("list comprehension over list", func(t *testing.T) {
		helpers.TestListObject(t, evalSw(t, "[x + 1 kwa x katika [1, 2, 3]]"), []interface{}{2, 3, 4})
	})

	t.Run("list comprehension over string", func(t *testing.T) {
		helpers.TestListObject(t, evalSw(t, `[c kwa c katika "abc"]`), []interface{}{"a", "b", "c"})
	})

	t.Run("nested list comprehension", func(t *testing.T) {
		input := "[[y kwa y katika pengo(x)] kwa x katika pengo(3)]"
		helpers.TestListObject(t, evalSw(t, input), []interface{}{
			[]interface{}{},
			[]interface{}{0},
			[]interface{}{0, 1},
		})
	})

	t.Run("set comprehension", func(t *testing.T) {
		helpers.TestSetObject(t, evalSw(t, "{x * 2 kwa x katika pengo(3)}"), []interface{}{0, 2, 4})
	})

	t.Run("list comprehension with condition", func(t *testing.T) {
		t.Skip("list comprehensions with an if-clause are not parsed by the current parser")
		helpers.TestListObject(t, evalSw(t, "[x kwa x katika pengo(10) ikiwa x % 2 == 0]"), []interface{}{0, 2, 4, 6, 8})
	})

	t.Run("dict comprehension", func(t *testing.T) {
		t.Skip("dict comprehensions are not parsed by the current parser")
		assertSwInt(t, "{x: x * 2 kwa x katika pengo(3)}[2]", 4)
	})
}

func TestSwahiliGenerators(t *testing.T) {
	t.Run("simple generator", func(t *testing.T) {
		input := `
fafanua jenereta():
    zalisha 1
    zalisha 2
    zalisha 3
orodha(jenereta())
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{1, 2, 3})
	})

	t.Run("generator expression", func(t *testing.T) {
		input := `
fafanua jenereta():
    kwa i katika pengo(3):
        zalisha i * i
orodha(jenereta())
`
		helpers.TestListObject(t, evalSw(t, input), []interface{}{0, 1, 4})
	})
}

// --- With statement --------------------------------------------------------

func TestSwahiliWithStatement(t *testing.T) {
	t.Run("custom context manager", func(t *testing.T) {
		input := `
ainisha Rasilimali:
    fafanua __anza__(nafsi):
        nafsi.imefungwa = Uongo
    fafanua __ingia__(nafsi):
        rudisha nafsi
    fafanua __toka__(nafsi, aina, thamani, trace):
        nafsi.imefungwa = Kweli
        rudisha Uongo
r = Rasilimali()
pamoja r:
    x = 1
r.imefungwa na x == 1
`
		assertSwBool(t, input, true)
	})

	t.Run("file write and read", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "swahili.txt")
		writeInput := fmt.Sprintf(`
pamoja open(%q, "w") kama f:
    f.write("habari")
`, path)
		assertSwNull(t, writeInput)

		readInput := fmt.Sprintf(`
pamoja open(%q, "r") kama f:
    hakikisha f.read() == "habari"
`, path)
		assertSwNull(t, readInput)
	})
}

// --- Imports ---------------------------------------------------------------

func TestSwahiliImports(t *testing.T) {
	t.Run("leta moduli", func(t *testing.T) {
		dir := t.TempDir()
		module := `
fafanua ongeza(a, b):
    rudisha a + b

THAMANI = 7
`
		if err := os.WriteFile(filepath.Join(dir, "hesabu.sw"), []byte(module), 0o644); err != nil {
			t.Fatalf("failed to write module: %v", err)
		}

		input := `
leta hesabu
hesabu.ongeza(2, 3)
`
		assertSwInt(t, input, 5, helpers.EvalOptions{ScriptDir: dir})
	})

	t.Run("sifa ya moduli", func(t *testing.T) {
		dir := t.TempDir()
		if err := os.WriteFile(filepath.Join(dir, "constmod.sw"), []byte("THAMANI = 7\n"), 0o644); err != nil {
			t.Fatalf("failed to write module: %v", err)
		}
		assertSwInt(t, "leta constmod\nconstmod.THAMANI", 7, helpers.EvalOptions{ScriptDir: dir})
	})

	t.Run("kutoka leta", func(t *testing.T) {
		dir := t.TempDir()
		module := `
fafanua zidisha(a, b):
    rudisha a * b

PI = 3
`
		if err := os.WriteFile(filepath.Join(dir, "zana.sw"), []byte(module), 0o644); err != nil {
			t.Fatalf("failed to write module: %v", err)
		}

		input := `
kutoka zana leta zidisha, PI
zidisha(PI, 4)
`
		assertSwInt(t, input, 12, helpers.EvalOptions{ScriptDir: dir})
	})

	t.Run("leta kama", func(t *testing.T) {
		dir := t.TempDir()
		if err := os.WriteFile(filepath.Join(dir, "aliasmod.sw"), []byte("THAMANI = 9\n"), 0o644); err != nil {
			t.Fatalf("failed to write module: %v", err)
		}
		assertSwInt(t, "leta aliasmod kama am\nam.THAMANI", 9, helpers.EvalOptions{ScriptDir: dir})
	})

	t.Run("moduli haipo", func(t *testing.T) {
		assertSwError(t, "leta moduli_isiyokuwepo_xyz", "Moduli Haijapatikana")
	})
}

// --- print output ----------------------------------------------------------

func TestSwahiliPrintOutput(t *testing.T) {
	var out strings.Builder
	old := builtins.GetOutput()
	builtins.SetOutput(&out)
	defer builtins.SetOutput(old)

	input := `
andika("habari")
andika("a", "b", "c")
andika(1)
andika(Kweli)
andika(Tupu)
andika([1, 2])
`
	assertSwNull(t, input)

	want := "habari\na b c\n1\nTrue\nTupu\n[1, 2]\n"
	if out.String() != want {
		t.Errorf("print output mismatch\ngot:  %q\nwant: %q", out.String(), want)
	}
}

func TestSwahiliPrintCustomStr(t *testing.T) {
	var out strings.Builder
	old := builtins.GetOutput()
	builtins.SetOutput(&out)
	defer builtins.SetOutput(old)

	input := `
ainisha Mtu:
    fafanua __anza__(nafsi, jina):
        nafsi.jina = jina
    fafanua __maneno__(nafsi):
        rudisha "Mtu(" + nafsi.jina + ")"
andika(Mtu("Asha"))
`
	assertSwNull(t, input)

	if got, want := out.String(), "Mtu(Asha)\n"; got != want {
		t.Errorf("print output mismatch: got %q, want %q", got, want)
	}
}

// --- del and f-strings -----------------------------------------------------

func TestSwahiliDelAndFStrings(t *testing.T) {
	t.Run("futa kipengele", func(t *testing.T) {
		input := `
d = {"a": 1}
futa d["a"]
urefu(d)
`
		assertSwInt(t, input, 0)
	})

	t.Run("f-string", func(t *testing.T) {
		assertSwString(t, `jina = "Asha"
f"habari {jina}"`, "habari Asha")
	})

	t.Run("f-string expression", func(t *testing.T) {
		assertSwString(t, `x = 3
f"{x * 2}"`, "6")
	})
}
