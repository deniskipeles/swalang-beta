//go:build sw

package constants

const (
	// Object Types (from object/object.go)
	OBJECT_TYPE_SUPER    = "SUPER"
	OBJECT_TYPE_CLASS    = "CLASS"
	OBJECT_TYPE_INSTANCE = "INSTANCE"

	// Super object (from object/class_object.go)
	SUPER_OBJECT_UNINITIALIZED_ERROR          = "bora(): kitu cha bora cha Swalang hakijaanzishwa ipasavyo"
	SUPER_OBJECT_START_CLASS_NOT_IN_MRO_ERROR = "bora(): 'StartClass' (%s) haipo katika MRO ya 'TargetType' (%s)"

	// Class object (from object/class_object.go)
	CLASS_OBJECT_INSPECT_FORMAT = "<darasa '%s'>"
	CLASS_OBJECT_NAME_ATTR      = "jina"

	// Instance object (from object/class_object.go)
	INSTANCE_OBJECT_UNINITIALIZED_FORMAT = "<SampuliIsiyoanzishwa katika %p>"
	INSTANCE_OBJECT_INSPECT_FORMAT       = "<kitu cha %s katika %p>"
	INSTANCE_OBJECT_NO_CLASS_ERROR       = "Sampuli haina darasa (class) lililounganishwa"

	// MRO (from object/class_object.go)
	MRO_COMPUTE_NIL_CLASS_ERROR       = "haiwezi kukokotoa MRO kwa darasa lililo nil"
	MRO_COMPUTATION_FAILED_BASE_CLASS = "ukokotoaji wa MRO umeshindwa kwa darasa la msingi '%s' la '%s': %w"
	MRO_CONSISTENCY_ERROR             = "haiwezi kuunda mpangilio thabiti wa utatuzi wa mbinu (MRO) kwa darasa '%s'"
	OBJECT_CLASS_NAME                 = "kitu" // Name of the base object class

	// Environment (from object/environment.go)
	ENV_DELETE_NOT_FOUND = "jina '%s' halijapatikana katika wigo huu" // For error when deleting a non-existent item

	// Registry (from object/registry.go)
	REGISTRY_WARN_OVERWRITING_MODULE = "Onyo: Inafuta na kuandika upya usajili wa moduli asili kwa '%s'\n"
	REGISTRY_CRITICAL_NIL_MODULE     = "kosa kuu: moduli asili '%s' imepatikana lakini ni nil katika sajili"

	// Type objects (from object/type_objects.go)
	TYPE_CREATE_BUILTIN_ERROR = "kosa kuu: Darasa la msingi 'Exception' halijapatikana kwa hitilafu: %s" // For creating exception classes if ObjectClass not init
)

// WebSocket object (from object/websocket_object.go)
const (
	WEBSOCKET_OBJ_TYPE                    = "WebSocket"
	WEBSOCKET_INSPECT_UNKNOWN_ADDR        = "haijulikani"
	WEBSOCKET_INSPECT_STATUS_OPEN         = "wazi"
	WEBSOCKET_INSPECT_STATUS_CLOSED       = "imefungwa"
	WEBSOCKET_INSPECT_FORMAT              = "<Muunganisho wa WebSocket kwenda %s (%s) katika %p>"
	WEBSOCKET_RECEIVE_METHOD_NAME         = "pokea"
	WEBSOCKET_RECEIVE_ARG_COUNT_ERROR     = "receive() haichukui hoja yoyote (bila kujumuisha nafsi)"
	WEBSOCKET_ASYNC_RUNTIME_ERROR         = "Mazingira ya sambamba ya WebSocket hayapatikani kwa receive()"
	WEBSOCKET_CLOSED_ERROR_MESSAGE        = "WebSocket imefungwa"
	WEBSOCKET_CLOSED_BY_PEER_ERROR        = "WebSocket imefungwa na upande wa pili"
	WEBSOCKET_READ_ERROR_MESSAGE          = "Kosa la kusoma WebSocket: %w"
	WEBSOCKET_RECEIVED_CLOSE_FRAME_REASON = "Imepokea fremu ya kufunga kutoka upande wa pili"
	WEBSOCKET_UNEXPECTED_DATA_TYPE_ERROR  = "WebSocket imepokea aina ya ujumbe wa data isiyotarajiwa: %d"
	WEBSOCKET_SEND_METHOD_NAME            = "tuma"
	WEBSOCKET_SEND_ARG_COUNT_ERROR        = "send() inachukua hoja 1 (data), zimetolewa %d"
	WEBSOCKET_SEND_ON_CLOSED_ERROR        = "Haiwezi kutuma kwenye WebSocket iliyofungwa"
	WEBSOCKET_SEND_ARG_TYPE_ERROR         = "Hoja ya WebSocket send() lazima iwe Maneno au Baiti, si %s"
	WEBSOCKET_WRITE_ERROR_MESSAGE         = "%v" // For WebSocketWriteError
	WEBSOCKET_CLOSE_METHOD_NAME           = "funga"
	WEBSOCKET_CLOSE_ARG_COUNT_ERROR       = "close() inachukua zisizozidi hoja 2 (msimbo, sababu), zimetolewa %d"
	WEBSOCKET_CLOSE_CODE_TYPE_ERROR       = "Msimbo wa WebSocket close() lazima uwe nambari kamili"
	WEBSOCKET_CLOSE_REASON_TYPE_ERROR     = "Sababu ya WebSocket close() lazima iwe maneno"
	WEBSOCKET_WARNING_CLOSE_WRITE_ERROR   = "Onyo: Kosa la WebSocket kuandika ujumbe wa kufunga: %v\n"
	WEBSOCKET_WARNING_FINAL_CLOSE_ERROR   = "Onyo: Kosa la WebSocket wakati wa kufunga mwisho: %v\n"
	WEBSOCKET_METHOD_PREFIX               = "WebSocket." // Prefix for WebSocket method names

	WEBSOCKET_INSPECT_CLOSED          = "imefungwa"
	WEBSOCKET_INSPECT_OPEN            = "wazi"
	WEBSOCKET_READ_ERROR              = "Kosa la kusoma WebSocket: %w"
	WEBSOCKET_CLOSE_NORMAL_CLOSURE    = "WebSocket imefungwa na upande wa pili"
	WEBSOCKET_RECEIVED_CLOSE_FRAME    = "Imepokea fremu ya kufunga kutoka upande wa pili"
	WEBSOCKET_UNEXPECTED_MESSAGE_TYPE = "WebSocket imepokea aina ya ujumbe wa data isiyotarajiwa: %d"
	WEBSOCKET_SEND_TYPE_ERROR         = "Hoja ya WebSocket send() lazima iwe Maneno au Baiti, si %s"
	WEBSOCKET_WRITE_ERROR             = "Kosa la kuandika WebSocket: %v"
)

// Tuple object (from object/tuple_object.go)
const (
	TUPLE_INSPECT_FORMAT_SINGLE_ELEMENT = "(%s,)"
	TUPLE_INSPECT_FORMAT_MULTI_ELEMENT  = "(%s)"
	TUPLE_INSPECT_OPEN_PAREN            = "("
	TUPLE_INSPECT_SEPARATOR             = ", "
	TUPLE_INSPECT_TRAILING_COMMA        = ","
	TUPLE_INSPECT_CLOSE_PAREN           = ")"
	TUPLE_ITEM_INDEX_TYPE_ERROR         = "viashiria vya safu lazima viwe nambari kamili, si %s"
	TUPLE_ITEM_INDEX_OUT_OF_RANGE       = "kiashiria cha safu kiko nje ya mpaka"
	TUPLE_HASH_UNHASHABLE_ERROR         = "kosa la aina: aina isiyoweza kuhesabiwa (unhashable): '%s' katika safu"
	TUPLE_HASH_FAILED_ERROR             = "kosa la aina: imeshindwa kuhesabu heshi ya kipengele katika safu: %w"
	TUPLE_COUNT_METHOD_NAME             = "hesabu"
	TUPLE_COUNT_ARG_COUNT_ERROR         = "count() inachukua hoja moja kamili (%d zimetolewa)"
	TUPLE_COUNT_ON_TUPLE_ERROR          = "kielezi 'count' kinahitaji kitu cha 'safu' lakini kimepokea '%s'"
	TUPLE_INDEX_METHOD_NAME             = "nafasi"
	TUPLE_INDEX_ARG_COUNT_ERROR         = "index() inachukua hoja 1 hadi 3 lakini %d zimetolewa"
	TUPLE_INDEX_ON_TUPLE_ERROR          = "kielezi 'index' kinahitaji kitu cha 'safu' lakini kimepokea '%s'"
	TUPLE_INDEX_VALUE_NOT_IN_TUPLE      = "safu.index(x): x haipo katika safu"
	TUPLE_INDEX_SLICE_INDICES_ERROR     = "viashiria vya kipande lazima viwe nambari kamili au Tupu kwa hoja '%s', si %s"
	TUPLE_LEN_ON_TUPLE_ERROR            = "__urefu__ lazima iitwe kwenye kitu cha Safu"
	TUPLE_ADD_ARG_COUNT_ERROR           = "safu.__jumlisha__ inachukua hoja 1 (nyingine)"
	TUPLE_ADD_ON_TUPLE_ERROR            = "__jumlisha__ lazima iitwe kwenye kitu cha Safu"
	TUPLE_ADD_NOT_IMPLEMENTED_ERROR     = "NotImplemented" // When __radd__ or non-tuple is passed
	TUPLE_MUL_ARG_COUNT_ERROR           = "safu.__zidisha__ inachukua hoja 1 (idadi)"
	TUPLE_MUL_NOT_IMPLEMENTED_ERROR     = "NotImplemented" // When __rmul__ or non-int is passed
	TUPLE_MUL_OVERFLOW_ERROR            = "haiwezi kuingiza 'nambakamili' katika nambari kamili ya ukubwa wa kiashiria"
	TUPLE_CONTAINS_ARG_COUNT_ERROR      = "__ina__() inachukua hoja 1 (kipengele)"
	TUPLE_CONTAINS_ON_TUPLE_ERROR       = "__ina__ lazima iitwe kwenye kitu cha Safu"
	TUPLE_METHOD_PREFIX                 = "safu." // Prefix for tuple method names
	TUPLE_INDEX_START_PARAM             = "start"
	TUPLE_INDEX_END_PARAM               = "end"
)

