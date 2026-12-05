package object

import (
	"strings"
	"unicode/utf16"
	"unicode/utf8"

	"github.com/deniskipeles/pylearn/internal/constants"
)

type codecOptions struct {
	encoding string
	errors   string
}

func parseCodecOptions(args []Object) (codecOptions, Object) {
	opts := codecOptions{encoding: "utf-8", errors: "strict"}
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
		return opts, NewError(constants.TypeError, "codec accepts at most 2 arguments")
	}
	if len(positional) > 0 {
		s, ok := positional[0].(*String)
		if !ok {
			return opts, NewError(constants.TypeError, "encoding must be a string")
		}
		opts.encoding = s.Value
	}
	if len(positional) > 1 {
		s, ok := positional[1].(*String)
		if !ok {
			return opts, NewError(constants.TypeError, "errors must be a string")
		}
		opts.errors = s.Value
	}
	if kwargs != nil {
		if v, found := kwargs.Get("encoding"); found {
			s, ok := v.(*String)
			if !ok {
				return opts, NewError(constants.TypeError, "encoding must be a string")
			}
			opts.encoding = s.Value
		}
		if v, found := kwargs.Get("errors"); found {
			s, ok := v.(*String)
			if !ok {
				return opts, NewError(constants.TypeError, "errors must be a string")
			}
			opts.errors = s.Value
		}
	}
	opts.encoding = strings.ToLower(strings.ReplaceAll(opts.encoding, "_", "-"))
	opts.errors = strings.ToLower(opts.errors)
	switch opts.errors {
	case "strict", "ignore", "replace":
	default:
		return opts, NewError(constants.ValueError, "unknown error handler name '"+opts.errors+"'")
	}
	return opts, nil
}

func decodeBytes(data []byte, opts codecOptions) (string, Object) {
	switch opts.encoding {
	case "utf-8", "utf8":
		if opts.errors == "strict" && !utf8.Valid(data) {
			return "", NewError(constants.ValueError, "'utf-8' codec can't decode bytes: invalid data")
		}
		if opts.errors == "ignore" {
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
		if opts.errors == "replace" {
			return strings.ToValidUTF8(string(data), string(utf8.RuneError)), nil
		}
		return string(data), nil
	case "ascii", "us-ascii":
		var b strings.Builder
		for _, c := range data {
			if c < 0x80 {
				b.WriteByte(c)
				continue
			}
			switch opts.errors {
			case "ignore":
			case "replace":
				b.WriteRune(utf8.RuneError)
			default:
				return "", NewError(constants.ValueError, "'ascii' codec can't decode byte")
			}
		}
		return b.String(), nil
	case "latin-1", "latin1", "iso-8859-1":
		var b strings.Builder
		for _, c := range data {
			b.WriteRune(rune(c))
		}
		return b.String(), nil
	case "utf-16", "utf-16-le", "utf-16-be":
		if len(data)%2 != 0 {
			switch opts.errors {
			case "ignore":
				data = data[:len(data)-1]
			case "replace":
				data = append(data, 0)
			default:
				return "", NewError(constants.ValueError, "'utf-16' codec can't decode bytes: truncated data")
			}
		}
		bigEndian := opts.encoding == "utf-16-be"
		start := 0
		if opts.encoding == "utf-16" && len(data) >= 2 {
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
		return "", NewError(constants.ValueError, "unknown encoding: "+opts.encoding)
	}
}

func encodeString(s string, opts codecOptions) ([]byte, Object) {
	switch opts.encoding {
	case "utf-8", "utf8":
		return []byte(s), nil
	case "ascii", "us-ascii":
		out := make([]byte, 0, len(s))
		for _, r := range s {
			if r < 0x80 {
				out = append(out, byte(r))
				continue
			}
			switch opts.errors {
			case "ignore":
			case "replace":
				out = append(out, '?')
			default:
				return nil, NewError(constants.ValueError, "'ascii' codec can't encode character")
			}
		}
		return out, nil
	case "latin-1", "latin1", "iso-8859-1":
		out := make([]byte, 0, len(s))
		for _, r := range s {
			if r <= 0xFF {
				out = append(out, byte(r))
				continue
			}
			switch opts.errors {
			case "ignore":
			case "replace":
				out = append(out, '?')
			default:
				return nil, NewError(constants.ValueError, "'latin-1' codec can't encode character")
			}
		}
		return out, nil
	case "utf-16", "utf-16-le", "utf-16-be":
		bigEndian := opts.encoding == "utf-16-be"
		out := make([]byte, 0, len(s)*2+2)
		if opts.encoding == "utf-16" {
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
		return nil, NewError(constants.ValueError, "unknown encoding: "+opts.encoding)
	}
}
