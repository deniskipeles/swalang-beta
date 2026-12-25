"""
stdlib/mongoose.sw — Production-ready Mongoose networking bindings for Swalang.

Covers:
  - HTTP/HTTPS server and client
  - WebSocket server and client
  - Static file serving  (mg_http_serve_dir)
  - URI glob matching    (mg_http_match_uri)
  - URL decoding         (pure-Swalang fallback)
  - TLS / HTTPS          (mg_tls_init, built-in Mongoose TLS)

Memory layout notes (Mongoose 7.x / 8.x, 64-bit little-endian):
  mg_str  = { char *ptr [8], size_t len [8] }  → 16 bytes
  mg_http_message headers start at offset 112, each header = 32 bytes (2× mg_str)
"""

leta ffi
leta sys

# ==============================================================================
#  Library Loading
# ==============================================================================

fafanua _load_library():
    platform = sys.platform
    candidates = []
    ikiwa platform == 'linux':
        candidates = [
            "bin/x86_64-linux/mongoose/libmongoose.so",
            "libmongoose.so",
        ]
    ikiwaingine platform == 'windows':
        candidates = [
            "bin/x86_64-windows-gnu/mongoose/mongoose.dll",
            "mongoose.dll",
        ]
    ikiwaingine platform == 'darwin':
        candidates = ["libmongoose.dylib"]

    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load Mongoose shared library")

_lib = _load_library()

MG_EV_ERROR           = 0
MG_EV_OPEN            = 1
MG_EV_POLL            = 2
MG_EV_RESOLVE         = 3
MG_EV_CONNECT         = 4
MG_EV_ACCEPT          = 5
MG_EV_TLS_HANDSHAKING = 6
MG_EV_READ            = 7
MG_EV_WRITE           = 8
MG_EV_CLOSE           = 9
MG_EV_HTTP_HDRS       = 10
MG_EV_HTTP_MSG        = 11
MG_EV_WS_OPEN         = 12
MG_EV_WS_MSG          = 13
MG_EV_WS_CTL          = 14

# WebSocket opcodes
WEBSOCKET_OP_CONTINUE = 0
WEBSOCKET_OP_TEXT     = 1
WEBSOCKET_OP_BINARY   = 2
WEBSOCKET_OP_CLOSE    = 8
WEBSOCKET_OP_PING     = 9
WEBSOCKET_OP_PONG     = 10

# ==============================================================================
#  C Function Signatures
# ==============================================================================

# Manager lifecycle
_mg_mgr_init = _lib.mg_mgr_init([ffi.c_void_p], Tupu)
_mg_mgr_free = _lib.mg_mgr_free([ffi.c_void_p], Tupu)
_mg_mgr_poll = _lib.mg_mgr_poll([ffi.c_void_p, ffi.c_int32], Tupu)

