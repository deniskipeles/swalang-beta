"""
JSON encoder/decoder for Swalang.

The module presents the familiar ``json`` API (``dumps``, ``loads``,
``dump``, ``load``) and uses a backend chain:

* ``cjson`` is tried first for parsing and error reporting.
* ``yyjson`` is kept as a fallback when cjson is unavailable.

Serialization is implemented in this module so that options such as
``indent``, ``sort_keys``, ``ensure_ascii``, ``separators``, ``default`` and
``skipkeys`` behave predictably regardless of which C backend is available.

Example
-------
    import json

    text = json.dumps({"name": "Swalang", "stable": True}, indent=2)
    data = json.loads(text)
    assert data["name"] == "Swalang"
"""

import cjson
import yyjson

# ==============================================================================
#  Errors and backend chain
# ==============================================================================

class JSONDecodeError(ValueError):
    """Raised when a JSON document cannot be decoded."""

    def __init__(self, msg, doc="", pos=0):
        self.msg = msg
        self.doc = doc
        self.pos = pos
        super().__init__(msg)


_JSON_BACKENDS = []
_JSON_BACKEND_NAMES = []

try:
    _JSON_BACKENDS.append(cjson)
    _JSON_BACKEND_NAMES.append("cjson")
except Exception:
    pass

try:
    _JSON_BACKENDS.append(yyjson)
    _JSON_BACKEND_NAMES.append("yyjson")
except Exception:
    pass

if len(_JSON_BACKENDS) == 0:
    raise ImportError("json requires either the yyjson or cjson backend")


def backends():
    """Return the names of the JSON backends in fallback order."""
    return list(_JSON_BACKEND_NAMES)


def backend_chain():
    """Alias for :func:`backends`."""
    return backends()


def _to_text(value):
    if isinstance(value, str):
        return value
    if isinstance(value, bytes):
        return value.decode('utf-8')
    if isinstance(value, bytearray):
        return bytes(value).decode('utf-8')
    raise TypeError(format_str("the JSON object must be str, bytes or bytearray, not {type(value)}"))


def _backend_loads(text):
    last_error = None
    for backend in _JSON_BACKENDS:
        try:
            return backend.loads(text)
        except Exception as error:
            last_error = error
    raise JSONDecodeError(format_str("Failed to parse JSON: {last_error}"), text, 0)


# ==============================================================================
#  String escaping and scalar formatting
# ==============================================================================

_HEX_DIGITS = "0123456789abcdef"

_ESCAPE_CHARS = {
    '"': '\\"',
    '\\': '\\\\',
    '\b': '\\b',
    '\f': '\\f',
    '\n': '\\n',
    '\r': '\\r',
    '\t': '\\t',
}


def _hex4(value):
    return _HEX_DIGITS[(value >> 12) & 15] + _HEX_DIGITS[(value >> 8) & 15] + _HEX_DIGITS[(value >> 4) & 15] + _HEX_DIGITS[value & 15]


def _escape_string(value, ensure_ascii):
    out = ['"']
    for ch in value:
        if ch in _ESCAPE_CHARS:
            out.append(_ESCAPE_CHARS[ch])
            continue

        code = ord(ch)
        if code < 0x20:
            out.append("\\u" + _hex4(code))
        elif ensure_ascii and code > 0x7E:
            if code > 0xFFFF:
                code = code - 0x10000
                high = 0xD800 + (code >> 10)
                low = 0xDC00 + (code & 0x3FF)
                out.append("\\u" + _hex4(high))
                out.append("\\u" + _hex4(low))
            else:
                out.append("\\u" + _hex4(code))
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def _format_float(value, allow_nan):
    text = str(value)
    if text == "nan" or text == "NaN":
        if not allow_nan:
            raise ValueError("Out of range float values are not JSON compliant")
        return "NaN"
    if text in ("inf", "+inf", "Infinity", "+Inf"):
        if not allow_nan:
            raise ValueError("Out of range float values are not JSON compliant")
        return "Infinity"
    if text in ("-inf", "-Infinity", "-Inf"):
        if not allow_nan:
            raise ValueError("Out of range float values are not JSON compliant")
        return "-Infinity"
    return text


