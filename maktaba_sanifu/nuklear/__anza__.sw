"""
Full Nuklear immediate-mode GUI wrapper for Swalang.

Build requirements — nuklear_impl.c must define before including nuklear.h:
    #define NK_INCLUDE_DEFAULT_ALLOCATOR
    #define NK_INCLUDE_FIXED_TYPES
    #define NK_INCLUDE_FONT_BAKING
    #define NK_INCLUDE_DEFAULT_FONT
    #define NK_INCLUDE_STANDARD_VARARGS
    #define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
    #define NK_IMPLEMENTATION
    #include "nuklear.h"

Subsystems covered:
    Context · Input · Windows · Layout · Widgets · Style · Canvas ·
    Font Baking · Command Rendering · SDL2 Backend
"""

leta ffi
leta sys

# ==============================================================================
#  Library Loading
# ==============================================================================

fafanua _try_load(names):
    kwa name katika names:
        jaribu:
            rudisha ffi.CDLL(name)
        isipokuwa ffi.FFIError:
            pita
    rudisha Tupu

ikiwa sys.platform == "linux":
    _lib = _try_load([
        "bin/x86_64-linux/nuklear/libnuklear.so",
        "libnuklear.so",
    ])
ikiwaingine sys.platform == "windows":
    _lib = _try_load([
        "bin/x86_64-windows-gnu/nuklear/nuklear.dll",
        "nuklear.dll",
    ])
ingine:
    _lib = _try_load(["libnuklear.dylib"])

ikiwa _lib ni Tupu:
    ibua ffi.FFIError("Could not load Nuklear shared library.")

# ==============================================================================
#  Constants
# ==============================================================================

# --- Boolean ---
nk_false = 0
nk_true  = 1

# --- Keys ---
NK_KEY_NONE              = 0
NK_KEY_SHIFT             = 1
NK_KEY_CTRL              = 2
NK_KEY_DEL               = 3
NK_KEY_ENTER             = 4
NK_KEY_TAB               = 5
NK_KEY_BACKSPACE         = 6
NK_KEY_COPY              = 7
NK_KEY_CUT               = 8
NK_KEY_PASTE             = 9
NK_KEY_UP                = 10
NK_KEY_DOWN              = 11
NK_KEY_LEFT              = 12
NK_KEY_RIGHT             = 13
NK_KEY_TEXT_INSERT_MODE  = 14
NK_KEY_TEXT_REPLACE_MODE = 15
NK_KEY_TEXT_RESET_MODE   = 16
NK_KEY_TEXT_LINE_START   = 17
NK_KEY_TEXT_LINE_END     = 18
NK_KEY_TEXT_START        = 19
NK_KEY_TEXT_END          = 20
NK_KEY_TEXT_UNDO         = 21
NK_KEY_TEXT_REDO         = 22
NK_KEY_TEXT_SELECT_ALL   = 23
NK_KEY_TEXT_WORD_LEFT    = 24
NK_KEY_TEXT_WORD_RIGHT   = 25
NK_KEY_SCROLL_START      = 26
NK_KEY_SCROLL_END        = 27
NK_KEY_SCROLL_DOWN       = 28
NK_KEY_SCROLL_UP         = 29
NK_KEY_MAX               = 30

# --- Buttons ---
NK_BUTTON_LEFT   = 0
NK_BUTTON_MIDDLE = 1
NK_BUTTON_RIGHT  = 2
NK_BUTTON_DOUBLE = 3
NK_BUTTON_MAX    = 4

# --- Window flags ---
NK_WINDOW_BORDER           = 1 << 0
NK_WINDOW_MOVABLE          = 1 << 1
NK_WINDOW_SCALABLE         = 1 << 2
NK_WINDOW_CLOSABLE         = 1 << 3
NK_WINDOW_MINIMIZABLE      = 1 << 4
NK_WINDOW_NO_SCROLLBAR     = 1 << 5
NK_WINDOW_TITLE            = 1 << 6
NK_WINDOW_SCROLL_AUTO_HIDE = 1 << 7
NK_WINDOW_BACKGROUND       = 1 << 8
NK_WINDOW_SCALE_LEFT       = 1 << 9
NK_WINDOW_NO_INPUT         = 1 << 10

# --- Text alignment ---
NK_TEXT_ALIGN_LEFT     = 0x01
NK_TEXT_ALIGN_CENTERED = 0x02
NK_TEXT_ALIGN_RIGHT    = 0x04
NK_TEXT_ALIGN_TOP      = 0x08
NK_TEXT_ALIGN_MIDDLE   = 0x10
NK_TEXT_ALIGN_BOTTOM   = 0x20
NK_TEXT_LEFT           = NK_TEXT_ALIGN_MIDDLE | NK_TEXT_ALIGN_LEFT
NK_TEXT_CENTERED       = NK_TEXT_ALIGN_MIDDLE | NK_TEXT_ALIGN_CENTERED
NK_TEXT_RIGHT          = NK_TEXT_ALIGN_MIDDLE | NK_TEXT_ALIGN_RIGHT

# --- Edit flags ---
NK_EDIT_DEFAULT                 = 0
NK_EDIT_READ_ONLY               = 1 << 0
NK_EDIT_AUTO_SELECT             = 1 << 1
NK_EDIT_SIG_ENTER               = 1 << 2
NK_EDIT_ALLOW_TAB               = 1 << 3
NK_EDIT_NO_CURSOR               = 1 << 4
NK_EDIT_SELECTABLE              = 1 << 5
NK_EDIT_CLIPBOARD               = 1 << 6
NK_EDIT_CTRL_ENTER_NEWLINE      = 1 << 7
NK_EDIT_NO_HORIZONTAL_SCROLL    = 1 << 8
NK_EDIT_ALWAYS_INSERT_MODE      = 1 << 9
NK_EDIT_MULTILINE               = 1 << 10
NK_EDIT_GOTO_END_ON_ACTIVATE    = 1 << 11
NK_EDIT_SIMPLE = NK_EDIT_ALWAYS_INSERT_MODE
NK_EDIT_FIELD  = NK_EDIT_SIMPLE | NK_EDIT_SELECTABLE | NK_EDIT_CLIPBOARD
NK_EDIT_BOX    = (NK_EDIT_ALWAYS_INSERT_MODE | NK_EDIT_SELECTABLE |
                  NK_EDIT_MULTILINE | NK_EDIT_ALLOW_TAB | NK_EDIT_CLIPBOARD)
NK_EDIT_EDITOR = NK_EDIT_SELECTABLE | NK_EDIT_MULTILINE | NK_EDIT_ALLOW_TAB | NK_EDIT_CLIPBOARD

# --- Edit events (return from nk_edit_string) ---
NK_EDIT_ACTIVE      = 1 << 0
NK_EDIT_INACTIVE    = 1 << 1
NK_EDIT_ACTIVATED   = 1 << 2
NK_EDIT_DEACTIVATED = 1 << 3
NK_EDIT_COMMITED    = 1 << 4

# --- Symbol types ---
NK_SYMBOL_NONE           = 0
NK_SYMBOL_X              = 1
NK_SYMBOL_UNDERSCORE     = 2
NK_SYMBOL_CIRCLE_SOLID   = 3
NK_SYMBOL_CIRCLE_OUTLINE = 4
NK_SYMBOL_RECT_SOLID     = 5
NK_SYMBOL_RECT_OUTLINE   = 6
NK_SYMBOL_TRIANGLE_UP    = 7
NK_SYMBOL_TRIANGLE_DOWN  = 8
NK_SYMBOL_TRIANGLE_LEFT  = 9
NK_SYMBOL_TRIANGLE_RIGHT = 10
NK_SYMBOL_PLUS           = 11
NK_SYMBOL_MINUS          = 12
NK_SYMBOL_MAX            = 13

# --- Tree types ---
NK_TREE_NODE = 0
NK_TREE_TAB  = 1

# --- Collapse states ---
NK_MINIMIZED = 0
NK_MAXIMIZED = 1

# --- Show states ---
NK_HIDDEN = 0
NK_SHOWN  = 1

# --- Popup types ---
NK_POPUP_STATIC  = 0
NK_POPUP_DYNAMIC = 1

# --- Layout formats ---
NK_DYNAMIC = 0
NK_STATIC  = 1

# --- Chart types ---
NK_CHART_LINES  = 0
NK_CHART_COLUMN = 1
NK_CHART_MAX    = 2

# --- Chart events ---
NK_CHART_HOVERING = 0x01
NK_CHART_CLICKED  = 0x02

# --- Color format ---
NK_RGB  = 0
NK_RGBA = 1

# --- Button behavior ---
NK_BUTTON_DEFAULT  = 0
NK_BUTTON_REPEATER = 1

# --- Anti-aliasing ---
NK_ANTI_ALIASING_OFF = 0
NK_ANTI_ALIASING_ON  = 1

# --- Style colors (nk_style_colors enum) ---
NK_COLOR_TEXT                    = 0
NK_COLOR_WINDOW                  = 1
NK_COLOR_HEADER                  = 2
NK_COLOR_BORDER                  = 3
NK_COLOR_BUTTON                  = 4
NK_COLOR_BUTTON_HOVER            = 5
NK_COLOR_BUTTON_ACTIVE           = 6
NK_COLOR_TOGGLE                  = 7
NK_COLOR_TOGGLE_HOVER            = 8
NK_COLOR_TOGGLE_CURSOR           = 9
NK_COLOR_SELECT                  = 10
NK_COLOR_SELECT_ACTIVE           = 11
NK_COLOR_SLIDER                  = 12
NK_COLOR_SLIDER_CURSOR           = 13
NK_COLOR_SLIDER_CURSOR_HOVER     = 14
NK_COLOR_SLIDER_CURSOR_ACTIVE    = 15
NK_COLOR_PROPERTY                = 16
NK_COLOR_EDIT                    = 17
NK_COLOR_EDIT_CURSOR             = 18
NK_COLOR_COMBO                   = 19
NK_COLOR_CHART                   = 20
NK_COLOR_CHART_COLOR             = 21
NK_COLOR_CHART_COLOR_HIGHLIGHT   = 22
NK_COLOR_SCROLLBAR               = 23
NK_COLOR_SCROLLBAR_CURSOR        = 24
NK_COLOR_SCROLLBAR_CURSOR_HOVER  = 25
NK_COLOR_SCROLLBAR_CURSOR_ACTIVE = 26
NK_COLOR_TAB_HEADER              = 27
NK_COLOR_COUNT                   = 28

# --- Command types (for renderer) ---
NK_COMMAND_NOP               = 0
NK_COMMAND_SCISSOR           = 1
NK_COMMAND_LINE              = 2
NK_COMMAND_CURVE             = 3
NK_COMMAND_RECT              = 4
NK_COMMAND_RECT_FILLED       = 5
NK_COMMAND_RECT_MULTI_COLOR  = 6
NK_COMMAND_CIRCLE            = 7
NK_COMMAND_CIRCLE_FILLED     = 8
NK_COMMAND_ARC               = 9
NK_COMMAND_ARC_FILLED        = 10
NK_COMMAND_TRIANGLE          = 11
NK_COMMAND_TRIANGLE_FILLED   = 12
NK_COMMAND_POLYGON           = 13
NK_COMMAND_POLYGON_FILLED    = 14
NK_COMMAND_POLYLINE          = 15
NK_COMMAND_TEXT              = 16
NK_COMMAND_IMAGE             = 17
NK_COMMAND_CUSTOM            = 18

# --- Memory sizes ---
_CTX_SIZE   = 256 * 1024      # 256 KB for nk_context struct
_POOL_SIZE  = 4 * 1024 * 1024  # 4 MB for nk_init_fixed memory pool
_FONT_SIZE  = 8 * 1024         # 8 KB for nk_user_font
_ATLAS_SIZE = 64 * 1024        # 64 KB for font atlas struct

# --- nk_command header layout (64-bit, no NK_INCLUDE_COMMAND_USERDATA) ---
# type (int32) @ 0, padding @ 4, next (uint64) @ 8  → 16 bytes total
_CMD_HDR = 16

# ==============================================================================
#  Struct helpers & FFI Types
# ==============================================================================

nk_color_t = ffi.create_struct_type("nk_color", [
    ["r", ffi.c_uint8],
    ["g", ffi.c_uint8],
    ["b", ffi.c_uint8],
    ["a", ffi.c_uint8]
])

nk_rect_t = ffi.create_struct_type("nk_rect", [
    ["x", ffi.c_float],
    ["y", ffi.c_float],
    ["w", ffi.c_float],
    ["h", ffi.c_float]
])

nk_vec2_t = ffi.create_struct_type("nk_vec2", [
    ["x", ffi.c_float],
    ["y", ffi.c_float]
])

fafanua _r8(buf, off):   rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint8)
fafanua _r16(buf, off):  rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint16)
fafanua _rs16(buf, off): rudisha ffi.read_memory_with_offset(buf, off, ffi.c_short)
fafanua _r32(buf, off):  rudisha ffi.read_memory_with_offset(buf, off, ffi.c_int32)
fafanua _r64(buf, off):  rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint64)
fafanua _rf(buf, off):   rudisha ffi.read_memory_with_offset(buf, off, ffi.c_float)

fafanua _w8(buf, off, v):   ffi.write_memory_with_offset(buf, off, ffi.c_uint8,  v)
fafanua _w16(buf, off, v):  ffi.write_memory_with_offset(buf, off, ffi.c_uint16, v)
fafanua _w32(buf, off, v):  ffi.write_memory_with_offset(buf, off, ffi.c_int32,  v)
fafanua _wf(buf, off, v):   ffi.write_memory_with_offset(buf, off, ffi.c_float,  nambadesimali(v))
fafanua _w64(buf, off, v):  ffi.write_memory_with_offset(buf, off, ffi.c_uint64, nambakamili(v))

fafanua _enc(s):
    rudisha s.encode("utf-8") ikiwa ni_sampuli(s, maneno) ingine s


fafanua _rgba_to_bgra(raw):
    """Convert RGBA bytes to the BGRA byte order SDL2 expects for ARGB8888."""
    out = []
    i = 0
    wakati i < urefu(raw):
        out.append(raw[i + 2])
        out.append(raw[i + 1])
        out.append(raw[i])
        out.append(raw[i + 3])
        i = i + 4
    rudisha baiti(out)


fafanua _next_utf8(raw, index):
    """Return (codepoint, byte_length) for the UTF-8 sequence at index."""
    first = raw[index]
    ikiwa first < 0x80:
        rudisha (first, 1)
    ikiwa first < 0xE0 na index + 1 < urefu(raw):
        rudisha (((first & 0x1F) << 6) | (raw[index + 1] & 0x3F), 2)
    ikiwa first < 0xF0 na index + 2 < urefu(raw):
        rudisha (((first & 0x0F) << 12) | ((raw[index + 1] & 0x3F) << 6) | (raw[index + 2] & 0x3F), 3)
    ikiwa first < 0xF8 na index + 3 < urefu(raw):
        rudisha (((first & 0x07) << 18) | ((raw[index + 1] & 0x3F) << 12) | ((raw[index + 2] & 0x3F) << 6) | (raw[index + 3] & 0x3F), 4)
    rudisha (first, 1)

