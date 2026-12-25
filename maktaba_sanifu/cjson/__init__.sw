"""
A high-performance Swalang wrapper for the cJSON library, built using the Swalang FFI.
This module provides fast JSON encoding and decoding.
"""

leta ffi
leta sys

# ==============================================================================
#  Platform-Aware Library Loading
# ==============================================================================

fafanua _load_library():
    platform = sys.platform
    candidates =[]
    ikiwa platform == 'linux':
        candidates =["bin/x86_64-linux/cjson/libcjson.so", "libcjson.so"]
    ikiwaingine platform == 'windows':
        candidates =["bin/x86_64-windows-gnu/cjson/cjson.dll", "cjson.dll"]
    ikiwaingine platform == 'darwin':
        candidates = ["libcjson.dylib"]
    
    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load cjson shared library")

_lib = _load_library()

CJSON_AVAILABLE = Uongo
ikiwa _lib:
    CJSON_AVAILABLE = Kweli
ingine:
    andika("JSON functionality in the 'cjson' module will not be available.")

# ==============================================================================
#  Exception and Constants
# ==============================================================================

ainisha CJSONError(Exception):
    """Exception raised for cJSON-related errors."""
    pita

# cJSON object types
cJSON_Invalid = 0
cJSON_False = (1 << 0)
cJSON_True = (1 << 1)
cJSON_NULL = (1 << 2)
cJSON_Number = (1 << 3)
cJSON_String = (1 << 4)
cJSON_Array = (1 << 5)
cJSON_Object = (1 << 6)

# ==============================================================================
#  Define C Function Signatures
# ==============================================================================

