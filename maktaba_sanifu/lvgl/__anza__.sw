"""
Full LVGL v9 wrapper for Swalang.
Covers: Core, Display, Input, Style, Animation, Timer, Layout,
        and all major widgets.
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
        "bin/x86_64-linux/lvgl/liblvgl.so",
        "liblvgl.so",
    ])
ikiwaingine sys.platform == "windows":
    _lib = _try_load([
        "bin/x86_64-windows-gnu/lvgl/liblvgl.dll",
        "liblvgl.dll",
    ])
ingine:
    _lib = _try_load(["liblvgl.dylib"])

ikiwa _lib ni Tupu:
    ibua ffi.FFIError("Could not load LVGL shared library.")

# ==============================================================================
#  Constants
# ==============================================================================

# --- Alignment ---
LV_ALIGN_DEFAULT       = 0
LV_ALIGN_TOP_LEFT      = 1
LV_ALIGN_TOP_MID       = 2
LV_ALIGN_TOP_RIGHT     = 3
LV_ALIGN_BOTTOM_LEFT   = 4
LV_ALIGN_BOTTOM_MID    = 5
LV_ALIGN_BOTTOM_RIGHT  = 6
LV_ALIGN_LEFT_MID      = 7
LV_ALIGN_RIGHT_MID     = 8
LV_ALIGN_CENTER        = 9
LV_ALIGN_OUT_TOP_LEFT      = 10
LV_ALIGN_OUT_TOP_MID       = 11
LV_ALIGN_OUT_TOP_RIGHT     = 12
LV_ALIGN_OUT_BOTTOM_LEFT   = 13
LV_ALIGN_OUT_BOTTOM_MID    = 14
LV_ALIGN_OUT_BOTTOM_RIGHT  = 15
LV_ALIGN_OUT_LEFT_TOP      = 16
LV_ALIGN_OUT_LEFT_MID      = 17
LV_ALIGN_OUT_LEFT_BOTTOM   = 18
LV_ALIGN_OUT_RIGHT_TOP     = 19
LV_ALIGN_OUT_RIGHT_MID     = 20
LV_ALIGN_OUT_RIGHT_BOTTOM  = 21

# --- Object parts ---
LV_PART_MAIN        = 0x000000
LV_PART_SCROLLBAR   = 0x010000
LV_PART_INDICATOR   = 0x020000
LV_PART_KNOB        = 0x030000
LV_PART_SELECTED    = 0x040000
LV_PART_ITEMS       = 0x050000
LV_PART_CURSOR      = 0x080000
LV_PART_ANY         = 0x0F0000

# --- Object states ---
LV_STATE_DEFAULT  = 0x0000
LV_STATE_CHECKED  = 0x0001
LV_STATE_FOCUSED  = 0x0002
LV_STATE_FOCUS_KEY= 0x0004
LV_STATE_EDITED   = 0x0008
LV_STATE_HOVERED  = 0x0010
LV_STATE_PRESSED  = 0x0020
LV_STATE_SCROLLED = 0x0040
LV_STATE_DISABLED = 0x0080
LV_STATE_ANY      = 0xFFFF

# --- Event codes (LVGL v9.5) ---
LV_EVENT_ALL                     = 0
LV_EVENT_PRESSED                 = 1
LV_EVENT_PRESSING                = 2
LV_EVENT_PRESS_LOST              = 3
LV_EVENT_SHORT_CLICKED           = 4
LV_EVENT_SINGLE_CLICKED          = 5
LV_EVENT_DOUBLE_CLICKED          = 6
LV_EVENT_TRIPLE_CLICKED          = 7
LV_EVENT_LONG_PRESSED            = 8
LV_EVENT_LONG_PRESSED_REPEAT     = 9
LV_EVENT_CLICKED                 = 10
LV_EVENT_RELEASED                = 11
LV_EVENT_SCROLL_BEGIN            = 12
LV_EVENT_SCROLL_THROW_BEGIN      = 13
LV_EVENT_SCROLL_END              = 14
LV_EVENT_SCROLL                  = 15
LV_EVENT_GESTURE                 = 16
LV_EVENT_KEY                     = 17
LV_EVENT_ROTARY                  = 18
LV_EVENT_FOCUSED                 = 19
LV_EVENT_DEFOCUSED               = 20
LV_EVENT_LEAVE                   = 21
LV_EVENT_HIT_TEST                = 22
LV_EVENT_INDEV_RESET             = 23
LV_EVENT_HOVER_OVER              = 24
LV_EVENT_HOVER_LEAVE             = 25
LV_EVENT_COVER_CHECK             = 26
LV_EVENT_REFR_EXT_DRAW_SIZE      = 27
LV_EVENT_DRAW_MAIN_BEGIN         = 28
LV_EVENT_DRAW_MAIN               = 29
LV_EVENT_DRAW_MAIN_END           = 30
LV_EVENT_DRAW_POST_BEGIN         = 31
LV_EVENT_DRAW_POST              = 32
LV_EVENT_DRAW_POST_END           = 33
LV_EVENT_DRAW_TASK_ADDED         = 34
LV_EVENT_VALUE_CHANGED           = 35
LV_EVENT_INSERT                  = 36
LV_EVENT_REFRESH                 = 37
LV_EVENT_READY                   = 38
LV_EVENT_CANCEL                  = 39
LV_EVENT_STATE_CHANGED           = 40
LV_EVENT_CREATE                  = 41
LV_EVENT_DELETE                  = 42
LV_EVENT_CHILD_CHANGED           = 43
LV_EVENT_CHILD_CREATED           = 44
LV_EVENT_CHILD_DELETED           = 45
LV_EVENT_SCREEN_UNLOAD_START     = 46
LV_EVENT_SCREEN_LOAD_START       = 47
LV_EVENT_SCREEN_LOADED           = 48
LV_EVENT_SCREEN_UNLOADED         = 49
LV_EVENT_SIZE_CHANGED            = 50
LV_EVENT_STYLE_CHANGED           = 51
LV_EVENT_LAYOUT_CHANGED          = 52
LV_EVENT_GET_SELF_SIZE           = 53
LV_EVENT_INVALIDATE_AREA         = 54
LV_EVENT_RESOLUTION_CHANGED      = 55
LV_EVENT_COLOR_FORMAT_CHANGED    = 56
LV_EVENT_REFR_REQUEST            = 57
LV_EVENT_REFR_START              = 58
LV_EVENT_REFR_READY              = 59
LV_EVENT_RENDER_START            = 60
LV_EVENT_RENDER_READY            = 61
LV_EVENT_FLUSH_START             = 62
LV_EVENT_FLUSH_FINISH            = 63
LV_EVENT_FLUSH_WAIT_START        = 64
LV_EVENT_FLUSH_WAIT_FINISH       = 65
LV_EVENT_UPDATE_LAYOUT_COMPLETED = 66
LV_EVENT_VSYNC                   = 67
LV_EVENT_VSYNC_REQUEST           = 68
LV_EVENT_PREPROCESS              = 0x8000
LV_EVENT_MARKED_DELETING         = 0x10000

# --- Input device types ---
LV_INDEV_TYPE_NONE    = 0
LV_INDEV_TYPE_POINTER = 1
LV_INDEV_TYPE_KEYPAD  = 2
LV_INDEV_TYPE_BUTTON  = 3
LV_INDEV_TYPE_ENCODER = 4

LV_INDEV_STATE_RELEASED = 0
LV_INDEV_STATE_PRESSED  = 1

# --- Display render modes ---
LV_DISPLAY_RENDER_MODE_PARTIAL = 0
LV_DISPLAY_RENDER_MODE_DIRECT  = 1
LV_DISPLAY_RENDER_MODE_FULL    = 2

# --- Animation ---
LV_ANIM_OFF = 0
LV_ANIM_ON  = 1
LV_ANIM_REPEAT_INFINITE = 0xFFFF

# --- Label long modes ---
LV_LABEL_LONG_WRAP            = 0
LV_LABEL_LONG_DOT             = 1
LV_LABEL_LONG_SCROLL          = 2
LV_LABEL_LONG_SCROLL_CIRCULAR = 3
LV_LABEL_LONG_CLIP            = 4

# --- Arc modes ---
LV_ARC_MODE_NORMAL     = 0
LV_ARC_MODE_SYMMETRICAL = 1
LV_ARC_MODE_REVERSE    = 2

# --- Bar modes ---
LV_BAR_MODE_NORMAL    = 0
LV_BAR_MODE_SYMMETRICAL = 1
LV_BAR_MODE_RANGE     = 2

# --- Slider modes ---
LV_SLIDER_MODE_NORMAL    = 0
LV_SLIDER_MODE_SYMMETRICAL = 1
LV_SLIDER_MODE_RANGE     = 2

# --- Roller modes ---
LV_ROLLER_MODE_NORMAL   = 0
LV_ROLLER_MODE_INFINITE = 1

# --- Dropdown direction ---
LV_DIR_NONE   = 0x00
LV_DIR_LEFT   = 0x01
LV_DIR_RIGHT  = 0x02
LV_DIR_TOP    = 0x04
LV_DIR_BOTTOM = 0x08
LV_DIR_HOR    = 0x03
LV_DIR_VER    = 0x0C
LV_DIR_ALL    = 0x0F

# --- Keyboard modes ---
LV_KEYBOARD_MODE_TEXT_LOWER   = 0
LV_KEYBOARD_MODE_TEXT_UPPER   = 1
LV_KEYBOARD_MODE_SPECIAL      = 2
LV_KEYBOARD_MODE_NUMBER       = 3
LV_KEYBOARD_MODE_USER_1       = 4
LV_KEYBOARD_MODE_USER_2       = 5
LV_KEYBOARD_MODE_USER_3       = 6
LV_KEYBOARD_MODE_USER_4       = 7

# --- Flex layout ---
LV_FLEX_FLOW_ROW             = 0
LV_FLEX_FLOW_COLUMN          = 1
LV_FLEX_FLOW_ROW_WRAP        = 2
LV_FLEX_FLOW_ROW_REVERSE     = 3
LV_FLEX_FLOW_ROW_WRAP_REVERSE = 4
LV_FLEX_FLOW_COLUMN_WRAP     = 5
LV_FLEX_FLOW_COLUMN_REVERSE  = 6
LV_FLEX_FLOW_COLUMN_WRAP_REVERSE = 7

LV_FLEX_ALIGN_START         = 0
LV_FLEX_ALIGN_END           = 1
LV_FLEX_ALIGN_CENTER        = 2
LV_FLEX_ALIGN_SPACE_EVENLY  = 3
LV_FLEX_ALIGN_SPACE_AROUND  = 4
LV_FLEX_ALIGN_SPACE_BETWEEN = 5

# --- Grid ---
LV_GRID_ALIGN_START   = 0
LV_GRID_ALIGN_CENTER  = 1
LV_GRID_ALIGN_END     = 2
LV_GRID_ALIGN_STRETCH = 3
LV_GRID_ALIGN_SPACE_EVENLY  = 4
LV_GRID_ALIGN_SPACE_AROUND  = 5
LV_GRID_ALIGN_SPACE_BETWEEN = 6
LV_GRID_FR            = 0x8000  # fractional unit flag

# --- Scroll ---
LV_SCROLL_SNAP_NONE   = 0
LV_SCROLL_SNAP_START  = 1
LV_SCROLL_SNAP_END    = 2
LV_SCROLL_SNAP_CENTER = 3

LV_SCROLLBAR_MODE_OFF    = 0
LV_SCROLLBAR_MODE_ON     = 1
LV_SCROLLBAR_MODE_ACTIVE = 2
LV_SCROLLBAR_MODE_AUTO   = 3

# --- Object flags ---
LV_OBJ_FLAG_HIDDEN            = 0x0001
LV_OBJ_FLAG_CLICKABLE         = 0x0002
LV_OBJ_FLAG_CLICK_FOCUSABLE   = 0x0004
LV_OBJ_FLAG_CHECKABLE         = 0x0008
LV_OBJ_FLAG_SCROLLABLE        = 0x0010
LV_OBJ_FLAG_SCROLL_ELASTIC    = 0x0020
LV_OBJ_FLAG_SCROLL_MOMENTUM   = 0x0040
LV_OBJ_FLAG_SCROLL_ONE        = 0x0080
LV_OBJ_FLAG_SCROLL_CHAIN_HOR  = 0x0100
LV_OBJ_FLAG_SCROLL_CHAIN_VER  = 0x0200
LV_OBJ_FLAG_SCROLL_ON_FOCUS   = 0x0400
LV_OBJ_FLAG_SCROLL_WITH_ARROW = 0x0800
LV_OBJ_FLAG_SNAPPABLE         = 0x1000
LV_OBJ_FLAG_PRESS_LOCK        = 0x2000
LV_OBJ_FLAG_EVENT_BUBBLE      = 0x4000
LV_OBJ_FLAG_GESTURE_BUBBLE    = 0x8000
LV_OBJ_FLAG_ADV_HITTEST       = 0x10000
LV_OBJ_FLAG_IGNORE_LAYOUT     = 0x20000
LV_OBJ_FLAG_FLOATING          = 0x40000
LV_OBJ_FLAG_OVERFLOW_VISIBLE  = 0x200000
LV_OBJ_FLAG_FLEX_IN_NEW_TRACK = 0x400000
LV_OBJ_FLAG_USER_1            = 0x1000000
LV_OBJ_FLAG_USER_2            = 0x2000000
LV_OBJ_FLAG_USER_3            = 0x4000000
LV_OBJ_FLAG_USER_4            = 0x8000000

# --- Border sides ---
LV_BORDER_SIDE_NONE   = 0x00
LV_BORDER_SIDE_BOTTOM = 0x01
LV_BORDER_SIDE_TOP    = 0x02
LV_BORDER_SIDE_LEFT   = 0x04
LV_BORDER_SIDE_RIGHT  = 0x08
LV_BORDER_SIDE_FULL   = 0x0F
LV_BORDER_SIDE_INTERNAL = 0x10

# --- Text decorations ---
LV_TEXT_DECOR_NONE         = 0x00
LV_TEXT_DECOR_UNDERLINE    = 0x01
LV_TEXT_DECOR_STRIKETHROUGH = 0x02

# --- Text alignment ---
LV_TEXT_ALIGN_AUTO   = 0
LV_TEXT_ALIGN_LEFT   = 1
LV_TEXT_ALIGN_CENTER = 2
LV_TEXT_ALIGN_RIGHT  = 3

# --- Gradient directions ---
LV_GRAD_DIR_NONE = 0
LV_GRAD_DIR_VER  = 1
LV_GRAD_DIR_HOR  = 2

# --- Blend modes ---
LV_BLEND_MODE_NORMAL    = 0
LV_BLEND_MODE_ADDITIVE  = 1
LV_BLEND_MODE_SUBTRACTIVE = 2
LV_BLEND_MODE_MULTIPLY  = 3

# --- Special sizes ---
LV_SIZE_CONTENT = 0x1FFFE  # size to wrap content
LV_PCT_0   = 0x80000000    # 0%  — see lv_pct() below
LV_PCT_100 = 0x80000064    # 100%

# ==============================================================================
#  Color utilities  (pure Python — no FFI call needed for 32-bit builds)
# ==============================================================================

fafanua _text_value(raw):
    """Normalize an FFI string result to a Swalang string."""
    ikiwa raw ni Tupu:
        rudisha ""
    ikiwa ni_sampuli(raw, maneno):
        rudisha raw
    rudisha raw.decode("utf-8")

fafanua color_make(r, g, b):
    """
    Build an lv_color_t as a uint32 for 32-bit color depth (ARGB8888).
    Layout in memory: [blue, green, red, alpha] (little-endian struct).
    """
    rudisha (0xFF << 24) | (r << 16) | (g << 8) | b

fafanua color_hex(h):
    """Build lv_color_t from 0xRRGGBB hex integer."""
    r = (h >> 16) & 0xFF
    g = (h >> 8)  & 0xFF
    b =  h        & 0xFF
    rudisha color_make(r, g, b)

fafanua color_hex_str(s):
    """Build lv_color_t from a hex string like '#FF8800' or 'FF8800'."""
    s = s.lstrip("#")
    rudisha color_hex(nambakamili(s, 16))

fafanua lv_pct(v):
    """Convert an integer percentage 0–100 to LVGL's packed percentage value."""
    rudisha 0x80000000 | (v & 0x7FFFFFFF)

