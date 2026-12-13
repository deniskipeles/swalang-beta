//go:build sw

package constants

// ============================================================================
// Sys Module Constants (from stdlib/sys)
// ============================================================================
// These constants define the metadata, lookup keys, and error messages for the
// built-in 'sys' module.
// Translation Note: Do not translate module names or environment keys (like "sys",
// "argv", "platform"), as they are hardcoded into the import/runtime engine.
// When translating errors, ensure that format verbs (e.g., %d, %s) are kept as-is.
const (
	SYS_MODULE_NAME          = "sys"
	SYS_MODULE_BUILTIN_PATH  = "<builtin>"
	SYS_ARGV_KEY             = "argv"
	SYS_EXIT_KEY             = "exit"
	SYS_PLATFORM_KEY         = "platform"
	SYS_EXIT_ARG_COUNT_ERROR = "sys.exit() inachukua isiyozidi hoja 1 (%d zimetolewa)"
	SYS_EXIT_ARG_TYPE_ERROR  = "hoja ya sys.exit() lazima iwe nambari kamili au Tupu, si %s"
)

// ============================================================================
// Platform Resolution Constants (from stdlib/platform)
// ============================================================================
// These constants support dynamic loading (.so / .dll) across different OS platforms.
// Translation Note: Translate the error strings to match user-facing error standards,
// while preserving the Go string format verbs (e.g., %s, %w).
const (
	PLATFORM_DLOPEN_FAILED_ERROR            = "dlopen imeshindwa: %s"
	PLATFORM_DLCLOSE_FAILED_ERROR           = "dlclose imeshindwa: %s"
	PLATFORM_DLSYM_FAILED_ERROR             = "dlsym imeshindwa kwa '%s': %s"
	PLATFORM_UNIX_LIB_EXTENSION             = ".so"
	PLATFORM_WINDOWS_KERNEL32_DLL           = "kernel32.dll"
	PLATFORM_WINDOWS_LOAD_KERNEL32_ERROR    = "haikuweza kupakia kernel32.dll: %w"
	PLATFORM_WINDOWS_SET_DLL_DIR_PROC       = "SetDllDirectoryW"
	PLATFORM_WINDOWS_FIND_PROC_ERROR        = "haikuweza kupata SetDllDirectoryW katika kernel32.dll: %w"
	PLATFORM_WINDOWS_UTF16_CONVERSION_ERROR = "haikuweza kubadilisha njia '%s' kuwa UTF16: %w"
	PLATFORM_WINDOWS_SET_DLL_DIR_FAIL_ERROR = "mwito kwa SetDllDirectoryW kwa njia '%s' umeshindwa: %w"
	PLATFORM_WINDOWS_LOAD_LIBRARY_ERROR     = "LoadLibrary imeshindwa kwa '%s': %w"
	PLATFORM_WINDOWS_FREE_LIBRARY_ERROR     = "FreeLibrary imeshindwa: %w"
	PLATFORM_WINDOWS_GET_PROC_ADDRESS_ERROR = "GetProcAddress imeshindwa kwa '%s': %w"
	PLATFORM_WINDOWS_LIB_EXTENSION          = ".dll"
)

// ============================================================================
// Importlib Module Constants (from stdlib/importlib)
// ============================================================================
// Supports the dynamic import mechanism (swalang_importlib) for loading modules.
// Translation Note: Do not alter names or paths like "swalang_importlib", as the
// virtual machine's loader is tightly coupled to these exact strings.
const (
	IMPORTLIB_LOAD_MODULE_BUILTIN_NAME   = "swalang_importlib.load_module_from_path"
	IMPORTLIB_LOAD_MODULE_NOT_INIT_ERROR = "swalang_importlib.load_module_from_path haijaanzishwa ipasavyo na mkalimani"
	IMPORTLIB_LOAD_MODULE_METHOD_NAME    = "load_module_from_path"
	IMPORTLIB_MODULE_NAME                = "swalang_importlib"
)

