"""
24 - Low-Level HTTP Server with Mongoose
========================================

Goal
----
Use the ``mongoose`` module directly when you need control below the high-level
``http.Server`` API:

* create a ``mongoose.Manager``
* listen on a URL with ``http_listen``
* receive a callback for every HTTP message
* send a response with ``mongoose.http_reply``
* drive the event loop with ``poll``

This example blocks forever. Stop it with Ctrl+C. The manager is freed in a
``finally`` block so the native resources are released on exit.

Requirement
-----------
The Mongoose shared library must be available.

Run it with::

    ./bin/swalang examples/en/24_mongoose_http_server.py
"""

import mongoose


def handle_request(connection, event, request):
    if event != "HTTP_REQUEST":
        return None

    print(f"received {request.method} {request.uri}")

    if request.method == "POST":
        print(f"body: {request.body}")
        body = f"Success! You posted: {request.body}"
    else:
        body = f"<h1>Hello!</h1><p>You visited: {request.uri}</p>"

    # The headers string must include the trailing CRLF sequence.
    mongoose.http_reply(
        connection,
        200,
        "Content-Type: text/html\r\n",
        body,
    )


manager = mongoose.Manager()

try:
    manager.http_listen("http://0.0.0.0:5000", handle_request)
    print("listening on http://0.0.0.0:5000 (Ctrl+C to stop)")

    while True:
        # ``poll`` processes network events for up to 1000 ms.
        manager.poll(1000)
except Exception as error:
    print(f"server stopped: {error}")
finally:
    manager.free()
    print("freed the mongoose manager")
