"""
template/__anza__.sw — Production-ready templating engine for Swalang.

Syntax is a strict subset of Jinja2 so templates are portable:

  {{ expression }}           — output an expression (HTML-escaped by default)
  {{ expression | raw }}     — output without escaping
  {# comment #}              — ignored at render time
  {% if expr %}...{% endif %}
  {% elif expr %}
  {% else %}
  {% for item in iterable %}...{% endfor %}
  {% for item in iterable %}...{% else %}...{% endfor %}
  {% set var = expression %}
  {% block name %}...{% endblock %}  (for inheritance)
  {% extends "base.html" %}          (template inheritance)
  {% include "partial.html" %}       (include another template)
  {% raw %}...{% endraw %}           (literal, no processing)

Filters:
  {{ value | upper }}
  {{ value | lower }}
  {{ value | title }}
  {{ value | strip }}
  {{ value | length }}
  {{ value | default("fallback") }}
  {{ value | replace("a","b") }}
  {{ value | truncate(80) }}
  {{ value | escape }}               (always HTML-escape)
  {{ value | raw }}                  (never HTML-escape)
  {{ value | join(", ") }}           (join a list)
  {{ value | first }}
  {{ value | last }}
  {{ value | int }}
  {{ value | float }}
  {{ value | list }}
  {{ value | reverse }}
  {{ value | sort }}
  {{ value | unique }}
  {{ value | keys }}                 (dict keys as list)
  {{ value | values }}               (dict values as list)
  {{ value | items }}                (dict items as list of [k,v])
  {{ value | tojson }}               (serialize to JSON string)

Tests  (used in {% if %} expressions):
  defined(x)     — x is not None
  undefined(x)   — x is None
  none(x)        — x is None
  string(x)      — isinstance str
  number(x)      — isinstance int or float
  iterable(x)    — has __iter__ or is list/dict/str
  mapping(x)     — isinstance dict
  sequence(x)    — isinstance list or str

Global functions available in templates:
  range(start, stop, step=1)
  len(x)
  str(x)
  int(x)
  float(x)
  bool(x)
  list(x)
  dict(**kw)
  max(a, b)
  min(a, b)
  abs(x)
  round(x, n=0)
  zip(a, b)
  enumerate(seq, start=0)
  tojson(x)      — JSON-serialize (uses cjson if available)
"""

leta pcre2
leta os
leta cjson

# ==============================================================================
#  HTML Escaping
# ==============================================================================

_HTML_ESCAPE_TABLE = {
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
}


fafanua escape_html(value):
    """Escape a string for safe insertion into HTML."""
    ikiwa sio ni_sampuli(value, maneno):
        value = _to_str(value)
    result = ""
    kwa ch katika value:
        result = result + _HTML_ESCAPE_TABLE.get(ch, ch)
    rudisha result


ainisha _SafeString:
    """A string that will not be auto-escaped by the template engine."""
    fafanua __anza__(nafsi, s):
        nafsi._s = s ikiwa ni_sampuli(s, maneno) ingine maneno(s)

    fafanua __maneno__(nafsi):
        rudisha nafsi._s

    fafanua __jumlisha__(nafsi, other):
        rudisha _SafeString(nafsi._s + maneno(other))


fafanua Markup(s):
    """Mark a string as safe HTML (will not be escaped)."""
    rudisha _SafeString(s)

# ==============================================================================
#  Type helpers
# ==============================================================================

fafanua _to_str(val):
    ikiwa val ni Tupu:
        rudisha "None"
    ikiwa ni_sampuli(val, ukweli):
        rudisha "True" ikiwa val ingine "False"
    ikiwa ni_sampuli(val, _SafeString):
        rudisha val._s
    rudisha maneno(val)

# ==============================================================================
#  Filters
# ==============================================================================

fafanua _filter_upper(v, *a):      rudisha _to_str(v).upper()
fafanua _filter_lower(v, *a):      rudisha _to_str(v).lower()
fafanua _filter_title(v, *a):
    s = _to_str(v)
    words = s.gawa(' ')
    result = []
    kwa w katika words:
        ikiwa w:
            result.append(w[0].upper() + w[1:].lower())
        ingine:
            result.append(w)
    rudisha ' '.join(result)
fafanua _filter_strip(v, *a):      rudisha _to_str(v).strip()
fafanua _filter_length(v, *a):     rudisha urefu(v) ikiwa v ni sio Tupu ingine 0
fafanua _filter_escape(v, *a):     rudisha _SafeString(escape_html(_to_str(v)))
fafanua _filter_raw(v, *a):        rudisha _SafeString(_to_str(v))
fafanua _filter_int(v, *a):
    jaribu:
        rudisha nambakamili(v)
    isipokuwa Isipokuwa:
        rudisha 0
fafanua _filter_float(v, *a):
    jaribu:
        rudisha nambadesimali(v)
    isipokuwa Isipokuwa:
        rudisha 0.0
fafanua _filter_list(v, *a):
    ikiwa ni_sampuli(v, orodha): rudisha v
    jaribu:
        rudisha orodha(v)
    isipokuwa Isipokuwa:
        rudisha []
fafanua _filter_reverse(v, *a):
    ikiwa ni_sampuli(v, maneno):
        result = ""
        kwa ch katika v:
            result = ch + result
        rudisha result
    jaribu:
        rudisha orodha(reversed(orodha(v)))
    isipokuwa Isipokuwa:
        rudisha v
fafanua _filter_sort(v, *a):
    jaribu:
        rudisha sorted(orodha(v))
    isipokuwa Isipokuwa:
        rudisha v
fafanua _filter_unique(v, *a):
    ikiwa ni_sampuli(v, orodha):
        seen = []
        kwa x katika v:
            ikiwa x sio katika seen:
                seen.append(x)
        rudisha seen
    rudisha v
fafanua _filter_first(v, *a):
    ikiwa ni_sampuli(v, (orodha, maneno)) na urefu(v) > 0: rudisha v[0]
    rudisha Tupu