// ============================================================================
// FFI Platform Resolution Constants (from stdlib/ffi/platform_*)
// ============================================================================
// Directory paths, environment variable names, and resolution details for FFI operations.
// Translation Note: Path strings, env keys, and the ELF header validation substring
// are internal system contracts and must remain untranslated.
const (
	FFI_GO_MOD_FILE                    = "go.mod"
	FFI_BIN_DIR                        = "bin"
	FFI_LIB_DIR                        = "lib"
	FFI_LIB_PREFIX                     = "lib"
	FFI_UNIX_LIB_PATH                  = "/lib"
	FFI_UNIX_USR_LIB_PATH              = "/usr/lib"
	FFI_UNIX_USR_LOCAL_LIB_PATH        = "/usr/local/lib"
	FFI_UNIX_LIB_X86_PATH              = "/lib/x86_64-linux-gnu"
	FFI_UNIX_USR_LIB_X86_PATH          = "/usr/lib/x86_64-linux-gnu"
	FFI_ELF_HEADER_ERROR_SUBSTR        = "invalid ELF header"
	FFI_LOAD_ELF_ERR_FORMAT            = "haikuweza kupakia maktaba '%s': %v (kosa la ELF: %v)"
	FFI_LOAD_LIB_ERR_FORMAT            = "haikuweza kupakia maktaba '%s': %v \n(Kosa la njia ya awali: %v)"
	FFI_WINDOWS_GET_LAST_ERR_PROC      = "GetLastError"
	FFI_WINDOWS_GET_LAST_ERR_ARG_ERROR = "get_last_error() haichukui hoja yoyote"
	FFI_WINDOWS_GET_LAST_ERR_METHOD    = "get_last_error"
	FFI_WINDOWS_GET_LAST_ERR_BUILTIN   = "_ffi.get_last_error"
	FFI_WINDOWS_WINDIR_ENV             = "WINDIR"
	FFI_WINDOWS_SYSTEM32_DIR           = "System32"
	FFI_WINDOWS_SYSWOW64_DIR           = "SysWOW64"
	FFI_LAYOUT_MALLOC_FAILED           = "malloc imeshindwa kwa safu ya type_info"
	FFI_LAYOUT_CALCULATION_FAILED      = "calculate_struct_layout imeshindwa, huenda kumbukumbu imeisha"
)

