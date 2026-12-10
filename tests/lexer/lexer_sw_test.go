//go:build sw

package lexer_test

import (
	"testing"

	"github.com/deniskipeles/swalang/internal/lexer"
)

func TestSwahiliKeywords(t *testing.T) {
	cases := []struct {
		word string
		want lexer.TokenType
	}{
		{"fafanua", lexer.FUNCTION},
		{"Kweli", lexer.TRUE},
		{"Uongo", lexer.FALSE},
		{"ikiwa", lexer.IF},
		{"ikiwaingine", lexer.ELIF},
		{"ingine", lexer.ELSE},
		{"rudisha", lexer.RETURN},
		{"kwa", lexer.FOR},
		{"wakati", lexer.WHILE},
		{"katika", lexer.IN},
		{"na", lexer.AND},
		{"au", lexer.OR},
		{"sio", lexer.NOT},
		{"Tupu", lexer.NIL},
		{"vunja", lexer.BREAK},
		{"endelea", lexer.CONTINUE},
		{"ainisha", lexer.CLASS},
		{"pita", lexer.PASS},
		{"leta", lexer.IMPORT},
		{"kutoka", lexer.FROM},
		{"kama", lexer.AS},
		{"jaribu", lexer.TRY},
		{"isipokuwa", lexer.EXCEPT},
		{"ibua", lexer.RAISE},
		{"mwishowe", lexer.FINALLY},
		{"futa", lexer.DEL},
		{"kote", lexer.GLOBAL},
		{"pamoja", lexer.WITH},
		{"sambamba", lexer.ASYNC},
		{"subiri", lexer.AWAIT},
		{"ni", lexer.IS},
		{"zalisha", lexer.YIELD},
		{"hakikisha", lexer.ASSERT},
		{"lambda", lexer.LAMBDA},
	}

	for _, tc := range cases {
		t.Run(tc.word, func(t *testing.T) {
			if got := lexer.LookupIdent(tc.word); got != tc.want {
				t.Fatalf("LookupIdent(%q) = %s, want %s", tc.word, got, tc.want)
			}
		})
	}
}

func TestSwahiliMultiwordOperators(t *testing.T) {
	cases := []struct {
		input string
		want  lexer.TokenType
		lit   string
	}{
		{"sio katika", lexer.NOT_IN, "sio katika"},
		{"ni sio", lexer.IS_NOT, "ni sio"},
		{"sio  katika", lexer.NOT_IN, "sio katika"},
	}

	for _, tc := range cases {
		t.Run(tc.input, func(t *testing.T) {
			tok := lexer.New(tc.input).NextToken()
			if tok.Type != tc.want {
				t.Fatalf("token type = %s, want %s", tok.Type, tc.want)
			}
			if tok.Literal != tc.lit {
				t.Fatalf("token literal = %q, want %q", tok.Literal, tc.lit)
			}
		})
	}
}

func TestSwahiliKeywordsAreNotPrefixes(t *testing.T) {
	for _, word := range []string{"ikiwa2", "ni_sampuli", "sio_sawa", "kwa_mfano", "nafsi"} {
		if got := lexer.LookupIdent(word); got != lexer.IDENT {
			t.Fatalf("LookupIdent(%q) = %s, want IDENT", word, got)
		}
	}
}
