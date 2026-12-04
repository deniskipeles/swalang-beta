"""
25 - Low-Level HTTP Client with Mongoose
=======================================

Goal
----
Connect to an HTTP server with the low-level ``mongoose`` API:

* create a manager
* connect with ``http_connect``
* handle the response in a callback
* use a shared flag to stop the event loop
* free native resources in ``finally``

Run the server in ``24_mongoose_http_server.py`` first, then run this example.

Requirement
-----------
The Mongoose shared library must be available.

Run it with::

    ./bin/swalang examples/en/25_mongoose_http_client.py
"""

import mongoose

# The callback sets this flag so the polling loop knows when to stop.
request_finished = False


def handle_response(connection, event, response):
    global request_finished

    if event == "CONNECT":
        # mg_http_connect only opens the socket. Send the request once the
        # TCP connection is ready.
        mongoose.send(
            connection,
            "GET /api HTTP/1.0\r\nHost: localhost\r\n\r\n",
        )
    elif event == "RESPONSE":
        print("server responded")
        print(f"body: {response.body}")
        request_finished = True
    elif event == "ERROR":
        print(f"connection error: {response}")
        request_finished = True


manager = mongoose.Manager()

try:
    print("connecting to http://localhost:5000/api")
    manager.http_connect("http://localhost:5000/api", handle_response)

    while not request_finished:
        # Give mongoose a short slice of time to make progress.
        manager.poll(100)

    print("request complete")
except Exception as error:
    print(f"request failed: {error}")
finally:
    manager.free()
    print("freed the mongoose manager")
