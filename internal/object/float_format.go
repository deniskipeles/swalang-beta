package object

import (
	"math"
	"strconv"
	"strings"
)

// FormatFloat renders a float the way Python's str()/repr() does: the
// shortest round-tripping representation, with a trailing ".0" for integral
// values and scientific notation outside the range [1e-4, 1e16).
func FormatFloat(value float64) string {
	if math.IsNaN(value) {
		return "nan"
	}
	if math.IsInf(value, 1) {
		return "inf"
	}
	if math.IsInf(value, -1) {
		return "-inf"
	}
	if value == 0 {
		if math.Signbit(value) {
			return "-0.0"
		}
		return "0.0"
	}

	exp := decimalExponent(value)
	if exp >= -4 && exp < 16 {
		text := strconv.FormatFloat(value, 'f', -1, 64)
		if !strings.Contains(text, ".") {
			text += ".0"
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
