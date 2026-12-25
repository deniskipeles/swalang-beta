"""
Production-ready HTTP + WebSocket server framework for Swalang.

Features:
  - Parameterised routing      /users/:id  /posts/:id/comments/:cid
  - Wildcard routes            /static/*
  - HTTP method filtering      GET, POST, PUT, PATCH, DELETE, ...
  - Before/after hooks         (middleware chain)
  - Custom error handlers      @app.error_handler(404)
  - Static file directories    app.static('/assets', './public')
  - WebSocket support          @app.ws_route('/ws')
  - WebSocket broadcast        app.broadcast('/ws', 'hello everyone')
  - HTTPS/WSS                  app.run(tls_cert=..., tls_key=...)
  - Route groups               app.group('/api/v1')
  - Cookie helpers             Request.cookies, Response.set_cookie()
  - Query string parsing       Request.args  (dict)
  - JSON body parsing          Request.json()
  - Structured Response        Response.json() / .html() / .redirect() / ...
  - HttpError                  raise HttpError(403, 'Forbidden')

Example
-------
    app = Server(port=8080)

    @app.route('/')
    def index(req):
        return Response.html('<h1>Hello, world!</h1>')

    @app.get('/users/:id')
    def get_user(req):
        uid = req.params['id']
        return Response.json({'id': uid, 'name': 'Alice'})

    @app.post('/users')
    def create_user(req):
        body = req.json()
        # ... persist ...
        return Response.json({'created': True}, status=201)

    @app.error_handler(404)
    def not_found(req):
        return Response.html('<h1>404 — Not Found</h1>', status=404)

    @app.ws_route('/chat')
    def chat_ws(conn, event, data):
        if event == 'MSG':
            app.broadcast('/chat', data.data)   # echo to everyone

    app.static('/static', './public')
    app.run()                                    # HTTP on port 8080
    # app.run(tls_cert='server.crt', tls_key='server.key')  # HTTPS
"""

leta mongoose
leta json kama jsonlib

# ==============================================================================
#  URL / Query String / Cookie Utilities
# ==============================================================================

fafanua parse_qs(query_str):
    """
    Parse a URL query string into a dict.
    Repeated keys become lists.

    '?name=alice&age=30&tag=x&tag=y'
        → {'name': 'alice', 'age': '30', 'tag': ['x', 'y']}
    """
    result = {}
    ikiwa sio query_str:
        rudisha result

    src = query_str
    ikiwa src.startswith("?"):
        src = src[1:]

    kwa pair katika src.gawa("&"):
        ikiwa sio pair:
            endelea
        ikiwa "=" katika pair:
            idx = pair.find("=")
            key = mongoose.url_decode(pair[:idx])
            val = mongoose.url_decode(pair[idx + 1:])
        ingine:
            key = mongoose.url_decode(pair)
            val = ""

        ikiwa key katika result:
            existing = result[key]
            ikiwa ni_sampuli(existing, orodha):
                existing.append(val)
            ingine:
                result[key] = [existing, val]
        ingine:
            result[key] = val

    rudisha result


fafanua parse_cookies(cookie_header):
    """
    Parse the value of a Cookie header into a dict.
    'session=abc; user=alice' → {'session': 'abc', 'user': 'alice'}
    """
    cookies = {}
    ikiwa sio cookie_header:
        rudisha cookies
    kwa part katika cookie_header.gawa(";"):
        part = part.strip()
        ikiwa "=" katika part:
            idx   = part.find("=")
            name  = part[:idx].strip()
            value = part[idx + 1:].strip()
            ikiwa name:
                cookies[name] = value
    rudisha cookies


fafanua _build_set_cookie(name, value, max_age=Tupu, path="/", domain=Tupu, http_only=Kweli, secure=Uongo, same_site="Lax"):
    """Build a Set-Cookie header value string."""
    parts = [umbiza_maneno("{name}={value}")]
    ikiwa path:
        parts.append(umbiza_maneno("Path={path}"))
    ikiwa domain:
        parts.append(umbiza_maneno("Domain={domain}"))
    ikiwa max_age ni sio Tupu:
        parts.append(umbiza_maneno("Max-Age={max_age}"))
    ikiwa secure:
        parts.append("Secure")
    ikiwa http_only:
        parts.append("HttpOnly")
    ikiwa same_site:
        parts.append(umbiza_maneno("SameSite={same_site}"))
    rudisha "; ".join(parts)

# ==============================================================================
#  Response
# ==============================================================================