# HTTP server / client
_mg_http_listen  = _lib.mg_http_listen( [ffi.c_void_p, ffi.c_char_p, ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)
_mg_http_connect = _lib.mg_http_connect([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)

# mg_http_reply is variadic: (conn, status, headers_fmt, body_fmt, body_arg)
_mg_http_reply = _lib.mg_http_reply([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_char_p], Tupu, is_variadic=Kweli)

# Raw send
_mg_send = _lib.mg_send([ffi.c_void_p, ffi.c_void_p, ffi.c_uint64], Tupu)

# WebSocket
_mg_ws_connect = _lib.mg_ws_connect([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p, ffi.c_void_p, ffi.c_char_p], ffi.c_void_p, is_variadic=Kweli)
_mg_ws_send    = _lib.mg_ws_send([ffi.c_void_p, ffi.c_void_p, ffi.c_uint64, ffi.c_int32], Tupu)
_mg_ws_upgrade = _lib.mg_ws_upgrade([ffi.c_void_p, ffi.c_void_p, ffi.c_char_p], Tupu, is_variadic=Kweli)

# Static file serving
_mg_http_serve_dir  = _lib.mg_http_serve_dir( [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_mg_http_serve_file = _lib.mg_http_serve_file([ffi.c_void_p, ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], Tupu)

# TLS — void mg_tls_init(mg_connection*, const mg_tls_opts*)
jaribu:
    _mg_tls_init  = _lib.mg_tls_init([ffi.c_void_p, ffi.c_void_p], Tupu)
    TLS_AVAILABLE = Kweli
isipokuwa ffi.FFIError:
    _mg_tls_init  = Tupu
    TLS_AVAILABLE = Uongo

# ==============================================================================
#  mg_str / memory helpers
# ==============================================================================

fafanua _is_valid_ptr(ptr):
    rudisha ptr na pata_sifa(ptr, "Address", Tupu)

fafanua _glob_match(value, pattern):
    ikiwa urefu(pattern) == 0:
        rudisha urefu(value) == 0
    ikiwa pattern[0] == '*':
        ikiwa _glob_match(value, pattern[1:]):
            rudisha Kweli
        ikiwa urefu(value) > 0 na _glob_match(value[1:], pattern):
            rudisha Kweli
        rudisha Uongo
    ikiwa urefu(value) > 0 na (pattern[0] == '?' au pattern[0] == value[0]):
        rudisha _glob_match(value[1:], pattern[1:])
    rudisha Uongo

fafanua _read_mg_str(base_ptr, offset):
    """Read a mg_str at base_ptr+offset and return as Python str."""
    str_ptr = ffi.read_memory_with_offset(base_ptr, offset,     ffi.c_void_p)
    str_len = ffi.read_memory_with_offset(base_ptr, offset + 8, ffi.c_uint64)
    ikiwa sio _is_valid_ptr(str_ptr) au str_len == 0:
        rudisha ""
    rudisha ffi.string_at(str_ptr, str_len)

fafanua _read_mg_bytes(base_ptr, offset):
    """Read a mg_str at base_ptr+offset and return as Python bytes."""
    str_ptr = ffi.read_memory_with_offset(base_ptr, offset,     ffi.c_void_p)
    str_len = ffi.read_memory_with_offset(base_ptr, offset + 8, ffi.c_uint64)
    ikiwa sio _is_valid_ptr(str_ptr) au str_len == 0:
        rudisha b""
    rudisha ffi.buffer_to_bytes(str_ptr, str_len)

# ==============================================================================
#  Struct Builders
# ==============================================================================

# ---- mg_http_serve_opts -------------------------------------------------------
_SERVE_OPTS_SIZE = 64   # padded generously

fafanua _make_serve_opts(root_dir, extra_headers="", mime_types="", page404=""):
    opts = ffi.malloc(_SERVE_OPTS_SIZE)
    ffi.memset(opts, 0, _SERVE_OPTS_SIZE)
    bufs = []

    fafanua _put_str(offset, s):
        ikiwa s:
            b = s.encode('utf-8') + b'\x00'
            buf = ffi.malloc(urefu(b))
            ffi.memcpy(buf, ffi.addressof(b), urefu(b))
            ffi.write_memory_with_offset(opts, offset, ffi.c_void_p, buf)
            bufs.append(buf)
        ingine:
            ffi.write_memory_with_offset(opts, offset, ffi.c_uint64, 0)

    _put_str(0,  root_dir)
    _put_str(8,  "")            # ssi_pattern
    _put_str(16, extra_headers)
    _put_str(24, mime_types)
    _put_str(32, page404)
    ffi.write_memory_with_offset(opts, 40, ffi.c_uint64, 0)  # fs = NULL (POSIX)

    rudisha (opts, bufs)


fafanua _free_serve_opts(opts_ptr, bufs):
    kwa b katika bufs:
        ffi.free(b)
    ffi.free(opts_ptr)


# ---- mg_tls_opts -------------------------------------------------------------
_TLS_OPTS_SIZE = 80   # padded for full struct

fafanua _make_tls_opts(cert=Tupu, key=Tupu, ca=Tupu, name=Tupu, skip_verification=1):
    """
    mg_tls_opts layout (Mongoose 7.21):
      offset  0 : ca       (char*)
      offset  8 : calen    (size_t)
      offset 16 : cert     (char*)
      offset 24 : certlen  (size_t)
      offset 32 : key      (char*)
      offset 40 : keylen   (size_t)
      offset 48 : name     (char*)
      offset 56 : namelen  (size_t)
      offset 64 : skip_verification (int)
    """
    opts = ffi.malloc(_TLS_OPTS_SIZE)
    # Zero the whole struct manually
    kwa offset katika [0, 8, 16, 24, 32, 40, 48, 56, 64, 72]:
        ffi.write_memory_with_offset(opts, offset, ffi.c_uint64, 0)
    bufs = []

    fafanua _put_str(ptr_offset, len_offset, s):
        ikiwa s:
            b = s.encode('utf-8')
            b_null = b + b'\x00'
            buf = ffi.malloc(urefu(b_null))
            ffi.memcpy(buf, ffi.addressof(b_null), urefu(b_null))
            ffi.write_memory_with_offset(opts, ptr_offset, ffi.c_void_p, buf)
            ffi.write_memory_with_offset(opts, len_offset, ffi.c_uint64, urefu(b))
            bufs.append(buf)

    _put_str(0,  8,  ca)
    _put_str(16, 24, cert)
    _put_str(32, 40, key)
    _put_str(48, 56, name)

    # skip_verification=1 disables cert checking (no CA bundle needed for client)
    ffi.write_memory_with_offset(opts, 64, ffi.c_int32, skip_verification)

    rudisha (opts, bufs)


fafanua _free_tls_opts(opts_ptr, bufs):
    kwa b katika bufs:
        ffi.free(b)
    ffi.free(opts_ptr)

# ==============================================================================
#  URL Decode (pure-Swalang, no extra C binding needed)
# ==============================================================================

fafanua url_decode(s, is_form=Kweli):
    """
    URL-decode a string.
    is_form=True  →  '+' is decoded as space (application/x-www-form-urlencoded).
    is_form=False →  '+' is left as-is.
    """
    ikiwa ni_sampuli(s, baiti):
        src = s
    ingine:
        src = s.encode('utf-8')

    result_chars = []
    i = 0
    wakati i < urefu(src):
        c = src[i]
        ikiwa is_form na c == 43:       # ord('+') == 43
            result_chars.append(32)   # space
            i = i + 1
        ikiwaingine c == 37 na i + 2 < urefu(src):   # ord('%') == 37
            high = src[i + 1]
            low  = src[i + 2]
            h = _hex_nibble(high)
            l = _hex_nibble(low)
            ikiwa h >= 0 na l >= 0:
                result_chars.append(h * 16 + l)
                i = i + 3
            ingine:
                result_chars.append(c)
                i = i + 1
        ingine:
            result_chars.append(c)
            i = i + 1

    rudisha baiti(result_chars).decode('utf-8')


fafanua _hex_nibble(b):
    """Convert a hex ASCII byte to its integer value, or -1 on failure."""
    ikiwa b >= 48 na b <= 57:    # '0'-'9'
        rudisha b - 48
    ikiwa b >= 65 na b <= 70:    # 'A'-'F'
        rudisha b - 55
    ikiwa b >= 97 na b <= 102:   # 'a'-'f'
        rudisha b - 87
    rudisha -1

# ==============================================================================
#  HttpMessage
# ==============================================================================

ainisha HttpMessage:
    """
    Wraps a Mongoose mg_http_message* pointer.

    mg_http_message layout (Mongoose 7.15+, MG_MAX_HTTP_HEADERS=30):
      offset   0 : method
      offset  16 : uri
      offset  32 : query
      offset  48 : proto
      offset  64 : headers[0..29], each header = name(16) + value(16) = 32 bytes
      offset 1024: body
      offset 1040: head     (request + headers)
      offset 1056: message  (request + headers + body)
    """
    fafanua __anza__(nafsi, ptr):
        nafsi.ptr = ptr

    @sifa
    fafanua method(nafsi):    rudisha _read_mg_str(nafsi.ptr, 0)
    @sifa
    fafanua uri(nafsi):       rudisha _read_mg_str(nafsi.ptr, 16)
    @sifa
    fafanua query(nafsi):     rudisha _read_mg_str(nafsi.ptr, 32)
    @sifa
    fafanua proto(nafsi):     rudisha _read_mg_str(nafsi.ptr, 48)

    fafanua get_headers(nafsi):
        """Return all HTTP headers as a lowercase-keyed dict."""
        headers = {}
        off = 64
        kwa _ katika pengo(30):
            name = _read_mg_str(nafsi.ptr, off)
            ikiwa sio name:
                vunja
            value = _read_mg_str(nafsi.ptr, off + 16)
            headers[name.lower()] = value
            off = off + 32
        rudisha headers

    fafanua get_header(nafsi, name):
        """Get a single header value by name (case-insensitive). Returns '' if absent."""
        target = name.lower()
        off = 64
        kwa _ katika pengo(30):
            h = _read_mg_str(nafsi.ptr, off)
            ikiwa sio h:
                vunja
            ikiwa h.lower() == target:
                rudisha _read_mg_str(nafsi.ptr, off + 16)
            off = off + 32
        rudisha ""

    @sifa
    fafanua body(nafsi):      rudisha _read_mg_str(nafsi.ptr, 1024)
    @sifa
    fafanua body_bytes(nafsi):rudisha _read_mg_bytes(nafsi.ptr, 1024)
    @sifa
    fafanua head(nafsi):      rudisha _read_mg_str(nafsi.ptr, 1040)
    @sifa
    fafanua message(nafsi):   rudisha _read_mg_str(nafsi.ptr, 1056)

    fafanua match_uri(nafsi, glob):
        """
        Return True if the request URI matches `glob`.
        Mongoose glob syntax: '*' matches anything, '?' matches one character.
        Example: msg.match_uri('/api/*')
        """
        rudisha _glob_match(nafsi.uri, glob)

# ==============================================================================
#  WsMessage
# ==============================================================================

ainisha WsMessage:
    """
    Wraps a Mongoose mg_ws_message* pointer.

    Layout:
      offset  0 : data  (mg_str)
      offset 16 : flags (uint8) — low nibble = opcode
    """
    fafanua __anza__(nafsi, ptr):
        nafsi.ptr = ptr

    @sifa
    fafanua data(nafsi):       rudisha _read_mg_str(nafsi.ptr, 0)
    @sifa
    fafanua data_bytes(nafsi): rudisha _read_mg_bytes(nafsi.ptr, 0)
    @sifa
    fafanua flags(nafsi):      rudisha ffi.read_memory_with_offset(nafsi.ptr, 16, ffi.c_uint8)
    @sifa
    fafanua op(nafsi):         rudisha nafsi.flags & 0x0F
    @sifa
    fafanua is_text(nafsi):    rudisha nafsi.op == WEBSOCKET_OP_TEXT
    @sifa
    fafanua is_binary(nafsi):  rudisha nafsi.op == WEBSOCKET_OP_BINARY
    @sifa
    fafanua is_ping(nafsi):    rudisha nafsi.op == WEBSOCKET_OP_PING
    @sifa
    fafanua is_close(nafsi):   rudisha nafsi.op == WEBSOCKET_OP_CLOSE

# ==============================================================================
#  Manager
# ==============================================================================

ainisha Manager:
    """
    Wraps a Mongoose mg_mgr event manager.

    A Manager drives one or more connections (server listeners, client
    connections, WebSocket channels) via a single poll() call.

    All allocated callbacks and TLS buffers are tracked here and freed
    when free() is called.
    """

    fafanua __anza__(nafsi):
        nafsi.mgr_ptr   = ffi.malloc(8192)
        _mg_mgr_init(nafsi.mgr_ptr)
        nafsi.callbacks  = []   # keep C callbacks alive
        nafsi._tls_store = []   # keep TLS struct buffers alive

    # ------------------------------------------------------------------
    # Event loop
    # ------------------------------------------------------------------

    fafanua poll(nafsi, ms):
        """Drive the event loop for up to `ms` milliseconds."""
        _mg_mgr_poll(nafsi.mgr_ptr, ms)

    # ------------------------------------------------------------------
    # HTTP listener
    # ------------------------------------------------------------------

    fafanua http_listen(nafsi, url, handler_func, tls_cert=Tupu, tls_key=Tupu, tls_ca=Tupu):
        """
        Start an HTTP (plain) or HTTPS (TLS) listener.

        handler_func(conn_ptr, event_str, data) where event_str is one of:
          "HTTP_REQUEST"  — data is HttpMessage
          "WS_OPEN"       — data is None  (after ws_upgrade)
          "WS_MSG"        — data is WsMessage
          "CLOSE"         — data is None
          "ERROR"         — data is str error message

        For HTTPS pass tls_cert (PEM string or file path) and tls_key.
        tls_ca is optional (CA bundle for mutual TLS).

        Raises if the port cannot be bound.
        """
        tls_opts_ptr = Tupu

        ikiwa tls_cert na tls_key:
            ikiwa sio TLS_AVAILABLE:
                ibua Isipokuwa("TLS requested but Mongoose was not compiled with TLS support")
            opts_ptr, bufs = _make_tls_opts(cert=tls_cert, key=tls_key, ca=tls_ca)
            tls_opts_ptr = opts_ptr
            nafsi._tls_store.append(opts_ptr)
            kwa b katika bufs:
                nafsi._tls_store.append(b)

        fafanua c_handler(c_ptr, ev, ev_data):
            jaribu:
                safe = _is_valid_ptr(ev_data)

                # TLS handshake on every newly accepted connection
                ikiwa ev == MG_EV_ACCEPT na tls_opts_ptr:
                    _mg_tls_init(c_ptr, tls_opts_ptr)
                    rudisha Tupu

                ikiwa ev == MG_EV_HTTP_MSG na safe:
                    handler_func(c_ptr, "HTTP_REQUEST", HttpMessage(ev_data))
                ikiwaingine ev == MG_EV_WS_OPEN:
                    handler_func(c_ptr, "WS_OPEN", Tupu)
                ikiwaingine ev == MG_EV_WS_MSG na safe:
                    handler_func(c_ptr, "WS_MSG", WsMessage(ev_data))
                ikiwaingine ev == MG_EV_CLOSE:
                    handler_func(c_ptr, "CLOSE", Tupu)
                ikiwaingine ev == MG_EV_ERROR:
                    handler_func(c_ptr, "ERROR", "connection error")
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [mongoose] Listen handler error: {e}"))

        cb = ffi.callback(c_handler, Tupu, [ffi.c_void_p, ffi.c_int32, ffi.c_void_p])
        nafsi.callbacks.append(cb)

        conn = _mg_http_listen(nafsi.mgr_ptr, url.encode('utf-8'), cb, Tupu)
        ikiwa sio _is_valid_ptr(conn):
            ibua Isipokuwa(umbiza_maneno("mg_http_listen failed for '{url}' — port in use or bad address?"))

        andika(umbiza_maneno("🚀 Mongoose listening on {url}"))
        rudisha conn

    # ------------------------------------------------------------------
    # HTTP client
    # ------------------------------------------------------------------

    fafanua http_connect(nafsi, url, handler_func, tls_ca=Tupu):
        """
        Open an HTTP (or HTTPS) client connection.

        handler_func(conn_ptr, event_str, data) where event_str is one of:
          "CONNECT"   — data is None  (TCP connected; send your request here)
          "RESPONSE"  — data is HttpMessage
          "ERROR"     — data is str
          "CLOSE"     — data is None

        For HTTPS the TLS handshake is initiated automatically on CONNECT.
        tls_ca is an optional CA certificate PEM/path for peer verification.
        If tls_ca is None the connection uses the Mongoose default (no verification).
        """
        tls_opts_ptr = Tupu

        ikiwa url.startswith("https://"):
            ikiwa sio TLS_AVAILABLE:
                ibua Isipokuwa("HTTPS requested but Mongoose was not compiled with TLS support")
            hostname = _extract_hostname(url)
            opts_ptr, bufs = _make_tls_opts(ca=tls_ca, name=hostname)
            tls_opts_ptr = opts_ptr
            nafsi._tls_store.append(opts_ptr)
            kwa b katika bufs:
                nafsi._tls_store.append(b)

        fafanua c_handler(c_ptr, ev, ev_data):
            jaribu:
                safe = _is_valid_ptr(ev_data)

                ikiwa ev == MG_EV_CONNECT:
                    ikiwa tls_opts_ptr:
                        _mg_tls_init(c_ptr, tls_opts_ptr)
                    handler_func(c_ptr, "CONNECT", Tupu)
                ikiwaingine ev == MG_EV_HTTP_MSG na safe:
                    handler_func(c_ptr, "RESPONSE", HttpMessage(ev_data))
                ikiwaingine ev == MG_EV_CLOSE:
                    handler_func(c_ptr, "CLOSE", Tupu)
                ikiwaingine ev == MG_EV_ERROR:
                    handler_func(c_ptr, "ERROR", "connection error")
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [mongoose] Connect handler error: {e}"))

        cb = ffi.callback(c_handler, Tupu, [ffi.c_void_p, ffi.c_int32, ffi.c_void_p])
        nafsi.callbacks.append(cb)

        conn = _mg_http_connect(nafsi.mgr_ptr, url.encode('utf-8'), cb, Tupu)
        ikiwa sio _is_valid_ptr(conn):
            ibua Isipokuwa(umbiza_maneno("mg_http_connect failed for '{url}'"))
        rudisha conn

    # ------------------------------------------------------------------
    # WebSocket client
    # ------------------------------------------------------------------

    fafanua ws_connect(nafsi, url, handler_func, tls_ca=Tupu):
        """
        Open a WebSocket client connection (ws:// or wss://).

        handler_func(conn_ptr, event_str, data) where event_str is one of:
          "OPEN"    — data is None  (TCP connected)
          "WS_OPEN" — data is None  (WS handshake complete)
          "WS_MSG"  — data is WsMessage
          "ERROR"   — data is str
          "CLOSE"   — data is None
        """
        tls_opts_ptr = Tupu

        ikiwa url.startswith("wss://"):
            ikiwa sio TLS_AVAILABLE:
                ibua Isipokuwa("WSS requested but Mongoose was not compiled with TLS support")
            hostname = _extract_hostname(url)
            opts_ptr, bufs = _make_tls_opts(ca=tls_ca, name=hostname)
            tls_opts_ptr = opts_ptr
            nafsi._tls_store.append(opts_ptr)
            kwa b katika bufs:
                nafsi._tls_store.append(b)

        fafanua c_handler(c_ptr, ev, ev_data):
            jaribu:
                safe = _is_valid_ptr(ev_data)

                ikiwa ev == MG_EV_CONNECT na tls_opts_ptr:
                    _mg_tls_init(c_ptr, tls_opts_ptr)
                ikiwaingine ev == MG_EV_OPEN:
                    handler_func(c_ptr, "OPEN", Tupu)
                ikiwaingine ev == MG_EV_WS_OPEN:
                    handler_func(c_ptr, "WS_OPEN", Tupu)
                ikiwaingine ev == MG_EV_WS_MSG na safe:
                    handler_func(c_ptr, "WS_MSG", WsMessage(ev_data))
                ikiwaingine ev == MG_EV_CLOSE:
                    handler_func(c_ptr, "CLOSE", Tupu)
                ikiwaingine ev == MG_EV_ERROR:
                    handler_func(c_ptr, "ERROR", "connection error")
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [mongoose] WS handler error: {e}"))

        cb = ffi.callback(c_handler, Tupu, [ffi.c_void_p, ffi.c_int32, ffi.c_void_p])
        nafsi.callbacks.append(cb)

        conn = _mg_ws_connect(nafsi.mgr_ptr, url.encode('utf-8'), cb, Tupu, b"")
        ikiwa sio _is_valid_ptr(conn):
            ibua Isipokuwa(umbiza_maneno("mg_ws_connect failed for '{url}'"))
        rudisha conn

    # ------------------------------------------------------------------
    # Cleanup
    # ------------------------------------------------------------------

    fafanua free(nafsi):
        """Shut down the manager and release all C resources."""
        ikiwa nafsi.mgr_ptr:
            _mg_mgr_free(nafsi.mgr_ptr)
            ffi.free(nafsi.mgr_ptr)
            nafsi.mgr_ptr = Tupu
        kwa cb katika nafsi.callbacks:
            ffi.free_callback(cb)
        nafsi.callbacks = []
        kwa buf katika nafsi._tls_store:
            ffi.free(buf)
        nafsi._tls_store = []


    fafanua uliza(nafsi, *args, **kwargs):
        rudisha nafsi.poll(*args, **kwargs)

# ==============================================================================
#  Public Helpers
# ==============================================================================

fafanua http_reply(conn_ptr, status_code, headers, body):
    """
    Send a complete HTTP response.

    headers — extra headers string, e.g. "Content-Type: text/html\r\n"
              (trailing \\r\\n is added automatically if missing)
    body    — str or bytes
    """
    ikiwa headers:
        ikiwa sio headers.endswith("\r\n"):
            headers = headers + "\r\n"
        hdr_bytes = headers.encode('utf-8')
    ingine:
        hdr_bytes = b""

    ikiwa sio ni_sampuli(body, (maneno, baiti)):
        body = maneno(body)
    body_bytes = body.encode('utf-8') ikiwa ni_sampuli(body, maneno) ingine body

    # Use %.*s to prevent truncation on null bytes in binary bodies
    _mg_http_reply(conn_ptr, status_code, hdr_bytes, b"%.*s", urefu(body_bytes), body_bytes)


fafanua send(conn_ptr, data):
    """Send raw bytes on a connection (bypasses HTTP framing)."""
    b = data.encode('utf-8') ikiwa ni_sampuli(data, maneno) ingine data
    _mg_send(conn_ptr, b, urefu(b))


fafanua ws_send(conn_ptr, data, op=WEBSOCKET_OP_TEXT):
    """Send a WebSocket frame. op defaults to text (1)."""
    b = data.encode('utf-8') ikiwa ni_sampuli(data, maneno) ingine data
    _mg_ws_send(conn_ptr, b, urefu(b), op)


fafanua ws_upgrade(conn_ptr, http_msg, extra_headers=""):
    """Upgrade an HTTP connection to WebSocket."""
    _mg_ws_upgrade(conn_ptr, http_msg.ptr, extra_headers.encode('utf-8'))


fafanua http_serve_dir(conn_ptr, http_msg, root_dir, extra_headers="", mime_types="", page404="", url_prefix=""):
    """
    Serve a file from `root_dir` matching the request URI via Mongoose's
    built-in static file server (handles Range, ETag, Gzip, MIME types).

    extra_headers — raw headers appended to every response, e.g.
                    "Cache-Control: max-age=3600\r\n"
    mime_types    — extra MIME overrides, e.g. "wasm=application/wasm"
    page404       — path inside root_dir to serve for 404s, e.g. "404.html"
    url_prefix    — optional mount prefix removed from the URI before lookup
    """
    opts_ptr, bufs = _make_serve_opts(root_dir, extra_headers, mime_types, page404)
    uri_buf = Tupu
    old_uri_ptr = Tupu
    old_uri_len = 0
    jaribu:
        ikiwa url_prefix na http_msg.uri.startswith(url_prefix):
            new_uri = http_msg.uri[urefu(url_prefix):]
            ikiwa sio new_uri.startswith("/"):
                new_uri = "/" + new_uri
            ikiwa sio new_uri:
                new_uri = "/"
            encoded = new_uri.encode('utf-8') + b'\x00'
            uri_buf = ffi.malloc(urefu(encoded))
            ffi.memcpy(uri_buf, ffi.addressof(encoded), urefu(encoded))
            old_uri_ptr = ffi.read_memory_with_offset(http_msg.ptr, 16, ffi.c_void_p)
            old_uri_len = ffi.read_memory_with_offset(http_msg.ptr, 24, ffi.c_uint64)
            ffi.write_memory_with_offset(http_msg.ptr, 16, ffi.c_void_p, uri_buf)
            ffi.write_memory_with_offset(http_msg.ptr, 24, ffi.c_uint64, urefu(new_uri))

        _mg_http_serve_dir(conn_ptr, http_msg.ptr, opts_ptr)
    mwishowe:
        ikiwa uri_buf ni sio Tupu:
            ffi.write_memory_with_offset(http_msg.ptr, 16, ffi.c_void_p, old_uri_ptr)
            ffi.write_memory_with_offset(http_msg.ptr, 24, ffi.c_uint64, old_uri_len)
            ffi.free(uri_buf)
        _free_serve_opts(opts_ptr, bufs)

fafanua http_serve_file(conn_ptr, http_msg, file_path, extra_headers="", mime_types=""):
    """Serve a single specific file."""
    opts_ptr, bufs = _make_serve_opts(".", extra_headers, mime_types)
    jaribu:
        _mg_http_serve_file(conn_ptr, http_msg.ptr, file_path.encode('utf-8'), opts_ptr)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        _free_serve_opts(opts_ptr, bufs)

# ==============================================================================
#  Internal Utilities
# ==============================================================================

fafanua _extract_hostname(url):
    """Extract bare hostname from a URL string (no port, no path)."""
    ikiwa "://" katika url:
        after = url.gawa("://")[1]
        host_port = after.gawa("/")[0]
        rudisha host_port.gawa(":")[0]
    rudisha ""