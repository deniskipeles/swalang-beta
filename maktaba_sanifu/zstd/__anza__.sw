"""
A Swalang wrapper for the Zstandard compression library.

The wrapper exposes the one-shot ZSTD API:

    data = zstd.compress(b"hello")
    restored = zstd.decompress(data)

Zstandard frames produced by ``ZSTD_compress`` carry the decompressed size, so
``decompress`` can allocate the exact output buffer. For frames produced by a
streaming encoder without a size hint, the wrapper grows the output buffer until
ZSTD accepts it.
"""

leta ffi
leta sys


fafanua _load_library():
    platform = sys.platform
    candidates = []
    ikiwa platform == 'linux':
        candidates = [
            "bin/x86_64-linux/zstd/libzstd.so",
            "libzstd.so.1",
            "libzstd.so",
        ]
    ikiwaingine platform == 'windows':
        candidates = [
            "bin/x86_64-windows-gnu/zstd/zstd.dll",
            "libzstd.dll",
            "zstd.dll",
        ]
    ikiwaingine platform == 'darwin':
        candidates = ["libzstd.1.dylib", "libzstd.dylib"]

    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load zstd shared library")


_lib = _load_library()

ZSTD_CONTENTSIZE_UNKNOWN = 0xFFFFFFFFFFFFFFFF
ZSTD_CONTENTSIZE_ERROR = 0xFFFFFFFFFFFFFFFE
ZSTD_DEFAULT_LEVEL = 3


ainisha ZstdError(Isipokuwa):
    pita


_compress_bound = _lib.ZSTD_compressBound([ffi.c_uint64], ffi.c_uint64)
_compress = _lib.ZSTD_compress(
    [ffi.c_void_p, ffi.c_uint64, ffi.c_void_p, ffi.c_uint64, ffi.c_int32],
    ffi.c_uint64,
)
_decompress = _lib.ZSTD_decompress(
    [ffi.c_void_p, ffi.c_uint64, ffi.c_void_p, ffi.c_uint64],
    ffi.c_uint64,
)
_is_error = _lib.ZSTD_isError([ffi.c_uint64], ffi.c_uint32)
_get_error_name = _lib.ZSTD_getErrorName([ffi.c_uint64], ffi.c_char_p)
_get_frame_content_size = _lib.ZSTD_getFrameContentSize(
    [ffi.c_void_p, ffi.c_uint64], ffi.c_uint64
)


fafanua _to_bytes(data):
    ikiwa ni_sampuli(data, maneno):
        rudisha data.encode('utf-8')
    ikiwa ni_sampuli(data, baiti):
        rudisha data
    ikiwa ni_sampuli(data, safu_ya_baiti):
        rudisha baiti(data)
    ibua KosaLaAina("a bytes-like object is required, not a '" + maneno(aina(data)) + "'")


fafanua _error_name(code):
    name = _get_error_name(code)
    ikiwa ni_sampuli(name, maneno):
        rudisha name
    rudisha ffi.string_at(name)


fafanua _check(code, label):
    ikiwa _is_error(code):
        ibua ZstdError(umbiza_maneno("{label}: {_error_name(code)}"))
    rudisha code


fafanua compress(data, level=ZSTD_DEFAULT_LEVEL):
    """Compress bytes (or a UTF-8 string) into a Zstandard frame."""
    source = _to_bytes(data)
    source_len = urefu(source)

    bound = _check(_compress_bound(source_len), "ZSTD_compressBound")
    out = ffi.malloc(bound)
    jaribu:
        written = _check(
            _compress(out, bound, source, source_len, level),
            "ZSTD_compress",
        )
        rudisha ffi.buffer_to_bytes(out, written)
    mwishowe:
        ffi.free(out)


fafanua decompress(data, max_size=0):
    """Decompress a Zstandard frame.

    ``max_size`` limits the output buffer. When it is zero, the frame's content
    size is used; unknown sizes grow from a small guess up to the limit.
    """
    source = _to_bytes(data)
    source_len = urefu(source)

    content_size = _get_frame_content_size(source, source_len)
    ikiwa content_size == ZSTD_CONTENTSIZE_ERROR:
        ibua ZstdError("not a valid Zstandard frame")
    ikiwa content_size == ZSTD_CONTENTSIZE_UNKNOWN:
        capacity = source_len * 4
        ikiwa capacity < 1024:
            capacity = 1024
    ingine:
        capacity = content_size

    ikiwa max_size na capacity > max_size:
        ibua ZstdError("decompressed data exceeds max_size")
    ikiwa capacity == 0:
        capacity = 1

    wakati Kweli:
        out = ffi.malloc(capacity)
        jaribu:
            written = _decompress(out, capacity, source, source_len)
            ikiwa sio _is_error(written):
                rudisha ffi.buffer_to_bytes(out, written)
            message = _error_name(written)
            ikiwa "Destination buffer is too small" sio katika message:
                ibua ZstdError("ZSTD_decompress: " + message)
        mwishowe:
            ffi.free(out)

        capacity = capacity * 2
        ikiwa max_size na capacity > max_size:
            ibua ZstdError("decompressed data exceeds max_size")


fafanua compress_bound(size):
    """Return ZSTD's worst-case compressed size for ``size`` input bytes."""
    rudisha _check(_compress_bound(size), "ZSTD_compressBound")


fafanua is_error(code):
    """Return True when a ZSTD return value is an error code."""
    rudisha _is_error(code) != 0


fafanua get_error_name(code):
    """Return the human-readable name for a ZSTD return value."""
    rudisha _error_name(code)