ainisha Response:
    """
    A complete HTTP response.

    Create via factory methods or directly:
        Response("Hello", 200, {"X-Custom": "val"})
        Response.json({"ok": True})
        Response.html("<h1>Hi</h1>")
        Response.redirect("/new-path")
        Response.error("Forbidden", 403)
    """

    fafanua __anza__(nafsi, body="", status=200, headers=Tupu):
        nafsi.body    = body
        nafsi.status  = status
        nafsi.headers = headers ikiwa headers ni sio Tupu ingine {}

    # ---- factory methods ------------------------------------------------

    @mbinu_tuli
    fafanua json(data, status=200, headers=Tupu):
        h = {"Content-Type": "application/json; charset=utf-8"}
        ikiwa headers:
            kwa k katika headers:
                h[k] = headers[k]
        rudisha Response(jsonlib.dumps(data), status, h)

    @mbinu_tuli
    fafanua html(content, status=200, headers=Tupu):
        h = {"Content-Type": "text/html; charset=utf-8"}
        ikiwa headers:
            kwa k katika headers:
                h[k] = headers[k]
        rudisha Response(content, status, h)

    @mbinu_tuli
    fafanua text(content, status=200, headers=Tupu):
        h = {"Content-Type": "text/plain; charset=utf-8"}
        ikiwa headers:
            kwa k katika headers:
                h[k] = headers[k]
        rudisha Response(content, status, h)

    @mbinu_tuli
    fafanua redirect(location, status=302):
        """HTTP redirect (301 permanent, 302 temporary, etc.)."""
        rudisha Response("", status, {"Location": location})

    @mbinu_tuli
    fafanua empty(status=204):
        """No-Content or similar empty response."""
        rudisha Response("", status, {})

    @mbinu_tuli
    fafanua error(message="Internal Server Error", status=500):
        rudisha Response(message, status, {"Content-Type": "text/plain; charset=utf-8"})

    @mbinu_tuli
    fafanua bytes(data, content_type="application/octet-stream", status=200):
        rudisha Response(data, status, {"Content-Type": content_type})

    # ---- cookie helper --------------------------------------------------

    fafanua set_cookie(nafsi, name, value, max_age=Tupu, path="/", domain=Tupu, http_only=Kweli, secure=Uongo, same_site="Lax"):
        """Attach a Set-Cookie header. Returns self for chaining."""
        nafsi.headers["Set-Cookie"] = _build_set_cookie(name, value, max_age=max_age, path=path, domain=domain, http_only=http_only, secure=secure, same_site=same_site)
        rudisha nafsi

    fafanua delete_cookie(nafsi, name, path="/"):
        """Expire a cookie immediately."""
        nafsi.headers["Set-Cookie"] = _build_set_cookie(name, "", max_age=0, path=path, http_only=Kweli)
        rudisha nafsi

    # ---- internal -------------------------------------------------------

    fafanua _headers_str(nafsi):
        parts = []
        kwa k katika nafsi.headers:
            parts.append(umbiza_maneno("{k}: {nafsi.headers[k]}\r\n"))
        rudisha "".join(parts)

# ==============================================================================
#  URL Route Pattern Matching
# ==============================================================================

ainisha _RoutePattern:
    """
    Match URL paths and extract named parameters.

    Syntax:
      /users/:id                → params['id']
      /posts/:pid/comments/:cid → params['pid'], params['cid']
      /files/*                  → params['*'] = remaining path
      /exact/path               → exact match only

    Method filtering: pass methods=['GET', 'POST'] to restrict.
    An empty methods list matches any method.
    """

    fafanua __anza__(nafsi, pattern, methods=Tupu):
        nafsi.raw_pattern = pattern
        nafsi.methods     = []
        ikiwa methods:
            kwa m katika methods:
                nafsi.methods.append(m.upper())
        # Normalise: strip trailing slash except for root
        p = pattern
        ikiwa p != "/" na p.endswith("/"):
            p = p[:-1]
        nafsi._parts       = p.gawa("/")
        nafsi._has_wildcard = "*" katika nafsi._parts

    fafanua match(nafsi, url, method="GET"):
        """
        Returns (True, params_dict) on match, (False, {}) otherwise.
        url may include a query string — it is stripped before matching.
        """
        ikiwa nafsi.methods na method.upper() sio katika nafsi.methods:
            rudisha (Uongo, {})

        # Strip query string
        path = url.gawa("?")[0]
        # Normalise trailing slash
        ikiwa path != "/" na path.endswith("/"):
            path = path[:-1]

        url_parts = path.gawa("/")
        pat_parts = nafsi._parts
        params    = {}

        ikiwa nafsi._has_wildcard:
            wc_idx = pat_parts.index("*")
            ikiwa urefu(url_parts) < wc_idx:
                rudisha (Uongo, {})
            kwa i katika pengo(wc_idx):
                pp = pat_parts[i]
                up = url_parts[i] ikiwa i < urefu(url_parts) ingine ""
                ikiwa pp.startswith(":"):
                    params[pp[1:]] = up
                ikiwaingine pp != up:
                    rudisha (Uongo, {})
            # Collect wildcard tail
            params["*"] = "/".join(url_parts[wc_idx:])
            rudisha (Kweli, params)

        ikiwa urefu(pat_parts) != urefu(url_parts):
            rudisha (Uongo, {})

        kwa i katika pengo(urefu(pat_parts)):
            pp = pat_parts[i]
            up = url_parts[i]
            ikiwa pp.startswith(":"):
                params[pp[1:]] = up
            ikiwaingine pp != up:
                rudisha (Uongo, {})

        rudisha (Kweli, params)

# ==============================================================================
#  Request
# ==============================================================================

