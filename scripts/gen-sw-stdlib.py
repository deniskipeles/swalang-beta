#!/usr/bin/env python3
"""Generate the Swahili standard library (maktaba_sanifu) from stdlib/.

The English tree is the source of truth for structure. Only tokens that the
Swahili runtime treats differently are rewritten: keywords, builtins, the
implicit ``self`` parameter, and magic method names. Module names, public API
identifiers and protocol strings stay unchanged so code written for one tree
keeps working with the other.

The Swahili loader resolves ``.sw`` files and ``__anza__.sw`` packages, so
the generated tree uses those names instead of ``.py`` and ``__init__.py``.

Run from the repository root:

    python3 scripts/gen-sw-stdlib.py
"""

from __future__ import annotations

import io
import re
import shutil
import sys
import tokenize
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "stdlib"
DST = ROOT / "maktaba_sanifu"

KEYWORDS = {
    "False": "Uongo",
    "None": "Tupu",
    "True": "Kweli",
    "and": "na",
    "as": "kama",
    "assert": "hakikisha",
    "async": "sambamba",
    "await": "subiri",
    "break": "vunja",
    "class": "ainisha",
    "continue": "endelea",
    "def": "fafanua",
    "del": "futa",
    "elif": "ikiwaingine",
    "else": "ingine",
    "except": "isipokuwa",
    "finally": "mwishowe",
    "for": "kwa",
    "from": "kutoka",
    "global": "kote",
    "if": "ikiwa",
    "import": "leta",
    "in": "katika",
    "is": "ni",
    "lambda": "lambda",
    "nonlocal": "siomitaa",
    "not": "sio",
    "or": "au",
    "pass": "pita",
    "raise": "ibua",
    "return": "rudisha",
    "try": "jaribu",
    "while": "wakati",
    "with": "pamoja",
    "yield": "zalisha",
    "self": "nafsi",
}

BUILTINS = {
    "print": "andika",
    "format_str": "umbiza_maneno",
    "open": "fungua",
    "input": "ingiza",
    "len": "urefu",
    "int": "nambakamili",
    "float": "nambadesimali",
    "str": "maneno",
    "bool": "ukweli",
    "list": "orodha",
    "dict": "kamusi",
    "tuple": "safu",
    "set": "seti",
    "range": "pengo",
    "abs": "thamani_kamili",
    "round": "viringisha",
    "pow": "kipeo",
    "divmod": "mgao_baki",
    "sum": "jumla",
    "min": "kiwango_chini",
    "max": "kiwango_juu",
    "isinstance": "ni_sampuli",
    "issubclass": "ni_aina_dogo",
    "hasattr": "ina_sifa",
    "getattr": "pata_sifa",
    "setattr": "weka_sifa",
    "delattr": "futa_sifa",
    "callable": "inayoitika",
    "type": "aina",
    "help": "msaidizi",
    "format": "umbiza",
    "ascii": "asiki",
    "frozenset": "seti_ganda",
    "complex": "changamano",
    "bytes": "baiti",
    "bytearray": "safu_ya_baiti",
    "memoryview": "tazama_kumbukumbu",
    "bin": "bainari",
    "oct": "oktali",
    "hex": "heksadesimali",
    "hash": "heshi",
    "property": "sifa",
    "super": "bora",
    "staticmethod": "mbinu_tuli",
    "classmethod": "mbinu_aina",
    "object": "kitu",
    "iter": "rudia",
    "next": "ifuatayo",
    "enumerate": "orodhesha",
    "zip": "unganisha",
    "map": "ramani",
    "filter": "chuja",
    "reversed": "geuza",
    "all": "zote",
    "any": "yoyote",
    "sorted": "panga",
    "id": "kitambulisho",
    "dir": "orodha_sifa",
    "vars": "vigezo",
    "globals": "vigezo_vya_jumla",
    "locals": "vigezo_vya_ndani",
    "chr": "herufi",
    "ord": "nambari_ya_herufi",
    "repr": "uwakilishi",
}