fafanua _filter_last(v, *a):
    ikiwa ni_sampuli(v, (orodha, maneno)) na urefu(v) > 0: rudisha v[-1]
    rudisha Tupu
fafanua _filter_keys(v, *a):       rudisha orodha(v.keys()) ikiwa ni_sampuli(v, kamusi) ingine []
fafanua _filter_values(v, *a):     rudisha orodha(v.values()) ikiwa ni_sampuli(v, kamusi) ingine []
fafanua _filter_items(v, *a):      rudisha orodha(v.items()) ikiwa ni_sampuli(v, kamusi) ingine []
fafanua _filter_tojson(v, *a):     rudisha _SafeString(cjson.dumps(v))

fafanua _filter_default(v, fallback="", *a):
    rudisha v ikiwa v ni sio Tupu ingine fallback

fafanua _filter_replace(v, old="", new="", *a):
    rudisha _to_str(v).replace(old, new)

fafanua _filter_truncate(v, length=255, *a):
    s = _to_str(v)
    ikiwa urefu(s) <= length:
        rudisha s
    rudisha s[:length - 3] + "..."

fafanua _filter_join(v, sep="", *a):
    ikiwa ni_sampuli(v, orodha):
        rudisha sep.join([_to_str(x) kwa x katika v])
    rudisha _to_str(v)


_FILTERS = {
    'upper':    _filter_upper,
    'lower':    _filter_lower,
    'title':    _filter_title,
    'strip':    _filter_strip,
    'length':   _filter_length,
    'count':    _filter_length,
    'escape':   _filter_escape,
    'e':        _filter_escape,
    'raw':      _filter_raw,
    'safe':     _filter_raw,
    'int':      _filter_int,
    'float':    _filter_float,
    'list':     _filter_list,
    'reverse':  _filter_reverse,
    'sort':     _filter_sort,
    'unique':   _filter_unique,
    'first':    _filter_first,
    'last':     _filter_last,
    'keys':     _filter_keys,
    'values':   _filter_values,
    'items':    _filter_items,
    'tojson':   _filter_tojson,
    'default':  _filter_default,
    'd':        _filter_default,
    'replace':  _filter_replace,
    'truncate': _filter_truncate,
    'join':     _filter_join,
}

# ==============================================================================
#  Template tests (used in {% if %} conditions: is defined, is string, ...)
# ==============================================================================

_TESTS = {
    'defined':   (lambda v: v ni sio Tupu),
    'undefined': (lambda v: v ni Tupu),
    'none':      (lambda v: v ni Tupu),
    'string':    (lambda v: ni_sampuli(v, maneno)),
    'number':    (lambda v: ni_sampuli(v, (nambakamili, nambadesimali)) na sio ni_sampuli(v, ukweli)),
    'integer':   (lambda v: ni_sampuli(v, nambakamili) na sio ni_sampuli(v, ukweli)),
    'float':     (lambda v: ni_sampuli(v, nambadesimali)),
    'boolean':   (lambda v: ni_sampuli(v, ukweli)),
    'iterable':  (lambda v: ni_sampuli(v, (orodha, kamusi, maneno, safu))),
    'mapping':   (lambda v: ni_sampuli(v, kamusi)),
    'sequence':  (lambda v: ni_sampuli(v, (orodha, maneno, safu))),
    'odd':       (lambda v: ni_sampuli(v, nambakamili) na v % 2 != 0),
    'even':      (lambda v: ni_sampuli(v, nambakamili) na v % 2 == 0),
    'divisibleby': (lambda v, n: ni_sampuli(v, nambakamili) na v % n == 0),
}

# ==============================================================================
#  Template global functions
# ==============================================================================

fafanua _tojson(x):
    rudisha _SafeString(cjson.dumps(x))

_GLOBALS = {
    'range':     pengo,
    'len':       urefu,
    'str':       maneno,
    'int':       nambakamili,
    'float':     nambadesimali,
    'bool':      ukweli,
    'list':      orodha,
    'dict':      kamusi,
    'max':       kiwango_juu,
    'min':       kiwango_chini,
    'abs':       thamani_kamili,
    'round':     viringisha,
    'enumerate': enumerate,
    'tojson':    _tojson,
    'escape':    escape_html,
    'Markup':    Markup,
    'True':      Kweli,
    'False':     Uongo,
    'None':      Tupu,
}

# ==============================================================================
#  Expression Evaluator
# ==============================================================================

_active_env = Tupu


fafanua _current_filters():
    rudisha _active_env.filters ikiwa _active_env ni sio Tupu ingine _FILTERS


fafanua _current_globals():
    rudisha _active_env.globals ikiwa _active_env ni sio Tupu ingine _GLOBALS


fafanua _current_tests():
    rudisha _active_env.tests ikiwa _active_env ni sio Tupu ingine _TESTS


ainisha _EvalError(Isipokuwa):
    pita


fafanua _rfind(s, sub):
    """Find the last index of sub in s (mimics rfind)."""
    i = urefu(s) - urefu(sub)
    wakati i >= 0:
        ikiwa s[i:i+urefu(sub)] == sub:
            rudisha i
        i = i - 1
    rudisha -1


fafanua _eval_expr(expr_str, ctx):
    """
    Evaluate a template expression string against context dict ctx.
    Supports: variable lookup, attribute/index access, filter pipes,
    string/int/float/bool literals, comparison operators, boolean ops,
    function calls (for global functions), and the 'is' test operator.

    Returns the Python value.
    """
    expr_str = expr_str.strip()
    ikiwa sio expr_str:
        rudisha ""

    pipe_parts = _split_pipes(expr_str)
    ikiwa urefu(pipe_parts) > 1:
        value = _eval_single(pipe_parts[0].strip(), ctx)
        kwa filter_call katika pipe_parts[1:]:
            value = _apply_filter(value, filter_call.strip(), ctx)
        rudisha value

    rudisha _eval_single(expr_str, ctx)