// String object (from object/string_object.go)
const (
	STRING_INSPECT_FORMAT                       = "%q"
	STRING_ITEM_INDEX_TYPE_ERROR                = "viashiria vya maneno lazima viwe nambari kamili, si %s"
	STRING_ITEM_INDEX_OUT_OF_RANGE              = "kiashiria cha maneno kiko nje ya mpaka"
	STRING_METHOD_PREFIX                        = "Maneno."
	STRING_UPPER_METHOD_NAME                    = "juu"
	STRING_UPPER_ARG_COUNT_ERROR                = "upper() haichukui hoja yoyote"
	STRING_LOWER_METHOD_NAME                    = "chini"
	STRING_LOWER_ARG_COUNT_ERROR                = "lower() haichukui hoja yoyote"
	STRING_STARTSWITH_METHOD_NAME               = "anza_na"
	STRING_STARTSWITH_ARG_COUNT_ERROR           = "startswith() inachukua hoja 1 hadi 3 lakini %d zimetolewa"
	STRING_STARTSWITH_PREFIX_TYPE_ERROR         = "hoja ya kwanza ya startswith lazima iwe maneno au safu ya maneno (haijatekelezwa), si %s"
	STRING_SLICE_INDICES_TYPE_ERROR             = "viashiria vya kipande lazima viwe nambari kamili au Tupu, si %s"
	STRING_SPLIT_METHOD_NAME                    = "gawa"

	STRING_COUNT_METHOD_NAME                    = "hesabu"
	STRING_COUNT_ARG_COUNT_ERROR                = "hesabu() inachukua hoja moja kamili (%d zimetolewa)"
	STRING_SPLIT_ARG_COUNT_ERROR                = "split() inachukua zisizozidi hoja 2 (%d zimetolewa)"
	STRING_SPLIT_SEP_TYPE_ERROR                 = "kitenganishi cha split() lazima kiwe maneno au Tupu, si %s"
	STRING_SPLIT_MAXSPLIT_TYPE_ERROR            = "maxsplit ya split() lazima iwe nambakamili au Tupu, si %s"
	STRING_JOIN_METHOD_NAME                     = "unganisha"
	STRING_JOIN_ARG_COUNT_ERROR                 = "join() inachukua hoja moja kamili (%d zimetolewa)"
	STRING_JOIN_ON_STRING_ERROR                 = "join() lazima iitwe kwenye kitu cha Maneno (kitenganishi)"
	STRING_JOIN_ITERABLE_TYPE_ERROR             = "hoja ya join() lazima iwe kirudiwa cha maneno (Orodha/Safu zinaungwa mkono kwa sasa), si %s"
	STRING_SEQUENCE_ITEM_STR_ERROR              = "kipengele cha mfuatano %d: kilitarajiwa sampuli ya maneno, %s imepatikana"
	STRING_STRIP_METHOD_NAME                    = "ondoa"
	STRING_LSTRIP_METHOD_NAME                   = "ondoa_kushoto"
	STRING_RSTRIP_METHOD_NAME                   = "ondoa_kulia"
	STRING_STRIP_ON_STRING_ERROR                = "%s() lazima iitwe kwenye kitu cha Maneno"
	STRING_STRIP_ARG_COUNT_ERROR                = "%s() inachukua isiyozidi hoja 1 (%d zimetolewa)"
	STRING_STRIP_CHARS_TYPE_ERROR               = "%s() hoja lazima iwe maneno au Tupu, si %s"
	STRING_STRIP_UNKNOWN_TYPE_ERROR             = "aina ya strip isiyojulikana %s"
	STRING_ENDSWITH_METHOD_NAME                 = "isha_na"
	STRING_ENDSWITH_ARG_COUNT_ERROR             = "endswith() inachukua hoja 1 hadi 3 lakini %d zimetolewa"
	STRING_ENDSWITH_SUFFIX_TYPE_ERROR           = "hoja ya kwanza ya endswith lazima iwe maneno au safu ya maneno (haijatekelezwa), si %s"
	STRING_REPLACE_METHOD_NAME                  = "badilisha"
	STRING_REPLACE_ARG_COUNT_ERROR              = "replace() inachukua hoja 2 au 3 lakini %d zimetolewa"
	STRING_REPLACE_OLD_TYPE_ERROR               = "hoja ya 1 (zamani) ya replace() lazima iwe maneno, si %s"
	STRING_REPLACE_NEW_TYPE_ERROR               = "hoja ya 2 (mpya) ya replace() lazima iwe maneno, si %s"
	STRING_REPLACE_COUNT_TYPE_ERROR             = "hoja ya 3 (idadi) ya replace() lazima iwe nambakamili au Tupu, si %s"
	STRING_FIND_METHOD_NAME                     = "tafuta"
	STRING_FIND_ARG_COUNT_ERROR                 = "find() inachukua hoja 1 hadi 3 lakini %d zimetolewa"
	STRING_FIND_SUB_TYPE_ERROR                  = "hoja ya 1 (sehemu) ya find() lazima iwe maneno, si %s"
	STRING_ENCODE_METHOD_NAME                   = "simba"
	STRING_ENCODE_ARG_COUNT_ERROR               = "encode() inachukua hoja 1 lakini %d zimetolewa"
	STRING_ENCODE_ON_STRING_ERROR               = "encode() lazima iitwe kwenye kitu cha Maneno"
	STRING_DECODE_METHOD_NAME                   = "simbua"
	STRING_DECODE_ARG_COUNT_ERROR               = "decode() inachukua hoja 1 lakini %d zimetolewa"
	STRING_DECODE_ON_STRING_ERROR               = "decode() lazima iitwe kwenye kitu cha Maneno"
	STRING_LEN_ON_STRING_ERROR                  = "__urefu__() lazima iitwe kwenye kitu cha Maneno"
	STRING_CONTAINS_ON_STRING_ERROR             = "__ina__() lazima iitwe kwenye kitu cha Maneno"
	STRING_FORMAT_METHOD_NAME                   = "umbiza"
	STRING_FORMAT_ARG_COUNT_ERROR               = "format() imeitwa bila hoja ya nafsi"
	STRING_FORMAT_ON_STRING_ERROR               = "format() lazima iitwe kwenye kitu cha Maneno"
	STRING_FORMAT_SINGLE_BRACE_ERROR            = "'{' moja imepatikana katika mfuatano wa umbizo"
	STRING_FORMAT_INDEX_OUT_OF_RANGE            = "Kiashiria cha mbadala %d kiko nje ya mpaka kwa safu ya hoja za nafasi"
	STRING_FORMAT_UNSUPPORTED_PLACEHOLDER_ERROR = "kishika nafasi cha umbizo kisichoungwa mkono: {%s} (ni {} na {kiashiria} pekee vinavyoungwa mkono)"
	STRING_FORMAT_SINGLE_CLOSING_BRACE_ERROR    = "'}' moja imepatikana katika mfuatano wa umbizo"
	STRING_FORMAT_NIL_ARG_ERROR                 = "<kosa_la_hoja_nil>"
	STRING_FORMAT_NONE_KEYWORD                  = "Tupu"
	STRING_SPLIT_ON_STRING_ERROR                = "split() lazima iitwe kwenye kitu cha Maneno"
	STRING_STARTSWITH_ON_STRING_ERROR           = "startswith() lazima iitwe kwenye kitu cha Maneno"
	STRING_ENDSWITH_ON_STRING_ERROR             = "endswith() lazima iitwe kwenye kitu cha Maneno"
	STRING_REPLACE_ON_STRING_ERROR              = "replace() lazima iitwe kwenye kitu cha Maneno"
	STRING_FIND_ON_STRING_ERROR                 = "find() lazima iitwe kwenye kitu cha Maneno"
	STRING_CONTAINS_REQUIRES_STRING             = "'katika <maneno>' inahitaji maneno kama kisababishi cha kushoto, si %s"

	STRING_STARTSWITH_SLICE_INDEX_ERROR    = "viashiria vya kipande lazima viwe nambari kamili au Tupu, si %s"
	STRING_ENDSWITH_SLICE_INDEX_ERROR      = "viashiria vya kipande lazima viwe nambari kamili au Tupu, si %s"
	STRING_FIND_SLICE_INDEX_ERROR          = "viashiria vya kipande lazima viwe nambari kamili au Tupu, si %s"
	STRING_FORMAT_UNSUPPORTED_PLACEHOLDER  = "kishika nafasi cha umbizo kisichoungwa mkono: {%s} (ni {} na {kiashiria} pekee vinavyoungwa mkono)"
	STRING_FORMAT_SINGLE_BRACE_NOT_ALLOWED = "'}' moja imepatikana katika mfuatano wa umbizo"
	STRING_MUL_OPERAND_TYPE_ERROR          = "aina za visababishi zisizoungwa mkono kwa *: '%s' na '%s'"
)