# Common colours
COLOR_WHITE   = color_make(0xFF, 0xFF, 0xFF)
COLOR_BLACK   = color_make(0x00, 0x00, 0x00)
COLOR_RED     = color_make(0xFF, 0x00, 0x00)
COLOR_GREEN   = color_make(0x00, 0xFF, 0x00)
COLOR_BLUE    = color_make(0x00, 0x00, 0xFF)
COLOR_YELLOW  = color_make(0xFF, 0xFF, 0x00)
COLOR_CYAN    = color_make(0x00, 0xFF, 0xFF)
COLOR_MAGENTA = color_make(0xFF, 0x00, 0xFF)
COLOR_GREY    = color_make(0x80, 0x80, 0x80)
COLOR_SILVER  = color_make(0xC0, 0xC0, 0xC0)
COLOR_ORANGE  = color_make(0xFF, 0xA5, 0x00)
COLOR_TRANSPARENT = 0x00000000

# Opaque context sizes
_SZ_STYLE  = 128
_SZ_ANIM   = 256
_SZ_POINT  = 16   # lv_point_t = int32 x, int32 y

# ==============================================================================
#  C Function Bindings
# ==============================================================================

# --- Core ---
_lv_init           = _lib.lv_init([], Tupu)
_lv_deinit         = _lib.lv_deinit([], Tupu)
_lv_tick_inc       = _lib.lv_tick_inc([ffi.c_uint32], Tupu)
_lv_tick_get       = _lib.lv_tick_get([], ffi.c_uint32)
_lv_timer_handler  = _lib.lv_timer_handler([], ffi.c_uint32)
_lv_refr_now       = _lib.lv_refr_now([ffi.c_void_p], Tupu)