fafanua _split_pipes(expr):
    """Split expression on | that are not inside () [] '' \"\"."""
    parts  = []
    depth  = 0
    in_sq  = Uongo   # single-quote string
    in_dq  = Uongo   # double-quote string
    cur    = ""

    kwa ch katika expr:
        ikiwa ch == "'" na sio in_dq:
            in_sq = sio in_sq
        ikiwaingine ch == '"' na sio in_sq:
            in_dq = sio in_dq
        ikiwaingine sio in_sq na sio in_dq:
            ikiwa ch katika '([':
                depth = depth + 1
            ikiwaingine ch katika ')]':
                depth = depth - 1
            ikiwaingine ch == '|' na depth == 0:
                parts.append(cur)
                cur = ""
                endelea
        cur = cur + ch

    parts.append(cur)
    rudisha parts


fafanua _apply_filter(value, filter_expr, ctx):
    """Apply a single filter expression (possibly with args) to value."""
    filter_expr = filter_expr.strip()

    ikiwa '(' katika filter_expr:
        idx = filter_expr.find('(')
        fname = filter_expr[:idx].strip()
        args_str = filter_expr[idx + 1:].rstrip(')')
        args = _parse_filter_args(args_str, ctx)
    ingine:
        fname = filter_expr
        args  = []

    fn = _current_filters().get(fname)
    ikiwa fn ni Tupu:
        ibua _EvalError(umbiza_maneno("Unknown filter: '{fname}'"))
    rudisha fn(value, *args)


fafanua _parse_filter_args(args_str, ctx):
    """Parse comma-separated filter arguments."""
    args_str = args_str.strip()
    ikiwa sio args_str:
        rudisha []
    parts = []
    current = ""
    depth = 0
    in_sq = Uongo
    in_dq = Uongo
    kwa ch katika args_str:
        ikiwa ch == "'" na sio in_dq:
            in_sq = sio in_sq
        ikiwaingine ch == '"' na sio in_sq:
            in_dq = sio in_dq
        ikiwaingine sio in_sq na sio in_dq:
            ikiwa ch katika '([':
                depth = depth + 1
            ikiwaingine ch katika ')]':
                depth = depth - 1
            ikiwaingine ch == ',' na depth == 0:
                parts.append(_eval_single(current.strip(), ctx))
                current = ""
                endelea
        current = current + ch
    ikiwa current.strip():
        parts.append(_eval_single(current.strip(), ctx))
    rudisha parts


fafanua _eval_single(expr, ctx):
    """Evaluate a single expression (no pipes)."""
    expr = expr.strip()

    ikiwa sio expr:
        rudisha ""

    ikiwa expr == 'True':  rudisha Kweli
    ikiwa expr == 'False': rudisha Uongo
    ikiwa expr == 'None':  rudisha Tupu

    ikiwa (expr.startswith('"') na expr.endswith('"')) au (expr.startswith("'") na expr.endswith("'")):
        rudisha expr[1:-1]

    jaribu:
        rudisha nambakamili(expr)
    isipokuwa (KosaLaThamani, KosaLaAina):
        pita

    jaribu:
        rudisha nambadesimali(expr)
    isipokuwa (KosaLaThamani, KosaLaAina):
        pita

    ikiwa expr.startswith('not '):
        rudisha sio _eval_single(expr[4:].strip(), ctx)

    is_match = pcre2.match(r'^(.+?)\s+is\s+(not\s+)?(\w+)(?:\((.+)\))?$', expr)
    ikiwa is_match:
        lhs      = _eval_single(is_match.group(1), ctx)
        negated  = is_match.group(2) ni sio Tupu
        testname = is_match.group(3)
        test_arg_str = is_match.group(4)
        is_match.free()
        test_fn = _current_tests().get(testname)
        ikiwa test_fn ni Tupu:
            ibua _EvalError(umbiza_maneno("Unknown test: '{testname}'"))
        ikiwa test_arg_str:
            test_arg = _eval_single(test_arg_str, ctx)
            result   = test_fn(lhs, test_arg)
        ingine:
            result = test_fn(lhs)
        rudisha sio result ikiwa negated ingine result

    in_match = pcre2.match(r'^(.+?)\s+(?:not\s+)?in\s+(.+)$', expr)
    ikiwa in_match:
        lhs = _eval_single(in_match.group(1), ctx)
        rhs = _eval_single(in_match.group(2), ctx)
        negated_in = ' not in ' katika expr
        in_match.free()
        ikiwa ni_sampuli(rhs, (orodha, maneno, kamusi)):
            result = lhs katika rhs
        ingine:
            result = Uongo
        rudisha sio result ikiwa negated_in ingine result

    kwa op katika [' and ', ' or ', ' == ', ' != ', ' >= ', ' <= ', ' > ', ' < ']:
        idx = _find_op(expr, op)
        ikiwa idx != -1:
            lhs = _eval_single(expr[:idx].strip(), ctx)
            rhs = _eval_single(expr[idx + urefu(op):].strip(), ctx)
            ikiwa op == ' and ':  rudisha lhs na rhs
            ikiwa op == ' or ':   rudisha lhs au rhs
            ikiwa op == ' == ':   rudisha lhs == rhs
            ikiwa op == ' != ':   rudisha lhs != rhs
            ikiwa op == ' >= ':   rudisha lhs >= rhs
            ikiwa op == ' <= ':   rudisha lhs <= rhs
            ikiwa op == ' > ':    rudisha lhs > rhs
            ikiwa op == ' < ':    rudisha lhs < rhs

    kwa op katika [' + ', ' - ', ' * ', ' / ', ' // ', ' % ']:
        idx = _find_op(expr, op)
        ikiwa idx != -1:
            lhs = _eval_single(expr[:idx].strip(), ctx)
            rhs = _eval_single(expr[idx + urefu(op):].strip(), ctx)
            ikiwa op == ' + ':  rudisha lhs + rhs
            ikiwa op == ' - ':  rudisha lhs - rhs
            ikiwa op == ' * ':  rudisha lhs * rhs
            ikiwa op == ' / ':  rudisha lhs / rhs
            ikiwa op == ' // ': rudisha lhs // rhs
            ikiwa op == ' % ':  rudisha lhs % rhs

    tern = pcre2.match(r'^(.+?)\s+if\s+(.+?)\s+else\s+(.+)$', expr)
    ikiwa tern:
        true_val  = _eval_single(tern.group(1), ctx)
        cond      = _eval_single(tern.group(2), ctx)
        false_val = _eval_single(tern.group(3), ctx)
        tern.free()
        rudisha true_val ikiwa cond ingine false_val

    ikiwa expr.startswith('[') na expr.endswith(']'):
        inner = expr[1:-1].strip()
        ikiwa sio inner:
            rudisha []
        items = _split_top_level(inner, ',')
        rudisha [_eval_single(item.strip(), ctx) kwa item katika items]

    ikiwa expr.startswith('{') na expr.endswith('}'):
        inner = expr[1:-1].strip()
        ikiwa sio inner:
            rudisha {}
        result = {}
        pairs = _split_top_level(inner, ',')
        kwa pair katika pairs:
            colon = pair.find(':')
            ikiwa colon != -1:
                k = _eval_single(pair[:colon].strip(), ctx)
                v = _eval_single(pair[colon + 1:].strip(), ctx)
                result[k] = v
        rudisha result

    func_match = pcre2.match(r'^([a-zA-Z_]\w*)\((.*)?\)$', expr)
    ikiwa func_match:
        fname   = func_match.group(1)
        args_s  = func_match.group(2) au ""
        func_match.free()
        fn = _current_globals().get(fname) au ctx.get(fname)
        ikiwa fn na inayoitika(fn):
            args = _parse_filter_args(args_s, ctx) ikiwa args_s.strip() ingine []
            rudisha fn(*args)

    method_match = pcre2.match(r'^(.+)\.([a-zA-Z_]\w*)\((.*)?\)$', expr)
    ikiwa method_match:
        obj = _eval_single(method_match.group(1).strip(), ctx)
        mname = method_match.group(2)
        args_s = method_match.group(3) au ""
        method_match.free()
        fn = pata_sifa(obj, mname, Tupu)
        ikiwa fn ni sio Tupu na inayoitika(fn):
            args = _parse_filter_args(args_s, ctx) ikiwa args_s.strip() ingine []
            rudisha fn(*args)

    ikiwa '[' katika expr na expr.endswith(']'):
        bracket = _rfind(expr, '[')
        obj_part = expr[:bracket]
        key_part = expr[bracket + 1:-1]
        obj = _eval_single(obj_part, ctx)
        key = _eval_single(key_part, ctx)
        jaribu:
            rudisha obj[key]
        isipokuwa (KosaLaUfunguo, KosaLaKiashiria, KosaLaAina):
            rudisha Tupu

    ikiwa '.' katika expr:
        parts = expr.gawa('.')
        obj   = _lookup(parts[0], ctx)
        kwa attr katika parts[1:]:
            ikiwa obj ni Tupu:
                rudisha Tupu
            ikiwa ni_sampuli(obj, kamusi):
                obj = obj.get(attr)
            ingine:
                jaribu:
                    obj = pata_sifa(obj, attr, Tupu)
                isipokuwa Isipokuwa:
                    obj = Tupu
        rudisha obj

    rudisha _lookup(expr, ctx)


