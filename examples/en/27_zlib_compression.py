"""
27 - Compression with zlib
==========================

Goal
----
Compress and decompress bytes with the ``zlib`` module:

* ``zlib.compress(data)``
* ``zlib.decompress(data)``
* ``zlib.crc32(data)``
* verifying a round-trip

The module works with bytes, not text, so strings are encoded first.

Requirement
-----------
The zlib shared library must be available.

Run it with::

    ./bin/swalang examples/en/27_zlib_compression.py
"""

import zlib

print("--- compressing ---")

original = b"Swalang is a lightweight Python-like language. This sentence is repeated to make compression visible. " * 4

compressed = zlib.compress(original)

print(f"original length:   {len(original)} bytes")
print(f"compressed length: {len(compressed)} bytes")

print("\n--- decompressing ---")

restored = zlib.decompress(compressed)
print(f"restored length: {len(restored)} bytes")
print(f"round-trip equal: {restored == original}")

print("\n--- checksum ---")

checksum = zlib.crc32(original)
print(f"crc32: {checksum}")

print("\nzlib example complete.")
