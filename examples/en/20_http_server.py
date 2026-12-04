"""
20 - HTTP Server
================

Goal
----
Build a small web server with the high-level ``http.Server`` API:

* create a server with ``http.Server(port=...)``
* register routes with the ``@app.route`` decorator
* return HTML strings or dictionaries (dictionaries become JSON)
* register a WebSocket route with ``@app.ws_route``
* send WebSocket messages with ``mongoose.ws_send``

Requirement
-----------
The Mongoose shared library must be available. This example blocks forever while
it serves requests; stop it with Ctrl+C.

Run it with::

    ./bin/swalang examples/en/20_http_server.py

Then open http://localhost:5000/ in a browser.
"""

import http
import mongoose

print("Starting the Swalang HTTP server on port 5000...")

app = http.Server(port=5000)


@app.route("/")
def home(request):
    # Returning a string sends it as the response body.
    return """
    <h1>Welcome to Swalang</h1>
    <p>Try <a href="/api">/api</a> or connect to /ws with a WebSocket client.</p>
    """


@app.route("/api")
def api(request):
    # Returning a dictionary sends a JSON response.
    return {
        "message": "Hello API",
        "method": request.method,
        "query": request.query,
    }


@app.ws_route("/ws")
def websocket_handler(connection, event, message):
    # ``event`` is one of "OPEN", "MSG", or "CLOSE".
    if event == "OPEN":
        print("WebSocket client connected")
        mongoose.ws_send(connection, "Welcome to the Swalang WebSocket server!")
    elif event == "MSG":
        print(f"WebSocket message: {message.data}")
        # Echo the message back to the client.
        mongoose.ws_send(connection, f"Echo: {message.data}")
    elif event == "CLOSE":
        print("WebSocket client disconnected")


# ``run`` enters the server loop and does not return until the process stops.
app.run()
