"""
pcre2/__anza__.sw — Production-ready PCRE2 regular expression wrapper for Swalang.

New in this version:
  - finditer()       — iterator of Match objects (essential for template parsing)
  - named groups     — match.group('name'), match.groupdict()
  - callable sub()   — repl can be a function(match) → str
  - subn()           — like sub() but returns (new_string, count)
  - fullmatch()      — anchors at both ends
  - escape()         — escape a string for use as a literal pattern
  - Pattern.flags    — introspect compiled flags
  - Match.re         — back-reference to the Pattern
  - Match.__bool__   — truthy test
  - VERBOSE / X flag — whitespace-insensitive patterns
  - UNICODE / U flag
  - EXTENDED flag
"""

leta ffi
leta sys

# ==============================================================================
#  Library Loading
# ==============================================================================

fafanua _load_library():
    platform = sys.platform
    candidates = []
    ikiwa platform == 'linux':
        candidates = [
            "bin/x86_64-linux/pcre2/libpcre2-8.so",
            "libpcre2-8.so",
            "libpcre2-8.so.0",
        ]
    ikiwaingine platform == 'windows':
        candidates = [
            "bin/x86_64-windows-gnu/pcre2/pcre2-8.dll",
            "pcre2-8.dll",
            "libpcre2-8.dll",
        ]
    ikiwaingine platform == 'darwin':
        candidates = ["libpcre2-8.dylib"]

    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load pcre2-8 shared library")

_lib = _load_library()

# ==============================================================================
#  Constants
# ==============================================================================

# Compile flags
PCRE2_CASELESS   = 0x00000008
PCRE2_MULTILINE  = 0x00000400
PCRE2_DOTALL     = 0x00000020
PCRE2_EXTENDED   = 0x00000080
PCRE2_ANCHORED   = 0x80000000
PCRE2_DOLLAR_ENDONLY = 0x00000010
PCRE2_UNGREEDY   = 0x00000200
PCRE2_UTF        = 0x00080000
PCRE2_UCP        = 0x00020000

# Python-style aliases
IGNORECASE = PCRE2_CASELESS
I          = PCRE2_CASELESS
MULTILINE  = PCRE2_MULTILINE
M          = PCRE2_MULTILINE
DOTALL     = PCRE2_DOTALL
S          = PCRE2_DOTALL
VERBOSE    = PCRE2_EXTENDED
X          = PCRE2_EXTENDED
UNICODE    = PCRE2_UTF
U          = PCRE2_UTF

# Match flags (passed to pcre2_match, not compile)
PCRE2_NOTEMPTY         = 0x00000004
PCRE2_NOTEMPTY_ATSTART = 0x00000008

_PCRE2_ERROR_NOMATCH = -1

# Internal sentinel for unset groups
_PCRE2_UNSET = 18446744073709551615   # (size_t)~0 on 64-bit


fafanua _next_char_boundary(data, pos):
    """Advance pos by one UTF-8 character boundary."""
    pos = pos + 1
    wakati pos < urefu(data) na (data[pos] & 0xC0) == 0x80:
        pos = pos + 1
    rudisha pos

# ==============================================================================
#  Error class
# ==============================================================================

ainisha error(Isipokuwa):
    """Exception raised for PCRE2 errors."""
    fafanua __anza__(nafsi, code, pattern="", offset=0):
        nafsi.code    = code
        nafsi.pattern = pattern
        nafsi.offset  = offset

        err_buf = ffi.malloc(256)
        jaribu:
            _pcre2_get_error_message(code, err_buf, 256)
            nafsi.message = ffi.string_at(err_buf)
        isipokuwa Isipokuwa:
            nafsi.message = umbiza_maneno("PCRE2 error {code}")
        mwishowe:
            ffi.free(err_buf)

        msg = nafsi.message
        ikiwa pattern na offset:
            msg = umbiza_maneno("{nafsi.message} at offset {offset} in pattern '{pattern}'")
        ikiwaingine pattern:
            msg = umbiza_maneno("{nafsi.message} in pattern '{pattern}'")
        bora().__anza__(msg)

# ==============================================================================
#  C Function Bindings
# ==============================================================================

_pcre2_compile = _lib.pcre2_compile_8([ffi.c_char_p, ffi.c_uint64, ffi.c_uint32, ffi.POINTER(ffi.c_int32), ffi.POINTER(ffi.c_uint64), ffi.c_void_p], ffi.c_void_p)

