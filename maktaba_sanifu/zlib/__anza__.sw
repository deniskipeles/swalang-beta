# swalang/stdlib/zlib.sw

"""
A Swalang wrapper for the zlib compression library, built using the Swalang FFI.
This module provides functions to compress and decompress data, as well as
calculate CRC32 checksums, similar to Python's standard zlib library.
"""

leta ffi
leta sys

# ==============================================================================
#  Platform-Aware Library Loading
# ==============================================================================

fafanua _load_library_with_fallbacks(base_name):
    """Tries to load zlib using common platform-specific names."""
    platform = sys.platform
    
    candidates = []
    ikiwa platform == 'windows':
        candidates = ['zlib1.dll', 'zlib.dll']
    ikiwaingine platform == 'darwin':
        candidates = ['libz.1.dylib', 'libz.dylib']
    ingine: # Linux and other Unix-like
        candidates = [
            'bin/x86_64-linux/zlib/libz.so.1',
            'bin/x86_64-linux/zlib/libz.so',
            'libz.so.1',
            'libz.so',
        ]

    last_error = Tupu
    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError kama e:
            last_error = e
    
    ibua last_error

_zlib = Tupu
ZLIB_AVAILABLE = Uongo
jaribu:
    _zlib = _load_library_with_fallbacks("z")
    ZLIB_AVAILABLE = Kweli
isipokuwa ffi.FFIError kama e:
    andika(format_str("Warning: Failed to load zlib: {e}"))
    andika("Compression functionality will not be available.")

# ==============================================================================
#  Exception and Constants
# ==============================================================================

ainisha ZlibError(Exception):
    """Exception raised for zlib-related errors."""
    pita

# zlib C return codes
Z_OK = 0
Z_STREAM_END = 1
Z_NEED_DICT = 2
Z_ERRNO = -1
Z_STREAM_ERROR = -2
Z_DATA_ERROR = -3
Z_MEM_ERROR = -4
Z_BUF_ERROR = -5
Z_VERSION_ERROR = -6

# Flush values
Z_NO_FLUSH = 0
Z_FINISH = 4

# Default compression level
Z_DEFAULT_COMPRESSION = -1

# z_stream layout.  The offsets differ between LP64 (uLong is 8 bytes) and
# LLP64/Windows (uLong is 4 bytes).
_ULONG_SIZE = ffi.c_ulong.Size()
ikiwa _ULONG_SIZE == 8:
    _ZSTREAM_SIZE = 112
    _ZSTREAM_NEXT_OUT = 24
    _ZSTREAM_AVAIL_OUT = 32
    _ZSTREAM_TOTAL_OUT = 40
ingine:
    _ZSTREAM_SIZE = 88
    _ZSTREAM_NEXT_OUT = 16
    _ZSTREAM_AVAIL_OUT = 24
    _ZSTREAM_TOTAL_OUT = 28

# ==============================================================================
#  Define C Function Signatures
# ==============================================================================

ikiwa ZLIB_AVAILABLE:
    # int compress2(Bytef *dest, uLongf *destLen, const Bytef *source, uLong sourceLen, int level);
    _compress2 = _zlib.compress2(
        [ffi.c_void_p, ffi.POINTER(ffi.c_ulong), ffi.c_void_p, ffi.c_ulong, ffi.c_int32],
        ffi.c_int32
    )

    # int uncompress(Bytef *dest, uLongf *destLen, const Bytef *source, uLong sourceLen);
    _uncompress = _zlib.uncompress(
        [ffi.c_void_p, ffi.POINTER(ffi.c_ulong), ffi.c_void_p, ffi.c_ulong],
        ffi.c_int32
    )
    
    # uLong crc32(uLong crc, const Bytef *buf, uInt len);
    _crc32 = _zlib.crc32(
        [ffi.c_ulong, ffi.c_void_p, ffi.c_uint32],
        ffi.c_ulong
    )

    # const char *zlibVersion(void);
    _zlibVersion = _zlib.zlibVersion([], ffi.c_char_p)

    # int inflateInit2_(z_streamp strm, int windowBits, const char *version, int stream_size);
    _inflateInit2 = _zlib.inflateInit2_(
        [ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32],
        ffi.c_int32
    )

    # int inflate(z_streamp strm, int flush);
    _inflate = _zlib.inflate([ffi.c_void_p, ffi.c_int32], ffi.c_int32)

    # int inflateEnd(z_streamp strm);
    _inflateEnd = _zlib.inflateEnd([ffi.c_void_p], ffi.c_int32)