fafanua _find_op(expr, op):
    """Find op in expr, ignoring occurrences inside strings or parens."""
    depth  = 0
    in_sq  = Uongo
    in_dq  = Uongo
    i      = 0
    op_len = urefu(op)

    wakati i < urefu(expr):
        ch = expr[i]
        ikiwa ch == "'" na sio in_dq: in_sq = sio in_sq
        ikiwaingine ch == '"' na sio in_sq: in_dq = sio in_dq
        ikiwaingine sio in_sq na sio in_dq:
            ikiwa ch katika '([': depth = depth + 1
            ikiwaingine ch katika ')]': depth = depth - 1
            ikiwaingine depth == 0 na expr[i:i + op_len] == op:
                rudisha i
        i = i + 1
    rudisha -1


fafanua _split_top_level(s, delim):
    """Split s by delim at the top level (not inside brackets/strings)."""
    parts  = []
    depth  = 0
    in_sq  = Uongo
    in_dq  = Uongo
    cur    = ""
    kwa ch katika s:
        ikiwa ch == "'" na sio in_dq: in_sq = sio in_sq
        ikiwaingine ch == '"' na sio in_sq: in_dq = sio in_dq
        ikiwaingine sio in_sq na sio in_dq:
            ikiwa ch katika '([{': depth = depth + 1
            ikiwaingine ch katika ')]}': depth = depth - 1
            ikiwaingine ch == delim na depth == 0:
                parts.append(cur)
                cur = ""
                endelea
        cur = cur + ch
    parts.append(cur)
    rudisha parts


fafanua _lookup(name, ctx):
    """Look up name in ctx, then in _GLOBALS."""
    ikiwa name katika ctx:
        rudisha ctx[name]
    globals_map = _current_globals()
    ikiwa name katika globals_map:
        rudisha globals_map[name]
    rudisha Tupu

# ==============================================================================
#  Tokenizer
# ==============================================================================

_TOK_TEXT     = 'text'
_TOK_EXPR     = 'expr'       # {{ ... }}
_TOK_BLOCK    = 'block'      # {% ... %}
_TOK_COMMENT  = 'comment'    # {# ... #}

_TOKEN_RE  = pcre2.compile(r'\{%[-]?\s*(.*?)\s*[-]?%\}|\{\{(.*?)\}\}|\{#(.*?)#\}', pcre2.DOTALL)
_BLOCK_RE  = pcre2.compile(r'^(\w+)(.*)?$')


