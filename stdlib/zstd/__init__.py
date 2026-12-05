"""
A Pylearn/Swalang wrapper for the Zstandard compression library.

The wrapper exposes the one-shot ZSTD API:

    data = zstd.compress(b"hello")
    restored = zstd.decompress(data)

Zstandard frames produced by ``ZSTD_compress`` carry the decompressed size, so
``decompress`` can allocate the exact output buffer. For frames produced by a
streaming encoder without a size hint, the wrapper grows the output buffer until
ZSTD accepts it.
"""

import ffi
import sys


def _load_library():
    platform = sys.platform
    candidates = []
    if platform == 'linux':
        candidates = [
            "bin/x86_64-linux/zstd/libzstd.so",
            "libzstd.so.1",
            "libzstd.so",
        ]
    elif platform == 'windows':
        candidates = [
            "bin/x86_64-windows-gnu/zstd/zstd.dll",
            "libzstd.dll",
            "zstd.dll",
        ]
    elif platform == 'darwin':
        candidates = ["libzstd.1.dylib", "libzstd.dylib"]

    for name in candidates:
        try:
            return ffi.CDLL(name)
        except ffi.FFIError:
            pass
    raise ffi.FFIError("Could not load zstd shared library")


_lib = _load_library()

ZSTD_CONTENTSIZE_UNKNOWN = 0xFFFFFFFFFFFFFFFF
ZSTD_CONTENTSIZE_ERROR = 0xFFFFFFFFFFFFFFFE
ZSTD_DEFAULT_LEVEL = 3


class ZstdError(Exception):
    pass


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


def _to_bytes(data):
    if isinstance(data, str):
        return data.encode('utf-8')
    if isinstance(data, bytes):
        return data
    if isinstance(data, bytearray):
        return bytes(data)
    raise TypeError("a bytes-like object is required, not a '" + str(type(data)) + "'")


def _error_name(code):
    name = _get_error_name(code)
    if isinstance(name, str):
        return name
    return ffi.string_at(name)


def _check(code, label):
    if _is_error(code):
        raise ZstdError(format_str("{label}: {_error_name(code)}"))
    return code


def compress(data, level=ZSTD_DEFAULT_LEVEL):
    """Compress bytes (or a UTF-8 string) into a Zstandard frame."""
    source = _to_bytes(data)
    source_len = len(source)

    bound = _check(_compress_bound(source_len), "ZSTD_compressBound")
    out = ffi.malloc(bound)
    try:
        written = _check(
            _compress(out, bound, source, source_len, level),
            "ZSTD_compress",
        )
        return ffi.buffer_to_bytes(out, written)
    finally:
        ffi.free(out)


def decompress(data, max_size=0):
    """Decompress a Zstandard frame.

    ``max_size`` limits the output buffer. When it is zero, the frame's content
    size is used; unknown sizes grow from a small guess up to the limit.
    """
    source = _to_bytes(data)
    source_len = len(source)

    content_size = _get_frame_content_size(source, source_len)
    if content_size == ZSTD_CONTENTSIZE_ERROR:
        raise ZstdError("not a valid Zstandard frame")
    if content_size == ZSTD_CONTENTSIZE_UNKNOWN:
        capacity = source_len * 4
        if capacity < 1024:
            capacity = 1024
    else:
        capacity = content_size

    if max_size and capacity > max_size:
        raise ZstdError("decompressed data exceeds max_size")
    if capacity == 0:
        capacity = 1

    while True:
        out = ffi.malloc(capacity)
        try:
            written = _decompress(out, capacity, source, source_len)
            if not _is_error(written):
                return ffi.buffer_to_bytes(out, written)
            message = _error_name(written)
            if "Destination buffer is too small" not in message:
                raise ZstdError("ZSTD_decompress: " + message)
        finally:
            ffi.free(out)

        capacity = capacity * 2
        if max_size and capacity > max_size:
            raise ZstdError("decompressed data exceeds max_size")


def compress_bound(size):
    """Return ZSTD's worst-case compressed size for ``size`` input bytes."""
    return _check(_compress_bound(size), "ZSTD_compressBound")


def is_error(code):
    """Return True when a ZSTD return value is an error code."""
    return _is_error(code) != 0


def get_error_name(code):
    """Return the human-readable name for a ZSTD return value."""
    return _error_name(code)