EXCEPTIONS = {
    "BaseException": "IsipokuwaMsingi",
    "Exception": "Isipokuwa",
    "SyntaxError": "KosaLaSintaksia",
    "TypeError": "KosaLaAina",
    "ValueError": "KosaLaThamani",
    "NameError": "KosaLaJina",
    "IndexError": "KosaLaKiashiria",
    "KeyError": "KosaLaUfunguo",
    "AttributeError": "KosaLaSifa",
    "ZeroDivisionError": "KosaLaMgawanyikoKwaSifuri",
    "AssertionError": "KosaLaKudai",
    "ImportError": "KosaLaUingizaji",
    "ModuleImportError": "KosaLaKuingizaModuli",
    "ModuleNotFoundError": "ModuliHaijapatikana",
    "RuntimeError": "KosaLaWakatiWaUendeshaji",
    "OSError": "KosaLaMfumo",
    "MemoryError": "KosaLaKumbukumbu",
    "NotImplementedError": "KosaLaKutotekelezwa",
    "EOFError": "KosaLaMwishoWaFaili",
    "OverflowError": "KosaLaKufurika",
    "CancelledError": "KosaLaKughairiwa",
    "JSONDecodeError": "KosaLaKusimbuaJSON",
    "JSONEncodeError": "KosaLaKusimbaJSON",
    "InternalServerError": "KosaLaSevaYaNdani",
    "AsyncHTTPHandlerError": "KosaLaMshughulikiajiHTTPSambamba",
    "InternalError": "KosaLaNdani",
    "TemplateError": "KosaLaKiolezo",
    "StopIteration": "KomeshaMarudio",
    "HTTPClientError": "KosaLaMtejaHTTP",
    "HTTPServerError": "KosaLaSevaHTTP",
    "RequestError": "KosaLaOmbi",
    "TimeoutError": "KosaLaMuda",
    "WebSocketClosedError": "KosaLaWebSocketImefungwa",
    "WebSocketWriteError": "KosaLaUandishiWebSocket",
    "WebSocketReadError": "KosaLaUsomajiWebSocket",
}

DUNDERS = {
    "__init__": "__anza__",
    "__new__": "__tengeneza__",
    "__str__": "__maneno__",
    "__repr__": "__uwakilishi__",
    "__call__": "__ita__",
    "__len__": "__urefu__",
    "__bool__": "__ukweli__",
    "__contains__": "__ina__",
    "__iter__": "__rudia__",
    "__next__": "__ifuatazo__",
    "__enter__": "__ingia__",
    "__exit__": "__toka__",
    "__getattr__": "__pata_sifa__",
    "__setattr__": "__weka_sifa__",
    "__delattr__": "__futa_sifa__",
    "__getitem__": "__pata_kipengele__",
    "__setitem__": "__weka_kipengele__",
    "__delitem__": "__futa_kipengele__",
    "__await__": "__subiri__",
    "__abs__": "__thamani_kamili__",
    "__divmod__": "__mgao_baki__",
    "__round__": "__viringisha__",
    "__sum__": "__jumla__",
    "__min__": "__kiwango_chini__",
    "__max__": "__kiwango_juu__",
    "__add__": "__jumlisha__",
    "__sub__": "__toa__",
    "__mul__": "__zidisha__",
    "__truediv__": "__gawa__",
    "__mod__": "__baki__",
    "__pow__": "__kipeo__",
    "__or__": "__au__",
    "__and__": "__na__",
    "__xor__": "__xor__",
    "__radd__": "__rjumlisha__",
    "__rsub__": "__rtoa__",
    "__rmul__": "__rzidisha__",
    "__rtruediv__": "__rgawa__",
    "__rmod__": "__rbaki__",
    "__rpow__": "__rkipeo__",
    "__ror__": "__rau__",
    "__rand__": "__rna__",
    "__rxor__": "__rxor__",
    "__eq__": "__sawa__",
    "__ne__": "__sio_sawa__",
    "__lt__": "__chini_ya__",
    "__le__": "__chini_au_sawa__",
    "__gt__": "__juu_ya__",
    "__ge__": "__juu_au_sawa__",
    "__neg__": "__hasi__",
    "__pos__": "__chanya__",
}

# Metadata dunders are protocol, not prose. The engines keep these English
# names in both language builds, so leave them alone.
KEEP = {"__name__", "__file__", "__main__", "__class__", "__dict__", "__pycache__"}

# English identifiers that would become reserved words after translation.
IDENTIFIER_RENAMES = {"ni": "idadi"}

METHOD_TRANSLATIONS = {
    "split": "gawa",
    "send": "tuma",
    "count": "hesabu",
}

