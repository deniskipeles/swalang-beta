"""
MbedTLS wrapper for Swalang.
Covers: Hashing, HMAC, AES-CBC, AES-GCM, Base64, CSPRNG, TLS, X.509
"""

leta ffi
leta sys

# ==============================================================================
#  Constants
# ==============================================================================

MBEDTLS_DECRYPT         = 0
MBEDTLS_ENCRYPT         = 1
MBEDTLS_CIPHER_ID_AES   = 2
MBEDTLS_SSL_IS_CLIENT   = 0
MBEDTLS_SSL_IS_SERVER   = 1
MBEDTLS_SSL_TRANSPORT_STREAM   = 0
MBEDTLS_SSL_TRANSPORT_DATAGRAM = 1
MBEDTLS_SSL_PRESET_DEFAULT     = 0

# Opaque struct sizes — padded generously so we never underestimate
_CTX_MD         = 256
_CTX_AES        = 512
_CTX_GCM        = 512
_CTX_ENTROPY    = 8192
_CTX_CTR_DRBG   = 2048
_CTX_SSL        = 8192
_CTX_SSL_CONFIG = 8192
_CTX_X509_CRT   = 8192

# ==============================================================================
#  Library Loading
# ==============================================================================

ainisha MbedError(Exception):
    pita

fafanua _try_load(names):
    kwa name katika names:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    rudisha Tupu

# On Linux, crypto symbols live in libtfpsacrypto (= libmbedcrypto in this
# mbedtls release). TLS symbols are in libmbedtls, X.509 in libmbedx509.
# On Windows, everything is merged into a single libmbedtls.dll.

_base = "bin"

ikiwa sys.platform == "linux":
    _lib_crypto = _try_load([
        _base + "/x86_64-linux/mbedtls/libtfpsacrypto.so",
        "libtfpsacrypto.so",
        _base + "/x86_64-linux/mbedtls/libmbedcrypto.so",
        "libmbedcrypto.so",
    ])
    _lib_x509 = _try_load([
        _base + "/x86_64-linux/mbedtls/libmbedx509.so",
        "libmbedx509.so",
    ])
    _lib_tls = _try_load([
        _base + "/x86_64-linux/mbedtls/libmbedtls.so",
        "libmbedtls.so",
    ])
ikiwaingine sys.platform == "windows":
    _lib_tls = _try_load([
        _base + "/x86_64-windows-gnu/mbedtls/libmbedtls.dll",
        "libmbedtls.dll",
    ])
    _lib_crypto = _lib_tls
    _lib_x509   = _lib_tls
ingine:
    _lib_crypto = _try_load(["libmbedcrypto.dylib"])
    _lib_x509   = _try_load(["libmbedx509.dylib"])
    _lib_tls    = _try_load(["libmbedtls.dylib"])

CRYPTO_AVAILABLE = _lib_crypto ni sio Tupu
TLS_AVAILABLE    = _lib_tls    ni sio Tupu
X509_AVAILABLE   = _lib_x509   ni sio Tupu

# ==============================================================================
#  Function Bindings — Crypto / Hash / HMAC
# ==============================================================================