fafanua _tokenize(source):
    """
    Return a list of (type, content, line_offset) tuples for all tokens in source.
    Text between tags is yielded as _TOK_TEXT.
    """
    tokens = []
    pos   = 0
    source_bytes = source.encode('utf-8')
    kwa m katika _TOKEN_RE.finditer(source):
        start, end = m.span()
        ikiwa start > pos:
            tokens.append((_TOK_TEXT, source_bytes[pos:start].decode('utf-8')))
        m.free()

        raw_bytes = source_bytes[start:end]
        raw = raw_bytes.decode('utf-8')
        ikiwa raw.startswith('{%'):
            inner = raw[2:-2].strip().lstrip('-').rstrip('-').strip()
            tokens.append((_TOK_BLOCK, inner))
        ikiwaingine raw.startswith('{{'):
            inner = raw[2:-2].strip()
            tokens.append((_TOK_EXPR, inner))
        ikiwaingine raw.startswith('{#'):
            inner = raw[2:-2].strip()
            tokens.append((_TOK_COMMENT, inner))
        pos = end

    ikiwa pos < urefu(source_bytes):
        tokens.append((_TOK_TEXT, source_bytes[pos:].decode('utf-8')))
    rudisha tokens

# ==============================================================================
#  AST Nodes
# ==============================================================================

ainisha _TextNode:
    fafanua __anza__(nafsi, text):  nafsi.text = text

ainisha _ExprNode:
    fafanua __anza__(nafsi, expr):  nafsi.expr = expr

ainisha _CommentNode:
    pita

ainisha _IfNode:
    fafanua __anza__(nafsi, branches, else_body):
        nafsi.branches  = branches
        nafsi.else_body = else_body   # list of nodes or None

ainisha _ForNode:
    fafanua __anza__(nafsi, var, iter_expr, body, else_body):
        nafsi.var       = var         # "item" or "key, value"
        nafsi.iter_expr = iter_expr
        nafsi.body      = body        # list of nodes
        nafsi.else_body = else_body   # list of nodes or None

ainisha _SetNode:
    fafanua __anza__(nafsi, name, expr):
        nafsi.name = name
        nafsi.expr = expr

ainisha _BlockNode:
    fafanua __anza__(nafsi, name, body):
        nafsi.name = name
        nafsi.body = body   # list of nodes

ainisha _ExtendsNode:
    fafanua __anza__(nafsi, parent):
        nafsi.parent = parent   # template name string

ainisha _IncludeNode:
    fafanua __anza__(nafsi, name):
        nafsi.name = name

ainisha _RawNode:
    fafanua __anza__(nafsi, text):
        nafsi.text = text

# ==============================================================================
#  Parser
# ==============================================================================

ainisha TemplateError(Isipokuwa):
    """Raised for syntax and runtime errors in templates."""
    pita


ainisha _Parser:
    fafanua __anza__(nafsi, tokens):
        nafsi._tokens = tokens
        nafsi._pos    = 0

    fafanua _peek(nafsi):
        ikiwa nafsi._pos < urefu(nafsi._tokens):
            rudisha nafsi._tokens[nafsi._pos]
        rudisha Tupu

    fafanua _consume(nafsi):
        tok = nafsi._tokens[nafsi._pos]
        nafsi._pos = nafsi._pos + 1
        rudisha tok

    fafanua parse_body(nafsi, stop_tags=Tupu):
        """
        Parse tokens into a list of nodes, stopping when a block whose
        tag word is in stop_tags is encountered.
        Returns (nodes, tag_that_stopped) or (nodes, None) at end of input.
        """
        nodes    = []
        stop_tags = stop_tags au []

        wakati nafsi._pos < urefu(nafsi._tokens):
            tok = nafsi._peek()
            ikiwa tok ni Tupu:
                vunja

            typ, content = tok[0], tok[1]

            ikiwa typ == _TOK_TEXT:
                nafsi._consume()
                nodes.append(_TextNode(content))

            ikiwaingine typ == _TOK_COMMENT:
                nafsi._consume()
                nodes.append(_CommentNode())

            ikiwaingine typ == _TOK_EXPR:
                nafsi._consume()
                nodes.append(_ExprNode(content))

            ikiwaingine typ == _TOK_BLOCK:
                nafsi._consume()
                tag_word = content.gawa()[0] ikiwa content.gawa() ingine ""

                ikiwa stop_tags na tag_word katika stop_tags:
                    rudisha (nodes, tag_word, content)

                ikiwa tag_word == 'if':
                    nodes.append(nafsi._parse_if(content))
                ikiwaingine tag_word == 'for':
                    nodes.append(nafsi._parse_for(content))
                ikiwaingine tag_word == 'set':
                    nodes.append(nafsi._parse_set(content))
                ikiwaingine tag_word == 'block':
                    nodes.append(nafsi._parse_block(content))
                ikiwaingine tag_word == 'extends':
                    nodes.append(nafsi._parse_extends(content))
                ikiwaingine tag_word == 'include':
                    nodes.append(nafsi._parse_include(content))
                ikiwaingine tag_word == 'raw':
                    nodes.append(nafsi._parse_raw())
                ingine:
                    pita

        rudisha (nodes, Tupu, "")

    fafanua _parse_if(nafsi, content):
        condition = content[2:].strip()
        branches  = [(condition, Tupu)]
        final_else = Tupu

        wakati Kweli:
            body, stopper, stop_content = nafsi.parse_body(['elif', 'else', 'endif'])

            ikiwa branches[-1][1] ni Tupu:
                branches[-1] = (branches[-1][0], body)

            ikiwa stopper == 'endif' au stopper ni Tupu:
                vunja
            ikiwaingine stopper == 'else':
                else_body, _, _ = nafsi.parse_body(['endif'])
                final_else = else_body
                vunja
            ikiwaingine stopper == 'elif':
                elif_cond = stop_content[4:].strip()
                branches.append((elif_cond, Tupu))

        rudisha _IfNode(branches, final_else)

    fafanua _parse_for(nafsi, content):
        m = pcre2.match(r'^for\s+(.+?)\s+in\s+(.+)$', content)
        ikiwa sio m:
            ibua KosaLaKiolezo(umbiza_maneno("Invalid for tag: '{content}'"))
        var_part  = m.group(1).strip()
        iter_expr = m.group(2).strip()
        m.free()

        body, stopper, _ = nafsi.parse_body(['else', 'endfor'])
        else_body = Tupu
        ikiwa stopper == 'else':
            else_body, _, _ = nafsi.parse_body(['endfor'])

        rudisha _ForNode(var_part, iter_expr, body, else_body)

    fafanua _parse_set(nafsi, content):
        m = pcre2.match(r'^set\s+([a-zA-Z_]\w*)\s*=\s*(.+)$', content)
        ikiwa sio m:
            ibua KosaLaKiolezo(umbiza_maneno("Invalid set tag: '{content}'"))
        name = m.group(1)
        expr = m.group(2).strip()
        m.free()
        rudisha _SetNode(name, expr)

    fafanua _parse_block(nafsi, content):
        m = pcre2.match(r'^block\s+(\w+)', content)
        ikiwa sio m:
            ibua KosaLaKiolezo(umbiza_maneno("Invalid block tag: '{content}'"))
        name = m.group(1)
        m.free()
        body, _, _ = nafsi.parse_body(['endblock'])
        rudisha _BlockNode(name, body)

    fafanua _parse_extends(nafsi, content):
        m = pcre2.match(r'''extends\s+['"](.+?)['"]''', content)
        ikiwa sio m:
            ibua KosaLaKiolezo(umbiza_maneno("Invalid extends tag: '{content}'"))
        parent = m.group(1)
        m.free()
        rudisha _ExtendsNode(parent)

    fafanua _parse_include(nafsi, content):
        m = pcre2.match(r'''include\s+['"](.+?)['"]''', content)
        ikiwa sio m:
            ibua KosaLaKiolezo(umbiza_maneno("Invalid include tag: '{content}'"))
        name = m.group(1)
        m.free()
        rudisha _IncludeNode(name)

    fafanua _parse_raw(nafsi):
        text = ""
        wakati nafsi._pos < urefu(nafsi._tokens):
            tok = nafsi._consume()
            typ, content = tok[0], tok[1]
            ikiwa typ == _TOK_BLOCK na content.strip() == 'endraw':
                vunja
            ikiwa typ == _TOK_TEXT:
                text = text + content
            ikiwaingine typ == _TOK_EXPR:
                text = text + '{{ ' + content + ' }}'
            ikiwaingine typ == _TOK_BLOCK:
                text = text + '{% ' + content + ' %}'
            ikiwaingine typ == _TOK_COMMENT:
                text = text + '{# ' + content + ' #}'
        rudisha _RawNode(text)