_pcre2_code_free = _lib.pcre2_code_free_8([ffi.c_void_p], Tupu)

_pcre2_match_data_create_from_pattern = _lib.pcre2_match_data_create_from_pattern_8([ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)

_pcre2_match_data_free = _lib.pcre2_match_data_free_8([ffi.c_void_p], Tupu)

_pcre2_match = _lib.pcre2_match_8([ffi.c_void_p, ffi.c_char_p, ffi.c_uint64, ffi.c_uint64, ffi.c_uint32, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

_pcre2_get_ovector_pointer = _lib.pcre2_get_ovector_pointer_8([ffi.c_void_p], ffi.c_void_p)

_pcre2_get_ovector_count = _lib.pcre2_get_ovector_count_8([ffi.c_void_p], ffi.c_uint32)

_pcre2_get_error_message = _lib.pcre2_get_error_message_8([ffi.c_int32, ffi.c_void_p, ffi.c_uint64], ffi.c_int32)

# Named capture group lookup
_pcre2_substring_number_from_name = _lib.pcre2_substring_number_from_name_8([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)

# Pattern info
_pcre2_pattern_info = _lib.pcre2_pattern_info_8([ffi.c_void_p, ffi.c_uint32, ffi.c_void_p], ffi.c_int32)

# PCRE2_INFO constants
_PCRE2_INFO_CAPTURECOUNT    = 4
_PCRE2_INFO_NAMECOUNT       = 17
_PCRE2_INFO_NAMEENTRYSIZE   = 18
_PCRE2_INFO_NAMETABLE       = 19

# ==============================================================================
#  Match
# ==============================================================================

ainisha Match:
    """
    Result of a successful regex match.

    Attributes:
      re      — the Pattern that produced this match
      string  — the subject string
      pos     — the start position passed to the matching function
      endpos  — the end position (len(string) unless restricted)
      lastindex — index of last matched capturing group, or None
    """

    fafanua __anza__(nafsi, pattern_obj, subject, match_data_ptr, pos=0, endpos=-1):
        nafsi._pattern    = pattern_obj
        nafsi.re          = pattern_obj
        nafsi.string      = subject
        nafsi._subj_bytes = subject.encode('utf-8')
        nafsi.pos         = nafsi._byte_to_char(pos)
        nafsi.endpos      = nafsi._byte_to_char(endpos ikiwa endpos >= 0 ingine urefu(nafsi._subj_bytes))
        nafsi._match_data = match_data_ptr
        nafsi._ovector    = _pcre2_get_ovector_pointer(nafsi._match_data)
        nafsi._ov_count   = _pcre2_get_ovector_count(nafsi._match_data)

        # Compute lastindex
        nafsi.lastindex = Tupu
        kwa i katika pengo(nafsi._ov_count - 1, 0, -1):
            s, e = nafsi._get_offsets(i)
            ikiwa s != -1:
                nafsi.lastindex = i
                vunja

    # ---- offset access ------------------------------------------------------

    fafanua _get_offsets(nafsi, index):
        ikiwa index >= nafsi._ov_count:
            ibua KosaLaKiashiria(umbiza_maneno("No such group: {index}"))
        off   = index * 2 * 8
        start = ffi.read_memory_with_offset(nafsi._ovector, off,     ffi.c_uint64)
        end   = ffi.read_memory_with_offset(nafsi._ovector, off + 8, ffi.c_uint64)
        ikiwa start == _PCRE2_UNSET:
            rudisha (-1, -1)
        rudisha (nambakamili(start), nambakamili(end))

    # ---- group access -------------------------------------------------------

    fafanua group(nafsi, *indices):
        """
        Return one or more subgroups.
        group(0) or group() returns the entire match.
        group('name') looks up a named capturing group.
        Returns None for groups that did not participate.
        """
        ikiwa urefu(indices) == 0:
            indices = [0]

        results = []
        kwa idx katika indices:
            ikiwa ni_sampuli(idx, maneno):
                idx = nafsi._pattern._group_index(idx)
            s, e = nafsi._get_offsets(idx)
            ikiwa s == -1:
                results.append(Tupu)
            ingine:
                b_slice = nafsi._subj_bytes[s:e]
                results.append(b_slice.decode('utf-8'))

        rudisha results[0] ikiwa urefu(results) == 1 ingine safu(results)

    fafanua groups(nafsi, default=Tupu):
        """Return a tuple of all capturing group strings."""
        out = []
        kwa i katika pengo(1, nafsi._ov_count):
            s, e = nafsi._get_offsets(i)
            ikiwa s == -1:
                out.append(default)
            ingine:
                b_slice = nafsi._subj_bytes[s:e]
                out.append(b_slice.decode('utf-8'))
        rudisha safu(out)

    fafanua groupdict(nafsi, default=Tupu):
        """Return a dict mapping named group names to matched strings."""
        result = {}
        names  = nafsi._pattern._named_groups()
        kwa name katika names:
            idx = names[name]
            s, e = nafsi._get_offsets(idx)
            ikiwa s == -1:
                result[name] = default
            ingine:
                b_slice = nafsi._subj_bytes[s:e]
                result[name] = b_slice.decode('utf-8')
        rudisha result

    fafanua _byte_to_char(nafsi, index):
        ikiwa index < 0:
            rudisha -1
        rudisha urefu(nafsi._subj_bytes[:index].decode('utf-8'))

    fafanua _byte_span(nafsi, group=0):
        ikiwa ni_sampuli(group, maneno):
            group = nafsi._pattern._group_index(group)
        rudisha nafsi._get_offsets(group)

    fafanua start(nafsi, group=0):
        s, _ = nafsi._byte_span(group)
        rudisha nafsi._byte_to_char(s)

    fafanua end(nafsi, group=0):
        _, e = nafsi._byte_span(group)
        rudisha nafsi._byte_to_char(e)

    fafanua span(nafsi, group=0):
        s, e = nafsi._byte_span(group)
        rudisha (nafsi._byte_to_char(s), nafsi._byte_to_char(e))

    fafanua expand(nafsi, template):
        """
        Return the string with backreference substitutions applied.
        Supports \\1, \\g<1>, \\g<name>.
        """
        rudisha _expand_template(template, nafsi)

    # ---- lifecycle ----------------------------------------------------------

    fafanua free(nafsi):
        ikiwa nafsi._match_data:
            _pcre2_match_data_free(nafsi._match_data)
            nafsi._match_data = Tupu

    # ---- dunder -------------------------------------------------------------

    fafanua __ukweli__(nafsi):
        rudisha Kweli

    fafanua __uwakilishi__(nafsi):
        s, e = nafsi.span()
        rudisha umbiza_maneno("<pcre2.Match span=({s},{e}) match='{nafsi.group(0)}'>")

# ==============================================================================
#  Template expansion helper
# ==============================================================================

fafanua _all_digits(value):
    ikiwa urefu(value) == 0:
        rudisha Uongo
    kwa ch katika value:
        ikiwa ch sio katika "0123456789":
            rudisha Uongo
    rudisha Kweli


fafanua _expand_template(template, match):
    """Expand a replacement template string against a Match object."""
    result = ""
    i = 0
    digits = "0123456789"
    simple_escapes = {
        "n": "\n", "t": "\t", "r": "\r", "f": "\f", "v": "\v",
        "a": "\a", "b": "\b", "\\": "\\",
    }
    wakati i < urefu(template):
        ch = template[i]
        ikiwa ch == '\\' na i + 1 < urefu(template):
            next_c = template[i + 1]
            ikiwa next_c katika digits:
                j = i + 1
                number = ""
                wakati j < urefu(template) na template[j] katika digits:
                    number = number + template[j]
                    j = j + 1
                val = match.group(nambakamili(number))
                result = result + (val ikiwa val ni sio Tupu ingine "")
                i = j
                endelea
            ikiwa next_c == 'g' na i + 2 < urefu(template) na template[i + 2] == '<':
                end = template.find('>', i + 3)
                ikiwa end != -1:
                    name_or_idx = template[i + 3:end]
                    ikiwa _all_digits(name_or_idx):
                        val = match.group(nambakamili(name_or_idx))
                    ingine:
                        val = match.group(name_or_idx)
                    result = result + (val ikiwa val ni sio Tupu ingine "")
                    i = end + 1
                    endelea
            ikiwa next_c katika simple_escapes:
                result = result + simple_escapes[next_c]
                i = i + 2
                endelea
            result = result + next_c
            i = i + 2
            endelea
        result = result + ch
        i = i + 1
    rudisha result

# ==============================================================================
#  Pattern
# ==============================================================================

ainisha Pattern:
    """
    A compiled PCRE2 regular expression.

    Usage:
        p = Pattern(r'(?P<year>\d{4})-(?P<month>\d{2})-(?P<day>\d{2})')
        m = p.search('Today is 2025-07-01.')
        print(m.groupdict())   # {'year': '2025', 'month': '07', 'day': '01'}
    """

    fafanua __anza__(nafsi, pattern, flags=0):
        nafsi.pattern = pattern
        nafsi.flags   = flags

        err_code_buf   = ffi.malloc(4)   # int32
        err_offset_buf = ffi.malloc(8)   # uint64
        pattern_bytes  = pattern.encode('utf-8')

        nafsi._code = _pcre2_compile(pattern_bytes, urefu(pattern_bytes), flags | PCRE2_UTF | PCRE2_UCP, err_code_buf, err_offset_buf, Tupu)
        valid = nafsi._code na pata_sifa(nafsi._code, "Address", Tupu) na nafsi._code.Address != 0

        code   = ffi.read_memory(err_code_buf,   ffi.c_int32)
        offset = ffi.read_memory(err_offset_buf, ffi.c_uint64)
        ffi.free(err_code_buf)
        ffi.free(err_offset_buf)

        ikiwa sio valid:
            nafsi._code = Tupu
            ibua error(code, pattern, nambakamili(offset))

        nafsi._named_groups_cache = Tupu

    # ---- named group helpers ------------------------------------------------

    fafanua _group_index(nafsi, name):
        """Translate a named group name to its numeric index."""
        idx = _pcre2_substring_number_from_name(nafsi._code, name.encode('utf-8'))
        ikiwa idx < 0:
            ibua KosaLaKiashiria(umbiza_maneno("No such group: '{name}'"))
        rudisha idx

    fafanua _named_groups(nafsi):
        """Return a dict of name → group_index for all named groups."""
        ikiwa nafsi._named_groups_cache ni sio Tupu:
            rudisha nafsi._named_groups_cache

        result = {}

        count_buf     = ffi.malloc(4)
        entry_size_buf= ffi.malloc(4)
        table_buf     = ffi.malloc(8)

        _pcre2_pattern_info(nafsi._code, _PCRE2_INFO_NAMECOUNT,     count_buf)
        _pcre2_pattern_info(nafsi._code, _PCRE2_INFO_NAMEENTRYSIZE, entry_size_buf)
        _pcre2_pattern_info(nafsi._code, _PCRE2_INFO_NAMETABLE,     table_buf)

        count      = ffi.read_memory(count_buf,      ffi.c_uint32)
        entry_size = ffi.read_memory(entry_size_buf, ffi.c_uint32)
        table_ptr  = ffi.read_memory(table_buf,      ffi.c_void_p)

        kwa i katika pengo(count):
            entry_off = i * entry_size
            b0 = ffi.read_memory_with_offset(table_ptr, entry_off,     ffi.c_uint8)
            b1 = ffi.read_memory_with_offset(table_ptr, entry_off + 1, ffi.c_uint8)
            group_num = (b0 << 8) | b1
            name = ffi.string_at(table_ptr, -1, entry_off + 2)
            result[name] = group_num

        ffi.free(count_buf)
        ffi.free(entry_size_buf)
        ffi.free(table_buf)

        nafsi._named_groups_cache = result
        rudisha result

    fafanua groupindex(nafsi):
        """Return a dict mapping group names to group numbers."""
        rudisha nafsi._named_groups()

    @sifa
    fafanua groups(nafsi):
        """Number of capturing groups in the pattern."""
        buf = ffi.malloc(4)
        _pcre2_pattern_info(nafsi._code, _PCRE2_INFO_CAPTURECOUNT, buf)
        count = ffi.read_memory(buf, ffi.c_uint32)
        ffi.free(buf)
        rudisha count

    # ---- core matching ------------------------------------------------------

    fafanua _char_to_byte(nafsi, string, index):
        ikiwa index < 0:
            rudisha index
        rudisha urefu(string[:index].encode('utf-8'))

    fafanua _do_match(nafsi, subject, pos, endpos, options):
        """
        Run pcre2_match and return a Match or None.
        subject must be a str.
        """
        ikiwa sio ni_sampuli(subject, maneno):
            ibua KosaLaAina("subject must be a str")

        subj_bytes = subject.encode('utf-8')
        length     = urefu(subj_bytes)

        ikiwa pos < 0:
            pos = 0
        ikiwa endpos < 0:
            endpos = length
        ikiwa endpos > length:
            endpos = length
        ikiwa pos > endpos:
            rudisha Tupu

        match_data = _pcre2_match_data_create_from_pattern(nafsi._code, Tupu)
        ikiwa sio match_data au sio pata_sifa(match_data, "Address", Tupu) au match_data.Address == 0:
            ibua KosaLaKumbukumbu("Could not create PCRE2 match_data")

        rc = _pcre2_match(nafsi._code, subj_bytes, endpos, pos, options, match_data, Tupu)

        ikiwa rc == _PCRE2_ERROR_NOMATCH:
            _pcre2_match_data_free(match_data)
            rudisha Tupu
        ikiwa rc < 0:
            _pcre2_match_data_free(match_data)
            ibua error(rc, nafsi.pattern)

        rudisha Match(nafsi, subject, match_data, pos, endpos)

    # ---- public API ---------------------------------------------------------

    fafanua search(nafsi, string, pos=0, endpos=-1):
        """
        Scan through string looking for a match.
        Returns a Match or None.
        """
        rudisha nafsi._do_match(string, nafsi._char_to_byte(string, pos), nafsi._char_to_byte(string, endpos), 0)

    fafanua match(nafsi, string, pos=0, endpos=-1):
        """
        Match at the beginning of the string (or at pos).
        Returns a Match or None.
        """
        rudisha nafsi._do_match(string, nafsi._char_to_byte(string, pos), nafsi._char_to_byte(string, endpos), PCRE2_ANCHORED)

    fafanua fullmatch(nafsi, string, pos=0, endpos=-1):
        """
        Match the whole string (or the pos..endpos slice).
        Returns a Match or None.
        """
        m = nafsi._do_match(string, nafsi._char_to_byte(string, pos), nafsi._char_to_byte(string, endpos), PCRE2_ANCHORED)
        ikiwa m ni Tupu:
            rudisha Tupu
        _, end = m._byte_span()
        real_end = endpos ikiwa endpos >= 0 ingine urefu(string.encode('utf-8'))
        ikiwa end != real_end:
            m.free()
            rudisha Tupu
        rudisha m

    fafanua findall(nafsi, string, pos=0, endpos=-1):
        """
        Return a list of all non-overlapping matches.
        If there are groups, returns a list of group tuples.
        If there is one group, returns a list of strings.
        If no groups, returns a list of full-match strings.
        """
        results = []
        real_end = endpos ikiwa endpos >= 0 ingine urefu(string)
        cur      = pos

        wakati cur <= real_end:
            m = nafsi._do_match(string, nafsi._char_to_byte(string, cur), nafsi._char_to_byte(string, real_end), 0)
            ikiwa m ni Tupu:
                vunja

            num_groups = nafsi.groups
            ikiwa num_groups > 1:
                groups = m.groups()
                normalized = []
                kwa group katika groups:
                    normalized.append(group ikiwa group ni sio Tupu ingine "")
                results.append(safu(normalized))
            ikiwaingine num_groups == 1:
                g = m.group(1)
                results.append(g ikiwa g ni sio Tupu ingine "")
            ingine:
                results.append(m.group(0))

            s, e = m.span()
            m.free()
            ikiwa s == e:
                cur = cur + 1
            ingine:
                cur = e

        rudisha results

    fafanua finditer(nafsi, string, pos=0, endpos=-1):
        """
        Return an iterator yielding Match objects for all non-overlapping matches.
        The caller is responsible for calling match.free() on each result.
        """
        real_end = endpos ikiwa endpos >= 0 ingine urefu(string)
        cur      = pos

        wakati cur <= real_end:
            m = nafsi._do_match(string, nafsi._char_to_byte(string, cur), nafsi._char_to_byte(string, real_end), 0)
            ikiwa m ni Tupu:
                vunja

            s, e = m.span()

            zalisha m

            ikiwa s == e:
                cur = cur + 1
            ingine:
                cur = e

    fafanua sub(nafsi, repl, string, count=0):
        """
        Replace occurrences of the pattern.
        repl may be a str (backreferences: \\1, \\g<name>) or a callable(match)→str.
        """
        result, _ = nafsi.subn(repl, string, count)
        rudisha result

    fafanua subn(nafsi, repl, string, count=0):
        """
        Like sub() but returns (new_string, number_of_substitutions).
        """
        parts   = []
        n_subs  = 0
        is_func = inayoitika(repl)

        cur = 0

        wakati cur <= urefu(string):
            ikiwa count > 0 na n_subs >= count:
                vunja
            m = nafsi._do_match(string, nafsi._char_to_byte(string, cur), -1, 0)
            ikiwa m ni Tupu:
                vunja

            s, e = m.span()
            parts.append(string[cur:s])

            ikiwa is_func:
                replacement = repl(m)
            ingine:
                replacement = _expand_template(repl, m)

            parts.append(replacement)
            m.free()
            n_subs = n_subs + 1

            ikiwa s == e:
                ikiwa cur < urefu(string):
                    parts.append(string[cur])
                cur = cur + 1
            ingine:
                cur = e

        parts.append(string[cur:])
        rudisha ("".join(parts), n_subs)

    fafanua split(nafsi, string, maxsplit=0):
        """
        Split string by occurrences of the pattern.
        Capturing groups are included in the result list.
        """
        result  = []
        n_split = 0

        cur = 0

        wakati cur <= urefu(string):
            ikiwa maxsplit > 0 na n_split >= maxsplit:
                vunja
            m = nafsi._do_match(string, nafsi._char_to_byte(string, cur), -1, 0)
            ikiwa m ni Tupu:
                vunja

            s, e = m.span()
            result.append(string[cur:s])

            # Include capturing groups in split result (Python-compatible)
            kwa i katika pengo(1, nafsi.groups + 1):
                result.append(m.group(i))

            m.free()
            n_split = n_split + 1
            ikiwa s == e:
                cur = cur + 1
            ingine:
                cur = e

        result.append(string[cur:])
        rudisha result

    # ---- lifecycle ----------------------------------------------------------

    fafanua free(nafsi):
        ikiwa nafsi._code:
            _pcre2_code_free(nafsi._code)
            nafsi._code = Tupu

    fafanua __uwakilishi__(nafsi):
        rudisha umbiza_maneno("<pcre2.Pattern '{nafsi.pattern}' flags={nafsi.flags}>")

# ==============================================================================
#  Module-level pattern cache + convenience functions
# ==============================================================================

_cache = {}
_CACHE_MAX = 256


fafanua compile(pattern, flags=0):
    """Compile a pattern string and cache the result."""
    key = umbiza_maneno("{flags}:{pattern}")
    ikiwa key katika _cache:
        rudisha _cache[key]
    p = Pattern(pattern, flags)
    ikiwa urefu(_cache) >= _CACHE_MAX:
        kwa oldest katika _cache:
            futa _cache[oldest]
            vunja
    _cache[key] = p
    rudisha p


fafanua search(pattern, string, flags=0):
    """Scan string for the first location where pattern matches."""
    rudisha compile(pattern, flags).search(string)


fafanua match(pattern, string, flags=0):
    """Match at the beginning of string."""
    rudisha compile(pattern, flags).match(string)


fafanua fullmatch(pattern, string, flags=0):
    """Match the whole string against pattern."""
    rudisha compile(pattern, flags).fullmatch(string)


fafanua findall(pattern, string, flags=0, pos=0):
    """Return a list of all non-overlapping matches."""
    rudisha compile(pattern, flags).findall(string, pos)


fafanua finditer(pattern, string, flags=0, pos=0):
    """Return an iterator of Match objects for all non-overlapping matches."""
    rudisha compile(pattern, flags).finditer(string, pos)


fafanua sub(pattern, repl, string, count=0, flags=0):
    """
    Replace occurrences of pattern in string with repl.
    repl may be a str or a callable(match)→str.
    """
    rudisha compile(pattern, flags).sub(repl, string, count)


fafanua subn(pattern, repl, string, count=0, flags=0):
    """Like sub() but returns (new_string, count)."""
    rudisha compile(pattern, flags).subn(repl, string, count)


fafanua split(pattern, string, maxsplit=0, flags=0):
    """Split string by pattern."""
    rudisha compile(pattern, flags).gawa(string, maxsplit)


fafanua escape(pattern):
    """
    Return `pattern` with all non-alphanumeric characters backslash-escaped.
    Use this to match a literal string inside a regex.
    """
    word = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"
    result = ""
    kwa ch katika pattern:
        ikiwa ch sio katika word:
            result = result + '\\' + ch
        ingine:
            result = result + ch
    rudisha result


fafanua purge():
    """Clear the pattern cache."""
    kote _cache
    _cache = {}

# Majina ya Kiswahili
gawa = split
