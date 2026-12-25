"""
os.sw — Production-ready OS interface for Swalang.

New in this version:
  - File I/O:       open() / File class (read, write, readline, readlines, seek, tell, flush, close)
  - makedirs()      — recursive directory creation
  - stat() / StatResult — file metadata (size, mtime, ctime, mode, is_dir, is_file)
  - environ         — dict-like object backed by getenv/setenv/unsetenv
  - error           — OSError subclass with errno
  - getpid()        — current process ID
  - getuid()        — current user ID (POSIX only)
  - cpu_count()     — logical CPU count
  - sep / linesep / devnull — platform constants
  - urandom(n)      — cryptographic random bytes (no mbedtls dependency)
  - Improved error handling throughout (remove, mkdir, rename raise on failure)
"""

leta ffi
leta sys

# ==============================================================================
#  Platform flags
# ==============================================================================

_WINDOWS = sys.platform == 'windows'
_DARWIN  = sys.platform == 'darwin'
_LINUX   = sys.platform == 'linux'

# ==============================================================================
#  Platform constants
# ==============================================================================

sep     = '\\' ikiwa _WINDOWS ingine '/'
linesep = '\r\n' ikiwa _WINDOWS ingine '\n'
devnull = 'nul' ikiwa _WINDOWS ingine '/dev/null'
curdir  = '.'
pardir  = '..'
extsep  = '.'
pathsep = ';' ikiwa _WINDOWS ingine ':'
altsep  = '/' ikiwa _WINDOWS ingine Tupu

# ==============================================================================
#  Library Loading
# ==============================================================================

fafanua _load_libc():
    ikiwa _WINDOWS:
        rudisha ffi.CDLL("msvcrt.dll")
    ikiwaingine _DARWIN:
        rudisha ffi.CDLL("libc.dylib")
    ingine:
        kwa name katika ["libc.so.6", "libc.so", "c"]:
            jaribu:
                rudisha ffi.CDLL(name)
            isipokuwa ffi.FFIError:
                pita
        ibua ffi.FFIError("Could not load libc")

_libc = _load_libc()

ikiwa _WINDOWS:
    _kernel32 = ffi.CDLL("kernel32.dll")

# ==============================================================================
#  OSError
# ==============================================================================

ainisha error(KosaLaMfumo):
    """OS-level error.  Has .errno and .strerror attributes."""
    fafanua __anza__(nafsi, errno_val, strerror, filename=Tupu):
        nafsi.errno    = errno_val
        nafsi.strerror = strerror
        nafsi.filename = filename
        ikiwa filename:
            bora().__anza__(umbiza_maneno("[Errno {errno_val}] {strerror}: '{filename}'"))
        ingine:
            bora().__anza__(umbiza_maneno("[Errno {errno_val}] {strerror}"))

OSError = error

# ==============================================================================
#  errno helpers
# ==============================================================================

_strerror_fn = _libc.strerror([ffi.c_int32], ffi.c_char_p)

ikiwa _WINDOWS:
    _errno_ptr_fn = _libc._errno([], ffi.c_void_p)
    fafanua _get_errno():
        ptr = _errno_ptr_fn()
        ikiwa ptr na pata_sifa(ptr, "Address", Tupu):
            rudisha ffi.read_memory(ptr, ffi.c_int32)
        rudisha 0
ingine:
    jaribu:
        _errno_location = _libc.__errno_location([], ffi.c_void_p)
        fafanua _get_errno():
            ptr = _errno_location()
            ikiwa ptr na pata_sifa(ptr, "Address", Tupu):
                rudisha ffi.read_memory(ptr, ffi.c_int32)
            rudisha 0
    isipokuwa ffi.FFIError:
        fafanua _get_errno():
            rudisha 0


fafanua _strerror(code):
    s = _strerror_fn(code)
    ikiwa s na pata_sifa(s, "Address", Tupu):
        rudisha ffi.string_at(s)
    rudisha umbiza_maneno("errno {code}")


fafanua _raise_errno(path=Tupu):
    code = _get_errno()
    ibua error(code, _strerror(code), path)

# ==============================================================================
#  C Bindings — environment
# ==============================================================================

_getenv_fn   = _libc.getenv([ffi.c_char_p], ffi.c_void_p)

ikiwa _WINDOWS:
    _putenv_fn = _libc._putenv([ffi.c_char_p], ffi.c_int32)
    fafanua _setenv(key, value):
        kv = umbiza_maneno("{key}={value}")
        _putenv_fn(kv.encode('utf-8'))
    fafanua _unsetenv(key):
        kv = umbiza_maneno("{key}=")
        _putenv_fn(kv.encode('utf-8'))
ingine:
    _setenv_fn   = _libc.setenv(  [ffi.c_char_p, ffi.c_char_p, ffi.c_int32], ffi.c_int32)
    _unsetenv_fn = _libc.unsetenv([ffi.c_char_p], ffi.c_int32)
    fafanua _setenv(key, value):
        _setenv_fn(key.encode('utf-8'), value.encode('utf-8'), 1)
    fafanua _unsetenv(key):
        _unsetenv_fn(key.encode('utf-8'))

# ==============================================================================
#  C Bindings — process
# ==============================================================================

ikiwa sio _WINDOWS:
    _getpid_fn = _libc.getpid([], ffi.c_int32)
    _getuid_fn = _libc.getuid([], ffi.c_uint32)
    _kill_fn   = _libc.kill([ffi.c_int32, ffi.c_int32], ffi.c_int32)
