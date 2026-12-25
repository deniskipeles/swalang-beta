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

leta cjson
leta yyjson

# ==============================================================================
#  Errors and backend chain
# ==============================================================================

ainisha JSONDecodeError(KosaLaThamani):
    """Raised when a JSON document cannot be decoded."""

    fafanua __anza__(nafsi, msg, doc="", pos=0):
        nafsi.msg = msg
        nafsi.doc = doc
        nafsi.pos = pos
        bora().__anza__(msg)


_JSON_BACKENDS = []
_JSON_BACKEND_NAMES = []

jaribu:
    _JSON_BACKENDS.append(cjson)
    _JSON_BACKEND_NAMES.append("cjson")
isipokuwa Isipokuwa:
    pita

jaribu:
    _JSON_BACKENDS.append(yyjson)
    _JSON_BACKEND_NAMES.append("yyjson")
isipokuwa Isipokuwa:
    pita

ikiwa urefu(_JSON_BACKENDS) == 0:
    ibua KosaLaUingizaji("json requires either the yyjson or cjson backend")


fafanua backends():
    """Return the names of the JSON backends in fallback order."""
    rudisha orodha(_JSON_BACKEND_NAMES)


fafanua backend_chain():
    """Alias for :func:`backends`."""
    rudisha backends()


fafanua _to_text(value):
    ikiwa ni_sampuli(value, maneno):
        rudisha value
    ikiwa ni_sampuli(value, baiti):
        rudisha value.decode('utf-8')
    ikiwa ni_sampuli(value, safu_ya_baiti):
        rudisha baiti(value).decode('utf-8')
    ibua KosaLaAina(umbiza_maneno("the JSON object must be str, bytes or bytearray, not {aina(value)}"))


fafanua _backend_loads(text):
    last_error = Tupu
    kwa backend katika _JSON_BACKENDS:
        jaribu:
            rudisha backend.loads(text)
        isipokuwa Isipokuwa kama error:
            last_error = error
    ibua KosaLaKusimbuaJSON(umbiza_maneno("Failed to parse JSON: {last_error}"), text, 0)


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


fafanua _hex4(value):
    rudisha _HEX_DIGITS[(value >> 12) & 15] + _HEX_DIGITS[(value >> 8) & 15] + _HEX_DIGITS[(value >> 4) & 15] + _HEX_DIGITS[value & 15]


fafanua _escape_string(value, ensure_ascii):
    out = ['"']
    kwa ch katika value:
        ikiwa ch katika _ESCAPE_CHARS:
            out.append(_ESCAPE_CHARS[ch])
            endelea

        code = nambari_ya_herufi(ch)
        ikiwa code < 0x20:
            out.append("\\u" + _hex4(code))
        ikiwaingine ensure_ascii na code > 0x7E:
            ikiwa code > 0xFFFF:
                code = code - 0x10000
                high = 0xD800 + (code >> 10)
                low = 0xDC00 + (code & 0x3FF)
                out.append("\\u" + _hex4(high))
                out.append("\\u" + _hex4(low))
            ingine:
                out.append("\\u" + _hex4(code))
        ingine:
            out.append(ch)
    out.append('"')
    rudisha "".join(out)


fafanua _format_float(value, allow_nan):
    text = maneno(value)
    ikiwa text == "nan" au text == "NaN":
        ikiwa sio allow_nan:
            ibua KosaLaThamani("Out of range float values are not JSON compliant")
        rudisha "NaN"
    ikiwa text katika ("inf", "+inf", "Infinity", "+Inf"):
        ikiwa sio allow_nan:
            ibua KosaLaThamani("Out of range float values are not JSON compliant")
        rudisha "Infinity"
    ikiwa text katika ("-inf", "-Infinity", "-Inf"):
        ikiwa sio allow_nan:
            ibua KosaLaThamani("Out of range float values are not JSON compliant")
        rudisha "-Infinity"
    rudisha text