# --- Display ---
_lv_display_create       = _lib.lv_display_create([ffi.c_int32, ffi.c_int32], ffi.c_void_p)
_lv_display_delete       = _lib.lv_display_delete([ffi.c_void_p], Tupu)
_lv_display_set_buffers  = _lib.lv_display_set_buffers([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_uint32, ffi.c_int32], Tupu)
_lv_display_set_flush_cb = _lib.lv_display_set_flush_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_display_flush_ready  = _lib.lv_display_flush_ready([ffi.c_void_p], Tupu)
_lv_display_set_resolution = _lib.lv_display_set_resolution([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_display_get_horizontal_resolution = _lib.lv_display_get_horizontal_resolution([ffi.c_void_p], ffi.c_int32)
_lv_display_get_vertical_resolution   = _lib.lv_display_get_vertical_resolution([ffi.c_void_p], ffi.c_int32)
_lv_display_set_rotation = _lib.lv_display_set_rotation([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_display_get_default  = _lib.lv_display_get_default([], ffi.c_void_p)
_lv_display_set_default  = _lib.lv_display_set_default([ffi.c_void_p], Tupu)
_lv_display_get_screen_active = _lib.lv_display_get_screen_active([ffi.c_void_p], ffi.c_void_p)

# --- Input device ---
_lv_indev_create      = _lib.lv_indev_create([], ffi.c_void_p)
_lv_indev_delete      = _lib.lv_indev_delete([ffi.c_void_p], Tupu)
_lv_indev_set_type    = _lib.lv_indev_set_type([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_indev_set_read_cb = _lib.lv_indev_set_read_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_indev_set_display = _lib.lv_indev_set_display([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_indev_reset       = _lib.lv_indev_reset([ffi.c_void_p, ffi.c_void_p], Tupu)
# _lv_indev_get_active  = _lib.lv_indev_get_active([], ffi.c_void_p)

# --- Timer ---
_lv_timer_create       = _lib.lv_timer_create([ffi.c_void_p, ffi.c_uint32, ffi.c_void_p], ffi.c_void_p)
_lv_timer_delete       = _lib.lv_timer_delete([ffi.c_void_p], Tupu)
_lv_timer_set_period   = _lib.lv_timer_set_period([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_timer_reset        = _lib.lv_timer_reset([ffi.c_void_p], Tupu)
_lv_timer_pause        = _lib.lv_timer_pause([ffi.c_void_p], Tupu)
_lv_timer_resume       = _lib.lv_timer_resume([ffi.c_void_p], Tupu)
_lv_timer_set_repeat_count = _lib.lv_timer_set_repeat_count([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_timer_get_user_data = _lib.lv_timer_get_user_data([ffi.c_void_p], ffi.c_void_p)

# --- Style ---
_lv_style_init    = _lib.lv_style_init([ffi.c_void_p], Tupu)
_lv_style_reset   = _lib.lv_style_reset([ffi.c_void_p], Tupu)

# Background
_lv_style_set_bg_color      = _lib.lv_style_set_bg_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_bg_opa        = _lib.lv_style_set_bg_opa([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_bg_grad_color = _lib.lv_style_set_bg_grad_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_bg_grad_dir   = _lib.lv_style_set_bg_grad_dir([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_bg_main_stop  = _lib.lv_style_set_bg_main_stop([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_bg_grad_stop  = _lib.lv_style_set_bg_grad_stop([ffi.c_void_p, ffi.c_int32], Tupu)

# Border
_lv_style_set_border_color  = _lib.lv_style_set_border_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_border_width  = _lib.lv_style_set_border_width([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_border_opa    = _lib.lv_style_set_border_opa([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_border_side   = _lib.lv_style_set_border_side([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_border_post   = _lib.lv_style_set_border_post([ffi.c_void_p, ffi.c_int32], Tupu)

# Outline
_lv_style_set_outline_color = _lib.lv_style_set_outline_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_outline_width = _lib.lv_style_set_outline_width([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_outline_pad   = _lib.lv_style_set_outline_pad([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_outline_opa   = _lib.lv_style_set_outline_opa([ffi.c_void_p, ffi.c_uint8], Tupu)

# Shadow
_lv_style_set_shadow_color  = _lib.lv_style_set_shadow_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_shadow_width  = _lib.lv_style_set_shadow_width([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_shadow_opa    = _lib.lv_style_set_shadow_opa([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_shadow_offset_x = _lib.lv_style_set_shadow_offset_x([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_shadow_offset_y = _lib.lv_style_set_shadow_offset_y([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_shadow_spread = _lib.lv_style_set_shadow_spread([ffi.c_void_p, ffi.c_int32], Tupu)

# Text
_lv_style_set_text_color    = _lib.lv_style_set_text_color([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_text_opa      = _lib.lv_style_set_text_opa([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_text_font     = _lib.lv_style_set_text_font([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_style_set_text_letter_space = _lib.lv_style_set_text_letter_space([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_text_line_space   = _lib.lv_style_set_text_line_space([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_text_decor    = _lib.lv_style_set_text_decor([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_text_align    = _lib.lv_style_set_text_align([ffi.c_void_p, ffi.c_int32], Tupu)

# Padding
_lv_style_set_pad_top    = _lib.lv_style_set_pad_top(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_pad_bottom = _lib.lv_style_set_pad_bottom([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_pad_left   = _lib.lv_style_set_pad_left(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_pad_right  = _lib.lv_style_set_pad_right( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_pad_row    = _lib.lv_style_set_pad_row(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_pad_column = _lib.lv_style_set_pad_column([ffi.c_void_p, ffi.c_int32], Tupu)

# Margin
_lv_style_set_margin_top    = _lib.lv_style_set_margin_top(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_margin_bottom = _lib.lv_style_set_margin_bottom([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_margin_left   = _lib.lv_style_set_margin_left(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_margin_right  = _lib.lv_style_set_margin_right( [ffi.c_void_p, ffi.c_int32], Tupu)

# Layout / size
_lv_style_set_width        = _lib.lv_style_set_width(       [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_min_width    = _lib.lv_style_set_min_width(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_max_width    = _lib.lv_style_set_max_width(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_height       = _lib.lv_style_set_height(      [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_min_height   = _lib.lv_style_set_min_height(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_max_height   = _lib.lv_style_set_max_height(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_radius       = _lib.lv_style_set_radius(      [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_clip_corner  = _lib.lv_style_set_clip_corner( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_opa          = _lib.lv_style_set_opa(         [ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_color_filter_opa = _lib.lv_style_set_color_filter_opa([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_blend_mode   = _lib.lv_style_set_blend_mode(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_width  = _lib.lv_style_set_transform_width( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_height = _lib.lv_style_set_transform_height([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_translate_x  = _lib.lv_style_set_translate_x( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_translate_y  = _lib.lv_style_set_translate_y( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_scale_x = _lib.lv_style_set_transform_scale_x([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_scale_y = _lib.lv_style_set_transform_scale_y([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_rotation = _lib.lv_style_set_transform_rotation([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_pivot_x  = _lib.lv_style_set_transform_pivot_x( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_transform_pivot_y  = _lib.lv_style_set_transform_pivot_y( [ffi.c_void_p, ffi.c_int32], Tupu)

# Line
_lv_style_set_line_color  = _lib.lv_style_set_line_color( [ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_line_width  = _lib.lv_style_set_line_width( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_line_dash_width = _lib.lv_style_set_line_dash_width([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_line_dash_gap   = _lib.lv_style_set_line_dash_gap(  [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_line_rounded    = _lib.lv_style_set_line_rounded(    [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_line_opa        = _lib.lv_style_set_line_opa(        [ffi.c_void_p, ffi.c_uint8], Tupu)

# Arc
_lv_style_set_arc_color  = _lib.lv_style_set_arc_color( [ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_arc_width  = _lib.lv_style_set_arc_width( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_arc_rounded = _lib.lv_style_set_arc_rounded([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_style_set_arc_opa    = _lib.lv_style_set_arc_opa(   [ffi.c_void_p, ffi.c_uint8], Tupu)

# Image
_lv_style_set_image_opa        = _lib.lv_style_set_image_opa(       [ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_style_set_image_recolor    = _lib.lv_style_set_image_recolor(   [ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_style_set_image_recolor_opa = _lib.lv_style_set_image_recolor_opa([ffi.c_void_p, ffi.c_uint8], Tupu)

# Layout
_lv_style_set_layout         = _lib.lv_style_set_layout([ffi.c_void_p, ffi.c_int32], Tupu)

# Scrollbar
# _lv_style_set_scrollbar_mode = _lib.lv_style_set_scrollbar_mode([ffi.c_void_p, ffi.c_int32], None)

# --- Object base ---
_lv_obj_create         = _lib.lv_obj_create([ffi.c_void_p], ffi.c_void_p)
_lv_obj_delete         = _lib.lv_obj_delete([ffi.c_void_p], Tupu)
_lv_obj_clean          = _lib.lv_obj_clean([ffi.c_void_p], Tupu)
_lv_obj_set_pos        = _lib.lv_obj_set_pos(   [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_set_x          = _lib.lv_obj_set_x(     [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_y          = _lib.lv_obj_set_y(     [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_size       = _lib.lv_obj_set_size(  [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_set_width      = _lib.lv_obj_set_width( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_height     = _lib.lv_obj_set_height([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_align      = _lib.lv_obj_set_align( [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_align          = _lib.lv_obj_align([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_align_to       = _lib.lv_obj_align_to([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_center         = _lib.lv_obj_center([ffi.c_void_p], Tupu)
_lv_obj_get_x          = _lib.lv_obj_get_x(     [ffi.c_void_p], ffi.c_int32)
_lv_obj_get_y          = _lib.lv_obj_get_y(     [ffi.c_void_p], ffi.c_int32)
_lv_obj_get_width      = _lib.lv_obj_get_width( [ffi.c_void_p], ffi.c_int32)
_lv_obj_get_height     = _lib.lv_obj_get_height([ffi.c_void_p], ffi.c_int32)
_lv_obj_get_content_width  = _lib.lv_obj_get_content_width( [ffi.c_void_p], ffi.c_int32)
_lv_obj_get_content_height = _lib.lv_obj_get_content_height([ffi.c_void_p], ffi.c_int32)
_lv_obj_get_parent     = _lib.lv_obj_get_parent([ffi.c_void_p], ffi.c_void_p)
_lv_obj_get_child      = _lib.lv_obj_get_child( [ffi.c_void_p, ffi.c_int32], ffi.c_void_p)
_lv_obj_get_child_count = _lib.lv_obj_get_child_count([ffi.c_void_p], ffi.c_uint32)
_lv_obj_set_parent     = _lib.lv_obj_set_parent([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_obj_add_style      = _lib.lv_obj_add_style([ffi.c_void_p, ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_remove_style   = _lib.lv_obj_remove_style([ffi.c_void_p, ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_remove_style_all = _lib.lv_obj_remove_style_all([ffi.c_void_p], Tupu)
_lv_obj_add_event_cb   = _lib.lv_obj_add_event_cb([ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_void_p], ffi.c_void_p)
_lv_obj_remove_event_cb = _lib.lv_obj_remove_event_cb([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_lv_obj_send_event     = _lib.lv_obj_send_event([ffi.c_void_p, ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_lv_obj_add_flag       = _lib.lv_obj_add_flag(   [ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_obj_remove_flag    = _lib.lv_obj_remove_flag([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_obj_has_flag       = _lib.lv_obj_has_flag(   [ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_lv_obj_add_state      = _lib.lv_obj_add_state(   [ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_remove_state   = _lib.lv_obj_remove_state([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_has_state      = _lib.lv_obj_has_state(   [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_lv_obj_set_user_data  = _lib.lv_obj_set_user_data([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_obj_get_user_data  = _lib.lv_obj_get_user_data([ffi.c_void_p], ffi.c_void_p)
_lv_obj_scroll_to      = _lib.lv_obj_scroll_to([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_scroll_to_view = _lib.lv_obj_scroll_to_view([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_scrollbar_mode = _lib.lv_obj_set_scrollbar_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_scroll_snap_x  = _lib.lv_obj_set_scroll_snap_x([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_scroll_snap_y  = _lib.lv_obj_set_scroll_snap_y([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_invalidate     = _lib.lv_obj_invalidate([ffi.c_void_p], Tupu)
_lv_obj_move_to_index  = _lib.lv_obj_move_to_index([ffi.c_void_p, ffi.c_int32], Tupu)
# _lv_obj_move_foreground = _lib.lv_obj_move_foreground([ffi.c_void_p], None)
# _lv_obj_move_background = _lib.lv_obj_move_background([ffi.c_void_p], None)
_lv_obj_is_visible     = _lib.lv_obj_is_visible([ffi.c_void_p], ffi.c_int32)

# --- Screen ---
_lv_screen_active  = _lib.lv_screen_active([], ffi.c_void_p)
_lv_screen_load    = _lib.lv_screen_load([ffi.c_void_p], Tupu)
_lv_screen_load_anim = _lib.lv_screen_load_anim([ffi.c_void_p, ffi.c_int32, ffi.c_uint32, ffi.c_uint32, ffi.c_int32], Tupu)

# Screen load anim types
SCR_LOAD_ANIM_NONE        = 0
SCR_LOAD_ANIM_OVER_LEFT   = 1
SCR_LOAD_ANIM_OVER_RIGHT  = 2
SCR_LOAD_ANIM_OVER_TOP    = 3
SCR_LOAD_ANIM_OVER_BOTTOM = 4
SCR_LOAD_ANIM_MOVE_LEFT   = 5
SCR_LOAD_ANIM_MOVE_RIGHT  = 6
SCR_LOAD_ANIM_MOVE_TOP    = 7
SCR_LOAD_ANIM_MOVE_BOTTOM = 8
SCR_LOAD_ANIM_FADE_IN     = 9
SCR_LOAD_ANIM_FADE_OUT    = 10
SCR_LOAD_ANIM_OUT_LEFT    = 11
SCR_LOAD_ANIM_OUT_RIGHT   = 12
SCR_LOAD_ANIM_OUT_TOP     = 13
SCR_LOAD_ANIM_OUT_BOTTOM  = 14

# --- Flex layout ---
_lv_obj_set_flex_flow   = _lib.lv_obj_set_flex_flow([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_obj_set_flex_align  = _lib.lv_obj_set_flex_align([ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32], Tupu)
_lv_obj_set_flex_grow   = _lib.lv_obj_set_flex_grow([ffi.c_void_p, ffi.c_uint8], Tupu)

# --- Animation ---
_lv_anim_init          = _lib.lv_anim_init([ffi.c_void_p], Tupu)
_lv_anim_set_var       = _lib.lv_anim_set_var([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_anim_set_exec_cb   = _lib.lv_anim_set_exec_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_anim_set_duration  = _lib.lv_anim_set_duration([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_anim_set_values    = _lib.lv_anim_set_values([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_anim_set_path_cb   = _lib.lv_anim_set_path_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_anim_set_delay     = _lib.lv_anim_set_delay([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_anim_set_repeat_count  = _lib.lv_anim_set_repeat_count([ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_anim_set_repeat_delay  = _lib.lv_anim_set_repeat_delay([ffi.c_void_p, ffi.c_uint32], Tupu)
# _lv_anim_set_playback_duration = _lib.lv_anim_set_playback_duration([ffi.c_void_p, ffi.c_uint32], None)
# _lv_anim_set_playback_delay    = _lib.lv_anim_set_playback_delay([ffi.c_void_p, ffi.c_uint32], None)
_lv_anim_set_completed_cb = _lib.lv_anim_set_completed_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_anim_set_deleted_cb   = _lib.lv_anim_set_deleted_cb([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_anim_start            = _lib.lv_anim_start([ffi.c_void_p], ffi.c_void_p)
_lv_anim_delete           = _lib.lv_anim_delete([ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_lv_anim_count_running     = _lib.lv_anim_count_running([], ffi.c_uint16)

# Animation path callbacks (function pointers — obtained via lv_ global symbols)
_lv_anim_path_linear       = _lib.lv_anim_path_linear(      [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_ease_in      = _lib.lv_anim_path_ease_in(     [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_ease_out     = _lib.lv_anim_path_ease_out(    [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_ease_in_out  = _lib.lv_anim_path_ease_in_out( [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_overshoot    = _lib.lv_anim_path_overshoot(   [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_bounce       = _lib.lv_anim_path_bounce(      [ffi.c_void_p], ffi.c_int32)
_lv_anim_path_step         = _lib.lv_anim_path_step(        [ffi.c_void_p], ffi.c_int32)

# Path name → function pointer mapping (for Anim.set_path)
ANIM_PATH_LINEAR      = "linear"
ANIM_PATH_EASE_IN     = "ease_in"
ANIM_PATH_EASE_OUT    = "ease_out"
ANIM_PATH_EASE_IN_OUT = "ease_in_out"
ANIM_PATH_OVERSHOOT   = "overshoot"
ANIM_PATH_BOUNCE      = "bounce"
ANIM_PATH_STEP        = "step"

# --- Event ---
_lv_event_get_code        = _lib.lv_event_get_code([ffi.c_void_p], ffi.c_int32)
_lv_event_get_target      = _lib.lv_event_get_target([ffi.c_void_p], ffi.c_void_p)
_lv_event_get_current_target = _lib.lv_event_get_current_target([ffi.c_void_p], ffi.c_void_p)
_lv_event_get_user_data   = _lib.lv_event_get_user_data([ffi.c_void_p], ffi.c_void_p)
_lv_event_get_param       = _lib.lv_event_get_param([ffi.c_void_p], ffi.c_void_p)
_lv_event_stop_bubbling   = _lib.lv_event_stop_bubbling([ffi.c_void_p], Tupu)
_lv_event_stop_processing = _lib.lv_event_stop_processing([ffi.c_void_p], Tupu)

# --- Widgets: Button ---
_lv_button_create = _lib.lv_button_create([ffi.c_void_p], ffi.c_void_p)

# --- Widgets: Label ---
_lv_label_create        = _lib.lv_label_create([ffi.c_void_p], ffi.c_void_p)
_lv_label_set_text      = _lib.lv_label_set_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_label_set_long_mode = _lib.lv_label_set_long_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_label_get_text      = _lib.lv_label_get_text([ffi.c_void_p], ffi.c_char_p)
_lv_label_set_recolor   = _lib.lv_label_set_recolor([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_label_cut_text      = _lib.lv_label_cut_text([ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], Tupu)
_lv_label_ins_text      = _lib.lv_label_ins_text([ffi.c_void_p, ffi.c_uint32, ffi.c_char_p], Tupu)

# --- Widgets: Slider ---
_lv_slider_create       = _lib.lv_slider_create([ffi.c_void_p], ffi.c_void_p)
_lv_slider_set_value    = _lib.lv_slider_set_value([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_slider_set_range    = _lib.lv_slider_set_range([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_slider_set_mode     = _lib.lv_slider_set_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_slider_get_value    = _lib.lv_slider_get_value([ffi.c_void_p], ffi.c_int32)
_lv_slider_get_min_value = _lib.lv_slider_get_min_value([ffi.c_void_p], ffi.c_int32)
_lv_slider_get_max_value = _lib.lv_slider_get_max_value([ffi.c_void_p], ffi.c_int32)
_lv_slider_is_dragged   = _lib.lv_slider_is_dragged([ffi.c_void_p], ffi.c_int32)

# --- Widgets: Checkbox ---
_lv_checkbox_create   = _lib.lv_checkbox_create([ffi.c_void_p], ffi.c_void_p)
_lv_checkbox_set_text = _lib.lv_checkbox_set_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_checkbox_get_text = _lib.lv_checkbox_get_text([ffi.c_void_p], ffi.c_char_p)

# --- Widgets: Switch ---
_lv_switch_create = _lib.lv_switch_create([ffi.c_void_p], ffi.c_void_p)

# --- Widgets: Arc ---
_lv_arc_create      = _lib.lv_arc_create([ffi.c_void_p], ffi.c_void_p)
_lv_arc_set_value   = _lib.lv_arc_set_value([ffi.c_void_p, ffi.c_int16], Tupu)
_lv_arc_set_range   = _lib.lv_arc_set_range([ffi.c_void_p, ffi.c_int16, ffi.c_int16], Tupu)
_lv_arc_set_angles  = _lib.lv_arc_set_angles([ffi.c_void_p, ffi.c_uint16, ffi.c_uint16], Tupu)
_lv_arc_set_bg_angles = _lib.lv_arc_set_bg_angles([ffi.c_void_p, ffi.c_uint16, ffi.c_uint16], Tupu)
_lv_arc_set_rotation = _lib.lv_arc_set_rotation([ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_arc_set_mode    = _lib.lv_arc_set_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_arc_get_value   = _lib.lv_arc_get_value([ffi.c_void_p], ffi.c_int16)
_lv_arc_get_min_value = _lib.lv_arc_get_min_value([ffi.c_void_p], ffi.c_int16)
_lv_arc_get_max_value = _lib.lv_arc_get_max_value([ffi.c_void_p], ffi.c_int16)
_lv_arc_set_change_rate = _lib.lv_arc_set_change_rate([ffi.c_void_p, ffi.c_uint16], Tupu)

# --- Widgets: Bar ---
_lv_bar_create      = _lib.lv_bar_create([ffi.c_void_p], ffi.c_void_p)
_lv_bar_set_value   = _lib.lv_bar_set_value([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_bar_set_start_value = _lib.lv_bar_set_start_value([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_bar_set_range   = _lib.lv_bar_set_range([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_bar_set_mode    = _lib.lv_bar_set_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_bar_get_value   = _lib.lv_bar_get_value([ffi.c_void_p], ffi.c_int32)
_lv_bar_get_start_value = _lib.lv_bar_get_start_value([ffi.c_void_p], ffi.c_int32)
_lv_bar_get_min_value = _lib.lv_bar_get_min_value([ffi.c_void_p], ffi.c_int32)
_lv_bar_get_max_value = _lib.lv_bar_get_max_value([ffi.c_void_p], ffi.c_int32)

# --- Widgets: Dropdown ---
_lv_dropdown_create        = _lib.lv_dropdown_create([ffi.c_void_p], ffi.c_void_p)
_lv_dropdown_set_options   = _lib.lv_dropdown_set_options([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_dropdown_add_option    = _lib.lv_dropdown_add_option([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], Tupu)
_lv_dropdown_set_selected  = _lib.lv_dropdown_set_selected([ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_dropdown_get_selected  = _lib.lv_dropdown_get_selected([ffi.c_void_p], ffi.c_uint16)
_lv_dropdown_get_selected_str = _lib.lv_dropdown_get_selected_str([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], Tupu)
_lv_dropdown_set_text      = _lib.lv_dropdown_set_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_dropdown_set_dir       = _lib.lv_dropdown_set_dir([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_dropdown_open          = _lib.lv_dropdown_open([ffi.c_void_p], Tupu)
_lv_dropdown_close         = _lib.lv_dropdown_close([ffi.c_void_p], Tupu)
_lv_dropdown_is_open       = _lib.lv_dropdown_is_open([ffi.c_void_p], ffi.c_int32)
_lv_dropdown_get_option_count = _lib.lv_dropdown_get_option_count([ffi.c_void_p], ffi.c_uint32)

# --- Widgets: Roller ---
_lv_roller_create          = _lib.lv_roller_create([ffi.c_void_p], ffi.c_void_p)
_lv_roller_set_options     = _lib.lv_roller_set_options([ffi.c_void_p, ffi.c_char_p, ffi.c_int32], Tupu)
_lv_roller_set_selected    = _lib.lv_roller_set_selected([ffi.c_void_p, ffi.c_uint16, ffi.c_int32], Tupu)
_lv_roller_get_selected    = _lib.lv_roller_get_selected([ffi.c_void_p], ffi.c_uint16)
_lv_roller_get_selected_str = _lib.lv_roller_get_selected_str([ffi.c_void_p, ffi.c_char_p, ffi.c_uint32], Tupu)
_lv_roller_set_visible_row_count = _lib.lv_roller_set_visible_row_count([ffi.c_void_p, ffi.c_uint8], Tupu)
_lv_roller_get_option_count = _lib.lv_roller_get_option_count([ffi.c_void_p], ffi.c_uint16)

# --- Widgets: Textarea ---
_lv_textarea_create           = _lib.lv_textarea_create([ffi.c_void_p], ffi.c_void_p)
_lv_textarea_set_text         = _lib.lv_textarea_set_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_textarea_get_text         = _lib.lv_textarea_get_text([ffi.c_void_p], ffi.c_char_p)
_lv_textarea_add_char         = _lib.lv_textarea_add_char([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_textarea_add_text         = _lib.lv_textarea_add_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_textarea_delete_char      = _lib.lv_textarea_delete_char([ffi.c_void_p], Tupu)
_lv_textarea_delete_char_forward = _lib.lv_textarea_delete_char_forward([ffi.c_void_p], Tupu)
_lv_textarea_set_placeholder_text = _lib.lv_textarea_set_placeholder_text([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_textarea_set_one_line     = _lib.lv_textarea_set_one_line([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_textarea_set_password_mode = _lib.lv_textarea_set_password_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_textarea_set_max_length   = _lib.lv_textarea_set_max_length([ffi.c_void_p, ffi.c_uint32], Tupu)
_lv_textarea_set_accepted_chars = _lib.lv_textarea_set_accepted_chars([ffi.c_void_p, ffi.c_char_p], Tupu)
_lv_textarea_set_cursor_pos   = _lib.lv_textarea_set_cursor_pos([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_textarea_get_cursor_pos   = _lib.lv_textarea_get_cursor_pos([ffi.c_void_p], ffi.c_uint32)
_lv_textarea_set_password_show_time = _lib.lv_textarea_set_password_show_time([ffi.c_void_p, ffi.c_uint16], Tupu)

# --- Widgets: Keyboard ---
_lv_keyboard_create      = _lib.lv_keyboard_create([ffi.c_void_p], ffi.c_void_p)
_lv_keyboard_set_textarea = _lib.lv_keyboard_set_textarea([ffi.c_void_p, ffi.c_void_p], Tupu)
_lv_keyboard_set_mode    = _lib.lv_keyboard_set_mode([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_keyboard_get_textarea = _lib.lv_keyboard_get_textarea([ffi.c_void_p], ffi.c_void_p)

# --- Widgets: Spinner ---
_lv_spinner_create     = _lib.lv_spinner_create([ffi.c_void_p], ffi.c_void_p)
_lv_spinner_set_anim_params = _lib.lv_spinner_set_anim_params([ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], Tupu)

# --- Widgets: Image ---
_lv_image_create      = _lib.lv_image_create([ffi.c_void_p], ffi.c_void_p)
_lv_image_set_src     = _lib.lv_image_set_src([ffi.c_void_p, ffi.c_void_p], Tupu)
# _lv_image_set_angle   = _lib.lv_image_set_angle([ffi.c_void_p, ffi.c_int16], None)
# _lv_image_set_zoom    = _lib.lv_image_set_zoom([ffi.c_void_p, ffi.c_uint16], None)
_lv_image_set_pivot   = _lib.lv_image_set_pivot([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_lv_image_set_antialias = _lib.lv_image_set_antialias([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_image_set_offset_x  = _lib.lv_image_set_offset_x([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_image_set_offset_y  = _lib.lv_image_set_offset_y([ffi.c_void_p, ffi.c_int32], Tupu)
_lv_image_get_src       = _lib.lv_image_get_src([ffi.c_void_p], ffi.c_void_p)

# --- Widgets: Line ---
_lv_line_create       = _lib.lv_line_create([ffi.c_void_p], ffi.c_void_p)
_lv_line_set_points   = _lib.lv_line_set_points([ffi.c_void_p, ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_line_set_y_invert = _lib.lv_line_set_y_invert([ffi.c_void_p, ffi.c_int32], Tupu)

# --- Widgets: Table ---
_lv_table_create        = _lib.lv_table_create([ffi.c_void_p], ffi.c_void_p)
_lv_table_set_cell_value = _lib.lv_table_set_cell_value([ffi.c_void_p, ffi.c_uint16, ffi.c_uint16, ffi.c_char_p], Tupu)
_lv_table_get_cell_value = _lib.lv_table_get_cell_value([ffi.c_void_p, ffi.c_uint16, ffi.c_uint16], ffi.c_char_p)
_lv_table_set_column_count = _lib.lv_table_set_column_count([ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_table_get_column_count = _lib.lv_table_get_column_count([ffi.c_void_p], ffi.c_uint16)
_lv_table_set_row_count    = _lib.lv_table_set_row_count([ffi.c_void_p, ffi.c_uint16], Tupu)
_lv_table_get_row_count    = _lib.lv_table_get_row_count([ffi.c_void_p], ffi.c_uint16)
_lv_table_set_column_width = _lib.lv_table_set_column_width([ffi.c_void_p, ffi.c_uint16, ffi.c_int32], Tupu)
_lv_table_get_selected_cell = _lib.lv_table_get_selected_cell([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)

# --- Widgets: List ---
_lv_list_create     = _lib.lv_list_create([ffi.c_void_p], ffi.c_void_p)
_lv_list_add_text   = _lib.lv_list_add_text([ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_lv_list_add_button = _lib.lv_list_add_button([ffi.c_void_p, ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_lv_list_get_button_text = _lib.lv_list_get_button_text([ffi.c_void_p, ffi.c_void_p], ffi.c_char_p)

# --- Widgets: Message box ---
_lv_msgbox_create         = _lib.lv_msgbox_create([ffi.c_void_p], ffi.c_void_p)
_lv_msgbox_add_title      = _lib.lv_msgbox_add_title([ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_lv_msgbox_add_text       = _lib.lv_msgbox_add_text( [ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_lv_msgbox_add_close_button = _lib.lv_msgbox_add_close_button([ffi.c_void_p], ffi.c_void_p)
_lv_msgbox_add_footer_button = _lib.lv_msgbox_add_footer_button([ffi.c_void_p, ffi.c_char_p], ffi.c_void_p)
_lv_msgbox_close          = _lib.lv_msgbox_close([ffi.c_void_p], Tupu)

# ==============================================================================
#  Style class
# ==============================================================================

ainisha Style:
    """
    Wraps lv_style_t.  Allocate, set properties, apply to one or more objects.

    Usage:
        s = Style()
        s.bg_color(color_hex(0x2196F3))
        s.text_color(COLOR_WHITE)
        s.radius(8)
        s.pad_all(10)
        btn.add_style(s)           # applies to LV_PART_MAIN | LV_STATE_DEFAULT
        btn.add_style(s, LV_PART_MAIN | LV_STATE_PRESSED)
        s.free()
    """
    fafanua __anza__(nafsi):
        nafsi._buf   = ffi.malloc(_SZ_STYLE)
        nafsi._freed = Uongo
        _lv_style_init(nafsi._buf)

    # --- background ---
    fafanua bg_color(nafsi, color):              _lv_style_set_bg_color(nafsi._buf, color)
    fafanua bg_opa(nafsi, opa):                  _lv_style_set_bg_opa(nafsi._buf, opa)
    fafanua bg_grad_color(nafsi, color):         _lv_style_set_bg_grad_color(nafsi._buf, color)
    fafanua bg_grad_dir(nafsi, dir_):            _lv_style_set_bg_grad_dir(nafsi._buf, dir_)
    fafanua bg_main_stop(nafsi, stop):           _lv_style_set_bg_main_stop(nafsi._buf, stop)
    fafanua bg_grad_stop(nafsi, stop):           _lv_style_set_bg_grad_stop(nafsi._buf, stop)

    # --- border ---
    fafanua border_color(nafsi, color):          _lv_style_set_border_color(nafsi._buf, color)
    fafanua border_width(nafsi, w):              _lv_style_set_border_width(nafsi._buf, w)
    fafanua border_opa(nafsi, opa):              _lv_style_set_border_opa(nafsi._buf, opa)
    fafanua border_side(nafsi, side):            _lv_style_set_border_side(nafsi._buf, side)

    # --- outline ---
    fafanua outline_color(nafsi, color):         _lv_style_set_outline_color(nafsi._buf, color)
    fafanua outline_width(nafsi, w):             _lv_style_set_outline_width(nafsi._buf, w)
    fafanua outline_pad(nafsi, p):               _lv_style_set_outline_pad(nafsi._buf, p)
    fafanua outline_opa(nafsi, opa):             _lv_style_set_outline_opa(nafsi._buf, opa)

    # --- shadow ---
    fafanua shadow_color(nafsi, color):          _lv_style_set_shadow_color(nafsi._buf, color)
    fafanua shadow_width(nafsi, w):              _lv_style_set_shadow_width(nafsi._buf, w)
    fafanua shadow_opa(nafsi, opa):              _lv_style_set_shadow_opa(nafsi._buf, opa)
    fafanua shadow_offset_x(nafsi, x):          _lv_style_set_shadow_offset_x(nafsi._buf, x)
    fafanua shadow_offset_y(nafsi, y):          _lv_style_set_shadow_offset_y(nafsi._buf, y)
    fafanua shadow_spread(nafsi, s):             _lv_style_set_shadow_spread(nafsi._buf, s)

    # --- text ---
    fafanua text_color(nafsi, color):            _lv_style_set_text_color(nafsi._buf, color)
    fafanua text_opa(nafsi, opa):                _lv_style_set_text_opa(nafsi._buf, opa)
    fafanua text_font(nafsi, font_ptr):          _lv_style_set_text_font(nafsi._buf, font_ptr)
    fafanua text_letter_space(nafsi, s):         _lv_style_set_text_letter_space(nafsi._buf, s)
    fafanua text_line_space(nafsi, s):           _lv_style_set_text_line_space(nafsi._buf, s)
    fafanua text_decor(nafsi, d):                _lv_style_set_text_decor(nafsi._buf, d)
    fafanua text_align(nafsi, a):                _lv_style_set_text_align(nafsi._buf, a)

    # --- padding ---
    fafanua pad_top(nafsi, v):                   _lv_style_set_pad_top(nafsi._buf, v)
    fafanua pad_bottom(nafsi, v):                _lv_style_set_pad_bottom(nafsi._buf, v)
    fafanua pad_left(nafsi, v):                  _lv_style_set_pad_left(nafsi._buf, v)
    fafanua pad_right(nafsi, v):                 _lv_style_set_pad_right(nafsi._buf, v)
    fafanua pad_row(nafsi, v):                   _lv_style_set_pad_row(nafsi._buf, v)
    fafanua pad_column(nafsi, v):                _lv_style_set_pad_column(nafsi._buf, v)
    fafanua pad_hor(nafsi, v):
        _lv_style_set_pad_left(nafsi._buf, v)
        _lv_style_set_pad_right(nafsi._buf, v)
    fafanua pad_ver(nafsi, v):
        _lv_style_set_pad_top(nafsi._buf, v)
        _lv_style_set_pad_bottom(nafsi._buf, v)
    fafanua pad_all(nafsi, v):
        nafsi.pad_hor(v)
        nafsi.pad_ver(v)
    fafanua pad_gap(nafsi, v):
        nafsi.pad_row(v)
        nafsi.pad_column(v)

    # --- margin ---
    fafanua margin_top(nafsi, v):                _lv_style_set_margin_top(nafsi._buf, v)
    fafanua margin_bottom(nafsi, v):             _lv_style_set_margin_bottom(nafsi._buf, v)
    fafanua margin_left(nafsi, v):               _lv_style_set_margin_left(nafsi._buf, v)
    fafanua margin_right(nafsi, v):              _lv_style_set_margin_right(nafsi._buf, v)

    # --- size and shape ---
    fafanua width(nafsi, v):                     _lv_style_set_width(nafsi._buf, v)
    fafanua min_width(nafsi, v):                 _lv_style_set_min_width(nafsi._buf, v)
    fafanua max_width(nafsi, v):                 _lv_style_set_max_width(nafsi._buf, v)
    fafanua height(nafsi, v):                    _lv_style_set_height(nafsi._buf, v)
    fafanua min_height(nafsi, v):               _lv_style_set_min_height(nafsi._buf, v)
    fafanua max_height(nafsi, v):               _lv_style_set_max_height(nafsi._buf, v)
    fafanua radius(nafsi, v):                    _lv_style_set_radius(nafsi._buf, v)
    fafanua clip_corner(nafsi, v):               _lv_style_set_clip_corner(nafsi._buf, v)
    fafanua opa(nafsi, v):                       _lv_style_set_opa(nafsi._buf, v)
    fafanua blend_mode(nafsi, v):                _lv_style_set_blend_mode(nafsi._buf, v)

    # --- transform ---
    fafanua transform_width(nafsi, v):           _lv_style_set_transform_width(nafsi._buf, v)
    fafanua transform_height(nafsi, v):          _lv_style_set_transform_height(nafsi._buf, v)
    fafanua translate_x(nafsi, v):              _lv_style_set_translate_x(nafsi._buf, v)
    fafanua translate_y(nafsi, v):              _lv_style_set_translate_y(nafsi._buf, v)
    fafanua transform_scale_x(nafsi, v):        _lv_style_set_transform_scale_x(nafsi._buf, v)
    fafanua transform_scale_y(nafsi, v):        _lv_style_set_transform_scale_y(nafsi._buf, v)
    fafanua transform_rotation(nafsi, v):        _lv_style_set_transform_rotation(nafsi._buf, v)
    fafanua transform_pivot_x(nafsi, v):        _lv_style_set_transform_pivot_x(nafsi._buf, v)
    fafanua transform_pivot_y(nafsi, v):        _lv_style_set_transform_pivot_y(nafsi._buf, v)

    # --- line ---
    fafanua line_color(nafsi, color):            _lv_style_set_line_color(nafsi._buf, color)
    fafanua line_width(nafsi, w):               _lv_style_set_line_width(nafsi._buf, w)
    fafanua line_dash_width(nafsi, w):           _lv_style_set_line_dash_width(nafsi._buf, w)
    fafanua line_dash_gap(nafsi, g):             _lv_style_set_line_dash_gap(nafsi._buf, g)
    fafanua line_rounded(nafsi, v):              _lv_style_set_line_rounded(nafsi._buf, v)
    fafanua line_opa(nafsi, v):                  _lv_style_set_line_opa(nafsi._buf, v)

    # --- arc ---
    fafanua arc_color(nafsi, color):             _lv_style_set_arc_color(nafsi._buf, color)
    fafanua arc_width(nafsi, w):                 _lv_style_set_arc_width(nafsi._buf, w)
    fafanua arc_rounded(nafsi, v):               _lv_style_set_arc_rounded(nafsi._buf, v)
    fafanua arc_opa(nafsi, v):                   _lv_style_set_arc_opa(nafsi._buf, v)

    # --- image ---
    fafanua image_opa(nafsi, v):                 _lv_style_set_image_opa(nafsi._buf, v)
    fafanua image_recolor(nafsi, color):         _lv_style_set_image_recolor(nafsi._buf, color)
    fafanua image_recolor_opa(nafsi, v):         _lv_style_set_image_recolor_opa(nafsi._buf, v)

    # --- layout ---
    fafanua layout(nafsi, v):                    _lv_style_set_layout(nafsi._buf, v)
    # def scrollbar_mode(self, v):            _lv_style_set_scrollbar_mode(self._buf, v)

    fafanua reset(nafsi):
        _lv_style_reset(nafsi._buf)

    fafanua free(nafsi):
        ikiwa sio nafsi._freed na nafsi._buf:
            _lv_style_reset(nafsi._buf)
            ffi.free(nafsi._buf)
            nafsi._buf   = Tupu
            nafsi._freed = Kweli

# ==============================================================================
#  Animation class
# ==============================================================================

_ANIM_PATH_MAP = {
    ANIM_PATH_LINEAR:      _lv_anim_path_linear,
    ANIM_PATH_EASE_IN:     _lv_anim_path_ease_in,
    ANIM_PATH_EASE_OUT:    _lv_anim_path_ease_out,
    ANIM_PATH_EASE_IN_OUT: _lv_anim_path_ease_in_out,
    ANIM_PATH_OVERSHOOT:   _lv_anim_path_overshoot,
    ANIM_PATH_BOUNCE:      _lv_anim_path_bounce,
    ANIM_PATH_STEP:        _lv_anim_path_step,
}

ainisha Anim:
    """
    Wraps lv_anim_t.

    Usage:
        a = Anim()
        a.set_var(obj.ptr)
        a.set_exec_cb(my_exec_cb)       # ffi.callback wrapping (obj_ptr, int32_t value)
        a.set_values(0, 100)
        a.set_duration(500)
        a.set_path(ANIM_PATH_EASE_IN_OUT)
        a.set_repeat_count(LV_ANIM_REPEAT_INFINITE)
        a.start()
    """
    fafanua __anza__(nafsi):
        nafsi._buf = ffi.malloc(_SZ_ANIM)
        nafsi._exec_cb_ref = Tupu
        nafsi._done_cb_ref = Tupu
        _lv_anim_init(nafsi._buf)

    fafanua set_var(nafsi, obj_ptr):
        _lv_anim_set_var(nafsi._buf, obj_ptr)

    fafanua set_exec_cb(nafsi, cb):
        """cb = ffi.callback(fn, None, [ffi.c_void_p, ffi.c_int32])"""
        nafsi._exec_cb_ref = cb
        _lv_anim_set_exec_cb(nafsi._buf, cb)

    fafanua set_values(nafsi, start, end):
        _lv_anim_set_values(nafsi._buf, start, end)

    fafanua set_duration(nafsi, ms):
        _lv_anim_set_duration(nafsi._buf, ms)

    fafanua set_path(nafsi, name):
        fn = _ANIM_PATH_MAP.get(name)
        ikiwa fn ni Tupu:
            ibua KosaLaThamani(umbiza_maneno("Unknown anim path: {name}"))
        _lv_anim_set_path_cb(nafsi._buf, fn)

    fafanua set_delay(nafsi, ms):
        _lv_anim_set_delay(nafsi._buf, ms)

    fafanua set_repeat_count(nafsi, cnt):
        _lv_anim_set_repeat_count(nafsi._buf, cnt)

    fafanua set_repeat_delay(nafsi, ms):
        _lv_anim_set_repeat_delay(nafsi._buf, ms)

    # def set_playback_duration(self, ms):
    #     _lv_anim_set_playback_duration(self._buf, ms)

    # def set_playback_delay(self, ms):
    #     _lv_anim_set_playback_delay(self._buf, ms)

    fafanua set_completed_cb(nafsi, cb):
        """cb = ffi.callback(fn, None, [ffi.c_void_p])"""
        nafsi._done_cb_ref = cb
        _lv_anim_set_completed_cb(nafsi._buf, cb)

    fafanua start(nafsi):
        """Start the animation. Returns C pointer to running lv_anim_t."""
        rudisha _lv_anim_start(nafsi._buf)

    @mbinu_tuli
    fafanua delete(obj_ptr, exec_cb=Tupu):
        """Stop animation(s) running on obj_ptr."""
        _lv_anim_delete(obj_ptr, exec_cb)

    @mbinu_tuli
    fafanua count_running():
        rudisha _lv_anim_count_running()

    fafanua free(nafsi):
        ikiwa nafsi._buf:
            ffi.free(nafsi._buf)
            nafsi._buf = Tupu

# ==============================================================================
#  Timer class
# ==============================================================================

ainisha Timer:
    """
    Wraps lv_timer_t.

    Usage:
        def on_tick(timer_ptr):
            print("tick!")
        cb  = ffi.callback(on_tick, None, [ffi.c_void_p])
        t   = Timer(cb, period_ms=500)
        # later:
        t.set_period(1000)
        t.pause()
        t.resume()
        t.delete()
    """
    fafanua __anza__(nafsi, cb, period_ms=1000, repeat_count=-1):
        nafsi._cb  = cb          # keep alive
        nafsi._ptr = _lv_timer_create(cb, period_ms, ffi.c_void_p(0))
        ikiwa repeat_count != -1:
            _lv_timer_set_repeat_count(nafsi._ptr, repeat_count)

    fafanua set_period(nafsi, ms):
        _lv_timer_set_period(nafsi._ptr, ms)

    fafanua reset(nafsi):
        _lv_timer_reset(nafsi._ptr)

    fafanua pause(nafsi):
        _lv_timer_pause(nafsi._ptr)

    fafanua resume(nafsi):
        _lv_timer_resume(nafsi._ptr)

    fafanua set_repeat_count(nafsi, cnt):
        _lv_timer_set_repeat_count(nafsi._ptr, cnt)

    fafanua delete(nafsi):
        ikiwa nafsi._ptr:
            _lv_timer_delete(nafsi._ptr)
            nafsi._ptr = Tupu

# ==============================================================================
#  Object base (Obj)
# ==============================================================================

ainisha Obj:
    """
    Base class wrapping lv_obj_t.  All widget classes extend this.
    Can also be used directly to create a plain container.

    Usage:
        scr  = screen_active()
        cont = Obj(scr.ptr)
        cont.set_size(200, 100)
        cont.center()
    """
    fafanua __anza__(nafsi, parent_ptr=Tupu):
        ikiwa parent_ptr ni Tupu:
            parent_ptr = _lv_screen_active()
        nafsi.ptr        = _lv_obj_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    # --- geometry ---
    fafanua set_pos(nafsi, x, y):                _lv_obj_set_pos(nafsi.ptr, x, y)
    fafanua set_x(nafsi, x):                     _lv_obj_set_x(nafsi.ptr, x)
    fafanua set_y(nafsi, y):                     _lv_obj_set_y(nafsi.ptr, y)
    fafanua set_size(nafsi, w, h):               _lv_obj_set_size(nafsi.ptr, w, h)
    fafanua set_width(nafsi, w):                 _lv_obj_set_width(nafsi.ptr, w)
    fafanua set_height(nafsi, h):               _lv_obj_set_height(nafsi.ptr, h)
    fafanua set_align(nafsi, align):             _lv_obj_set_align(nafsi.ptr, align)
    fafanua align(nafsi, align, x_ofs=0, y_ofs=0):
        _lv_obj_align(nafsi.ptr, align, x_ofs, y_ofs)
    fafanua align_to(nafsi, base_ptr, align, x_ofs=0, y_ofs=0):
        _lv_obj_align_to(nafsi.ptr, base_ptr, align, x_ofs, y_ofs)
    fafanua center(nafsi):                       _lv_obj_center(nafsi.ptr)
    fafanua get_x(nafsi):                        rudisha _lv_obj_get_x(nafsi.ptr)
    fafanua get_y(nafsi):                        rudisha _lv_obj_get_y(nafsi.ptr)
    fafanua get_width(nafsi):                    rudisha _lv_obj_get_width(nafsi.ptr)
    fafanua get_height(nafsi):                   rudisha _lv_obj_get_height(nafsi.ptr)
    fafanua get_content_width(nafsi):            rudisha _lv_obj_get_content_width(nafsi.ptr)
    fafanua get_content_height(nafsi):           rudisha _lv_obj_get_content_height(nafsi.ptr)

    # --- hierarchy ---
    fafanua get_parent(nafsi):                   rudisha _lv_obj_get_parent(nafsi.ptr)
    fafanua get_child(nafsi, index):             rudisha _lv_obj_get_child(nafsi.ptr, index)
    fafanua get_child_count(nafsi):              rudisha _lv_obj_get_child_count(nafsi.ptr)
    fafanua set_parent(nafsi, parent_ptr):       _lv_obj_set_parent(nafsi.ptr, parent_ptr)
    # def move_foreground(self):              _lv_obj_move_foreground(self.ptr)
    # def move_background(self):              _lv_obj_move_background(self.ptr)
    fafanua move_to_index(nafsi, index):         _lv_obj_move_to_index(nafsi.ptr, index)

    # --- style ---
    fafanua add_style(nafsi, style, selector=0):
        """style can be a Style instance or a raw C pointer."""
        ptr = style._buf ikiwa ni_sampuli(style, Style) ingine style
        nafsi._styles.append(style)
        _lv_obj_add_style(nafsi.ptr, ptr, selector)

    fafanua remove_style(nafsi, style, selector=0):
        ptr = style._buf ikiwa ni_sampuli(style, Style) ingine style
        _lv_obj_remove_style(nafsi.ptr, ptr, selector)

    fafanua remove_style_all(nafsi):
        _lv_obj_remove_style_all(nafsi.ptr)

    # --- flags ---
    fafanua add_flag(nafsi, flag):               _lv_obj_add_flag(nafsi.ptr, flag)
    fafanua remove_flag(nafsi, flag):            _lv_obj_remove_flag(nafsi.ptr, flag)
    fafanua has_flag(nafsi, flag):               rudisha _lv_obj_has_flag(nafsi.ptr, flag) != 0
    fafanua show(nafsi):                         nafsi.remove_flag(LV_OBJ_FLAG_HIDDEN)
    fafanua hide(nafsi):                         nafsi.add_flag(LV_OBJ_FLAG_HIDDEN)
    fafanua is_visible(nafsi):                   rudisha _lv_obj_is_visible(nafsi.ptr) != 0

    # --- state ---
    fafanua add_state(nafsi, state):             _lv_obj_add_state(nafsi.ptr, state)
    fafanua remove_state(nafsi, state):          _lv_obj_remove_state(nafsi.ptr, state)
    fafanua has_state(nafsi, state):             rudisha _lv_obj_has_state(nafsi.ptr, state) != 0

    # --- events ---
    fafanua on(nafsi, event_code, callback, user_data=Tupu):
        """
        Register an event callback.
        callback receives a single event_ptr argument.
        Returns the C event descriptor (can be passed to off()).
        """
        cb  = ffi.callback(callback, Tupu, [ffi.c_void_p])
        ud  = user_data ikiwa user_data ni sio Tupu ingine ffi.c_void_p(0)
        desc = _lv_obj_add_event_cb(nafsi.ptr, cb, event_code, ud)
        nafsi._event_cbs.append(cb)   # keep alive
        rudisha desc

    fafanua off(nafsi, callback):
        _lv_obj_remove_event_cb(nafsi.ptr, callback)

    fafanua send_event(nafsi, event_code, param=Tupu):
        p = param ikiwa param ni sio Tupu ingine ffi.c_void_p(0)
        _lv_obj_send_event(nafsi.ptr, event_code, p)

    # --- user data ---
    fafanua set_user_data(nafsi, ptr):           _lv_obj_set_user_data(nafsi.ptr, ptr)
    fafanua get_user_data(nafsi):                rudisha _lv_obj_get_user_data(nafsi.ptr)

    # --- scroll ---
    fafanua scroll_to(nafsi, x, y, anim=LV_ANIM_ON):
        _lv_obj_scroll_to(nafsi.ptr, x, y, anim)
    fafanua scroll_to_view(nafsi, anim=LV_ANIM_ON):
        _lv_obj_scroll_to_view(nafsi.ptr, anim)
    fafanua set_scrollbar_mode(nafsi, mode):
        _lv_obj_set_scrollbar_mode(nafsi.ptr, mode)
    fafanua set_scroll_snap_x(nafsi, snap):      _lv_obj_set_scroll_snap_x(nafsi.ptr, snap)
    fafanua set_scroll_snap_y(nafsi, snap):      _lv_obj_set_scroll_snap_y(nafsi.ptr, snap)

    # --- layout ---
    fafanua set_flex_flow(nafsi, flow):          _lv_obj_set_flex_flow(nafsi.ptr, flow)
    fafanua set_flex_align(nafsi, main, cross, track):
        _lv_obj_set_flex_align(nafsi.ptr, main, cross, track)
    fafanua set_flex_grow(nafsi, grow):          _lv_obj_set_flex_grow(nafsi.ptr, grow)

    # --- misc ---
    fafanua invalidate(nafsi):                   _lv_obj_invalidate(nafsi.ptr)
    fafanua clean(nafsi):                        _lv_obj_clean(nafsi.ptr)

    fafanua delete(nafsi):
        ikiwa nafsi.ptr:
            _lv_obj_delete(nafsi.ptr)
            nafsi.ptr = Tupu

# ==============================================================================
#  Widget classes
# ==============================================================================

ainisha Button(Obj):
    """
    Usage:
        btn = Button(parent_ptr)
        btn.set_size(120, 50)
        btn.center()
        btn.on(LV_EVENT_CLICKED, lambda e: print("clicked!"))
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_button_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []


ainisha Label(Obj):
    """
    Usage:
        lbl = Label(parent_ptr)
        lbl.set_text("Hello LVGL!")
        lbl.center()
    """
    fafanua __anza__(nafsi, parent_ptr, text=""):
        nafsi.ptr        = _lv_label_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        ikiwa text:
            nafsi.set_text(text)

    fafanua set_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_label_set_text(nafsi.ptr, text)

    fafanua get_text(nafsi):
        raw = _lv_label_get_text(nafsi.ptr)
        rudisha _text_value(raw)

    fafanua set_long_mode(nafsi, mode):
        _lv_label_set_long_mode(nafsi.ptr, mode)

    fafanua set_recolor(nafsi, enabled):
        _lv_label_set_recolor(nafsi.ptr, 1 ikiwa enabled ingine 0)

    fafanua ins_text(nafsi, pos, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_label_ins_text(nafsi.ptr, pos, text)

    fafanua cut_text(nafsi, pos, count):
        _lv_label_cut_text(nafsi.ptr, pos, count)


ainisha Slider(Obj):
    """
    Usage:
        s = Slider(parent_ptr)
        s.set_range(0, 100)
        s.set_value(50, LV_ANIM_OFF)
        s.on(LV_EVENT_VALUE_CHANGED, lambda e: print(s.get_value()))
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_slider_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_value(nafsi, val, anim=LV_ANIM_OFF):
        _lv_slider_set_value(nafsi.ptr, val, anim)

    fafanua set_range(nafsi, min_, max_):
        _lv_slider_set_range(nafsi.ptr, min_, max_)

    fafanua set_mode(nafsi, mode):
        _lv_slider_set_mode(nafsi.ptr, mode)

    fafanua get_value(nafsi):        rudisha _lv_slider_get_value(nafsi.ptr)
    fafanua get_min_value(nafsi):    rudisha _lv_slider_get_min_value(nafsi.ptr)
    fafanua get_max_value(nafsi):    rudisha _lv_slider_get_max_value(nafsi.ptr)
    fafanua is_dragged(nafsi):       rudisha _lv_slider_is_dragged(nafsi.ptr) != 0


ainisha Checkbox(Obj):
    """
    Usage:
        cb = Checkbox(parent_ptr, "Accept terms")
        cb.on(LV_EVENT_VALUE_CHANGED, lambda e: print(cb.is_checked()))
    """
    fafanua __anza__(nafsi, parent_ptr, text=""):
        nafsi.ptr        = _lv_checkbox_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        ikiwa text:
            nafsi.set_text(text)

    fafanua set_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_checkbox_set_text(nafsi.ptr, text)

    fafanua get_text(nafsi):
        raw = _lv_checkbox_get_text(nafsi.ptr)
        rudisha _text_value(raw)

    fafanua check(nafsi):        nafsi.add_state(LV_STATE_CHECKED)
    fafanua uncheck(nafsi):      nafsi.remove_state(LV_STATE_CHECKED)
    fafanua is_checked(nafsi):   rudisha nafsi.has_state(LV_STATE_CHECKED)


ainisha Switch(Obj):
    """
    Usage:
        sw = Switch(parent_ptr)
        sw.on(LV_EVENT_VALUE_CHANGED, lambda e: print(sw.is_on()))
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_switch_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua turn_on(nafsi, anim=LV_ANIM_ON):
        nafsi.add_state(LV_STATE_CHECKED)

    fafanua turn_off(nafsi, anim=LV_ANIM_ON):
        nafsi.remove_state(LV_STATE_CHECKED)

    fafanua toggle(nafsi):
        ikiwa nafsi.is_on():
            nafsi.turn_off()
        ingine:
            nafsi.turn_on()

    fafanua is_on(nafsi):
        rudisha nafsi.has_state(LV_STATE_CHECKED)


ainisha Arc(Obj):
    """
    Usage:
        a = Arc(parent_ptr)
        a.set_range(0, 360)
        a.set_value(90)
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_arc_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_value(nafsi, val):               _lv_arc_set_value(nafsi.ptr, val)
    fafanua set_range(nafsi, min_, max_):        _lv_arc_set_range(nafsi.ptr, min_, max_)
    fafanua set_angles(nafsi, start, end):       _lv_arc_set_angles(nafsi.ptr, start, end)
    fafanua set_bg_angles(nafsi, start, end):    _lv_arc_set_bg_angles(nafsi.ptr, start, end)
    fafanua set_rotation(nafsi, rot):            _lv_arc_set_rotation(nafsi.ptr, rot)
    fafanua set_mode(nafsi, mode):               _lv_arc_set_mode(nafsi.ptr, mode)
    fafanua set_change_rate(nafsi, rate):        _lv_arc_set_change_rate(nafsi.ptr, rate)
    fafanua get_value(nafsi):                    rudisha _lv_arc_get_value(nafsi.ptr)
    fafanua get_min_value(nafsi):                rudisha _lv_arc_get_min_value(nafsi.ptr)
    fafanua get_max_value(nafsi):                rudisha _lv_arc_get_max_value(nafsi.ptr)


ainisha Bar(Obj):
    """
    Usage:
        b = Bar(parent_ptr)
        b.set_range(0, 100)
        b.set_value(70, LV_ANIM_OFF)
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_bar_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_value(nafsi, val, anim=LV_ANIM_OFF):
        _lv_bar_set_value(nafsi.ptr, val, anim)

    fafanua set_start_value(nafsi, val, anim=LV_ANIM_OFF):
        _lv_bar_set_start_value(nafsi.ptr, val, anim)

    fafanua set_range(nafsi, min_, max_):        _lv_bar_set_range(nafsi.ptr, min_, max_)
    fafanua set_mode(nafsi, mode):               _lv_bar_set_mode(nafsi.ptr, mode)
    fafanua get_value(nafsi):                    rudisha _lv_bar_get_value(nafsi.ptr)
    fafanua get_start_value(nafsi):              rudisha _lv_bar_get_start_value(nafsi.ptr)
    fafanua get_min_value(nafsi):                rudisha _lv_bar_get_min_value(nafsi.ptr)
    fafanua get_max_value(nafsi):                rudisha _lv_bar_get_max_value(nafsi.ptr)


ainisha Dropdown(Obj):
    """
    Usage:
        dd = Dropdown(parent_ptr)
        dd.set_options("Apple\nBanana\nCherry")
        dd.on(LV_EVENT_VALUE_CHANGED, lambda e: print(dd.get_selected_str()))
    """
    fafanua __anza__(nafsi, parent_ptr, options=""):
        nafsi.ptr        = _lv_dropdown_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        ikiwa options:
            nafsi.set_options(options)

    fafanua set_options(nafsi, opts):
        ikiwa ni_sampuli(opts, maneno):
            opts = opts.encode("utf-8")
        _lv_dropdown_set_options(nafsi.ptr, opts)

    fafanua add_option(nafsi, text, pos=0xFFFFFFFF):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_dropdown_add_option(nafsi.ptr, text, pos)

    fafanua set_selected(nafsi, idx):            _lv_dropdown_set_selected(nafsi.ptr, idx)
    fafanua get_selected(nafsi):                 rudisha _lv_dropdown_get_selected(nafsi.ptr)
    fafanua get_option_count(nafsi):             rudisha _lv_dropdown_get_option_count(nafsi.ptr)
    fafanua set_dir(nafsi, dir_):               _lv_dropdown_set_dir(nafsi.ptr, dir_)
    fafanua open(nafsi):                         _lv_dropdown_open(nafsi.ptr)
    fafanua close(nafsi):                        _lv_dropdown_close(nafsi.ptr)
    fafanua is_open(nafsi):                      rudisha _lv_dropdown_is_open(nafsi.ptr) != 0

    fafanua get_selected_str(nafsi, max_len=64):
        buf = ffi.malloc(max_len)
        jaribu:
            _lv_dropdown_get_selected_str(nafsi.ptr, buf, max_len)
            raw = ffi.buffer_to_bytes(buf, max_len)
            text = ""
            kwa b katika raw:
                ikiwa b == 0:
                    vunja
                text = text + herufi(b)
            rudisha text
        mwishowe:
            ffi.free(buf)


ainisha Roller(Obj):
    """
    Usage:
        r = Roller(parent_ptr, "Mon\nTue\nWed\nThu\nFri")
        r.set_visible_row_count(3)
        r.on(LV_EVENT_VALUE_CHANGED, lambda e: print(r.get_selected_str()))
    """
    fafanua __anza__(nafsi, parent_ptr, options="", mode=LV_ROLLER_MODE_NORMAL):
        nafsi.ptr        = _lv_roller_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        ikiwa options:
            nafsi.set_options(options, mode)

    fafanua set_options(nafsi, opts, mode=LV_ROLLER_MODE_NORMAL):
        ikiwa ni_sampuli(opts, maneno):
            opts = opts.encode("utf-8")
        _lv_roller_set_options(nafsi.ptr, opts, mode)

    fafanua set_selected(nafsi, idx, anim=LV_ANIM_ON):
        _lv_roller_set_selected(nafsi.ptr, idx, anim)

    fafanua set_visible_row_count(nafsi, n):     _lv_roller_set_visible_row_count(nafsi.ptr, n)
    fafanua get_selected(nafsi):                 rudisha _lv_roller_get_selected(nafsi.ptr)
    fafanua get_option_count(nafsi):             rudisha _lv_roller_get_option_count(nafsi.ptr)

    fafanua get_selected_str(nafsi, max_len=64):
        buf = ffi.malloc(max_len)
        jaribu:
            _lv_roller_get_selected_str(nafsi.ptr, buf, max_len)
            raw = ffi.buffer_to_bytes(buf, max_len)
            text = ""
            kwa b katika raw:
                ikiwa b == 0:
                    vunja
                text = text + herufi(b)
            rudisha text
        mwishowe:
            ffi.free(buf)


ainisha Textarea(Obj):
    """
    Usage:
        ta = Textarea(parent_ptr)
        ta.set_one_line(True)
        ta.set_placeholder_text("Type here...")
        ta.on(LV_EVENT_VALUE_CHANGED, lambda e: print(ta.get_text()))
    """
    fafanua __anza__(nafsi, parent_ptr, text=""):
        nafsi.ptr        = _lv_textarea_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        ikiwa text:
            nafsi.set_text(text)

    fafanua set_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_textarea_set_text(nafsi.ptr, text)

    fafanua get_text(nafsi):
        raw = _lv_textarea_get_text(nafsi.ptr)
        rudisha _text_value(raw)

    fafanua add_char(nafsi, c):
        _lv_textarea_add_char(nafsi.ptr, nambari_ya_herufi(c) ikiwa ni_sampuli(c, maneno) ingine c)

    fafanua add_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_textarea_add_text(nafsi.ptr, text)

    fafanua delete_char(nafsi):                  _lv_textarea_delete_char(nafsi.ptr)
    fafanua delete_char_forward(nafsi):          _lv_textarea_delete_char_forward(nafsi.ptr)

    fafanua set_placeholder_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_textarea_set_placeholder_text(nafsi.ptr, text)

    fafanua set_one_line(nafsi, en):
        _lv_textarea_set_one_line(nafsi.ptr, 1 ikiwa en ingine 0)

    fafanua set_password_mode(nafsi, en):
        _lv_textarea_set_password_mode(nafsi.ptr, 1 ikiwa en ingine 0)

    fafanua set_max_length(nafsi, n):            _lv_textarea_set_max_length(nafsi.ptr, n)

    fafanua set_accepted_chars(nafsi, chars):
        ikiwa ni_sampuli(chars, maneno):
            chars = chars.encode("utf-8")
        _lv_textarea_set_accepted_chars(nafsi.ptr, chars)

    fafanua set_cursor_pos(nafsi, pos):          _lv_textarea_set_cursor_pos(nafsi.ptr, pos)
    fafanua get_cursor_pos(nafsi):               rudisha _lv_textarea_get_cursor_pos(nafsi.ptr)
    fafanua set_password_show_time(nafsi, ms):   _lv_textarea_set_password_show_time(nafsi.ptr, ms)


ainisha Keyboard(Obj):
    """
    Usage:
        ta  = Textarea(scr.ptr)
        kb  = Keyboard(scr.ptr)
        kb.set_textarea(ta)
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_keyboard_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_textarea(nafsi, ta):
        ptr = ta.ptr ikiwa ni_sampuli(ta, Obj) ingine ta
        _lv_keyboard_set_textarea(nafsi.ptr, ptr)

    fafanua set_mode(nafsi, mode):               _lv_keyboard_set_mode(nafsi.ptr, mode)
    fafanua get_textarea(nafsi):                 rudisha _lv_keyboard_get_textarea(nafsi.ptr)


ainisha Spinner(Obj):
    """
    Usage:
        sp = Spinner(parent_ptr)
        sp.set_anim_params(arc_length=60, speed=1000)
        sp.set_size(80, 80)
        sp.center()
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_spinner_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_anim_params(nafsi, arc_length=60, speed=1000):
        _lv_spinner_set_anim_params(nafsi.ptr, arc_length, speed)


ainisha Image(Obj):
    """
    Usage:
        img = Image(parent_ptr)
        img.set_src(b"path/to/image.png")   # file path or lv_image_dsc_t ptr
        img.set_zoom(384)                    # 256=100%, 384=150%
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_image_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_src(nafsi, src):
        ikiwa ni_sampuli(src, (maneno, baiti)):
            ikiwa ni_sampuli(src, maneno):
                src = src.encode("utf-8")
            _lv_image_set_src(nafsi.ptr, src)
        ingine:
            _lv_image_set_src(nafsi.ptr, src)  # raw C ptr (lv_image_dsc_t*)

    # def set_angle(self, angle):             _lv_image_set_angle(self.ptr, angle)
    # def set_zoom(self, zoom):               _lv_image_set_zoom(self.ptr, zoom)
    fafanua set_pivot(nafsi, x, y):              _lv_image_set_pivot(nafsi.ptr, x, y)
    fafanua set_antialias(nafsi, en):            _lv_image_set_antialias(nafsi.ptr, 1 ikiwa en ingine 0)
    fafanua set_offset_x(nafsi, x):             _lv_image_set_offset_x(nafsi.ptr, x)
    fafanua set_offset_y(nafsi, y):             _lv_image_set_offset_y(nafsi.ptr, y)
    fafanua get_src(nafsi):                      rudisha _lv_image_get_src(nafsi.ptr)


ainisha Line(Obj):
    """
    Usage:
        pts  = make_points([(0,0),(100,50),(200,0)])
        line = Line(parent_ptr)
        line.set_points(pts, 3)
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_line_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []
        nafsi._points_buf = Tupu

    fafanua set_points(nafsi, points_ptr, count):
        """points_ptr: raw C buffer of lv_point_t structs (int32 x, int32 y each)."""
        _lv_line_set_points(nafsi.ptr, points_ptr, count)

    fafanua set_points_list(nafsi, points):
        """
        Convenience: accepts a list of (x, y) tuples.
        Allocates and keeps the buffer alive on the Line instance.
        """
        ikiwa nafsi._points_buf:
            ffi.free(nafsi._points_buf)
        n   = urefu(points)
        buf = ffi.malloc(n * 8)  # 2 × int32 per point
        kwa i katika pengo(n):
            ffi.write_memory_with_offset(buf, i * 8,     ffi.c_int32, points[i][0])
            ffi.write_memory_with_offset(buf, i * 8 + 4, ffi.c_int32, points[i][1])
        nafsi._points_buf = buf
        _lv_line_set_points(nafsi.ptr, buf, n)

    fafanua set_y_invert(nafsi, en):
        _lv_line_set_y_invert(nafsi.ptr, 1 ikiwa en ingine 0)

    fafanua delete(nafsi):
        ikiwa nafsi._points_buf:
            ffi.free(nafsi._points_buf)
            nafsi._points_buf = Tupu
        bora().delete()


ainisha Table(Obj):
    """
    Usage:
        t = Table(parent_ptr)
        t.set_column_count(3)
        t.set_row_count(4)
        t.set_cell_value(0, 0, "Name")
        t.set_column_width(0, 100)
        t.on(LV_EVENT_VALUE_CHANGED, lambda e: print(t.get_selected_cell()))
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_table_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua set_cell_value(nafsi, row, col, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        _lv_table_set_cell_value(nafsi.ptr, row, col, text)

    fafanua get_cell_value(nafsi, row, col):
        raw = _lv_table_get_cell_value(nafsi.ptr, row, col)
        rudisha _text_value(raw)

    fafanua set_column_count(nafsi, n):          _lv_table_set_column_count(nafsi.ptr, n)
    fafanua get_column_count(nafsi):             rudisha _lv_table_get_column_count(nafsi.ptr)
    fafanua set_row_count(nafsi, n):             _lv_table_set_row_count(nafsi.ptr, n)
    fafanua get_row_count(nafsi):                rudisha _lv_table_get_row_count(nafsi.ptr)
    fafanua set_column_width(nafsi, col, w):     _lv_table_set_column_width(nafsi.ptr, col, w)

    fafanua get_selected_cell(nafsi):
        """Returns (row, col) tuple of the currently selected cell."""
        row_buf = ffi.malloc(4)
        col_buf = ffi.malloc(4)
        jaribu:
            _lv_table_get_selected_cell(nafsi.ptr, row_buf, col_buf)
            row_b = ffi.buffer_to_bytes(row_buf, 4)
            col_b = ffi.buffer_to_bytes(col_buf, 4)
            row = row_b[0] | (row_b[1] << 8) | (row_b[2] << 16) | (row_b[3] << 24)
            col = col_b[0] | (col_b[1] << 8) | (col_b[2] << 16) | (col_b[3] << 24)
            rudisha (row, col)
        mwishowe:
            ffi.free(row_buf)
            ffi.free(col_buf)


ainisha List(Obj):
    """
    Usage:
        lst = List(parent_ptr)
        lst.set_size(200, 300)
        lst.add_text("Fruits")
        b1 = lst.add_button(None, "Apple")
        b2 = lst.add_button(None, "Banana")
        b1.on(LV_EVENT_CLICKED, lambda e: print("Apple!"))
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_list_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua add_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        ptr = _lv_list_add_text(nafsi.ptr, text)
        obj = Label.__tengeneza__(Label)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua add_button(nafsi, icon_ptr, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        icon = icon_ptr ikiwa icon_ptr ni sio Tupu ingine ffi.c_void_p(0)
        ptr  = _lv_list_add_button(nafsi.ptr, icon, text)
        obj  = Button.__tengeneza__(Button)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua get_button_text(nafsi, btn):
        ptr = btn.ptr ikiwa ni_sampuli(btn, Obj) ingine btn
        raw = _lv_list_get_button_text(nafsi.ptr, ptr)
        rudisha _text_value(raw)


ainisha Msgbox(Obj):
    """
    Usage:
        mb = Msgbox(scr.ptr)
        mb.add_title("Warning")
        mb.add_text("Are you sure you want to delete this file?")
        ok  = mb.add_footer_button("OK")
        no  = mb.add_footer_button("Cancel")
        ok.on(LV_EVENT_CLICKED, lambda e: mb.close())
    """
    fafanua __anza__(nafsi, parent_ptr):
        nafsi.ptr        = _lv_msgbox_create(parent_ptr)
        nafsi._event_cbs = []
        nafsi._styles    = []

    fafanua add_title(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        ptr = _lv_msgbox_add_title(nafsi.ptr, text)
        obj = Label.__tengeneza__(Label)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua add_text(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        ptr = _lv_msgbox_add_text(nafsi.ptr, text)
        obj = Label.__tengeneza__(Label)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua add_close_button(nafsi):
        ptr = _lv_msgbox_add_close_button(nafsi.ptr)
        obj = Button.__tengeneza__(Button)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua add_footer_button(nafsi, text):
        ikiwa ni_sampuli(text, maneno):
            text = text.encode("utf-8")
        ptr = _lv_msgbox_add_footer_button(nafsi.ptr, text)
        obj = Button.__tengeneza__(Button)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua close(nafsi):
        _lv_msgbox_close(nafsi.ptr)
        nafsi.ptr = Tupu

# ==============================================================================
#  Display and Input
# ==============================================================================

ainisha Display:
    """
    Wraps lv_display_t.

    Usage:
        disp = Display(800, 480)
        buf  = ffi.malloc(800 * 480 * 4)
        disp.set_buffers(buf, None, 800*480*4, LV_DISPLAY_RENDER_MODE_FULL)

        def my_flush(disp_ptr, area_ptr, px_map):
            # blit px_map to hardware
            Display.flush_ready_ptr(disp_ptr)

        disp.set_flush_cb(my_flush)
    """
    fafanua __anza__(nafsi, w, h):
        nafsi.ptr  = _lv_display_create(w, h)
        nafsi.w    = w
        nafsi.h    = h
        nafsi._flush_cb = Tupu

    fafanua set_buffers(nafsi, buf1, buf2, size, mode=LV_DISPLAY_RENDER_MODE_PARTIAL):
        b2 = buf2 ikiwa buf2 ni sio Tupu ingine ffi.c_void_p(0)
        _lv_display_set_buffers(nafsi.ptr, buf1, b2, size, mode)

    fafanua set_flush_cb(nafsi, fn):
        """fn(disp_ptr, area_ptr, px_map_ptr)"""
        cb = ffi.callback(fn, Tupu, [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p])
        nafsi._flush_cb = cb
        _lv_display_set_flush_cb(nafsi.ptr, cb)

    @mbinu_tuli
    fafanua flush_ready_ptr(disp_ptr):
        """Call from inside flush callback to signal completion."""
        _lv_display_flush_ready(disp_ptr)

    fafanua flush_ready(nafsi):
        _lv_display_flush_ready(nafsi.ptr)

    fafanua set_resolution(nafsi, w, h):
        _lv_display_set_resolution(nafsi.ptr, w, h)

    fafanua get_width(nafsi):
        rudisha _lv_display_get_horizontal_resolution(nafsi.ptr)

    fafanua get_height(nafsi):
        rudisha _lv_display_get_vertical_resolution(nafsi.ptr)

    fafanua set_rotation(nafsi, rot):
        _lv_display_set_rotation(nafsi.ptr, rot)

    fafanua set_default(nafsi):
        _lv_display_set_default(nafsi.ptr)

    fafanua get_screen_active(nafsi):
        ptr = _lv_display_get_screen_active(nafsi.ptr)
        obj = Obj.__tengeneza__(Obj)
        obj.ptr        = ptr
        obj._event_cbs = []
        obj._styles    = []
        rudisha obj

    fafanua delete(nafsi):
        ikiwa nafsi.ptr:
            _lv_display_delete(nafsi.ptr)
            nafsi.ptr = Tupu


ainisha InputDevice:
    """
    Wraps lv_indev_t.

    Usage:
        indev = InputDevice(LV_INDEV_TYPE_POINTER)
        indev.set_display(disp)

        def read_cb(indev_ptr, data_ptr):
            x, y = get_touch()
            InputDevice.write_pointer(data_ptr, x, y, LV_INDEV_STATE_PRESSED)

        indev.set_read_cb(read_cb)
    """
    fafanua __anza__(nafsi, type_=LV_INDEV_TYPE_POINTER):
        nafsi.ptr     = _lv_indev_create()
        nafsi._read_cb = Tupu
        _lv_indev_set_type(nafsi.ptr, type_)

    fafanua set_read_cb(nafsi, fn):
        """fn(indev_ptr, data_ptr)"""
        cb = ffi.callback(fn, Tupu, [ffi.c_void_p, ffi.c_void_p])
        nafsi._read_cb = cb
        _lv_indev_set_read_cb(nafsi.ptr, cb)

    fafanua set_display(nafsi, disp):
        ptr = disp.ptr ikiwa ni_sampuli(disp, Display) ingine disp
        _lv_indev_set_display(nafsi.ptr, ptr)

    fafanua reset(nafsi, obj_ptr=Tupu):
        p = obj_ptr ikiwa obj_ptr ni sio Tupu ingine ffi.c_void_p(0)
        _lv_indev_reset(nafsi.ptr, p)

    @mbinu_tuli
    fafanua write_pointer(data_ptr, x, y, state):
        """
        Write x, y, state into lv_indev_data_t.

        Layout in LVGL v9.5 (64-bit):
          0:  gesture_type[6] (6 * 4 bytes)
         24:  gesture_data[6] (6 * 8 bytes)
         72:  uint32 state (LV_INDEV_STATE_PR/REL)
         76:  int32 point.x
         80:  int32 point.y
         84:  uint32 key
         88:  uint32 btn_id
         92:  int16 enc_diff
         96:  uint32 timestamp
        100:  bool continue_reading
        """
        ffi.write_memory_with_offset(data_ptr, 72, ffi.c_uint32, state)
        ffi.write_memory_with_offset(data_ptr, 76, ffi.c_int32, x)
        ffi.write_memory_with_offset(data_ptr, 80, ffi.c_int32, y)

        # Ensure 'continue_reading' is False to prevent infinite loops
        ffi.write_memory_with_offset(data_ptr, 100, ffi.c_uint8, 0)

    fafanua delete(nafsi):
        ikiwa nafsi.ptr:
            _lv_indev_delete(nafsi.ptr)
            nafsi.ptr = Tupu

# ==============================================================================
#  Event helpers
# ==============================================================================

fafanua event_get_code(event_ptr):
    rudisha _lv_event_get_code(event_ptr)

fafanua event_get_target(event_ptr):
    rudisha _lv_event_get_target(event_ptr)

fafanua event_get_current_target(event_ptr):
    rudisha _lv_event_get_current_target(event_ptr)

fafanua event_get_user_data(event_ptr):
    rudisha _lv_event_get_user_data(event_ptr)

fafanua event_get_param(event_ptr):
    rudisha _lv_event_get_param(event_ptr)

fafanua event_stop_bubbling(event_ptr):
    _lv_event_stop_bubbling(event_ptr)

fafanua event_stop_processing(event_ptr):
    _lv_event_stop_processing(event_ptr)

# ==============================================================================
#  Screen helpers
# ==============================================================================

fafanua screen_active():
    """Return the active screen as an Obj wrapper."""
    ptr = _lv_screen_active()
    obj = Obj.__tengeneza__(Obj)
    obj.ptr        = ptr
    obj._event_cbs = []
    obj._styles    = []
    rudisha obj

fafanua screen_load(scr):
    ptr = scr.ptr ikiwa ni_sampuli(scr, Obj) ingine scr
    _lv_screen_load(ptr)

fafanua screen_load_anim(scr, anim_type, time_ms, delay_ms, auto_del=Uongo):
    ptr = scr.ptr ikiwa ni_sampuli(scr, Obj) ingine scr
    _lv_screen_load_anim(ptr, anim_type, time_ms, delay_ms, 1 ikiwa auto_del ingine 0)

fafanua new_screen():
    """Create a blank new screen object."""
    obj = Obj.__tengeneza__(Obj)
    obj.ptr        = _lv_obj_create(ffi.c_void_p(0))
    obj._event_cbs = []
    obj._styles    = []
    rudisha obj

# ==============================================================================
#  Core helpers
# ==============================================================================

fafanua init():
    """Initialize the LVGL library. Call once at startup."""
    _lv_init()

fafanua deinit():
    """De-initialize LVGL."""
    _lv_deinit()

fafanua tick_inc(ms):
    """Inform LVGL that `ms` milliseconds have elapsed. Call regularly."""
    _lv_tick_inc(ms)

fafanua tick_get():
    """Return the current LVGL tick count in milliseconds."""
    rudisha _lv_tick_get()

fafanua timer_handler():
    """
    Process all pending LVGL tasks (timers, redraws, input).
    Call as frequently as possible from the main loop.
    Returns the time until the next call is needed (ms).
    """
    rudisha _lv_timer_handler()

fafanua refr_now(disp=Tupu):
    """Force an immediate display refresh."""
    ptr = disp.ptr ikiwa ni_sampuli(disp, Display) ingine (disp ikiwa disp ingine ffi.c_void_p(0))
    _lv_refr_now(ptr)

fafanua get_default_display():
    """Return the default Display object."""
    ptr  = _lv_display_get_default()
    disp = Display.__tengeneza__(Display)
    disp.ptr       = ptr
    disp._flush_cb = Tupu
    rudisha disp

# Majina ya Kiswahili
anza = init
Kitufe = Button
Lebo = Label
Kitu = Obj