ainisha Request:
    """
    A parsed HTTP request.

    Attributes:
      method   — 'GET', 'POST', etc.
      path     — URI without query string, e.g. '/users/42'
      url      — full URI including query, e.g. '/users/42?verbose=1'
      query    — raw query string, e.g. 'verbose=1'
      args     — parsed query dict (lazy), e.g. {'verbose': '1'}
      headers  — lowercase-keyed dict of HTTP headers
      cookies  — parsed Cookie header (lazy dict)
      params   — URL parameter dict populated by the router, e.g. {'id': '42'}
      text     — request body as str
      content  — request body as bytes
    """

    fafanua __anza__(nafsi, msg, params=Tupu):
        nafsi.method  = msg.method
        nafsi.path    = msg.uri.gawa("?")[0]
        nafsi.url     = msg.uri
        nafsi.query   = msg.query
        nafsi.headers = msg.get_headers()
        nafsi.text    = msg.body
        nafsi.content = msg.body_bytes
        nafsi.params  = params ikiwa params ni sio Tupu ingine {}
        nafsi._msg    = msg
        nafsi._args   = Tupu
        nafsi._cookies = Tupu

    # ---- body helpers ---------------------------------------------------

    fafanua json(nafsi):
        """Deserialise the request body as JSON. Returns None if empty."""
        ikiwa sio nafsi.text:
            rudisha Tupu
        jaribu:
            rudisha jsonlib.loads(nafsi.text)
        isipokuwa jsonlib.JSONDecodeError kama error:
            ibua HttpError(400, umbiza_maneno("Invalid JSON body: {error}"))

    fafanua form(nafsi):
        """
        Parse application/x-www-form-urlencoded body into a dict.
        Returns {} if the body is empty or wrong content-type.
        """
        ikiwa sio nafsi.text:
            rudisha {}
        rudisha parse_qs(nafsi.text)

    fafanua get_var(nafsi, name):
        """
        Shorthand: look up `name` in args first, then form body.
        Returns '' if not found.
        """
        val = nafsi.args.get(name, "")
        ikiwa sio val:
            val = nafsi.form().get(name, "")
        rudisha val

    # ---- lazy properties ------------------------------------------------

    @sifa
    fafanua args(nafsi):
        """Parsed query string dict (computed once per request)."""
        ikiwa nafsi._args ni Tupu:
            nafsi._args = parse_qs(nafsi.query)
        rudisha nafsi._args

    @sifa
    fafanua cookies(nafsi):
        """Parsed Cookie header dict (computed once per request)."""
        ikiwa nafsi._cookies ni Tupu:
            nafsi._cookies = parse_cookies(nafsi.headers.get("cookie", ""))
        rudisha nafsi._cookies

    # ---- content-type helpers -------------------------------------------

    fafanua is_json(nafsi):
        ct = nafsi.headers.get("content-type", "")
        rudisha "application/json" katika ct

    fafanua is_form(nafsi):
        ct = nafsi.headers.get("content-type", "")
        rudisha "application/x-www-form-urlencoded" katika ct

    fafanua is_multipart(nafsi):
        ct = nafsi.headers.get("content-type", "")
        rudisha "multipart/form-data" katika ct

    fafanua is_websocket_upgrade(nafsi):
        rudisha nafsi.headers.get("upgrade", "").lower() == "websocket"

    fafanua header(nafsi, name, default=""):
        """Case-insensitive header lookup."""
        rudisha nafsi.headers.get(name.lower(), default)

# ==============================================================================
#  HttpError — raise from a route handler to send a structured error
# ==============================================================================

ainisha HttpError(Isipokuwa):
    """
    Raise from a route handler to respond with a specific HTTP error code.

    Usage:
        raise HttpError(403, 'Forbidden')
        raise HttpError(404)
    """
    fafanua __anza__(nafsi, status_code, message=""):
        nafsi.status_code = status_code
        nafsi.message = message ikiwa message ingine maneno(status_code)
        bora().__anza__(nafsi.message)

# ==============================================================================
#  Internal: Route Entry and Static Mount
# ==============================================================================

ainisha _Route:
    fafanua __anza__(nafsi, pattern_str, handler, methods=Tupu):
        nafsi.pattern = _RoutePattern(pattern_str, methods)
        nafsi.handler = handler

ainisha _StaticMount:
    fafanua __anza__(nafsi, url_prefix, dir_path, extra_headers="", mime_types="", page404=""):
        nafsi.url_prefix    = url_prefix
        nafsi.dir_path      = dir_path
        nafsi.extra_headers = extra_headers
        nafsi.mime_types    = mime_types
        nafsi.page404       = page404

# ==============================================================================
#  HTTP Client
# ==============================================================================