fafanua _read_color(buf, off):
    rudisha (_r8(buf, off), _r8(buf, off+1), _r8(buf, off+2), _r8(buf, off+3))

fafanua make_color_buf(r, g, b, a=255):
    rudisha {"r": nambakamili(r), "g": nambakamili(g), "b": nambakamili(b), "a": nambakamili(a)}

fafanua make_rect_buf(x, y, w, h):
    rudisha {"x": nambadesimali(x), "y": nambadesimali(y), "w": nambadesimali(w), "h": nambadesimali(h)}

fafanua make_vec2_buf(x, y):
    rudisha {"x": nambadesimali(x), "y": nambadesimali(y)}

fafanua make_int_buf(v=0):
    buf = ffi.malloc(4)
    _w32(buf, 0, v)
    rudisha buf

fafanua make_float_buf(v=0.0):
    buf = ffi.malloc(4)
    _wf(buf, 0, v)
    rudisha buf

fafanua read_int_buf(buf):
    b = ffi.buffer_to_bytes(buf, 4)
    v = b[0] | (b[1] << 8) | (b[2] << 16) | (b[3] << 24)
    ikiwa v >= 0x80000000:
        v = v - 0x100000000
    rudisha v

fafanua read_float_buf(buf):
    rudisha _rf(buf, 0)

# ==============================================================================
#  C Function Bindings
# ==============================================================================

# --- Initialization ---
_nk_init_fixed     = _lib.nk_init_fixed([ffi.c_void_p, ffi.c_void_p, ffi.c_uint64, ffi.c_void_p], ffi.c_int32)
_nk_clear          = _lib.nk_clear([ffi.c_void_p], Tupu)
_nk_free           = _lib.nk_free([ffi.c_void_p], Tupu)

