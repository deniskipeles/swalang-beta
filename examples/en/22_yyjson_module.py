"""
22 - The yyjson Module
======================

Goal
----
Use the high-performance yyjson-backed module:

* ``yyjson.loads(text)``
* ``yyjson.dumps(value, indent=True)``
* working with nested objects and arrays
* round-tripping data to verify the result

Requirement
-----------
The yyjson shared library must be available.

Run it with::

    ./bin/swalang examples/en/22_yyjson_module.py
"""

import yyjson

print("--- decoding ---")

text = """
{
    "project": "Swalang",
    "version": 1.0,
    "fast": true,
    "features": ["ffi", "json", "async"],
    "stats": {
        "benchmark": 99.9,
        "known_bugs": null
    }
}
"""

data = yyjson.loads(text)

print(f"project: {data['project']}")
print(f"version: {data['version']}")
print(f"fast:    {data['fast']}")
print(f"feature: {data['features'][1]}")
print(f"benchmark: {data['stats']['benchmark']}")
print(f"known_bugs: {data['stats']['known_bugs']}")

print("\n--- modifying and encoding ---")

data["features"].append("templates")
data["stats"]["benchmark"] = 100.0

encoded = yyjson.dumps(data, indent=True)
print(encoded)

print("\n--- round-trip check ---")

decoded = yyjson.loads(encoded)
print(f"new feature: {decoded['features'][-1]}")
print(f"new benchmark: {decoded['stats']['benchmark']}")

print("\nyyjson example complete.")
