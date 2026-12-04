"""
34 - LZMA / XZ Compression
=========================

Goal
----
Compress and decompress data with the ``lzma`` module, which wraps liblzma
(XZ Utils).

The example uses a repeated text block so the compression ratio is easy to see.
Both ``compress`` and ``decompress`` accept and return ``bytes``. A ``str``
input is encoded as UTF-8 before compression.

Requirement
-----------
The liblzma shared library must be available. The build script places it in
``bin/x86_64-linux/xz``; the wrapper also falls back to the system library.

Run it with::

    ./bin/swalang examples/en/34_lzma_compression.py
"""

import lzma

text = b"Swalang makes systems programming approachable.\n" * 200

packed = lzma.compress(text, preset=6)
restored = lzma.decompress(packed)

print(f"original:   {len(text)} bytes")
print(f"compressed: {len(packed)} bytes")
print(f"restored:   {len(restored)} bytes")
assert restored == text
print("round-trip: ok")

# Empty input is valid too.
assert lzma.decompress(lzma.compress(b"")) == b""
print("empty input: ok")

print("\nlzma example complete.")
