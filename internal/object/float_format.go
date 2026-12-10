package object

import (
	"math"
	"strconv"
	"strings"

	"github.com/deniskipeles/pylearn/internal/constants"
)

// FormatFloat renders a float the way Python's str()/repr() does: the
// shortest round-tripping representation, with a trailing ".0" for integral
// values and scientific notation outside the range [1e-4, 1e16).
func FormatFloat(value float64) string {
	if math.IsNaN(value) {
		return constants.FLOAT_NAN
	}
	if math.IsInf(value, 1) {
		return constants.FLOAT_INF
	}
	if math.IsInf(value, -1) {
		return constants.FLOAT_NEG_INF
	}
	if value == 0 {
		if math.Signbit(value) {
			return constants.FLOAT_NEG_ZERO
		}
		return constants.FLOAT_ZERO
	}

	exp := decimalExponent(value)
	if exp >= -4 && exp < 16 {
		text := strconv.FormatFloat(value, 'f', -1, 64)
		if !strings.Contains(text, constants.FLOAT_DOT) {
			text += constants.FLOAT_DOT_ZERO
		}
		return text
	}
	return strconv.FormatFloat(value, 'e', -1, 64)
}

func decimalExponent(value float64) int {
	text := strconv.FormatFloat(math.Abs(value), 'e', -1, 64)
	idx := strings.LastIndexByte(text, 'e')
	if idx == -1 {
		return 0
	}
	exp, err := strconv.Atoi(text[idx+1:])
	if err != nil {
		return 0
	}
	return exp
}