ikiwa CJSON_AVAILABLE:
    # --- Parsing and Printing ---
    _cJSON_Parse = _lib.cJSON_Parse([ffi.c_char_p], ffi.c_void_p)
    # FIX: Ensure Print returns void_p so we get the raw pointer back to free it
    _cJSON_PrintUnformatted = _lib.cJSON_PrintUnformatted([ffi.c_void_p], ffi.c_void_p)
    _cJSON_Print = _lib.cJSON_Print([ffi.c_void_p], ffi.c_void_p)
    _cJSON_Delete = _lib.cJSON_Delete([ffi.c_void_p], Tupu)

    # --- Object Creation ---
    _cJSON_CreateNull = _lib.cJSON_CreateNull([], ffi.c_void_p)
    _cJSON_CreateTrue = _lib.cJSON_CreateTrue([], ffi.c_void_p)
    _cJSON_CreateFalse = _lib.cJSON_CreateFalse([], ffi.c_void_p)
    _cJSON_CreateNumber = _lib.cJSON_CreateNumber([ffi.c_double], ffi.c_void_p)
    _cJSON_CreateString = _lib.cJSON_CreateString([ffi.c_char_p], ffi.c_void_p)
    _cJSON_CreateArray = _lib.cJSON_CreateArray([], ffi.c_void_p)
    _cJSON_CreateObject = _lib.cJSON_CreateObject([], ffi.c_void_p)

    # --- Object Manipulation ---
    # cJSON uses 32-bit ints for booleans inside its API.
    _cJSON_AddItemToArray = _lib.cJSON_AddItemToArray([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
    _cJSON_AddItemToObject = _lib.cJSON_AddItemToObject([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)

    # --- Object Traversal and Reading ---
    _cJSON_GetObjectItem = _lib.cJSON_GetObjectItem([ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
    _cJSON_GetArraySize = _lib.cJSON_GetArraySize([ffi.c_void_p], ffi.c_int32)
    _cJSON_GetArrayItem = _lib.cJSON_GetArrayItem([ffi.c_void_p, ffi.c_int32], ffi.c_void_p)

# ==============================================================================
#  Internal Helper Functions for Conversion
# ==============================================================================

fafanua _cjson_to_swalang(item_ptr):
    ikiwa sio item_ptr au pata_sifa(item_ptr, "Address", 0) == 0:
        rudisha Tupu

    # Mask with 0xFF to remove extra cJSON flags (like cJSON_IsReference)
    item_type_obj = ffi.read_memory_with_offset(item_ptr, 24, ffi.c_int32)
    item_type = nambakamili(maneno(item_type_obj)) & 0xFF

    ikiwa item_type == cJSON_False:
        rudisha Uongo
    ikiwaingine item_type == cJSON_True:
        rudisha Kweli
    ikiwaingine item_type == cJSON_NULL:
        rudisha Tupu
    ikiwaingine item_type == cJSON_Number:
        num_obj = ffi.read_memory_with_offset(item_ptr, 48, ffi.c_double)
        num = nambadesimali(maneno(num_obj))
        ikiwa num == nambakamili(num):
            rudisha nambakamili(num)
        rudisha num
    ikiwaingine item_type == cJSON_String:
        str_val = ffi.read_memory_with_offset(item_ptr, 32, ffi.c_char_p)
        ikiwa ni_sampuli(str_val, maneno):
            rudisha str_val
        rudisha ""
    ikiwaingine item_type == cJSON_Array:
        arr =[]
        size = _cJSON_GetArraySize(item_ptr)
        i = 0
        wakati i < size:
            elem_ptr = _cJSON_GetArrayItem(item_ptr, i)
            arr.append(_cjson_to_swalang(elem_ptr))
            i = i + 1
        rudisha arr
    ikiwaingine item_type == cJSON_Object:
        obj = {}
        child_ptr = ffi.read_memory_with_offset(item_ptr, 16, ffi.c_void_p)
        
        wakati child_ptr na pata_sifa(child_ptr, "Address", 0) != 0:
            key_val = ffi.read_memory_with_offset(child_ptr, 56, ffi.c_char_p)
            key = key_val ikiwa ni_sampuli(key_val, maneno) ingine ""
            
            obj[key] = _cjson_to_swalang(child_ptr)
            child_ptr = ffi.read_memory_with_offset(child_ptr, 0, ffi.c_void_p)
        rudisha obj

    rudisha Tupu

fafanua _swalang_to_cjson(item):
    ikiwa item ni Tupu:
        rudisha _cJSON_CreateNull()
    ikiwaingine ni_sampuli(item, ukweli):
        rudisha _cJSON_CreateTrue() ikiwa item ingine _cJSON_CreateFalse()
    ikiwaingine ni_sampuli(item, (nambakamili, nambadesimali)):
        rudisha _cJSON_CreateNumber(nambadesimali(item))
    ikiwaingine ni_sampuli(item, maneno):
        rudisha _cJSON_CreateString(item.encode('utf-8'))
    ikiwaingine ni_sampuli(item, orodha):
        c_array = _cJSON_CreateArray()
        kwa elem katika item:
            c_elem = _swalang_to_cjson(elem)
            _cJSON_AddItemToArray(c_array, c_elem)
        rudisha c_array
    ikiwaingine ni_sampuli(item, kamusi):
        c_obj = _cJSON_CreateObject()
        kwa pair katika item.items(): # Safe unpack since Go backend was fixed
            key = pair[0]
            value = pair[1]
            ikiwa sio ni_sampuli(key, maneno):
                key = maneno(key)
            c_value = _swalang_to_cjson(value)
            _cJSON_AddItemToObject(c_obj, key.encode('utf-8'), c_value)
        rudisha c_obj
    ingine:
        ibua CJSONError(format_str("Object of type '{aina(item)}' is not JSON serializable"))

# ==============================================================================
#  High-Level Swalang API
# ==============================================================================

fafanua loads(json_string):
    ikiwa sio CJSON_AVAILABLE:
        ibua CJSONError("cJSON library not available")
    ikiwa sio ni_sampuli(json_string, maneno):
        ibua KosaLaAina("the JSON object must be a string")

    root_ptr = _cJSON_Parse(json_string.encode('utf-8'))
    ikiwa sio root_ptr au pata_sifa(root_ptr, "Address", 0) == 0:
        ibua CJSONError("Failed to parse JSON string.")
    
    jaribu:
        swalang_obj = _cjson_to_swalang(root_ptr)
        rudisha swalang_obj
    mwishowe:
        _cJSON_Delete(root_ptr)

fafanua dumps(obj, indent=Uongo):
    ikiwa sio CJSON_AVAILABLE:
        ibua CJSONError("cJSON library not available")

    cjson_obj_ptr = _swalang_to_cjson(obj)
    ikiwa sio cjson_obj_ptr au pata_sifa(cjson_obj_ptr, "Address", 0) == 0:
        ibua CJSONError("Failed to convert Swalang object to cJSON structure.")

    jaribu:
        ikiwa indent:
            char_ptr = _cJSON_Print(cjson_obj_ptr)
        ingine:
            char_ptr = _cJSON_PrintUnformatted(cjson_obj_ptr)
            
        ikiwa sio char_ptr au pata_sifa(char_ptr, "Address", 0) == 0:
            ibua CJSONError("Failed to print cJSON structure to string.")
        
        jaribu:
            result_string = ffi.string_at(char_ptr)
            rudisha result_string
        mwishowe:
            ffi.free(char_ptr)
            
    mwishowe:
        _cJSON_Delete(cjson_obj_ptr)

# Majina ya Kiswahili
tupa_maneno = dumps
pakia_maneno = loads