# --- Input ---
_nk_input_begin    = _lib.nk_input_begin(   [ffi.c_void_p], Tupu)
_nk_input_end      = _lib.nk_input_end(     [ffi.c_void_p], Tupu)
_nk_input_motion   = _lib.nk_input_motion(  [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_nk_input_key      = _lib.nk_input_key(     [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_nk_input_button   = _lib.nk_input_button([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32], Tupu)
_nk_input_scroll   = _lib.nk_input_scroll(  [ffi.c_void_p, nk_vec2_t], Tupu)
_nk_input_char     = _lib.nk_input_char(    [ffi.c_void_p, ffi.c_char], Tupu)
_nk_input_unicode  = _lib.nk_input_unicode( [ffi.c_void_p, ffi.c_uint32], Tupu)
_nk_input_is_mouse_hovering_rect = _lib.nk_input_is_mouse_hovering_rect([ffi.c_void_p, nk_rect_t], ffi.c_int32)
_nk_input_is_mouse_prev_hovering_rect = _lib.nk_input_is_mouse_prev_hovering_rect([ffi.c_void_p, nk_rect_t], ffi.c_int32)
_nk_input_is_mouse_click_in_rect = _lib.nk_input_is_mouse_click_in_rect([ffi.c_void_p, ffi.c_int32, nk_rect_t], ffi.c_int32)
_nk_input_is_key_pressed = _lib.nk_input_is_key_pressed([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_nk_input_is_key_released = _lib.nk_input_is_key_released([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_nk_input_is_key_down = _lib.nk_input_is_key_down([ffi.c_void_p, ffi.c_int32], ffi.c_int32)

# --- Window ---
_nk_begin          = _lib.nk_begin([ffi.c_void_p, ffi.c_char_p, nk_rect_t, ffi.c_uint32], ffi.c_int32)
_nk_begin_titled   = _lib.nk_begin_titled([ffi.c_void_p, ffi.c_char_p, ffi.c_char_p, nk_rect_t, ffi.c_uint32], ffi.c_int32)
_nk_end            = _lib.nk_end([ffi.c_void_p], Tupu)
_nk_window_find    = _lib.nk_window_find([ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_nk_window_get_bounds = _lib.nk_window_get_bounds([ffi.c_void_p], nk_rect_t)
_nk_window_get_position = _lib.nk_window_get_position([ffi.c_void_p], nk_vec2_t)
_nk_window_get_size    = _lib.nk_window_get_size([ffi.c_void_p], nk_vec2_t)
_nk_window_get_width   = _lib.nk_window_get_width([ffi.c_void_p], ffi.c_float)
_nk_window_get_height  = _lib.nk_window_get_height([ffi.c_void_p], ffi.c_float)
_nk_window_get_content_region = _lib.nk_window_get_content_region([ffi.c_void_p], nk_rect_t)
_nk_window_get_content_region_min = _lib.nk_window_get_content_region_min([ffi.c_void_p], nk_vec2_t)
_nk_window_get_content_region_max = _lib.nk_window_get_content_region_max([ffi.c_void_p], nk_vec2_t)
_nk_window_get_content_region_size = _lib.nk_window_get_content_region_size([ffi.c_void_p], nk_vec2_t)
_nk_window_get_canvas  = _lib.nk_window_get_canvas([ffi.c_void_p], ffi.c_void_p)
_nk_window_has_focus   = _lib.nk_window_has_focus([ffi.c_void_p], ffi.c_int32)
_nk_window_is_hovered  = _lib.nk_window_is_hovered([ffi.c_void_p], ffi.c_int32)
_nk_window_is_collapsed = _lib.nk_window_is_collapsed([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
_nk_window_is_closed   = _lib.nk_window_is_closed([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
_nk_window_is_hidden   = _lib.nk_window_is_hidden([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
_nk_window_is_active   = _lib.nk_window_is_active([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
_nk_window_set_bounds  = _lib.nk_window_set_bounds([ffi.c_void_p, ffi.c_char_p, nk_rect_t], Tupu)
_nk_window_set_position = _lib.nk_window_set_position([ffi.c_void_p, ffi.c_char_p, nk_vec2_t], Tupu)
_nk_window_set_size    = _lib.nk_window_set_size([ffi.c_void_p, ffi.c_char_p, nk_vec2_t], Tupu)
_nk_window_set_focus   = _lib.nk_window_set_focus([ffi.c_void_p, ffi.c_char_p], Tupu)
_nk_window_set_scroll  = _lib.nk_window_set_scroll([ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], Tupu)
_nk_window_close       = _lib.nk_window_close([ffi.c_void_p, ffi.c_char_p], Tupu)
_nk_window_collapse    = _lib.nk_window_collapse([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], Tupu)
_nk_window_show        = _lib.nk_window_show([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], Tupu)

# --- Layout ---
_nk_layout_row_dynamic    = _lib.nk_layout_row_dynamic([ffi.c_void_p, ffi.c_float, ffi.c_int32], Tupu)
_nk_layout_row_static     = _lib.nk_layout_row_static([ffi.c_void_p, ffi.c_float, ffi.c_int32, ffi.c_int32], Tupu)
_nk_layout_row_begin      = _lib.nk_layout_row_begin([ffi.c_void_p, ffi.c_int32, ffi.c_float, ffi.c_int32], Tupu)
_nk_layout_row_push       = _lib.nk_layout_row_push([ffi.c_void_p, ffi.c_float], Tupu)
_nk_layout_row_end        = _lib.nk_layout_row_end([ffi.c_void_p], Tupu)
_nk_layout_row            = _lib.nk_layout_row([ffi.c_void_p, ffi.c_int32, ffi.c_float, ffi.c_int32, ffi.c_void_p], Tupu)
_nk_layout_row_template_begin   = _lib.nk_layout_row_template_begin([ffi.c_void_p, ffi.c_float], Tupu)
_nk_layout_row_template_push_dynamic = _lib.nk_layout_row_template_push_dynamic([ffi.c_void_p], Tupu)
_nk_layout_row_template_push_variable = _lib.nk_layout_row_template_push_variable([ffi.c_void_p, ffi.c_float], Tupu)
_nk_layout_row_template_push_static  = _lib.nk_layout_row_template_push_static([ffi.c_void_p, ffi.c_float], Tupu)
_nk_layout_row_template_end   = _lib.nk_layout_row_template_end([ffi.c_void_p], Tupu)
_nk_layout_space_begin        = _lib.nk_layout_space_begin([ffi.c_void_p, ffi.c_int32, ffi.c_float, ffi.c_int32], Tupu)
_nk_layout_space_push         = _lib.nk_layout_space_push([ffi.c_void_p, nk_rect_t], Tupu)
_nk_layout_space_end          = _lib.nk_layout_space_end([ffi.c_void_p], Tupu)
_nk_layout_space_bounds       = _lib.nk_layout_space_bounds([ffi.c_void_p], nk_rect_t)
_nk_layout_widget_bounds      = _lib.nk_layout_widget_bounds([ffi.c_void_p], nk_rect_t)
_nk_layout_ratio_from_pixel   = _lib.nk_layout_ratio_from_pixel([ffi.c_void_p, ffi.c_float], ffi.c_float)
_nk_spacer                    = _lib.nk_spacer([ffi.c_void_p], Tupu)

# --- Group ---
_nk_group_begin        = _lib.nk_group_begin([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_group_begin_titled = _lib.nk_group_begin_titled([ffi.c_void_p, ffi.c_char_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_group_end          = _lib.nk_group_end([ffi.c_void_p], Tupu)
_nk_group_scrolled_begin = _lib.nk_group_scrolled_begin([ffi.c_void_p, ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_group_scrolled_end = _lib.nk_group_scrolled_end([ffi.c_void_p], Tupu)
_nk_group_get_scroll   = _lib.nk_group_get_scroll([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_group_set_scroll   = _lib.nk_group_set_scroll([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, ffi.c_uint32], Tupu)

# --- Tree ---
_nk_tree_push_hashed   = _lib.nk_tree_push_hashed([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_nk_tree_image_push_hashed = _lib.nk_tree_image_push_hashed([ffi.c_void_p, ffi.c_int32, ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_nk_tree_pop           = _lib.nk_tree_pop([ffi.c_void_p], Tupu)
_nk_tree_element_push_hashed = _lib.nk_tree_element_push_hashed([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_int32, ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_nk_tree_element_pop   = _lib.nk_tree_element_pop([ffi.c_void_p], Tupu)

# --- Widgets: Label / Text ---
_nk_text               = _lib.nk_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32], Tupu)
_nk_text_colored       = _lib.nk_text_colored([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32, nk_color_t], Tupu)
_nk_text_wrap          = _lib.nk_text_wrap([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], Tupu)
_nk_text_wrap_colored  = _lib.nk_text_wrap_colored([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, nk_color_t], Tupu)
_nk_label              = _lib.nk_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], Tupu)
_nk_label_colored      = _lib.nk_label_colored([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, nk_color_t], Tupu)
_nk_label_wrap         = _lib.nk_label_wrap([ffi.c_void_p, ffi.c_char_p], Tupu)
_nk_label_colored_wrap = _lib.nk_label_colored_wrap([ffi.c_void_p, ffi.c_char_p, nk_color_t], Tupu)

# --- Widgets: Button ---
_nk_button_text        = _lib.nk_button_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], ffi.c_int32)
_nk_button_label       = _lib.nk_button_label([ffi.c_void_p, ffi.c_char_p], ffi.c_int32)
_nk_button_color       = _lib.nk_button_color([ffi.c_void_p, nk_color_t], ffi.c_int32)
_nk_button_symbol      = _lib.nk_button_symbol([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_nk_button_symbol_label = _lib.nk_button_symbol_label([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_button_set_behavior = _lib.nk_button_set_behavior([ffi.c_void_p, ffi.c_int32], Tupu)
_nk_button_push_behavior = _lib.nk_button_push_behavior([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_nk_button_pop_behavior = _lib.nk_button_pop_behavior([ffi.c_void_p], ffi.c_int32)

# --- Widgets: Checkbox ---
_nk_check_label        = _lib.nk_check_label([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], ffi.c_int32)
_nk_check_flags_label  = _lib.nk_check_flags_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, ffi.c_uint32], ffi.c_uint32)
_nk_checkbox_label     = _lib.nk_checkbox_label([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
_nk_checkbox_flags_label = _lib.nk_checkbox_flags_label([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)

# --- Widgets: Radio ---
_nk_radio_label        = _lib.nk_radio_label([ffi.c_void_p, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
_nk_option_label       = _lib.nk_option_label([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], ffi.c_int32)

# --- Widgets: Selectable ---
_nk_selectable_label   = _lib.nk_selectable_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, ffi.c_void_p], ffi.c_int32)
_nk_selectable_text    = _lib.nk_selectable_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32, ffi.c_void_p], ffi.c_int32)
_nk_select_label       = _lib.nk_select_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, ffi.c_int32], ffi.c_int32)

# --- Widgets: Slider ---
_nk_slide_float        = _lib.nk_slide_float([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float], ffi.c_float)
_nk_slide_int          = _lib.nk_slide_int([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_nk_slider_float       = _lib.nk_slider_float([ffi.c_void_p, ffi.c_float, ffi.c_void_p, ffi.c_float, ffi.c_float], ffi.c_int32)
_nk_slider_int         = _lib.nk_slider_int([ffi.c_void_p, ffi.c_int32, ffi.c_void_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)

# --- Widgets: Knob ---
_nk_knob_float         = _lib.nk_knob_float([ffi.c_void_p, ffi.c_float, ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_int32, ffi.c_float], ffi.c_int32)
_nk_knob_int           = _lib.nk_knob_int([ffi.c_void_p, ffi.c_int32, ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32], ffi.c_int32)

# --- Widgets: Progress ---
_nk_progress           = _lib.nk_progress([ffi.c_void_p, ffi.c_void_p, ffi.c_uint64, ffi.c_int32], ffi.c_int32)
_nk_prog               = _lib.nk_prog([ffi.c_void_p, ffi.c_uint64, ffi.c_uint64, ffi.c_int32], ffi.c_uint64)

# --- Widgets: Color picker ---
_nk_color_picker       = _lib.nk_color_picker([ffi.c_void_p, ffi.c_void_p, ffi.c_int32], nk_color_t)
_nk_color_pick         = _lib.nk_color_pick([ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)

# --- Widgets: Property ---
_nk_property_int       = _lib.nk_property_int([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_float], Tupu)
_nk_property_float     = _lib.nk_property_float([ffi.c_void_p, ffi.c_char_p, ffi.c_float, ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float], Tupu)
_nk_property_double    = _lib.nk_property_double([ffi.c_void_p, ffi.c_char_p, ffi.c_double, ffi.c_void_p, ffi.c_double, ffi.c_double, ffi.c_float], Tupu)
_nk_propertyi          = _lib.nk_propertyi([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_float], ffi.c_int32)
_nk_propertyf          = _lib.nk_propertyf([ffi.c_void_p, ffi.c_char_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float], ffi.c_float)
_nk_propertyd          = _lib.nk_propertyd([ffi.c_void_p, ffi.c_char_p, ffi.c_double, ffi.c_double, ffi.c_double, ffi.c_double, ffi.c_float], ffi.c_double)

# --- Widgets: Edit ---
_nk_edit_string        = _lib.nk_edit_string([ffi.c_void_p, ffi.c_uint32, ffi.c_char_p, ffi.c_void_p, ffi.c_int32, ffi.c_void_p], ffi.c_uint32)
_nk_edit_string_zero_terminated = _lib.nk_edit_string_zero_terminated([ffi.c_void_p, ffi.c_uint32, ffi.c_char_p, ffi.c_int32, ffi.c_void_p], ffi.c_uint32)
_nk_edit_focus         = _lib.nk_edit_focus([ffi.c_void_p, ffi.c_uint32], Tupu)
_nk_edit_unfocus       = _lib.nk_edit_unfocus([ffi.c_void_p], Tupu)

# --- Widgets: Chart ---
_nk_chart_begin        = _lib.nk_chart_begin([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_float, ffi.c_float], ffi.c_int32)
_nk_chart_begin_colored = _lib.nk_chart_begin_colored([ffi.c_void_p, ffi.c_int32, nk_color_t, nk_color_t, ffi.c_int32, ffi.c_float, ffi.c_float], ffi.c_int32)
_nk_chart_add_slot     = _lib.nk_chart_add_slot([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_float, ffi.c_float], Tupu)
_nk_chart_add_slot_colored = _lib.nk_chart_add_slot_colored([ffi.c_void_p, ffi.c_int32, nk_color_t, nk_color_t, ffi.c_int32, ffi.c_float, ffi.c_float], Tupu)
_nk_chart_push         = _lib.nk_chart_push([ffi.c_void_p, ffi.c_float], ffi.c_uint32)
_nk_chart_push_slot    = _lib.nk_chart_push_slot([ffi.c_void_p, ffi.c_float, ffi.c_int32], ffi.c_uint32)
_nk_chart_end          = _lib.nk_chart_end([ffi.c_void_p], Tupu)
_nk_plot               = _lib.nk_plot([ffi.c_void_p, ffi.c_int32, ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)

# --- Combo ---
_nk_combo              = _lib.nk_combo([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_combo_begin_label  = _lib.nk_combo_begin_label([ffi.c_void_p, ffi.c_char_p, nk_vec2_t], ffi.c_int32)
_nk_combo_begin_text   = _lib.nk_combo_begin_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_combo_begin_color  = _lib.nk_combo_begin_color([ffi.c_void_p, nk_color_t, nk_vec2_t], ffi.c_int32)
_nk_combo_begin_symbol = _lib.nk_combo_begin_symbol([ffi.c_void_p, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_combo_begin_symbol_label = _lib.nk_combo_begin_symbol_label([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_combo_item_label   = _lib.nk_combo_item_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_combo_item_text    = _lib.nk_combo_item_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32], ffi.c_int32)
_nk_combo_item_symbol_label = _lib.nk_combo_item_symbol_label([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_combo_close        = _lib.nk_combo_close([ffi.c_void_p], Tupu)
_nk_combo_end          = _lib.nk_combo_end([ffi.c_void_p], Tupu)

# --- Contextual ---
_nk_contextual_begin   = _lib.nk_contextual_begin([ffi.c_void_p, ffi.c_uint32, nk_vec2_t, nk_rect_t], ffi.c_int32)
_nk_contextual_item_label = _lib.nk_contextual_item_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_contextual_item_text  = _lib.nk_contextual_item_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32], ffi.c_int32)
_nk_contextual_item_symbol_label = _lib.nk_contextual_item_symbol_label([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_contextual_close   = _lib.nk_contextual_close([ffi.c_void_p], Tupu)
_nk_contextual_end     = _lib.nk_contextual_end([ffi.c_void_p], Tupu)

# --- Tooltip ---
_nk_tooltip            = _lib.nk_tooltip([ffi.c_void_p, ffi.c_char_p], Tupu)
_nk_tooltip_begin      = _lib.nk_tooltip_begin([ffi.c_void_p, ffi.c_float], ffi.c_int32)
_nk_tooltip_end        = _lib.nk_tooltip_end([ffi.c_void_p], Tupu)

# --- Menubar ---
_nk_menubar_begin      = _lib.nk_menubar_begin([ffi.c_void_p], Tupu)
_nk_menubar_end        = _lib.nk_menubar_end([ffi.c_void_p], Tupu)
_nk_menu_begin_label   = _lib.nk_menu_begin_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, nk_vec2_t], ffi.c_int32)
_nk_menu_begin_text    = _lib.nk_menu_begin_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32, nk_vec2_t], ffi.c_int32)
_nk_menu_begin_symbol  = _lib.nk_menu_begin_symbol([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_menu_begin_symbol_label = _lib.nk_menu_begin_symbol_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32, ffi.c_int32, nk_vec2_t], ffi.c_int32)
_nk_menu_item_label    = _lib.nk_menu_item_label([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_menu_item_text     = _lib.nk_menu_item_text([ffi.c_void_p, ffi.c_char_p, ffi.c_int32, ffi.c_uint32], ffi.c_int32)
_nk_menu_item_symbol_label = _lib.nk_menu_item_symbol_label([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32], ffi.c_int32)
_nk_menu_close         = _lib.nk_menu_close([ffi.c_void_p], Tupu)
_nk_menu_end           = _lib.nk_menu_end([ffi.c_void_p], Tupu)

# --- Popup ---
_nk_popup_begin        = _lib.nk_popup_begin([ffi.c_void_p, ffi.c_int32, ffi.c_char_p, ffi.c_uint32, nk_rect_t], ffi.c_int32)
_nk_popup_close        = _lib.nk_popup_close([ffi.c_void_p], Tupu)
_nk_popup_end          = _lib.nk_popup_end([ffi.c_void_p], Tupu)
_nk_popup_get_scroll   = _lib.nk_popup_get_scroll([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_popup_set_scroll   = _lib.nk_popup_set_scroll([ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], Tupu)

# --- Style ---
_nk_style_push_font          = _lib.nk_style_push_font([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_nk_style_pop_font           = _lib.nk_style_pop_font([ffi.c_void_p], ffi.c_int32)
_nk_style_push_float         = _lib.nk_style_push_float([ffi.c_void_p, ffi.c_void_p, ffi.c_float], ffi.c_int32)
_nk_style_pop_float          = _lib.nk_style_pop_float([ffi.c_void_p], ffi.c_int32)
_nk_style_push_vec2          = _lib.nk_style_push_vec2([ffi.c_void_p, ffi.c_void_p, nk_vec2_t], ffi.c_int32)
_nk_style_pop_vec2           = _lib.nk_style_pop_vec2([ffi.c_void_p], ffi.c_int32)
_nk_style_push_flags         = _lib.nk_style_push_flags([ffi.c_void_p, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_nk_style_pop_flags          = _lib.nk_style_pop_flags([ffi.c_void_p], ffi.c_int32)
_nk_style_push_color         = _lib.nk_style_push_color([ffi.c_void_p, ffi.c_void_p, nk_color_t], ffi.c_int32)
_nk_style_pop_color          = _lib.nk_style_pop_color([ffi.c_void_p], ffi.c_int32)
_nk_style_set_font           = _lib.nk_style_set_font([ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_style_default            = _lib.nk_style_default([ffi.c_void_p], Tupu)
_nk_style_from_table         = _lib.nk_style_from_table([ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_style_load_all_cursors   = _lib.nk_style_load_all_cursors([ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_style_get_color_by_name  = _lib.nk_style_get_color_by_name([ffi.c_int32], ffi.c_char_p)
_nk_style_item_color         = _lib.nk_style_item_color([nk_color_t], ffi.c_void_p)
_nk_style_item_hide          = _lib.nk_style_item_hide([], ffi.c_void_p)

# --- Canvas / draw list ---
_nk_fill_rect              = _lib.nk_fill_rect([ffi.c_void_p, nk_rect_t, ffi.c_float, nk_color_t], Tupu)
_nk_fill_rect_multi_color  = _lib.nk_fill_rect_multi_color([ffi.c_void_p, nk_rect_t, nk_color_t, nk_color_t, nk_color_t, nk_color_t], Tupu)
_nk_fill_circle            = _lib.nk_fill_circle([ffi.c_void_p, nk_rect_t, nk_color_t], Tupu)
_nk_fill_arc               = _lib.nk_fill_arc([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_fill_triangle          = _lib.nk_fill_triangle([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_fill_polygon           = _lib.nk_fill_polygon([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, nk_color_t], Tupu)
_nk_stroke_line            = _lib.nk_stroke_line([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_curve           = _lib.nk_stroke_curve([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_rect            = _lib.nk_stroke_rect([ffi.c_void_p, nk_rect_t, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_circle          = _lib.nk_stroke_circle([ffi.c_void_p, nk_rect_t, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_arc             = _lib.nk_stroke_arc([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_triangle        = _lib.nk_stroke_triangle([ffi.c_void_p, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_polyline        = _lib.nk_stroke_polyline([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_float, nk_color_t], Tupu)
_nk_stroke_polygon         = _lib.nk_stroke_polygon([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_float, nk_color_t], Tupu)
_nk_draw_image             = _lib.nk_draw_image([ffi.c_void_p, nk_rect_t, ffi.c_void_p, nk_color_t], Tupu)
_nk_draw_text              = _lib.nk_draw_text([ffi.c_void_p, nk_rect_t, ffi.c_char_p, ffi.c_int32, ffi.c_void_p, nk_color_t, nk_color_t], Tupu)
_nk_push_scissor           = _lib.nk_push_scissor([ffi.c_void_p, nk_rect_t], Tupu)

# --- Command iteration ---
_nk__begin             = _lib.nk__begin([ffi.c_void_p], ffi.c_void_p)
_nk__next              = _lib.nk__next([ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)

# --- Font baking ---
_nk_font_atlas_init_default = _lib.nk_font_atlas_init_default([ffi.c_void_p], Tupu)
_nk_font_atlas_begin    = _lib.nk_font_atlas_begin([ffi.c_void_p], Tupu)
_nk_font_atlas_add_default = _lib.nk_font_atlas_add_default([ffi.c_void_p, ffi.c_float, ffi.c_void_p], ffi.c_void_p)
_nk_font_atlas_add_from_file = _lib.nk_font_atlas_add_from_file([ffi.c_void_p, ffi.c_char_p, ffi.c_float, ffi.c_void_p], ffi.c_void_p)
_nk_font_atlas_bake     = _lib.nk_font_atlas_bake([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_void_p)
_nk_font_atlas_end      = _lib.nk_font_atlas_end([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_nk_font_atlas_cleanup  = _lib.nk_font_atlas_cleanup([ffi.c_void_p], Tupu)
_nk_font_atlas_clear    = _lib.nk_font_atlas_clear([ffi.c_void_p], Tupu)
_nk_font_find_glyph     = _lib.swalang_nk_font_find_glyph([ffi.c_void_p, ffi.c_uint32], ffi.c_void_p)
_nk_font_user_font      = _lib.swalang_nk_font_user_font([ffi.c_void_p], ffi.c_void_p)
_nk_glyph_info          = _lib.swalang_nk_glyph_info([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

# --- Utility ---
_nk_image_id            = _lib.nk_image_id([ffi.c_int32], ffi.c_void_p)
_nk_image_ptr           = _lib.nk_image_ptr([ffi.c_void_p], ffi.c_void_p)
_nk_image_is_subimage   = _lib.nk_image_is_subimage([ffi.c_void_p], ffi.c_int32)
_nk_subimage_id         = _lib.nk_subimage_id([ffi.c_int32, ffi.c_uint16, ffi.c_uint16, ffi.c_void_p], ffi.c_void_p)
_nk_subimage_ptr        = _lib.nk_subimage_ptr([ffi.c_void_p, ffi.c_uint16, ffi.c_uint16, ffi.c_void_p], ffi.c_void_p)
_nk_murmur_hash         = _lib.nk_murmur_hash([ffi.c_void_p, ffi.c_int32, ffi.c_uint32], ffi.c_uint32)
_nk_strmatch_fuzzy_text = _lib.nk_strmatch_fuzzy_text([ffi.c_char_p, ffi.c_int32, ffi.c_char_p, ffi.c_void_p], ffi.c_int32)
_nk_utf_decode          = _lib.nk_utf_decode([ffi.c_char_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_nk_utf_encode          = _lib.nk_utf_encode([ffi.c_uint32, ffi.c_char_p, ffi.c_int32], ffi.c_int32)
_nk_utf_len             = _lib.nk_utf_len([ffi.c_char_p, ffi.c_int32], ffi.c_int32)

# ==============================================================================
#  Color helper class
# ==============================================================================

ainisha Color:
    """
    Immutable RGBA color.

    Usage:
        c = Color(255, 128, 0)
        c = Color(255, 128, 0, 200)
        c = Color.hex("#FF8800")
        c = Color.hsv(0.1, 0.8, 1.0)
        buf = c.to_buf()    # 4-byte nk_color buffer — ffi.free() when done
    """
    fafanua __anza__(nafsi, r, g, b, a=255):
        nafsi.r = r & 0xFF
        nafsi.g = g & 0xFF
        nafsi.b = b & 0xFF
        nafsi.a = a & 0xFF

    @mbinu_tuli
    fafanua hex(s):
        s = s.lstrip("#")
        ikiwa urefu(s) == 6:
            r = nambakamili(s[0:2], 16); g = nambakamili(s[2:4], 16); b = nambakamili(s[4:6], 16)
            rudisha Color(r, g, b)
        r = nambakamili(s[0:2], 16); g = nambakamili(s[2:4], 16)
        b = nambakamili(s[4:6], 16); a = nambakamili(s[6:8], 16)
        rudisha Color(r, g, b, a)

    @mbinu_tuli
    fafanua u32(v):
        """From packed 0xAARRGGBB."""
        a = (v >> 24) & 0xFF; r = (v >> 16) & 0xFF
        g = (v >> 8)  & 0xFF; b = v & 0xFF
        rudisha Color(r, g, b, a)

    @mbinu_tuli
    fafanua hsv(h, s, v, a=1.0):
        """h,s,v,a in [0..1]."""
        ikiwa s == 0:
            i = nambakamili(v * 255)
            rudisha Color(i, i, i, nambakamili(a * 255))
        i  = nambakamili(h * 6)
        f  = h * 6 - i
        p  = v * (1 - s)
        q  = v * (1 - f * s)
        t  = v * (1 - (1 - f) * s)
        i  = i % 6
        ikiwa i == 0:   rv, gv, bv = v, t, p
        ikiwaingine i == 1: rv, gv, bv = q, v, p
        ikiwaingine i == 2: rv, gv, bv = p, v, t
        ikiwaingine i == 3: rv, gv, bv = p, q, v
        ikiwaingine i == 4: rv, gv, bv = t, p, v
        ingine:        rv, gv, bv = v, p, q
        rudisha Color(nambakamili(rv*255), nambakamili(gv*255), nambakamili(bv*255), nambakamili(a*255))

    fafanua to_buf(nafsi):
        """Return a 4-byte nk_color buffer. Caller must ffi.free()."""
        rudisha make_color_buf(nafsi.r, nafsi.g, nafsi.b, nafsi.a)

    fafanua with_alpha(nafsi, a):
        rudisha Color(nafsi.r, nafsi.g, nafsi.b, a)

    fafanua __uwakilishi__(nafsi):
        rudisha format_str("Color({nafsi.r},{nafsi.g},{nafsi.b},{nafsi.a})")

# Common colors
WHITE   = Color(255, 255, 255)
BLACK   = Color(0,   0,   0)
RED     = Color(255, 0,   0)
GREEN   = Color(0,   255, 0)
BLUE    = Color(0,   0,   255)
YELLOW  = Color(255, 255, 0)
CYAN    = Color(0,   255, 255)
MAGENTA = Color(255, 0,   255)
GREY    = Color(128, 128, 128)
ORANGE  = Color(255, 165, 0)
TRANSPARENT = Color(0, 0, 0, 0)

# ==============================================================================
#  UserFont (stub / SDL2_ttf integration point)
# ==============================================================================

ainisha UserFont:
    """
    Wraps nk_user_font.  For basic use, the default baked font is recommended.
    This class lets you supply custom font metrics via callbacks if needed.

    Layout of nk_user_font (64-bit):
        userdata (nk_handle = void*)  @ 0   (8 bytes)
        height   (float)              @ 8   (4 bytes)
        padding                       @ 12  (4 bytes)
        width    (function pointer)   @ 16  (8 bytes)
        query    (function pointer)   @ 24  (8 bytes)  [if NK_INCLUDE_VERTEX_BUFFER_OUTPUT]
        texture  (nk_handle = void*)  @ 32  (8 bytes)  [if NK_INCLUDE_VERTEX_BUFFER_OUTPUT]
    """
    _SZ = 64   # generous padding

    fafanua __anza__(nafsi, height=13.0, width_fn=Tupu, query_fn=Tupu, texture_ptr=Tupu):
        nafsi._buf       = ffi.malloc(nafsi._SZ)
        nafsi._width_cb  = Tupu
        nafsi._query_cb  = Tupu

        # Zero the buffer
        kwa i katika pengo(nafsi._SZ):
            _w8(nafsi._buf, i, 0)

        # userdata = NULL
        _w64(nafsi._buf, 0, 0)
        # height
        _wf(nafsi._buf, 8, height)

        ikiwa width_fn ni sio Tupu:
            cb = ffi.callback(width_fn, ffi.c_float, [ffi.c_void_p, ffi.c_float, ffi.c_char_p, ffi.c_int32])
            nafsi._width_cb = cb
            # write function pointer at offset 16
            _w64(nafsi._buf, 16, ffi.addressof(cb))

        ikiwa query_fn ni sio Tupu:
            cb2 = ffi.callback(query_fn, Tupu, [ffi.c_void_p, ffi.c_float, ffi.c_void_p, ffi.c_uint32, ffi.c_void_p])
            nafsi._query_cb = cb2
            _w64(nafsi._buf, 24, ffi.addressof(cb2))

        ikiwa texture_ptr ni sio Tupu:
            _w64(nafsi._buf, 32, texture_ptr)

    @sifa
    fafanua ptr(nafsi):
        rudisha nafsi._buf

    fafanua free(nafsi):
        ikiwa nafsi._buf:
            ffi.free(nafsi._buf)
            nafsi._buf = Tupu

# ==============================================================================
#  FontAtlas class
# ==============================================================================

ainisha FontAtlas:
    """
    Bakes fonts into a texture atlas.

    Usage:
        atlas = FontAtlas()
        atlas.begin()
        default_font = atlas.add_default(13.0)
        # optional:
        # my_font = atlas.add_from_file("arial.ttf", 16.0)
        image_bytes, w, h = atlas.bake()

        # Upload image_bytes to your renderer texture here
        # e.g. with SDL2:
        #   tex = Texture(renderer, SDL_PIXELFORMAT_RGBA8888,
        #                 SDL_TEXTUREACCESS_STATIC, w, h)
        #   tex.update(None, image_bytes, w * 4)

        atlas.end(texture_handle)   # pass your texture id/pointer
        ctx.set_font(default_font)
        # later at shutdown:
        atlas.clear()
    """
    _SZ_ATLAS = 512 * 1024   # 512 KB for nk_font_atlas struct

    fafanua __anza__(nafsi):
        nafsi._buf     = ffi.malloc(nafsi._SZ_ATLAS)
        nafsi._default_font = Tupu
        _nk_font_atlas_init_default(nafsi._buf)

    fafanua begin(nafsi):
        _nk_font_atlas_begin(nafsi._buf)

    fafanua add_default(nafsi, height=13.0):
        """Add the built-in default font at given pixel height."""
        ptr = _nk_font_atlas_add_default(nafsi._buf, nambadesimali(height), ffi.c_void_p(0))
        f   = _FontHandle(ptr)
        nafsi._default_font = f
        rudisha f

    fafanua add_from_file(nafsi, path, height=16.0):
        """Add a TrueType font from a file path."""
        ptr = _nk_font_atlas_add_from_file(nafsi._buf, _enc(path), nambadesimali(height), ffi.c_void_p(0))
        rudisha _FontHandle(ptr)

    fafanua bake(nafsi, fmt=NK_RGBA):
        """
        Bake all added fonts into a pixel buffer.
        Returns (raw_bytes, width, height).
        """
        wb  = ffi.malloc(4)
        hb  = ffi.malloc(4)
        jaribu:
            img_ptr = _nk_font_atlas_bake(nafsi._buf, wb, hb, fmt)
            w = read_int_buf(wb)
            h = read_int_buf(hb)
            raw = ffi.buffer_to_bytes(img_ptr, w * h * 4)
            rudisha (raw, w, h)
        isipokuwa Exception:
            pita
        mwishowe:
            ffi.free(wb)
            ffi.free(hb)

    fafanua end(nafsi, texture_handle_int):
        """
        Finalise the atlas.  texture_handle_int: integer ID of your GPU texture
        (e.g. OpenGL texture object, or SDL2 texture pointer cast to int).
        """
        # nk_handle is a union { void *ptr; int id; }
        # Simplest: pass as void* = texture_handle_int
        handle = ffi.malloc(8)
        _w64(handle, 0, texture_handle_int)
        jaribu:
            _nk_font_atlas_end(nafsi._buf, handle, ffi.c_void_p(0))
        mwishowe:
            ffi.free(handle)
    fafanua cleanup(nafsi):
        _nk_font_atlas_cleanup(nafsi._buf)

    fafanua clear(nafsi):
        _nk_font_atlas_clear(nafsi._buf)
        ikiwa nafsi._buf:
            ffi.free(nafsi._buf)
            nafsi._buf = Tupu

ainisha _FontHandle:
    """Internal wrapper around a nk_font* pointer."""
    fafanua __anza__(nafsi, ptr):
        nafsi._ptr = ptr

    @sifa
    fafanua user_font_ptr(nafsi):
        """Returns the nk_user_font* embedded in this nk_font."""
        rudisha _nk_font_user_font(nafsi._ptr)

    @sifa
    fafanua ptr(nafsi):
        rudisha nafsi._ptr

# ==============================================================================
#  Canvas (nk_command_buffer wrapper)
# ==============================================================================

ainisha Canvas:
    """
    Direct drawing onto a window's command buffer.

    Usage (inside a begin/end block):
        if ctx.begin("win", ...):
            canvas = ctx.get_canvas()
            canvas.fill_rect(10, 10, 100, 50, 0, Color(255,0,0))
            canvas.stroke_circle(200, 200, 40, 40, 2, Color(0,255,0))
            canvas.stroke_line(0,0,100,100, 1, Color.hex("#FFFFFF"))
        ctx.end()
    """
    fafanua __anza__(nafsi, ptr):
        nafsi.ptr = ptr

    fafanua _cbuf(nafsi, color):
        rudisha color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)

    fafanua push_scissor(nafsi, x, y, w, h):
        buf = make_rect_buf(x, y, w, h)
        _nk_push_scissor(nafsi.ptr, buf)

    fafanua fill_rect(nafsi, x, y, w, h, rounding, color):
        rb  = make_rect_buf(x, y, w, h)
        cb  = nafsi._cbuf(color)
        _nk_fill_rect(nafsi.ptr, rb, nambadesimali(rounding), cb)
    fafanua fill_rect_multicolor(nafsi, x, y, w, h, top_left, top_right, bottom_right, bottom_left):
        rb  = make_rect_buf(x, y, w, h)
        tl  = nafsi._cbuf(top_left)
        tr  = nafsi._cbuf(top_right)
        br  = nafsi._cbuf(bottom_right)
        bl  = nafsi._cbuf(bottom_left)
        _nk_fill_rect_multi_color(nafsi.ptr, rb, tl, tr, br, bl)
    fafanua fill_circle(nafsi, x, y, w, h, color):
        rb = make_rect_buf(x, y, w, h)
        cb = nafsi._cbuf(color)
        _nk_fill_circle(nafsi.ptr, rb, cb)
    fafanua fill_arc(nafsi, cx, cy, radius, a_min, a_max, color):
        cb = nafsi._cbuf(color)
        _nk_fill_arc(nafsi.ptr, nambadesimali(cx), nambadesimali(cy), nambadesimali(radius), nambadesimali(a_min), nambadesimali(a_max), cb)
    fafanua fill_triangle(nafsi, x0, y0, x1, y1, x2, y2, color):
        cb = nafsi._cbuf(color)
        _nk_fill_triangle(nafsi.ptr, nambadesimali(x0), nambadesimali(y0), nambadesimali(x1), nambadesimali(y1), nambadesimali(x2), nambadesimali(y2), cb)
    fafanua stroke_line(nafsi, x0, y0, x1, y1, thickness, color):
        cb = nafsi._cbuf(color)
        _nk_stroke_line(nafsi.ptr, nambadesimali(x0), nambadesimali(y0), nambadesimali(x1), nambadesimali(y1), nambadesimali(thickness), cb)
    fafanua stroke_curve(nafsi, ax, ay, ctrl0x, ctrl0y, ctrl1x, ctrl1y, bx, by, thickness, color):
        cb = nafsi._cbuf(color)
        _nk_stroke_curve(nafsi.ptr, nambadesimali(ax), nambadesimali(ay), nambadesimali(ctrl0x), nambadesimali(ctrl0y), nambadesimali(ctrl1x), nambadesimali(ctrl1y), nambadesimali(bx), nambadesimali(by), nambadesimali(thickness), cb)
    fafanua stroke_rect(nafsi, x, y, w, h, rounding, thickness, color):
        rb = make_rect_buf(x, y, w, h)
        cb = nafsi._cbuf(color)
        _nk_stroke_rect(nafsi.ptr, rb, nambadesimali(rounding), nambadesimali(thickness), cb)
    fafanua stroke_circle(nafsi, x, y, w, h, thickness, color):
        rb = make_rect_buf(x, y, w, h)
        cb = nafsi._cbuf(color)
        _nk_stroke_circle(nafsi.ptr, rb, nambadesimali(thickness), cb)
    fafanua stroke_arc(nafsi, cx, cy, radius, a_min, a_max, thickness, color):
        cb = nafsi._cbuf(color)
        _nk_stroke_arc(nafsi.ptr, nambadesimali(cx), nambadesimali(cy), nambadesimali(radius), nambadesimali(a_min), nambadesimali(a_max), nambadesimali(thickness), cb)
    fafanua stroke_triangle(nafsi, x0, y0, x1, y1, x2, y2, thickness, color):
        cb = nafsi._cbuf(color)
        _nk_stroke_triangle(nafsi.ptr, nambadesimali(x0), nambadesimali(y0), nambadesimali(x1), nambadesimali(y1), nambadesimali(x2), nambadesimali(y2), nambadesimali(thickness), cb)
    fafanua stroke_polyline(nafsi, points, thickness, color):
        """points: list of (x,y) float tuples."""
        n   = urefu(points)
        buf = ffi.malloc(n * 8)
        cb  = nafsi._cbuf(color)
        jaribu:
            kwa i katika pengo(n):
                _wf(buf, i*8,   points[i][0])
                _wf(buf, i*8+4, points[i][1])
            _nk_stroke_polyline(nafsi.ptr, buf, n, nambadesimali(thickness), cb)
        mwishowe:
            ffi.free(buf)
    fafanua stroke_polygon(nafsi, points, thickness, color):
        n   = urefu(points)
        buf = ffi.malloc(n * 8)
        cb  = nafsi._cbuf(color)
        jaribu:
            kwa i katika pengo(n):
                _wf(buf, i*8,   points[i][0])
                _wf(buf, i*8+4, points[i][1])
            _nk_stroke_polygon(nafsi.ptr, buf, n, nambadesimali(thickness), cb)
        mwishowe:
            ffi.free(buf)
    fafanua draw_image(nafsi, x, y, w, h, image_ptr, tint_color=Tupu):
        rb  = make_rect_buf(x, y, w, h)
        col = tint_color ikiwa tint_color ingine WHITE
        cb  = nafsi._cbuf(col)
        _nk_draw_image(nafsi.ptr, rb, image_ptr, cb)
    fafanua draw_text(nafsi, x, y, w, h, text, font_ptr, bg_color, fg_color):
        rb  = make_rect_buf(x, y, w, h)
        bgb = nafsi._cbuf(bg_color)
        fgb = nafsi._cbuf(fg_color)
        raw = _enc(text)
        _nk_draw_text(nafsi.ptr, rb, raw, urefu(raw), font_ptr, bgb, fgb)
# ==============================================================================
#  Context class (main API)
# ==============================================================================

ainisha Context:
    """
    Central Nuklear context.

    Usage:
        ctx = Context()
        ctx.init()                  # uses nk_init_fixed with internal memory pool

        # Main loop:
        ctx.input_begin()
        # feed events...
        ctx.input_end()

        if ctx.begin("Demo", 50, 50, 400, 300,
                     NK_WINDOW_BORDER | NK_WINDOW_TITLE | NK_WINDOW_MOVABLE):
            ctx.layout_row_dynamic(30, 2)
            if ctx.button_label("Click me!"):
                print("clicked!")
            ctx.label("Hello Nuklear", NK_TEXT_LEFT)
        ctx.end()

        renderer.render(ctx)        # NuklearSDLRenderer
        ctx.clear()
    """
    fafanua __anza__(nafsi):
        nafsi._ctx_buf  = ffi.malloc(_CTX_SIZE)
        nafsi._pool_buf = ffi.malloc(_POOL_SIZE)
        nafsi._freed    = Uongo
        nafsi._font     = Tupu
        nafsi._edit_bufs = {}   # name → (buf, len_buf, capacity)

        # Zero context buffer
        kwa i katika pengo(_CTX_SIZE):
            _w8(nafsi._ctx_buf, i, 0)

    fafanua init(nafsi, font_ptr=Tupu):
        """
        Initialise the context with a fixed memory pool.
        font_ptr: nk_user_font* (from UserFont.ptr or FontAtlas result).
                  Pass None to use a null font (layout only, no text).
        """
        fp  = font_ptr ikiwa font_ptr ni sio Tupu ingine ffi.c_void_p(0)
        ret = _nk_init_fixed(nafsi._ctx_buf, nafsi._pool_buf, _POOL_SIZE, fp)
        ikiwa ret == 0:
            ibua KosaLaWakatiWaUendeshaji("nk_init_fixed failed — pool may be too small")
        nafsi._font = font_ptr

    fafanua set_font(nafsi, font_handle_or_ptr):
        """Set the active font. Pass a _FontHandle or a raw nk_user_font* pointer."""
        ikiwa ni_sampuli(font_handle_or_ptr, _FontHandle):
            ptr = font_handle_or_ptr.user_font_ptr
        ingine:
            ptr = font_handle_or_ptr
        _nk_style_set_font(nafsi._ctx_buf, ptr)
        nafsi._font = ptr

    # --- Input ---
    fafanua input_begin(nafsi):              _nk_input_begin(nafsi._ctx_buf)
    fafanua input_end(nafsi):                _nk_input_end(nafsi._ctx_buf)
    fafanua input_motion(nafsi, x, y):       _nk_input_motion(nafsi._ctx_buf, x, y)
    fafanua input_key(nafsi, key, down):
        _nk_input_key(nafsi._ctx_buf, key, 1 ikiwa down ingine 0)
    fafanua input_button(nafsi, btn, x, y, down):
        _nk_input_button(nafsi._ctx_buf, btn, x, y, 1 ikiwa down ingine 0)
    fafanua input_scroll(nafsi, sx, sy):
        v = make_vec2_buf(sx, sy)
        _nk_input_scroll(nafsi._ctx_buf, v)
    fafanua input_char(nafsi, ch):
        _nk_input_char(nafsi._ctx_buf, ord(ch) ikiwa ni_sampuli(ch, maneno) ingine ch)
    fafanua input_unicode(nafsi, codepoint):
        _nk_input_unicode(nafsi._ctx_buf, codepoint)
    fafanua input_is_key_pressed(nafsi, key):
        rudisha _nk_input_is_key_pressed(nafsi._ctx_buf, key) != 0
    fafanua input_is_key_released(nafsi, key):
        rudisha _nk_input_is_key_released(nafsi._ctx_buf, key) != 0
    fafanua input_is_key_down(nafsi, key):
        rudisha _nk_input_is_key_down(nafsi._ctx_buf, key) != 0
    fafanua input_is_mouse_hovering_rect(nafsi, x, y, w, h):
        rb = make_rect_buf(x, y, w, h)
        rudisha _nk_input_is_mouse_hovering_rect(nafsi._ctx_buf, rb) != 0
    fafanua handle_event(nafsi, event):
        """
        Processes a single SDL2 event and updates the Nuklear input state.
        Lazily creates an internal NuklearSDLInput bridge.
        """
        ikiwa sio ina_sifa(nafsi, "_event_bridge"):
            nafsi._event_bridge = NuklearSDLInput(nafsi)
        nafsi._event_bridge.feed(event)
        
        # If this is the last event and we are about to end input, 
        # apply any accumulated scroll data.
        ikiwa event.type == 0x403: # SDL_MOUSEWHEEL
            nafsi.input_scroll(nafsi._event_bridge._scroll_x, nafsi._event_bridge._scroll_y)

    # --- Window lifecycle ---
    fafanua begin(nafsi, title, x, y, w, h, flags=NK_WINDOW_BORDER | NK_WINDOW_TITLE | NK_WINDOW_MOVABLE):
        rb = make_rect_buf(x, y, w, h)
        rudisha _nk_begin(nafsi._ctx_buf, _enc(title), rb, flags) != 0

    fafanua begin_titled(nafsi, name, title, x, y, w, h, flags=NK_WINDOW_BORDER | NK_WINDOW_TITLE | NK_WINDOW_MOVABLE):
        rb = make_rect_buf(x, y, w, h)
        rudisha _nk_begin_titled(nafsi._ctx_buf, _enc(name), _enc(title), rb, flags) != 0
    fafanua end(nafsi):                      _nk_end(nafsi._ctx_buf)

    fafanua window_is_hovered(nafsi):        rudisha _nk_window_is_hovered(nafsi._ctx_buf) != 0
    fafanua window_has_focus(nafsi):         rudisha _nk_window_has_focus(nafsi._ctx_buf) != 0
    fafanua window_is_collapsed(nafsi, name): rudisha _nk_window_is_collapsed(nafsi._ctx_buf, _enc(name)) != 0
    fafanua window_is_closed(nafsi, name):   rudisha _nk_window_is_closed(nafsi._ctx_buf, _enc(name)) != 0
    fafanua window_is_hidden(nafsi, name):   rudisha _nk_window_is_hidden(nafsi._ctx_buf, _enc(name)) != 0
    fafanua window_is_active(nafsi, name):   rudisha _nk_window_is_active(nafsi._ctx_buf, _enc(name)) != 0
    fafanua window_close(nafsi, name):       _nk_window_close(nafsi._ctx_buf, _enc(name))
    fafanua window_collapse(nafsi, name, state): _nk_window_collapse(nafsi._ctx_buf, _enc(name), state)
    fafanua window_show(nafsi, name, state): _nk_window_show(nafsi._ctx_buf, _enc(name), state)
    fafanua window_set_focus(nafsi, name):   _nk_window_set_focus(nafsi._ctx_buf, _enc(name))
    fafanua window_set_scroll(nafsi, x, y):  _nk_window_set_scroll(nafsi._ctx_buf, x, y)

    fafanua window_get_width(nafsi):         rudisha _nk_window_get_width(nafsi._ctx_buf)
    fafanua window_get_height(nafsi):        rudisha _nk_window_get_height(nafsi._ctx_buf)

    fafanua get_canvas(nafsi):
        ptr = _nk_window_get_canvas(nafsi._ctx_buf)
        rudisha Canvas(ptr)

    # --- Layout ---
    fafanua layout_row_dynamic(nafsi, height, cols):
        _nk_layout_row_dynamic(nafsi._ctx_buf, nambadesimali(height), cols)

    fafanua layout_row_static(nafsi, height, item_width, cols):
        _nk_layout_row_static(nafsi._ctx_buf, nambadesimali(height), nambadesimali(item_width), cols)

    fafanua layout_row_begin(nafsi, fmt, height, cols):
        _nk_layout_row_begin(nafsi._ctx_buf, fmt, nambadesimali(height), cols)

    fafanua layout_row_push(nafsi, ratio_or_width):
        _nk_layout_row_push(nafsi._ctx_buf, nambadesimali(ratio_or_width))

    fafanua layout_row_end(nafsi):           _nk_layout_row_end(nafsi._ctx_buf)

    fafanua layout_row(nafsi, fmt, height, ratios):
        """ratios: list of floats (ratios for NK_DYNAMIC, widths for NK_STATIC)."""
        n   = urefu(ratios)
        buf = ffi.malloc(n * 4)
        jaribu:
            kwa i katika pengo(n):
                _wf(buf, i*4, ratios[i])
            _nk_layout_row(nafsi._ctx_buf, fmt, nambadesimali(height), n, buf)
        mwishowe:
            ffi.free(buf)
    fafanua layout_row_template_begin(nafsi, height):
        _nk_layout_row_template_begin(nafsi._ctx_buf, nambadesimali(height))

    fafanua layout_row_template_push_dynamic(nafsi):
        _nk_layout_row_template_push_dynamic(nafsi._ctx_buf)

    fafanua layout_row_template_push_variable(nafsi, min_width):
        _nk_layout_row_template_push_variable(nafsi._ctx_buf, nambadesimali(min_width))

    fafanua layout_row_template_push_static(nafsi, width):
        _nk_layout_row_template_push_static(nafsi._ctx_buf, nambadesimali(width))

    fafanua layout_row_template_end(nafsi):
        _nk_layout_row_template_end(nafsi._ctx_buf)

    fafanua layout_space_begin(nafsi, fmt, height, widget_count):
        _nk_layout_space_begin(nafsi._ctx_buf, fmt, nambadesimali(height), widget_count)

    fafanua layout_space_push(nafsi, x, y, w, h):
        rb = make_rect_buf(x, y, w, h)
        _nk_layout_space_push(nafsi._ctx_buf, rb)
    fafanua layout_space_end(nafsi):         _nk_layout_space_end(nafsi._ctx_buf)
    fafanua spacer(nafsi):                   _nk_spacer(nafsi._ctx_buf)
    fafanua layout_ratio_from_pixel(nafsi, pixel_width):
        rudisha _nk_layout_ratio_from_pixel(nafsi._ctx_buf, nambadesimali(pixel_width))

    # --- Widgets: Label / Text ---
    fafanua label(nafsi, text, align=NK_TEXT_LEFT):
        _nk_label(nafsi._ctx_buf, _enc(text), align)

    fafanua label_colored(nafsi, text, align, color):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        _nk_label_colored(nafsi._ctx_buf, _enc(text), align, cb)
    fafanua label_wrap(nafsi, text):
        _nk_label_wrap(nafsi._ctx_buf, _enc(text))

    fafanua label_colored_wrap(nafsi, text, color):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        _nk_label_colored_wrap(nafsi._ctx_buf, _enc(text), cb)
    fafanua text(nafsi, text, align=NK_TEXT_LEFT):
        raw = _enc(text)
        _nk_text(nafsi._ctx_buf, raw, urefu(raw), align)

    fafanua text_wrap(nafsi, text):
        raw = _enc(text)
        _nk_text_wrap(nafsi._ctx_buf, raw, urefu(raw))

    # --- Widgets: Button ---
    fafanua button_label(nafsi, text):
        rudisha _nk_button_label(nafsi._ctx_buf, _enc(text)) != 0

    fafanua button_text(nafsi, text):
        raw = _enc(text)
        rudisha _nk_button_text(nafsi._ctx_buf, raw, urefu(raw)) != 0

    fafanua button_color(nafsi, color):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        rudisha _nk_button_color(nafsi._ctx_buf, cb) != 0
    fafanua button_symbol(nafsi, symbol):
        rudisha _nk_button_symbol(nafsi._ctx_buf, symbol) != 0

    fafanua button_symbol_label(nafsi, symbol, text, align=NK_TEXT_LEFT):
        rudisha _nk_button_symbol_label(nafsi._ctx_buf, symbol, _enc(text), align) != 0

    fafanua button_set_behavior(nafsi, behavior):
        _nk_button_set_behavior(nafsi._ctx_buf, behavior)

    # --- Widgets: Checkbox ---
    fafanua check_label(nafsi, text, active):
        rudisha _nk_check_label(nafsi._ctx_buf, _enc(text), 1 ikiwa active ingine 0) != 0

    fafanua checkbox_label(nafsi, text, active_ref):
        """active_ref: [bool] list — modified in place."""
        ib = make_int_buf(1 ikiwa active_ref[0] ingine 0)
        jaribu:
            changed = _nk_checkbox_label(nafsi._ctx_buf, _enc(text), ib) != 0
            active_ref[0] = read_int_buf(ib) != 0
            rudisha changed
        mwishowe:
            ffi.free(ib)
    # --- Widgets: Radio / Option ---
    fafanua option_label(nafsi, text, active):
        rudisha _nk_option_label(nafsi._ctx_buf, _enc(text), 1 ikiwa active ingine 0) != 0

    fafanua radio_label(nafsi, text, active_ref):
        """active_ref: [bool] list — modified in place."""
        ib = make_int_buf(1 ikiwa active_ref[0] ingine 0)
        jaribu:
            changed = _nk_radio_label(nafsi._ctx_buf, _enc(text), ib) != 0
            active_ref[0] = read_int_buf(ib) != 0
            rudisha changed
        mwishowe:
            ffi.free(ib)
    # --- Widgets: Selectable ---
    fafanua selectable_label(nafsi, text, align, value_ref):
        """value_ref: [bool]."""
        ib = make_int_buf(1 ikiwa value_ref[0] ingine 0)
        jaribu:
            changed = _nk_selectable_label(nafsi._ctx_buf, _enc(text), align, ib) != 0
            value_ref[0] = read_int_buf(ib) != 0
            rudisha changed
        mwishowe:
            ffi.free(ib)
    fafanua select_label(nafsi, text, align, value):
        rudisha _nk_select_label(nafsi._ctx_buf, _enc(text), align, 1 ikiwa value ingine 0) != 0

    # --- Widgets: Slider ---
    fafanua slide_float(nafsi, min_, val, max_, step):
        rudisha _nk_slide_float(nafsi._ctx_buf, nambadesimali(min_), nambadesimali(val), nambadesimali(max_), nambadesimali(step))

    fafanua slide_int(nafsi, min_, val, max_, step):
        rudisha _nk_slide_int(nafsi._ctx_buf, nambakamili(min_), nambakamili(val), nambakamili(max_), nambakamili(step))

    fafanua slider_float(nafsi, min_, val_ref, max_, step):
        """val_ref: [float]."""
        fb = make_float_buf(val_ref[0])
        jaribu:
            changed = _nk_slider_float(nafsi._ctx_buf, nambadesimali(min_), fb, nambadesimali(max_), nambadesimali(step)) != 0
            val_ref[0] = read_float_buf(fb)
            rudisha changed
        mwishowe:
            ffi.free(fb)
    fafanua slider_int(nafsi, min_, val_ref, max_, step):
        """val_ref: [int]."""
        ib = make_int_buf(val_ref[0])
        jaribu:
            changed = _nk_slider_int(nafsi._ctx_buf, nambakamili(min_), ib, nambakamili(max_), nambakamili(step)) != 0
            val_ref[0] = read_int_buf(ib)
            rudisha changed
        mwishowe:
            ffi.free(ib)
    # --- Widgets: Progress ---
    fafanua progress(nafsi, cur_ref, max_, modifiable=Kweli):
        """cur_ref: [int]."""
        ib = ffi.malloc(8)   # nk_size = uint64
        _w64(ib, 0, cur_ref[0])
        jaribu:
            changed = _nk_progress(nafsi._ctx_buf, ib, max_, 1 ikiwa modifiable ingine 0) != 0
            b = ffi.buffer_to_bytes(ib, 8)
            cur_ref[0] = (b[0] | (b[1]<<8) | (b[2]<<16) | (b[3]<<24) | (b[4]<<32) | (b[5]<<40) | (b[6]<<48) | (b[7]<<56))
            rudisha changed
        mwishowe:
            ffi.free(ib)
    fafanua prog(nafsi, cur, max_, modifiable=Kweli):
        rudisha _nk_prog(nafsi._ctx_buf, cur, max_, 1 ikiwa modifiable ingine 0)

    # --- Widgets: Property ---
    fafanua property_int(nafsi, name, min_, val_ref, max_, step, inc_per_pixel=1.0):
        ib = make_int_buf(val_ref[0])
        jaribu:
            _nk_property_int(nafsi._ctx_buf, _enc(name), nambakamili(min_), ib, nambakamili(max_), nambakamili(step), nambadesimali(inc_per_pixel))
            val_ref[0] = read_int_buf(ib)
        mwishowe:
            ffi.free(ib)
    fafanua property_float(nafsi, name, min_, val_ref, max_, step, inc_per_pixel=1.0):
        fb = make_float_buf(val_ref[0])
        jaribu:
            _nk_property_float(nafsi._ctx_buf, _enc(name), nambadesimali(min_), fb, nambadesimali(max_), nambadesimali(step), nambadesimali(inc_per_pixel))
            val_ref[0] = read_float_buf(fb)
        mwishowe:
            ffi.free(fb)
    fafanua propertyi(nafsi, name, min_, val, max_, step, inc_per_pixel=1.0):
        rudisha _nk_propertyi(nafsi._ctx_buf, _enc(name), nambakamili(min_), nambakamili(val), nambakamili(max_), nambakamili(step), nambadesimali(inc_per_pixel))

    fafanua propertyf(nafsi, name, min_, val, max_, step, inc_per_pixel=1.0):
        rudisha _nk_propertyf(nafsi._ctx_buf, _enc(name), nambadesimali(min_), nambadesimali(val), nambadesimali(max_), nambadesimali(step), nambadesimali(inc_per_pixel))

    # --- Widgets: Edit (text input) ---
    fafanua edit_string(nafsi, flags, buf_name, max_len=256, filter_fn=Tupu):
        """
        Stateful text edit.  buf_name: string key used to persist buffer.
        Returns (event_flags, current_text_string).
        """
        ikiwa buf_name sio katika nafsi._edit_bufs:
            cbuf = ffi.malloc(max_len)
            lbuf = make_int_buf(0)
            kwa i katika pengo(max_len):
                _w8(cbuf, i, 0)
            nafsi._edit_bufs[buf_name] = (cbuf, lbuf, max_len)

        cbuf, lbuf, capacity = nafsi._edit_bufs[buf_name]
        fp = filter_fn ikiwa filter_fn ingine ffi.c_void_p(0)
        ev = _nk_edit_string(nafsi._ctx_buf, flags, cbuf, lbuf, capacity, fp)

        length = read_int_buf(lbuf)
        raw    = ffi.buffer_to_bytes(cbuf, length)
        text   = ""
        kwa b katika raw:
            ikiwa b == 0: vunja
            text = text + chr(b)
        rudisha (ev, text)

    fafanua edit_set_text(nafsi, buf_name, text, max_len=256):
        """Pre-fill an edit buffer by name."""
        ikiwa buf_name sio katika nafsi._edit_bufs:
            cbuf = ffi.malloc(max_len)
            lbuf = make_int_buf(0)
            kwa i katika pengo(max_len):
                _w8(cbuf, i, 0)
            nafsi._edit_bufs[buf_name] = (cbuf, lbuf, max_len)
        cbuf, lbuf, capacity = nafsi._edit_bufs[buf_name]
        raw = _enc(text)
        n   = kiwango_chini(urefu(raw), capacity - 1)
        kwa i katika pengo(n):
            _w8(cbuf, i, raw[i])
        _w8(cbuf, n, 0)
        _w32(lbuf, 0, n)

    fafanua edit_focus(nafsi, flags=NK_EDIT_DEFAULT):
        _nk_edit_focus(nafsi._ctx_buf, flags)

    fafanua edit_unfocus(nafsi):
        _nk_edit_unfocus(nafsi._ctx_buf)

    # --- Widgets: Chart ---
    fafanua chart_begin(nafsi, chart_type, count, min_, max_):
        rudisha _nk_chart_begin(nafsi._ctx_buf, chart_type, count, nambadesimali(min_), nambadesimali(max_)) != 0

    fafanua chart_begin_colored(nafsi, chart_type, color, active_color, count, min_, max_):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        ab = active_color.to_buf() ikiwa ni_sampuli(active_color, Color) ingine make_color_buf(*active_color)
        rudisha _nk_chart_begin_colored(nafsi._ctx_buf, chart_type, cb, ab, count, nambadesimali(min_), nambadesimali(max_)) != 0
    fafanua chart_push(nafsi, value):        rudisha _nk_chart_push(nafsi._ctx_buf, nambadesimali(value))
    fafanua chart_push_slot(nafsi, value, slot): rudisha _nk_chart_push_slot(nafsi._ctx_buf, nambadesimali(value), slot)
    fafanua chart_end(nafsi):                _nk_chart_end(nafsi._ctx_buf)

    fafanua plot(nafsi, chart_type, values, offset=0):
        n   = urefu(values)
        buf = ffi.malloc(n * 4)
        jaribu:
            kwa i katika pengo(n):
                _wf(buf, i*4, values[i])
            _nk_plot(nafsi._ctx_buf, chart_type, buf, n, offset)
        mwishowe:
            ffi.free(buf)
    # --- Combo ---
    fafanua combo(nafsi, items, selected, item_height, w, h):
        """items: list of strings. Returns selected index."""
        ptrs_buf = ffi.malloc(urefu(items) * 8)
        enc_items = []
        jaribu:
            kwa i katika pengo(urefu(items)):
                enc = _enc(items[i])
                enc_items.append(enc)
                ffi.write_memory_with_offset(ptrs_buf, i*8, ffi.c_void_p, ffi.addressof(enc))
            sz = make_vec2_buf(w, h)
            rudisha _nk_combo(nafsi._ctx_buf, ptrs_buf, urefu(items), nambakamili(selected), nambakamili(item_height), sz)
        mwishowe:
            ffi.free(ptrs_buf)

    fafanua combo_begin_label(nafsi, text, w, h):
        sz = make_vec2_buf(w, h)
        rudisha _nk_combo_begin_label(nafsi._ctx_buf, _enc(text), sz) != 0
    fafanua combo_begin_color(nafsi, color, w, h):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        sz = make_vec2_buf(w, h)
        rudisha _nk_combo_begin_color(nafsi._ctx_buf, cb, sz) != 0
    fafanua combo_begin_symbol(nafsi, symbol, w, h):
        sz = make_vec2_buf(w, h)
        rudisha _nk_combo_begin_symbol(nafsi._ctx_buf, symbol, sz) != 0
    fafanua combo_item_label(nafsi, text, align=NK_TEXT_LEFT):
        rudisha _nk_combo_item_label(nafsi._ctx_buf, _enc(text), align) != 0

    fafanua combo_item_symbol_label(nafsi, symbol, text, align=NK_TEXT_LEFT):
        rudisha _nk_combo_item_symbol_label(nafsi._ctx_buf, symbol, _enc(text), align) != 0

    fafanua combo_close(nafsi):              _nk_combo_close(nafsi._ctx_buf)
    fafanua combo_end(nafsi):                _nk_combo_end(nafsi._ctx_buf)

    # --- Contextual ---
    fafanua contextual_begin(nafsi, flags, w, h, trigger_bounds_x, trigger_bounds_y, trigger_bounds_w, trigger_bounds_h):
        sz  = make_vec2_buf(w, h)
        trb = make_rect_buf(trigger_bounds_x, trigger_bounds_y, trigger_bounds_w, trigger_bounds_h)
        rudisha _nk_contextual_begin(nafsi._ctx_buf, flags, sz, trb) != 0
    fafanua contextual_item_label(nafsi, text, align=NK_TEXT_LEFT):
        rudisha _nk_contextual_item_label(nafsi._ctx_buf, _enc(text), align) != 0

    fafanua contextual_close(nafsi):         _nk_contextual_close(nafsi._ctx_buf)
    fafanua contextual_end(nafsi):           _nk_contextual_end(nafsi._ctx_buf)

    # --- Tooltip ---
    fafanua tooltip(nafsi, text):            _nk_tooltip(nafsi._ctx_buf, _enc(text))

    fafanua tooltip_begin(nafsi, width):
        rudisha _nk_tooltip_begin(nafsi._ctx_buf, nambadesimali(width)) != 0

    fafanua tooltip_end(nafsi):              _nk_tooltip_end(nafsi._ctx_buf)

    # --- Menubar ---
    fafanua menubar_begin(nafsi):            _nk_menubar_begin(nafsi._ctx_buf)
    fafanua menubar_end(nafsi):              _nk_menubar_end(nafsi._ctx_buf)

    fafanua menu_begin_label(nafsi, text, align, w, h):
        sz = make_vec2_buf(w, h)
        rudisha _nk_menu_begin_label(nafsi._ctx_buf, _enc(text), align, sz) != 0
    fafanua menu_begin_symbol_label(nafsi, text, symbol, align, w, h):
        sz = make_vec2_buf(w, h)
        rudisha _nk_menu_begin_symbol_label(nafsi._ctx_buf, _enc(text), align, symbol, sz) != 0
    fafanua menu_item_label(nafsi, text, align=NK_TEXT_LEFT):
        rudisha _nk_menu_item_label(nafsi._ctx_buf, _enc(text), align) != 0

    fafanua menu_item_symbol_label(nafsi, symbol, text, align=NK_TEXT_LEFT):
        rudisha _nk_menu_item_symbol_label(nafsi._ctx_buf, symbol, _enc(text), align) != 0

    fafanua menu_close(nafsi):               _nk_menu_close(nafsi._ctx_buf)
    fafanua menu_end(nafsi):                 _nk_menu_end(nafsi._ctx_buf)

    # --- Group ---
    fafanua group_begin(nafsi, title, flags=NK_WINDOW_BORDER):
        rudisha _nk_group_begin(nafsi._ctx_buf, _enc(title), flags) != 0

    fafanua group_begin_titled(nafsi, name, title, flags=NK_WINDOW_BORDER):
        rudisha _nk_group_begin_titled(nafsi._ctx_buf, _enc(name), _enc(title), flags) != 0

    fafanua group_end(nafsi):                _nk_group_end(nafsi._ctx_buf)

    fafanua group_set_scroll(nafsi, name, x_offset, y_offset):
        _nk_group_set_scroll(nafsi._ctx_buf, _enc(name), x_offset, y_offset)

    # --- Popup ---
    fafanua popup_begin(nafsi, popup_type, title, flags, x, y, w, h):
        rb = make_rect_buf(x, y, w, h)
        rudisha _nk_popup_begin(nafsi._ctx_buf, popup_type, _enc(title), flags, rb) != 0
    fafanua popup_close(nafsi):              _nk_popup_close(nafsi._ctx_buf)
    fafanua popup_end(nafsi):                _nk_popup_end(nafsi._ctx_buf)

    # --- Tree ---
    fafanua tree_push(nafsi, tree_type, title, state=NK_MINIMIZED, line=0):
        h = heshi(title) & 0x7FFFFFFF
        raw = _enc(title)
        rudisha _nk_tree_push_hashed(nafsi._ctx_buf, tree_type, raw, state, raw, urefu(raw), h + line) != 0

    fafanua tree_pop(nafsi):                 _nk_tree_pop(nafsi._ctx_buf)

    fafanua tree_element_push(nafsi, tree_type, title, state, selected_ref, line=0):
        """selected_ref: [bool]."""
        ib  = make_int_buf(1 ikiwa selected_ref[0] ingine 0)
        raw = _enc(title)
        h   = heshi(title) & 0x7FFFFFFF
        jaribu:
            opened = _nk_tree_element_push_hashed(nafsi._ctx_buf, tree_type, raw, state, ib, raw, urefu(raw), h + line) != 0
            selected_ref[0] = read_int_buf(ib) != 0
            rudisha opened
        mwishowe:
            ffi.free(ib)
    fafanua tree_element_pop(nafsi):         _nk_tree_element_pop(nafsi._ctx_buf)

    # --- Style ---
    fafanua style_default(nafsi):            _nk_style_default(nafsi._ctx_buf)
    fafanua style_set_font(nafsi, font_ptr): _nk_style_set_font(nafsi._ctx_buf, font_ptr)

    fafanua style_push_color(nafsi, color_field_ptr, color):
        cb = color.to_buf() ikiwa ni_sampuli(color, Color) ingine make_color_buf(*color)
        rudisha _nk_style_push_color(nafsi._ctx_buf, color_field_ptr, cb) != 0
    fafanua style_pop_color(nafsi):          rudisha _nk_style_pop_color(nafsi._ctx_buf) != 0
    fafanua style_push_float(nafsi, field_ptr, val):
        rudisha _nk_style_push_float(nafsi._ctx_buf, field_ptr, nambadesimali(val)) != 0
    fafanua style_pop_float(nafsi):          rudisha _nk_style_pop_float(nafsi._ctx_buf) != 0
    fafanua style_push_flags(nafsi, field_ptr, flags):
        rudisha _nk_style_push_flags(nafsi._ctx_buf, field_ptr, flags) != 0
    fafanua style_pop_flags(nafsi):          rudisha _nk_style_pop_flags(nafsi._ctx_buf) != 0

    fafanua style_set_colors(nafsi, color_table):
        """
        color_table: dict mapping NK_COLOR_* → Color.
        Sets all colors at once using nk_style_from_table.
        """
        buf = ffi.malloc(NK_COLOR_COUNT * 4)
        jaribu:
            # Default: all black
            kwa i katika pengo(NK_COLOR_COUNT * 4):
                _w8(buf, i, 0)
            kwa idx, color katika color_table.items():
                off = idx * 4
                c   = color ikiwa ni_sampuli(color, Color) ingine Color(*color)
                _w8(buf, off,   c.r)
                _w8(buf, off+1, c.g)
                _w8(buf, off+2, c.b)
                _w8(buf, off+3, c.a)
            _nk_style_from_table(nafsi._ctx_buf, buf)
        mwishowe:
            ffi.free(buf)
    # --- Frame ---
    fafanua clear(nafsi):
        """Resets the context for the next frame."""
        ikiwa nafsi._ctx_buf:
            _nk_clear(nafsi._ctx_buf)

    fafanua free(nafsi):
        ikiwa nafsi._freed:
            rudisha Tupu
            
        # Free edit buffers
        kwa name katika nafsi._edit_bufs:
            data = nafsi._edit_bufs[name]
            cbuf = data[0]
            lbuf = data[1]
            ffi.free(cbuf)
            ffi.free(lbuf)
            
        nafsi._edit_bufs = {}
        
        ikiwa nafsi._ctx_buf:
            _nk_free(nafsi._ctx_buf)
            ffi.free(nafsi._ctx_buf)
            nafsi._ctx_buf = Tupu
            
        ikiwa nafsi._pool_buf:
            ffi.free(nafsi._pool_buf)
            nafsi._pool_buf = Tupu
            
        nafsi._freed = Kweli

    @sifa
    fafanua ptr(nafsi):
        rudisha nafsi._ctx_buf


    fafanua anza(nafsi, *args, **kwargs):
        rudisha nafsi.init(*args, **kwargs)

    fafanua safisha(nafsi, *args, **kwargs):
        rudisha nafsi.clear(*args, **kwargs)

    fafanua lebo(nafsi, *args, **kwargs):
        rudisha nafsi.label(*args, **kwargs)

# ==============================================================================
#  SDL2 Command Renderer
# ==============================================================================

ainisha NuklearSDLRenderer:
    """
    Renders a Nuklear context into an SDL2 Renderer by iterating the
    nk_command buffer and translating each draw command to SDL2 calls.

    Command struct offsets (64-bit, no NK_INCLUDE_COMMAND_USERDATA):
        Header (16 bytes): type@0(i32), next@8(u64)

    Usage:
        renderer = NuklearSDLRenderer(sdl_renderer)
        # per frame:
        renderer.render(ctx)
    """
    fafanua __anza__(nafsi, sdl_renderer, font_texture=Tupu):
        """sdl_renderer: sdl2.Renderer instance; font_texture: baked font atlas Texture."""
        nafsi._ren = sdl_renderer
        nafsi._font_texture = font_texture

    fafanua set_font_texture(nafsi, texture):
        """Set the SDL2 texture that holds the Nuklear font atlas."""
        nafsi._font_texture = texture

    fafanua render(nafsi, ctx):
        """Iterate nk_commands and draw each to SDL2."""
        cmd = _nk__begin(ctx.ptr)

        wakati cmd ni sio Tupu na cmd.Address != 0:
            cmd_type = _r32(cmd, 0)

            ikiwa cmd_type == NK_COMMAND_NOP:
                pita

            ikiwaingine cmd_type == NK_COMMAND_SCISSOR:
                x = _rs16(cmd, _CMD_HDR)
                y = _rs16(cmd, _CMD_HDR + 2)
                w = _r16( cmd, _CMD_HDR + 4)
                h = _r16( cmd, _CMD_HDR + 6)
                ikiwa x < 0 au y < 0 au w <= 0 au h <= 0:
                    nafsi._ren.disable_clip()
                ingine:
                    nafsi._ren.set_clip_rect(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_LINE:
                t  = _r16(cmd, _CMD_HDR)
                x0 = _rs16(cmd, _CMD_HDR + 2)
                y0 = _rs16(cmd, _CMD_HDR + 4)
                x1 = _rs16(cmd, _CMD_HDR + 6)
                y1 = _rs16(cmd, _CMD_HDR + 8)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 10)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._ren.draw_line(x0, y0, x1, y1)

            ikiwaingine cmd_type == NK_COMMAND_RECT:
                # rounding@H, line_thickness@H+2, x@H+4, y@H+6, w@H+8, h@H+10, color@H+12
                rounding = _r16(cmd, _CMD_HDR)
                lt       = _r16(cmd, _CMD_HDR + 2)
                x  = _rs16(cmd, _CMD_HDR + 4)
                y  = _rs16(cmd, _CMD_HDR + 6)
                w  = _r16( cmd, _CMD_HDR + 8)
                h  = _r16( cmd, _CMD_HDR + 10)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 12)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._ren.draw_rect(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_RECT_FILLED:
                # rounding@H, x@H+2, y@H+4, w@H+6, h@H+8, color@H+10
                x  = _rs16(cmd, _CMD_HDR + 2)
                y  = _rs16(cmd, _CMD_HDR + 4)
                w  = _r16( cmd, _CMD_HDR + 6)
                h  = _r16( cmd, _CMD_HDR + 8)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 10)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._ren.fill_rect(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_RECT_MULTI_COLOR:
                # x@H, y@H+2, w@H+4, h@H+6, top_left@H+8, top_right@H+12,
                # bottom_right@H+16, bottom_left@H+20
                x  = _rs16(cmd, _CMD_HDR)
                y  = _rs16(cmd, _CMD_HDR + 2)
                w  = _r16( cmd, _CMD_HDR + 4)
                h  = _r16( cmd, _CMD_HDR + 6)
                # Approximate: fill with top-left color
                r, g, b, a = _read_color(cmd, _CMD_HDR + 8)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._ren.fill_rect(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_CIRCLE:
                x  = _rs16(cmd, _CMD_HDR)
                y  = _rs16(cmd, _CMD_HDR + 2)
                lt = _r16( cmd, _CMD_HDR + 4)
                w  = _r16( cmd, _CMD_HDR + 6)
                h  = _r16( cmd, _CMD_HDR + 8)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 10)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._draw_ellipse_outline(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_CIRCLE_FILLED:
                x  = _rs16(cmd, _CMD_HDR)
                y  = _rs16(cmd, _CMD_HDR + 2)
                w  = _r16( cmd, _CMD_HDR + 4)
                h  = _r16( cmd, _CMD_HDR + 6)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 8)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._draw_ellipse_filled(x, y, w, h)

            ikiwaingine cmd_type == NK_COMMAND_TRIANGLE:
                lt = _r16( cmd, _CMD_HDR)
                ax = _rs16(cmd, _CMD_HDR + 2);  ay = _rs16(cmd, _CMD_HDR + 4)
                bx = _rs16(cmd, _CMD_HDR + 6);  by = _rs16(cmd, _CMD_HDR + 8)
                cx = _rs16(cmd, _CMD_HDR + 10); cy = _rs16(cmd, _CMD_HDR + 12)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 14)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._ren.draw_line(ax, ay, bx, by)
                nafsi._ren.draw_line(bx, by, cx, cy)
                nafsi._ren.draw_line(cx, cy, ax, ay)

            ikiwaingine cmd_type == NK_COMMAND_TRIANGLE_FILLED:
                ax = _rs16(cmd, _CMD_HDR);      ay = _rs16(cmd, _CMD_HDR + 2)
                bx = _rs16(cmd, _CMD_HDR + 4);  by = _rs16(cmd, _CMD_HDR + 6)
                cx = _rs16(cmd, _CMD_HDR + 8);  cy = _rs16(cmd, _CMD_HDR + 10)
                r, g, b, a = _read_color(cmd, _CMD_HDR + 12)
                nafsi._ren.set_draw_color(r, g, b, a)
                nafsi._draw_triangle_filled(ax, ay, bx, by, cx, cy)

            ikiwaingine cmd_type == NK_COMMAND_TEXT:
                # font_ptr@H(8 bytes), bg@H+8(4), fg@H+12(4),
                # x@H+16(s16), y@H+18(s16), w@H+20(u16), h@H+22(u16),
                # height@H+24(f32), length@H+28(i32), string@H+32
                nafsi._draw_text(cmd)

            ikiwaingine cmd_type == NK_COMMAND_IMAGE:
                # nk_image@H(24 bytes), x@H+24, y@H+26, w@H+28, h@H+30, color@H+32
                x = _rs16(cmd, _CMD_HDR + 24)
                y = _rs16(cmd, _CMD_HDR + 26)
                w = _r16( cmd, _CMD_HDR + 28)
                h = _r16( cmd, _CMD_HDR + 30)
                # image handle is at cmd+_CMD_HDR: void* ptr or int id
                img_id = _r64(cmd, _CMD_HDR)
                # Draw placeholder rect — integrate with your texture system
                nafsi._ren.set_draw_color(128, 128, 128, 255)
                nafsi._ren.fill_rect(x, y, w, h)

            cmd_next_off = _r64(cmd, 8)
            ikiwa cmd_next_off == 0:
                vunja
            # Advance: nk__next handles pointer arithmetic internally
            cmd = _nk__next(ctx.ptr, cmd)

        # Restore clip
        nafsi._ren.disable_clip()

    # --- Text ---

    fafanua _draw_text(nafsi, cmd):
        """Draw a Nuklear text command using the baked font atlas texture."""
        bg_r, bg_g, bg_b, bg_a = _read_color(cmd, _CMD_HDR + 8)
        fg_r, fg_g, fg_b, fg_a = _read_color(cmd, _CMD_HDR + 12)
        x      = _rs16(cmd, _CMD_HDR + 16)
        y      = _rs16(cmd, _CMD_HDR + 18)
        w      = _r16( cmd, _CMD_HDR + 20)
        h      = _r16( cmd, _CMD_HDR + 22)
        length = _r32( cmd, _CMD_HDR + 28)
        font   = ffi.read_memory_with_offset(cmd, _CMD_HDR, ffi.c_void_p)

        ikiwa bg_a > 0:
            nafsi._ren.set_draw_color(bg_r, bg_g, bg_b, bg_a)
            nafsi._ren.fill_rect(x, y, w, h)

        ikiwa nafsi._font_texture ni Tupu au font.Address == 0 au length <= 0:
            rudisha Tupu

        raw = []
        kwa i katika pengo(length):
            raw.append(_r8(cmd, _CMD_HDR + 32 + i))

        info = ffi.malloc(11 * 4)
        cursor_x = nambadesimali(x)
        jaribu:
            index = 0
            wakati index < length:
                codepoint, size = _next_utf8(raw, index)
                glyph = _nk_font_find_glyph(font, codepoint)
                ikiwa glyph ni sio Tupu na glyph.Address != 0:
                    ikiwa _nk_glyph_info(glyph, info) != 0:
                        gx0 = _rf(info, 0)
                        gy0 = _rf(info, 4)
                        gw  = _rf(info, 16)
                        gh  = _rf(info, 20)
                        advance = _rf(info, 24)
                        u0 = _rf(info, 28)
                        v0 = _rf(info, 32)
                        u1 = _rf(info, 36)
                        v1 = _rf(info, 40)
                        tw = nafsi._font_texture.w
                        th = nafsi._font_texture.h
                        sx = nambakamili(u0 * tw)
                        sy = nambakamili(v0 * th)
                        sw = nambakamili((u1 - u0) * tw)
                        sh = nambakamili((v1 - v0) * th)
                        ikiwa sw > 0 na sh > 0:
                            dx = nambakamili(cursor_x + gx0)
                            dy = nambakamili(y + gy0)
                            nafsi._font_texture.set_color_mod(fg_r, fg_g, fg_b)
                            nafsi._font_texture.set_alpha_mod(fg_a)
                            nafsi._ren.copy(nafsi._font_texture, (sx, sy, sw, sh), (dx, dy, nambakamili(gw), nambakamili(gh)))
                        cursor_x = cursor_x + advance
                index = index + size
        mwishowe:
            ffi.free(info)

    # --- Shape rasterizers ---

    fafanua _draw_ellipse_outline(nafsi, rx, ry, w, h):
        """Midpoint ellipse algorithm for outline."""
        cx  = rx + w // 2
        cy  = ry + h // 2
        a   = w // 2
        b   = h // 2
        ikiwa a == 0 au b == 0:
            rudisha Tupu
        x = 0; y = b
        a2 = a * a; b2 = b * b
        d  = b2 - a2 * b + a2 // 4
        points = []
        wakati b2 * x < a2 * y:
            points.append((cx+x, cy+y)); points.append((cx-x, cy+y))
            points.append((cx+x, cy-y)); points.append((cx-x, cy-y))
            ikiwa d < 0:
                d = d + b2 * (2*x + 3)
            ingine:
                d = d + b2*(2*x+3) + a2*(2 - 2*y)
                y = y - 1
            x = x + 1
        wakati y >= 0:
            points.append((cx+x, cy+y)); points.append((cx-x, cy+y))
            points.append((cx+x, cy-y)); points.append((cx-x, cy-y))
            d = d + a2*(2*y - 3)
            y = y - 1
        nafsi._ren.draw_points(points)

    fafanua _draw_ellipse_filled(nafsi, rx, ry, w, h):
        """Scan-line fill for ellipse."""
        cx = rx + w // 2; cy = ry + h // 2
        a  = w // 2;      b  = h // 2
        ikiwa a == 0 au b == 0:
            rudisha Tupu
        kwa dy katika pengo(-b, b+1):
            t  = dy * dy / (b * b) ikiwa b != 0 ingine 1
            ikiwa t > 1: endelea
            dx = nambakamili(a * (1 - t) ** 0.5)
            nafsi._ren.draw_line(cx - dx, cy + dy, cx + dx, cy + dy)

    fafanua _draw_triangle_filled(nafsi, x0, y0, x1, y1, x2, y2):
        """Scan-line triangle fill."""
        ax = nambakamili(x0); ay = nambakamili(y0)
        bx = nambakamili(x1); by = nambakamili(y1)
        cx = nambakamili(x2); cy = nambakamili(y2)
        ikiwa ay > by:
            ax, bx = bx, ax
            ay, by = by, ay
        ikiwa by > cy:
            bx, cx = cx, bx
            by, cy = cy, by
        ikiwa ay > by:
            ax, bx = bx, ax
            ay, by = by, ay
        ikiwa cy == ay: rudisha Tupu

        fafanua lerp(t, a, b):
            rudisha a + t * (b - a)

        kwa y katika pengo(ay, cy + 1):
            ikiwa y < by:
                t1 = (y - ay) / (by - ay) ikiwa by != ay ingine 0
                t2 = (y - ay) / (cy - ay) ikiwa cy != ay ingine 0
                x_left  = nambakamili(lerp(t1, ax, bx))
                x_right = nambakamili(lerp(t2, ax, cx))
            ingine:
                t1 = (y - by) / (cy - by) ikiwa cy != by ingine 1
                t2 = (y - ay) / (cy - ay) ikiwa cy != ay ingine 1
                x_left  = nambakamili(lerp(t1, bx, cx))
                x_right = nambakamili(lerp(t2, ax, cx))
            ikiwa x_left > x_right:
                x_left, x_right = x_right, x_left
            nafsi._ren.draw_line(x_left, y, x_right, y)

# ==============================================================================
#  SDL2 Input Bridge (standalone, works without NuklearSDLBridge in sdl wrapper)
# ==============================================================================

ainisha NuklearSDLInput:
    """
    Feeds SDL2 events into a Nuklear Context.
    Import your sdl module and pass events here.

    Usage:
        nk_input = NuklearSDLInput(ctx)
        ev = sdl.Event()
        # per frame:
        nk_input.begin()
        while ev.poll():
            nk_input.feed(ev)
        nk_input.end()
    """
    fafanua __anza__(nafsi, ctx):
        nafsi._ctx      = ctx
        nafsi._scroll_x = 0.0
        nafsi._scroll_y = 0.0

    fafanua begin(nafsi):
        nafsi._ctx.input_begin()
        nafsi._scroll_x = 0.0
        nafsi._scroll_y = 0.0

    fafanua end(nafsi):
        nafsi._ctx.input_scroll(nafsi._scroll_x, nafsi._scroll_y)
        nafsi._ctx.input_end()

    fafanua feed(nafsi, event):
        """event: an sdl.Event instance."""
        t = event.type

        # Import SDL constants inline to avoid circular import
        _KEYDOWN        = 0x300
        _KEYUP          = 0x301
        _TEXTINPUT      = 0x303
        _MOUSEMOTION    = 0x400
        _MOUSEBUTTONDOWN = 0x401
        _MOUSEBUTTONUP  = 0x402
        _MOUSEWHEEL     = 0x403
        _FINGERDOWN     = 0x700
        _FINGERUP       = 0x701
        _FINGERMOTION   = 0x702

        ikiwa t == _KEYDOWN au t == _KEYUP:
            down = (t == _KEYDOWN)
            sc   = event.scancode
            mod  = event.mod
            ctrl = (mod & 0x00C0) != 0   # KMOD_CTRL
            # Map SDL scancodes → NK_KEY
            _map = {
                225: NK_KEY_SHIFT,   229: NK_KEY_SHIFT,   # LSHIFT, RSHIFT
                76:  NK_KEY_DEL,                           # DELETE
                40:  NK_KEY_ENTER,   88: NK_KEY_ENTER,    # RETURN, KP_ENTER
                43:  NK_KEY_TAB,                           # TAB
                42:  NK_KEY_BACKSPACE,                     # BACKSPACE
                74:  NK_KEY_TEXT_START,                    # HOME
                77:  NK_KEY_TEXT_END,                      # END
                75:  NK_KEY_SCROLL_UP,                     # PAGEUP
                78:  NK_KEY_SCROLL_DOWN,                   # PAGEDOWN
                80:  NK_KEY_LEFT,                          # LEFT
                79:  NK_KEY_RIGHT,                         # RIGHT
                82:  NK_KEY_UP,                            # UP
                81:  NK_KEY_DOWN,                          # DOWN
            }
            ikiwa sc == 27 na ctrl:    # C → COPY
                nafsi._ctx.input_key(NK_KEY_COPY, down)
            ikiwaingine sc == 25 na ctrl:  # V → PASTE
                nafsi._ctx.input_key(NK_KEY_PASTE, down)
            ikiwaingine sc == 27 na ctrl:  # X → CUT
                nafsi._ctx.input_key(NK_KEY_CUT, down)
            ikiwaingine sc == 29 na ctrl:  # Z → UNDO
                nafsi._ctx.input_key(NK_KEY_TEXT_UNDO, down)
            ikiwaingine sc == 28 na ctrl:  # Y → REDO
                nafsi._ctx.input_key(NK_KEY_TEXT_REDO, down)
            ikiwaingine sc == 4 na ctrl:   # A → SELECT_ALL
                nafsi._ctx.input_key(NK_KEY_TEXT_SELECT_ALL, down)
            ikiwaingine sc == 80 na ctrl:  # LEFT+CTRL → WORD_LEFT
                nafsi._ctx.input_key(NK_KEY_TEXT_WORD_LEFT, down)
            ikiwaingine sc == 79 na ctrl:  # RIGHT+CTRL → WORD_RIGHT
                nafsi._ctx.input_key(NK_KEY_TEXT_WORD_RIGHT, down)
            ikiwaingine sc katika _map:
                nafsi._ctx.input_key(_map[sc], down)

        ikiwaingine t == _TEXTINPUT:
            kwa ch katika event.text:
                nafsi._ctx.input_char(ch)

        ikiwaingine t == _MOUSEMOTION:
            nafsi._ctx.input_motion(event.x, event.y)

        ikiwaingine t == _MOUSEBUTTONDOWN au t == _MOUSEBUTTONUP:
            down = (t == _MOUSEBUTTONDOWN)
            btn  = event.button
            x    = event.x
            y    = event.y
            ikiwa btn == 1:   # LEFT
                ikiwa event.clicks == 2:
                    nafsi._ctx.input_button(NK_BUTTON_DOUBLE, x, y, down)
                nafsi._ctx.input_button(NK_BUTTON_LEFT, x, y, down)
            ikiwaingine btn == 2: # MIDDLE
                nafsi._ctx.input_button(NK_BUTTON_MIDDLE, x, y, down)
            ikiwaingine btn == 3: # RIGHT
                nafsi._ctx.input_button(NK_BUTTON_RIGHT, x, y, down)

        ikiwaingine t == _MOUSEWHEEL:
            nafsi._scroll_x = nafsi._scroll_x + event.wheel_x
            nafsi._scroll_y = nafsi._scroll_y + event.wheel_y

        ikiwaingine t == _FINGERDOWN au t == _FINGERMOTION:
            nafsi._ctx.input_motion(nambakamili(event.finger_x * 1920), nambakamili(event.finger_y * 1080))
            nafsi._ctx.input_button(NK_BUTTON_LEFT, nambakamili(event.finger_x * 1920), nambakamili(event.finger_y * 1080), Kweli)
        ikiwaingine t == _FINGERUP:
            nafsi._ctx.input_button(NK_BUTTON_LEFT, nambakamili(event.finger_x * 1920), nambakamili(event.finger_y * 1080), Uongo)

# ==============================================================================
#  Theme presets
# ==============================================================================

fafanua theme_dark():
    """Return a dark color table dict for ctx.style_set_colors()."""
    rudisha {
        NK_COLOR_TEXT:                    Color(210, 210, 210),
        NK_COLOR_WINDOW:                  Color( 57,  67,  71),
        NK_COLOR_HEADER:                  Color( 51,  51,  56, 220),
        NK_COLOR_BORDER:                  Color( 46,  46,  46),
        NK_COLOR_BUTTON:                  Color( 48,  83, 111),
        NK_COLOR_BUTTON_HOVER:            Color( 58,  93, 121),
        NK_COLOR_BUTTON_ACTIVE:           Color( 63,  98, 126),
        NK_COLOR_TOGGLE:                  Color( 50,  58,  61),
        NK_COLOR_TOGGLE_HOVER:            Color( 45,  53,  56),
        NK_COLOR_TOGGLE_CURSOR:           Color( 48,  83, 111),
        NK_COLOR_SELECT:                  Color( 57,  67,  61),
        NK_COLOR_SELECT_ACTIVE:           Color( 48,  83, 111),
        NK_COLOR_SLIDER:                  Color( 50,  58,  61),
        NK_COLOR_SLIDER_CURSOR:           Color( 48,  83, 111),
        NK_COLOR_SLIDER_CURSOR_HOVER:     Color( 53,  88, 116),
        NK_COLOR_SLIDER_CURSOR_ACTIVE:    Color( 58,  93, 121),
        NK_COLOR_PROPERTY:                Color( 50,  58,  61),
        NK_COLOR_EDIT:                    Color( 50,  58,  61),
        NK_COLOR_EDIT_CURSOR:             Color(210, 210, 210),
        NK_COLOR_COMBO:                   Color( 50,  58,  61),
        NK_COLOR_CHART:                   Color( 50,  58,  61),
        NK_COLOR_CHART_COLOR:             Color( 48,  83, 111),
        NK_COLOR_CHART_COLOR_HIGHLIGHT:   Color(255,   0,   0),
        NK_COLOR_SCROLLBAR:               Color( 40,  50,  55),
        NK_COLOR_SCROLLBAR_CURSOR:        Color( 48,  83, 111),
        NK_COLOR_SCROLLBAR_CURSOR_HOVER:  Color( 53,  88, 116),
        NK_COLOR_SCROLLBAR_CURSOR_ACTIVE: Color( 58,  93, 121),
        NK_COLOR_TAB_HEADER:              Color( 48,  83, 111),
    }

fafanua theme_light():
    """Return a light color table dict."""
    rudisha {
        NK_COLOR_TEXT:                    Color( 20,  20,  20),
        NK_COLOR_WINDOW:                  Color(245, 245, 245),
        NK_COLOR_HEADER:                  Color(210, 210, 210, 220),
        NK_COLOR_BORDER:                  Color(175, 175, 175),
        NK_COLOR_BUTTON:                  Color(185, 185, 185),
        NK_COLOR_BUTTON_HOVER:            Color(170, 170, 170),
        NK_COLOR_BUTTON_ACTIVE:           Color(160, 160, 160),
        NK_COLOR_TOGGLE:                  Color(150, 150, 150),
        NK_COLOR_TOGGLE_HOVER:            Color(120, 120, 120),
        NK_COLOR_TOGGLE_CURSOR:           Color( 45, 100, 180),
        NK_COLOR_SELECT:                  Color(190, 190, 190),
        NK_COLOR_SELECT_ACTIVE:           Color( 45, 100, 180),
        NK_COLOR_SLIDER:                  Color(190, 190, 190),
        NK_COLOR_SLIDER_CURSOR:           Color( 45, 100, 180),
        NK_COLOR_SLIDER_CURSOR_HOVER:     Color( 55, 110, 190),
        NK_COLOR_SLIDER_CURSOR_ACTIVE:    Color( 35,  90, 170),
        NK_COLOR_PROPERTY:                Color(190, 190, 190),
        NK_COLOR_EDIT:                    Color(240, 240, 240),
        NK_COLOR_EDIT_CURSOR:             Color( 20,  20,  20),
        NK_COLOR_COMBO:                   Color(190, 190, 190),
        NK_COLOR_CHART:                   Color(190, 190, 190),
        NK_COLOR_CHART_COLOR:             Color( 45, 100, 180),
        NK_COLOR_CHART_COLOR_HIGHLIGHT:   Color(255,   0,   0),
        NK_COLOR_SCROLLBAR:               Color(205, 205, 205),
        NK_COLOR_SCROLLBAR_CURSOR:        Color( 45, 100, 180),
        NK_COLOR_SCROLLBAR_CURSOR_HOVER:  Color( 55, 110, 190),
        NK_COLOR_SCROLLBAR_CURSOR_ACTIVE: Color( 35,  90, 170),
        NK_COLOR_TAB_HEADER:              Color( 45, 100, 180),
    }

fafanua theme_nord():
    """Nord palette."""
    rudisha {
        NK_COLOR_TEXT:                    Color(236, 239, 244),
        NK_COLOR_WINDOW:                  Color( 46,  52,  64),
        NK_COLOR_HEADER:                  Color( 59,  66,  82, 230),
        NK_COLOR_BORDER:                  Color( 76,  86, 106),
        NK_COLOR_BUTTON:                  Color( 94, 129, 172),
        NK_COLOR_BUTTON_HOVER:            Color(129, 161, 193),
        NK_COLOR_BUTTON_ACTIVE:           Color( 67,  76,  94),
        NK_COLOR_TOGGLE:                  Color( 67,  76,  94),
        NK_COLOR_TOGGLE_HOVER:            Color( 76,  86, 106),
        NK_COLOR_TOGGLE_CURSOR:           Color( 94, 129, 172),
        NK_COLOR_SELECT:                  Color( 67,  76,  94),
        NK_COLOR_SELECT_ACTIVE:           Color( 94, 129, 172),
        NK_COLOR_SLIDER:                  Color( 67,  76,  94),
        NK_COLOR_SLIDER_CURSOR:           Color( 94, 129, 172),
        NK_COLOR_SLIDER_CURSOR_HOVER:     Color(129, 161, 193),
        NK_COLOR_SLIDER_CURSOR_ACTIVE:    Color( 67,  76,  94),
        NK_COLOR_PROPERTY:                Color( 67,  76,  94),
        NK_COLOR_EDIT:                    Color( 59,  66,  82),
        NK_COLOR_EDIT_CURSOR:             Color(236, 239, 244),
        NK_COLOR_COMBO:                   Color( 67,  76,  94),
        NK_COLOR_CHART:                   Color( 67,  76,  94),
        NK_COLOR_CHART_COLOR:             Color( 94, 129, 172),
        NK_COLOR_CHART_COLOR_HIGHLIGHT:   Color(191,  97, 106),
        NK_COLOR_SCROLLBAR:               Color( 59,  66,  82),
        NK_COLOR_SCROLLBAR_CURSOR:        Color( 94, 129, 172),
        NK_COLOR_SCROLLBAR_CURSOR_HOVER:  Color(129, 161, 193),
        NK_COLOR_SCROLLBAR_CURSOR_ACTIVE: Color( 67,  76,  94),
        NK_COLOR_TAB_HEADER:              Color( 94, 129, 172),
    }

# ==============================================================================
#  Full SDL2 + Nuklear App helper
# ==============================================================================

ainisha NuklearApp:
    """
    One-call setup for a Nuklear + SDL2 application.

    Usage:
        app = NuklearApp("My App", 1280, 720, theme=theme_dark())
        app.start()

        ev   = app.sdl.Event()
        running = True
        while running:
            app.frame_begin(ev)
            while ev.poll():
                if ev.type == app.sdl.SDL_QUIT:
                    running = False
                app.feed(ev)
            app.frame_input_end()

            if app.ctx.begin("Demo", 50, 50, 300, 200,
                             NK_WINDOW_BORDER | NK_WINDOW_TITLE | NK_WINDOW_MOVABLE):
                app.ctx.layout_row_dynamic(30, 1)
                if app.ctx.button_label("Quit"):
                    running = False
                app.ctx.label("Hello Nuklear!", NK_TEXT_LEFT)
            app.ctx.end()

            app.frame_end()

        app.destroy()
    """
    fafanua __anza__(nafsi, title, width, height, theme=Tupu,font_size=14.0, vsync=Kweli):
        leta sdl2 kama _sdl
        nafsi.sdl = _sdl

        _sdl.init(_sdl.SDL_INIT_VIDEO | _sdl.SDL_INIT_EVENTS | _sdl.SDL_INIT_TIMER)

        nafsi.window   = _sdl.Window(title, width, height)
        nafsi.renderer = _sdl.Renderer(nafsi.window, flags=_sdl.SDL_RENDERER_ACCELERATED | (_sdl.SDL_RENDERER_PRESENTVSYNC ikiwa vsync ingine 0))

        nafsi.atlas = FontAtlas()
        nafsi.atlas.begin()
        nafsi._default_font = nafsi.atlas.add_default(font_size)
        raw_pixels, fw, fh = nafsi.atlas.bake()

        # Nuklear bakes RGBA bytes; ABGR8888 stores them in that order.
        nafsi._font_tex = _sdl.Texture(nafsi.renderer, _sdl.SDL_PIXELFORMAT_ABGR8888, _sdl.SDL_TEXTUREACCESS_STATIC, fw, fh)
        nafsi._font_tex.set_blend_mode(_sdl.SDL_BLENDMODE_BLEND)
        nafsi._font_tex.update(Tupu, raw_pixels, fw * 4)

        nafsi.atlas.end(nafsi._font_tex.ptr.Address)

        nafsi.ctx = Context()
        nafsi.ctx.init(nafsi._default_font.user_font_ptr)

        ikiwa theme:
            nafsi.ctx.style_set_colors(theme)

        nafsi.nk_input    = NuklearSDLInput(nafsi.ctx)
        nafsi.nk_renderer = NuklearSDLRenderer(nafsi.renderer, nafsi._font_tex)

    fafanua start(nafsi):
        """No-op placeholder — setup is done in __init__."""
        pita

    fafanua frame_begin(nafsi, ev=Tupu):
        """Call at the start of each frame before polling events."""
        nafsi.nk_input.begin()

    fafanua feed(nafsi, event):
        """Feed one SDL2 event to Nuklear."""
        nafsi.nk_input.feed(event)

    fafanua frame_input_end(nafsi):
        """Call after all events have been fed."""
        nafsi.nk_input.end()

    fafanua frame_end(nafsi):
        """Render Nuklear output and present the SDL2 frame."""
        nafsi.renderer.set_draw_color(30, 30, 30, 255)
        nafsi.renderer.clear()
        nafsi.nk_renderer.render(nafsi.ctx)
        nafsi.renderer.present()
        nafsi.ctx.clear()

    fafanua destroy(nafsi):
        nafsi.ctx.free()
        nafsi.atlas.clear()
        nafsi._font_tex.destroy()
        nafsi.renderer.destroy()
        nafsi.window.destroy()
        nafsi.sdl.quit()