def _key_to_string(key, skipkeys):
    if isinstance(key, str):
        return key
    if key is True:
        return "true"
    if key is False:
        return "false"
    if key is None:
        return "null"
    if isinstance(key, (int, float)):
        return str(key)
    if skipkeys:
        return None
    raise TypeError(format_str("keys must be str, int, float, bool or None, not {type(key)}"))


# ==============================================================================
#  Encoder
# ==============================================================================

def _encode(obj, level, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen,):
    if obj is None:
        return "null"
    if obj is True:
        return "true"
    if obj is False:
        return "false"
    if isinstance(obj, str):
        return _escape_string(obj, ensure_ascii)
    if isinstance(obj, int):
        return str(obj)
    if isinstance(obj, float):
        return _format_float(obj, allow_nan)

    if isinstance(obj, (list, tuple)):
        if check_circular:
            obj_id = id(obj)
            if obj_id in seen:
                raise ValueError("Circular reference detected")
            seen.append(obj_id)
        try:
            if len(obj) == 0:
                return "[]"
            parts = []
            for item in obj:
                parts.append(_encode(item, level + 1, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen))
            if pretty:
                pad = indent_str * (level + 1)
                end_pad = indent_str * level
                return "[\n" + pad + (",\n" + pad).join(parts) + "\n" + end_pad + "]"
            return "[" + item_sep.join(parts) + "]"
        finally:
            if check_circular:
                seen.pop()
        return "[]"

    if isinstance(obj, dict):
        if check_circular:
            obj_id = id(obj)
            if obj_id in seen:
                raise ValueError("Circular reference detected")
            seen.append(obj_id)
        try:
            keys = obj.keys()
            if sort_keys:
                keys = sorted(keys)
            parts = []
            for key in keys:
                key_str = _key_to_string(key, skipkeys)
                if key_str is None:
                    continue
                value_str = _encode(obj[key], level + 1, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen)
                parts.append(_escape_string(key_str, ensure_ascii) + key_sep + value_str)
            if len(parts) == 0:
                return "{}"
            if pretty:
                pad = indent_str * (level + 1)
                end_pad = indent_str * level
                return "{\n" + pad + (",\n" + pad).join(parts) + "\n" + end_pad + "}"
            return "{" + item_sep.join(parts) + "}"
        finally:
            if check_circular:
                seen.pop()
        return "{}"

    if default is not None:
        return _encode(default(obj), level, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen)

    raise TypeError(format_str("Object of type {type(obj)} is not JSON serializable"))


def dumps(obj, indent=None, sort_keys=False, ensure_ascii=True, separators=None, default=None, skipkeys=False, allow_nan=True, check_circular=True, cls=None,):
    """Serialize ``obj`` to a JSON string."""
    if cls is not None:
        encoder = cls(
            indent=indent,
            sort_keys=sort_keys,
            ensure_ascii=ensure_ascii,
            separators=separators,
            default=default,
            skipkeys=skipkeys,
            allow_nan=allow_nan,
            check_circular=check_circular,
        )
        return encoder.encode(obj)

    indent_str = ""
    if indent is not None:
        if isinstance(indent, bool):
            indent_str = "  " if indent else ""
        elif isinstance(indent, int):
            indent_str = " " * indent
        elif isinstance(indent, str):
            indent_str = indent

    item_sep = ","
    key_sep = ": "
    if separators is not None:
        item_sep = separators[0]
        key_sep = separators[1]
    elif not indent_str:
        item_sep = ", "
        key_sep = ": "

    return _encode(
        obj,
        0,
        indent_str,
        indent is not None,
        item_sep,
        key_sep,
        sort_keys,
        ensure_ascii,
        skipkeys,
        allow_nan,
        default,
        check_circular,
        [],
    )