// ============================================================================
// FFI Types, Environment Keys, and Messages (from stdlib/ffi/ffi.go)
// ============================================================================
// These constants define the core vocabulary of the FFI native module, mapping Go
// primitives to their C equivalents, defining inspection formats, and presenting errors.
// Translation Note:
//  1. "Type Names" and "Environment Keys" are internal identifiers — do not translate them.
//  2. "Inspection Formats" represent internal debug visualizers; change with caution.
//  3. "Errors & Messages" are user-visible during runtime failures and can be translated,
//     always preserving formattable variables like %s, %d, %v, or %T.
const (
	// --- Type Names ---
	FFI_PRIMITIVE_TYPE_NAME    = "FFI_PRIMITIVE_TYPE"
	FFI_POINTER_TYPE_NAME      = "FFI_POINTER_TYPE"
	FFI_POINTER_TYPE_NAME_INST = "FFI_POINTER"
	FFI_STRUCT_TYPE_NAME       = "FFI_STRUCT_TYPE"
	FFI_UNION_TYPE_NAME        = "FFI_UNION_TYPE"
	FFI_UNION_INST_TYPE_NAME   = "FFI_UNION_INSTANCE"
	FFI_LIBRARY_TYPE_NAME      = "FFI_LIBRARY"
	FFI_FUNCTION_TYPE_NAME     = "FFI_FUNCTION"
	FFI_CALLBACK_TYPE_NAME     = "FFI_CALLBACK"

	// --- Inspection Formats ---
	FFI_PRIMITIVE_INSPECT     = "<ffi_type %s>"
	FFI_POINTER_INSPECT       = "<ffi_type POINTER TO %s>"
	FFI_POINTER_ARRAY_INSPECT = "<ffi_type POINTER TO %s[%d]>"
	FFI_VOID_P_INSPECT        = "<ffi_type c_void_p>"
	FFI_STRUCT_INSPECT        = "<ffi_type struct %s>"
	FFI_UNION_INSPECT         = "<ffi_type union %s>"
	FFI_UNION_FREED_INSPECT   = "<muungano ulioachiliwa %s>"
	FFI_UNION_INST_INSPECT    = "<sampuli ya muungano %s katika %p>"
	FFI_LIBRARY_INSPECT       = "<ffi.Library '%s' kutoka %s>"
	FFI_FUNCTION_INSPECT      = "<ffi.Function %s kutoka %s>"
	FFI_POINTER_NULL_INSPECT  = "<ffi.Pointer NULL>"
	FFI_POINTER_INST_INSPECT  = "<ffi.Pointer at %p>"
	FFI_CALLBACK_INSPECT      = "<ffi.Callback kwa %s>"

	// --- Attributes and Method Names ---
	FFI_SIZE_METHOD_NAME     = "Size"
	FFI_POINTER_ADDRESS_ATTR = "Address"
	FFI_UNION_ADDRESS_ATTR   = "address"
	FFI_IS_CALLBACK_ATTR     = "is_callback"

	// --- Builtin Method Display Names ---
	FFI_PRIMITIVE_SIZE_BUILTIN_NAME = "FFIType.Size"
	FFI_POINTER_SIZE_BUILTIN_NAME   = "FFIPointerType.Size"
	FFI_POINTER_CALL_BUILTIN_NAME   = "FFIPointerType.__ita__"
	FFI_STRUCT_SIZE_BUILTIN_NAME    = "FFIStructType.Size"
	FFI_UNION_SIZE_BUILTIN_NAME     = "FFIUnionType.Size"

	// --- Environment Keys (Module Scope) ---
	FFI_ENV_LOAD_LIBRARY        = "load_library"
	FFI_ENV_DEFINE_FUNCTION     = "define_function"
	FFI_ENV_CALL_FUNCTION       = "call_function"
	FFI_ENV_MALLOC              = "malloc"
	FFI_ENV_FREE                = "free"
	FFI_ENV_MEMCPY              = "memcpy"
	FFI_ENV_ADDRESSOF           = "addressof"
	FFI_ENV_READ_MEMORY         = "read_memory"
	FFI_ENV_WRITE_MEMORY        = "write_memory"
	FFI_ENV_WRITE_MEMORY_OFFSET = "write_memory_with_offset"
	FFI_ENV_READ_MEMORY_OFFSET  = "read_memory_with_offset"
	FFI_ENV_CALLBACK            = "callback"
	FFI_ENV_BUFFER_TO_BYTES     = "buffer_to_bytes"
	FFI_ENV_GET_CREATE_PTR_TYPE = "_get_or_create_pointer_type"
	FFI_ENV_CREATE_PTR_TYPE     = "_create_pointer_type"
	FFI_ENV_CREATE_STRUCT_TYPE  = "create_struct_type"
	FFI_ENV_CREATE_UNION_TYPE   = "create_union_type"
	FFI_ENV_FREE_CALLBACK       = "free_callback"
	FFI_ENV_STRING_AT           = "string_at"
	FFI_ENV_GET_FUNC_ADDRESS    = "get_func_address"
	FFI_ENV_FREE_C_RESOURCE     = "free_c_resource"
	FFI_ENV_ERROR               = "error"

	// --- Builtin Names (Registered in Env) ---
	FFI_BUILTIN_LOAD_LIBRARY        = "_ffi.load_library"
	FFI_BUILTIN_DEFINE_FUNCTION     = "_ffi.define_function"
	FFI_BUILTIN_CALL_FUNCTION       = "_ffi.call_function"
	FFI_BUILTIN_MALLOC              = "_ffi.malloc"
	FFI_BUILTIN_FREE                = "_ffi.free"
	FFI_BUILTIN_MEMCPY              = "_ffi.memcpy"
	FFI_BUILTIN_ADDRESSOF           = "_ffi.addressof"
	FFI_BUILTIN_READ_MEMORY         = "_ffi.read_memory"
	FFI_BUILTIN_WRITE_MEMORY        = "_ffi.write_memory"
	FFI_BUILTIN_WRITE_MEMORY_OFFSET = "_ffi.write_memory_with_offset"
	FFI_BUILTIN_READ_MEMORY_OFFSET  = "_ffi.read_memory_with_offset"
	FFI_BUILTIN_CALLBACK            = "_ffi.callback"
	FFI_BUILTIN_BUFFER_TO_BYTES     = "_ffi.buffer_to_bytes"
	FFI_BUILTIN_GET_CREATE_PTR_TYPE = "_ffi._get_or_create_pointer_type"
	FFI_BUILTIN_CREATE_PTR_TYPE     = "_ffi._create_pointer_type"
	FFI_BUILTIN_CREATE_STRUCT_TYPE  = "_ffi.create_struct_type"
	FFI_BUILTIN_CREATE_UNION_TYPE   = "_ffi.create_union_type"
	FFI_BUILTIN_FREE_CALLBACK       = "_ffi.free_callback"
	FFI_BUILTIN_STRING_AT           = "_ffi.string_at"
	FFI_BUILTIN_GET_FUNC_ADDRESS    = "_ffi.get_func_address"
	FFI_BUILTIN_FREE_C_RESOURCE     = "_ffi.free_c_resource"

	// --- C Types Environment Keys & Strings ---
	FFI_TYPE_NAME_C_INT8      = "c_int8"
	FFI_TYPE_NAME_C_UINT8     = "c_uint8"
	FFI_TYPE_NAME_C_INT32     = "c_int32"
	FFI_TYPE_NAME_C_UINT32    = "c_uint32"
	FFI_TYPE_NAME_C_INT64     = "c_int64"
	FFI_TYPE_NAME_C_UINT64    = "c_uint64"
	FFI_TYPE_NAME_C_FLOAT     = "c_float"
	FFI_TYPE_NAME_C_DOUBLE    = "c_double"
	FFI_TYPE_NAME_C_CHAR      = "c_char"
	FFI_TYPE_NAME_C_UCHAR     = "c_uchar"
	FFI_TYPE_NAME_C_SHORT     = "c_short"
	FFI_TYPE_NAME_C_USHORT    = "c_ushort"
	FFI_TYPE_NAME_C_LONG      = "c_long"
	FFI_TYPE_NAME_C_ULONG     = "c_ulong"
	FFI_TYPE_NAME_C_LONGLONG  = "c_longlong"
	FFI_TYPE_NAME_C_ULONGLONG = "c_ulonglong"
	FFI_TYPE_NAME_C_BOOL      = "c_bool"
	FFI_TYPE_NAME_C_WCHAR_T   = "c_wchar_t"
	FFI_TYPE_NAME_C_CHAR_P    = "c_char_p"
	FFI_TYPE_NAME_C_WCHAR_P   = "c_wchar_p"
	FFI_TYPE_NAME_C_PID_T     = "c_pid_t"
	FFI_TYPE_NAME_C_TIME_T    = "c_time_t"
	FFI_TYPE_NAME_C_FILE_P    = "c_file_p"
	FFI_TYPE_NAME_C_DIR_P     = "c_dir_p"
	FFI_TYPE_NAME_C_HANDLE    = "c_handle"
	FFI_TYPE_C_VOID_P         = "c_void_p"
	FFI_TYPE_VOID             = "void"
	FFI_PTR_SUFFIX            = "*"

	// --- Module Info ---
	FFI_MODULE_NAME       = "_ffi_native"
	FFI_MODULE_PATH       = "<builtin_ffi>"
	FFI_ERROR_CLASS_NAME  = "FFIError"
	FFI_UNKNOWN_FUNC_NAME = "<haijulikani>"

	// --- Basic Errors & Messages ---
	FFI_ERR_PREFIX                      = "Kosa la FFI: %s"
	FFI_SIZE_TAKES_NO_ARGS              = "Size() haichukui hoja yoyote"
	FFI_EXPECTED_INT                    = "ilitegemewa nambari kamili, ilipatikana %s"
	FFI_EXPECTED_FLOAT                  = "ilitegemewa nambari ya desimali, ilipatikana %s"
	FFI_UNSUPPORTED_PRIMITIVE_MARSHAL   = "aina ya msingi isiyoungwa mkono kwa ubadilishaji kwenda C: %s"
	FFI_UNSUPPORTED_PRIMITIVE_UNMARSHAL = "aina ya msingi isiyoungwa mkono kwa ubadilishaji kutoka C: %s"
	FFI_POINTER_INSTANTIATION_ERR       = "Aina ya Pointer inaweza kuanzishwa na 0 au Tupu pekee"

	// --- Array/Pointer Errors ---
	FFI_ARRAY_LEN_MISMATCH       = "urefu wa orodha %d haulingani na ukubwa wa safu %d"
	FFI_MALLOC_FIXED_ARRAY_ERR   = "imeshindwa kutenga kumbukumbu (malloc) kwa safu isiyobadilika"
	FFI_MARSHAL_ARRAY_ELEM_ERR   = "imeshindwa kubadilisha kipengele cha safu kwenda C: %v"
	FFI_CONVERT_ARRAY_ERR        = "haiwezi kubadilisha aina ya Swalang %s kuwa safu ya C[%d]"
	FFI_CONVERT_BYTES_PTR_ERR    = "haiwezi kubadilisha kiotomatiki baiti za Swalang kuwa kielekezi cha aina %s"
	FFI_MALLOC_WCHAR_STR_ERR     = "imeshindwa kutenga kumbukumbu (malloc) kwa mfuatano wa wchar_t"
	FFI_WCHAR_TOC_NOT_IMPL       = "wchar_t* ToC haijatekelezwa kikamilifu kwa ukubwa %d"
	FFI_CONVERT_PTR_ERR          = "haiwezi kubadilisha aina ya Swalang %s kuwa kielekezi cha C"
	FFI_NULL_PTR_ARRAY_READ_ERR  = "haiwezi kusoma kutoka kwa kielekezi cha NULL kwa safu"
	FFI_UNMARSHAL_ARRAY_ELEM_ERR = "imeshindwa kubadilisha kipengele cha safu [%d] kutoka C: %v"
	FFI_WCHAR_FROMC_NOT_IMPL     = "wchar_t* FromC haijatekelezwa kikamilifu kwa ukubwa %d"
	FFI_UNSUPPORTED_WCHAR_SIZE   = "Ukubwa wa wchar_t usioungwa mkono: %d"
	FFI_WCHAR_INT_CONV_ERR       = "ukubwa wa wchar_t usioungwa mkono kwa ubadilishaji wa nambari kamili: %d"
	FFI_WCHAR_STR_CONV_ERR       = "ukubwa wa wchar_t usioungwa mkono kwa ubadilishaji wa maneno: %d"
	FFI_CONVERT_WCHAR_ERR        = "haiwezi kubadilisha aina ya Swalang %s kuwa wchar_t ya C"
	FFI_WCHAR_READ_ERR           = "ukubwa wa wchar_t usioungwa mkono kwa usomaji: %d"

	// --- C-Resource / Struct / Union Errors ---
	FFI_FREE_C_RES_ARG_ERR         = "free_c_resource() inachukua hoja 1"
	FFI_FREE_C_RES_TYPE_ERR        = "hoja lazima iwe Pointer yenye rasilimali ya C"
	FFI_MALLOC_STRUCT_ELEMS_ERR    = "FFI: imeshindwa kutenga kumbukumbu (malloc) kwa vipengele vya struct"
	FFI_MALLOC_FFI_TYPE_STRUCT_ERR = "FFI: imeshindwa kutenga kumbukumbu (malloc) kwa ffi_type struct"
	FFI_STRUCT_LAYOUT_WARN         = "Onyo la FFI: haikuweza kukokotoa mpangilio mapema kwa struct %s\n"
	FFI_CONVERT_STRUCT_ERR         = "haiwezi kubadilisha aina ya Swalang %s kuwa C struct %s"
	FFI_MARSHAL_STRUCT_FIELD_ERR   = "imeshindwa kubadilisha uwanja wa struct '%s' kwenda C: %v"
	FFI_UNMARSHAL_STRUCT_FIELD_ERR = "imeshindwa kubadilisha uwanja wa struct '%s' kutoka C: %v"
	FFI_UNION_UNINIT_ERR           = "CUnionType imetumika bila kuanzishwa ipasavyo kupitia create_union_type"
	FFI_MALLOC_UNION_ELEMS_ERR     = "FFI: imeshindwa kutenga kumbukumbu (malloc) kwa vipengele vya union"
	FFI_MALLOC_FFI_TYPE_UNION_ERR  = "FFI: imeshindwa kutenga kumbukumbu (malloc) kwa ffi_type union"
	FFI_UNION_LAYOUT_WARN          = "Onyo la FFI: haikuweza kukokotoa mpangilio mapema kwa union %s\n"
	FFI_CONVERT_UNION_ERR          = "haiwezi kubadilisha aina ya Swalang %s kuwa C union %s; ilitarajiwa Kamusi"
	FFI_UNION_TOC_DICT_ERR         = "union ToC inatarajia Kamusi yenye jozi moja kamili ya ufunguo-thamani kubainisha mwanachama hai"
	FFI_UNION_KEY_TYPE_ERR         = "ufunguo wa union lazima uwe maneno yanayowakilisha jina la mwanachama"
	FFI_UNION_MEMBER_NOT_FOUND_ERR = "union '%s' haina mwanachama mwenye jina '%s'"
	FFI_UNION_TOC_INTERNAL_ERR     = "kosa la ndani wakati wa union ToC"
	FFI_MALLOC_UNION_INST_ERR      = "imeshindwa kutenga kumbukumbu (malloc) kwa sampuli ya union"
	FFI_UNION_FREED_ACCESS_ERR     = "haiwezi kufikia wanachama wa sampuli ya union iliyoachiliwa"
	FFI_UNION_READ_MEMBER_ERR      = "imeshindwa kusoma mwanachama wa union '%s': %v"
	FFI_UNION_WRITE_MEMBER_ERR     = "imeshindwa kuandika kwa mwanachama wa union '%s': %v"

	// --- Library and Function Definition Errors ---
	FFI_MALLOC_ARG_TYPES_ERR      = "imeshindwa kutenga kumbukumbu (malloc) kwa safu ya aina za hoja"
	FFI_PREP_CIF_ERR              = "libffi ffi_prep_cif imeshindwa: %d"
	FFI_ARITY_MISMATCH_ERR        = "kutolingana kwa idadi ya hoja: %s inatarajia %d, zimepokelewa %d"
	FFI_MALLOC_ARG_PTRS_ERR       = "imeshindwa kutenga kumbukumbu (malloc) kwa safu ya vielekezi vya hoja"
	FFI_MALLOC_ARG_ERR            = "imeshindwa kutenga kumbukumbu (malloc) kwa hoja"
	FFI_CONVERT_ARG_ERR           = "imeshindwa kubadilisha hoja %d: %v"
	FFI_MALLOC_RET_ERR            = "imeshindwa kutenga kumbukumbu (malloc) kwa thamani ya kurudisha"
	FFI_CONVERT_RET_ERR           = "imeshindwa kubadilisha thamani ya kurudisha: %v"
	FFI_VARIADIC_ARITY_ERR        = "kazi yenye hoja zinazobadilika %s inatarajia angalau hoja %d zisizobadilika, zimepokelewa %d"
	FFI_VARIADIC_INFER_ERR        = "haiwezi kubaini aina ya FFI kwa hoja inayobadilika %d ya aina %s"
	FFI_MALLOC_VARIADIC_TYPES_ERR = "imeshindwa kutenga kumbukumbu (malloc) kwa aina za hoja zinazobadilika"
	FFI_PREP_CIF_VAR_ERR          = "ffi_prep_cif_var imeshindwa: %d"

	// --- Builtin Function Errors ---
	FFI_MALLOC_ARG_COUNT_ERR           = "malloc() inachukua hoja 1"
	FFI_SIZE_INT_ERR                   = "ukubwa lazima uwe nambari kamili"
	FFI_MALLOC_FAIL_ERR                = "malloc imeshindwa"
	FFI_FREE_ARG_COUNT_ERR             = "free() inachukua hoja 1"
	FFI_ARG_MUST_BE_PTR_ERR            = "hoja lazima iwe Pointer"
	FFI_MEMCPY_ARG_COUNT_ERR           = "memcpy() inachukua hoja 3"
	FFI_MEMCPY_ARG_TYPE_ERR            = "hoja lazima ziwe (Pointer, Pointer, Integer)"
	FFI_ADDRESSOF_ARG_COUNT_ERR        = "addressof() inachukua hoja 1"
	FFI_ADDRESSOF_UNSUPPORTED_ERR      = "addressof() haiungwi mkono kwa aina %s"
	FFI_READ_MEM_ARG_COUNT_ERR         = "read_memory() inachukua hoja 2"
	FFI_PTR_TYPE_ARGS_ERR              = "hoja lazima ziwe (Pointer, FFIType)"
	FFI_NULL_PTR_READ_ERR              = "haiwezi kusoma kutoka kwa kielekezi cha NULL"
	FFI_READ_FAIL_ERR                  = "usomaji umeshindwa: %v"
	FFI_WRITE_MEM_ARG_COUNT_ERR        = "write_memory() inachukua hoja 3"
	FFI_WRITE_MEM_ARG_TYPE_ERR         = "hoja lazima ziwe (Pointer, FFIType, thamani)"
	FFI_NULL_PTR_WRITE_ERR             = "haiwezi kuandika kwenye kielekezi cha NULL"
	FFI_WRITE_FAIL_ERR                 = "uandishi umeshindwa: %v"
	FFI_WRITE_MEM_OFFSET_ARG_COUNT_ERR = "write_memory_with_offset() inachukua hoja 4"
	FFI_WRITE_MEM_OFFSET_ARG_TYPE_ERR  = "hoja lazima ziwe (Pointer, Integer, FFIType, thamani)"
	FFI_WRITE_OFFSET_FAIL_ERR          = "uandishi wenye msogezo umeshindwa: %v"
	FFI_READ_MEM_OFFSET_ARG_COUNT_ERR  = "read_memory_with_offset() inachukua hoja 3"
	FFI_READ_MEM_OFFSET_ARG_TYPE_ERR   = "hoja lazima ziwe (Pointer, Integer, FFIType)"
	FFI_READ_OFFSET_FAIL_ERR           = "usomaji wenye msogezo umeshindwa: %v"
	FFI_BUF_TO_BYTES_ARG_COUNT_ERR     = "buffer_to_bytes() inachukua hoja 2"
	FFI_LEN_NEGATIVE_ERR               = "urefu hauwezi kuwa hasi"
	FFI_FREE_CB_ARG_COUNT_ERR          = "free_callback() inachukua hoja 1"
	FFI_ARG_MUST_BE_CB_ERR             = "hoja lazima iwe kitu cha callback"

	// --- Callback Errors ---
	FFI_CONVERT_TO_CB_ERR         = "haiwezi kubadilisha %T kuwa callback"
	FFI_CONVERT_C_PTR_TO_CB_ERR   = "haiwezi kubadilisha kielekezi cha C kuwa kitu cha callback"
	FFI_EXEC_CTX_NIL_CB_ERR       = "muktadha wa utekelezaji hauwezi kuwa nil kwa callback"
	FFI_MALLOC_ARG_TYPES_FAIL_ERR = "malloc imeshindwa kwa aina za hoja"
	FFI_PREP_CIF_FAIL_ERR         = "ffi_prep_cif imeshindwa"
	FFI_CLOSURE_ALLOC_FAIL_ERR    = "ffi_closure_alloc imeshindwa"
	FFI_MALLOC_USER_DATA_FAIL_ERR = "malloc kwa user_data imeshindwa"
	FFI_PREP_CLOSURE_LOC_FAIL_ERR = "ffi_prep_closure_loc imeshindwa"
	FFI_FATAL_PANIC_CB_ERR        = "\n--- FFI KOSA KUU: Mshituko (Panic) katika kazi ya callback ---\n%v\n"
	FFI_FATAL_MISSING_CTX_ERR     = "FFI KOSA KUU: Callback inakosa ExecutionContext yake"
	FFI_UNMARSHAL_CB_ARG_ERR      = "KOSA LA FFI: Imeshindwa kubadilisha hoja %d kutoka C: %v\n"
	FFI_UNHANDLED_EXC_CB_HEADER   = "\n--- Hitilafu isiyoshughulikiwa katika callback ya FFI ---"
	FFI_CB_TRACEBACK_FILE_FMT     = "  Faili \"<c_callback>\", katika %s\n"
	FFI_CB_EXC_FMT                = "%s: %s\n"
	FFI_CB_EXC_FOOTER             = "--- Mwisho wa hitilafu ya callback ya FFI ---"
	FFI_MARSHAL_RET_ERR           = "KOSA LA FFI: Imeshindwa kubadilisha thamani ya kurudisha kwenda C: %v\n"

	// --- High-Level FFI Parsing Errors ---
	FFI_LOAD_LIB_ARG_COUNT_ERR       = "load_library() inachukua hoja 1"
	FFI_ARG_MUST_BE_STR_ERR          = "hoja lazima iwe maneno"
	FFI_DEF_FUNC_ARG_COUNT_ERR       = "define_function() inachukua hoja 4 au 5"
	FFI_DEF_FUNC_ARG_TYPE_ERR        = "hoja lazima ziwe (Library, maneno, ...)"
	FFI_RET_TYPE_INVALID_ERR         = "return_type si aina halali ya FFI"
	FFI_ARG_TYPES_NOT_LIST_ERR       = "arg_types lazima iwe orodha"
	FFI_ARG_TYPE_INVALID_ERR         = "kipengele katika arg_types si aina halali ya FFI"
	FFI_IS_VAR_NOT_BOOL_ERR          = "hoja ya 5 (is_variadic) lazima iwe ukweli"
	FFI_CALL_FUNC_REQ_FUNC_ERR       = "call_function() inahitaji hoja ya kazi"
	FFI_ARG_MUST_BE_FFI_FUNC_ERR     = "hoja lazima iwe FFI Function"
	FFI_CALLBACK_ARG_COUNT_ERR       = "callback() inachukua hoja 3"
	FFI_CB_ARG1_NOT_CALLABLE_ERR     = "hoja ya 1 lazima iweze kuitwa"
	FFI_CB_RESTYPE_INVALID_ERR       = "restype si aina halali ya FFI"
	FFI_CB_ARGTYPES_NOT_LIST_ERR     = "argtypes lazima iwe orodha"
	FFI_CB_ARGTYPE_INVALID_ERR       = "kipengele katika argtypes si aina halali ya FFI"
	FFI_STR_AT_ARG_COUNT_ERR         = "string_at() inachukua hoja 1 hadi 3"
	FFI_ARG1_MUST_BE_PTR_ERR         = "hoja ya 1 lazima iwe Pointer"
	FFI_ARG2_MUST_BE_INT_ERR         = "hoja ya 2 (urefu) lazima iwe nambari kamili"
	FFI_ARG3_MUST_BE_INT_ERR         = "hoja ya 3 (msogezo) lazima iwe nambari kamili"
	FFI_GET_FUNC_ADDR_ARG_COUNT_ERR  = "get_func_address() inachukua hoja 2"
	FFI_GET_FUNC_ADDR_ARG_TYPE_ERR   = "hoja lazima ziwe (Library, maneno)"
	FFI_CREATE_STRUCT_ARG_COUNT_ERR  = "create_struct_type() inachukua hoja 2 (jina, orodha_ya_nyanja)"
	FFI_CALC_STRUCT_LAYOUT_ERR       = "imeshindwa kukokotoa mpangilio wa struct: %v"
	FFI_GET_CREATE_PTR_ARG_COUNT_ERR = "_get_or_create_pointer_type() inachukua hoja 1 (pointee_type)"
	FFI_ARG_VALID_FFI_TYPE_ERR       = "hoja lazima iwe aina halali ya FFI"
	FFI_CREATE_PTR_ARG_COUNT_ERR     = "_create_pointer_type() inachukua hoja 2 (pointee_type, array_size)"
	FFI_CREATE_PTR_ARG1_ERR          = "hoja ya 1 (pointee_type) lazima iwe aina ya FFI au NULL"
	FFI_CREATE_PTR_ARG2_ERR          = "hoja ya 2 (array_size) lazima iwe nambari kamili"
	FFI_ARRAY_SIZE_NEG_ERR           = "array_size lazima isiwe hasi"
	FFI_CREATE_UNION_ARG_ERR         = "create_union_type() inachukua hoja 2 (jina, orodha_ya_nyanja)"
	FFI_ARG1_NAME_STR_ERR            = "hoja ya 1 (jina) lazima iwe maneno"
	FFI_ARG2_FIELDS_LIST_ERR         = "hoja ya 2 (nyanja) lazima iwe orodha"
	FFI_FIELD_TUPLE_ERR              = "uwanja %d lazima uwe orodha au safu ya (jina, aina)"
	FFI_FIELD_LEN_ERR                = "uwanja %d lazima uwe na vipengele 2 kamili: (jina, aina)"
	FFI_FIELD_NAME_STR_ERR           = "jina la uwanja %d lazima liwe maneno"
	FFI_FIELD_TYPE_ERR               = "aina ya uwanja %d lazima iwe aina halali ya FFI"
	FFI_UNION_NO_FIELDS_ERR          = "haiwezi kuunda union isiyo na nyanja"
	FFI_UNSUPPORTED_C_CHAR_SIZE      = "Ukubwa wa C char usioungwa mkono: %d"
	FFI_UNSUPPORTED_C_SHORT_SIZE     = "Ukubwa wa C short usioungwa mkono: %d"
	FFI_UNSUPPORTED_C_LONG_SIZE      = "Ukubwa wa C long usioungwa mkono: %d"
	FFI_UNSUPPORTED_C_BOOL_SIZE      = "Ukubwa wa C _Bool usioungwa mkono: %d"
)