// Static/Class Method (from object/static_or_class_method_object.go)
const (
	STATIC_METHOD_OBJ_TYPE       = "STATIC_METHOD"
	CLASS_METHOD_OBJ_TYPE        = "CLASS_METHOD"
	STATIC_METHOD_ANON_NAME      = "<mbinu_tuli_isiyo_na_jina>"
	CLASS_METHOD_ANON_NAME       = "<mbinu_aina_isiyo_na_jina>"
	STATIC_METHOD_INSPECT_FORMAT = "<kitu cha mbinu_tuli kinachofunga %s katika %p>"
	CLASS_METHOD_INSPECT_FORMAT  = "<kitu cha mbinu_aina kinachofunga %s katika %p>"
)

// SQLite (from object/sqlite_object.go)
const (
	SQLITE_CONNECTION_OBJ_TYPE            = "SQLITE_CONNECTION"
	SQLITE_CURSOR_OBJ_TYPE                = "SQLITE_CURSOR"
	SQLITE_CONN_INSPECT_FORMAT            = "<kitu cha sqlite.Connection katika %p (njia: %s, hali: %s)>"
	SQLITE_CONN_STATUS_OPEN               = "wazi"
	SQLITE_CONN_STATUS_CLOSED             = "imefungwa"
	SQLITE_CURSOR_INSPECT_FORMAT          = "<kitu cha sqlite.Cursor katika %p (hali: %s)>"
	SQLITE_CURSOR_STATUS_ACTIVE           = "hai"
	SQLITE_CURSOR_STATUS_CLOSED           = "imefungwa"
	SQLITE_CLOSED_CONN_ERROR              = "Haiwezi kuunda kishale (cursor) kutoka kwa muunganisho uliofungwa"
	SQLITE_COMMIT_METHOD_NAME             = "idhinisha"
	SQLITE_CLOSED_CURSOR_ERROR            = "Haiwezi kutekeleza kwenye kishale (cursor) kilichofungwa"
	SQLITE_EXECUTE_ARG_COUNT_ERROR        = "execute() inachukua hoja 1 au 2 (sql, vigezo=Tupu)"
	SQLITE_EXECUTE_SQL_TYPE_ERROR         = "hoja ya sql ya execute() lazima iwe maneno"
	SQLITE_EXECUTE_PARAMS_TYPE_ERROR      = "vigezo vya execute() lazima viwe safu (tuple)"
	SQLITE_EXECUTE_UNSUPPORTED_PARAM_TYPE = "Aina ya kigezo isiyoungwa mkono kwa swali la SQL: %s"
	SQLITE_SELECT_KEYWORD_LOWER           = "select"
	SQLITE_SELECT_KEYWORD_UPPER           = "SELECT"
	SQLITE_EXECUTE_QUERY_ERROR            = "Imeshindwa kutekeleza swali: %v"
	SQLITE_EXECUTE_STATEMENT_ERROR        = "Imeshindwa kutekeleza kauli: %v"
	SQLITE_FETCHONE_NO_QUERY_ERROR        = "Haiwezi kuita fetchone() bila kutekeleza swali la SELECT kwanza"
	SQLITE_FETCHONE_ROW_ITER_ERROR        = "Kosa wakati wa kurudia safu mlalo: %v"
	SQLITE_FETCHONE_SCAN_ROW_ERROR        = "Imeshindwa kuchanganua safu mlalo: %v"
	SQLITE_FETCHALL_NO_QUERY_ERROR        = "Haiwezi kuita fetchall() bila kutekeleza swali la SELECT kwanza"
	SQLITE_FETCHALL_ROW_ITER_ERROR        = "Kosa wakati wa kurudia safu mlalo: %v"
	SQLITE_FETCHALL_SCAN_ROW_ERROR        = "Imeshindwa kuchanganua safu mlalo: %v"
	SQLITE_CLOSE_CONN_ERROR               = "Kosa kufunga muunganisho wa hifadhidata: %v"
	SQLITE_UNSUPPORTED_DB_TYPE            = "aina ya hifadhidata isiyoungwa mkono: %T"
	SQLITE_CURSOR_METHOD_NAME             = "kashifa"
	SQLITE_CLOSE_METHOD_NAME              = "funga"
	SQLITE_EXECUTE_METHOD_NAME            = "tekeleza"
	SQLITE_FETCHONE_METHOD_NAME           = "pata_moja"
	SQLITE_FETCHALL_METHOD_NAME           = "pata_zote"
	SQLITE_LASTROWID_ATTR_NAME            = "lastrowid"
	SQLITE_ROWCOUNT_ATTR_NAME             = "rowcount"
	SQLITE_TIME_FORMAT                    = "2006-01-02T15:04:05Z07:00" // RFC3339 for time.Time
)

// Set object (from object/set_object.go)
const (
	SET_EMPTY_INSPECT_FORMAT             = "seti()"
	SET_INSPECT_OPEN_BRACE               = "{"
	SET_INSPECT_SEPARATOR                = ", "
	SET_INSPECT_CLOSE_BRACE              = "}"
	SET_ADD_METHOD_NAME                  = "jumlisha"
	SET_ADD_ARG_COUNT_ERROR              = "add() inachukua hoja moja kamili (%d zimetolewa)"
	SET_ADD_ON_SET_ERROR                 = "kielezi 'add' kinahitaji kitu cha 'seti' lakini kimepokea '%s'"
	SET_UNHASHABLE_TYPE_ERROR_FORMAT     = "aina isiyoweza kuhesabiwa (unhashable): '%s'" // General unhashable message for sets
	SET_FAILED_TO_HASH_ERROR_FORMAT      = "imeshindwa kuhesabu heshi ya kipengele kwa seti: %v"
	SET_REMOVE_METHOD_NAME               = "ondoa"
	SET_REMOVE_ARG_COUNT_ERROR           = "remove() inachukua hoja moja kamili (%d zimetolewa)"
	SET_REMOVE_ON_SET_ERROR              = "kielezi 'remove' kinahitaji kitu cha 'seti'"
	SET_REMOVE_KEY_ERROR_FORMAT          = "%s" // For KeyError message with Inspect()
	SET_DISCARD_METHOD_NAME              = "tupa"
	SET_DISCARD_ARG_COUNT_ERROR          = "discard() inachukua hoja moja kamili (%d zimetolewa)"
	SET_DISCARD_ON_SET_ERROR             = "kielezi 'discard' kinahitaji kitu cha 'seti'"
	SET_POP_METHOD_NAME                  = "toa"
	SET_POP_ARG_COUNT_ERROR              = "pop() haichukui hoja yoyote (%d zimetolewa)"
	SET_POP_ON_SET_ERROR                 = "kielezi 'pop' kinahitaji kitu cha 'seti'"
	SET_POP_EMPTY_SET_ERROR              = "'pop kutoka seti tupu'"
	SET_CLEAR_METHOD_NAME                = "safisha"
	SET_CLEAR_ARG_COUNT_ERROR            = "clear() haichukui hoja yoyote (%d zimetolewa)"
	SET_CLEAR_ON_SET_ERROR               = "kielezi 'clear' kinahitaji kitu cha 'seti'"
	SET_LEN_ON_SET_ERROR                 = "__urefu__() lazima iitwe kwenye kitu cha Seti"
	SET_CONTAINS_ON_SET_ERROR            = "__ina__() lazima iitwe kwenye kitu cha Seti"
	SET_BINARY_OP_ARG_COUNT_ERROR        = "%s() inachukua hoja 1 (%d zimetolewa)"
	SET_BINARY_OP_ON_SET_ERROR           = "kielezi '%s' kinahitaji kitu cha 'seti'"
	SET_UNION_METHOD_NAME                = "muungano"
	SET_INTERSECTION_METHOD_NAME         = "makutano"
	SET_DIFFERENCE_METHOD_NAME           = "tofauti"
	SET_SYMMETRIC_DIFFERENCE_METHOD_NAME = "tofauti_sawa"
	SET_ISSUBSET_METHOD_NAME             = "ni_sehemu"
	SET_ISSUBSET_ON_SET_ERROR            = "kielezi 'issubset' kinahitaji kitu cha 'seti'"
	SET_ISSUPERSET_METHOD_NAME           = "ni_jumla"
	SET_ISSUPERSET_ON_SET_ERROR          = "kielezi 'issuperset' kinahitaji kitu cha 'seti'"
	SET_LT_METHOD_NAME                   = "__chini_ya__"
	SET_GT_METHOD_NAME                   = "__juu_ya__"
	SET_EQ_METHOD_NAME                   = "__sawa__"
	SET_NE_METHOD_NAME                   = "__sio_sawa__"
	SET_EQ_ARG_COUNT_ERROR               = "__sawa__ inachukua hoja 1"
	SET_NE_ARG_COUNT_ERROR               = "__sio_sawa__ inachukua hoja 1"
	SET_LT_ARG_COUNT_ERROR               = "__chini_ya__ inachukua hoja 1"
	SET_GT_ARG_COUNT_ERROR               = "__juu_ya__ inachukua hoja 1"
	SET_METHOD_PREFIX                    = "seti." // Prefix for set method names

	SET_REMOVE_KEY_ERROR               = "%s" // For KeyError message with Inspect()
	SET_UNION_FUNC_NAME                = "union"
	SET_INTERSECTION_FUNC_NAME         = "intersection"
	SET_DIFFERENCE_FUNC_NAME           = "difference"
	SET_SYMMETRIC_DIFFERENCE_FUNC_NAME = "symmetric_difference"
	SET_ISSUBSET_FUNC_NAME             = "issubset"
	SET_ISSUPERSET_FUNC_NAME           = "issuperset"
)