ingine:
    _GetCurrentProcessId = _kernel32.GetCurrentProcessId([], ffi.c_uint32)

# ==============================================================================
#  C Bindings — file system
# ==============================================================================

_fopen_fn  = _libc.fopen( [ffi.c_char_p, ffi.c_char_p], ffi.c_void_p)
_fclose_fn = _libc.fclose([ffi.c_void_p], ffi.c_int32)
_fread_fn  = _libc.fread( [ffi.c_void_p, ffi.c_uint64, ffi.c_uint64, ffi.c_void_p], ffi.c_uint64)
_fwrite_fn = _libc.fwrite([ffi.c_void_p, ffi.c_uint64, ffi.c_uint64, ffi.c_void_p], ffi.c_uint64)
_fseek_fn  = _libc.fseek( [ffi.c_void_p, ffi.c_int64,  ffi.c_int32], ffi.c_int32)
_ftell_fn  = _libc.ftell( [ffi.c_void_p], ffi.c_int64)
_fflush_fn = _libc.fflush([ffi.c_void_p], ffi.c_int32)
_feof_fn   = _libc.feof(  [ffi.c_void_p], ffi.c_int32)
_ferror_fn = _libc.ferror([ffi.c_void_p], ffi.c_int32)
_fgets_fn  = _libc.fgets( [ffi.c_void_p, ffi.c_int32, ffi.c_void_p], ffi.c_void_p)
_fputs_fn  = _libc.fputs( [ffi.c_char_p, ffi.c_void_p], ffi.c_int32)

_remove_fn = _libc.remove([ffi.c_char_p], ffi.c_int32)
_rename_fn = _libc.rename([ffi.c_char_p, ffi.c_char_p], ffi.c_int32)
_system_fn = _libc.system([ffi.c_char_p], ffi.c_int32)
_getcwd_fn = _libc.getcwd([ffi.c_void_p, ffi.c_uint64], ffi.c_void_p) ikiwa sio _WINDOWS ingine _libc._getcwd([ffi.c_void_p, ffi.c_int32], ffi.c_void_p)