fafanua _parse(source):
    tokens = _tokenize(source)
    parser = _Parser(tokens)
    nodes, _, _ = parser.parse_body()
    rudisha nodes

# ==============================================================================
#  Renderer
# ==============================================================================

ainisha _Renderer:
    fafanua __anza__(nafsi, env, auto_escape=Kweli):
        nafsi._env        = env
        nafsi._auto_escape = auto_escape

    fafanua render_nodes(nafsi, nodes, ctx):
        parts = []
        kwa node katika nodes:
            parts.append(nafsi._render_node(node, ctx))
        rudisha "".join(parts)

    fafanua _render_node(nafsi, node, ctx):
        ikiwa ni_sampuli(node, _TextNode):
            rudisha node.text

        ikiwa ni_sampuli(node, _CommentNode):
            rudisha ""

        ikiwa ni_sampuli(node, _RawNode):
            rudisha node.text

        ikiwa ni_sampuli(node, _ExprNode):
            jaribu:
                value = _eval_expr(node.expr, ctx)
            isipokuwa Isipokuwa kama e:
                ikiwa nafsi._env._undefined_errors:
                    ibua KosaLaKiolezo(umbiza_maneno("Error evaluating '{{{{ {node.expr} }}}}': {e}"))
                value = ""
            rudisha nafsi._output(value)

        ikiwa ni_sampuli(node, _IfNode):
            rudisha nafsi._render_if(node, ctx)

        ikiwa ni_sampuli(node, _ForNode):
            rudisha nafsi._render_for(node, ctx)

        ikiwa ni_sampuli(node, _SetNode):
            jaribu:
                ctx[node.name] = _eval_expr(node.expr, ctx)
            isipokuwa Isipokuwa:
                ctx[node.name] = Tupu
            rudisha ""

        ikiwa ni_sampuli(node, _BlockNode):
            override = ctx.get('__blocks__', {}).get(node.name)
            body     = override ikiwa override ni sio Tupu ingine node.body
            rudisha nafsi.render_nodes(body, ctx)

        ikiwa ni_sampuli(node, _IncludeNode):
            rudisha nafsi._render_include(node, ctx)

        ikiwa ni_sampuli(node, _ExtendsNode):
            rudisha ""

        rudisha ""

    fafanua _output(nafsi, value):
        ikiwa ni_sampuli(value, _SafeString):
            rudisha value._s
        s = _to_str(value)
        ikiwa nafsi._auto_escape:
            rudisha escape_html(s)
        rudisha s

    fafanua _render_if(nafsi, node, ctx):
        kwa cond, body katika node.branches:
            jaribu:
                result = _eval_expr(cond, ctx)
            isipokuwa Isipokuwa:
                result = Uongo
            ikiwa result:
                rudisha nafsi.render_nodes(body, ctx)
        ikiwa node.else_body ni sio Tupu:
            rudisha nafsi.render_nodes(node.else_body, ctx)
        rudisha ""

    fafanua _render_for(nafsi, node, ctx):
        jaribu:
            iterable = _eval_expr(node.iter_expr, ctx)
        isipokuwa Isipokuwa:
            iterable = []

        ikiwa iterable ni Tupu:
            iterable = []

        items = orodha(iterable.items()) ikiwa ni_sampuli(iterable, kamusi) ingine orodha(iterable)

        ikiwa sio items:
            ikiwa node.else_body ni sio Tupu:
                rudisha nafsi.render_nodes(node.else_body, ctx)
            rudisha ""

        parts   = []
        n_items = urefu(items)
        var_part = node.var

        is_tuple = ',' katika var_part
        ikiwa is_tuple:
            vnames = [v.strip() kwa v katika var_part.gawa(',')]
        ingine:
            vnames = [var_part]

        kwa i katika pengo(n_items):
            item = items[i]
            loop_ctx = kamusi(ctx)

            loop_ctx['loop'] = {
                'index':   i + 1,
                'index0':  i,
                'revindex':  n_items - i,
                'revindex0': n_items - i - 1,
                'first':   i == 0,
                'last':    i == n_items - 1,
                'length':  n_items,
                'depth':   (((ctx.get('loop', {}).get('depth', 0)) + 1) ikiwa (ni_sampuli(ctx.get('loop'), kamusi)) ingine 1),
            }

            ikiwa is_tuple na ni_sampuli(item, (orodha, safu)) na urefu(item) >= urefu(vnames):
                kwa j katika pengo(urefu(vnames)):
                    loop_ctx[vnames[j]] = item[j]
            ikiwaingine is_tuple na urefu(vnames) == 2:
                loop_ctx[vnames[0]] = item[0] ikiwa ni_sampuli(item, (orodha, safu)) ingine item
                loop_ctx[vnames[1]] = item[1] ikiwa ni_sampuli(item, (orodha, safu)) ingine Tupu
            ingine:
                loop_ctx[var_part] = item

            parts.append(nafsi.render_nodes(node.body, loop_ctx))

        rudisha "".join(parts)

    fafanua _render_include(nafsi, node, ctx):
        ikiwa nafsi._env ni Tupu:
            rudisha ""
        jaribu:
            tpl = nafsi._env.get_template(node.name)
            rudisha tpl.render(ctx)
        isipokuwa Isipokuwa kama e:
            ikiwa nafsi._env._undefined_errors:
                ibua KosaLaKiolezo(umbiza_maneno("Include error '{node.name}': {e}"))
            rudisha ""