TRANSLATE = {}
TRANSLATE.update(KEYWORDS)
TRANSLATE.update(BUILTINS)
TRANSLATE.update(EXCEPTIONS)
TRANSLATE.update(DUNDERS)

# Public Swahili names. The English names remain available so existing code
# keeps working; these aliases are what Swahili-first code uses.
MODULE_ALIASES = {
    "os.py": [
        "njia = path",
        "orodhesha_folda = listdir",
        "tengeneza_folda = makedirs",
        "path.sep = sep",
        "fungua = open",
        "ondoa = remove",
    ],
    "json/__init__.py": [
        "tupa_maneno = dumps",
        "pakia_maneno = loads",
        "tupa = dump",
        "pakia = load",
        "Marshal = dumps",
    ],
    "cjson/__init__.py": [
        "tupa_maneno = dumps",
        "pakia_maneno = loads",
    ],
    "yyjson/__init__.py": [
        "tupa_maneno = dumps",
        "pakia_maneno = loads",
    ],
    "http/__init__.py": [
        "pata = get",
        "tuma = post",
        "Mwasilishaji = Server",
        "Jibu = Response",
        "Ombi = Request",
    ],
    "sqlite/__init__.py": [
        "unganisha = connect",
    ],
    "sdl2/__init__.py": [
        "anza = init",
        "toka = quit",
        "Dirisha = Window",
        "Wasilishaji = Renderer",
        "Tokeo = Event",
    ],
    "lvgl/__init__.py": [
        "anza = init",
        "Kitufe = Button",
        "Lebo = Label",
        "Kitu = Obj",
    ],
    "pcre2/__init__.py": [
        "gawa = split",
    ],
}

CLASS_METHOD_ALIASES = {
    "os.py": {
        "_PathModule": {
            "unganisha": "join",
            "jina_la_folda": "dirname",
            "jina_la_faili": "basename",
            "ipo": "exists",
            "ni_folda": "isdir",
            "ni_faili": "isfile",
            "pata_ukubwa": "getsize",
        },
        "File": {
            "soma": "read",
            "soma_zote": "readlines",
            "andika": "write",
            "andika_zote": "writelines",
            "tafuta": "seek",
            "eleza": "tell",
            "funga": "close",
            "safisha": "flush",
        },
    },
    "sqlite/__init__.py": {
        "Cursor": {
            "tekeleza": "execute",
            "funga": "close",
            "pata_moja": "fetchone",
            "pata_zote": "fetchall",
        },
        "Connection": {
            "kashifa": "cursor",
            "tekeleza": "execute",
            "idhinisha": "commit",
            "funga": "close",
        },
    },
    "http/__init__.py": {
        "Server": {
            "njia": "route",
            "ws_njia": "ws_route",
            "endesha": "run",
            "simamisha": "stop",
        },
    },
    "mbedtls/__init__.py": {
        "Hash": {
            "sasisha": "update",
            "funga": "free",
        },
        "HMAC": {
            "sasisha": "update",
            "funga": "free",
        },
        "Random": {
            "soma": "read",
            "funga": "free",
        },
    },
    "mongoose/__init__.py": {
        "Manager": {
            "uliza": "poll",
        },
    },
    "sdl2/__init__.py": {
        "Event": {
            "uliza": "poll",
        },
        "Renderer": {
            "safisha": "clear",
            "onyesha": "present",
        },
        "Texture": {
            "sasisha": "update",
            "haribu": "destroy",
        },
    },
    "nuklear/__init__.py": {
        "Context": {
            "anza": "init",
            "safisha": "clear",
            "lebo": "label",
        },
    },
    "uv/__init__.py": {
        "Loop": {
            "endesha": "run",
            "simamisha": "stop",
            "funga": "close",
        },
        "Timer": {
            "anza": "start",
            "simamisha": "stop",
            "funga": "close",
        },
        "Idle": {
            "anza": "start",
            "simamisha": "stop",
            "funga": "close",
        },
        "Prepare": {
            "anza": "start",
            "simamisha": "stop",
            "funga": "close",
        },
        "Check": {
            "anza": "start",
            "simamisha": "stop",
            "funga": "close",
        },
        "Signal": {
            "anza": "start",
            "simamisha": "stop",
            "funga": "close",
        },
    },
}