// List object (from object/list_object.go)
const (
	LIST_INSPECT_FORMAT           = "[%s]"
	LIST_INDEX_TYPE_ERROR         = "viashiria vya orodha lazima viwe nambari kamili, si %s"
	LIST_INDEX_OUT_OF_RANGE       = "kiashiria cha orodha kiko nje ya mpaka"
	LIST_ADD_ARG_COUNT_ERROR      = "orodha.__jumlisha__ inachukua hoja 1 (nyingine)"
	LIST_CONTAINS_ARG_COUNT_ERROR = "__ina__() inachukua hoja 1 (kipengele)"
	LIST_SEQUENCE_ITEM_STR_ERROR  = "kipengele cha mfuatano %d: kilitarajiwa sampuli ya maneno, %s imepatikana"

	LIST_INSPECT_OPEN_BRACKET          = "["
	LIST_INSPECT_SEPARATOR             = ", "
	LIST_INSPECT_CLOSE_BRACKET         = "]"
	LIST_ITEM_INDEX_TYPE_ERROR         = "viashiria vya orodha lazima viwe nambari kamili, si %s"
	LIST_ITEM_INDEX_OUT_OF_RANGE       = "kiashiria cha orodha kiko nje ya mpaka"
	LIST_ASSIGNMENT_INDEX_OUT_OF_RANGE = "kiashiria cha ugawaji wa orodha kiko nje ya mpaka"
	LIST_APPEND_METHOD_NAME            = "ongeza"
	LIST_APPEND_ARG_COUNT_ERROR        = "append() inachukua hoja moja kamili (%d zimetolewa)"
	LIST_APPEND_ON_LIST_ERROR          = "append() lazima iitwe kwenye kitu cha Orodha"
	LIST_EXTEND_METHOD_NAME            = "ongeza_zote"
	LIST_EXTEND_ARG_COUNT_ERROR        = "extend() inachukua hoja moja kamili (%d zimetolewa)"
	LIST_EXTEND_ON_LIST_ERROR          = "extend() lazima iitwe kwenye kitu cha Orodha"
	LIST_INSERT_METHOD_NAME            = "ingiza"
	LIST_INSERT_ARG_COUNT_ERROR        = "insert() inachukua hoja 2 kamili (%d zimetolewa)"
	LIST_INSERT_ON_LIST_ERROR          = "insert() lazima iitwe kwenye kitu cha Orodha"
	LIST_INSERT_INDEX_TYPE_ERROR       = "kiashiria cha insert() lazima kiwe nambari kamili, si %s"
	LIST_POP_METHOD_NAME               = "toa"
	LIST_POP_ARG_COUNT_ERROR           = "pop() inachukua isiyozidi hoja 1 (%d zimetolewa)"
	LIST_POP_EMPTY_LIST_ERROR          = "pop kutoka orodha tupu"
	LIST_POP_INDEX_OUT_OF_RANGE        = "kiashiria cha pop kiko nje ya mpaka"
	LIST_POP_INDEX_TYPE_ERROR          = "kiashiria cha pop() lazima kiwe nambari kamili au Tupu, si %s"
	LIST_REMOVE_METHOD_NAME            = "ondoa"
	LIST_REMOVE_ARG_COUNT_ERROR        = "remove() inachukua hoja moja kamili (%d zimetolewa)"
	LIST_REMOVE_ON_LIST_ERROR          = "remove() lazima iitwe kwenye kitu cha Orodha"
	LIST_REMOVE_VALUE_NOT_IN_LIST      = "orodha.remove(x): x haipo katika orodha"
	LIST_INDEX_METHOD_NAME             = "nafasi"
	LIST_INDEX_ARG_COUNT_ERROR         = "index() inachukua hoja 1 hadi 3 (%d zimetolewa)"
	LIST_INDEX_ON_LIST_ERROR           = "index() lazima iitwe kwenye kitu cha Orodha"
	LIST_INDEX_SLICE_INDICES_ERROR     = "viashiria vya kipande lazima viwe nambari kamili au Tupu kwa hoja ya mwanzo" // This is specifically for list.index's start/end args
	LIST_INDEX_VALUE_NOT_IN_LIST       = "%s haipo katika orodha"
	LIST_COUNT_METHOD_NAME             = "hesabu"
	LIST_COUNT_ARG_COUNT_ERROR         = "count() inachukua hoja moja kamili (%d zimetolewa)"
	LIST_COUNT_ON_LIST_ERROR           = "count() lazima iitwe kwenye kitu cha Orodha"
	LIST_LEN_ON_LIST_ERROR             = "__urefu__() lazima iitwe kwenye kitu cha Orodha"
	LIST_ADD_ON_LIST_ERROR             = "__jumlisha__ lazima iitwe kwenye kitu cha Orodha"
	LIST_ADD_CONCAT_ERROR              = "inaweza kuunganisha orodha pekee (si \"%s\") na orodha"
	LIST_CONTAINS_ON_LIST_ERROR        = "__ina__() lazima iitwe kwenye kitu cha Orodha"
	LIST_METHOD_PREFIX                 = "Orodha." // Prefix for list method names
	LIST_POP_ON_LIST_ERROR             = "pop() lazima iitwe kwenye kitu cha Orodha"
	MemoryError                        = "KosaLaKumbukumbu"
	LIST_MUL_SIZE_LIMIT_ERROR          = "matokeo ya kuzidisha orodha ni makubwa mno"
	LIST_MUL_OPERAND_TYPE_ERROR        = "aina za visababishi zisizoungwa mkono kwa *: '%s' na '%s'"
)

// Object (from object/object.go)
const (
	OBJECT_TYPE_INTEGER            = "INTEGER"
	OBJECT_TYPE_FLOAT              = "FLOAT"
	OBJECT_TYPE_BOOLEAN            = "BOOLEAN"
	OBJECT_TYPE_STRING             = "STRING"
	OBJECT_TYPE_LIST               = "LIST"
	OBJECT_TYPE_DICT               = "DICT"
	OBJECT_TYPE_NULL               = "NULL"
	OBJECT_TYPE_RETURN_VALUE       = "RETURN_VALUE"
	OBJECT_TYPE_ERROR              = "ERROR"
	OBJECT_TYPE_FUNCTION           = "FUNCTION"
	OBJECT_TYPE_ASYNC_RESULT       = "ASYNC_RESULT"
	OBJECT_TYPE_BUILTIN            = "BUILTIN"
	OBJECT_TYPE_BREAK              = "BREAK"
	OBJECT_TYPE_CONTINUE           = "CONTINUE"
	OBJECT_TYPE_RANGE              = "RANGE"
	OBJECT_TYPE_BOUND_METHOD       = "BOUND_METHOD"
	OBJECT_TYPE_MODULE             = "MODULE"
	OBJECT_TYPE_TUPLE              = "TUPLE"
	OBJECT_TYPE_SET                = "SET"
	OBJECT_TYPE_BYTES              = "BYTES"
	OBJECT_TYPE_FILE               = "FILE"
	OBJECT_TYPE_ITERATOR           = "ITERATOR"
	OBJECT_TYPE_STOP_ITERATION_ERR = "STOP_ITERATION"
	OBJECT_TYPE_HTTP_RESPONSE      = "HTTP_RESPONSE"
	OBJECT_TYPE_HTTP_REQUEST       = "HTTP_REQUEST"

	OBJECT_BOUND_GO_METHOD_INSPECT_FORMAT           = "<mbinu asili iliyofungwa %s>"
	OBJECT_HASHABLE_UNHASHABLE_ERROR                = "aina isiyoweza kuhesabiwa (unhashable): %s"
	OBJECT_INTEGER_INSPECT_FORMAT                   = "%d"
	OBJECT_FLOAT_INSPECT_FORMAT                     = "%g"
	OBJECT_BOOLEAN_INSPECT_FORMAT                   = "%t"
	OBJECT_BYTES_INSPECT_PREFIX                     = "b'"
	OBJECT_BYTES_INSPECT_SUFFIX                     = "'"
	OBJECT_BYTES_INSPECT_HEX_FORMAT                 = "\\x%02x"
	OBJECT_BYTES_INSPECT_SINGLE_QUOTE               = "\\'"
	OBJECT_BYTES_INSPECT_BACKSLASH                  = "\\\\"
	OBJECT_BYTES_INSPECT_TAB                        = "\\t"
	OBJECT_BYTES_INSPECT_NEWLINE                    = "\\n"
	OBJECT_BYTES_INSPECT_CARRIAGE_RETURN            = "\\r"
	OBJECT_BYTES_INDEX_TYPE_ERROR                   = "viashiria vya baiti lazima viwe nambari kamili, si %s"
	OBJECT_BYTES_INDEX_OUT_OF_RANGE                 = "kiashiria cha baiti kiko nje ya mpaka"
	OBJECT_NULL_INSPECT                             = "Tupu"
	OBJECT_STOP_ITERATION_INSPECT_FORMAT            = "%s: %s"
	OBJECT_STOP_ITERATION_DEFAULT_MESSAGE           = "StopIteration"
	OBJECT_GENERIC_ITERATOR_INSPECT_FORMAT          = "<kitu cha kirudiaji_%s katika %p>"
	OBJECT_ERROR_INSPECT_FORMAT                     = "%s: %s"
	OBJECT_BREAK_INSPECT                            = "vunja"
	OBJECT_CONTINUE_INSPECT                         = "endelea"
	OBJECT_RANGE_INSPECT_TWO_ARGS                   = "pengo(%d, %d)"
	OBJECT_RANGE_INSPECT_THREE_ARGS                 = "pengo(%d, %d, %d)"
	OBJECT_BOUND_METHOD_INSPECT_UNKNOWN_OWNER       = "<mmiliki asiyejulikana>"
	OBJECT_BOUND_METHOD_INSPECT_CLASS_FORMAT        = "darasa %s"
	OBJECT_BOUND_METHOD_INSPECT_METHOD_NAME_DEFAULT = "<mbinu>"
	OBJECT_BOUND_METHOD_INSPECT_FORMAT              = "<mbinu iliyofungwa %s.%s ya %s>"
	OBJECT_MODULE_INSPECT_FORMAT                    = "<moduli '%s' kutoka '%s'>"
	OBJECT_NOT_IMPLEMENTED_INSPECT                  = "NotImplemented"
	OBJECT_NOT_IMPLEMENTED_TYPE                     = "NOT_IMPLEMENTED_TYPE"
	OBJECT_BOUND_METHOD_INSPECT_CLASS_PLACEHOLDER   = "<DarasaMmiliki>"

	OBJECT_ASYNC_RESULT_PENDING        = "inasubiri"
	OBJECT_ASYNC_RESULT_FAILED_FORMAT  = "imeshindwa: %v"
	OBJECT_ASYNC_RESULT_COMPLETED      = "imekamilika"
	OBJECT_ASYNC_RESULT_INSPECT_FORMAT = "<AsyncResult %s>"
)

