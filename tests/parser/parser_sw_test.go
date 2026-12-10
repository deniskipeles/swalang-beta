//go:build sw

package parser_test

import (
	"testing"

	"github.com/deniskipeles/swalang/internal/lexer"
	"github.com/deniskipeles/swalang/internal/parser"
)

func TestSwahiliParserAcceptsCoreSyntax(t *testing.T) {
	cases := []struct {
		name  string
		input string
	}{
		{"if", "ikiwa Kweli:\n    pita\n"},
		{"if elif else", "ikiwa Uongo:\n    pita\nikiwaingine Kweli:\n    pita\ningine:\n    pita\n"},
		{"while", "wakati Uongo:\n    vunja\n"},
		{"for", "kwa i katika pengo(3):\n    andika(i)\n"},
		{"function", "fafanua ongeza(a, b=1):\n    rudisha a + b\n"},
		{"async function", "sambamba fafanua f():\n    subiri kitu()\n"},
		{"await expression", "sambamba fafanua f():\n    rudisha subiri kitu()\n"},
		{"class", "ainisha Mtu:\n    fafanua __anza__(nafsi):\n        pita\n"},
		{"try except finally", "jaribu:\n    pita\nisipokuwa ValueError:\n    pita\nmwishowe:\n    pita\n"},
		{"raise", "ibua ValueError(\"kosa\")\n"},
		{"assert", "hakikisha Kweli\n"},
		{"delete", "d = {\"a\": 1}\nfuta d[\"a\"]\n"},
		{"import", "leta mod\n"},
		{"from import", "kutoka mod leta x\n"},
		{"import alias", "leta mod kama m\n"},
		{"with", "pamoja open(\"f\"):\n    pita\n"},
		{"lambda", "f = lambda x: x + 1\n"},
		{"yield", "fafanua j():\n    zalisha 1\n"},
		{"list comprehension", "[x kwa x katika pengo(3)]\n"},
		{"set comprehension", "{x kwa x katika pengo(3)}\n"},
		{"conditional expression", "1 ikiwa Kweli ingine 2\n"},
		{"multiword operators", "x = 1\nikiwa x ni sio 2 na x sio katika [3]:\n    pita\n"},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			p := parser.New(lexer.New(tc.input))
			p.ParseProgram()
			if errs := p.Errors(); len(errs) != 0 {
				t.Fatalf("unexpected parser errors for:\n%s\n%v", tc.input, errs)
			}
		})
	}
}
