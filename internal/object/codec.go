package object

import (
	"strings"
	"unicode/utf16"
	"unicode/utf8"

	"github.com/deniskipeles/swalang/internal/constants"
)

type codecOptions struct {
	encoding string
	errors   string
}

func parseCodecOptions(args []Object) (codecOptions, Object) {
	opts := codecOptions{encoding: constants.CODEC_UTF8, errors: constants.CODEC_ERROR_STRICT}
	var positional []Object
	var kwargs *Dict
	for i := 1; i < len(args); i++ {
		if d, ok := args[i].(*Dict); ok && i == len(args)-1 {
			kwargs = d
			continue
		}
		positional = append(positional, args[i])
	}
	if len(positional) > 2 {
		return opts, NewError(constants.TypeError, constants.CODEC_ARG_COUNT_ERROR)
	}
	if len(positional) > 0 {
		s, ok := positional[0].(*String)
		if !ok {
			return opts, NewError(constants.TypeError, constants.CODEC_ENCODING_TYPE_ERROR)
		}
		opts.encoding = s.Value
	}
	if len(positional) > 1 {
		s, ok := positional[1].(*String)
		if !ok {
			return opts, NewError(constants.TypeError, constants.CODEC_ERRORS_TYPE_ERROR)
		}
		opts.errors = s.Value
	}
	if kwargs != nil {
		if v, found := kwargs.Get(constants.CODEC_ENCODING_ARG); found {
			s, ok := v.(*String)
			if !ok {
				return opts, NewError(constants.TypeError, constants.CODEC_ENCODING_TYPE_ERROR)
			}
			opts.encoding = s.Value
		}
		if v, found := kwargs.Get(constants.CODEC_ERRORS_ARG); found {
			s, ok := v.(*String)
			if !ok {
				return opts, NewError(constants.TypeError, constants.CODEC_ERRORS_TYPE_ERROR)
			}
			opts.errors = s.Value
		}
	}
	opts.encoding = strings.ToLower(strings.ReplaceAll(opts.encoding, constants.Underscore, constants.MinusSign))
	opts.errors = strings.ToLower(opts.errors)
	switch opts.errors {
	case constants.CODEC_ERROR_STRICT, constants.CODEC_ERROR_IGNORE, constants.CODEC_ERROR_REPLACE:
	default:
		return opts, NewError(constants.ValueError, constants.CODEC_UNKNOWN_HANDLER+opts.errors+"'")
	}
	return opts, nil
}