// Iterator object (from object/iterators.go)
const (
	ITERATOR_ITER_METHOD_RETURN_ERROR   = "__rudia__ ilirudisha kitu kisicho kirudiaji cha aina '%s'"
	ITERATOR_SOURCE_LIST                = "orodha"
	ITERATOR_SOURCE_TUPLE               = "safu"
	ITERATOR_SOURCE_STRING              = "maneno"
	ITERATOR_SOURCE_RANGE               = "pengo"
	ITERATOR_SOURCE_DICT_KEYS           = "funguo_za_kamusi"
	ITERATOR_SOURCE_BYTES               = "baiti"
	ITERATOR_SOURCE_SET                 = "seti"
	ITERATOR_GET_OBJECT_ITER_ERROR      = "kitu cha '%s' hakiwezi kurudiwa"
	ITERATOR_DICT_KEY_DISAPPEARED_ERROR = "ufunguo umetoweka wakati wa kurudia kamusi"
	ITERATOR_SET_OP_ITERABLE_TYPE_ERROR = "kitu cha '%s' hakiwezi kurudiwa kwa operesheni ya seti '%s'"
	ITERATOR_SET_OP_UNHASHABLE_TYPE     = "aina isiyoweza kuhesabiwa (unhashable) '%s' katika kirudiwa kwa operesheni ya seti '%s'"
	ITERATOR_SET_OP_FAILED_TO_HASH      = "imeshindwa kuhesabu heshi ya kipengele kutoka kirudiwa kwa operesheni ya seti '%s': %v"
	ITERATOR_UNPACK_ERROR_FORMAT        = "kosa wakati wa kufungua: %s"
)

// HTTP Server object (from object/http_server_object.go)
const (
	SERVER_RESPONSE_OBJ_TYPE       = "ServerResponse"
	SERVER_RESPONSE_DEFAULT_STATUS = "200"
	SERVER_RESPONSE_INSPECT_FORMAT = "<ServerResponse [%s]>"
)

// HTTP object (from object/http_object.go)
const (
	HTTP_RESPONSE_INSPECT_FORMAT                     = "<HTTPResponse [%s] kwa %s>"
	HTTP_REQUEST_INSPECT_FORMAT                      = "<HTTPRequest [%s %s]>"
	HTTP_INTERNAL_NIL_RESPONSE                       = "Jibu la HTTP la Go ni nil"
	HTTP_REQUEST_BODY_READ_ERROR                     = "RequestError: Imeshindwa kusoma mwili wa jibu kutoka '%s': %v"
	HTTP_REQUEST_HEADER_KEY_VALUE_ERROR              = "funguo na thamani za vichwa (headers) lazima ziwe maneno (ufunguo: %s, thamani: %s)"
	HTTP_JSON_DECODE_EMPTY_CONTENT                   = "Maudhui tupu ya jibu hayawezi kusimbuliwa kama JSON"
	HTTP_JSON_DECODE_ERROR_FORMAT                    = "%s (kutoka maudhui: %q)"
	HTTP_JSON_CONVERSION_ERROR                       = "Kosa kubadilisha JSON iliyosimbuliwa kuwa vitu vya Swalang: %v"
	HTTP_JSON_UNSUPPORTED_TYPE                       = "aina isiyoungwa mkono %T katika ubadilishaji wa JSON"
	HTTP_REQUEST_HEADERS_TYPE_ERROR                  = "hoja ya headers lazima iwe Kamusi au Tupu, si %s"
	HTTP_REQUEST_PARAMS_TYPE_ERROR                   = "hoja ya params lazima iwe Kamusi au Tupu, si %s"
	HTTP_REQUEST_PARAMS_CONVERSION_ERROR             = "kosa kubadilisha params: %v"
	HTTP_REQUEST_PARAMS_KEY_ERROR                    = "funguo za param lazima ziwe maneno, imepatikana %s"
	HTTP_REQUEST_CREATE_ERROR                        = "imeshindwa kuunda ombi: %v"
	HTTP_REQUEST_TIMEOUT_ERROR                       = "TimeoutError: muda wa ombi kwenda %s umeisha"
	HTTP_REQUEST_EXECUTION_ERROR                     = "imeshindwa kutekeleza ombi kwenda '%s': %v"
	HTTP_REQUEST_TYPE_ERROR_METHOD                   = "hoja ya method ya request() lazima iwe maneno, si %s"
	HTTP_REQUEST_TYPE_ERROR_URL                      = "hoja ya url ya request() lazima iwe maneno, si %s"
	HTTP_REQUEST_OPTIONS_TYPE_ERROR                  = "hoja ya tatu ya request(), ikiwa imetolewa, lazima iwe Kamusi ya machaguo, si %s"
	HTTP_REQUEST_DATA_JSON_CONFLICT                  = "haiwezi kubainisha hoja zote mbili 'data' na 'json'"
	HTTP_REQUEST_JSON_CONVERSION_ERROR               = "kosa kubadilisha mzigo wa json: %v"
	HTTP_REQUEST_JSON_MARSHAL_ERROR                  = "imeshindwa kuunda mzigo wa json: %v"
	HTTP_REQUEST_DATA_TYPE_ERROR                     = "hoja ya 'data' lazima iwe Maneno, Baiti, au Kamusi, si %s"
	HTTP_REQUEST_TIMEOUT_VALUE_ERROR                 = "timeout lazima iwe nambakamili au nambadesimali, si %s"
	HTTP_REQUEST_TIMEOUT_POSITIVE_ERROR              = "timeout lazima iwe nambari chanya"
	HTTP_REQUEST_CONVERSION_ERROR                    = "kosa kubadilisha mzigo wa json: %v"
	HTTP_REQUEST_UNSUPPORTED_TYPE_JSON               = "aina %s haiwezi kubadilishwa kuwa JSON kwa mzigo wa ombi"
	HTTP_RESPONSE_JSON_METHOD_NAME                   = "json"
	HTTP_RESPONSE_RAISE_FOR_STATUS_METHOD_NAME       = "ibua_kwa_hali"
	HTTP_RESPONSE_JSON_ARG_COUNT_ERROR               = "json() haichukui hoja yoyote (%d zimetolewa)"
	HTTP_RESPONSE_JSON_ON_RESPONSE_ERROR             = "json() lazima iitwe kwenye kitu cha HTTPResponse"
	HTTP_RESPONSE_RAISE_FOR_STATUS_ARG_COUNT_ERROR   = "raise_for_status() haichukui hoja yoyote (%d zimetolewa)"
	HTTP_RESPONSE_RAISE_FOR_STATUS_ON_RESPONSE_ERROR = "raise_for_status() lazima iitwe kwenye kitu cha HTTPResponse"
	HTTPClientErrorFormat                            = "%d %s kwa url: %s"
	HTTPServerErrorFormat                            = "%d %s kwa url: %s"
	HTTP_JSON_MAX_RECURSION_DEPTH                    = "kina cha juu cha kujirudia kwa ubadilishaji wa JSON kimefikiwa"

	HTTP_RESPONSE_STATUS_CODE_ATTR       = "status_code"
	HTTP_RESPONSE_TEXT_ATTR              = "text"
	HTTP_RESPONSE_CONTENT_ATTR           = "content"
	HTTP_RESPONSE_HEADERS_ATTR           = "headers"
	HTTP_RESPONSE_URL_ATTR               = "url"
	HTTP_RESPONSE_ENCODING_ATTR          = "encoding"
	HTTP_RESPONSE_REASON_ATTR            = "reason"
	HTTP_REQUEST_METHOD_ATTR             = "method"
	HTTP_REQUEST_URL_ATTR                = "url"
	HTTP_REQUEST_HEADERS_ATTR            = "headers"
	HTTP_REQUEST_BODY_ATTR               = "body"
	HTTPResponseJsonMethodName           = "HTTPResponse.json"
	HTTPResponseRaiseForStatusMethodName = "raise_for_status"

	HTTP_TrueString        = "true"
	HTTP_FalseString       = "false"
	HTTP_NoneString        = "null"
	HTTP_ContentTypeHeader = "Content-Type"
	HTTP_AcceptHeader      = "Accept"
	HTTP_UTF8Encoding      = "utf-8"
	HTTP_JSONContentType   = "application/json"
	HTTP_CharsetEquals     = "charset="
)