# ==============================================================================
#  Decoder
# ==============================================================================

# ==============================================================================
#  Recursive-descent parser
# ==============================================================================

class _ObjectPairs:
    """Internal representation of a JSON object before conversion."""

    def __init__(self, pairs):
        self.pairs = pairs


class _Number:
    """A JSON number, kept as text so parse_int/parse_float see the source."""

    def __init__(self, text, is_float):
        self.text = text
        self.is_float = is_float


class _JSONParser:
    def __init__(self, text):
        self.text = text
        self.pos = 0
        self.length = len(text)

    def error(self, msg):
        raise JSONDecodeError(msg, self.text, self.pos)

    def skip_ws(self):
        while self.pos < self.length:
            ch = self.text[self.pos]
            if ch == ' ' or ch == '\t' or ch == '\n' or ch == '\r':
                self.pos = self.pos + 1
            else:
                break

    def parse(self):
        self.skip_ws()
        if self.pos >= self.length:
            self.error("Expecting value")
        value = self.parse_value()
        self.skip_ws()
        if self.pos != self.length:
            self.error("Extra data")
        return value

    def parse_value(self):
        self.skip_ws()
        if self.pos >= self.length:
            self.error("Expecting value")
        ch = self.text[self.pos]
        if ch == '"':
            return self.parse_string()
        if ch == '{':
            return self.parse_object()
        if ch == '[':
            return self.parse_array()
        if self.match_literal("true"):
            return True
        if self.match_literal("false"):
            return False
        if self.match_literal("null"):
            return None
        if self.match_literal("NaN"):
            return float("nan")
        if self.match_literal("Infinity"):
            return float("inf")
        if self.match_literal("-Infinity"):
            return float("-inf")
        if ch == '-' or (ch >= '0' and ch <= '9'):
            return self.parse_number()
        self.error("Expecting value")

    def match_literal(self, literal):
        end = self.pos + len(literal)
        if self.text[self.pos:end] == literal:
            self.pos = end
            return True
        return False

    def parse_number(self):
        start = self.pos
        if self.text[self.pos] == '-':
            self.pos = self.pos + 1
            if self.pos >= self.length:
                self.error("Expecting value")
        ch = self.text[self.pos]
        if ch == '0':
            self.pos = self.pos + 1
        elif ch >= '1' and ch <= '9':
            while self.pos < self.length:
                ch = self.text[self.pos]
                if ch >= '0' and ch <= '9':
                    self.pos = self.pos + 1
                else:
                    break
        else:
            self.error("Expecting value")

        is_float = False
        if self.pos < self.length and self.text[self.pos] == '.':
            is_float = True
            self.pos = self.pos + 1
            if self.pos >= self.length or self.text[self.pos] < '0' or self.text[self.pos] > '9':
                self.error("Expecting value")
            while self.pos < self.length:
                ch = self.text[self.pos]
                if ch >= '0' and ch <= '9':
                    self.pos = self.pos + 1
                else:
                    break

        if self.pos < self.length and (self.text[self.pos] == 'e' or self.text[self.pos] == 'E'):
            is_float = True
            self.pos = self.pos + 1
            if self.pos < self.length and (self.text[self.pos] == '+' or self.text[self.pos] == '-'):
                self.pos = self.pos + 1
            if self.pos >= self.length or self.text[self.pos] < '0' or self.text[self.pos] > '9':
                self.error("Expecting value")
            while self.pos < self.length:
                ch = self.text[self.pos]
                if ch >= '0' and ch <= '9':
                    self.pos = self.pos + 1
                else:
                    break

        token = self.text[start:self.pos]
        return _Number(token, is_float)

    def parse_string(self):
        start = self.pos
        self.pos = self.pos + 1
        out = []
        while self.pos < self.length:
            ch = self.text[self.pos]
            self.pos = self.pos + 1
            if ch == '"':
                return "".join(out)
            if ch == '\\':
                if self.pos >= self.length:
                    self.error("Unterminated string")
                esc = self.text[self.pos]
                self.pos = self.pos + 1
                if esc == '"':
                    out.append('"')
                elif esc == '\\':
                    out.append('\\')
                elif esc == '/':
                    out.append('/')
                elif esc == 'b':
                    out.append('\b')
                elif esc == 'f':
                    out.append('\f')
                elif esc == 'n':
                    out.append('\n')
                elif esc == 'r':
                    out.append('\r')
                elif esc == 't':
                    out.append('\t')
                elif esc == 'u':
                    code = self.parse_hex4()
                    if code >= 0xD800 and code <= 0xDBFF:
                        if self.pos + 1 < self.length and self.text[self.pos] == '\\' and self.text[self.pos + 1] == 'u':
                            self.pos = self.pos + 2
                            low = self.parse_hex4()
                            if low >= 0xDC00 and low <= 0xDFFF:
                                code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                            else:
                                out.append(chr(code))
                                code = low
                    out.append(chr(code))
                else:
                    self.pos = self.pos - 1
                    self.error("Invalid \\escape")
            else:
                if ord(ch) < 0x20:
                    self.pos = self.pos - 1
                    self.error("Invalid control character")
                out.append(ch)
        self.pos = start
        self.error("Unterminated string starting at")

    def parse_hex4(self):
        if self.pos + 4 > self.length:
            self.error("Invalid \\uXXXX escape")
        digits = self.text[self.pos:self.pos + 4]
        value = 0
        i = 0
        while i < 4:
            ch = digits[i]
            if ch >= '0' and ch <= '9':
                value = value * 16 + (ord(ch) - 48)
            elif ch >= 'a' and ch <= 'f':
                value = value * 16 + (ord(ch) - 87)
            elif ch >= 'A' and ch <= 'F':
                value = value * 16 + (ord(ch) - 55)
            else:
                self.error("Invalid \\uXXXX escape")
            i = i + 1
        self.pos = self.pos + 4
        return value

    def parse_array(self):
        self.pos = self.pos + 1
        result = []
        self.skip_ws()
        if self.pos < self.length and self.text[self.pos] == ']':
            self.pos = self.pos + 1
            return result
        while True:
            result.append(self.parse_value())
            self.skip_ws()
            if self.pos >= self.length:
                self.error("Expecting ',' delimiter")
            ch = self.text[self.pos]
            self.pos = self.pos + 1
            if ch == ']':
                return result
            if ch != ',':
                self.pos = self.pos - 1
                self.error("Expecting ',' delimiter")

    def parse_object(self):
        self.pos = self.pos + 1
        pairs = []
        self.skip_ws()
        if self.pos < self.length and self.text[self.pos] == '}':
            self.pos = self.pos + 1
            return _ObjectPairs(pairs)
        while True:
            self.skip_ws()
            if self.pos >= self.length or self.text[self.pos] != '"':
                self.error("Expecting property name enclosed in double quotes")
            key = self.parse_string()
            self.skip_ws()
            if self.pos >= self.length or self.text[self.pos] != ':':
                self.error("Expecting ':' delimiter")
            self.pos = self.pos + 1
            value = self.parse_value()
            pairs.append((key, value))
            self.skip_ws()
            if self.pos >= self.length:
                self.error("Expecting ',' delimiter")
            ch = self.text[self.pos]
            self.pos = self.pos + 1
            if ch == '}':
                return _ObjectPairs(pairs)
            if ch != ',':
                self.pos = self.pos - 1
                self.error("Expecting ',' delimiter")