ainisha ClientResponse:
    """An HTTP response returned by the client helpers."""

    fafanua __anza__(nafsi, status_code, headers, body, url=""):
        nafsi.status_code = status_code
        nafsi.headers = headers ikiwa headers ni sio Tupu ingine {}
        nafsi.body = body ikiwa body ni sio Tupu ingine b""
        nafsi.url = url

        ikiwa ni_sampuli(nafsi.body, baiti):
            jaribu:
                nafsi.text = nafsi.body.decode('utf-8')
            isipokuwa Isipokuwa:
                nafsi.text = ""
        ingine:
            nafsi.text = nafsi.body

        nafsi.content = nafsi.body ikiwa ni_sampuli(nafsi.body, baiti) ingine nafsi.body.encode('utf-8')

    @sifa
    fafanua ok(nafsi):
        rudisha nafsi.status_code >= 200 na nafsi.status_code < 400

    fafanua header(nafsi, name, default=""):
        target = name.lower()
        kwa key katika nafsi.headers:
            ikiwa key.lower() == target:
                rudisha nafsi.headers[key]
        rudisha default

    fafanua json(nafsi):
        ikiwa sio nafsi.body:
            rudisha Tupu
        rudisha jsonlib.loads(nafsi.content)

    fafanua raise_for_status(nafsi):
        ikiwa nafsi.status_code >= 400:
            ibua HttpError(nafsi.status_code, nafsi.text)
        rudisha nafsi


fafanua _split_url(url):
    scheme = "http"
    rest = url
    ikiwa "://" katika url:
        marker = url.find("://")
        scheme = url[:marker]
        rest = url[marker + 3:]

    query = ""
    ikiwa "?" katika rest:
        qmark = rest.find("?")
        query = rest[qmark + 1:]
        rest = rest[:qmark]

    host = rest
    path = "/"
    ikiwa "/" katika rest:
        slash = rest.find("/")
        host = rest[:slash]
        path = rest[slash:]

    ikiwa query:
        path = path + "?" + query
    rudisha scheme, host, path


fafanua _header_lookup(headers, name):
    ikiwa sio headers:
        rudisha Tupu
    target = name.lower()
    kwa key katika headers:
        ikiwa key.lower() == target:
            rudisha headers[key]
    rudisha Tupu


fafanua _body_value(data):
    ikiwa data ni Tupu:
        rudisha ""
    ikiwa ni_sampuli(data, baiti):
        rudisha data
    ikiwa ni_sampuli(data, maneno):
        rudisha data
    rudisha maneno(data)


fafanua _body_length(body):
    ikiwa ni_sampuli(body, maneno):
        rudisha urefu(body.encode('utf-8'))
    rudisha urefu(body)


fafanua _parse_status(message):
    raw = message.uri.strip()
    ikiwa sio raw:
        rudisha 0
    token = raw.gawa(" ")[0]
    jaribu:
        rudisha nambakamili(token)
    isipokuwa Isipokuwa:
        rudisha 0


fafanua request(method, url, headers=Tupu, data=Tupu, json=Tupu, timeout=10.0):
    method = method.upper()
    mgr = mongoose.Manager()
    resp_data = {"status": 0, "headers": {}, "body": b"", "done": Uongo, "error": Tupu}

    scheme, host, path = _split_url(url)
    user_content_type = _header_lookup(headers, "Content-Type")

    fafanua handler(conn, ev, ev_data):
        ikiwa ev == "CONNECT":
            req_lines = [
                umbiza_maneno("{method} {path} HTTP/1.1"),
                umbiza_maneno("Host: {host}"),
                "Accept: */*",
                "Connection: close",
                "User-Agent: Swalang-HTTP/1.0",
            ]

            body_data = ""
            has_body = data ni sio Tupu au json ni sio Tupu
            ikiwa json ni sio Tupu:
                body_data = jsonlib.dumps(json)
                ikiwa user_content_type ni Tupu:
                    req_lines.append("Content-Type: application/json")
            ikiwaingine data ni sio Tupu:
                body_data = _body_value(data)
                ikiwa user_content_type ni Tupu na ni_sampuli(body_data, maneno):
                    req_lines.append("Content-Type: text/plain; charset=utf-8")

            ikiwa has_body:
                req_lines.append(umbiza_maneno("Content-Length: {_body_length(body_data)}"))

            ikiwa headers:
                kwa key katika headers:
                    lower = key.lower()
                    ikiwa lower == "content-length":
                        endelea
                    ikiwa lower == "content-type" na has_body:
                        endelea
                    req_lines.append(umbiza_maneno("{key}: {headers[key]}"))

            req_lines.append("")
            req_lines.append(body_data)
            mongoose.tuma(conn, "\r\n".join(req_lines))

        ikiwaingine ev == "RESPONSE":
            resp_data["status"] = _parse_status(ev_data)
            resp_data["headers"] = ev_data.get_headers()
            resp_data["body"] = ev_data.body_bytes
            resp_data["done"] = Kweli

        ikiwaingine ev == "ERROR":
            resp_data["error"] = ev_data
            resp_data["done"] = Kweli

        ikiwaingine ev == "CLOSE":
            resp_data["done"] = Kweli

    jaribu:
        mgr.http_connect(url, handler)
        leta time
        start_time = time.time()
        wakati sio resp_data["done"]:
            mgr.poll(50)
            ikiwa time.time() - start_time > timeout:
                resp_data["error"] = "Timeout"
                vunja
    mwishowe:
        mgr.free()

    ikiwa resp_data["error"]:
        ibua HttpError(500, umbiza_maneno("Request failed: {resp_data['error']}"))
    ikiwa resp_data["status"] == 0:
        ibua HttpError(500, "Connection closed before an HTTP response was received")

    rudisha ClientResponse(resp_data["status"], resp_data["headers"], resp_data["body"], url)

