"""
35 - Zstandard Compression
==========================

Goal
----
Compress and decompress data with the ``zstd`` module, which wraps the
one-shot Zstandard API.

Zstandard is a good default when you want compression that is much faster than
XZ while still producing small frames. ``compress`` accepts ``bytes`` or a
UTF-8 ``str``; ``decompress`` always returns ``bytes``.

Requirement
-----------
The libzstd shared library must be available. The build script places it in
``bin/x86_64-linux/zstd``; the wrapper also falls back to the system library.

Run it with::

    ./bin/swalang examples/en/35_zstd_compression.py
"""

import zstd

text = b"Swalang makes systems programming approachable.\n" * 200

packed = zstd.compress(text, level=3)
restored = zstd.decompress(packed)

print(f"original:        {len(text)} bytes")
print(f"compressed:      {len(packed)} bytes")
print(f"compress bound:  {zstd.compress_bound(len(text))} bytes")
print(f"restored:        {len(restored)} bytes")
assert restored == text
print("round-trip: ok")

# Empty input is valid too.
assert zstd.decompress(zstd.compress(b"")) == b""
print("empty input: ok")

print("\nzstd example complete.")
