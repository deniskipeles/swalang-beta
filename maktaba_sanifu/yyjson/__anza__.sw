"""
A blazing fast Swalang wrapper for the yyjson library using the FFI.
Reads JSON structs directly from memory offsets for maximum performance.
"""

leta ffi
leta sys

fafanua _load_library():
    platform = sys.platform
    candidates = []
    ikiwa platform == 'linux':
        candidates =["bin/x86_64-linux/yyjson/libyyjson.so", "libyyjson.so"]
    ikiwaingine platform == 'windows':
        candidates =["bin/x86_64-windows-gnu/yyjson/yyjson.dll", "yyjson.dll"]
    ikiwaingine platform == 'darwin':
        candidates = ["libyyjson.dylib"]
    
    kwa name katika candidates:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    ibua ffi.FFIError("Could not load yyjson shared library")

_lib = _load_library()

ainisha YYJSONError(Exception):
    pita

# --- C Function Signatures ---
# We must use yyjson_read_opts because yyjson_read is static inline in the C header
_yyjson_read_opts = _lib.yyjson_read_opts([ffi.c_char_p, ffi.c_uint64, ffi.c_uint32, ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)

# --- Memory Parsing Logic (loads) ---
fafanua _parse_val(root_ptr, offset):
    """
    Directly reads a yyjson_val struct from memory.
    yyjson_val is exactly 16 bytes.
    Returns: (parsed_value, offset_of_next_sibling)
    """
    tag_obj = ffi.read_memory_with_offset(root_ptr, offset, ffi.c_uint64)
    tag = nambakamili(maneno(tag_obj))
    
    # 3 bits for type
    typ = tag & 7 
    # 5 bits for subtype
    subtype = (tag >> 3) & 31 
    
    # By default, primitive values take exactly 16 bytes
    next_off = offset + 16
    
    # For Collections (Array/Object), yyjson stores the total byte size
    # of the collection (including children) in the union field at offset + 8
    ikiwa typ == 6 au typ == 7:
        ofs_obj = ffi.read_memory_with_offset(root_ptr, offset + 8, ffi.c_uint64)
        next_off = offset + nambakamili(maneno(ofs_obj))
    
    ikiwa typ == 2: # NULL
        rudisha Tupu, next_off
    ikiwaingine typ == 3: # BOOL
        rudisha (subtype == 1), next_off
    ikiwaingine typ == 4: # NUM
        ikiwa subtype == 0:   # uint
            num_obj = ffi.read_memory_with_offset(root_ptr, offset + 8, ffi.c_uint64)
            rudisha nambakamili(maneno(num_obj)), next_off
        ikiwaingine subtype == 1: # sint
            num_obj = ffi.read_memory_with_offset(root_ptr, offset + 8, ffi.c_int64)
            rudisha nambakamili(maneno(num_obj)), next_off
        ikiwaingine subtype == 2: # real
            num_obj = ffi.read_memory_with_offset(root_ptr, offset + 8, ffi.c_double)
            rudisha nambadesimali(maneno(num_obj)), next_off
    ikiwaingine typ == 5: # STR
        str_ptr = ffi.read_memory_with_offset(root_ptr, offset + 8, ffi.c_void_p)
        # Length is stored in the upper 56 bits
        str_len = tag >> 8
        str_val = ffi.string_at(str_ptr, str_len)
        rudisha str_val ikiwa ni_sampuli(str_val, maneno) ingine "", next_off
    ikiwaingine typ == 6: # ARR
        # Number of elements is stored in the upper 56 bits
        count = tag >> 8
        arr = []
        curr_off = offset + 16 # First element immediately follows the array header
        kwa _ katika pengo(count):
            val, curr_off = _parse_val(root_ptr, curr_off)
            arr.append(val)
        rudisha arr, next_off
    ikiwaingine typ == 7: # OBJ
        count = tag >> 8
        obj = {}
        curr_off = offset + 16
        kwa _ katika pengo(count):
            # Keys and values alternate sequentially in memory
            key, curr_off = _parse_val(root_ptr, curr_off)
            val, curr_off = _parse_val(root_ptr, curr_off)
            obj[key] = val
        rudisha obj, next_off
        
    ibua YYJSONError(format_str("Unknown yyjson type tag: {typ} (Full tag: {tag})"))

fafanua loads(json_string):
    ikiwa sio ni_sampuli(json_string, maneno):
        ibua KosaLaAina("JSON document must be a string")
        
    json_bytes = json_string.encode('utf-8')
    
    # Call yyjson_read_opts instead of yyjson_read
    doc_ptr = _yyjson_read_opts(json_bytes, urefu(json_bytes), 0, Tupu, Tupu)
    ikiwa sio doc_ptr au sio pata_sifa(doc_ptr, "Address", Tupu):
        ibua YYJSONError("Failed to parse JSON string")
        
    jaribu:
        # The root yyjson_val pointer is the first member (offset 0) of the doc struct
        root_val_ptr = ffi.read_memory_with_offset(doc_ptr, 0, ffi.c_void_p)
        ikiwa sio root_val_ptr au sio pata_sifa(root_val_ptr, "Address", Tupu):
            rudisha Tupu
            
        result, _ = _parse_val(root_val_ptr, 0)
        rudisha result
    mwishowe:
        # Since we use default allocator, ffi.free is perfectly safe and equivalent to yyjson_doc_free
        ffi.free(doc_ptr)

# --- Tree Building Logic (dumps) ---
# Since yyjson mutable API is largely static inline, we use a pure-Python string builder
fafanua dumps(obj, indent=Uongo, _level=0):
    ikiwa obj ni Tupu:
        rudisha "null"
    ikiwaingine ni_sampuli(obj, ukweli):
        rudisha "true" ikiwa obj ingine "false"
    ikiwaingine ni_sampuli(obj, (nambakamili, nambadesimali)):
        rudisha maneno(obj)
    ikiwaingine ni_sampuli(obj, maneno):
        s = obj.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '\\r').replace('\t', '\\t')
        rudisha format_str('"{s}"')
    ikiwaingine ni_sampuli(obj, orodha) au ni_sampuli(obj, safu):
        ikiwa urefu(obj) == 0: rudisha "[]"
        items =[]
        kwa item katika obj:
            items.append(dumps(item, indent, _level+1))
        ikiwa indent:
            pad = "  " * (_level + 1)
            end_pad = "  " * _level
            rudisha "[\n" + pad + (",\n" + pad).join(items) + "\n" + end_pad + "]"
        rudisha "[" + ", ".join(items) + "]"
    ikiwaingine ni_sampuli(obj, kamusi):
        ikiwa urefu(obj) == 0: rudisha "{}"
        items = []
        kwa pair katika obj.items():
            k = pair[0]
            v = pair[1]
            ikiwa sio ni_sampuli(k, maneno):
                k = maneno(k)
            k_esc = k.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '\\r').replace('\t', '\\t')
            v_str = dumps(v, indent, _level+1)
            ikiwa indent:
                items.append(format_str('  "{k_esc}": {v_str}'))
            ingine:
                items.append(format_str('"{k_esc}": {v_str}'))
        ikiwa indent:
            pad = "  " * (_level + 1)
            end_pad = "  " * _level
            rudisha "{\n" + pad + (",\n" + pad).join(items) + "\n" + end_pad + "}"
        rudisha "{" + ", ".join(items) + "}"
    ingine:
        ibua KosaLaAina(format_str("Object of type {aina(obj)} is not JSON serializable"))

# Majina ya Kiswahili
tupa_maneno = dumps
pakia_maneno = loads
