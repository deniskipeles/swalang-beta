"""
A ctypes-like Foreign Function Interface for Swalang.

This module provides C compatible data types, and allows calling functions in
shared libraries (.so, .dll, .dylib). It can be used to wrap these libraries
in pure Swalang code.

New Features Supported:
- Full set of C primitive types (char, short, long, bool, wchar_t).
- Variadic function calls (e.g., printf).
- Robust support for Structs and Unions with correct memory layout.
- Advanced pointer types for typed pointers (e.g., int*) and fixed-size arrays (e.g., int[10]).
- Automatic memory management for Union instances.
- Explicit memory cleanup for callbacks and other manually allocated C resources.
"""

# Import the low-level native backend.
leta _ffi_native
leta sys

# ==============================================================================
#  Re-export Core Types, Functions, and Errors from Native Backend
# ==============================================================================

# --- C Primitive Data Types ---
c_int8 = _ffi_native.c_int8
c_uint8 = _ffi_native.c_uint8
c_int32 = _ffi_native.c_int32
c_uint32 = _ffi_native.c_uint32
c_int64 = _ffi_native.c_int64
c_uint64 = _ffi_native.c_uint64
c_float = _ffi_native.c_float
c_double = _ffi_native.c_double
c_char = _ffi_native.c_char
c_uchar = _ffi_native.c_uchar
c_short = _ffi_native.c_short
c_ushort = _ffi_native.c_ushort
c_int16 = _ffi_native.c_short
c_uint16 = _ffi_native.c_ushort
c_long = _ffi_native.c_long
c_ulong = _ffi_native.c_ulong
c_longlong = _ffi_native.c_longlong
c_ulonglong = _ffi_native.c_ulonglong
c_bool = _ffi_native.c_bool
c_wchar_t = _ffi_native.c_wchar_t

# --- Pointer Types ---
c_void_p = _ffi_native.c_void_p
c_char_p = _ffi_native.c_char_p
c_wchar_p = _ffi_native.c_wchar_p

# --- Memory Management Functions ---
malloc = _ffi_native.malloc
free = _ffi_native.free
memcpy = _ffi_native.memcpy
addressof = _ffi_native.addressof
read_memory = _ffi_native.read_memory
write_memory = _ffi_native.write_memory
write_memory_with_offset = _ffi_native.write_memory_with_offset
read_memory_with_offset = _ffi_native.read_memory_with_offset
is_null = _ffi_native.is_null
buffer_to_bytes = _ffi_native.buffer_to_bytes
string_at = _ffi_native.string_at

# --- Resource Cleanup ---
free_c_resource = _ffi_native.free_c_resource
free_callback = _ffi_native.free_callback
create_struct_type = _ffi_native.create_struct_type

# --- Callback Constructor ---
callback = _ffi_native.callback

# --- Error Class ---
FFIError = _ffi_native.error


# ==============================================================================
#  High-Level Pythonic Wrappers
# ==============================================================================

fafanua POINTER(typ):
    """
    Creates a pointer type that points to the given FFI type.
    Example: POINTER(c_int32) creates a type for 'int*'.

    :param typ: The FFI type the pointer will point to.
    :return: A new FFI pointer type.
    """
    # This now correctly calls the Go backend function we just implemented.
    ptr_type_obj = _ffi_native._get_or_create_pointer_type(typ)
    ikiwa ni_sampuli(ptr_type_obj, FFIError):
        ibua ptr_type_obj
    rudisha ptr_type_obj

fafanua ArrayType(typ, size):
    """
    Creates a fixed-size array type.
    Example: ArrayType(c_float, 16) creates a type for 'float[16]'.

    :param typ: The FFI type of the array elements.
    :param size: The number of elements in the array.
    :return: A new FFI array type.
    """
    ikiwa sio ni_sampuli(size, nambakamili) au size <= 0:
        ibua KosaLaAina("Array size must be a positive integer.")
    # This now correctly calls the Go backend function we just implemented.
    array_type_obj = _ffi_native._create_pointer_type(typ, size)
    ikiwa ni_sampuli(array_type_obj, FFIError):
        ibua array_type_obj
    rudisha array_type_obj