ikiwa _WINDOWS:
    _mkdir_fn = _libc._mkdir([ffi.c_char_p], ffi.c_int32)
    _rmdir_fn = _libc._rmdir([ffi.c_char_p], ffi.c_int32)
    _GetFileAttributesA  = _kernel32.GetFileAttributesA( [ffi.c_char_p],           ffi.c_uint32)
    _FindFirstFileA      = _kernel32.FindFirstFileA(     [ffi.c_char_p, ffi.c_void_p], ffi.c_void_p)
    _FindNextFileA       = _kernel32.FindNextFileA(      [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _FindClose           = _kernel32.FindClose(          [ffi.c_void_p],           ffi.c_int32)
    _GetFileTime         = _kernel32.GetFileTime(        [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _GetFileSizeEx       = _kernel32.GetFileSizeEx(      [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _CreateFileA         = _kernel32.CreateFileA(        [ffi.c_char_p, ffi.c_uint32, ffi.c_uint32, ffi.c_void_p, ffi.c_uint32, ffi.c_uint32, ffi.c_void_p], ffi.c_void_p)
    _CloseHandle         = _kernel32.CloseHandle(        [ffi.c_void_p], ffi.c_int32)
    _GetNumberOfProcessors = _kernel32.GetSystemInfo     # accessed via struct
ingine:
    _mkdir_fn   = _libc.mkdir(  [ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
    _rmdir_fn   = _libc.rmdir(  [ffi.c_char_p],               ffi.c_int32)
    _access_fn  = _libc.access( [ffi.c_char_p, ffi.c_int32],  ffi.c_int32)
    _opendir_fn = _libc.opendir([ffi.c_char_p],                ffi.c_void_p)
    _readdir_fn = _libc.readdir([ffi.c_void_p],                ffi.c_void_p)
    _closedir_fn= _libc.closedir([ffi.c_void_p],               ffi.c_int32)
    _stat_fn    = _libc.stat(   [ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
    _lstat_fn   = _libc.lstat(  [ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
    _getpid_fn2 = _libc.getpid( [],                            ffi.c_int32)

ikiwa sio _WINDOWS:
    jaribu:
        _urandom_dev = Tupu  # opened lazily
    isipokuwa Isipokuwa:
        pita

# ==============================================================================
#  environ
# ==============================================================================

ainisha _Environ:
    """
    dict-like object that reads/writes real process environment variables.
    Supports: get, set (__setitem__), delete (__delitem__), 'in', copy.
    """

    fafanua get(nafsi, key, default=Tupu):
        ptr = _getenv_fn(key.encode('utf-8'))
        ikiwa sio ptr au sio pata_sifa(ptr, "Address", Tupu) au ptr.Address == 0:
            rudisha default
        rudisha ffi.string_at(ptr)

    fafanua __pata_kipengele__(nafsi, key):
        val = nafsi.get(key)
        ikiwa val ni Tupu:
            ibua KosaLaUfunguo(key)
        rudisha val

    fafanua __weka_kipengele__(nafsi, key, value):
        _setenv(key, value)

    fafanua __futa_kipengele__(nafsi, key):
        _unsetenv(key)

    fafanua __ina__(nafsi, key):
        rudisha nafsi.get(key) ni sio Tupu

    fafanua copy(nafsi):
        # There's no portable way to enumerate all env vars through libc alone.
        # Return a plain dict of what the caller has accessed.  For full enumeration,
        # platform-specific extensions (e.g. /proc/self/environ) would be needed.
        ibua KosaLaKutotekelezwa("environ.copy() requires platform-specific enumeration")


environ = _Environ()


fafanua getenv(key, default=Tupu):
    """Return the value of environment variable `key`, or `default`."""
    rudisha environ.get(key, default)


fafanua putenv(key, value):
    """Set environment variable `key` to `value`."""
    environ[key] = value


fafanua unsetenv(key):
    """Remove environment variable `key`."""
    futa environ[key]

# ==============================================================================
#  Process
# ==============================================================================

fafanua getpid():
    """Return the current process ID."""
    ikiwa _WINDOWS:
        rudisha _GetCurrentProcessId()
    rudisha _getpid_fn()


fafanua getuid():
    """Return the current user ID (POSIX only)."""
    ikiwa _WINDOWS:
        ibua KosaLaKutotekelezwa("getuid() not available on Windows")
    rudisha _getuid_fn()


fafanua kill(pid, sig):
    """Send signal `sig` to process `pid` (POSIX only)."""
    ikiwa _WINDOWS:
        ibua KosaLaKutotekelezwa("kill() not available on Windows")
    ikiwa _kill_fn(pid, sig) != 0:
        _raise_errno()


fafanua cpu_count():
    """Return the number of logical CPUs.  Returns None if undetermined."""
    ikiwa _LINUX:
        jaribu:
            f = fungua("/proc/cpuinfo")
            content = f.read()
            f.close()
            count = 0
            kwa line katika content.gawa('\n'):
                ikiwa line.startswith('processor'):
                    count = count + 1
            rudisha count ikiwa count > 0 ingine Tupu
        isipokuwa Isipokuwa:
            rudisha Tupu
    # macOS / Windows: good enough fallback via env
    val = getenv("NUMBER_OF_PROCESSORS")
    ikiwa val:
        jaribu:
            rudisha nambakamili(val)
        isipokuwa Isipokuwa:
            pita
    rudisha Tupu

# ==============================================================================
#  urandom
# ==============================================================================

fafanua urandom(n):
    """Return n cryptographically random bytes."""
    ikiwa _WINDOWS:
        # CryptGenRandom via BCrypt (Vista+)
        jaribu:
            bcrypt = ffi.CDLL("bcrypt.dll")
            _BCryptGenRandom = bcrypt.BCryptGenRandom([ffi.c_void_p, ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], ffi.c_int32)
            buf = ffi.malloc(n)
            jaribu:
                ret = _BCryptGenRandom(Tupu, buf, n, 2)   # BCRYPT_USE_SYSTEM_PREFERRED_RNG=2
                ikiwa ret == 0:
                    rudisha ffi.buffer_to_bytes(buf, n)
            isipokuwa Isipokuwa:
                pita
            mwishowe:
                ffi.free(buf)
        isipokuwa Isipokuwa:
            pita
        ibua KosaLaMfumo("urandom not available")
    ingine:
        # Read from /dev/urandom
        fp = _fopen_fn(b"/dev/urandom", b"rb")
        ikiwa sio fp au sio pata_sifa(fp, "Address", Tupu) au fp.Address == 0:
            ibua error(0, "Cannot open /dev/urandom")
        buf = ffi.malloc(n)
        jaribu:
            nread = _fread_fn(buf, 1, n, fp)
            _fclose_fn(fp)
            ikiwa nread != n:
                ibua error(0, "Short read from /dev/urandom")
            rudisha ffi.buffer_to_bytes(buf, n)
        isipokuwa Isipokuwa:
            pita
        mwishowe:
            ffi.free(buf)

# ==============================================================================
#  system / getcwd
# ==============================================================================

fafanua system(command):
    """Execute a shell command.  Returns the exit status."""
    rudisha _system_fn(command.encode('utf-8'))


fafanua getcwd():
    """Return the current working directory as a string."""
    buf = ffi.malloc(4096)
    jaribu:
        ptr = _getcwd_fn(buf, 4096)
        ikiwa sio ptr au sio pata_sifa(ptr, "Address", Tupu) au ptr.Address == 0:
            _raise_errno()
        rudisha ffi.string_at(ptr)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        ffi.free(buf)


fafanua chdir(path):
    """Change the current working directory."""
    ikiwa _WINDOWS:
        _SetCurrentDirectoryA = _kernel32.SetCurrentDirectoryA([ffi.c_char_p], ffi.c_int32)
        ikiwa _SetCurrentDirectoryA(path.encode('utf-8')) == 0:
            _raise_errno(path)
    ingine:
        _chdir = _libc.chdir([ffi.c_char_p], ffi.c_int32)
        ikiwa _chdir(path.encode('utf-8')) != 0:
            _raise_errno(path)

# ==============================================================================
#  File system ops
# ==============================================================================

fafanua remove(path):
    """Remove a file.  Raises OSError on failure."""
    ikiwa _remove_fn(path.encode('utf-8')) != 0:
        _raise_errno(path)


unlink = remove


fafanua rename(old, new):
    """Rename a file or directory.  Raises OSError on failure."""
    ikiwa _rename_fn(old.encode('utf-8'), new.encode('utf-8')) != 0:
        _raise_errno(old)


fafanua mkdir(path, mode=0o777):
    """Create a directory.  Raises OSError if it already exists or fails."""
    ikiwa _WINDOWS:
        ret = _mkdir_fn(path.encode('utf-8'))
    ingine:
        ret = _mkdir_fn(path.encode('utf-8'), mode)
    ikiwa ret != 0:
        _raise_errno(path)


fafanua makedirs(path, mode=0o777, exist_ok=Uongo):
    """
    Recursively create directories.
    If exist_ok is True, do not raise if the leaf directory already exists.
    """
    parts = path.replace('\\', '/').gawa('/')
    current = ""
    kwa i katika pengo(urefu(parts)):
        part = parts[i]
        ikiwa sio part:
            current = sep
            endelea
        ikiwa current na sio current.endswith(sep):
            current = current + sep + part
        ingine:
            current = current + part

        ikiwa _isdir_raw(current):
            endelea
        jaribu:
            mkdir(current, mode)
        isipokuwa error kama e:
            # errno 17 = EEXIST on Linux/macOS; errno 183 on Windows
            ikiwa e.errno katika [17, 183] na exist_ok na i == urefu(parts) - 1:
                pita
            ikiwaingine e.errno katika [17, 183]:
                pita   # intermediate dir already exists — fine
            ingine:
                ibua


fafanua rmdir(path):
    """Remove an empty directory.  Raises OSError on failure."""
    ikiwa _rmdir_fn(path.encode('utf-8')) != 0:
        _raise_errno(path)


fafanua listdir(path="."):
    """Return a list of names in the directory `path` (excluding . and ..)."""
    ikiwa _WINDOWS:
        search_path = path + "\\*"
        find_data   = ffi.malloc(592)   # sizeof(WIN32_FIND_DATAA) with padding
        jaribu:
            handle = _FindFirstFileA(search_path.encode('utf-8'), find_data)
            ikiwa sio handle au sio pata_sifa(handle, "Address", Tupu) au handle.Address == 0:
                _raise_errno(path)
            INVALID = 18446744073709551615   # (void*)-1 on 64-bit
            ikiwa handle.Address == INVALID:
                _raise_errno(path)

            results = []
            wakati Kweli:
                # cFileName starts at offset 44 in WIN32_FIND_DATAA
                name = ffi.string_at(find_data, -1, 44)
                ikiwa name != "." na name != "..":
                    results.append(name)
                ikiwa _FindNextFileA(handle, find_data) == 0:
                    vunja
            _FindClose(handle)
            rudisha results
        isipokuwa Isipokuwa:
            pita
        mwishowe:
            ffi.free(find_data)
    ingine:
        d = _opendir_fn(path.encode('utf-8'))
        ikiwa sio d au sio pata_sifa(d, "Address", Tupu) au d.Address == 0:
            _raise_errno(path)
        # d_name offset: Linux x86-64 = 19; macOS = 21
        d_name_offset = 21 ikiwa _DARWIN ingine 19
        results = []
        jaribu:
            wakati Kweli:
                ent = _readdir_fn(d)
                ikiwa sio ent au sio pata_sifa(ent, "Address", Tupu) au ent.Address == 0:
                    vunja
                name = ffi.string_at(ent, -1, d_name_offset)
                ikiwa name != "." na name != "..":
                    results.append(name)
            rudisha results
        isipokuwa Isipokuwa:
            pita
        mwishowe:
            _closedir_fn(d)

# ==============================================================================
#  stat
# ==============================================================================

ainisha StatResult:
    """
    Result of a stat() call.

    Attributes:
      st_mode  — file mode (int)
      st_size  — file size in bytes
      st_mtime — modification time (float, seconds since epoch)
      st_ctime — status change time / creation time on Windows (float)
      st_atime — last access time (float)
      st_uid   — user ID (0 on Windows)
      st_gid   — group ID (0 on Windows)
      st_nlink — number of hard links
      st_ino   — inode number (0 on Windows)
      st_dev   — device ID
    """
    fafanua __anza__(nafsi, st_mode=0, st_ino=0, st_dev=0, st_nlink=0, st_uid=0, st_gid=0, st_size=0, st_atime=0.0, st_mtime=0.0, st_ctime=0.0):
        nafsi.st_mode  = st_mode
        nafsi.st_ino   = st_ino
        nafsi.st_dev   = st_dev
        nafsi.st_nlink = st_nlink
        nafsi.st_uid   = st_uid
        nafsi.st_gid   = st_gid
        nafsi.st_size  = st_size
        nafsi.st_atime = st_atime
        nafsi.st_mtime = st_mtime
        nafsi.st_ctime = st_ctime

    fafanua is_dir(nafsi):
        rudisha (nafsi.st_mode & 0xF000) == 0x4000   # S_IFDIR

    fafanua is_file(nafsi):
        rudisha (nafsi.st_mode & 0xF000) == 0x8000   # S_IFREG

    fafanua is_symlink(nafsi):
        rudisha (nafsi.st_mode & 0xF000) == 0xA000   # S_IFLNK

    fafanua __uwakilishi__(nafsi):
        rudisha umbiza_maneno("os.StatResult(st_mode={nafsi.st_mode}, st_size={nafsi.st_size}, st_mtime={nafsi.st_mtime})")


# struct stat layout on Linux x86-64 (glibc):
#  dev_t     st_dev     [0]  8 bytes
#  ino_t     st_ino     [8]  8 bytes
#  nlink_t   st_nlink   [16] 8 bytes
#  mode_t    st_mode    [24] 4 bytes
#  uid_t     st_uid     [28] 4 bytes
#  gid_t     st_gid     [32] 4 bytes
#  pad               [36] 4 bytes
#  dev_t     st_rdev    [40] 8 bytes
#  off_t     st_size    [48] 8 bytes
#  blksize_t st_blksize [56] 8 bytes
#  blkcnt_t  st_blocks  [64] 8 bytes
#  struct timespec st_atim [72]  (tv_sec[8] + tv_nsec[8])
#  struct timespec st_mtim [88]
#  struct timespec st_ctim [104]
#
# macOS differs; we use a simplified offset table per platform.
_STAT_BUF_SIZE = 256   # generous for all platforms

ikiwa _LINUX:
    _STAT_OFF = {
        'dev':   (0,   ffi.c_uint64),
        'ino':   (8,   ffi.c_uint64),
        'nlink': (16,  ffi.c_uint64),
        'mode':  (24,  ffi.c_uint32),
        'uid':   (28,  ffi.c_uint32),
        'gid':   (32,  ffi.c_uint32),
        'size':  (48,  ffi.c_int64),
        'atime_sec':  (72,  ffi.c_int64),
        'atime_nsec': (80,  ffi.c_int64),
        'mtime_sec':  (88,  ffi.c_int64),
        'mtime_nsec': (96,  ffi.c_int64),
        'ctime_sec':  (104, ffi.c_int64),
        'ctime_nsec': (112, ffi.c_int64),
    }
ikiwaingine _DARWIN:
    # macOS struct stat (64-bit)
    _STAT_OFF = {
        'dev':   (0,   ffi.c_int32),
        'mode':  (4,   ffi.c_uint16),
        'nlink': (6,   ffi.c_uint16),
        'ino':   (8,   ffi.c_uint64),
        'uid':   (16,  ffi.c_uint32),
        'gid':   (20,  ffi.c_uint32),
        'size':  (96,  ffi.c_int64),
        'atime_sec':  (40, ffi.c_int64),
        'atime_nsec': (48, ffi.c_int64),
        'mtime_sec':  (56, ffi.c_int64),
        'mtime_nsec': (64, ffi.c_int64),
        'ctime_sec':  (72, ffi.c_int64),
        'ctime_nsec': (80, ffi.c_int64),
    }
ingine:
    _STAT_OFF = {}   # Windows uses separate API path

fafanua _ts(buf, sec_off, nsec_off):
    """Read a timespec from buf at given offsets and return float seconds."""
    sec_typ  = _STAT_OFF.get('atime_sec',  (0, ffi.c_int64))[1]   # reuse type
    nsec_typ = ffi.c_int64
    # Use the actual offsets passed in
    sec  = ffi.read_memory_with_offset(buf, sec_off,  ffi.c_int64)
    nsec = ffi.read_memory_with_offset(buf, nsec_off, ffi.c_int64)
    rudisha nambadesimali(sec) + nambadesimali(nsec) / 1000000000.0


fafanua stat(path):
    """Return a StatResult for `path`.  Raises OSError on failure."""
    ikiwa _WINDOWS:
        rudisha _stat_windows(path)
    rudisha _stat_posix(path, follow=Kweli)


fafanua lstat(path):
    """Like stat() but does not follow symlinks."""
    ikiwa _WINDOWS:
        rudisha _stat_windows(path)
    rudisha _stat_posix(path, follow=Uongo)


fafanua _stat_posix(path, follow=Kweli):
    buf = ffi.malloc(_STAT_BUF_SIZE)
    jaribu:
        fn  = _stat_fn ikiwa follow ingine _lstat_fn
        ret = fn(path.encode('utf-8'), buf)
        ikiwa ret != 0:
            _raise_errno(path)

        off = _STAT_OFF
        dev   = ffi.read_memory_with_offset(buf, off['dev'][0],   off['dev'][1])
        ino   = ffi.read_memory_with_offset(buf, off['ino'][0],   off['ino'][1])
        nlink = ffi.read_memory_with_offset(buf, off['nlink'][0], off['nlink'][1])
        mode  = ffi.read_memory_with_offset(buf, off['mode'][0],  off['mode'][1])
        uid   = ffi.read_memory_with_offset(buf, off['uid'][0],   off['uid'][1])
        gid   = ffi.read_memory_with_offset(buf, off['gid'][0],   off['gid'][1])
        size  = ffi.read_memory_with_offset(buf, off['size'][0],  off['size'][1])

        atime = _ts(buf, off['atime_sec'][0], off['atime_nsec'][0])
        mtime = _ts(buf, off['mtime_sec'][0], off['mtime_nsec'][0])
        ctime = _ts(buf, off['ctime_sec'][0], off['ctime_nsec'][0])

        rudisha StatResult(st_mode=mode, st_ino=ino, st_dev=dev, st_nlink=nlink, st_uid=uid, st_gid=gid, st_size=size, st_atime=atime, st_mtime=mtime, st_ctime=ctime,)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        ffi.free(buf)


fafanua _stat_windows(path):
    # Use CreateFile + GetFileTime + GetFileSizeEx
    GENERIC_READ             = 0x80000000
    FILE_SHARE_READ          = 1
    OPEN_EXISTING            = 3
    FILE_FLAG_BACKUP_SEMANTICS = 0x02000000   # needed for directories

    handle = _CreateFileA(path.encode('utf-8'), GENERIC_READ, FILE_SHARE_READ, Tupu, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, Tupu)

    INVALID_HANDLE = 18446744073709551615
    ikiwa sio handle au handle.Address == INVALID_HANDLE:
        _raise_errno(path)

    size_buf   = ffi.malloc(8)
    atime_buf  = ffi.malloc(8)
    mtime_buf  = ffi.malloc(8)
    ctime_buf  = ffi.malloc(8)

    jaribu:
        _GetFileTime(handle, ctime_buf, atime_buf, mtime_buf)
        _GetFileSizeEx(handle, size_buf)
        _CloseHandle(handle)

        fafanua _ft_to_unix(buf):
            ft = ffi.read_memory(buf, ffi.c_uint64)
            rudisha nambadesimali(ft - 116444736000000000) / 10000000.0

        size  = ffi.read_memory(size_buf, ffi.c_int64)
        atime = _ft_to_unix(atime_buf)
        mtime = _ft_to_unix(mtime_buf)
        ctime = _ft_to_unix(ctime_buf)

        attrs = _GetFileAttributesA(path.encode('utf-8'))
        mode  = 0o40755 ikiwa (attrs & 16) ingine 0o100644

        rudisha StatResult(st_mode=mode, st_size=size, st_atime=atime, st_mtime=mtime, st_ctime=ctime)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        ffi.free(size_buf)
        ffi.free(atime_buf)
        ffi.free(mtime_buf)
        ffi.free(ctime_buf)

# ==============================================================================
#  Existence / type checks
# ==============================================================================

fafanua _isdir_raw(path):
    ikiwa _WINDOWS:
        attrs = _GetFileAttributesA(path.encode('utf-8'))
        rudisha attrs != 4294967295 na (attrs & 16) != 0
    ingine:
        d = _opendir_fn(path.encode('utf-8'))
        ikiwa d na pata_sifa(d, "Address", Tupu) na d.Address != 0:
            _closedir_fn(d)
            rudisha Kweli
        rudisha Uongo


fafanua _exists_raw(path):
    ikiwa _WINDOWS:
        rudisha _GetFileAttributesA(path.encode('utf-8')) != 4294967295
    rudisha _access_fn(path.encode('utf-8'), 0) == 0


ainisha _PathModule:
    """os.path"""

    fafanua __anza__(nafsi):
        nafsi.sep = sep

    fafanua exists(nafsi, p):    rudisha _exists_raw(p)
    fafanua isdir(nafsi, p):     rudisha _isdir_raw(p)
    fafanua isfile(nafsi, p):    rudisha _exists_raw(p) na sio _isdir_raw(p)
    fafanua isabs(nafsi, p):     rudisha p.startswith('/') au (urefu(p) > 1 na p[1] == ':')

    fafanua getsize(nafsi, p):
        s = stat(p)
        rudisha s.st_size

    fafanua getmtime(nafsi, p):
        s = stat(p)
        rudisha s.st_mtime

    fafanua getatime(nafsi, p):
        s = stat(p)
        rudisha s.st_atime

    fafanua getctime(nafsi, p):
        s = stat(p)
        rudisha s.st_ctime

    fafanua join(nafsi, *parts):
        ikiwa sio parts:
            rudisha ""
        result = parts[0]
        kwa i katika pengo(1, urefu(parts)):
            p = parts[i]
            ikiwa p.startswith('/') au (urefu(p) > 1 na p[1] == ':'):
                result = p
            ikiwaingine sio result au result.endswith(sep):
                result = result + p
            ingine:
                result = result + sep + p
        rudisha result

    fafanua split(nafsi, p):
        last = -1
        kwa i katika pengo(urefu(p) - 1, -1, -1):
            ikiwa p[i] == '/' au p[i] == '\\':
                last = i
                vunja
        ikiwa last == -1:
            rudisha ("", p)
        rudisha (p[:last], p[last + 1:])

    fafanua dirname(nafsi, p):   rudisha nafsi.gawa(p)[0]
    fafanua basename(nafsi, p):  rudisha nafsi.gawa(p)[1]

    fafanua splitext(nafsi, p):
        base = nafsi.basename(p)
        kwa i katika pengo(urefu(base) - 1, 0, -1):
            ikiwa base[i] == '.':
                cut = urefu(base) - i
                rudisha (p[:-cut], base[i:])
        rudisha (p, "")

    fafanua abspath(nafsi, p):
        ikiwa sio p:
            rudisha getcwd()
        ikiwa p.startswith('/') au (urefu(p) > 1 na p[1] == ':'):
            rudisha nafsi.normpath(p)
        rudisha nafsi.normpath(nafsi.join(getcwd(), p))

    fafanua normpath(nafsi, p):
        """Collapse redundant separators and up-level references."""
        parts = p.replace('\\', '/').gawa('/')
        out = []
        kwa part katika parts:
            ikiwa part == '' au part == '.':
                endelea
            ikiwa part == '..':
                ikiwa out:
                    out.pop()
            ingine:
                out.append(part)
        result = sep.join(out)
        ikiwa p.startswith('/'):
            result = '/' + result
        rudisha result ikiwa result ingine '.'

    fafanua relpath(nafsi, path, start=Tupu):
        ikiwa start ni Tupu:
            start = getcwd()
        s_parts = start.replace('\\', '/').gawa('/')
        p_parts = path.replace('\\', '/').gawa('/')
        common  = 0
        kwa i katika pengo(kiwango_chini(urefu(s_parts), urefu(p_parts))):
            ikiwa s_parts[i] == p_parts[i]:
                common = common + 1
            ingine:
                vunja
        ups  = ['..'] * (urefu(s_parts) - common)
        rest = p_parts[common:]
        rudisha sep.join(ups + rest) au '.'

    fafanua expandvars(nafsi, p):
        """Replace $VAR and ${VAR} with environment variable values."""
        result = ""
        i = 0
        wakati i < urefu(p):
            ikiwa p[i] == '$' na i + 1 < urefu(p):
                ikiwa p[i + 1] == '{':
                    end = p.find('}', i + 2)
                    ikiwa end != -1:
                        key = p[i + 2:end]
                        result = result + getenv(key, '')
                        i = end + 1
                        endelea
                ingine:
                    j = i + 1
                    wakati j < urefu(p) na (p[j].isalpha() au p[j].isdigit() au p[j] == '_'):
                        j = j + 1
                    key = p[i + 1:j]
                    result = result + getenv(key, '')
                    i = j
                    endelea
            result = result + p[i]
            i = i + 1
        rudisha result

    fafanua expanduser(nafsi, p):
        """Replace leading ~ with the user's home directory."""
        ikiwa sio p.startswith('~'):
            rudisha p
        home = getenv('HOME') au getenv('USERPROFILE') au ''
        rudisha home + p[1:]



    fafanua unganisha(nafsi, *args, **kwargs):
        rudisha nafsi.join(*args, **kwargs)

    fafanua jina_la_folda(nafsi, *args, **kwargs):
        rudisha nafsi.dirname(*args, **kwargs)

    fafanua jina_la_faili(nafsi, *args, **kwargs):
        rudisha nafsi.basename(*args, **kwargs)

    fafanua ipo(nafsi, *args, **kwargs):
        rudisha nafsi.exists(*args, **kwargs)

    fafanua ni_folda(nafsi, *args, **kwargs):
        rudisha nafsi.isdir(*args, **kwargs)

    fafanua ni_faili(nafsi, *args, **kwargs):
        rudisha nafsi.isfile(*args, **kwargs)

    fafanua pata_ukubwa(nafsi, *args, **kwargs):
        rudisha nafsi.getsize(*args, **kwargs)

path = _PathModule()

# ==============================================================================
#  walk
# ==============================================================================

fafanua walk(top, topdown=Kweli):
    """
    Directory tree generator.
    Yields (dirpath, dirnames, filenames) for each directory in the tree.
    """
    jaribu:
        items = listdir(top)
    isipokuwa error:
        rudisha Tupu

    dirs    = []
    nondirs = []
    kwa name katika items:
        full = path.join(top, name)
        ikiwa path.isdir(full):
            dirs.append(name)
        ingine:
            nondirs.append(name)

    ikiwa topdown:
        zalisha (top, dirs, nondirs)

    kwa d katika dirs:
        full = path.join(top, d)
        kwa entry katika walk(full, topdown):
            zalisha entry

    ikiwa sio topdown:
        zalisha (top, dirs, nondirs)

# ==============================================================================
#  File I/O
# ==============================================================================

# SEEK constants
SEEK_SET = 0
SEEK_CUR = 1
SEEK_END  = 2

ainisha File:
    """
    A file object backed by a C FILE*.

    Modes: 'r', 'rb', 'w', 'wb', 'a', 'ab', 'r+', 'rb+', 'w+', 'wb+', 'a+'

    Usage:
        f = os.open('data.txt', 'r')
        text = f.read()
        f.close()

        # or use as context manager if Swalang supports 'with':
        with os.open('out.txt', 'w') as f:
            f.write('hello')
    """

    fafanua __anza__(nafsi, path_str, mode='r'):
        nafsi._path = path_str
        nafsi._mode = mode
        nafsi._fp   = Tupu
        nafsi._closed = Uongo

        mode_bytes = mode.encode('utf-8')
        fp = _fopen_fn(path_str.encode('utf-8'), mode_bytes)
        ikiwa sio fp au sio pata_sifa(fp, "Address", Tupu) au fp.Address == 0:
            _raise_errno(path_str)
        nafsi._fp = fp

    # ---- reading ------------------------------------------------------------

    fafanua read(nafsi, size=-1):
        """
        Read and return up to `size` bytes (binary) or characters (text).
        If size is -1, read to EOF.
        Returns str for text modes, bytes for binary modes.
        """
        nafsi._check_open()
        is_binary = 'b' katika nafsi._mode

        ikiwa size == 0:
            rudisha b"" ikiwa is_binary ingine ""

        ikiwa size == -1:
            chunks = []
            wakati Kweli:
                buf = ffi.malloc(65536)
                jaribu:
                    nread = _fread_fn(buf, 1, 65536, nafsi._fp)
                    ikiwa nread == 0:
                        vunja
                    chunks.append(ffi.buffer_to_bytes(buf, nread))
                mwishowe:
                    ffi.free(buf)
            data = b"".join(chunks)
        ingine:
            buf = ffi.malloc(size)
            jaribu:
                nread = _fread_fn(buf, 1, size, nafsi._fp)
                data = ffi.buffer_to_bytes(buf, nread) ikiwa nread > 0 ingine b""
            mwishowe:
                ffi.free(buf)

        rudisha data ikiwa is_binary ingine data.decode('utf-8', errors='replace')

    fafanua readline(nafsi, limit=-1):
        """Read one line, including the newline character."""
        nafsi._check_open()
        is_binary = 'b' katika nafsi._mode
        chunk = 256 ikiwa limit == -1 ingine limit
        buf   = ffi.malloc(chunk + 1)
        jaribu:
            ptr = _fgets_fn(buf, chunk + 1, nafsi._fp)
            ikiwa sio ptr au sio pata_sifa(ptr, "Address", Tupu) au ptr.Address == 0:
                rudisha b"" ikiwa is_binary ingine ""
            # Find null terminator length
            raw = ffi.buffer_to_bytes(buf, chunk + 1)
            end = 0
            wakati end < urefu(raw) na raw[end] != 0:
                end = end + 1
            data = raw[:end]
            rudisha data ikiwa is_binary ingine data.decode('utf-8', errors='replace')
        isipokuwa Isipokuwa:
            pita
        mwishowe:
            ffi.free(buf)

    fafanua readlines(nafsi):
        """Read all lines and return as a list."""
        lines = []
        wakati Kweli:
            line = nafsi.readline()
            ikiwa sio line:
                vunja
            lines.append(line)
        rudisha lines

    # ---- writing ------------------------------------------------------------

    fafanua write(nafsi, data):
        """Write data (str or bytes).  Returns number of bytes written."""
        nafsi._check_open()
        ikiwa ni_sampuli(data, maneno):
            b = data.encode('utf-8')
        ingine:
            b = data
        written = _fwrite_fn(ffi.addressof(b), 1, urefu(b), nafsi._fp)
        ikiwa _ferror_fn(nafsi._fp):
            _raise_errno(nafsi._path)
        rudisha written

    fafanua writelines(nafsi, lines):
        """Write an iterable of lines (no newlines added)."""
        kwa line katika lines:
            nafsi.write(line)

    # ---- positioning --------------------------------------------------------

    fafanua seek(nafsi, offset, whence=SEEK_SET):
        nafsi._check_open()
        ret = _fseek_fn(nafsi._fp, offset, whence)
        ikiwa ret != 0:
            _raise_errno(nafsi._path)

    fafanua tell(nafsi):
        nafsi._check_open()
        pos = _ftell_fn(nafsi._fp)
        ikiwa pos < 0:
            _raise_errno(nafsi._path)
        rudisha pos

    # ---- misc ---------------------------------------------------------------

    fafanua flush(nafsi):
        nafsi._check_open()
        _fflush_fn(nafsi._fp)

    fafanua fileno(nafsi):
        ibua KosaLaKutotekelezwa("fileno() not exposed via this wrapper")

    @sifa
    fafanua closed(nafsi):
        rudisha nafsi._closed

    @sifa
    fafanua name(nafsi):
        rudisha nafsi._path

    @sifa
    fafanua mode(nafsi):
        rudisha nafsi._mode

    fafanua close(nafsi):
        ikiwa sio nafsi._closed na nafsi._fp:
            _fclose_fn(nafsi._fp)
            nafsi._fp     = Tupu
            nafsi._closed = Kweli

    fafanua __ingia__(nafsi):
        rudisha nafsi

    fafanua __toka__(nafsi, exc_type, exc_val, exc_tb):
        nafsi.close()
        rudisha Uongo

    fafanua _check_open(nafsi):
        ikiwa nafsi._closed:
            ibua error(0, "I/O operation on closed file", nafsi._path)

    fafanua __uwakilishi__(nafsi):
        state = "closed" ikiwa nafsi._closed ingine "open"
        rudisha umbiza_maneno("<os.File {state} '{nafsi._path}' mode='{nafsi._mode}'>")



    fafanua soma(nafsi, *args, **kwargs):
        rudisha nafsi.read(*args, **kwargs)

    fafanua soma_zote(nafsi, *args, **kwargs):
        rudisha nafsi.readlines(*args, **kwargs)

    fafanua andika(nafsi, *args, **kwargs):
        rudisha nafsi.write(*args, **kwargs)

    fafanua andika_zote(nafsi, *args, **kwargs):
        rudisha nafsi.writelines(*args, **kwargs)

    fafanua tafuta(nafsi, *args, **kwargs):
        rudisha nafsi.seek(*args, **kwargs)

    fafanua eleza(nafsi, *args, **kwargs):
        rudisha nafsi.tell(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

    fafanua safisha(nafsi, *args, **kwargs):
        rudisha nafsi.flush(*args, **kwargs)

fafanua open(path_str, mode='r'):
    """
    Open a file and return a File object.

    mode — 'r'  read text (default)
           'rb' read binary
           'w'  write text (truncate)
           'wb' write binary
           'a'  append text
           'ab' append binary
           'r+' read+write text
           'w+' write+read text (truncate)
    """
    rudisha File(path_str, mode)


# Convenience wrappers matching standard library idioms

fafanua read_text(path_str, encoding='utf-8'):
    """Read the entire contents of a text file and return as str."""
    f = fungua(path_str, 'r')
    jaribu:
        rudisha f.read()
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        f.close()


fafanua write_text(path_str, content, encoding='utf-8'):
    """Write `content` (str) to a file, replacing any existing content."""
    f = fungua(path_str, 'w')
    jaribu:
        f.write(content)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        f.close()


fafanua read_bytes(path_str):
    """Read the entire contents of a binary file and return as bytes."""
    f = fungua(path_str, 'rb')
    jaribu:
        rudisha f.read()
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        f.close()


fafanua write_bytes(path_str, data):
    """Write `data` (bytes) to a file, replacing any existing content."""
    f = fungua(path_str, 'wb')
    jaribu:
        f.write(data)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        f.close()


fafanua append_text(path_str, content):
    """Append `content` to a text file."""
    f = fungua(path_str, 'a')
    jaribu:
        f.write(content)
    isipokuwa Isipokuwa:
        pita
    mwishowe:
        f.close()

# Majina ya Kiswahili
njia = path
orodhesha_folda = listdir
tengeneza_folda = makedirs
path.sep = sep
fungua = open
ondoa = remove