# ==============================================================================
#  High-Level Swalang API
# ==============================================================================

fafanua compress(data, level=Z_DEFAULT_COMPRESSION):
    """
    Compresses the data, returning a bytes object.
    
    :param data: The input data, as bytes or a string (which will be UTF-8 encoded).
    :param level: An integer from 0 to 9, or -1 for the default compression level.
    :return: A bytes object containing the compressed data.
    """
    ikiwa sio ZLIB_AVAILABLE:
        ibua ZlibError("zlib library not available")

    ikiwa ni_sampuli(data, maneno):
        source_bytes = data.encode('utf-8')
    ikiwaingine ni_sampuli(data, baiti):
        source_bytes = data
    ikiwaingine ni_sampuli(data, safu_ya_baiti):
        source_bytes = baiti(data)
    ingine:
        ibua KosaLaAina("a bytes-like object is required, not a '" + aina(data) + "'")

    source_len = urefu(source_bytes)
    # Estimate the maximum buffer size needed for the compressed data
    bound = source_len + (source_len // 1000) + 12
    
    # Allocate memory for the destination buffer and the destination length
    dest_buf = ffi.malloc(bound)
    dest_len_ptr = ffi.malloc(ffi.c_ulong.Size())

    jaribu:
        # Write the initial size of our buffer into the dest_len_ptr
        ffi.write_memory(dest_len_ptr, ffi.c_ulong, bound)

        # Call the C function
        res = _compress2(dest_buf, dest_len_ptr, source_bytes, source_len, level)
        ikiwa res != Z_OK:
            ibua ZlibError(format_str("zlib compression error: {res}"))

        # Read the actual size of the compressed data
        actual_size = ffi.read_memory(dest_len_ptr, ffi.c_ulong)
        
        # Read the compressed data from the buffer
        compressed_data = ffi.buffer_to_bytes(dest_buf, actual_size)
        rudisha compressed_data

    mwishowe:
        # CRITICAL: Always free the C memory we allocated
        ffi.free(dest_buf)
        ffi.free(dest_len_ptr)

fafanua decompress(data):
    """
    Decompresses the data, returning a bytes object.
    
    :param data: The compressed data, as a bytes object.
    :return: A bytes object containing the decompressed data.
    """
    ikiwa sio ZLIB_AVAILABLE:
        ibua ZlibError("zlib library not available")

    ikiwa sio ni_sampuli(data, baiti):
        ibua KosaLaAina("a bytes-like object is required, not a '" + aina(data) + "'")
        
    source_len = urefu(data)
    
    # We don't know the uncompressed size, so we start with a guess and loop if it's too small.
    buffer_size = source_len * 2
    ikiwa buffer_size == 0:
        buffer_size = 16 # Handle empty input

    dest_buf = Tupu
    dest_len_ptr = ffi.malloc(ffi.c_ulong.Size())

    jaribu:
        wakati Kweli:
            dest_buf = ffi.malloc(buffer_size)
            ffi.write_memory(dest_len_ptr, ffi.c_ulong, buffer_size)

            res = _uncompress(dest_buf, dest_len_ptr, data, source_len)

            ikiwa res == Z_OK:
                # Success!
                vunja
            ikiwaingine res == Z_BUF_ERROR:
                # Buffer was too small. Free it, double the size, and try again.
                ffi.free(dest_buf)
                buffer_size = buffer_size * 2
                endelea
            ingine:
                # A real data error occurred.
                ibua ZlibError(format_str("zlib decompression error: {res}"))

        actual_size = ffi.read_memory(dest_len_ptr, ffi.c_ulong)
        decompressed_data = ffi.buffer_to_bytes(dest_buf, actual_size)
        rudisha decompressed_data

    mwishowe:
        ikiwa dest_buf:
            ffi.free(dest_buf)
        ffi.free(dest_len_ptr)

fafanua inflate_raw(data, output_size=0):
    """
    Decompress a raw DEFLATE stream (no zlib header), as used by ZIP files.

    :param data: The raw compressed bytes.
    :param output_size: Expected uncompressed size, or 0 when unknown.
    :return: A bytes object containing the decompressed data.
    """
    ikiwa sio ZLIB_AVAILABLE:
        ibua ZlibError("zlib library not available")

    ikiwa ni_sampuli(data, safu_ya_baiti):
        data = baiti(data)
    ikiwa sio ni_sampuli(data, baiti):
        ibua KosaLaAina("a bytes-like object is required, not a '" + aina(data) + "'")
    ikiwa output_size < 0:
        ibua KosaLaThamani("output_size must not be negative")

    source_len = urefu(data)
    buffer_size = output_size ikiwa output_size > 0 ingine 64

    wakati Kweli:
        strm = ffi.malloc(_ZSTREAM_SIZE)
        dest_buf = ffi.malloc(buffer_size)
        initialized = Uongo
        jaribu:
            ffi.memset(strm, 0, _ZSTREAM_SIZE)
            ffi.write_memory_with_offset(
                strm, 0, ffi.c_void_p,
                ffi.addressof(data) ikiwa source_len > 0 ingine ffi.c_void_p(0),
            )
            ffi.write_memory_with_offset(strm, 8, ffi.c_uint32, source_len)
            ffi.write_memory_with_offset(strm, _ZSTREAM_NEXT_OUT, ffi.c_void_p, dest_buf)
            ffi.write_memory_with_offset(strm, _ZSTREAM_AVAIL_OUT, ffi.c_uint32, buffer_size)

            # Negative windowBits selects a raw DEFLATE stream.
            res = _inflateInit2(strm, -15, _zlibVersion(), _ZSTREAM_SIZE)
            ikiwa res != Z_OK:
                ibua ZlibError(format_str("zlib inflateInit2 error: {res}"))
            initialized = Kweli

            res = _inflate(strm, Z_FINISH)
            ikiwa res == Z_STREAM_END:
                actual_size = ffi.read_memory_with_offset(strm, _ZSTREAM_TOTAL_OUT, ffi.c_ulong)
                rudisha ffi.buffer_to_bytes(dest_buf, actual_size)
            ikiwa res == Z_BUF_ERROR:
                ikiwa output_size > 0 na buffer_size >= output_size:
                    ibua ZlibError("zlib decompression error: output size mismatch")
                buffer_size = buffer_size * 2
                endelea
            ibua ZlibError(format_str("zlib decompression error: {res}"))
        mwishowe:
            ikiwa initialized:
                _inflateEnd(strm)
            ffi.free(dest_buf)
            ffi.free(strm)


fafanua crc32(data, value=0):
    """
    Computes a CRC (Cyclic Redundancy Check) checksum of data.
    
    :param data: The input data, as bytes or a string.
    :param value: An optional starting value for the checksum.
    :return: An unsigned 32-bit integer.
    """
    ikiwa sio ZLIB_AVAILABLE:
        ibua ZlibError("zlib library not available")

    ikiwa ni_sampuli(data, maneno):
        source_bytes = data.encode('utf-8')
    ikiwaingine ni_sampuli(data, baiti):
        source_bytes = data
    ikiwaingine ni_sampuli(data, safu_ya_baiti):
        source_bytes = baiti(data)
    ingine:
        ibua KosaLaAina("a bytes-like object is required, not a '" + aina(data) + "'")

    # The result from C is an unsigned long.
    result = _crc32(value, source_bytes, urefu(source_bytes))

    # In Python, crc32 is always an unsigned 32-bit integer.
    # We must apply a bitmask to handle potential sign extension from the FFI.
    rudisha result & 0xFFFFFFFF