fafanua _key_to_string(key, skipkeys):
    ikiwa ni_sampuli(key, maneno):
        rudisha key
    ikiwa key ni Kweli:
        rudisha "true"
    ikiwa key ni Uongo:
        rudisha "false"
    ikiwa key ni Tupu:
        rudisha "null"
    ikiwa ni_sampuli(key, (nambakamili, nambadesimali)):
        rudisha maneno(key)
    ikiwa skipkeys:
        rudisha Tupu
    ibua KosaLaAina(umbiza_maneno("keys must be str, int, float, bool or None, not {aina(key)}"))


# ==============================================================================
#  Encoder
# ==============================================================================

fafanua _encode(obj, level, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen,):
    ikiwa obj ni Tupu:
        rudisha "null"
    ikiwa obj ni Kweli:
        rudisha "true"
    ikiwa obj ni Uongo:
        rudisha "false"
    ikiwa ni_sampuli(obj, maneno):
        rudisha _escape_string(obj, ensure_ascii)
    ikiwa ni_sampuli(obj, nambakamili):
        rudisha maneno(obj)
    ikiwa ni_sampuli(obj, nambadesimali):
        rudisha _format_float(obj, allow_nan)

    ikiwa ni_sampuli(obj, (orodha, safu)):
        ikiwa check_circular:
            obj_id = kitambulisho(obj)
            ikiwa obj_id katika seen:
                ibua KosaLaThamani("Circular reference detected")
            seen.append(obj_id)
        jaribu:
            ikiwa urefu(obj) == 0:
                rudisha "[]"
            parts = []
            kwa item katika obj:
                parts.append(_encode(item, level + 1, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen))
            ikiwa pretty:
                pad = indent_str * (level + 1)
                end_pad = indent_str * level
                rudisha "[\n" + pad + (",\n" + pad).join(parts) + "\n" + end_pad + "]"
            rudisha "[" + item_sep.join(parts) + "]"
        mwishowe:
            ikiwa check_circular:
                seen.pop()
        rudisha "[]"

    ikiwa ni_sampuli(obj, kamusi):
        ikiwa check_circular:
            obj_id = kitambulisho(obj)
            ikiwa obj_id katika seen:
                ibua KosaLaThamani("Circular reference detected")
            seen.append(obj_id)
        jaribu:
            keys = obj.keys()
            ikiwa sort_keys:
                keys = panga(keys)
            parts = []
            kwa key katika keys:
                key_str = _key_to_string(key, skipkeys)
                ikiwa key_str ni Tupu:
                    endelea
                value_str = _encode(obj[key], level + 1, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen)
                parts.append(_escape_string(key_str, ensure_ascii) + key_sep + value_str)
            ikiwa urefu(parts) == 0:
                rudisha "{}"
            ikiwa pretty:
                pad = indent_str * (level + 1)
                end_pad = indent_str * level
                rudisha "{\n" + pad + (",\n" + pad).join(parts) + "\n" + end_pad + "}"
            rudisha "{" + item_sep.join(parts) + "}"
        mwishowe:
            ikiwa check_circular:
                seen.pop()
        rudisha "{}"

    ikiwa default ni sio Tupu:
        rudisha _encode(default(obj), level, indent_str, pretty, item_sep, key_sep, sort_keys, ensure_ascii, skipkeys, allow_nan, default, check_circular, seen)

    ibua KosaLaAina(umbiza_maneno("Object of type {aina(obj)} is not JSON serializable"))


