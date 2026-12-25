"""
libuv.sw — Production-ready libuv binding for Swalang.

The libuv event loop powers Node.js, uvloop, Julia's networking stack, and more.
This wrapper exposes the full networking and async I/O surface:

  Loop          — the event loop (drive with loop.run())
  Timer         — one-shot or repeating async timer
  TCP           — TCP server (listen/accept) and client (connect)
  UDP           — UDP send/recv (unicast, broadcast, multicast)
  Pipe          — named pipe / UNIX domain socket
  Signal        — OS signal handler (SIGINT, SIGTERM, …)
  Idle          — callback fired every iteration when the loop has nothing to do
  Check         — callback fired once per loop iteration (after I/O)
  Prepare       — callback fired once per loop iteration (before I/O)
  dns_getaddrinfo  — async DNS resolution
  getaddrinfo   — synchronous DNS resolution (blocking helper)

Shutdown pattern:
  Always call handle.close() then loop.run(UV_RUN_NOWAIT) before loop.close().
  The helper shutdown_loop(loop) does this correctly.

Buffer ownership:
  All buffers passed to write/send are copied into libuv-owned memory
  by the uv_write / uv_udp_send calls.  You may free your buffer as soon
  as the call returns.

Error handling:
  libuv returns negative integers for errors.  This wrapper translates them
  to UvError exceptions.  uv_strerror() is used to obtain human-readable text.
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
            "bin/x86_64-linux/libuv/libuv.so",
            "libuv.so.1",
            "libuv.so",
        ]
    ikiwaingine platform == 'windows':
        candidates = [
            "bin/x86_64-windows-gnu/libuv/uv.dll",
            "libuv.dll",
            "uv.dll",
        ]
    ikiwaingine platform == 'darwin':
        candidates = ["libuv.dylib", "libuv.1.dylib"]

    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load libuv shared library")

_lib = _load_library()

# ==============================================================================
#  Constants
# ==============================================================================

# uv_run_mode
UV_RUN_DEFAULT = 0
UV_RUN_ONCE    = 1
UV_RUN_NOWAIT  = 2

# uv_handle_type  (from uv.h enum)
UV_UNKNOWN_HANDLE = 0
UV_ASYNC          = 1
UV_CHECK          = 2
UV_FS_EVENT       = 3
UV_FS_POLL        = 4
UV_HANDLE         = 5
UV_IDLE           = 6
UV_NAMED_PIPE     = 7
UV_POLL           = 8
UV_PREPARE        = 9
UV_PROCESS        = 10
UV_STREAM         = 11
UV_TCP            = 12
UV_TIMER          = 13
UV_TTY            = 14
UV_UDP            = 15
UV_SIGNAL         = 16
UV_FILE           = 17

# uv_req_type
UV_UNKNOWN_REQ    = 0
UV_REQ            = 1
UV_CONNECT        = 2
UV_WRITE          = 3
UV_SHUTDOWN       = 4
UV_UDP_SEND       = 5
UV_FS             = 6
UV_WORK           = 7
UV_GETADDRINFO    = 8
UV_GETNAMEINFO    = 9

# UDP flags
UV_UDP_IPV6ONLY    = 1
UV_UDP_PARTIAL     = 2
UV_UDP_REUSEADDR   = 4
UV_UDP_MMSG_CHUNK  = 8
UV_UDP_MMSG_FREE   = 16
UV_UDP_LINUX_RECVERR = 64
UV_UDP_RECVMMSG    = 256

# Address family constants (match AF_INET / AF_INET6)
AF_UNSPEC = 0
AF_INET   = 2
AF_INET6  = 10   # Linux; 30 on macOS — but uv helpers accept strings

# ==============================================================================
#  Error Class
# ==============================================================================

ainisha UvError(Isipokuwa):
    fafanua __anza__(nafsi, code, context=""):
        nafsi.code    = code
        nafsi.context = context
        msg = _uv_strerror(code) ikiwa code != 0 ingine "ok"
        ikiwa context:
            bora().__anza__(umbiza_maneno("[{context}] libuv error {code}: {msg}"))
        ingine:
            bora().__anza__(umbiza_maneno("libuv error {code}: {msg}"))


fafanua _check(ret, context=""):
    """Raise UvError if ret < 0."""
    ikiwa ni_sampuli(ret, nambakamili) na ret < 0:
        ibua UvError(ret, context)
    rudisha ret

# ==============================================================================
#  C Function Signatures
# ==============================================================================

# ---- Error / version --------------------------------------------------------
_uv_strerror   = _lib.uv_strerror(  [ffi.c_int32], ffi.c_char_p)
_uv_err_name   = _lib.uv_err_name(  [ffi.c_int32], ffi.c_char_p)
_uv_version    = _lib.uv_version(   [], ffi.c_uint32)

# ---- Size queries -----------------------------------------------------------
_uv_loop_size   = _lib.uv_loop_size(  [], ffi.c_uint64)
_uv_handle_size = _lib.uv_handle_size([ffi.c_int32], ffi.c_uint64)
_uv_req_size    = _lib.uv_req_size(   [ffi.c_int32], ffi.c_uint64)

# ---- Loop -------------------------------------------------------------------
_uv_loop_init      = _lib.uv_loop_init(     [ffi.c_void_p], ffi.c_int32)
_uv_loop_close     = _lib.uv_loop_close(    [ffi.c_void_p], ffi.c_int32)
_uv_run            = _lib.uv_run(           [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_stop           = _lib.uv_stop(          [ffi.c_void_p], Tupu)
_uv_loop_alive     = _lib.uv_loop_alive(    [ffi.c_void_p], ffi.c_int32)
_uv_loop_configure = _lib.uv_loop_configure([ffi.c_void_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_uv_backend_fd     = _lib.uv_backend_fd(    [ffi.c_void_p], ffi.c_int32)
_uv_backend_timeout = _lib.uv_backend_timeout([ffi.c_void_p], ffi.c_int32)
_uv_now            = _lib.uv_now(           [ffi.c_void_p], ffi.c_uint64)

# ---- Handles (generic) ------------------------------------------------------
_uv_close              = _lib.uv_close(          [ffi.c_void_p, ffi.c_void_p], Tupu)
_uv_is_closing         = _lib.uv_is_closing(     [ffi.c_void_p], ffi.c_int32)
_uv_is_active          = _lib.uv_is_active(      [ffi.c_void_p], ffi.c_int32)
_uv_handle_get_loop    = _lib.uv_handle_get_loop([ffi.c_void_p], ffi.c_void_p)
_uv_ref                = _lib.uv_ref(            [ffi.c_void_p], Tupu)
_uv_unref              = _lib.uv_unref(          [ffi.c_void_p], Tupu)
_uv_has_ref            = _lib.uv_has_ref(        [ffi.c_void_p], ffi.c_int32)
_uv_recv_buffer_size   = _lib.uv_recv_buffer_size([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_send_buffer_size   = _lib.uv_send_buffer_size([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

# ---- Timer ------------------------------------------------------------------
_uv_timer_init  = _lib.uv_timer_init( [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_timer_start = _lib.uv_timer_start([ffi.c_void_p, ffi.c_void_p, ffi.c_uint64, ffi.c_uint64], ffi.c_int32)
_uv_timer_stop  = _lib.uv_timer_stop( [ffi.c_void_p], ffi.c_int32)
_uv_timer_again = _lib.uv_timer_again([ffi.c_void_p], ffi.c_int32)
_uv_timer_set_repeat = _lib.uv_timer_set_repeat([ffi.c_void_p, ffi.c_uint64], Tupu)
_uv_timer_get_repeat = _lib.uv_timer_get_repeat([ffi.c_void_p], ffi.c_uint64)

# ---- Idle / Prepare / Check -------------------------------------------------
_uv_idle_init    = _lib.uv_idle_init(   [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_idle_start   = _lib.uv_idle_start(  [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_idle_stop    = _lib.uv_idle_stop(   [ffi.c_void_p], ffi.c_int32)

_uv_prepare_init  = _lib.uv_prepare_init( [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_prepare_start = _lib.uv_prepare_start([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_prepare_stop  = _lib.uv_prepare_stop( [ffi.c_void_p], ffi.c_int32)

_uv_check_init   = _lib.uv_check_init(  [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_check_start  = _lib.uv_check_start( [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_check_stop   = _lib.uv_check_stop(  [ffi.c_void_p], ffi.c_int32)

# ---- Signal -----------------------------------------------------------------
_uv_signal_init  = _lib.uv_signal_init( [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_signal_start = _lib.uv_signal_start([ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_signal_stop  = _lib.uv_signal_stop( [ffi.c_void_p], ffi.c_int32)

# ---- Stream (base for TCP and Pipe) -----------------------------------------
# uv_read_start(stream, alloc_cb, read_cb)
_uv_read_start   = _lib.uv_read_start(  [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_read_stop    = _lib.uv_read_stop(   [ffi.c_void_p], ffi.c_int32)
# uv_write(req, stream, bufs, nbufs, write_cb)
_uv_write        = _lib.uv_write(       [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_uint32, ffi.c_void_p], ffi.c_int32)
# uv_shutdown(req, stream, cb)
_uv_shutdown     = _lib.uv_shutdown(    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_listen       = _lib.uv_listen(      [ffi.c_void_p, ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_uv_accept       = _lib.uv_accept(      [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_is_readable  = _lib.uv_is_readable( [ffi.c_void_p], ffi.c_int32)
_uv_is_writable  = _lib.uv_is_writable( [ffi.c_void_p], ffi.c_int32)
_uv_stream_set_blocking = _lib.uv_stream_set_blocking([ffi.c_void_p, ffi.c_int32], ffi.c_int32)

# ---- TCP --------------------------------------------------------------------
_uv_tcp_init         = _lib.uv_tcp_init(        [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_tcp_open         = _lib.uv_tcp_open(        [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_tcp_nodelay      = _lib.uv_tcp_nodelay(     [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_tcp_keepalive    = _lib.uv_tcp_keepalive(   [ffi.c_void_p, ffi.c_int32, ffi.c_uint32], ffi.c_int32)
_uv_tcp_simultaneous_accepts = _lib.uv_tcp_simultaneous_accepts([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_tcp_bind         = _lib.uv_tcp_bind(        [ffi.c_void_p, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
# uv_tcp_connect(req, handle, addr, connect_cb)
_uv_tcp_connect      = _lib.uv_tcp_connect(     [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_tcp_getpeername  = _lib.uv_tcp_getpeername( [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_tcp_getsockname  = _lib.uv_tcp_getsockname( [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

# ---- UDP --------------------------------------------------------------------
_uv_udp_init          = _lib.uv_udp_init(         [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_udp_open          = _lib.uv_udp_open(         [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_udp_bind          = _lib.uv_udp_bind(         [ffi.c_void_p, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_uv_udp_connect       = _lib.uv_udp_connect(      [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_udp_getpeername   = _lib.uv_udp_getpeername(  [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_udp_getsockname   = _lib.uv_udp_getsockname(  [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_udp_set_membership      = _lib.uv_udp_set_membership(     [ffi.c_void_p, ffi.c_char_p, ffi.c_char_p, ffi.c_int32], ffi.c_int32)
_uv_udp_set_multicast_loop  = _lib.uv_udp_set_multicast_loop( [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_udp_set_multicast_ttl   = _lib.uv_udp_set_multicast_ttl(  [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_udp_set_broadcast       = _lib.uv_udp_set_broadcast(      [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_udp_set_ttl             = _lib.uv_udp_set_ttl(            [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
# uv_udp_send(req, handle, bufs, nbufs, addr, send_cb)
_uv_udp_send          = _lib.uv_udp_send(         [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_uint32, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
# uv_udp_recv_start(handle, alloc_cb, recv_cb)
_uv_udp_recv_start    = _lib.uv_udp_recv_start(   [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_uv_udp_recv_stop     = _lib.uv_udp_recv_stop(    [ffi.c_void_p], ffi.c_int32)

# ---- Pipe -------------------------------------------------------------------
_uv_pipe_init      = _lib.uv_pipe_init(     [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_pipe_open      = _lib.uv_pipe_open(     [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_uv_pipe_bind      = _lib.uv_pipe_bind(     [ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
# uv_pipe_connect(req, handle, name, connect_cb)
_uv_pipe_connect   = _lib.uv_pipe_connect(  [ffi.c_void_p, ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], Tupu)
_uv_pipe_getpeername = _lib.uv_pipe_getpeername([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
_uv_pipe_getsockname = _lib.uv_pipe_getsockname([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)

# ---- Network address helpers ------------------------------------------------
# uv_ip4_addr(ip_str, port, out_sockaddr_in*)
_uv_ip4_addr    = _lib.uv_ip4_addr(   [ffi.c_char_p, ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_uv_ip6_addr    = _lib.uv_ip6_addr(   [ffi.c_char_p, ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_uv_ip4_name    = _lib.uv_ip4_name(   [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
_uv_ip6_name    = _lib.uv_ip6_name(   [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
_uv_inet_ntop   = _lib.uv_inet_ntop(  [ffi.c_int32, ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
_uv_inet_pton   = _lib.uv_inet_pton(  [ffi.c_int32, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)

# ---- DNS (async) ------------------------------------------------------------
# uv_getaddrinfo(loop, req, getaddrinfo_cb, node, service, hints)
_uv_getaddrinfo  = _lib.uv_getaddrinfo( [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_char_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
_uv_freeaddrinfo = _lib.uv_freeaddrinfo([ffi.c_void_p], Tupu)

# ==============================================================================
#  Size Constants (resolved at runtime so the wrapper works with any libuv version)
# ==============================================================================

_LOOP_SIZE    = _uv_loop_size()
_TCP_SIZE     = _uv_handle_size(UV_TCP)
_UDP_SIZE     = _uv_handle_size(UV_UDP)
_TIMER_SIZE   = _uv_handle_size(UV_TIMER)
_IDLE_SIZE    = _uv_handle_size(UV_IDLE)
_PREPARE_SIZE = _uv_handle_size(UV_PREPARE)
_CHECK_SIZE   = _uv_handle_size(UV_CHECK)
_SIGNAL_SIZE  = _uv_handle_size(UV_SIGNAL)
_PIPE_SIZE    = _uv_handle_size(UV_NAMED_PIPE)

_CONNECT_REQ_SIZE = _uv_req_size(UV_CONNECT)
_WRITE_REQ_SIZE   = _uv_req_size(UV_WRITE)
_SHUTDOWN_REQ_SIZE= _uv_req_size(UV_SHUTDOWN)
_UDP_SEND_REQ_SIZE= _uv_req_size(UV_UDP_SEND)
_GETADDR_REQ_SIZE = _uv_req_size(UV_GETADDRINFO)

# sockaddr_in (IPv4): 16 bytes; sockaddr_in6 (IPv6): 28 bytes
_SOCKADDR_STORAGE = 128   # generous; fits both

# uv_buf_t = { base: char*, len: size_t } = 16 bytes on 64-bit
_UVBUF_SIZE = 16

# ==============================================================================
#  Internal helpers
# ==============================================================================

fafanua _make_sockaddr(host, port):
    """
    Build a sockaddr_in or sockaddr_in6 on the heap and return (ptr, is_ipv6).
    Caller must ffi.free(ptr).
    """
    sa = ffi.malloc(_SOCKADDR_STORAGE)
    ikiwa ":" katika host:
        ret = _uv_ip6_addr(host.encode('utf-8'), port, sa)
        _check(ret, umbiza_maneno("uv_ip6_addr({host}:{port})"))
        rudisha (sa, Kweli)
    ingine:
        ret = _uv_ip4_addr(host.encode('utf-8'), port, sa)
        _check(ret, umbiza_maneno("uv_ip4_addr({host}:{port})"))
        rudisha (sa, Uongo)


fafanua _make_uvbuf(data_bytes):
    """
    Allocate a uv_buf_t on the heap pointing at a heap copy of data_bytes.
    Returns (uvbuf_ptr, data_ptr) — caller must free both.
    """
    data_ptr = ffi.malloc(urefu(data_bytes))
    ffi.memcpy(data_ptr, ffi.addressof(data_bytes), urefu(data_bytes))

    uvbuf = ffi.malloc(_UVBUF_SIZE)
    ffi.write_memory_with_offset(uvbuf, 0, ffi.c_void_p, data_ptr)
    ffi.write_memory_with_offset(uvbuf, 8, ffi.c_uint64, urefu(data_bytes))
    rudisha (uvbuf, data_ptr)


fafanua _alloc_cb_for(buf_size=65536):
    """
    Build a standard uv_alloc_cb that hands out a freshly malloc'd buffer.
    Returns the ffi.callback object (keep it alive in self.callbacks).

    Signature: void alloc_cb(uv_handle_t*, size_t, uv_buf_t*)
    """
    fafanua alloc_cb(handle_ptr, suggested_size, buf_ptr):
        data = ffi.malloc(buf_size)
        ffi.write_memory_with_offset(buf_ptr, 0, ffi.c_void_p, data)
        ffi.write_memory_with_offset(buf_ptr, 8, ffi.c_uint64, buf_size)

    rudisha ffi.callback(alloc_cb, Tupu, [ffi.c_void_p, ffi.c_uint64, ffi.c_void_p])

# ==============================================================================
#  Loop
# ==============================================================================

ainisha Loop:
    """
    The libuv event loop.

    Typical usage:
        loop = Loop()
        # ... attach handles ...
        loop.run()          # blocks until all handles are closed / loop.stop()
        loop.close()

    For incremental driving (e.g., inside a larger poll loop):
        loop.run(UV_RUN_NOWAIT)   # process ready events without blocking
        loop.run(UV_RUN_ONCE)     # block until at least one event, then return
    """

    fafanua __anza__(nafsi):
        nafsi.ptr       = ffi.malloc(_LOOP_SIZE)
        nafsi.callbacks = []       # keep C callbacks alive
        nafsi._reqs     = []       # keep request buffers alive until callbacks fire
        _check(_uv_loop_init(nafsi.ptr), "uv_loop_init")

    fafanua run(nafsi, mode=UV_RUN_DEFAULT):
        """Drive the event loop.  Returns non-zero if there are pending handles."""
        rudisha _uv_run(nafsi.ptr, mode)

    fafanua stop(nafsi):
        """Signal the loop to stop after the current iteration."""
        _uv_stop(nafsi.ptr)

    fafanua alive(nafsi):
        """True if the loop has active handles or requests."""
        rudisha _uv_loop_alive(nafsi.ptr) != 0

    fafanua now(nafsi):
        """Return the loop's cached timestamp in milliseconds (uint64)."""
        rudisha _uv_now(nafsi.ptr)

    fafanua backend_fd(nafsi):
        """Return the backend file descriptor (epoll fd on Linux)."""
        rudisha _uv_backend_fd(nafsi.ptr)

    fafanua backend_timeout(nafsi):
        """Return the poll timeout the backend will use on the next tick (ms)."""
        rudisha _uv_backend_timeout(nafsi.ptr)

    fafanua close(nafsi):
        """Close the loop.  All handles must be closed first."""
        ikiwa nafsi.ptr:
            _uv_loop_close(nafsi.ptr)
            ffi.free(nafsi.ptr)
            nafsi.ptr = Tupu
        kwa cb katika nafsi.callbacks:
            ffi.free_callback(cb)
        nafsi.callbacks = []

    fafanua _keep(nafsi, cb):
        """Register a C callback to keep alive for the loop's lifetime."""
        nafsi.callbacks.append(cb)
        rudisha cb

    fafanua _keep_req(nafsi, req_ptr):
        """Keep a request buffer alive until the callback fires."""
        nafsi._reqs.append(req_ptr)
        rudisha req_ptr

    fafanua _release_req(nafsi, req_ptr):
        """Release a request buffer after its callback has fired."""
        new_reqs = []
        kwa r katika nafsi._reqs:
            ikiwa r != req_ptr:
                new_reqs.append(r)
        nafsi._reqs = new_reqs
        ffi.free(req_ptr)


    fafanua endesha(nafsi, *args, **kwargs):
        rudisha nafsi.run(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

# ==============================================================================
#  Shutdown helper
# ==============================================================================

fafanua shutdown_loop(loop):
    """
    Properly drain and close a loop.
    Call this instead of loop.close() directly when handles may still be open.
    """
    loop.stop()
    loop.run(UV_RUN_NOWAIT)
    loop.close()

# ==============================================================================
#  Safe Close Helper for Handles
# ==============================================================================

fafanua _safe_close(loop, ptr, callback=Tupu):
    ikiwa sio ptr au _uv_is_closing(ptr):
        rudisha Tupu
    fafanua _c_close(h):
        ikiwa callback:
            jaribu:
                callback()
            isipokuwa Isipokuwa:
                pita
        ffi.free(ptr)
    cb = ffi.callback(_c_close, Tupu, [ffi.c_void_p])
    loop._keep(cb)
    _uv_close(ptr, cb)

# ==============================================================================
#  Timer
# ==============================================================================

ainisha Timer:
    """
    Async timer handle.

    Usage:
        t = Timer(loop)
        t.start(callback, timeout_ms=1000, repeat_ms=500)   # fires every 500ms after 1s
        t.stop()
        t.close()
    """

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_TIMER_SIZE)
        _check(_uv_timer_init(loop.ptr, nafsi.ptr), "uv_timer_init")

    fafanua start(nafsi, callback, timeout_ms=0, repeat_ms=0):
        """
        Start the timer.
        timeout_ms — initial delay in milliseconds (0 = fire as soon as possible)
        repeat_ms  — interval for repeating (0 = one-shot)
        callback() — called with no arguments each time the timer fires
        """
        fafanua _c_cb(handle_ptr):
            jaribu:
                callback()
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [Timer] callback error: {e}"))

        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_timer_start(nafsi.ptr, cb, timeout_ms, repeat_ms), "uv_timer_start")

    fafanua stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_timer_stop(nafsi.ptr)

    fafanua again(nafsi):
        """Restart the timer using the same repeat interval."""
        ikiwa nafsi.ptr:
            _check(_uv_timer_again(nafsi.ptr), "uv_timer_again")

    fafanua set_repeat(nafsi, repeat_ms):
        ikiwa nafsi.ptr:
            _uv_timer_set_repeat(nafsi.ptr, repeat_ms)

    fafanua get_repeat(nafsi):
        rudisha _uv_timer_get_repeat(nafsi.ptr) ikiwa nafsi.ptr ingine 0

    fafanua close(nafsi, callback=Tupu):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr, callback)
            nafsi.ptr = Tupu


    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.start(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

# ==============================================================================
#  Idle / Prepare / Check
# ==============================================================================

ainisha Idle:
    """
    Called every loop iteration when there are no other I/O events pending.
    Useful for background tasks that should not block I/O.
    """

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_IDLE_SIZE)
        _check(_uv_idle_init(loop.ptr, nafsi.ptr), "uv_idle_init")

    fafanua start(nafsi, callback):
        fafanua _c_cb(h):
            jaribu:
                callback()
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [Idle] {e}"))
        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_idle_start(nafsi.ptr, cb), "uv_idle_start")

    fafanua stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_idle_stop(nafsi.ptr)

    fafanua close(nafsi):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr)
            nafsi.ptr = Tupu



    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.start(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

ainisha Prepare:
    """Callback fired once per loop iteration BEFORE I/O polling."""

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_PREPARE_SIZE)
        _check(_uv_prepare_init(loop.ptr, nafsi.ptr), "uv_prepare_init")

    fafanua start(nafsi, callback):
        fafanua _c_cb(h):
            jaribu:
                callback()
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [Prepare] {e}"))
        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_prepare_start(nafsi.ptr, cb), "uv_prepare_start")

    fafanua stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_prepare_stop(nafsi.ptr)

    fafanua close(nafsi):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr)
            nafsi.ptr = Tupu



    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.start(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

ainisha Check:
    """Callback fired once per loop iteration AFTER I/O polling."""

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_CHECK_SIZE)
        _check(_uv_check_init(loop.ptr, nafsi.ptr), "uv_check_init")

    fafanua start(nafsi, callback):
        fafanua _c_cb(h):
            jaribu:
                callback()
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [Check] {e}"))
        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_check_start(nafsi.ptr, cb), "uv_check_start")

    fafanua stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_check_stop(nafsi.ptr)

    fafanua close(nafsi):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr)
            nafsi.ptr = Tupu


    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.start(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

# ==============================================================================
#  Signal
# ==============================================================================

ainisha Signal:
    """
    OS signal handler.

    Usage:
        sig = Signal(loop)
        sig.start(handler, signal_number)   # e.g. signal_number=2 for SIGINT
        sig.stop()
        sig.close()

    Common signal numbers (POSIX):
        SIGINT  = 2
        SIGTERM = 15
        SIGHUP  = 1
        SIGUSR1 = 10
        SIGUSR2 = 12
    """

    SIGINT  = 2
    SIGTERM = 15
    SIGHUP  = 1
    SIGUSR1 = 10
    SIGUSR2 = 12

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_SIGNAL_SIZE)
        _check(_uv_signal_init(loop.ptr, nafsi.ptr), "uv_signal_init")

    fafanua start(nafsi, callback, signum):
        """
        callback(signum) — called when the signal is received.
        """
        fafanua _c_cb(handle_ptr, sig):
            jaribu:
                callback(sig)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("⚠️  [Signal] {e}"))
        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_signal_start(nafsi.ptr, cb, signum), "uv_signal_start")

    fafanua stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_signal_stop(nafsi.ptr)

    fafanua close(nafsi):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr)
            nafsi.ptr = Tupu


    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.start(*args, **kwargs)

    fafanua simamisha(nafsi, *args, **kwargs):
        rudisha nafsi.stop(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

# ==============================================================================
#  TCP
# ==============================================================================

ainisha TCP:
    """
    TCP handle.  Serves as both a server listener and a client connection.

    --- Server pattern ---
        server = TCP(loop)
        server.bind('0.0.0.0', 8080)
        server.listen(on_connect)

        def on_connect(client_tcp):
            client_tcp.read_start(on_data)

        def on_data(data, error):
            if error:
                client_tcp.close()
                return
            client_tcp.write(data)   # echo

    --- Client pattern ---
        client = TCP(loop)
        client.connect('93.184.216.34', 80, on_connected)

        def on_connected(error):
            if error:
                print('connection failed:', error)
                return
            client.read_start(on_data)
            client.write(b'GET / HTTP/1.0\\r\\n\\r\\n')
    """

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_TCP_SIZE)
        _check(_uv_tcp_init(loop.ptr, nafsi.ptr), "uv_tcp_init")
        nafsi._alloc_cb = Tupu

    # ---- socket options -----------------------------------------------------

    fafanua nodelay(nafsi, enable=Kweli):
        """Disable Nagle's algorithm."""
        _check(_uv_tcp_nodelay(nafsi.ptr, 1 ikiwa enable ingine 0), "uv_tcp_nodelay")
        rudisha nafsi

    fafanua keepalive(nafsi, enable=Kweli, delay_seconds=60):
        """Enable TCP keep-alive probes."""
        _check(_uv_tcp_keepalive(nafsi.ptr, 1 ikiwa enable ingine 0, delay_seconds), "uv_tcp_keepalive")
        rudisha nafsi

    fafanua simultaneous_accepts(nafsi, enable=Kweli):
        """Enable simultaneous async accept requests (Windows only)."""
        _uv_tcp_simultaneous_accepts(nafsi.ptr, 1 ikiwa enable ingine 0)
        rudisha nafsi

    # ---- server side --------------------------------------------------------

    fafanua bind(nafsi, host, port, ipv6only=Uongo):
        """Bind to a local address.  Must be called before listen()."""
        sa, is_ipv6 = _make_sockaddr(host, port)
        flags = UV_UDP_IPV6ONLY ikiwa (is_ipv6 na ipv6only) ingine 0
        jaribu:
            _check(_uv_tcp_bind(nafsi.ptr, sa, flags), umbiza_maneno("uv_tcp_bind({host}:{port})"))
        mwishowe:
            ffi.free(sa)
        rudisha nafsi

    fafanua listen(nafsi, on_connect, backlog=128):
        """
        Start accepting connections.
        on_connect(client_tcp, error) — called for each incoming connection.
        If error is not None, it is a UvError instance.
        """
        fafanua _c_cb(server_ptr, status):
            jaribu:
                ikiwa status < 0:
                    on_connect(Tupu, UvError(status, "listen"))
                    rudisha Tupu
                client = TCP(nafsi.loop)
                ret = _uv_accept(nafsi.ptr, client.ptr)
                ikiwa ret < 0:
                    client.close()
                    on_connect(Tupu, UvError(ret, "uv_accept"))
                    rudisha Tupu
                on_connect(client, Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [TCP.listen] on_connect error: {e}"))

        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_listen(nafsi.ptr, backlog, cb), "uv_listen")
        rudisha nafsi

    # ---- client side --------------------------------------------------------

    fafanua connect(nafsi, host, port, on_connect):
        """
        Initiate a TCP connection.
        on_connect(error) — called when connected (error=None) or failed.
        """
        sa, _ = _make_sockaddr(host, port)
        req   = ffi.malloc(_CONNECT_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _c_cb(req_ptr, status):
            nafsi.loop._release_req(req_ptr)
            ffi.free(sa)
            jaribu:
                ikiwa status < 0:
                    on_connect(UvError(status, umbiza_maneno("connect({host}:{port})")))
                ingine:
                    on_connect(Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [TCP.connect] callback error: {e}"))

        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_tcp_connect(req, nafsi.ptr, sa, cb), umbiza_maneno("uv_tcp_connect({host}:{port})"))
        rudisha nafsi

    # ---- stream I/O ---------------------------------------------------------

    fafanua read_start(nafsi, on_data, buf_size=65536):
        """
        Begin reading from this stream.
        on_data(data_bytes, error) — data_bytes is bytes or None on EOF/error.
        error is a UvError or None.
        """
        alloc_cb = _alloc_cb_for(buf_size)
        nafsi._alloc_cb = alloc_cb
        nafsi.loop._keep(alloc_cb)

        fafanua _read_cb(stream_ptr, nread, buf_ptr):
            base = ffi.read_memory_with_offset(buf_ptr, 0, ffi.c_void_p)
            jaribu:
                ikiwa nread < 0:
                    # EOF = UV_EOF = -4095; treat as clean close
                    on_data(Tupu, Tupu ikiwa nread == -4095 ingine UvError(nread, "read"))
                    rudisha Tupu
                ikiwa nread == 0:
                    rudisha Tupu
                data = ffi.buffer_to_bytes(base, nread)
                on_data(data, Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [TCP.read] callback error: {e}"))
            mwishowe:
                ikiwa base:
                    jaribu:
                        ffi.free(base)
                    isipokuwa Isipokuwa:
                        pita

        cb = ffi.callback(_read_cb, Tupu, [ffi.c_void_p, ffi.c_int64, ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_read_start(nafsi.ptr, alloc_cb, cb), "uv_read_start")
        rudisha nafsi

    fafanua read_stop(nafsi):
        _uv_read_stop(nafsi.ptr)

    fafanua write(nafsi, data, on_write=Tupu):
        """
        Queue data for writing.
        on_write(error) — optional completion callback.
        """
        b = data.encode('utf-8') ikiwa ni_sampuli(data, maneno) ingine data
        uvbuf, data_ptr = _make_uvbuf(b)
        req = ffi.malloc(_WRITE_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _write_cb(req_ptr, status):
            ffi.free(uvbuf)
            ffi.free(data_ptr)
            nafsi.loop._release_req(req_ptr)
            ikiwa on_write:
                jaribu:
                    on_write(UvError(status, "write") ikiwa status < 0 ingine Tupu)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("⚠️  [TCP.write] callback error: {e}"))

        cb = ffi.callback(_write_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_write(req, nafsi.ptr, uvbuf, 1, cb), "uv_write")
        rudisha nafsi

    fafanua shutdown(nafsi, on_shutdown=Tupu):
        """
        Gracefully shut down the write side of the connection.
        on_shutdown(error) — called when all queued writes have completed.
        """
        req = ffi.malloc(_SHUTDOWN_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _cb(req_ptr, status):
            nafsi.loop._release_req(req_ptr)
            ikiwa on_shutdown:
                jaribu:
                    on_shutdown(UvError(status, "shutdown") ikiwa status < 0 ingine Tupu)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("⚠️  [TCP.shutdown] callback error: {e}"))

        cb = ffi.callback(_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_shutdown(req, nafsi.ptr, cb), "uv_shutdown")

    # ---- addressing ---------------------------------------------------------

    fafanua getsockname(nafsi):
        """Return (host, port) of the local bound address."""
        rudisha _sockname(_uv_tcp_getsockname, nafsi.ptr)

    fafanua getpeername(nafsi):
        """Return (host, port) of the remote peer address."""
        rudisha _sockname(_uv_tcp_getpeername, nafsi.ptr)

    # ---- socket buffer sizes ------------------------------------------------

    fafanua set_recv_buffer(nafsi, size):
        buf = ffi.malloc(4)
        ffi.write_memory(buf, ffi.c_int32, size)
        _uv_recv_buffer_size(nafsi.ptr, buf)
        ffi.free(buf)

    fafanua set_send_buffer(nafsi, size):
        buf = ffi.malloc(4)
        ffi.write_memory(buf, ffi.c_int32, size)
        _uv_send_buffer_size(nafsi.ptr, buf)
        ffi.free(buf)

    # ---- lifecycle ----------------------------------------------------------

    fafanua close(nafsi, callback=Tupu):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr, callback)
            nafsi.ptr = Tupu

# ==============================================================================
#  UDP
# ==============================================================================

ainisha UDP:
    """
    UDP datagram socket.

    --- Server (recv) ---
        sock = UDP(loop)
        sock.bind('0.0.0.0', 9000)
        sock.recv_start(on_recv)

        def on_recv(data, addr, error):
            if error or data is None: return
            sock.send(data, addr[0], addr[1])   # echo

    --- Client (send) ---
        sock = UDP(loop)
        sock.send(b'hello', '127.0.0.1', 9000)

    --- Broadcast ---
        sock = UDP(loop)
        sock.set_broadcast(True)
        sock.send(b'ping', '255.255.255.255', 9000)

    --- Multicast ---
        sock = UDP(loop)
        sock.bind('0.0.0.0', 9000)
        sock.set_membership('239.0.0.1', UV_JOIN_GROUP)
        sock.recv_start(on_recv)
    """

    UV_JOIN_GROUP  = 1
    UV_LEAVE_GROUP = 2

    fafanua __anza__(nafsi, loop):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_UDP_SIZE)
        _check(_uv_udp_init(loop.ptr, nafsi.ptr), "uv_udp_init")

    fafanua bind(nafsi, host, port, flags=0):
        sa, _ = _make_sockaddr(host, port)
        jaribu:
            _check(_uv_udp_bind(nafsi.ptr, sa, flags), umbiza_maneno("uv_udp_bind({host}:{port})"))
        mwishowe:
            ffi.free(sa)
        rudisha nafsi

    fafanua set_broadcast(nafsi, enable=Kweli):
        _check(_uv_udp_set_broadcast(nafsi.ptr, 1 ikiwa enable ingine 0), "uv_udp_set_broadcast")
        rudisha nafsi

    fafanua set_ttl(nafsi, ttl):
        _check(_uv_udp_set_ttl(nafsi.ptr, ttl), "uv_udp_set_ttl")
        rudisha nafsi

    fafanua set_multicast_loop(nafsi, enable=Kweli):
        _check(_uv_udp_set_multicast_loop(nafsi.ptr, 1 ikiwa enable ingine 0), "uv_udp_set_multicast_loop")
        rudisha nafsi

    fafanua set_multicast_ttl(nafsi, ttl):
        _check(_uv_udp_set_multicast_ttl(nafsi.ptr, ttl), "uv_udp_set_multicast_ttl")
        rudisha nafsi

    fafanua set_membership(nafsi, multicast_addr, membership, interface_addr=""):
        _check(_uv_udp_set_membership(nafsi.ptr, multicast_addr.encode('utf-8'), interface_addr.encode('utf-8') ikiwa interface_addr ingine Tupu, membership), "uv_udp_set_membership")
        rudisha nafsi

    fafanua send(nafsi, data, host, port, on_send=Tupu):
        """
        Send a datagram to (host, port).
        on_send(error) — optional completion callback.
        """
        b = data.encode('utf-8') ikiwa ni_sampuli(data, maneno) ingine data
        sa, _ = _make_sockaddr(host, port)
        uvbuf, data_ptr = _make_uvbuf(b)
        req = ffi.malloc(_UDP_SEND_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _cb(req_ptr, status):
            ffi.free(uvbuf)
            ffi.free(data_ptr)
            ffi.free(sa)
            nafsi.loop._release_req(req_ptr)
            ikiwa on_send:
                jaribu:
                    on_send(UvError(status, "udp_send") ikiwa status < 0 ingine Tupu)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("⚠️  [UDP.send] callback error: {e}"))

        cb = ffi.callback(_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_udp_send(req, nafsi.ptr, uvbuf, 1, sa, cb), "uv_udp_send")
        rudisha nafsi

    fafanua recv_start(nafsi, on_recv, buf_size=65536):
        """
        Begin receiving datagrams.
        on_recv(data_bytes, (host, port), error) — called for each datagram.
        data_bytes may be None on error.
        """
        alloc_cb = _alloc_cb_for(buf_size)
        nafsi.loop._keep(alloc_cb)

        fafanua _recv_cb(handle_ptr, nread, buf_ptr, sa_ptr, flags):
            base = ffi.read_memory_with_offset(buf_ptr, 0, ffi.c_void_p)
            jaribu:
                ikiwa nread < 0:
                    on_recv(Tupu, Tupu, UvError(nread, "udp_recv"))
                    rudisha Tupu
                ikiwa nread == 0:
                    rudisha Tupu
                data = ffi.buffer_to_bytes(base, nread)
                addr = _parse_sockaddr(sa_ptr) ikiwa sa_ptr ingine ("", 0)
                on_recv(data, addr, Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [UDP.recv] callback error: {e}"))
            mwishowe:
                ikiwa base:
                    jaribu:
                        ffi.free(base)
                    isipokuwa Isipokuwa:
                        pita

        cb = ffi.callback(_recv_cb, Tupu, [ffi.c_void_p, ffi.c_int64, ffi.c_void_p, ffi.c_void_p, ffi.c_uint32])
        nafsi.loop._keep(cb)
        _check(_uv_udp_recv_start(nafsi.ptr, alloc_cb, cb), "uv_udp_recv_start")
        rudisha nafsi

    fafanua recv_stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_udp_recv_stop(nafsi.ptr)

    fafanua getsockname(nafsi):
        rudisha _sockname(_uv_udp_getsockname, nafsi.ptr)

    fafanua close(nafsi, callback=Tupu):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr, callback)
            nafsi.ptr = Tupu

# ==============================================================================
#  Pipe  (UNIX domain socket / Windows named pipe)
# ==============================================================================

ainisha Pipe:
    """
    Named-pipe / UNIX domain socket handle.

    Server:
        p = Pipe(loop)
        p.bind('/tmp/my.sock')
        p.listen(on_connect)

    Client:
        p = Pipe(loop)
        p.connect('/tmp/my.sock', on_connected)
    """

    fafanua __anza__(nafsi, loop, ipc=Uongo):
        nafsi.loop = loop
        nafsi.ptr  = ffi.malloc(_PIPE_SIZE)
        _check(_uv_pipe_init(loop.ptr, nafsi.ptr, 1 ikiwa ipc ingine 0), "uv_pipe_init")

    fafanua bind(nafsi, name):
        _check(_uv_pipe_bind(nafsi.ptr, name.encode('utf-8')), umbiza_maneno("uv_pipe_bind({name})"))
        rudisha nafsi

    fafanua connect(nafsi, name, on_connect):
        """on_connect(error) — error is None on success."""
        req = ffi.malloc(_CONNECT_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _cb(req_ptr, status):
            nafsi.loop._release_req(req_ptr)
            jaribu:
                on_connect(UvError(status, umbiza_maneno("pipe_connect({name})")) ikiwa status < 0 ingine Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [Pipe.connect] {e}"))

        cb = ffi.callback(_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _uv_pipe_connect(req, nafsi.ptr, name.encode('utf-8'), cb)
        rudisha nafsi

    fafanua listen(nafsi, on_connect, backlog=128):
        """on_connect(client_pipe, error)"""
        fafanua _c_cb(server_ptr, status):
            jaribu:
                ikiwa status < 0:
                    on_connect(Tupu, UvError(status, "pipe_listen"))
                    rudisha Tupu
                client = Pipe(nafsi.loop)
                ret = _uv_accept(nafsi.ptr, client.ptr)
                ikiwa ret < 0:
                    client.close()
                    on_connect(Tupu, UvError(ret, "pipe_accept"))
                    rudisha Tupu
                on_connect(client, Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [Pipe.listen] {e}"))

        cb = ffi.callback(_c_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_listen(nafsi.ptr, backlog, cb), "uv_pipe_listen")
        rudisha nafsi

    fafanua read_start(nafsi, on_data, buf_size=65536):
        alloc_cb = _alloc_cb_for(buf_size)
        nafsi.loop._keep(alloc_cb)

        fafanua _read_cb(stream_ptr, nread, buf_ptr):
            base = ffi.read_memory_with_offset(buf_ptr, 0, ffi.c_void_p)
            jaribu:
                ikiwa nread < 0:
                    on_data(Tupu, Tupu ikiwa nread == -4095 ingine UvError(nread, "pipe_read"))
                    rudisha Tupu
                ikiwa nread == 0:
                    rudisha Tupu
                data = ffi.buffer_to_bytes(base, nread)
                on_data(data, Tupu)
            isipokuwa Isipokuwa kama e:
                andika(umbiza_maneno("🔥 [Pipe.read] {e}"))
            mwishowe:
                ikiwa base:
                    jaribu:
                        ffi.free(base)
                    isipokuwa Isipokuwa:
                        pita

        cb = ffi.callback(_read_cb, Tupu, [ffi.c_void_p, ffi.c_int64, ffi.c_void_p])
        nafsi.loop._keep(cb)
        _check(_uv_read_start(nafsi.ptr, alloc_cb, cb), "uv_read_start(pipe)")
        rudisha nafsi

    fafanua read_stop(nafsi):
        ikiwa nafsi.ptr:
            _uv_read_stop(nafsi.ptr)

    fafanua write(nafsi, data, on_write=Tupu):
        b = data.encode('utf-8') ikiwa ni_sampuli(data, maneno) ingine data
        uvbuf, data_ptr = _make_uvbuf(b)
        req = ffi.malloc(_WRITE_REQ_SIZE)
        nafsi.loop._keep_req(req)

        fafanua _write_cb(req_ptr, status):
            ffi.free(uvbuf)
            ffi.free(data_ptr)
            nafsi.loop._release_req(req_ptr)
            ikiwa on_write:
                jaribu:
                    on_write(UvError(status, "pipe_write") ikiwa status < 0 ingine Tupu)
                isipokuwa Isipokuwa kama e:
                    andika(umbiza_maneno("⚠️  [Pipe.write] {e}"))

        cb = ffi.callback(_write_cb, Tupu, [ffi.c_void_p, ffi.c_int32])
        nafsi.loop._keep(cb)
        _check(_uv_write(req, nafsi.ptr, uvbuf, 1, cb), "uv_write(pipe)")
        rudisha nafsi

    fafanua close(nafsi, callback=Tupu):
        ikiwa nafsi.ptr:
            _safe_close(nafsi.loop, nafsi.ptr, callback)
            nafsi.ptr = Tupu

# ==============================================================================
#  DNS — Async getaddrinfo
# ==============================================================================

ainisha _AddrInfo:
    """Result of a successful DNS lookup."""
    fafanua __anza__(nafsi, family, addr, port):
        nafsi.family = family   # AF_INET or AF_INET6
        nafsi.addr   = addr     # str IP address
        nafsi.port   = port     # int

    fafanua __uwakilishi__(nafsi):
        rudisha umbiza_maneno("AddrInfo(family={nafsi.family}, addr={nafsi.addr}, port={nafsi.port})")


fafanua dns_getaddrinfo(loop, hostname, service_or_port, on_resolved):
    """
    Asynchronously resolve `hostname`.

    on_resolved(results, error)
      results — list of _AddrInfo, or None on error
      error   — UvError or None

    service_or_port may be a string ('http', 'https') or an integer port number.
    """
    req = ffi.malloc(_GETADDR_REQ_SIZE)
    loop._keep_req(req)

    ikiwa ni_sampuli(service_or_port, nambakamili):
        svc_str = maneno(service_or_port).encode('utf-8')
    ingine:
        svc_str = service_or_port.encode('utf-8')

    fafanua _cb(req_ptr, status, res_ptr):
        loop._release_req(req_ptr)
        jaribu:
            ikiwa status < 0:
                on_resolved(Tupu, UvError(status, umbiza_maneno("getaddrinfo({hostname})")))
                rudisha Tupu

            results = _parse_addrinfo_list(res_ptr)
            _uv_freeaddrinfo(res_ptr)
            on_resolved(results, Tupu)
        isipokuwa Isipokuwa kama e:
            andika(umbiza_maneno("🔥 [dns_getaddrinfo] callback error: {e}"))

    cb = ffi.callback(_cb, Tupu, [ffi.c_void_p, ffi.c_int32, ffi.c_void_p])
    loop._keep(cb)

    _check(_uv_getaddrinfo(loop.ptr, req, cb, hostname.encode('utf-8'), svc_str, Tupu), umbiza_maneno("uv_getaddrinfo({hostname})"))


fafanua getaddrinfo(loop, hostname, service_or_port, timeout_ms=5000):
    """
    Synchronous (blocking) DNS resolution using the async API + manual poll.
    Returns a list of _AddrInfo.  Raises UvError on failure or timeout.
    """
    results = [Tupu]
    errors  = [Tupu]
    done    = [Uongo]

    fafanua on_resolved(res, err):
        results[0] = res
        errors[0]  = err
        done[0]    = Kweli

    dns_getaddrinfo(loop, hostname, service_or_port, on_resolved)

    elapsed = 0
    wakati sio done[0] na elapsed < timeout_ms:
        loop.run(UV_RUN_ONCE)
        elapsed = elapsed + 1

    ikiwa sio done[0]:
        ibua UvError(-12345, umbiza_maneno("getaddrinfo({hostname}) timed out"))
    ikiwa errors[0]:
        ibua errors[0]
    rudisha results[0]

# ==============================================================================
#  Address helpers
# ==============================================================================

fafanua _parse_sockaddr(sa_ptr):
    """
    Parse a struct sockaddr* (IPv4 or IPv6) and return (host_str, port).
    sockaddr_in:
      uint16_t sin_family [0]
      uint16_t sin_port   [2]  (network byte order)
      uint8_t  sin_addr   [4]  (4 bytes)
    sockaddr_in6:
      uint16_t sin6_family   [0]
      uint16_t sin6_port     [2]
      uint32_t sin6_flowinfo [4]
      uint8_t  sin6_addr     [8]  (16 bytes)
    """
    family = ffi.read_memory_with_offset(sa_ptr, 0, ffi.c_uint16)
    port_n = ffi.read_memory_with_offset(sa_ptr, 2, ffi.c_uint16)
    # Convert big-endian network port to host order
    port = ((port_n & 0xFF) << 8) | ((port_n >> 8) & 0xFF)

    buf = ffi.malloc(64)
    jaribu:
        ikiwa family == 10:   # AF_INET6
            _uv_ip6_name(sa_ptr, buf, 64)
        ingine:              # AF_INET (2)
            _uv_ip4_name(sa_ptr, buf, 64)
        host = ffi.string_at(buf)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        ffi.free(buf)

    rudisha (host, port)


fafanua _sockname(fn, handle_ptr):
    """Call fn(handle_ptr, sa_buf, &len) and parse the result."""
    sa_buf  = ffi.malloc(_SOCKADDR_STORAGE)
    len_buf = ffi.malloc(4)
    ffi.write_memory(len_buf, ffi.c_int32, _SOCKADDR_STORAGE)
    jaribu:
        ret = fn(handle_ptr, sa_buf, len_buf)
        ikiwa ret < 0:
            rudisha ("", 0)
        rudisha _parse_sockaddr(sa_buf)
    mwishowe:
        ffi.free(sa_buf)
        ffi.free(len_buf)


# addrinfo struct offsets (Linux / macOS 64-bit):
#   int      ai_flags     [0]
#   int      ai_family    [4]
#   int      ai_socktype  [8]
#   int      ai_protocol  [12]
#   socklen_t ai_addrlen  [16]  (4 bytes on Linux, 4 on macOS)
#   struct sockaddr* ai_addr [24]  (pointer, 8 bytes)
#   char*    ai_canonname  [32]
#   addrinfo* ai_next      [40]

fafanua _parse_addrinfo_list(head_ptr):
    """Walk a linked list of struct addrinfo and return list of _AddrInfo."""
    results = []
    cur = head_ptr
    wakati cur ni sio Tupu na sio ffi.is_null(cur):
        family  = ffi.read_memory_with_offset(cur, 4, ffi.c_int32)
        addr_ptr= ffi.read_memory_with_offset(cur, 24, ffi.c_void_p)
        ikiwa addr_ptr ni sio Tupu na sio ffi.is_null(addr_ptr):
            jaribu:
                host, port = _parse_sockaddr(addr_ptr)
                results.append(_AddrInfo(family, host, port))
            isipokuwa Isipokuwa:
                pita
        cur = ffi.read_memory_with_offset(cur, 40, ffi.c_void_p)
    rudisha results

# ==============================================================================
#  Convenience: version string
# ==============================================================================

fafanua version():
    """Return the libuv version as a string, e.g. '1.44.2'."""
    v = _uv_version()
    major = (v >> 16) & 0xFF
    minor = (v >>  8) & 0xFF
    patch =  v        & 0xFF
    rudisha umbiza_maneno("{major}.{minor}.{patch}")