ikiwa CRYPTO_AVAILABLE:
    _md_info_from_string = _lib_crypto.mbedtls_md_info_from_string(
        [ffi.c_char_p], ffi.c_void_p)
    _md_get_size = _lib_crypto.mbedtls_md_get_size(
        [ffi.c_void_p], ffi.c_uchar)
    _md_init   = _lib_crypto.mbedtls_md_init(  [ffi.c_void_p], Tupu)
    _md_free   = _lib_crypto.mbedtls_md_free(  [ffi.c_void_p], Tupu)
    _md_setup  = _lib_crypto.mbedtls_md_setup( [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
    _md_starts = _lib_crypto.mbedtls_md_starts([ffi.c_void_p], ffi.c_int32)
    _md_update = _lib_crypto.mbedtls_md_update([ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _md_finish = _lib_crypto.mbedtls_md_finish([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
    _md_oneshot = _lib_crypto.mbedtls_md(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64, ffi.c_char_p], ffi.c_int32)

    _aes_init       = _lib_crypto.mbedtls_aes_init(   [ffi.c_void_p], Tupu)
    _aes_free       = _lib_crypto.mbedtls_aes_free(   [ffi.c_void_p], Tupu)
    _aes_setkey_enc = _lib_crypto.mbedtls_aes_setkey_enc(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
    _aes_setkey_dec = _lib_crypto.mbedtls_aes_setkey_dec(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
    _aes_crypt_cbc  = _lib_crypto.mbedtls_aes_crypt_cbc(
        [ffi.c_void_p, ffi.c_int32, ffi.c_uint64,
         ffi.c_char_p, ffi.c_char_p, ffi.c_char_p], ffi.c_int32)

    _gcm_init    = _lib_crypto.mbedtls_gcm_init(   [ffi.c_void_p], Tupu)
    _gcm_free    = _lib_crypto.mbedtls_gcm_free(   [ffi.c_void_p], Tupu)
    _gcm_setkey  = _lib_crypto.mbedtls_gcm_setkey(
        [ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
    _gcm_crypt_and_tag = _lib_crypto.mbedtls_gcm_crypt_and_tag(
        [ffi.c_void_p, ffi.c_int32, ffi.c_uint64,
         ffi.c_char_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_char_p,
         ffi.c_uint64, ffi.c_char_p], ffi.c_int32)
    _gcm_auth_decrypt = _lib_crypto.mbedtls_gcm_auth_decrypt(
        [ffi.c_void_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_uint64,
         ffi.c_char_p, ffi.c_char_p], ffi.c_int32)

    _b64_encode = _lib_crypto.mbedtls_base64_encode(
        [ffi.c_char_p, ffi.c_uint64, ffi.c_void_p,
         ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _b64_decode = _lib_crypto.mbedtls_base64_decode(
        [ffi.c_char_p, ffi.c_uint64, ffi.c_void_p,
         ffi.c_char_p, ffi.c_uint64], ffi.c_int32)

    _entropy_init = _lib_crypto.mbedtls_entropy_init([ffi.c_void_p], Tupu)
    _entropy_free = _lib_crypto.mbedtls_entropy_free([ffi.c_void_p], Tupu)
    _drbg_init    = _lib_crypto.mbedtls_ctr_drbg_init([ffi.c_void_p], Tupu)
    _drbg_free    = _lib_crypto.mbedtls_ctr_drbg_free([ffi.c_void_p], Tupu)
    _drbg_seed    = _lib_crypto.mbedtls_ctr_drbg_seed(
        [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
         ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _drbg_random  = _lib_crypto.mbedtls_ctr_drbg_random(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _drbg_random_ptr = _lib_crypto.get_address("mbedtls_ctr_drbg_random")
    
    _entropy_func = _lib_crypto.mbedtls_entropy_func(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _entropy_ptr = _lib_crypto.get_address("mbedtls_entropy_func")

ikiwa TLS_AVAILABLE:
    _ssl_init        = _lib_tls.mbedtls_ssl_init(        [ffi.c_void_p], Tupu)
    _ssl_free        = _lib_tls.mbedtls_ssl_free(        [ffi.c_void_p], Tupu)
    _ssl_cfg_init    = _lib_tls.mbedtls_ssl_config_init( [ffi.c_void_p], Tupu)
    _ssl_cfg_free    = _lib_tls.mbedtls_ssl_config_free( [ffi.c_void_p], Tupu)
    _ssl_cfg_defaults = _lib_tls.mbedtls_ssl_config_defaults(
        [ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32], ffi.c_int32)
    _ssl_conf_authmode = _lib_tls.mbedtls_ssl_conf_authmode(
        [ffi.c_void_p, ffi.c_int32], Tupu)
    _ssl_conf_ca_chain = _lib_tls.mbedtls_ssl_conf_ca_chain(
        [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
    jaribu:
        _ssl_conf_rng  = _lib_tls.mbedtls_ssl_conf_rng([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
    isipokuwa ffi.FFIError:
        _ssl_conf_rng = Tupu
    _ssl_setup     = _lib_tls.mbedtls_ssl_setup(
        [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _ssl_set_hostname = _lib_tls.mbedtls_ssl_set_hostname(
        [ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
    _ssl_set_bio   = _lib_tls.mbedtls_ssl_set_bio(
        [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
         ffi.c_void_p, ffi.c_void_p], Tupu)
    _ssl_handshake = _lib_tls.mbedtls_ssl_handshake(
        [ffi.c_void_p], ffi.c_int32)
    _ssl_read      = _lib_tls.mbedtls_ssl_read(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _ssl_write     = _lib_tls.mbedtls_ssl_write(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _ssl_close     = _lib_tls.mbedtls_ssl_close_notify(
        [ffi.c_void_p], ffi.c_int32)
    _ssl_get_verify_result = _lib_tls.mbedtls_ssl_get_verify_result(
        [ffi.c_void_p], ffi.c_uint32)

    jaribu:
        _net_send_ptr = _lib_tls.get_address("mbedtls_net_send")
        _net_recv_ptr = _lib_tls.get_address("mbedtls_net_recv")
    isipokuwa Exception:
        _net_send_ptr = Tupu
        _net_recv_ptr = Tupu

ikiwa X509_AVAILABLE:
    _x509_init      = _lib_x509.mbedtls_x509_crt_init(  [ffi.c_void_p], Tupu)
    _x509_free      = _lib_x509.mbedtls_x509_crt_free(  [ffi.c_void_p], Tupu)
    _x509_parse     = _lib_x509.mbedtls_x509_crt_parse(
        [ffi.c_void_p, ffi.c_char_p, ffi.c_uint64], ffi.c_int32)
    _x509_parse_file = _lib_x509.mbedtls_x509_crt_parse_file(
        [ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
    _x509_verify    = _lib_x509.mbedtls_x509_crt_verify(
        [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
         ffi.c_char_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _x509_info      = _lib_x509.mbedtls_x509_crt_info(
        [ffi.c_char_p, ffi.c_uint64, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)

# ==============================================================================
#  Helpers
# ==============================================================================

fafanua _check(ret, label):
    ikiwa ret != 0:
        ibua MbedError(format_str("{label} failed with code {ret:#010x}"))

fafanua _require_crypto():
    ikiwa sio CRYPTO_AVAILABLE:
        ibua MbedError("MbedTLS crypto library not available")

fafanua _require_tls():
    ikiwa sio TLS_AVAILABLE:
        ibua MbedError("MbedTLS TLS library not available")

fafanua _require_x509():
    ikiwa sio X509_AVAILABLE:
        ibua MbedError("MbedTLS X.509 library not available")

fafanua _to_bytes(data):
    ikiwa ni_sampuli(data, maneno):
        rudisha data.encode("utf-8")
    rudisha data

# ==============================================================================
#  Hash
# ==============================================================================

ainisha Hash:
    """
    Streaming hash context. Mirrors hashlib's interface.

    Usage:
        h = Hash("SHA256")
        h.update(b"hello")
        print(h.hexdigest())

        # one-shot
        h2 = Hash("SHA256", b"hello world")
        digest = h2.digest()
        h2.free()
    """
    fafanua __anza__(nafsi, algorithm, data=b''):
        _require_crypto()
        nafsi.name = algorithm.upper()
        nafsi._freed = Uongo

        nafsi._info = _md_info_from_string(nafsi.name.encode("utf-8"))
        ikiwa nafsi._info.Address == 0:
            ibua MbedError(format_str("Unknown hash algorithm: '{nafsi.name}'"))

        size_val = _md_get_size(nafsi._info)
        nafsi.digest_size = nambakamili(maneno(size_val))
        nafsi._ctx = ffi.malloc(_CTX_MD)

        jaribu:
            _md_init(nafsi._ctx)
            _check(_md_setup(nafsi._ctx, nafsi._info, 0), "md_setup")
            nafsi._initial_starts() # Call new method to setup initial state
            ikiwa data:
                nafsi.update(data)
        isipokuwa MbedError:
            nafsi.free()
            ibua

    fafanua _initial_starts(nafsi):
        # This method is for initial setup. Subsequent restarts should use _restart()
        _check(_md_starts(nafsi._ctx), "md_starts")

    fafanua _restart(nafsi):
        # This restarts the hash context to its initial empty state.
        # It's called after digest() if reuse is intended.
        _check(_md_starts(nafsi._ctx), "md_starts (restart)")

    fafanua update(nafsi, data):
        ikiwa nafsi._freed:
            ibua MbedError("Hash context already freed")
        b = _to_bytes(data)
        _check(_md_update(nafsi._ctx, b, urefu(b)), "md_update")

    fafanua digest(nafsi):
        ikiwa nafsi._freed:
            ibua MbedError("Hash context already freed")
        out = ffi.malloc(nafsi.digest_size)
        jaribu:
            _check(_md_finish(nafsi._ctx, out), "md_finish")
            result = ffi.buffer_to_bytes(out, nafsi.digest_size)
            nafsi._restart() # Automatically restart for reuse
            rudisha result
        mwishowe:
            ffi.free(out)

    fafanua hexdigest(nafsi):
        raw = nafsi.digest()
        hex_chars = "0123456789abcdef"
        result = ""
        kwa b katika raw:
            result = result + hex_chars[b // 16] + hex_chars[b % 16]
        rudisha result

    fafanua copy(nafsi):
        """Return a new Hash with identical state by re-hashing is not
        supported; use the one-shot helpers for cloning patterns."""
        # This is a limitation of the underlying mbedtls API for context cloning.
        # The HMAC implementation below works around this.
        ibua MbedError("copy() not supported for Hash contexts directly")

    fafanua free(nafsi):
        ikiwa sio nafsi._freed na nafsi._ctx:
            _md_free(nafsi._ctx)
            ffi.free(nafsi._ctx)
            nafsi._ctx = Tupu
            nafsi._freed = Kweli


    fafanua sasisha(nafsi, *args, **kwargs):
        rudisha nafsi.update(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.free(*args, **kwargs)

# ==============================================================================
#  HMAC (Pure Swalang Implementation using Hash)
# ==============================================================================

ainisha HMAC:
    """
    HMAC context implemented in pure Swalang using the MbedTLS Hash primitive.
    Bypasses MbedTLS 4.0/PSA MAC API instability.

    Usage:
        h = HMAC("SHA256", b"secret-key")
        h.update(b"message")
        print(h.hexdigest())
        h.free()
    """
    fafanua __anza__(nafsi, algorithm, key, data=b''):
        _require_crypto()
        nafsi.algorithm = algorithm.upper()
        nafsi._freed = Uongo
        key = _to_bytes(key)

        # Determine block size based on algorithm
        ikiwa nafsi.algorithm katika ["SHA512", "SHA384"]:
            nafsi.block_size = 128 # 1024 bits
        ingine: # SHA256, SHA1, MD5
            nafsi.block_size = 64  # 512 bits

        # Initialize a temporary hash to get digest size and validate algorithm
        temp_hash = Hash(nafsi.algorithm)
        nafsi.digest_size = temp_hash.digest_size
        temp_hash.free()

        # Step 1: Key processing
        ikiwa urefu(key) > nafsi.block_size:
            # Keys longer than block_size are hashed
            key_hash = Hash(nafsi.algorithm, key)
            key = key_hash.digest()
            key_hash.free()
            
        ikiwa urefu(key) < nafsi.block_size:
            # Keys shorter than block_size are zero-padded
            pad_len = nafsi.block_size - urefu(key)
            zero_pad = b'\x00' * pad_len
            key = key + zero_pad

        # Step 2: Inner and Outer padded keys
        ipad_list = []
        opad_list = []
        kwa i katika pengo(nafsi.block_size):
            ipad_list.append(key[i] ^ 0x36)
            opad_list.append(key[i] ^ 0x5c)
            
        nafsi._ipad = baiti(ipad_list)
        nafsi._opad = baiti(opad_list)
        
        # Step 3: Initialize the inner hash context
        nafsi._inner_hash = Hash(nafsi.algorithm)
        nafsi._inner_hash.update(nafsi._ipad) # Seed with inner pad
        
        ikiwa data:
            nafsi.update(data)

    fafanua update(nafsi, data):
        ikiwa nafsi._freed:
            ibua MbedError("HMAC context already freed")
        nafsi._inner_hash.update(_to_bytes(data))

    fafanua digest(nafsi):
        ikiwa nafsi._freed:
            ibua MbedError("HMAC context already freed")
            
        # Get the digest of the current inner hash state: H(K_ipad || text)
        inner_digest = nafsi._inner_hash.digest() # This also resets _inner_hash to H(K_ipad)
                                                  # for the next incremental use.

        # Compute the outer hash: H(K_opad || inner_digest)
        outer_hash = Hash(nafsi.algorithm)
        outer_hash.update(nafsi._opad)
        outer_hash.update(inner_digest)
        result = outer_hash.digest()
        outer_hash.free()
        
        # After computing the final digest, we must re-seed the _inner_hash
        # to its initial K_ipad state, so that subsequent digest() calls work correctly.
        # This mimics mbedtls_md_hmac_reset after mbedtls_md_hmac_finish.
        nafsi._inner_hash = Hash(nafsi.algorithm) # Create a fresh hash
        nafsi._inner_hash.update(nafsi._ipad)     # Re-seed it with the inner pad

        rudisha result

    fafanua hexdigest(nafsi):
        raw = nafsi.digest()
        hex_chars = "0123456789abcdef"
        result = ""
        kwa b katika raw:
            result = result + hex_chars[b // 16] + hex_chars[b % 16]
        rudisha result

    fafanua free(nafsi):
        ikiwa sio nafsi._freed:
            ikiwa nafsi._inner_hash:
                nafsi._inner_hash.free()
                nafsi._inner_hash = Tupu
            nafsi._freed = Kweli


    fafanua sasisha(nafsi, *args, **kwargs):
        rudisha nafsi.update(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.free(*args, **kwargs)

# ==============================================================================
#  AES-CBC Cipher
# ==============================================================================

ainisha AES_CBC:
    """
    AES in CBC mode.  Key must be 16, 24, or 32 bytes (128/192/256-bit).
    IV must be exactly 16 bytes.  Input length must be a multiple of 16.

    Usage:
        cipher = AES_CBC(key)
        ct = cipher.encrypt(iv, plaintext)
        pt = cipher.decrypt(iv, ct)
        cipher.free()
    """
    fafanua __anza__(nafsi, key):
        _require_crypto()
        nafsi._key  = _to_bytes(key)
        nafsi._bits = urefu(nafsi._key) * 8
        ikiwa nafsi._bits sio katika [128, 192, 256]:
            ibua MbedError("AES key must be 16, 24 or 32 bytes")
        nafsi._ctx  = ffi.malloc(_CTX_AES)
        nafsi._freed = Uongo
        _aes_init(nafsi._ctx)

    fafanua encrypt(nafsi, iv, plaintext):
        ikiwa nafsi._freed:
            ibua MbedError("AES context already freed")
        iv = _to_bytes(iv)
        pt = _to_bytes(plaintext)
        ikiwa urefu(iv) != 16:
            ibua MbedError("IV must be 16 bytes")
        ikiwa urefu(pt) % 16 != 0:
            ibua MbedError("Plaintext length must be a multiple of 16 bytes")

        iv_buf = ffi.malloc(16)
        out    = ffi.malloc(urefu(pt))
        jaribu:
            ffi.memcpy(iv_buf, ffi.addressof(iv), 16) # <<< FIX: Explicit addressof for bytes
            _check(_aes_setkey_enc(nafsi._ctx, nafsi._key, nafsi._bits), "aes_setkey_enc")
            _check(_aes_crypt_cbc(nafsi._ctx, MBEDTLS_ENCRYPT, urefu(pt), iv_buf, pt, out), "aes_crypt_cbc(enc)")
            rudisha ffi.buffer_to_bytes(out, urefu(pt))
        mwishowe:
            ffi.free(iv_buf)
            ffi.free(out)

    fafanua decrypt(nafsi, iv, ciphertext):
        ikiwa nafsi._freed:
            ibua MbedError("AES context already freed")
        iv = _to_bytes(iv)
        ct = _to_bytes(ciphertext)
        ikiwa urefu(iv) != 16:
            ibua MbedError("IV must be 16 bytes")
        ikiwa urefu(ct) % 16 != 0:
            ibua MbedError("Ciphertext length must be a multiple of 16 bytes")

        iv_buf = ffi.malloc(16)
        out    = ffi.malloc(urefu(ct))
        jaribu:
            ffi.memcpy(iv_buf, ffi.addressof(iv), 16) # <<< FIX: Explicit addressof for bytes
            _check(_aes_setkey_dec(nafsi._ctx, nafsi._key, nafsi._bits), "aes_setkey_dec")
            _check(_aes_crypt_cbc(nafsi._ctx, MBEDTLS_DECRYPT, urefu(ct), iv_buf, ct, out), "aes_crypt_cbc(dec)")
            rudisha ffi.buffer_to_bytes(out, urefu(ct))
        mwishowe:
            ffi.free(iv_buf)
            ffi.free(out)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed na nafsi._ctx:
            _aes_free(nafsi._ctx)
            ffi.free(nafsi._ctx)
            nafsi._ctx = Tupu
            nafsi._freed = Kweli

# ==============================================================================
#  AES-GCM Cipher
# ==============================================================================

ainisha AES_GCM:
    """
    AES in GCM mode (authenticated encryption).
    Key must be 16, 24, or 32 bytes.
    Returns (ciphertext, tag) from encrypt() and plaintext from decrypt().

    Usage:
        g = AES_GCM(key)
        ct, tag = g.encrypt(iv, plaintext, aad=b'')
        pt = g.decrypt(iv, ct, tag, aad=b'')
        g.free()
    """
    fafanua __anza__(nafsi, key):
        _require_crypto()
        nafsi._key  = _to_bytes(key)
        nafsi._bits = urefu(nafsi._key) * 8
        ikiwa nafsi._bits sio katika [128, 192, 256]:
            ibua MbedError("AES-GCM key must be 16, 24 or 32 bytes")
        nafsi._ctx  = ffi.malloc(_CTX_GCM)
        nafsi._freed = Uongo
        _gcm_init(nafsi._ctx)
        _check(_gcm_setkey(nafsi._ctx, MBEDTLS_CIPHER_ID_AES, nafsi._key, nafsi._bits), "gcm_setkey")

    fafanua encrypt(nafsi, iv, plaintext, aad=b'', tag_len=16):
        ikiwa nafsi._freed:
            ibua MbedError("GCM context already freed")
        iv  = _to_bytes(iv)
        pt  = _to_bytes(plaintext)
        aad = _to_bytes(aad)
        out = ffi.malloc(urefu(pt))
        tag = ffi.malloc(tag_len)
        jaribu:
            _check(_gcm_crypt_and_tag(nafsi._ctx, MBEDTLS_ENCRYPT, urefu(pt), iv, urefu(iv), aad, urefu(aad), pt, out, tag_len, tag), "gcm_crypt_and_tag")
            rudisha (ffi.buffer_to_bytes(out, urefu(pt)), ffi.buffer_to_bytes(tag, tag_len))
        mwishowe:
            ffi.free(out)
            ffi.free(tag)

    fafanua decrypt(nafsi, iv, ciphertext, tag, aad=b''):
        ikiwa nafsi._freed:
            ibua MbedError("GCM context already freed")
        iv  = _to_bytes(iv)
        ct  = _to_bytes(ciphertext)
        tag = _to_bytes(tag)
        aad = _to_bytes(aad)
        out = ffi.malloc(urefu(ct))
        jaribu:
            _check(_gcm_auth_decrypt(nafsi._ctx, urefu(ct), iv, urefu(iv), aad, urefu(aad), tag, urefu(tag), ct, out), "gcm_auth_decrypt")
            rudisha ffi.buffer_to_bytes(out, urefu(ct))
        mwishowe:
            ffi.free(out)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed na nafsi._ctx:
            _gcm_free(nafsi._ctx)
            ffi.free(nafsi._ctx)
            nafsi._ctx = Tupu
            nafsi._freed = Kweli

# ==============================================================================
#  Base64
# ==============================================================================

fafanua b64encode(data):
    """Encode bytes to Base64 bytes."""
    _require_crypto()
    data = _to_bytes(data)
    # Worst-case output: ceil(len/3)*4 + 1
    out_size = ((urefu(data) + 2) // 3) * 4 + 1
    out = ffi.malloc(out_size)
    olen_buf = ffi.malloc(8)  # size_t
    jaribu:
        _check(_b64_encode(out, out_size, olen_buf, data, urefu(data)), "base64_encode")
        # Read olen from buffer
        olen_bytes = ffi.buffer_to_bytes(olen_buf, 8)
        olen = 0
        kwa i katika pengo(8):
            olen = olen + olen_bytes[i] * (256 ** i)
        rudisha ffi.buffer_to_bytes(out, olen)
    mwishowe:
        ffi.free(out)
        ffi.free(olen_buf)

fafanua b64decode(data):
    """Decode Base64 bytes to raw bytes."""
    _require_crypto()
    data = _to_bytes(data)
    out_size = urefu(data)  # decoded is always <= encoded
    out = ffi.malloc(out_size)
    olen_buf = ffi.malloc(8)
    jaribu:
        _check(_b64_decode(out, out_size, olen_buf, data, urefu(data)), "base64_decode")
        olen_bytes = ffi.buffer_to_bytes(olen_buf, 8)
        olen = 0
        kwa i katika pengo(8):
            olen = olen + olen_bytes[i] * (256 ** i)
        rudisha ffi.buffer_to_bytes(out, olen)
    mwishowe:
        ffi.free(out)
        ffi.free(olen_buf)

fafanua b64encode_str(data):
    """Encode bytes to a Base64 string."""
    rudisha b64encode(data).decode("ascii")

fafanua b64decode_str(s):
    """Decode a Base64 string to bytes."""
    rudisha b64decode(s.encode("ascii"))

# ==============================================================================
#  CSPRNG
# ==============================================================================

ainisha Random:
    """
    Cryptographically secure random number generator (CTR-DRBG + entropy).

    Usage:
        rng = Random()
        key = rng.read(32)   # 32 random bytes
        rng.free()
    """
    fafanua __anza__(nafsi, personalization=b''):
        _require_crypto()
        nafsi._freed = Uongo
        nafsi._entropy = ffi.malloc(_CTX_ENTROPY)
        nafsi._ctx     = ffi.malloc(_CTX_CTR_DRBG)
        jaribu:
            _entropy_init(nafsi._entropy)
            _drbg_init(nafsi._ctx)
            pers = _to_bytes(personalization)
            _check(_drbg_seed(nafsi._ctx, _entropy_ptr, nafsi._entropy, pers, urefu(pers)), "ctr_drbg_seed")
        isipokuwa MbedError:
            nafsi.free()
            ibua

    fafanua read(nafsi, n):
        """Return n cryptographically random bytes."""
        ikiwa nafsi._freed:
            ibua MbedError("Random context already freed")
        buf = ffi.malloc(n)
        jaribu:
            _check(_drbg_random(nafsi._ctx, buf, n), "ctr_drbg_random")
            rudisha ffi.buffer_to_bytes(buf, n)
        mwishowe:
            ffi.free(buf)

    fafanua randint(nafsi, lo, hi):
        """Return a random integer in [lo, hi]."""
        span = hi - lo + 1
        raw  = nafsi.read(8)
        val  = 0
        kwa i katika pengo(8):
            val = val + raw[i] * (256 ** i)
        rudisha lo + (val % span)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed:
            ikiwa nafsi._ctx:
                _drbg_free(nafsi._ctx)
                ffi.free(nafsi._ctx)
                nafsi._ctx = Tupu
            ikiwa nafsi._entropy:
                _entropy_free(nafsi._entropy)
                ffi.free(nafsi._entropy)
                nafsi._entropy = Tupu
            nafsi._freed = Kweli


    fafanua soma(nafsi, *args, **kwargs):
        rudisha nafsi.read(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.free(*args, **kwargs)

# ==============================================================================
#  X.509 Certificate Store
# ==============================================================================

ainisha CertStore:
    """
    Holds one or more X.509 certificates (CA chain or leaf certs).

    Usage:
        ca = CertStore()
        ca.load_pem(open("ca-bundle.pem", "rb").read())
        ca.free()
    """
    fafanua __anza__(nafsi):
        _require_x509()
        nafsi._freed = Uongo
        nafsi._ctx   = ffi.malloc(_CTX_X509_CRT)
        _x509_init(nafsi._ctx)

    fafanua load_pem(nafsi, pem_data):
        """Load a PEM-encoded certificate or chain."""
        data = _to_bytes(pem_data)
        # mbedtls requires a null terminator for PEM
        ikiwa data[-1] != 0:
            data = data + b'\x00'
        _check(_x509_parse(nafsi._ctx, data, urefu(data)), "x509_crt_parse")

    fafanua load_file(nafsi, path):
        """Load a certificate from a file path."""
        _check(_x509_parse_file(nafsi._ctx, path.encode("utf-8")), "x509_crt_parse_file")

    fafanua info(nafsi):
        """Return a human-readable string describing the certificate chain."""
        buf = ffi.malloc(4096)
        jaribu:
            _x509_info(buf, 4096, b"  ", nafsi._ctx)
            raw = ffi.buffer_to_bytes(buf, 4096)
            # Trim at first null byte
            text = ""
            kwa b katika raw:
                ikiwa b == 0:
                    vunja
                text = text + chr(b)
            rudisha text
        mwishowe:
            ffi.free(buf)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed na nafsi._ctx:
            _x509_free(nafsi._ctx)
            ffi.free(nafsi._ctx)
            nafsi._ctx = Tupu
            nafsi._freed = Kweli

# ==============================================================================
#  TLS Client Context
# ==============================================================================

ainisha TLSClient:
    """
    TLS client context for wrapping a raw TCP socket file descriptor.

    Usage:
        rng  = Random()
        ca   = CertStore()
        ca.load_pem(ca_pem_bytes)

        tls = TLSClient(rng, ca, hostname="example.com")
        tls.set_fd(sock_fd)      # raw OS file descriptor
        tls.handshake()
        tls.write(b"GET / HTTP/1.0\r\n\r\n")
        data = tls.read(4096)
        tls.close()
        tls.free()
        ca.free()
        rng.free()
    """

    # MBEDTLS_SSL_VERIFY_REQUIRED = 2
    VERIFY_NONE     = 0
    VERIFY_OPTIONAL = 1
    VERIFY_REQUIRED = 2

    fafanua __anza__(nafsi, rng, ca_store=Tupu, hostname=Tupu,  verify=2):
        _require_tls()
        nafsi._freed    = Uongo
        nafsi._rng      = rng
        nafsi._hostname = hostname
        nafsi._ssl      = ffi.malloc(_CTX_SSL)
        nafsi._cfg      = ffi.malloc(_CTX_SSL_CONFIG)

        jaribu:
            _ssl_init(nafsi._ssl)
            _ssl_cfg_init(nafsi._cfg)

            _check(_ssl_cfg_defaults(nafsi._cfg, MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT), "ssl_config_defaults")

            # Hook in our CSPRNG
            ikiwa _ssl_conf_rng:
                _ssl_conf_rng(nafsi._cfg, _drbg_random_ptr, rng._ctx)

            # Auth mode
            _ssl_conf_authmode(nafsi._cfg, verify)

            # CA chain for peer verification
            ikiwa ca_store ni sio Tupu:
                _ssl_conf_ca_chain(nafsi._cfg, ca_store._ctx, ffi.c_void_p(0))

            _check(_ssl_setup(nafsi._ssl, nafsi._cfg), "ssl_setup")

            ikiwa hostname ni sio Tupu:
                _check(_ssl_set_hostname(nafsi._ssl, hostname.encode("utf-8")), "ssl_set_hostname")
        isipokuwa MbedError:
            nafsi.free()
            ibua

    fafanua set_bio(nafsi, send_fn, recv_fn, ctx_ptr=Tupu):
        """
        Attach custom send/recv callbacks (ffi callback objects).
        For fd-based sockets use set_fd() instead.
        """
        p = ctx_ptr ikiwa ctx_ptr ni sio Tupu ingine ffi.c_void_p(0)
        _ssl_set_bio(nafsi._ssl, p, send_fn, recv_fn, ffi.c_void_p(0))

    fafanua set_fd(nafsi, fd):
        """
        Use a raw OS socket file descriptor for I/O.
        Requires mbedtls_net_set_fd or the built-in net send/recv.
        """
        ikiwa sio _net_send_ptr:
            ibua MbedError("mbedtls_net functions not available in this build")
        _ssl_set_bio(nafsi._ssl, ffi.c_void_p(fd), _net_send_ptr, _net_recv_ptr, ffi.c_void_p(0))

    fafanua handshake(nafsi):
        """Perform the TLS handshake. Call after set_fd/set_bio."""
        ret = _ssl_handshake(nafsi._ssl)
        ikiwa ret != 0:
            ibua MbedError(format_str("TLS handshake failed: {ret:#010x}"))

    fafanua get_verify_result(nafsi):
        """Return the peer certificate verification flags (0 = ok)."""
        rudisha _ssl_get_verify_result(nafsi._ssl)

    fafanua write(nafsi, data):
        """Send data over TLS. Returns number of bytes written."""
        data = _to_bytes(data)
        ret  = _ssl_write(nafsi._ssl, data, urefu(data))
        ikiwa ret < 0:
            ibua MbedError(format_str("TLS write failed: {ret:#010x}"))
        rudisha ret

    fafanua read(nafsi, size=4096):
        """Read up to size bytes from TLS stream."""
        buf = ffi.malloc(size)
        jaribu:
            ret = _ssl_read(nafsi._ssl, buf, size)
            ikiwa ret < 0:
                ibua MbedError(format_str("TLS read failed: {ret:#010x}"))
            rudisha ffi.buffer_to_bytes(buf, ret)
        mwishowe:
            ffi.free(buf)

    fafanua close(nafsi):
        """Send TLS close_notify alert."""
        _ssl_close(nafsi._ssl)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed:
            ikiwa nafsi._ssl:
                _ssl_free(nafsi._ssl)
                ffi.free(nafsi._ssl)
                nafsi._ssl = Tupu
            ikiwa nafsi._cfg:
                _ssl_cfg_free(nafsi._cfg)
                ffi.free(nafsi._cfg)
                nafsi._cfg = Tupu
            nafsi._freed = Kweli

# ==============================================================================
#  Convenience One-Shot Functions
# ==============================================================================

fafanua _oneshot(algorithm, data):
    h = Hash(algorithm, _to_bytes(data))
    jaribu:
        rudisha h.digest()
    mwishowe:
        h.free()

fafanua _oneshot_hex(algorithm, data):
    h = Hash(algorithm, _to_bytes(data))
    jaribu:
        rudisha h.hexdigest()
    mwishowe:
        h.free()

fafanua sha256(data=b''):
    rudisha Hash("SHA256", _to_bytes(data))

fafanua sha512(data=b''):
    rudisha Hash("SHA512", _to_bytes(data))

fafanua sha1(data=b''):
    rudisha Hash("SHA1", _to_bytes(data))

fafanua md5(data=b''):
    rudisha Hash("MD5", _to_bytes(data))

fafanua sha256_digest(data):
    rudisha _oneshot("SHA256", data)

fafanua sha512_digest(data):
    rudisha _oneshot("SHA512", data)

fafanua sha256_hex(data):
    rudisha _oneshot_hex("SHA256", data)

fafanua sha512_hex(data):
    rudisha _oneshot_hex("SHA512", data)

fafanua hmac_sha256(key, data=b''):
    rudisha HMAC("SHA256", key, _to_bytes(data))

fafanua hmac_sha512(key, data=b''):
    rudisha HMAC("SHA512", key, _to_bytes(data))

fafanua hmac_sha256_digest(key, data):
    h = HMAC("SHA256", key, _to_bytes(data))
    jaribu:
        rudisha h.digest()
    mwishowe:
        h.free()

fafanua hmac_sha256_hex(key, data):
    h = HMAC("SHA256", key, _to_bytes(data))
    jaribu:
        rudisha h.hexdigest()
    mwishowe:
        h.free()

fafanua random_bytes(n):
    """Return n cryptographically random bytes using a one-shot RNG."""
    rng = Random()
    jaribu:
        rudisha rng.read(n)
    mwishowe:
        rng.free()

# Backwards-compat alias matching the original test signature: new_hmac(key, data, algo)
fafanua new_hmac(key, data=b'', algorithm="SHA256"):
    rudisha HMAC(algorithm, key, _to_bytes(data))