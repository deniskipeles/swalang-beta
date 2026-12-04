"""
17 - Calling C Functions with the FFI
=====================================

Goal
----
Use Swalang's Foreign Function Interface to call functions from a native shared
library. The example loads the system C library and binds three functions:

* ``puts``   - prints a C string
* ``abs``    - returns the absolute value of an integer
* ``strlen`` - returns the length of a C string
* ``fflush`` - flushes C's stdout so ``puts`` output appears immediately

Every C function must have an explicit signature: a list of argument types and a
return type. Swalang converts values at the boundary.

Requirement
-----------
The system C library must be available. The example tries common Linux, macOS,
and generic names.

Run it with::

    ./bin/swalang examples/en/17_ffi_c_library_calls.py
"""

import ffi

# ``ffi.CDLL`` loads a shared library. The exact name differs by platform, so we
# try a few common locations and fall back to the generic name "c".
try:
    libc = ffi.CDLL("/lib/x86_64-linux-gnu/libc.so.6")
except Exception:
    try:
        libc = ffi.CDLL("libc.dylib")
    except Exception:
        libc = ffi.CDLL("c")

print("--- binding C functions ---")

# C signature: int puts(const char *text)
# Argument list: [ffi.c_char_p]
# Return type:   ffi.c_int32
puts = libc.puts([ffi.c_char_p], ffi.c_int32)

# C signature: int abs(int value)
c_abs = libc.abs([ffi.c_int32], ffi.c_int32)

# C signature: size_t strlen(const char *text)
# The result is small enough for c_int32 in this demo.
strlen = libc.strlen([ffi.c_char_p], ffi.c_int32)

# C signature: int fflush(FILE *stream)
# Passing None flushes all open output streams, including stdout.
fflush = libc.fflush([ffi.c_void_p], ffi.c_int32)

print("--- calling C functions ---")

# Pass bytes, not text, for a ``char *`` argument.
written = puts(b"Hello from C, called through Swalang FFI!")
fflush(None)
print(f"puts() returned: {written}")

absolute = c_abs(-123)
print(f"abs(-123) = {absolute}")

length = strlen(b"Swalang")
print(f"strlen('Swalang') = {length}")

print("\nFFI calls completed without crashing.")