def significant(tokens, index, step):
    i = index + step
    while 0 <= i < len(tokens):
        tok = tokens[i]
        if tok.type not in (
            tokenize.NL,
            tokenize.NEWLINE,
            tokenize.INDENT,
            tokenize.DEDENT,
            tokenize.COMMENT,
            tokenize.ENCODING,
        ):
            return tok
        i += step
    return None


def _translate_expression(expr: str) -> str:
    """Translate a f-string or format_str expression body."""
    try:
        tokens = list(tokenize.generate_tokens(io.StringIO(expr).readline))
    except (tokenize.TokenError, IndentationError):
        return expr

    edits: dict[int, list[tuple[int, int, str]]] = {}
    for i, tok in enumerate(tokens):
        if tok.type != tokenize.NAME or tok.string in KEEP:
            continue
        replacement = TRANSLATE.get(tok.string) or IDENTIFIER_RENAMES.get(tok.string)
        if replacement is None:
            continue
        prev = significant(tokens, i, -1)
        nxt = significant(tokens, i, 1)
        if prev is not None and prev.type == tokenize.OP and prev.string == ".":
            if tok.string not in DUNDERS:
                replacement = METHOD_TRANSLATIONS.get(tok.string)
                if replacement is None:
                    continue
        if prev is not None and prev.type == tokenize.NAME and prev.string in (
            "def",
            "class",
            "import",
            "from",
            "as",
        ):
            continue
        if nxt is not None and nxt.type == tokenize.OP and nxt.string == "=":
            continue
        if tok.start[0] != tok.end[0]:
            continue
        edits.setdefault(tok.start[0], []).append((tok.start[1], tok.end[1], replacement))

    if not edits:
        return expr
    lines = expr.splitlines(keepends=True)
    for row, row_edits in edits.items():
        line = lines[row - 1]
        for col, end_col, replacement in sorted(row_edits, reverse=True):
            line = line[:col] + replacement + line[end_col:]
        lines[row - 1] = line
    return re.sub(r"__init__\.sw\b", "__anza__.sw", re.sub(r"\.py\b", ".sw", "".join(lines)))


def _translate_braced_parts(text: str) -> str:
    """Translate identifiers inside ``{...}`` placeholders."""
    out = []
    i = 0
    while i < len(text):
        if text.startswith("{{", i) or text.startswith("}}", i):
            out.append(text[i : i + 2])
            i += 2
            continue
        if text[i] != "{":
            out.append(text[i])
            i += 1
            continue

        depth = 1
        j = i + 1
        quote = None
        while j < len(text):
            ch = text[j]
            if quote:
                if ch == "\\":
                    j += 2
                    continue
                if ch == quote:
                    quote = None
            elif ch in ("'", '"'):
                quote = ch
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    break
            j += 1
        if j >= len(text):
            out.append(text[i:])
            break
        out.append("{" + _translate_expression(text[i + 1 : j]) + "}")
        i = j + 1
    return "".join(out)


def _translate_string_token(value: str) -> str:
    prefix_len = 0
    while prefix_len < len(value) and value[prefix_len].isalpha():
        prefix_len += 1
    prefix = value[:prefix_len].lower()
    body_start = prefix_len
    quote = value[body_start : body_start + 3]
    if quote not in ('"""', "'''"):
        quote = value[body_start : body_start + 1]
    if not quote:
        return value
    body_start += len(quote)
    body_end = len(value) - len(quote)
    if body_end < body_start or value[body_end:] != quote:
        return value

    body = value[body_start:body_end]
    if "f" not in prefix and "{" not in body:
        return value
    return value[:body_start] + _translate_braced_parts(body) + value[body_end:]