// Helper (from object/helpers.go)
const (
	HELPER_NO_TOKEN_LITERAL                                = "internal"
	HELPER_TRUTHY_PROPAGATED_ERROR                         = "(imeenezwa kutoka IsTruthy): %v"
	HELPER_TRUTHY_INTERNAL_ERROR_UNKNOWN_TYPE              = "InternalError: __ukweli__ ilirudisha kitu cha kosa cha aina isiyojulikana %T"
	HELPER_TRUTHY_BOOL_RETURN_TYPE_ERROR                   = "__ukweli__ inapaswa kurudisha ukweli, imerudisha %s"
	HELPER_TRUTHY_LEN_SHOULD_RETURN_NON_NEGATIVE           = "__urefu__() inapaswa kurudisha >= 0"
	HELPER_TRUTHY_LEN_RETURN_TYPE_ERROR                    = "__urefu__() inapaswa kurudisha nambari kamili, si %s"
	HELPER_TRUTHY_INTERNAL_ERROR_UNKNOWN_LEN_TYPE          = "InternalError: __urefu__ ilirudisha kitu cha kosa cha aina isiyojulikana %T"
	HELPER_APPLY_BOUND_METHOD_ARITY_ERROR                  = "%s.%s() inachukua hoja %d za nafasi lakini %d zimetolewa"
	HELPER_APPLY_BOUND_METHOD_CLASS_PLACEHOLDER            = "<Darasa>"
	HELPER_APPLY_BOUND_METHOD_INSTANCE_NIL_CLASS           = "<SampuliYenyeDarasaNil>"
	HELPER_IS_INSTANCE_ARG2_TYPE_ERROR                     = "hoja ya 2 ya ni_sampuli() lazima iwe aina au safu ya aina, si %s"
	HELPER_IS_INSTANCE_INTERNAL_NIL_CLASS                  = "object.Instance ina Class iliyo nil"
	HELPER_IS_INSTANCE_INTERNAL_NIL_ERROR_CLASS            = "Kitu cha Kosa la Swalang hakina ErrorClass"
	HELPER_IS_INSTANCE_INTERNAL_NIL_STOP_ITERATION_CLASS   = "Kitu cha StopIterationError cha Swalang hakina ErrorClass"
	HELPER_IS_INSTANCE_MRO_NIL_ERROR                       = "Haiwezi kufanya ukaguzi wa ni_sampuli: darasa la kitu au MRO ni nil"
	HELPER_IS_SUBCLASS_NOT_IMPLEMENTED                     = "ukaguzi wa ni_aina_dogo"
	HELPER_COMPARE_OBJECTS_UNSUPPORTED_OP                  = "CompareObjects imeitwa na kiendeshaji kisichoungwa mkono '%s'"
	HELPER_COMPARE_OBJECTS_ATTR_NOT_CALLABLE               = "sifa %s haiwezi kuitwa"
	HELPER_COMPARE_OBJECTS_DUNDER_NON_BOOL_RETURN          = "'%s' ilirudisha kisicho Ukweli (aina %s)"
	HELPER_COMPARE_OBJECTS_EQ_NON_BOOL_FALLBACK            = "ulinganisho wa '==' haukurudisha Ukweli katika mbadala wa '!='"
	HELPER_COMPARE_OBJECTS_NUMERIC_FALLBACK_UNSUPPORTED_OP = "ulinganisho mbadala wa nambari kwa kiendeshaji '%s' hauungwi mkono"
	HELPER_COMPARE_OBJECTS_STRING_FALLBACK_UNSUPPORTED_OP  = "ulinganisho mbadala wa maneno kwa kiendeshaji '%s' hauungwi mkono"
	HELPER_COMPARE_OBJECTS_BOOL_UNSUPPORTED_OP             = "'%s' haiungwi mkono kati ya sampuli za 'ukweli' na 'ukweli'"
	HELPER_COMPARE_OBJECTS_BOOL_FALLBACK_UNSUPPORTED_OP    = "ulinganisho mbadala wa ukweli kwa kiendeshaji '%s' hauungwi mkono"
	HELPER_COMPARE_OBJECTS_NONE_UNSUPPORTED_OP             = "'%s' haiungwi mkono kati ya sampuli za '%s' na '%s'"
	HELPER_COMPARE_OBJECTS_NONE_FALLBACK_UNSUPPORTED_OP    = "ulinganisho mbadala wa Tupu kwa kiendeshaji '%s' hauungwi mkono"
	HELPER_COMPARE_OBJECTS_GENERAL_TYPE_ERROR              = "'%s' haiungwi mkono kati ya sampuli za '%s' na '%s'"
	HELPER_CALL_GET_ATTR_TYPE_ERROR                        = "kitu cha '%s' hakina sifa (haiwezi kupata '%s')"
	HELPER_NEW_ERROR_UNKNOWN_CLASS_WARNING                 = "Onyo: Darasa la kosa lisilojulikana '%s' limetumika katika NewError. Inarudi kwa Exception.\n"
	HELPER_NEW_ERROR_CRITICAL_EXCEPTION_NOT_FOUND          = "Kosa kuu: Darasa la msingi 'Exception' halijapatikana kwa hitilafu: %s"
	HELPER_NEW_ERROR_UNEXPECTED_STOP_ITERATION             = "StopIteration isiyotarajiwa wakati wa uingizaji: %v"
	HELPER_NEW_DICT_KEY_HASH_ERROR                         = "imeshindwa kuhesabu heshi ya ufunguo: %v"
)

// Function object (from object/function_object.go)
const (
	FUNCTION_INSPECT_METHOD_NAME           = "<mbinu>"
	FUNCTION_INSPECT_FUNCTION_BODY         = "{ [mwili wa kazi] }"
	FUNCTION_INSPECT_LAMBDA_NAME           = "<lambda>"
	FUNCTION_INSPECT_PARAM_ASSIGN_OP       = "="
	FUNCTION_INSPECT_PARAMS_SEPARATOR      = ", "
	FUNCTION_INSPECT_VAR_ARG_PREFIX        = "*"
	FUNCTION_INSPECT_KW_ARG_PREFIX         = "**"
	FUNCTION_INSPECT_DEF_KEYWORD           = "fafanua "
	FUNCTION_INSPECT_PAREN_OPEN            = "("
	FUNCTION_INSPECT_PAREN_CLOSE_WITH_BODY = ") { [mwili wa kazi] }"
	FUNCTION_HASH_UNHASHABLE_ERROR         = "aina isiyoweza kuhesabiwa (unhashable): %s"
	FUNCTION_GET_ATTR_NAME_ATTR            = "__jina__"
	BUILTIN_INSPECT_FORMAT                 = "<kazi iliyojengewa ndani %s>"
	ASYNC_RESULT_PENDING                   = "inasubiri"
	ASYNC_RESULT_FAILED_FORMAT             = "imeshindwa: %v"
	ASYNC_RESULT_COMPLETED                 = "imekamilika"
	ASYNC_RESULT_INSPECT_FORMAT            = "<AsyncResult %s>"
)