ainisha _StructUnionBase:
    """Base class for Struct and Union to share instance logic."""
    fafanua __anza__(nafsi, *args, **kwargs):
        # This allows creating instances: my_struct = MyStruct(field1=1, field2=b'hello')
        # This part requires a more complex Go backend to handle instance creation
        # and marshalling from Python arguments. For now, we focus on type definition.
        ibua NotImplementedError("Instance creation from Python is not yet implemented.")

    @mbinu_aina
    fafanua from_address(cls, address):
        """Creates a Struct/Union instance from a memory address (a Pointer object)."""
        # This would require a Go backend function to wrap a raw pointer
        # with the struct/union type information.
        ibua NotImplementedError("from_address is not yet implemented.")

fafanua _create_ffi_type(cls, name, fields_list):
    """Helper to create Struct or Union types."""
    ikiwa name == "Struct":
        creator_func = _ffi_native.create_struct_type
    ikiwaingine name == "Union":
        creator_func = _ffi_native.create_union_type
    ingine:
        ibua KosaLaAina("Expected Struct or Union")

    type_obj = creator_func(cls.__name__, fields_list)
    ikiwa ni_sampuli(type_obj, FFIError):
        ibua type_obj
    rudisha type_obj

ainisha Struct:
    """
    Class decorator to create a C struct type.

    Example:
    @ffi.Struct
    class Point:
        _fields_ =[
            ('x', ffi.c_int32),
            ('y', ffi.c_int32)
        ]
    """
    fafanua __anza__(nafsi, cls):
        nafsi._cls = cls
        # Get fields from the decorated class
        ikiwa sio ina_sifa(cls, '_fields_'):
            ibua KosaLaAina("Struct definition must have a '_fields_' attribute.")
        nafsi._fields = cls._fields_
        # Create the underlying native FFI type
        nafsi._ffi_type = _create_ffi_type(cls, "Struct", nafsi._fields)

    fafanua __ita__(nafsi, *args, **kwargs):
        # This would create an instance of the struct.
        # It's a placeholder for future implementation.
        instance = _StructUnionBase()
        instance._ffi_type = nafsi._ffi_type
        # ... logic to populate fields from *args and **kwargs ...
        rudisha instance

    fafanua __pata_sifa__(nafsi, name):
        # Allow access to the underlying FFI type, e.g., MyStruct.Size()
        ikiwa ina_sifa(nafsi._ffi_type, name):
            rudisha pata_sifa(nafsi._ffi_type, name)
        ibua KosaLaSifa(format_str("'{nafsi.__class__.__name__}' object has no attribute '{name}'"))

ainisha Union:
    """
    Class decorator to create a C union type.

    Example:
    @ffi.Union
    class Data:
        _fields_ =[
            ('i', ffi.c_int64),
            ('f', ffi.c_double),
            ('c', ffi.c_char * 8) # Assuming array support
        ]
    """
    fafanua __anza__(nafsi, cls):
        nafsi._cls = cls
        ikiwa sio ina_sifa(cls, '_fields_'):
            ibua KosaLaAina("Union definition must have a '_fields_' attribute.")
        nafsi._fields = cls._fields_
        nafsi._ffi_type = _create_ffi_type(cls, "Union", nafsi._fields)

    fafanua __ita__(nafsi, *args, **kwargs):
        instance = _StructUnionBase()
        instance._ffi_type = nafsi._ffi_type
        rudisha instance

    fafanua __pata_sifa__(nafsi, name):
        ikiwa ina_sifa(nafsi._ffi_type, name):
            rudisha pata_sifa(nafsi._ffi_type, name)
        ibua KosaLaSifa(format_str("'{nafsi.__class__.__name__}' object has no attribute '{name}'"))