def _parse_json(text):
    return _JSONParser(text).parse()

def _convert(value, object_hook, object_pairs_hook, parse_int, parse_float,):
    if isinstance(value, _Number):
        if value.is_float:
            if parse_float is not None:
                return parse_float(value.text)
            return float(value.text)
        if parse_int is not None:
            return parse_int(value.text)
        return int(value.text)

    if isinstance(value, _ObjectPairs):
        pairs = []
        for pair in value.pairs:
            pairs.append((pair[0], _convert(pair[1], object_hook, object_pairs_hook, parse_int, parse_float)))
        if object_pairs_hook is not None:
            return object_pairs_hook(pairs)
        result = {}
        for pair in pairs:
            result[pair[0]] = pair[1]
        if object_hook is not None:
            return object_hook(result)
        return result

    if isinstance(value, dict):
        pairs = []
        for key in value.keys():
            pairs.append((key, _convert(value[key], object_hook, object_pairs_hook, parse_int, parse_float)))
        if object_pairs_hook is not None:
            return object_pairs_hook(pairs)
        result = {}
        for pair in pairs:
            result[pair[0]] = pair[1]
        if object_hook is not None:
            return object_hook(result)
        return result

    if isinstance(value, list):
        result = []
        for item in value:
            result.append(_convert(item, object_hook, object_pairs_hook, parse_int, parse_float))
        return result

    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        if parse_int is not None:
            return parse_int(value)
        return value
    if isinstance(value, float):
        if parse_float is not None:
            return parse_float(value)
        return value

    return value