// File object (from object/file_object.go)
const (
	FILE_OBJECT_CLOSED_STATUS                  = " (imefungwa)"
	FILE_OBJECT_FD_UNKNOWN_FORMAT              = "fd=?"
	FILE_OBJECT_INSPECT_FORMAT                 = "<_io.TextIOWrapper name=%q mode=%q%s>"
	FILE_OBJECT_READ_ON_FILE_ERROR             = "read() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_READ_CLOSED_ERROR              = "Operesheni ya I/O kwenye faili iliyofungwa"
	FILE_OBJECT_READ_SIZE_TYPE_ERROR           = "hoja ya ukubwa ya read() lazima iwe nambari kamili au Tupu"
	FILE_OBJECT_READ_BINARY_ERROR_MSG          = "Kosa kusoma faili ya bainari: %v"
	FILE_OBJECT_READ_TEXT_ERROR_MSG            = "Kosa kusoma faili ya maandishi: %v"
	FILE_OBJECT_READLINE_ON_FILE_ERROR         = "readline() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_READLINE_SIZE_NOT_IMPL         = "readline() yenye hoja ya ukubwa bado haijatekelezwa"
	FILE_OBJECT_READLINE_BINARY_ERROR_MSG      = "Kosa wakati wa readline ya bainari: %v"
	FILE_OBJECT_READLINE_TEXT_ERROR_MSG        = "Kosa wakati wa readline ya maandishi: %v"
	FILE_OBJECT_READLINES_ON_FILE_ERROR        = "readlines() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_READLINES_HINT_NOT_IMPL        = "readlines() yenye hoja ya dokezo bado haijatekelezwa"
	FILE_OBJECT_READLINES_BINARY_READ_ERROR    = "kosa la kusoma bainari katika readlines: %v"
	FILE_OBJECT_READLINES_TEXT_READ_ERROR      = "kosa la kusoma maandishi katika readlines: %v"
	FILE_OBJECT_READLINES_SCANNER_ERROR_MSG    = "Kosa kuchanganua faili kwa readlines: %v"
	FILE_OBJECT_WRITE_ON_FILE_ERROR            = "write() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_WRITE_CLOSED_ERROR             = "Operesheni ya I/O kwenye faili iliyofungwa"
	FILE_OBJECT_WRITE_BINARY_TYPE_ERROR        = "hoja ya write() lazima iwe baiti wakati faili imefunguliwa katika hali ya bainari, si maneno"
	FILE_OBJECT_WRITE_TEXT_TYPE_ERROR          = "hoja ya write() lazima iwe maneno wakati faili imefunguliwa katika hali ya maandishi, si baiti"
	FILE_OBJECT_WRITE_ARG_TYPE_ERROR           = "hoja ya write() lazima iwe maneno au baiti, si %s"
	FILE_OBJECT_WRITE_ERROR_MESSAGE            = "Kosa kuandika kwenye faili: %v"
	FILE_OBJECT_CLOSE_ON_FILE_ERROR            = "close() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_CLOSE_ERROR_MESSAGE            = "Kosa kufunga faili: %v"
	FILE_OBJECT_ENTER_ON_FILE_ERROR            = "__ingia__() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_EXIT_ON_FILE_ERROR             = "__toka__() lazima iitwe kwenye kitu cha Faili"
	FILE_OBJECT_ITER_TEXT_READER_NOT_INIT      = "kisomaji cha faili hakijaanzishwa kwa urudiaji wa maandishi"
	FILE_OBJECT_ITER_ERROR_MESSAGE             = "Kosa wakati wa kurudia faili: %v"
	FILE_OBJECT_READER_NOT_INIT_ERROR          = "kisomaji cha faili hakijaanzishwa kwa hali ya maandishi"
	FILE_OBJECT_READLINES_TEXT_READER_NOT_INIT = "kisomaji cha faili hakijaanzishwa kwa readlines"
	FILE_OBJECT_WRITE_ARG_COUNT_ERROR          = "write() inachukua hoja moja kamili (%d zimetolewa)"
	FILE_OBJECT_CLOSE_ARG_COUNT_ERROR          = "close() haichukui hoja yoyote (%d zimetolewa)"
	FILE_OBJECT_CLOSING_ERROR                  = "Kosa kufunga faili: %v"
	FILE_OBJECT_ENTER_ARG_COUNT_ERROR          = "__ingia__() haichukui hoja yoyote (bila kujumuisha nafsi)"
	FILE_OBJECT_EXIT_ARG_COUNT_ERROR           = "__toka__() inachukua hoja 3 (bila kujumuisha nafsi)"
	// FILE_OBJECT_ITER_BINARY_NOT_IMPL           = "Iterating line-by-line over binary files not fully implemented via Next()"

	FileMethodPrefix          = "Faili."
	FileReadMethodName        = "read"
	FileReadLineMethodName    = "readline"
	FileReadLinesMethodName   = "readlines"
	FileWriteMethodName       = "write"
	FileCloseMethodName       = "close"
	FileClosedAttributeName   = "closed"
	FileNameAttributeName     = "name"
	FileModeAttributeName     = "mode"
	FileFdAttributeName       = "fd"
	FileEnterDunderMethodName = "__ingia__"
	FileExitDunderMethodName  = "__toka__"
	FileInspectMethodName     = "__maneno__"
)

// Exceptions (from object/exceptions.go)
const (
	EXCEPTION_MRO_COMPUTATION_FAILED                      = "KOSA KUU: Haikuweza kukokotoa MRO kwa hitilafu iliyojengewa ndani '%s': %v"
	ERROR_OBJECT_NO_CLASS                                 = "Kitu cha Kosa la Swalang hakina ErrorClass"
	EXCEPTION_INIT_MSG_PARAM_NAME                         = "msg"
	INIT_REQUIRES_SELF_ARGUMENT                           = "__anza__ inahitaji hoja ya 'nafsi'"
	INIT_MUST_CALL_ON_AN_EXCEPTION_INSTANCE_NOT_OTHER     = "__anza__ lazima iitwe kwenye sampuli ya Exception, si %s"
	STR_TAKES_EXACTLY_ONE_ARGUMENT__SELF                  = "__maneno__ inachukua hoja moja kamili (nafsi)"
	STR_MUST_BE_CALLED_ON_AN_EXCEPTION_INSTANCE_NOT_OTHER = "__maneno__ lazima iitwe kwenye sampuli ya Exception, si %s"
	EXCEPTION_ARGS_ATTR                                   = "args"
)

const (
	// Object Types (from object/object.go)
	SUPER_OBJECT_INSPECT_UNKNOWN_TYPE = "AinaIsiyojulikana"
	SUPER_OBJECT_INSPECT_UNKNOWN_SELF = "NafsiIsiyojulikana"
	SUPER_OBJECT_INSPECT_FORMAT       = "<bora: <aina '%s'>, <kitu cha %s>>"

	// Class object (from object/class_object.go)
	CLASS_OBJECT_DUNDER_NAME_ATTR = "__jina__"
)

// Dictionary object (from object/dictionary_object.go)
const (
	DICT_INSPECT_OPEN_BRACE              = "{"
	DICT_INSPECT_PAIR_SEPARATOR          = ": "
	DICT_INSPECT_SEPARATOR               = ", "
	DICT_INSPECT_CLOSE_BRACE             = "}"
	DICT_GET_ARG_COUNT_ERROR             = "get() inachukua hoja 1 au 2 lakini %d zimetolewa"
	DICT_GET_ON_DICT_ERROR               = "get() lazima iitwe kwenye kitu cha Kamusi"
	DICT_KEYS_ON_DICT_ERROR              = "keys() haichukui hoja yoyote lakini %d zimetolewa (bila kujumuisha nafsi)"
	DICT_METHOD_KEYS_ON_DICT_ERROR       = "keys() lazima iitwe kwenye kitu cha Kamusi"
	DICT_VALUES_ON_DICT_ERROR            = "values() haichukui hoja yoyote lakini %d zimetolewa (bila kujumuisha nafsi)"
	DICT_METHOD_VALUES_ON_DICT_ERROR     = "values() lazima iitwe kwenye kitu cha Kamusi"
	DICT_ITEMS_ON_DICT_ERROR             = "items() haichukui hoja yoyote lakini %d zimetolewa (bila kujumuisha nafsi)"
	DICT_METHOD_ITEMS_ON_DICT_ERROR      = "items() lazima iitwe kwenye kitu cha Kamusi"
	DICT_UPDATE_ARG_COUNT_ERROR          = "update() inachukua hoja 1 lakini %d zimetolewa (bila kujumuisha nafsi)"
	DICT_UPDATE_ON_DICT_ERROR            = "update() lazima iitwe kwenye kitu cha Kamusi"
	DICT_UPDATE_ARG_TYPE_ERROR           = "hoja ya update() lazima iwe kamusi (au kirudiwa cha jozi - bado hakiungwi mkono), imepatikana %s"
	DICT_LEN_ON_DICT_ERROR               = "__urefu__() lazima iitwe kwenye kitu cha Kamusi"
	DICT_CONTAINS_ARG_COUNT_ERROR        = "__ina__() inachukua hoja 1 (bila kujumuisha nafsi)"
	DICT_CONTAINS_ON_DICT_ERROR          = "__ina__() lazima iitwe kwenye kitu cha Kamusi"
	DICT_INSPECT_PAIR_SEPARATOR_FORMAT   = "%s: %s"
	DICT_UNHASHABLE_TYPE_ERROR_FORMAT    = "aina isiyoweza kuhesabiwa (unhashable): '%s'"
	DICT_FAILED_TO_HASH_KEY_ERROR_FORMAT = "imeshindwa kuhesabu heshi ya ufunguo: %v"
	DICT_KEY_ERROR_FORMAT                = "%s"

	DictMethodPrefix       = "Kamusi."
	DictGetMethodName      = "pata"
	DictKeysMethodName     = "funguo"
	DictValuesMethodName   = "thamani"
	DictItemsMethodName    = "vitu"
	DictUpdateMethodName   = "sasisha"
	DictLenMethodName      = "__urefu__"
	DictContainsMethodName = "__ina__"
	DictInspectMethodName  = "__maneno__"
)

// Enumerate object (from object/enumerate_object.go)
const (
	ENUMERATE_ITERATOR_OBJ_TYPE         = "ENUMERATE_ITERATOR"
	ENUMERATE_ITERATOR_UNKNOWN_ITERABLE = "kirudiwa_kisichojulikana"
	ENUMERATE_ITERATOR_INSPECT_FORMAT   = "<kirudiaji_cha_enumerate kwa %s katika %p, kiashiria_cha_sasa=%d>"
)