# ==============================================================================
#  Template
# ==============================================================================

ainisha Template:
    """
    A compiled template.  Create via Environment.from_string() or
    Environment.get_template(); don't instantiate directly.
    """

    fafanua __anza__(nafsi, source, env, name="<string>"):
        nafsi._source = source
        nafsi._env    = env
        nafsi._name   = name
        nafsi._nodes  = _parse(source)

    fafanua render(nafsi, context=Tupu, **kwargs):
        """
        Render the template and return the result as a str.

        render({'key': 'value'})
        render(key='value')
        """
        ctx = {}
        ctx.update(_GLOBALS)
        ikiwa context:
            ctx.update(context)
        ctx.update(kwargs)

        extends_node = Tupu
        kwa node katika nafsi._nodes:
            ikiwa ni_sampuli(node, _ExtendsNode):
                extends_node = node
                vunja

        ikiwa extends_node:
            rudisha nafsi._render_with_inheritance(extends_node, ctx)

        renderer = _Renderer(nafsi._env, nafsi._env._auto_escape)
        kote _active_env
        previous_env = _active_env
        _active_env = nafsi._env
        jaribu:
            rudisha renderer.render_nodes(nafsi._nodes, ctx)
        mwishowe:
            _active_env = previous_env

    fafanua _render_with_inheritance(nafsi, extends_node, ctx):
        """Render this template as a child of extends_node.parent."""
        blocks = {}
        kwa node katika nafsi._nodes:
            ikiwa ni_sampuli(node, _BlockNode):
                blocks[node.name] = node.body

        parent_tpl = nafsi._env.get_template(extends_node.parent)

        parent_ctx = kamusi(ctx)
        parent_ctx['__blocks__'] = blocks

        renderer = _Renderer(nafsi._env, nafsi._env._auto_escape)
        kote _active_env
        previous_env = _active_env
        _active_env = nafsi._env
        jaribu:
            rudisha renderer.render_nodes(parent_tpl._nodes, parent_ctx)
        mwishowe:
            _active_env = previous_env

    fafanua stream(nafsi, context=Tupu, **kwargs):
        """Return chunks of the rendered output as a list."""
        ctx = {}
        ctx.update(_GLOBALS)
        ikiwa context:
            ctx.update(context)
        ctx.update(kwargs)
        renderer = _Renderer(nafsi._env, nafsi._env._auto_escape)
        results = []
        kote _active_env
        previous_env = _active_env
        _active_env = nafsi._env
        jaribu:
            kwa node katika nafsi._nodes:
                results.append(renderer._render_node(node, ctx))
            rudisha results
        mwishowe:
            _active_env = previous_env

    fafanua __uwakilishi__(nafsi):
        rudisha umbiza_maneno("<Template '{nafsi._name}'>")

# ==============================================================================
#  Environment
# ==============================================================================