fafanua dumps(obj, indent=Tupu, sort_keys=Uongo, ensure_ascii=Kweli, separators=Tupu, default=Tupu, skipkeys=Uongo, allow_nan=Kweli, check_circular=Kweli, cls=Tupu,):
    """Serialize ``obj`` to a JSON string."""
    ikiwa cls ni sio Tupu:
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
        rudisha encoder.encode(obj)

    indent_str = ""
    ikiwa indent ni sio Tupu:
        ikiwa ni_sampuli(indent, ukweli):
            indent_str = "  " ikiwa indent ingine ""
        ikiwaingine ni_sampuli(indent, nambakamili):
            indent_str = " " * indent
        ikiwaingine ni_sampuli(indent, maneno):
            indent_str = indent

    item_sep = ","
    key_sep = ": "
    ikiwa separators ni sio Tupu:
        item_sep = separators[0]
        key_sep = separators[1]
    ikiwaingine sio indent_str:
        item_sep = ", "
        key_sep = ": "

    rudisha _encode(
        obj,
        0,
        indent_str,
        indent ni sio Tupu,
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

ainisha _ObjectPairs:
    """Internal representation of a JSON object before conversion."""

    fafanua __anza__(nafsi, pairs):
        nafsi.pairs = pairs


ainisha _Number:
    """A JSON number, kept as text so parse_int/parse_float see the source."""

    fafanua __anza__(nafsi, text, is_float):
        nafsi.text = text
        nafsi.is_float = is_float


ainisha _JSONParser:
    fafanua __anza__(nafsi, text):
        nafsi.text = text
        nafsi.pos = 0
        nafsi.length = urefu(text)

    fafanua error(nafsi, msg):
        ibua KosaLaKusimbuaJSON(msg, nafsi.text, nafsi.pos)

    fafanua skip_ws(nafsi):
        wakati nafsi.pos < nafsi.length:
            ch = nafsi.text[nafsi.pos]
            ikiwa ch == ' ' au ch == '\t' au ch == '\n' au ch == '\r':
                nafsi.pos = nafsi.pos + 1
            ingine:
                vunja

    fafanua parse(nafsi):
        nafsi.skip_ws()
        ikiwa nafsi.pos >= nafsi.length:
            nafsi.error("Expecting value")
        value = nafsi.parse_value()
        nafsi.skip_ws()
        ikiwa nafsi.pos != nafsi.length:
            nafsi.error("Extra data")
        rudisha value

    fafanua parse_value(nafsi):
        nafsi.skip_ws()
        ikiwa nafsi.pos >= nafsi.length:
            nafsi.error("Expecting value")
        ch = nafsi.text[nafsi.pos]
        ikiwa ch == '"':
            rudisha nafsi.parse_string()
        ikiwa ch == '{':
            rudisha nafsi.parse_object()
        ikiwa ch == '[':
            rudisha nafsi.parse_array()
        ikiwa nafsi.match_literal("true"):
            rudisha Kweli
        ikiwa nafsi.match_literal("false"):
            rudisha Uongo
        ikiwa nafsi.match_literal("null"):
            rudisha Tupu
        ikiwa nafsi.match_literal("NaN"):
            rudisha nambadesimali("nan")
        ikiwa nafsi.match_literal("Infinity"):
            rudisha nambadesimali("inf")
        ikiwa nafsi.match_literal("-Infinity"):
            rudisha nambadesimali("-inf")
        ikiwa ch == '-' au (ch >= '0' na ch <= '9'):
            rudisha nafsi.parse_number()
        nafsi.error("Expecting value")

    fafanua match_literal(nafsi, literal):
        end = nafsi.pos + urefu(literal)
        ikiwa nafsi.text[nafsi.pos:end] == literal:
            nafsi.pos = end
            rudisha Kweli
        rudisha Uongo

    fafanua parse_number(nafsi):
        start = nafsi.pos
        ikiwa nafsi.text[nafsi.pos] == '-':
            nafsi.pos = nafsi.pos + 1
            ikiwa nafsi.pos >= nafsi.length:
                nafsi.error("Expecting value")
        ch = nafsi.text[nafsi.pos]
        ikiwa ch == '0':
            nafsi.pos = nafsi.pos + 1
        ikiwaingine ch >= '1' na ch <= '9':
            wakati nafsi.pos < nafsi.length:
                ch = nafsi.text[nafsi.pos]
                ikiwa ch >= '0' na ch <= '9':
                    nafsi.pos = nafsi.pos + 1
                ingine:
                    vunja
        ingine:
            nafsi.error("Expecting value")

        is_float = Uongo
        ikiwa nafsi.pos < nafsi.length na nafsi.text[nafsi.pos] == '.':
            is_float = Kweli
            nafsi.pos = nafsi.pos + 1
            ikiwa nafsi.pos >= nafsi.length au nafsi.text[nafsi.pos] < '0' au nafsi.text[nafsi.pos] > '9':
                nafsi.error("Expecting value")
            wakati nafsi.pos < nafsi.length:
                ch = nafsi.text[nafsi.pos]
                ikiwa ch >= '0' na ch <= '9':
                    nafsi.pos = nafsi.pos + 1
                ingine:
                    vunja

        ikiwa nafsi.pos < nafsi.length na (nafsi.text[nafsi.pos] == 'e' au nafsi.text[nafsi.pos] == 'E'):
            is_float = Kweli
            nafsi.pos = nafsi.pos + 1
            ikiwa nafsi.pos < nafsi.length na (nafsi.text[nafsi.pos] == '+' au nafsi.text[nafsi.pos] == '-'):
                nafsi.pos = nafsi.pos + 1
            ikiwa nafsi.pos >= nafsi.length au nafsi.text[nafsi.pos] < '0' au nafsi.text[nafsi.pos] > '9':
                nafsi.error("Expecting value")
            wakati nafsi.pos < nafsi.length:
                ch = nafsi.text[nafsi.pos]
                ikiwa ch >= '0' na ch <= '9':
                    nafsi.pos = nafsi.pos + 1
                ingine:
                    vunja

        token = nafsi.text[start:nafsi.pos]
        rudisha _Number(token, is_float)

    fafanua parse_string(nafsi):
        start = nafsi.pos
        nafsi.pos = nafsi.pos + 1
        out = []
        wakati nafsi.pos < nafsi.length:
            ch = nafsi.text[nafsi.pos]
            nafsi.pos = nafsi.pos + 1
            ikiwa ch == '"':
                rudisha "".join(out)
            ikiwa ch == '\\':
                ikiwa nafsi.pos >= nafsi.length:
                    nafsi.error("Unterminated string")
                esc = nafsi.text[nafsi.pos]
                nafsi.pos = nafsi.pos + 1
                ikiwa esc == '"':
                    out.append('"')
                ikiwaingine esc == '\\':
                    out.append('\\')
                ikiwaingine esc == '/':
                    out.append('/')
                ikiwaingine esc == 'b':
                    out.append('\b')
                ikiwaingine esc == 'f':
                    out.append('\f')
                ikiwaingine esc == 'n':
                    out.append('\n')
                ikiwaingine esc == 'r':
                    out.append('\r')
                ikiwaingine esc == 't':
                    out.append('\t')
                ikiwaingine esc == 'u':
                    code = nafsi.parse_hex4()
                    ikiwa code >= 0xD800 na code <= 0xDBFF:
                        ikiwa nafsi.pos + 1 < nafsi.length na nafsi.text[nafsi.pos] == '\\' na nafsi.text[nafsi.pos + 1] == 'u':
                            nafsi.pos = nafsi.pos + 2
                            low = nafsi.parse_hex4()
                            ikiwa low >= 0xDC00 na low <= 0xDFFF:
                                code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                            ingine:
                                out.append(herufi(code))
                                code = low
                    out.append(herufi(code))
                ingine:
                    nafsi.pos = nafsi.pos - 1
                    nafsi.error("Invalid \\escape")
            ingine:
                ikiwa nambari_ya_herufi(ch) < 0x20:
                    nafsi.pos = nafsi.pos - 1
                    nafsi.error("Invalid control character")
                out.append(ch)
        nafsi.pos = start
        nafsi.error("Unterminated string starting at")

    fafanua parse_hex4(nafsi):
        ikiwa nafsi.pos + 4 > nafsi.length:
            nafsi.error("Invalid \\uXXXX escape")
        digits = nafsi.text[nafsi.pos:nafsi.pos + 4]
        value = 0
        i = 0
        wakati i < 4:
            ch = digits[i]
            ikiwa ch >= '0' na ch <= '9':
                value = value * 16 + (nambari_ya_herufi(ch) - 48)
            ikiwaingine ch >= 'a' na ch <= 'f':
                value = value * 16 + (nambari_ya_herufi(ch) - 87)
            ikiwaingine ch >= 'A' na ch <= 'F':
                value = value * 16 + (nambari_ya_herufi(ch) - 55)
            ingine:
                nafsi.error("Invalid \\uXXXX escape")
            i = i + 1
        nafsi.pos = nafsi.pos + 4
        rudisha value

    fafanua parse_array(nafsi):
        nafsi.pos = nafsi.pos + 1
        result = []
        nafsi.skip_ws()
        ikiwa nafsi.pos < nafsi.length na nafsi.text[nafsi.pos] == ']':
            nafsi.pos = nafsi.pos + 1
            rudisha result
        wakati Kweli:
            result.append(nafsi.parse_value())
            nafsi.skip_ws()
            ikiwa nafsi.pos >= nafsi.length:
                nafsi.error("Expecting ',' delimiter")
            ch = nafsi.text[nafsi.pos]
            nafsi.pos = nafsi.pos + 1
            ikiwa ch == ']':
                rudisha result
            ikiwa ch != ',':
                nafsi.pos = nafsi.pos - 1
                nafsi.error("Expecting ',' delimiter")

    fafanua parse_object(nafsi):
        nafsi.pos = nafsi.pos + 1
        pairs = []
        nafsi.skip_ws()
        ikiwa nafsi.pos < nafsi.length na nafsi.text[nafsi.pos] == '}':
            nafsi.pos = nafsi.pos + 1
            rudisha _ObjectPairs(pairs)
        wakati Kweli:
            nafsi.skip_ws()
            ikiwa nafsi.pos >= nafsi.length au nafsi.text[nafsi.pos] != '"':
                nafsi.error("Expecting property name enclosed in double quotes")
            key = nafsi.parse_string()
            nafsi.skip_ws()
            ikiwa nafsi.pos >= nafsi.length au nafsi.text[nafsi.pos] != ':':
                nafsi.error("Expecting ':' delimiter")
            nafsi.pos = nafsi.pos + 1
            value = nafsi.parse_value()
            pairs.append((key, value))
            nafsi.skip_ws()
            ikiwa nafsi.pos >= nafsi.length:
                nafsi.error("Expecting ',' delimiter")
            ch = nafsi.text[nafsi.pos]
            nafsi.pos = nafsi.pos + 1
            ikiwa ch == '}':
                rudisha _ObjectPairs(pairs)
            ikiwa ch != ',':
                nafsi.pos = nafsi.pos - 1
                nafsi.error("Expecting ',' delimiter")


fafanua _parse_json(text):
    rudisha _JSONParser(text).parse()

fafanua _convert(value, object_hook, object_pairs_hook, parse_int, parse_float,):
    ikiwa ni_sampuli(value, _Number):
        ikiwa value.is_float:
            ikiwa parse_float ni sio Tupu:
                rudisha parse_float(value.text)
            rudisha nambadesimali(value.text)
        ikiwa parse_int ni sio Tupu:
            rudisha parse_int(value.text)
        rudisha nambakamili(value.text)

    ikiwa ni_sampuli(value, _ObjectPairs):
        pairs = []
        kwa pair katika value.pairs:
            pairs.append((pair[0], _convert(pair[1], object_hook, object_pairs_hook, parse_int, parse_float)))
        ikiwa object_pairs_hook ni sio Tupu:
            rudisha object_pairs_hook(pairs)
        result = {}
        kwa pair katika pairs:
            result[pair[0]] = pair[1]
        ikiwa object_hook ni sio Tupu:
            rudisha object_hook(result)
        rudisha result

    ikiwa ni_sampuli(value, kamusi):
        pairs = []
        kwa key katika value.keys():
            pairs.append((key, _convert(value[key], object_hook, object_pairs_hook, parse_int, parse_float)))
        ikiwa object_pairs_hook ni sio Tupu:
            rudisha object_pairs_hook(pairs)
        result = {}
        kwa pair katika pairs:
            result[pair[0]] = pair[1]
        ikiwa object_hook ni sio Tupu:
            rudisha object_hook(result)
        rudisha result

    ikiwa ni_sampuli(value, orodha):
        result = []
        kwa item katika value:
            result.append(_convert(item, object_hook, object_pairs_hook, parse_int, parse_float))
        rudisha result

    ikiwa ni_sampuli(value, ukweli):
        rudisha value
    ikiwa ni_sampuli(value, nambakamili):
        ikiwa parse_int ni sio Tupu:
            rudisha parse_int(value)
        rudisha value
    ikiwa ni_sampuli(value, nambadesimali):
        ikiwa parse_float ni sio Tupu:
            rudisha parse_float(value)
        rudisha value

    rudisha value


fafanua loads(s, object_hook=Tupu, object_pairs_hook=Tupu, parse_int=Tupu, parse_float=Tupu, cls=Tupu,):
    """Deserialize a JSON document."""
    ikiwa cls ni sio Tupu:
        decoder = cls(
            object_hook=object_hook,
            object_pairs_hook=object_pairs_hook,
            parse_int=parse_int,
            parse_float=parse_float,
        )
        rudisha decoder.decode(s)

    text = _to_text(s)
    value = _parse_json(text)
    rudisha _convert(value, object_hook, object_pairs_hook, parse_int, parse_float)


fafanua load(fp, **kwargs):
    """Read JSON from a file-like object."""
    rudisha loads(fp.read(), **kwargs)


fafanua dump(obj, fp, **kwargs):
    """Write JSON to a file-like object."""
    fp.write(dumps(obj, **kwargs))
    rudisha Tupu


# ==============================================================================
#  Encoder / Decoder classes
# ==============================================================================

ainisha JSONEncoder:
    fafanua __anza__(nafsi, indent=Tupu, sort_keys=Uongo, ensure_ascii=Kweli, separators=Tupu, default=Tupu, skipkeys=Uongo, allow_nan=Kweli, check_circular=Kweli,):
        nafsi.indent = indent
        nafsi.sort_keys = sort_keys
        nafsi.ensure_ascii = ensure_ascii
        nafsi.separators = separators
        nafsi.default = default
        nafsi.skipkeys = skipkeys
        nafsi.allow_nan = allow_nan
        nafsi.check_circular = check_circular

    fafanua encode(nafsi, obj):
        rudisha dumps(
            obj,
            indent=nafsi.indent,
            sort_keys=nafsi.sort_keys,
            ensure_ascii=nafsi.ensure_ascii,
            separators=nafsi.separators,
            default=nafsi.default,
            skipkeys=nafsi.skipkeys,
            allow_nan=nafsi.allow_nan,
            check_circular=nafsi.check_circular,
        )

    fafanua iterencode(nafsi, obj):
        """Return the encoded document as a one-element list."""
        rudisha [nafsi.encode(obj)]


ainisha JSONDecoder:
    fafanua __anza__(nafsi, object_hook=Tupu, object_pairs_hook=Tupu, parse_int=Tupu, parse_float=Tupu,):
        nafsi.object_hook = object_hook
        nafsi.object_pairs_hook = object_pairs_hook
        nafsi.parse_int = parse_int
        nafsi.parse_float = parse_float

    fafanua decode(nafsi, s):
        rudisha loads(
            s,
            object_hook=nafsi.object_hook,
            object_pairs_hook=nafsi.object_pairs_hook,
            parse_int=nafsi.parse_int,
            parse_float=nafsi.parse_float,
        )

    fafanua raw_decode(nafsi, s, idx=0):
        """Decode one document starting at ``idx``.

        The backend chain does not expose the exact end offset, so the second
        return value is the length of the decoded slice.
        """
        text = _to_text(s)
        tail = text[idx:]
        rudisha nafsi.decode(tail), urefu(tail)

# Majina ya Kiswahili
tupa_maneno = dumps
pakia_maneno = loads
tupa = dump
pakia = load
Marshal = dumps
