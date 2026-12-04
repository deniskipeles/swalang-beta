"""
19 - HTTP Client
================

Goal
----
Call a web API with the high-level ``http`` module:

* ``http.get(url)``
* reading ``status_code``
* parsing a JSON response with ``response.json()``
* sending a JSON body with ``http.post(url, json=payload)``
* handling network failures with ``try`` / ``except``

Requirement
-----------
The Mongoose shared library must be available, and the example needs network
access. The public JSONPlaceholder API is used so no authentication is required.

Run it with::

    ./bin/swalang examples/en/19_http_client.py
"""

import http

print("--- GET request ---")

try:
    response = http.get("https://jsonplaceholder.typicode.com/todos/1")
    print(f"status: {response.status_code}")

    # ``json()`` parses the response body into dictionaries and lists.
    data = response.json()
    print(f"title: {data.get('title')}")
    print(f"completed: {data.get('completed')}")
except Exception as error:
    print(f"GET failed: {error}")

print("\n--- POST request ---")

payload = {
    "title": "Hello from Swalang",
    "body": "This JSON was sent by the http module.",
    "userId": 1,
}

try:
    response = http.post(
        "https://jsonplaceholder.typicode.com/posts",
        json=payload,
    )
    print(f"status: {response.status_code}")
    print(f"created object: {response.json()}")
except Exception as error:
    print(f"POST failed: {error}")

print("\nHTTP client example complete.")
