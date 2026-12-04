"""
28 - Hashing and Encoding with mbedtls
======================================

Goal
----
Use the ``mbedtls`` module for common cryptographic helpers:

* SHA-256 and SHA-512 hashing
* HMAC-SHA256
* Base64 encoding and decoding
* generating random bytes

This example uses the one-shot helper functions, which are the simplest way to
compute a digest. The module also provides streaming ``Hash`` and ``HMAC``
objects for large inputs.

Requirement
-----------
The mbedTLS shared library must be available.

Run it with::

    ./bin/swalang examples/en/28_mbedtls_hashing.py
"""

import mbedtls

message = b"hello world"

print("--- hashing ---")
print(f"sha256: {mbedtls.sha256_hex(message)}")
print(f"sha512: {mbedtls.sha512_hex(message)[:32]}...")

# The streaming API is useful when the data arrives in pieces.
hasher = mbedtls.sha256()
hasher.update(b"hello ")
hasher.update(b"world")
print(f"streaming sha256: {hasher.hexdigest()}")

print("\n--- HMAC ---")
key = b"secret-key"
print(f"hmac-sha256: {mbedtls.hmac_sha256_hex(key, message)}")

print("\n--- Base64 ---")
encoded = mbedtls.b64encode_str(b"Swalang")
print(f"encoded: {encoded}")
print(f"decoded: {mbedtls.b64decode_str(encoded)}")

print("\n--- random bytes ---")
random_value = mbedtls.random_bytes(8)
print(f"length: {len(random_value)}")
print(f"value:  {random_value}")

print("\nmbedtls example complete.")