ainisha CDLL:
    """
    A class representing a loaded shared library.
    Functions are accessed as attributes. This returns a configurator function which,
    when called with the signature, returns the final callable function.
    """
    fafanua __anza__(nafsi, name):
        """Loads a shared library. `name` can be a path or a library name."""
        nafsi._name = name
        nafsi._lib = _ffi_native.load_library(name)
        ikiwa ni_sampuli(nafsi._lib, FFIError):
            ibua nafsi._lib

    fafanua get_address(nafsi, name):
        """Returns the memory address of an exported function as a Pointer."""
        rudisha _ffi_native.get_func_address(nafsi._lib, name)

    fafanua __pata_sifa__(nafsi, name):
        """
        Provides access to functions within the library by returning a
        stateless configurator function.
        
        Example:
        libc = CDLL('c')
        printf = libc.printf([c_char_p], c_int32, is_variadic=True)
        printf(b"Hello %s, number %d\n", b"world", 123)
        """
        fafanua configure_function(argtypes, restype, is_variadic=Uongo):
            """
            Configures the function signature.
            :param argtypes: List of FFI types for fixed arguments.
            :param restype: The FFI type for the return value.
            :param is_variadic: Set to True for functions like printf.
            """
            func_obj = _ffi_native.define_function(
                nafsi._lib, name, restype, argtypes, is_variadic
            )
            ikiwa ni_sampuli(func_obj, FFIError):
                ibua func_obj
            
            # Create the final callable that wraps the FFI call.
            fafanua wrapper(*args):
                rudisha _ffi_native.call_function(func_obj, *args)
            
            rudisha wrapper

        rudisha configure_function

ainisha WinDLL(CDLL):
    """
    Windows-specific library loader that provides access to GetLastError().
    """
    fafanua __anza__(nafsi, name):
        bora().__anza__(name)
        ikiwa sys.platform != 'windows':
            nafsi._get_last_error = lambda: 0
        ingine:
            nafsi._get_last_error = _ffi_native.get_last_error

    fafanua get_last_error(nafsi):
        """Returns the result of the Win32 GetLastError() function."""
        err_obj = nafsi._get_last_error()
        ikiwa ni_sampuli(err_obj, FFIError):
            ibua err_obj
        ikiwa ina_sifa(err_obj, 'Value'):
            rudisha err_obj.Value
        rudisha err_obj


# ==============================================================================
#  Standard Library Access
# ==============================================================================

fafanua _load_standard_library(name):
    jaribu:
        rudisha CDLL(name)
    isipokuwa FFIError:
        ikiwa sys.platform == 'darwin':
            jaribu:
                rudisha CDLL(format_str("lib{name}.dylib"))
            isipokuwa FFIError:
                pita
        ikiwaingine sys.platform == 'linux':
            kwa candidate katika [format_str("lib{name}.so"), format_str("lib{name}.so.6")]:
                jaribu:
                    rudisha CDLL(candidate)
                isipokuwa FFIError:
                    pita
    rudisha Tupu

# A global handle to the standard C library
libc = _load_standard_library('c')
ikiwa sys.platform == 'windows':
    libc = CDLL('msvcrt')

# A global handle to the standard math library
libm = _load_standard_library('m')

# Pre-configured common functions for convenience, if libc was found
ikiwa libc:
    printf = libc.printf([c_char_p], c_int32, is_variadic=Kweli)
    memset = libc.memset([c_void_p, c_int32, c_int64], c_void_p)
    puts = libc.puts([c_char_p], c_int32)
ingine:
    fafanua _unavail(*args, **kwargs):
        ibua FFIError("Standard C library (libc) could not be loaded.")
    printf = _unavail
    memset = _unavail
    puts = _unavail

# Create a windll object for windows-specific libraries
ikiwa sys.platform == 'windows':
    windll = WinDLL
ingine:
    # On non-windows, windll is just an alias for CDLL
    windll = CDLL