fafanua get(url, headers=Tupu, timeout=10.0):
    rudisha request("GET", url, headers=headers, timeout=timeout)

fafanua post(url, data=Tupu, json=Tupu, headers=Tupu, timeout=10.0):
    rudisha request("POST", url, headers=headers, data=data, json=json, timeout=timeout)

fafanua put(url, data=Tupu, json=Tupu, headers=Tupu, timeout=10.0):
    rudisha request("PUT", url, headers=headers, data=data, json=json, timeout=timeout)

fafanua patch(url, data=Tupu, json=Tupu, headers=Tupu, timeout=10.0):
    rudisha request("PATCH", url, headers=headers, data=data, json=json, timeout=timeout)

fafanua delete(url, headers=Tupu, timeout=10.0):
    rudisha request("DELETE", url, headers=headers, timeout=timeout)

fafanua head(url, headers=Tupu, timeout=10.0):
    rudisha request("HEAD", url, headers=headers, timeout=timeout)

fafanua options(url, headers=Tupu, timeout=10.0):
    rudisha request("OPTIONS", url, headers=headers, timeout=timeout)

sambamba fafanua async_get(url, headers=Tupu, timeout=10.0):
    mgr = mongoose.Manager()
    resp_data = {"status": 0, "headers": {}, "body": b"", "done": Uongo, "error": Tupu}
    scheme, host, path = _split_url(url)

    fafanua handler(conn, ev, ev_data):
        ikiwa ev == "CONNECT":
            req_lines = [
                umbiza_maneno("GET {path} HTTP/1.1"),
                umbiza_maneno("Host: {host}"),
                "Accept: */*",
                "Connection: close",
                "User-Agent: Swalang-HTTP/1.0",
            ]
            ikiwa headers:
                kwa key katika headers:
                    ikiwa key.lower() != "content-length":
                        req_lines.append(umbiza_maneno("{key}: {headers[key]}"))
            req_lines.append("")
            req_lines.append("")
            mongoose.tuma(conn, "\r\n".join(req_lines))

        ikiwaingine ev == "RESPONSE":
            resp_data["status"] = _parse_status(ev_data)
            resp_data["headers"] = ev_data.get_headers()
            resp_data["body"] = ev_data.body_bytes
            resp_data["done"] = Kweli

        ikiwaingine ev == "CLOSE":
            resp_data["done"] = Kweli

        ikiwaingine ev == "ERROR":
            resp_data["error"] = "Connection failed (DNS or network)"
            resp_data["done"] = Kweli

    jaribu:
        mgr.http_connect(url, handler)
        leta asyncio
        leta time
        start_time = time.time()
        wakati sio resp_data["done"]:
            mgr.poll(0)
            subiri asyncio.sleep(0.01)
            ikiwa time.time() - start_time > timeout:
                resp_data["error"] = "Timeout"
                vunja
    mwishowe:
        mgr.free()

    ikiwa resp_data["error"]:
        ibua HttpError(500, umbiza_maneno("Request failed: {resp_data['error']}"))
    ikiwa resp_data["status"] == 0:
        ibua HttpError(500, "Connection closed before an HTTP response was received")
    rudisha ClientResponse(resp_data["status"], resp_data["headers"], resp_data["body"], url)

# ==============================================================================
#  WebSocket Connection Registry
# ==============================================================================

ainisha _WsRegistry:
    """
    Tracks live WebSocket connections grouped by route path.
    Used for broadcasting.
    """

    fafanua __anza__(nafsi):
        nafsi._by_path = {}     # path → { conn_key → conn_ptr }
        nafsi._to_path = {}     # conn_key → path

    fafanua add(nafsi, path, conn_key, conn_ptr):
        ikiwa path sio katika nafsi._by_path:
            nafsi._by_path[path] = {}
        nafsi._by_path[path][conn_key] = conn_ptr
        nafsi._to_path[conn_key] = path

    fafanua remove(nafsi, conn_key):
        path = nafsi._to_path.get(conn_key)
        ikiwa path:
            ikiwa path katika nafsi._by_path na conn_key katika nafsi._by_path[path]:
                futa nafsi._by_path[path][conn_key]
            futa nafsi._to_path[conn_key]

    fafanua path_of(nafsi, conn_key):
        rudisha nafsi._to_path.get(conn_key)

    fafanua conns_on(nafsi, path):
        """Return dict of conn_key → conn_ptr for a given WS path."""
        rudisha nafsi._by_path.get(path, {})

    fafanua count(nafsi, path):
        rudisha urefu(nafsi._by_path.get(path, {}))

# ==============================================================================
#  Route Group (prefix helper)
# ==============================================================================

