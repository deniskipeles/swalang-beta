# swalang/stdlib/sqlite.sw

"""
A Swalang wrapper for the SQLite3 C library, built using the Swalang FFI.
This provides a Python-compatible DB-API 2.0 interface.
"""

leta ffi
leta sys

fafanua _load_library():
    platform = sys.platform
    candidates = []
    ikiwa platform == 'linux':
        candidates = ["bin/x86_64-linux/sqlite3/libsqlite3.so", "libsqlite3.so"]
    ikiwaingine platform == 'windows':
        candidates = ["bin/x86_64-windows-gnu/sqlite3/sqlite3.dll", "sqlite3.dll"]
    ikiwaingine platform == 'darwin':
        candidates = ["libsqlite3.dylib"]
    
    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load sqlite3 shared library")

_lib = _load_library()

# --- Constants ---
SQLITE_OK = 0
SQLITE_ROW = 100
SQLITE_DONE = 101

SQLITE_INTEGER = 1
SQLITE_FLOAT = 2
SQLITE_TEXT = 3
SQLITE_BLOB = 4
SQLITE_NULL = 5

# Used to tell SQLite to make its own copy of a string being bound
SQLITE_TRANSIENT = -1

# --- C Function Signatures ---
_sqlite3_open = _lib.sqlite3_open([ffi.c_char_p, ffi.POINTER(ffi.c_void_p)], ffi.c_int32)
_sqlite3_close = _lib.sqlite3_close([ffi.c_void_p], ffi.c_int32)
_sqlite3_errmsg = _lib.sqlite3_errmsg([ffi.c_void_p], ffi.c_char_p)

_sqlite3_prepare_v2 = _lib.sqlite3_prepare_v2([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.POINTER(ffi.c_void_p), ffi.POINTER(ffi.c_char_p)], ffi.c_int32)
_sqlite3_step = _lib.sqlite3_step([ffi.c_void_p], ffi.c_int32)
_sqlite3_finalize = _lib.sqlite3_finalize([ffi.c_void_p], ffi.c_int32)