// Enumerate object (from object/enumerate_object.go)
const (
	OBJECT_TYPE_REGEX_PATTERN  = "REGEX_PATTERN"
	OBJECT_TYPE_REGEX_MATCH    = "REGEX_MATCH"
	OBJECT_TYPE_REGEX_ITERATOR = "REGEX_ITERATOR"
)

// Bytes object (from object/bytes_object.go)
const (
	OBJECT_BYTEARRAY_TYPE                    = "BYTEARRAY"
	OBJECT_BYTES_CONTAINS_ARG_COUNT_ERROR    = "__ina__() inachukua hoja moja kamili (%d zimetolewa)"
	OBJECT_BYTES_CONTAINS_ON_NON_BYTES_ERROR = "__ina__ imeitwa kwenye kitu kisicho Baiti"
	OBJECT_BYTES_RANGE_ERROR                 = "baiti lazima iwe katika pengo(0, 256)"
	OBJECT_BYTES_LIKE_REQUIRED_ERROR         = "kitu kinachofanana na baiti kinahitajika kwa kiendeshaji 'katika', si '%s'"
	OBJECT_BYTES_DECODE_ARG_COUNT_ERROR      = "decode() inachukua isiyozidi hoja 1 (%d zimetolewa)"
	OBJECT_BYTES_DECODE_ON_NON_BYTES_ERROR   = "decode() lazima iitwe kwenye kitu cha baiti"
	OBJECT_BYTES_JOIN_ARG_COUNT_ERROR        = "join() inachukua hoja moja kamili (%d zimetolewa)"
	OBJECT_BYTES_JOIN_ON_NON_BYTES_ERROR     = "join() lazima iitwe kwenye kitu cha baiti"
	OBJECT_BYTES_JOIN_ITERABLE_ERROR         = "hoja ya join() lazima iwe kirudiwa cha baiti, si %s"
	OBJECT_BYTES_SEQUENCE_ITEM_ERROR         = "kipengele cha mfuatano %d: kilitarajiwa sampuli ya baiti, %s imepatikana"
	OBJECT_BYTES_METHOD_PREFIX               = "baiti."
	OBJECT_BYTES_DECODE_METHOD_NAME          = "simbua"
	OBJECT_BYTES_JOIN_METHOD_NAME            = "unganisha"
	OBJECT_BYTEARRAY_INSPECT_PREFIX          = "safu_ya_baiti("
	OBJECT_BYTEARRAY_INSPECT_SUFFIX          = ")"
)

// Class/Instance/Super object (from object/class_object.go)
const (
	CLASS_PROPERTY_UNREADABLE_ERROR = "sifa isiyoweza kusomeka"
	DunderNew                       = "__tengeneza__"
	OBJECT_NEW_BUILTIN_NAME         = "kitu.__tengeneza__"
	OBJECT_NEW_ARG_COUNT_ERROR      = "kitu.__tengeneza__(): hakuna hoja za kutosha"
	OBJECT_NEW_TYPE_ERROR           = "kitu.__tengeneza__(X): X si kitu cha aina"
)

// Generator object (from object/generator_object.go)
const (
	OBJECT_GENERATOR_TYPE              = "GENERATOR"
	OBJECT_GENERATOR_INSPECT_PREFIX    = "<kitu cha kizalishaji "
	OBJECT_GENERATOR_INSPECT_SUFFIX    = ">"
	OBJECT_GENERATOR_NOT_INIT_ERROR    = "kizalishaji hakijaanzishwa ipasavyo"
	OBJECT_TYPE_YIELD_VALUE            = "YIELD_VALUE"
	OBJECT_GENERATOR_SEND_METHOD_NAME  = "tuma"
	OBJECT_GENERATOR_SEND_BUILTIN_NAME = "jenereta.tuma"
	OBJECT_GENERATOR_SEND_ARG_ERROR    = "send() inachukua hoja moja kamili"
)

// Pointer object (from object/pointer.go)
const (
	OBJECT_TYPE_POINTER              = "Pointer"
	OBJECT_POINTER_INSPECT_FORMAT    = "Pointer(%p)"
	OBJECT_POINTER_ADDRESS_ATTR      = "Address"
	OBJECT_POINTER_HAS_NO_ATTR_ERROR = "Kitu cha Pointer hakina sifa '%s'"
)

// Property object (from object/property_object.go)
const (
	OBJECT_TYPE_PROPERTY                          = "property"
	OBJECT_PROPERTY_INSPECT_FORMAT                = "<kitu cha sifa katika %p>"
	OBJECT_PROPERTY_METHOD_PREFIX                 = "sifa."
	OBJECT_PROPERTY_SETTER_METHOD_NAME            = "weka"
	OBJECT_PROPERTY_DELETER_METHOD_NAME           = "ondoa"
	OBJECT_PROPERTY_SETTER_ARG_COUNT_ERROR        = "setter() inachukua hoja 1 kamili (kazi ya kuweka)"
	OBJECT_PROPERTY_SETTER_ON_NON_PROPERTY_ERROR  = "setter lazima iitwe kwenye kitu cha sifa"
	OBJECT_PROPERTY_SETTER_ARG_TYPE_ERROR         = "hoja ya setter lazima iweze kuitwa"
	OBJECT_PROPERTY_DELETER_ARG_COUNT_ERROR       = "deleter() inachukua hoja 1 kamili (kazi ya kufuta)"
	OBJECT_PROPERTY_DELETER_ON_NON_PROPERTY_ERROR = "deleter lazima iitwe kwenye kitu cha sifa"
	OBJECT_PROPERTY_DELETER_ARG_TYPE_ERROR        = "hoja ya deleter lazima iweze kuitwa"
)

// internal/object/codec.go
const (
	CODEC_ENCODING_ARG        = "encoding"
	CODEC_ERRORS_ARG          = "errors"
	CODEC_UTF8                = "utf-8"
	CODEC_UTF8_ALIAS          = "utf8"
	CODEC_ASCII               = "ascii"
	CODEC_ASCII_ALIAS         = "us-ascii"
	CODEC_LATIN1              = "latin-1"
	CODEC_LATIN1_ALIAS        = "latin1"
	CODEC_LATIN1_ISO          = "iso-8859-1"
	CODEC_UTF16               = "utf-16"
	CODEC_UTF16_LE            = "utf-16-le"
	CODEC_UTF16_BE            = "utf-16-be"
	CODEC_ERROR_STRICT        = "strict"
	CODEC_ERROR_IGNORE        = "ignore"
	CODEC_ERROR_REPLACE       = "replace"
	CODEC_ARG_COUNT_ERROR     = "codec inapokea zisizozidi hoja 2"
	CODEC_ENCODING_TYPE_ERROR = "encoding lazima iwe maneno"
	CODEC_ERRORS_TYPE_ERROR   = "errors lazima iwe maneno"
	CODEC_UNKNOWN_HANDLER     = "jina la mshughulikiaji makosa lisilojulikana '"
	CODEC_UNKNOWN_ENCODING    = "usimbaji usiojulikana: "
	CODEC_UTF8_DECODE_ERROR   = "'utf-8' codec haiwezi kusimbua baiti: data batili"
	CODEC_ASCII_DECODE_ERROR  = "'ascii' codec haiwezi kusimbua baiti"
	CODEC_UTF16_DECODE_ERROR  = "'utf-16' codec haiwezi kusimbua baiti: data imekatwa"
	CODEC_ASCII_ENCODE_ERROR  = "'ascii' codec haiwezi kusimba herufi"
	CODEC_LATIN1_ENCODE_ERROR = "'latin-1' codec haiwezi kusimba herufi"
	CODEC_UNDERSCORE_DASH     = "_-"
	CODEC_EMPTY_STRING        = ""
	CODEC_SINGLE_QUOTE        = "'"
)

// internal/object/exceptions.go
const (
	OSERROR_ERRNO_ATTR    = "errno"
	OSERROR_STRERROR_ATTR = "strerror"
	OSERROR_FILENAME_ATTR = "filename"
	OSERROR_ERRNO_PREFIX  = "[Errno "
	OSERROR_ERRNO_SUFFIX  = "]"
	OSERROR_FILENAME_SEP  = ": '"
	OSERROR_SINGLE_QUOTE  = "'"
	OSERROR_SPACE         = " "
)

// internal/object/float_format.go
const (
	FLOAT_NAN      = "nan"
	FLOAT_INF      = "inf"
	FLOAT_NEG_INF  = "-inf"
	FLOAT_NEG_ZERO = "-0.0"
	FLOAT_ZERO     = "0.0"
	FLOAT_DOT      = "."
	FLOAT_DOT_ZERO = ".0"
)

// internal/object/helpers.go
const (
	OBJECT_QUALIFIED_NAME_FORMAT = "%s.%s"
)

// internal/object/dictionary_object.go
const (
	DICT_SETDEFAULT_METHOD_NAME = "chaguo_msingi"
	DICT_POP_METHOD_NAME        = "toa"
	DICT_POPITEM_METHOD_NAME    = "toa_kipengele"
	DICT_CLEAR_METHOD_NAME      = "safisha"
	DICT_COPY_METHOD_NAME       = "nakili"
)