def translate_source(src: str) -> str:
    lines = src.splitlines(keepends=True)
    tokens = list(tokenize.generate_tokens(io.StringIO(src).readline))
    edits: dict[int, list[tuple[int, int, str]]] = {}

    for i, tok in enumerate(tokens):
        if tok.type == tokenize.STRING:
            translated = _translate_string_token(tok.string)
            if translated != tok.string and tok.start[0] == tok.end[0]:
                edits.setdefault(tok.start[0], []).append(
                    (tok.start[1], tok.end[1], translated)
                )
            continue
        if tok.type != tokenize.NAME or tok.string in KEEP:
            continue
        replacement = TRANSLATE.get(tok.string)
        renamed = IDENTIFIER_RENAMES.get(tok.string)
        prev = significant(tokens, i, -1)
        nxt = significant(tokens, i, 1)
        if replacement is None and renamed is None:
            if prev is not None and prev.type == tokenize.OP and prev.string == ".":
                replacement = METHOD_TRANSLATIONS.get(tok.string)
            if replacement is None:
                continue

        if renamed is not None:
            if prev is not None and prev.type == tokenize.OP and prev.string == ".":
                continue
            if prev is not None and prev.type == tokenize.NAME and prev.string in (
                "def",
                "class",
                "import",
                "from",
                "as",
            ):
                continue
            row, col = tok.start
            edits.setdefault(row, []).append((col, tok.end[1], renamed))
            continue

        # Magic method names are part of the object protocol and are
        # translated everywhere, including after a dot (``bora().__anza__``).
        if tok.string in DUNDERS:
            row, col = tok.start
            edits.setdefault(row, []).append((col, tok.end[1], replacement))
            continue

        # Known builtin method names follow the Swahili runtime.
        if prev is not None and prev.type == tokenize.OP and prev.string == ".":
            method = METHOD_TRANSLATIONS.get(tok.string)
            if method is None:
                continue
            row, col = tok.start
            edits.setdefault(row, []).append((col, tok.end[1], method))
            continue
        # Function and class names are identifiers, not builtins.
        if prev is not None and prev.type == tokenize.NAME and prev.string in ("def", "class"):
            continue
        # Keyword arguments and assignment targets keep their names.
        if nxt is not None and nxt.type == tokenize.OP and nxt.string == "=":
            continue
        # Import aliases and imported names keep their names.
        if prev is not None and prev.type == tokenize.NAME and prev.string in ("import", "from", "as"):
            continue

        row, col = tok.start
        end_row, end_col = tok.end
        if row != end_row:
            continue
        edits.setdefault(row, []).append((col, end_col, replacement))

    for row, row_edits in edits.items():
        line = lines[row - 1]
        for col, end_col, replacement in sorted(row_edits, reverse=True):
            line = line[:col] + replacement + line[end_col:]
        lines[row - 1] = line
    return re.sub(r"__init__\.sw\b", "__anza__.sw", re.sub(r"\.py\b", ".sw", "".join(lines)))


def insert_method_aliases(src: str, class_name: str, aliases: dict[str, str]) -> str:
    lines = src.splitlines(keepends=True)
    start = None
    for index, line in enumerate(lines):
        stripped = line.lstrip()
        if stripped.startswith(f"ainisha {class_name}") and stripped.rstrip().endswith(":"):
            start = index
            break
    if start is None:
        raise SystemExit(f"class not found: {class_name}")

    body_indent = len(lines[start]) - len(lines[start].lstrip()) + 4
    end = len(lines)
    for index in range(start + 1, len(lines)):
        line = lines[index]
        if not line.strip():
            continue
        indent = len(line) - len(line.lstrip())
        if indent < body_indent:
            end = index
            break

    block = ["\n"]
    for swahili, english in aliases.items():
        block.extend(
            [
                " " * body_indent + f"fafanua {swahili}(nafsi, *args, **kwargs):\n",
                " " * (body_indent + 4) + f"rudisha nafsi.{english}(*args, **kwargs)\n",
                "\n",
            ]
        )
    return "".join(lines[:end] + block + lines[end:])


def apply_aliases(rel: str, src: str) -> str:
    for class_name, aliases in CLASS_METHOD_ALIASES.get(rel, {}).items():
        src = insert_method_aliases(src, class_name, aliases)
    aliases = MODULE_ALIASES.get(rel)
    if aliases:
        src = src.rstrip("\n") + "\n\n# Majina ya Kiswahili\n" + "\n".join(aliases) + "\n"
    return src


def main() -> int:
    if DST.exists():
        shutil.rmtree(DST)
    for path in sorted(SRC.rglob("*.py")):
        rel = path.relative_to(SRC)
        out_name = "__anza__.sw" if rel.name == "__init__.py" else rel.with_suffix(".sw").name
        out = DST / rel.parent / out_name
        out.parent.mkdir(parents=True, exist_ok=True)
        translated = translate_source(path.read_text(encoding="utf-8"))
        translated = apply_aliases(rel.as_posix(), translated)
        translated = re.sub(r"[ \t]+$", "", translated, flags=re.MULTILINE)
        out.write_text(translated, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