_sqlite3_column_count = _lib.sqlite3_column_count([ffi.c_void_p], ffi.c_int32)
_sqlite3_column_type = _lib.sqlite3_column_type([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_sqlite3_column_int64 = _lib.sqlite3_column_int64([ffi.c_void_p, ffi.c_int32], ffi.c_int64)
_sqlite3_column_double = _lib.sqlite3_column_double([ffi.c_void_p, ffi.c_int32], ffi.c_double)
_sqlite3_column_text = _lib.sqlite3_column_text([ffi.c_void_p, ffi.c_int32], ffi.c_char_p)
_sqlite3_column_blob = _lib.sqlite3_column_blob([ffi.c_void_p, ffi.c_int32], ffi.c_void_p)
_sqlite3_column_bytes = _lib.sqlite3_column_bytes([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_sqlite3_column_name = _lib.sqlite3_column_name([ffi.c_void_p, ffi.c_int32], ffi.c_char_p)

_sqlite3_bind_int64 = _lib.sqlite3_bind_int64([ffi.c_void_p, ffi.c_int32, ffi.c_int64], ffi.c_int32)
_sqlite3_bind_double = _lib.sqlite3_bind_double([ffi.c_void_p, ffi.c_int32, ffi.c_double], ffi.c_int32)
_sqlite3_bind_text = _lib.sqlite3_bind_text([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_int64], ffi.c_int32)
_sqlite3_bind_blob = _lib.sqlite3_bind_blob([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_int64], ffi.c_int32)
_sqlite3_bind_parameter_count = _lib.sqlite3_bind_parameter_count([ffi.c_void_p], ffi.c_int32)
_sqlite3_bind_null = _lib.sqlite3_bind_null([ffi.c_void_p, ffi.c_int32], ffi.c_int32)

_sqlite3_changes = _lib.sqlite3_changes([ffi.c_void_p], ffi.c_int32)
_sqlite3_last_insert_rowid = _lib.sqlite3_last_insert_rowid([ffi.c_void_p], ffi.c_int64)

ainisha Error(Exception):
    pita

ainisha Cursor:
    fafanua __anza__(nafsi, db_ptr, conn):
        nafsi.db_ptr = db_ptr
        nafsi.conn = conn
        nafsi.stmt_ptr = Tupu
        nafsi.rowcount = -1
        nafsi.lastrowid = Tupu
        nafsi.description = Tupu
        nafsi._first_row_ready = Uongo

    fafanua _check(nafsi, res):
        ikiwa res != SQLITE_OK na res != SQLITE_ROW na res != SQLITE_DONE:
            # FIX: errmsg returns a native string directly
            err_msg = _sqlite3_errmsg(nafsi.db_ptr)
            ibua Error(format_str("SQLite error {res}: {err_msg}"))

    fafanua execute(nafsi, sql, parameters=Tupu):
        ikiwa nafsi.stmt_ptr:
            _sqlite3_finalize(nafsi.stmt_ptr)
            nafsi.stmt_ptr = Tupu
            nafsi._first_row_ready = Uongo

        stmt_ptr_ptr = ffi.malloc(8)
        jaribu:
            res = _sqlite3_prepare_v2(nafsi.db_ptr, sql, -1, stmt_ptr_ptr, Tupu)
            nafsi._check(res)
            nafsi.stmt_ptr = ffi.read_memory(stmt_ptr_ptr, ffi.c_void_p)
        mwishowe:
            ffi.free(stmt_ptr_ptr)
        
        ikiwa sio nafsi.stmt_ptr au nafsi.stmt_ptr.Address == 0:
            ibua Error("Failed to prepare statement. Syntax error in SQL?")

        ikiwa parameters:
            ikiwa sio ni_sampuli(parameters, safu):
                ibua KosaLaAina("Parameters must be a tuple")
            expected = _sqlite3_bind_parameter_count(nafsi.stmt_ptr)
            ikiwa urefu(parameters) != expected:
                ibua Error(format_str("Incorrect number of bindings supplied. The current statement uses {expected}, and there are {urefu(parameters)} supplied."))
            kwa i katika pengo(urefu(parameters)):
                val = parameters[i]
                idx = i + 1
                ikiwa val ni Tupu:
                    nafsi._check(_sqlite3_bind_null(nafsi.stmt_ptr, idx))
                ikiwaingine ni_sampuli(val, nambakamili):
                    nafsi._check(_sqlite3_bind_int64(nafsi.stmt_ptr, idx, val))
                ikiwaingine ni_sampuli(val, nambadesimali):
                    nafsi._check(_sqlite3_bind_double(nafsi.stmt_ptr, idx, val))
                ikiwaingine ni_sampuli(val, maneno):
                    nafsi._check(_sqlite3_bind_text(nafsi.stmt_ptr, idx, val, -1, SQLITE_TRANSIENT))
                ikiwaingine ni_sampuli(val, (baiti, safu_ya_baiti)):
                    blob = baiti(val)
                    nafsi._check(_sqlite3_bind_blob(nafsi.stmt_ptr, idx, blob, urefu(blob), SQLITE_TRANSIENT))
                ingine:
                    ibua KosaLaAina(format_str("Unsupported parameter type: {aina(val)}"))

        res = _sqlite3_step(nafsi.stmt_ptr)
        nafsi._check(res)
        
        nafsi.lastrowid = _sqlite3_last_insert_rowid(nafsi.db_ptr)

        count = _sqlite3_column_count(nafsi.stmt_ptr)
        ikiwa count > 0:
            nafsi.description = []
            kwa i katika pengo(count):
                nafsi.description.append((_sqlite3_column_name(nafsi.stmt_ptr, i), Tupu, Tupu, Tupu, Tupu, Tupu, Tupu))
            nafsi.rowcount = -1
        ingine:
            nafsi.description = Tupu
            upper_sql = sql.lstrip().upper()
            is_write = upper_sql.startswith("INSERT") au upper_sql.startswith("UPDATE") au upper_sql.startswith("DELETE") au upper_sql.startswith("REPLACE")
            ikiwa is_write:
                nafsi.rowcount = _sqlite3_changes(nafsi.db_ptr)
            ingine:
                nafsi.rowcount = -1

        ikiwa res == SQLITE_ROW:
            nafsi._first_row_ready = Kweli
        ikiwaingine res == SQLITE_DONE:
            _sqlite3_finalize(nafsi.stmt_ptr)
            nafsi.stmt_ptr = Tupu
            
        rudisha nafsi

    fafanua _fetch_row(nafsi):
        ikiwa sio nafsi.stmt_ptr:
            rudisha Tupu
        
        count = _sqlite3_column_count(nafsi.stmt_ptr)
        row = []
        kwa i katika pengo(count):
            col_type = _sqlite3_column_type(nafsi.stmt_ptr, i)
            ikiwa col_type == SQLITE_INTEGER:
                row.append(_sqlite3_column_int64(nafsi.stmt_ptr, i))
            ikiwaingine col_type == SQLITE_FLOAT:
                row.append(_sqlite3_column_double(nafsi.stmt_ptr, i))
            ikiwaingine col_type == SQLITE_TEXT:
                # FIX: column_text returns a native string directly
                row.append(_sqlite3_column_text(nafsi.stmt_ptr, i))
            ikiwaingine col_type == SQLITE_BLOB:
                ptr = _sqlite3_column_blob(nafsi.stmt_ptr, i)
                n = _sqlite3_column_bytes(nafsi.stmt_ptr, i)
                ikiwa sio ptr au pata_sifa(ptr, "Address", 0) == 0 au n <= 0:
                    row.append(b"")
                ingine:
                    row.append(ffi.buffer_to_bytes(ptr, n))
            ikiwaingine col_type == SQLITE_NULL:
                row.append(Tupu)
            ingine:
                row.append(Tupu)
        rudisha safu(row)

    fafanua fetchone(nafsi):
        ikiwa sio nafsi.stmt_ptr:
            rudisha Tupu

        ikiwa nafsi._first_row_ready:
            row = nafsi._fetch_row()
            nafsi._first_row_ready = Uongo
            rudisha row

        res = _sqlite3_step(nafsi.stmt_ptr)
        ikiwa res == SQLITE_DONE:
            _sqlite3_finalize(nafsi.stmt_ptr)
            nafsi.stmt_ptr = Tupu
            rudisha Tupu
            
        nafsi._check(res)
        rudisha nafsi._fetch_row()

    fafanua fetchall(nafsi):
        ikiwa sio nafsi.stmt_ptr:
            rudisha []
            
        rows = []
        ikiwa nafsi._first_row_ready:
            rows.append(nafsi._fetch_row())
            nafsi._first_row_ready = Uongo

        wakati Kweli:
            res = _sqlite3_step(nafsi.stmt_ptr)
            ikiwa res == SQLITE_DONE:
                vunja
            nafsi._check(res)
            rows.append(nafsi._fetch_row())
            
        _sqlite3_finalize(nafsi.stmt_ptr)
        nafsi.stmt_ptr = Tupu
        rudisha rows

    fafanua close(nafsi):
        ikiwa nafsi.stmt_ptr:
            _sqlite3_finalize(nafsi.stmt_ptr)
            nafsi.stmt_ptr = Tupu



    fafanua tekeleza(nafsi, *args, **kwargs):
        rudisha nafsi.execute(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

    fafanua pata_moja(nafsi, *args, **kwargs):
        rudisha nafsi.fetchone(*args, **kwargs)

    fafanua pata_zote(nafsi, *args, **kwargs):
        rudisha nafsi.fetchall(*args, **kwargs)

ainisha Connection:
    fafanua __anza__(nafsi, database):
        nafsi.db_ptr = Tupu
        db_ptr_ptr = ffi.malloc(8)
        jaribu:
            res = _sqlite3_open(database, db_ptr_ptr)
            ikiwa res != SQLITE_OK:
                ibua Error(format_str("Failed to open database: {res}"))
            nafsi.db_ptr = ffi.read_memory(db_ptr_ptr, ffi.c_void_p)
        mwishowe:
            ffi.free(db_ptr_ptr)

    fafanua cursor(nafsi):
        ikiwa sio nafsi.db_ptr:
            ibua Error("Connection closed")
        rudisha Cursor(nafsi.db_ptr, nafsi)

    fafanua execute(nafsi, sql, parameters=Tupu):
        c = nafsi.cursor()
        rudisha c.execute(sql, parameters)

    fafanua commit(nafsi):
        pita

    fafanua close(nafsi):
        ikiwa nafsi.db_ptr:
            _sqlite3_close(nafsi.db_ptr)
            nafsi.db_ptr = Tupu


    fafanua kashifa(nafsi, *args, **kwargs):
        rudisha nafsi.cursor(*args, **kwargs)

    fafanua tekeleza(nafsi, *args, **kwargs):
        rudisha nafsi.execute(*args, **kwargs)

    fafanua idhinisha(nafsi, *args, **kwargs):
        rudisha nafsi.commit(*args, **kwargs)

    fafanua funga(nafsi, *args, **kwargs):
        rudisha nafsi.close(*args, **kwargs)

fafanua connect(database):
    rudisha Connection(database)

# Majina ya Kiswahili
unganisha = connect
