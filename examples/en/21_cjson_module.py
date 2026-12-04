"""
21 - The cjson Module
=====================

Goal
----
Use the cJSON-backed module for JSON encoding and decoding:

* ``cjson.loads(text)``
* ``cjson.dumps(value, pretty)``
* ``cjson.CJSON_AVAILABLE`` for checking that the native library loaded
* ``cjson.CJSONError`` for parse and serialization failures

Requirement
-----------
The cJSON shared library must be available. If it is missing, the example prints
a clear message instead of crashing.

Run it with::

    ./bin/swalang examples/en/21_cjson_module.py
"""

import cjson

print("--- availability check ---")
print(f"CJSON_AVAILABLE = {cjson.CJSON_AVAILABLE}")

if not cjson.CJSON_AVAILABLE:
    print("cJSON is not available on this system; skipping the demo.")
else:
    print("\n--- decoding ---")
    text = '{"name": "Swalang", "version": 1, "features": ["ffi", "json"], "stable": true}'
    data = cjson.loads(text)

    print(f"name:     {data['name']}")
    print(f"version:  {data['version']}")
    print(f"features: {data['features']}")
    print(f"stable:   {data['stable']}")

    print("\n--- encoding ---")
    payload = {
        "project": "Swalang",
        "active": True,
        "count": 3,
        "items": ["one", "two", "three"],
    }
    encoded = cjson.dumps(payload, True)
    print(encoded)

    # Round-trip the encoded text to prove it is valid.
    decoded = cjson.loads(encoded)
    print(f"round-trip project: {decoded['project']}")
    print(f"round-trip items:   {decoded['items']}")

    print("\n--- error handling ---")
    try:
        cjson.loads('{"broken": }')
    except cjson.CJSONError as error:
        print(f"caught CJSONError: {error}")

print("\ncjson example complete.")