ainisha _RouteGroup:
    """
    Temporarily sets a URL prefix on the server so decorators use it.

    Usage (if Swalang supports 'with'):
        with app.group('/api/v1') as api:
            @api.get('/users')
            def users(req): ...

    Usage (without 'with'):
        api = app.group('/api/v1')
        api.__enter__()
        @app.get('/users')
        def users(req): ...
        api.__exit__(None, None, None)
    """

    fafanua __anza__(nafsi, server, prefix):
        nafsi._server     = server
        nafsi._prefix     = prefix
        nafsi._saved      = ""

    fafanua __ingia__(nafsi):
        nafsi._saved = nafsi._server._prefix
        nafsi._server._prefix = nafsi._saved + nafsi._prefix
        rudisha nafsi._server

    fafanua __toka__(nafsi, exc_type, exc_val, exc_tb):
        nafsi._server._prefix = nafsi._saved
        rudisha Uongo

# ==============================================================================
#  Response Coercion
# ==============================================================================

fafanua _coerce(result):
    """
    Convert any value returned by a route handler into a Response.

    Supported return values:
      str                      → 200 text/html
      dict                     → 200 application/json
      Response                 → used as-is
      (body, int)              → body with given status code
      (body, dict)             → body with additional headers dict
      (body, int, dict)        → all three
      bytes                    → 200 application/octet-stream
      anything else            → str(result) as text/plain
    """
    ikiwa ni_sampuli(result, Response):
        rudisha result

    ikiwa ni_sampuli(result, maneno):
        rudisha Response.html(result)

    ikiwa ni_sampuli(result, kamusi) au ni_sampuli(result, orodha):
        rudisha Response.json(result)

    ikiwa ni_sampuli(result, baiti):
        rudisha Response.bytes(result)

    ikiwa ni_sampuli(result, safu):
        n = urefu(result)
        ikiwa n == 2:
            body, second = result[0], result[1]
            ikiwa ni_sampuli(second, nambakamili):
                ikiwa ni_sampuli(body, kamusi):
                    rudisha Response.json(body, status=second)
                rudisha Response.html(maneno(body), status=second)
            ikiwa ni_sampuli(second, kamusi):
                ikiwa ni_sampuli(body, kamusi):
                    r = Response.json(body)
                ingine:
                    r = Response.html(maneno(body))
                kwa k katika second:
                    r.headers[k] = second[k]
                rudisha r
        ikiwa n == 3:
            body, status, extra_headers = result[0], result[1], result[2]
            ikiwa ni_sampuli(body, kamusi):
                r = Response.json(body, status=status)
            ingine:
                r = Response.html(maneno(body), status=status)
            ikiwa ni_sampuli(extra_headers, kamusi):
                kwa k katika extra_headers:
                    r.headers[k] = extra_headers[k]
            rudisha r

    rudisha Response.text(maneno(result))

# ==============================================================================
#  Server
# ==============================================================================