func decodeBytes(data []byte, opts codecOptions) (string, Object) {
	switch opts.encoding {
	case constants.CODEC_UTF8, constants.CODEC_UTF8_ALIAS:
		if opts.errors == constants.CODEC_ERROR_STRICT && !utf8.Valid(data) {
			return constants.EmptyString, NewError(constants.ValueError, constants.CODEC_UTF8_DECODE_ERROR)
		}
		if opts.errors == constants.CODEC_ERROR_IGNORE {
			var b strings.Builder
			for len(data) > 0 {
				r, size := utf8.DecodeRune(data)
				if r == utf8.RuneError && size == 1 {
					data = data[1:]
					continue
				}
				b.WriteRune(r)
				data = data[size:]
			}
			return b.String(), nil
		}
		if opts.errors == constants.CODEC_ERROR_REPLACE {
			return strings.ToValidUTF8(string(data), string(utf8.RuneError)), nil
		}
		return string(data), nil
	case constants.CODEC_ASCII, constants.CODEC_ASCII_ALIAS:
		var b strings.Builder
		for _, c := range data {
			if c < 0x80 {
				b.WriteByte(c)
				continue
			}
			switch opts.errors {
			case constants.CODEC_ERROR_IGNORE:
			case constants.CODEC_ERROR_REPLACE:
				b.WriteRune(utf8.RuneError)
			default:
				return constants.EmptyString, NewError(constants.ValueError, constants.CODEC_ASCII_DECODE_ERROR)
			}
		}
		return b.String(), nil
	case constants.CODEC_LATIN1, constants.CODEC_LATIN1_ALIAS, constants.CODEC_LATIN1_ISO:
		var b strings.Builder
		for _, c := range data {
			b.WriteRune(rune(c))
		}
		return b.String(), nil
	case constants.CODEC_UTF16, constants.CODEC_UTF16_LE, constants.CODEC_UTF16_BE:
		if len(data)%2 != 0 {
			switch opts.errors {
			case constants.CODEC_ERROR_IGNORE:
				data = data[:len(data)-1]
			case constants.CODEC_ERROR_REPLACE:
				data = append(data, 0)
			default:
				return constants.EmptyString, NewError(constants.ValueError, constants.CODEC_UTF16_DECODE_ERROR)
			}
		}
		bigEndian := opts.encoding == constants.CODEC_UTF16_BE
		start := 0
		if opts.encoding == constants.CODEC_UTF16 && len(data) >= 2 {
			if data[0] == 0xFE && data[1] == 0xFF {
				bigEndian = true
				start = 2
			} else if data[0] == 0xFF && data[1] == 0xFE {
				bigEndian = false
				start = 2
			}
		}
		units := make([]uint16, 0, (len(data)-start)/2)
		for i := start; i+1 < len(data); i += 2 {
			if bigEndian {
				units = append(units, uint16(data[i])<<8|uint16(data[i+1]))
			} else {
				units = append(units, uint16(data[i+1])<<8|uint16(data[i]))
			}
		}
		return string(utf16.Decode(units)), nil
	default:
		return constants.EmptyString, NewError(constants.ValueError, constants.CODEC_UNKNOWN_ENCODING+opts.encoding)
	}
}

func encodeString(s string, opts codecOptions) ([]byte, Object) {
	switch opts.encoding {
	case constants.CODEC_UTF8, constants.CODEC_UTF8_ALIAS:
		return []byte(s), nil
	case constants.CODEC_ASCII, constants.CODEC_ASCII_ALIAS:
		out := make([]byte, 0, len(s))
		for _, r := range s {
			if r < 0x80 {
				out = append(out, byte(r))
				continue
			}
			switch opts.errors {
			case constants.CODEC_ERROR_IGNORE:
			case constants.CODEC_ERROR_REPLACE:
				out = append(out, '?')
			default:
				return nil, NewError(constants.ValueError, constants.CODEC_ASCII_ENCODE_ERROR)
			}
		}
		return out, nil
	case constants.CODEC_LATIN1, constants.CODEC_LATIN1_ALIAS, constants.CODEC_LATIN1_ISO:
		out := make([]byte, 0, len(s))
		for _, r := range s {
			if r <= 0xFF {
				out = append(out, byte(r))
				continue
			}
			switch opts.errors {
			case constants.CODEC_ERROR_IGNORE:
			case constants.CODEC_ERROR_REPLACE:
				out = append(out, '?')
			default:
				return nil, NewError(constants.ValueError, constants.CODEC_LATIN1_ENCODE_ERROR)
			}
		}
		return out, nil
	case constants.CODEC_UTF16, constants.CODEC_UTF16_LE, constants.CODEC_UTF16_BE:
		bigEndian := opts.encoding == constants.CODEC_UTF16_BE
		out := make([]byte, 0, len(s)*2+2)
		if opts.encoding == constants.CODEC_UTF16 {
			out = append(out, 0xFF, 0xFE)
		}
		for _, unit := range utf16.Encode([]rune(s)) {
			if bigEndian {
				out = append(out, byte(unit>>8), byte(unit))
			} else {
				out = append(out, byte(unit), byte(unit>>8))
			}
		}
		return out, nil
	default:
		return nil, NewError(constants.ValueError, constants.CODEC_UNKNOWN_ENCODING+opts.encoding)
	}
}