def loads(s, object_hook=None, object_pairs_hook=None, parse_int=None, parse_float=None, cls=None,):
    """Deserialize a JSON document."""
    if cls is not None:
        decoder = cls(
            object_hook=object_hook,
            object_pairs_hook=object_pairs_hook,
            parse_int=parse_int,
            parse_float=parse_float,
        )
        return decoder.decode(s)

    text = _to_text(s)
    value = _parse_json(text)
    return _convert(value, object_hook, object_pairs_hook, parse_int, parse_float)


def load(fp, **kwargs):
    """Read JSON from a file-like object."""
    return loads(fp.read(), **kwargs)


def dump(obj, fp, **kwargs):
    """Write JSON to a file-like object."""
    fp.write(dumps(obj, **kwargs))
    return None


# ==============================================================================
#  Encoder / Decoder classes
# ==============================================================================

class JSONEncoder:
    def __init__(self, indent=None, sort_keys=False, ensure_ascii=True, separators=None, default=None, skipkeys=False, allow_nan=True, check_circular=True,):
        self.indent = indent
        self.sort_keys = sort_keys
        self.ensure_ascii = ensure_ascii
        self.separators = separators
        self.default = default
        self.skipkeys = skipkeys
        self.allow_nan = allow_nan
        self.check_circular = check_circular

    def encode(self, obj):
        return dumps(
            obj,
            indent=self.indent,
            sort_keys=self.sort_keys,
            ensure_ascii=self.ensure_ascii,
            separators=self.separators,
            default=self.default,
            skipkeys=self.skipkeys,
            allow_nan=self.allow_nan,
            check_circular=self.check_circular,
        )

    def iterencode(self, obj):
        """Return the encoded document as a one-element list."""
        return [self.encode(obj)]


class JSONDecoder:
    def __init__(self, object_hook=None, object_pairs_hook=None, parse_int=None, parse_float=None,):
        self.object_hook = object_hook
        self.object_pairs_hook = object_pairs_hook
        self.parse_int = parse_int
        self.parse_float = parse_float

    def decode(self, s):
        return loads(
            s,
            object_hook=self.object_hook,
            object_pairs_hook=self.object_pairs_hook,
            parse_int=self.parse_int,
            parse_float=self.parse_float,
        )

    def raw_decode(self, s, idx=0):
        """Decode one document starting at ``idx``.

        The backend chain does not expose the exact end offset, so the second
        return value is the length of the decoded slice.
        """
        text = _to_text(s)
        tail = text[idx:]
        return self.decode(tail), len(tail)