ainisha Server:
    """
    Production-ready HTTP + WebSocket server.
    See module docstring for usage examples.
    """

    fafanua __anza__(nafsi, host="0.0.0.0", port=8000):
        nafsi.host    = host
        nafsi.port    = port
        nafsi._mgr    = Tupu
        nafsi._prefix = ""          # current route prefix (for group())

        nafsi._routes          = []  # list of _Route
        nafsi._ws_routes       = {}  # path → handler
        nafsi._static_mounts   = []  # list of _StaticMount
        nafsi._before_hooks    = []  # list of callables(req) → Response or None
        nafsi._after_hooks     = []  # list of callables(req, resp) → Response
        nafsi._error_handlers  = {}  # int status → callable(req) → Response
        nafsi._ws_registry     = _WsRegistry()
        nafsi._running         = Uongo

    # ------------------------------------------------------------------
    # Route decorators
    # ------------------------------------------------------------------

    fafanua route(nafsi, path, methods=Tupu):
        """Register a route handler for one or more HTTP methods."""
        full = nafsi._prefix + path
        fafanua decorator(handler):
            nafsi._routes.append(_Route(full, handler, methods))
            rudisha handler
        rudisha decorator

    fafanua get(nafsi, path):
        """Register a GET-only route."""
        rudisha nafsi.route(path, methods=["GET"])

    fafanua post(nafsi, path):
        """Register a POST-only route."""
        rudisha nafsi.route(path, methods=["POST"])

    fafanua put(nafsi, path):
        """Register a PUT-only route."""
        rudisha nafsi.route(path, methods=["PUT"])

    fafanua patch(nafsi, path):
        """Register a PATCH-only route."""
        rudisha nafsi.route(path, methods=["PATCH"])

    fafanua delete(nafsi, path):
        """Register a DELETE-only route."""
        rudisha nafsi.route(path, methods=["DELETE"])

    fafanua ws_route(nafsi, path):
        """
        Register a WebSocket route handler.

        handler(conn_ptr, event, data) where event is one of:
          'OPEN'  — data is the initial Request (for headers/cookies)
          'MSG'   — data is mongoose.WsMessage
          'CLOSE' — data is None
        """
        full = nafsi._prefix + path
        fafanua decorator(handler):
            nafsi._ws_routes[full] = handler
            rudisha handler
        rudisha decorator

    fafanua error_handler(nafsi, status_code):
        """Register a custom handler for a given HTTP error status code."""
        fafanua decorator(handler):
            nafsi._error_handlers[status_code] = handler
            rudisha handler
        rudisha decorator

    # ------------------------------------------------------------------
    # Middleware / hooks
    # ------------------------------------------------------------------

    fafanua before_request(nafsi, func):
        """
        Register a function to run before every HTTP request.
        Return a Response to short-circuit (e.g. for auth checks).
        Return None to pass through to the route handler.

        Example:
            @app.before_request
            def require_auth(req):
                if not req.header('Authorization'):
                    raise HttpError(401, 'Unauthorized')
        """
        nafsi._before_hooks.append(func)
        rudisha func

    fafanua after_request(nafsi, func):
        """
        Register a function to run after every HTTP response is built,
        before it is sent.  Must return the (possibly modified) Response.

        Example:
            @app.after_request
            def add_cors(req, resp):
                resp.headers['Access-Control-Allow-Origin'] = '*'
                return resp
        """
        nafsi._after_hooks.append(func)
        rudisha func

    # ------------------------------------------------------------------
    # Static file serving
    # ------------------------------------------------------------------

    fafanua static(nafsi, url_prefix, dir_path, extra_headers="", mime_types="", page404=""):
        """
        Serve static files from `dir_path` for any request whose path
        starts with `url_prefix`.

        extra_headers — appended to every file response
        mime_types    — extra MIME overrides: "ext=type,ext2=type2"
        page404       — relative path inside dir_path for 404 responses
        """
        nafsi._static_mounts.append(_StaticMount(url_prefix, dir_path, extra_headers=extra_headers, mime_types=mime_types, page404=page404))

    # ------------------------------------------------------------------
    # Route groups
    # ------------------------------------------------------------------

    fafanua group(nafsi, prefix):
        """
        Return a context manager that prefixes all routes registered
        inside its body.

        Usage (with 'with'):
            with app.group('/api/v1') as api:
                @api.get('/users')
                def users(req): ...

        Usage (without 'with'):
            g = app.group('/api/v1')
            g.__enter__()
            @app.get('/users')
            def users(req): ...
            g.__exit__(None, None, None)
        """
        rudisha _RouteGroup(nafsi, prefix)

    # ------------------------------------------------------------------
    # WebSocket utilities
    # ------------------------------------------------------------------

    fafanua broadcast(nafsi, path, data, op=mongoose.WEBSOCKET_OP_TEXT):
        """
        Send `data` to every active WebSocket client on `path`.
        Dead connections are silently skipped.
        """
        conns = nafsi._ws_registry.conns_on(path)
        kwa conn_key katika conns:
            conn_ptr = conns[conn_key]
            jaribu:
                mongoose.ws_send(conn_ptr, data, op)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [server] broadcast error on {conn_key}: {e}"))

    fafanua ws_count(nafsi, path):
        """Return the number of connected WebSocket clients on `path`."""
        rudisha nafsi._ws_registry.hesabu(path)

    fafanua ws_send(nafsi, conn_ptr, data, op=mongoose.WEBSOCKET_OP_TEXT):
        """Send to a single WebSocket connection."""
        mongoose.ws_send(conn_ptr, data, op)

    # ------------------------------------------------------------------
    # Internal dispatch
    # ------------------------------------------------------------------

    fafanua _send_response(nafsi, conn_ptr, req, resp):
        """Apply after-hooks and transmit the response."""
        kwa hook katika nafsi._after_hooks:
            jaribu:
                resp = hook(req, resp)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [server] after_request hook error: {e}"))

        mongoose.http_reply(conn_ptr, resp.status, resp._headers_str(), resp.body)

    fafanua _send_error(nafsi, conn_ptr, req, status_code, message=""):
        """Send an error response, using a custom handler if registered."""
        ikiwa status_code katika nafsi._error_handlers:
            jaribu:
                resp = nafsi._error_handlers[status_code](req)
                nafsi._send_response(conn_ptr, req, resp)
                rudisha Tupu
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [server] error handler ({status_code}) raised: {e}"))

        default_msg = message ikiwa message ingine maneno(status_code)
        mongoose.http_reply(conn_ptr, status_code, "Content-Type: text/plain; charset=utf-8\r\n", default_msg)

    fafanua _dispatch_http(nafsi, conn_ptr, raw_msg):
        req = Request(raw_msg)

        # before_request middleware
        kwa hook katika nafsi._before_hooks:
            jaribu:
                early = hook(req)
                ikiwa early ni sio Tupu:
                    resp = _coerce(early)
                    nafsi._send_response(conn_ptr, req, resp)
                    rudisha Tupu
            isipokuwa HttpError kama e:
                nafsi._send_error(conn_ptr, req, e.status_code, e.message)
                rudisha Tupu
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [server] before_request hook error: {e}"))
                nafsi._send_error(conn_ptr, req, 500, umbiza_maneno("Middleware error: {e}"))
                rudisha Tupu

        # Static file mounts (checked before dynamic routes)
        kwa mount katika nafsi._static_mounts:
            ikiwa req.path.startswith(mount.url_prefix):
                mongoose.http_serve_dir(conn_ptr, raw_msg, mount.dir_path, extra_headers=mount.extra_headers, mime_types=mount.mime_types, page404=mount.page404, url_prefix=mount.url_prefix)
                rudisha Tupu

        # Dynamic routes (first match wins)
        kwa route katika nafsi._routes:
            matched, params = route.pattern.match(req.url, req.method)
            ikiwa matched:
                req.params = params
                jaribu:
                    result = route.handler(req)
                    resp   = _coerce(result)
                    nafsi._send_response(conn_ptr, req, resp)
                isipokuwa HttpError kama e:
                    nafsi._send_error(conn_ptr, req, e.status_code, e.message)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("🔥 [server] route handler error: {e}"))
                    nafsi._send_error(conn_ptr, req, 500, umbiza_maneno("Internal Server Error: {e}"))
                rudisha Tupu

        # 404
        nafsi._send_error(conn_ptr, req, 404, umbiza_maneno("Not Found: {req.path}"))

    fafanua _dispatch_ws_upgrade(nafsi, conn_ptr, raw_msg):
        req = Request(raw_msg)
        kwa ws_path katika nafsi._ws_routes:
            matched, params = _RoutePattern(ws_path).match(req.url)
            ikiwa matched:
                req.params = params
                handler   = nafsi._ws_routes[ws_path]
                conn_key  = maneno(conn_ptr)
                mongoose.ws_upgrade(conn_ptr, raw_msg, "")
                nafsi._ws_registry.add(ws_path, conn_key, conn_ptr)
                jaribu:
                    handler(conn_ptr, "OPEN", req)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("🔥 [server] WS OPEN handler error: {e}"))
                rudisha Tupu
        # No WS route matched
        mongoose.http_reply(conn_ptr, 404, "", "WebSocket route not found")

    fafanua _internal_handler(nafsi, conn_ptr, ev_type, msg):
        conn_key = maneno(conn_ptr)

        ikiwa ev_type == "HTTP_REQUEST":
            ikiwa Request(msg).is_websocket_upgrade():
                nafsi._dispatch_ws_upgrade(conn_ptr, msg)
            ingine:
                nafsi._dispatch_http(conn_ptr, msg)

        ikiwaingine ev_type == "WS_MSG":
            path = nafsi._ws_registry.path_of(conn_key)
            ikiwa path na path katika nafsi._ws_routes:
                jaribu:
                    nafsi._ws_routes[path](conn_ptr, "MSG", msg)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("🔥 [server] WS MSG handler error: {e}"))

        ikiwaingine ev_type == "CLOSE":
            path = nafsi._ws_registry.path_of(conn_key)
            ikiwa path na path katika nafsi._ws_routes:
                jaribu:
                    nafsi._ws_routes[path](conn_ptr, "CLOSE", Tupu)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("🔥 [server] WS CLOSE handler error: {e}"))
                nafsi._ws_registry.remove(conn_key)

        ikiwaingine ev_type == "ERROR":
            andika(umbiza_maneno("⚠️  [server] connection error: {msg}"))

    # ------------------------------------------------------------------
    # Run
    # ------------------------------------------------------------------

    fafanua run(nafsi, tls_cert=Tupu, tls_key=Tupu, tls_ca=Tupu, poll_ms=50):
        """
        Start the server event loop (blocking until Ctrl-C or exception).

        Plain HTTP:
            app.run()

        HTTPS (requires Mongoose compiled with TLS):
            app.run(tls_cert='server.crt', tls_key='server.key')
            app.run(tls_cert='path/or/pem', tls_key='...', tls_ca='ca.pem')

        poll_ms — how long each poll() call waits.  50 ms is a good default
                  (balances CPU usage vs. response latency).
        """
        nafsi._mgr = mongoose.Manager()
        nafsi._running = Kweli
        scheme    = "https" ikiwa (tls_cert na tls_key) ingine "http"
        url       = umbiza_maneno("{scheme}://{nafsi.host}:{nafsi.port}")

        nafsi._mgr.http_listen(url, nafsi._internal_handler, tls_cert=tls_cert, tls_key=tls_key, tls_ca=tls_ca)

        andika(umbiza_maneno("🌐 Server running on {url}  (Ctrl-C to stop)"))
        jaribu:
            wakati nafsi._running:
                nafsi._mgr.poll(poll_ms)
        isipokuwa Isipokuwa kama e:
            andika(umbiza_maneno("Server stopped: {e}"))
        mwishowe:
            nafsi._running = Uongo
            nafsi._mgr.free()
            nafsi._mgr = Tupu

    fafanua stop(nafsi):
        """Ask a running server loop to exit after the current poll."""
        nafsi._running = Uongo
    fafanua njia(nafsi, *args, **kwargs):
        rudisha nafsi.route(*args, **kwargs)

    fafanua ws_njia(nafsi, *args, **kwargs):
        rudisha nafsi.ws_route(*args, **kwargs)

    fafanua endesha(nafsi, *args, **kwargs):
        rudisha nafsi.run(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

# Majina ya Kiswahili
pata = get
tuma = post
Mwasilishaji = Server
Jibu = Response
Ombi = Request