ainisha Environment:
    """
    The central configuration object.

    env = Environment(
        loader=FileSystemLoader('./templates'),
        auto_escape=True,
        undefined_errors=False,
    )
    tpl = env.get_template('index.html')
    html = tpl.render(title='Hello', items=[1, 2, 3])

    Custom filters:
        env.filters['md5'] = lambda v: some_hash(v)

    Custom globals:
        env.globals['site_name'] = 'My App'
    """

    fafanua __anza__(nafsi, loader=Tupu, auto_escape=Kweli, undefined_errors=Uongo, trim_blocks=Uongo, lstrip_blocks=Uongo):
        nafsi._loader           = loader
        nafsi._auto_escape      = auto_escape
        nafsi._undefined_errors = undefined_errors
        nafsi._trim_blocks      = trim_blocks
        nafsi._lstrip_blocks    = lstrip_blocks
        nafsi._cache            = {}

        nafsi.filters = kamusi(_FILTERS)
        nafsi.globals = kamusi(_GLOBALS)
        nafsi.tests   = kamusi(_TESTS)

    fafanua add_filter(nafsi, name, fn):
        """Register a custom filter function."""
        nafsi.filters[name] = fn

    fafanua add_global(nafsi, name, value):
        """Register a template global variable or function."""
        nafsi.globals[name] = value

    fafanua add_test(nafsi, name, fn):
        """Register a custom test function."""
        nafsi.tests[name] = fn

    fafanua get_template(nafsi, name):
        """Load and return a Template by name, using the configured loader."""
        ikiwa name katika nafsi._cache:
            rudisha nafsi._cache[name]
        ikiwa nafsi._loader ni Tupu:
            ibua KosaLaKiolezo(umbiza_maneno("No loader configured (tried to load '{name}')"))
        source = nafsi._loader.get_source(name)
        ikiwa nafsi._trim_blocks:
            source = _apply_trim_blocks(source)
        ikiwa nafsi._lstrip_blocks:
            source = _apply_lstrip_blocks(source)
        tpl = Template(source, nafsi, name)
        nafsi._cache[name] = tpl
        rudisha tpl

    fafanua from_string(nafsi, source, name="<string>"):
        """Create a Template directly from a source string."""
        rudisha Template(source, nafsi, name)

    fafanua invalidate_cache(nafsi, name=Tupu):
        """
        Clear the template cache.
        If name is given, only that template is evicted.
        """
        ikiwa name:
            ikiwa name katika nafsi._cache:
                futa nafsi._cache[name]
        ingine:
            nafsi._cache = {}


fafanua _apply_trim_blocks(source):
    """Remove the first newline after each block tag."""
    rudisha pcre2.sub(r'(%\})\n', r'\1', source)


fafanua _apply_lstrip_blocks(source):
    """Strip leading whitespace from lines that start a block tag."""
    rudisha pcre2.sub(r'(?m)^[ \t]+(\{%)', r'\1', source)

# ==============================================================================
#  Loaders
# ==============================================================================

ainisha BaseLoader:
    """Abstract base class for template loaders."""

    fafanua get_source(nafsi, name):
        ibua KosaLaKutotekelezwa


ainisha FileSystemLoader(BaseLoader):
    """
    Load templates from a directory (or list of directories).

    FileSystemLoader('./templates')
    FileSystemLoader(['./templates', './fallback'])
    """

    fafanua __anza__(nafsi, search_path, encoding='utf-8'):
        ikiwa ni_sampuli(search_path, maneno):
            nafsi._paths   = [search_path]
        ingine:
            nafsi._paths   = orodha(search_path)
        nafsi._encoding = encoding

    fafanua get_source(nafsi, name):
        kwa base katika nafsi._paths:
            full = os.path.join(base, name)
            ikiwa os.path.isfile(full):
                rudisha os.read_text(full)
        ibua KosaLaKiolezo(umbiza_maneno("Template not found: '{name}'"))

    fafanua list_templates(nafsi):
        """Return a sorted list of all template names in the search paths."""
        names = []
        kwa base katika nafsi._paths:
            kwa dirpath, _, filenames katika os.walk(base):
                kwa fname katika filenames:
                    full = os.path.join(dirpath, fname)
                    rel  = full[urefu(base):].lstrip('/\\')
                    names.append(rel)
        rudisha sorted(names)


ainisha DictLoader(BaseLoader):
    """
    Load templates from a Python dict (useful for testing).

    DictLoader({'base.html': '...', 'child.html': '{% extends "base.html" %}'})
    """

    fafanua __anza__(nafsi, mapping):
        nafsi._mapping = mapping

    fafanua get_source(nafsi, name):
        ikiwa name sio katika nafsi._mapping:
            ibua KosaLaKiolezo(umbiza_maneno("Template not found: '{name}'"))
        rudisha nafsi._mapping[name]


ainisha PrefixLoader(BaseLoader):
    """
    Dispatch to different loaders based on a prefix.

    PrefixLoader({
        'admin': FileSystemLoader('./admin_templates'),
        'user':  FileSystemLoader('./user_templates'),
    })
    # Loads 'admin/dashboard.html' from './admin_templates/dashboard.html'
    """

    fafanua __anza__(nafsi, mapping, delimiter='/'):
        nafsi._mapping   = mapping
        nafsi._delimiter = delimiter

    fafanua get_source(nafsi, name):
        idx = name.find(nafsi._delimiter)
        ikiwa idx == -1:
            ibua KosaLaKiolezo(umbiza_maneno("Template name '{name}' has no prefix"))
        prefix = name[:idx]
        rest   = name[idx + 1:]
        loader = nafsi._mapping.get(prefix)
        ikiwa loader ni Tupu:
            ibua KosaLaKiolezo(umbiza_maneno("No loader for prefix '{prefix}'"))
        rudisha loader.get_source(rest)


ainisha ChoiceLoader(BaseLoader):
    """
    Try multiple loaders in order, returning the first match.

    ChoiceLoader([FileSystemLoader('./a'), FileSystemLoader('./b')])
    """

    fafanua __anza__(nafsi, loaders):
        nafsi._loaders = loaders

    fafanua get_source(nafsi, name):
        kwa loader katika nafsi._loaders:
            jaribu:
                rudisha loader.get_source(name)
            isipokuwa KosaLaKiolezo:
                pita
        ibua KosaLaKiolezo(umbiza_maneno("Template not found in any loader: '{name}'"))

# ==============================================================================
#  Module-level convenience API
# ==============================================================================

_default_env = Environment(auto_escape=Kweli)


fafanua render_string(source, context=Tupu, **kwargs):
    """
    Render a template source string with the given context.

    render_string('Hello {{ name }}!', name='World')
    → 'Hello World!'
    """
    tpl = _default_env.from_string(source)
    rudisha tpl.render(context, **kwargs)


fafanua render_file(path_str, context=Tupu, **kwargs):
    """
    Read a template from disk and render it.
    Uses a throw-away FileSystemLoader; prefer Environment for production.
    """
    source = os.read_text(path_str)
    env    = Environment(auto_escape=Kweli)
    tpl    = env.from_string(source, name=path_str)
    rudisha tpl.render(context, **kwargs)