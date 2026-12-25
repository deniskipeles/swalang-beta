"""
Full SDL2 wrapper for Swalang.

Subsystems covered:
  Core · Window · Renderer · Surface · Texture · Events · Keyboard ·
  Mouse · Touch · Audio · Timer · Clipboard · Cursor · OpenGL ·
  Display info · LVGL backend · Nuklear backend hooks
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
        "bin/x86_64-linux/sdl2/libSDL2-2.0.so",
        "bin/x86_64-linux/sdl2/libSDL2.so",
        "libSDL2-2.0.so.0",
        "libSDL2.so",
    ])
ikiwaingine sys.platform == "windows":
    _lib = _try_load([
        "bin/x86_64-windows-gnu/sdl2/SDL2.dll",
        "SDL2.dll",
    ])
ingine:
    _lib = _try_load(["libSDL2.dylib", "libSDL2-2.0.dylib"])

ikiwa _lib ni Tupu:
    ibua ffi.FFIError("Could not load SDL2 shared library.")

# ==============================================================================
#  Constants
# ==============================================================================

# --- Init flags ---
SDL_INIT_TIMER          = 0x00000001
SDL_INIT_AUDIO          = 0x00000010
SDL_INIT_VIDEO          = 0x00000020
SDL_INIT_JOYSTICK       = 0x00000200
SDL_INIT_HAPTIC         = 0x00001000
SDL_INIT_GAMECONTROLLER = 0x00002000
SDL_INIT_EVENTS         = 0x00004000
SDL_INIT_SENSOR         = 0x00008000
SDL_INIT_EVERYTHING     = 0x0000FFFF

# --- Window flags ---
SDL_WINDOW_FULLSCREEN         = 0x00000001
SDL_WINDOW_OPENGL             = 0x00000002
SDL_WINDOW_SHOWN              = 0x00000004
SDL_WINDOW_HIDDEN             = 0x00000008
SDL_WINDOW_BORDERLESS         = 0x00000010
SDL_WINDOW_RESIZABLE          = 0x00000020
SDL_WINDOW_MINIMIZED          = 0x00000040
SDL_WINDOW_MAXIMIZED          = 0x00000080
SDL_WINDOW_MOUSE_GRABBED      = 0x00000100
SDL_WINDOW_INPUT_FOCUS        = 0x00000200
SDL_WINDOW_MOUSE_FOCUS        = 0x00000400
SDL_WINDOW_FULLSCREEN_DESKTOP = 0x00001001
SDL_WINDOW_ALLOW_HIGHDPI      = 0x00002000
SDL_WINDOW_MOUSE_CAPTURE      = 0x00004000
SDL_WINDOW_ALWAYS_ON_TOP      = 0x00008000
SDL_WINDOW_SKIP_TASKBAR       = 0x00010000
SDL_WINDOW_UTILITY            = 0x00020000
SDL_WINDOW_TOOLTIP            = 0x00040000
SDL_WINDOW_POPUP_MENU         = 0x00080000
SDL_WINDOW_VULKAN             = 0x10000000

SDL_WINDOWPOS_UNDEFINED = 0x1FFF0000
SDL_WINDOWPOS_CENTERED  = 0x2FFF0000

# --- Window events ---
SDL_WINDOWEVENT_NONE         = 0
SDL_WINDOWEVENT_SHOWN        = 1
SDL_WINDOWEVENT_HIDDEN       = 2
SDL_WINDOWEVENT_EXPOSED      = 3
SDL_WINDOWEVENT_MOVED        = 4
SDL_WINDOWEVENT_RESIZED      = 5
SDL_WINDOWEVENT_SIZE_CHANGED = 6
SDL_WINDOWEVENT_MINIMIZED    = 7
SDL_WINDOWEVENT_MAXIMIZED    = 8
SDL_WINDOWEVENT_RESTORED     = 9
SDL_WINDOWEVENT_ENTER        = 10
SDL_WINDOWEVENT_LEAVE        = 11
SDL_WINDOWEVENT_FOCUS_GAINED = 12
SDL_WINDOWEVENT_FOCUS_LOST   = 13
SDL_WINDOWEVENT_CLOSE        = 14
SDL_WINDOWEVENT_TAKE_FOCUS   = 15
SDL_WINDOWEVENT_HIT_TEST     = 16

# --- Renderer flags ---
SDL_RENDERER_SOFTWARE      = 0x00000001
SDL_RENDERER_ACCELERATED   = 0x00000002
SDL_RENDERER_PRESENTVSYNC  = 0x00000004
SDL_RENDERER_TARGETTEXTURE = 0x00000008

# --- Texture access ---
SDL_TEXTUREACCESS_STATIC    = 0
SDL_TEXTUREACCESS_STREAMING = 1
SDL_TEXTUREACCESS_TARGET    = 2

# --- Pixel formats ---
SDL_PIXELFORMAT_UNKNOWN  = 0
SDL_PIXELFORMAT_RGB332   = 0x14110801
SDL_PIXELFORMAT_RGB444   = 0x15120C02
SDL_PIXELFORMAT_RGB555   = 0x15130F02
SDL_PIXELFORMAT_BGR555   = 0x15530F02
SDL_PIXELFORMAT_ARGB4444 = 0x15321002
SDL_PIXELFORMAT_RGBA4444 = 0x15421002
SDL_PIXELFORMAT_ABGR4444 = 0x15721002
SDL_PIXELFORMAT_BGRA4444 = 0x15821002
SDL_PIXELFORMAT_ARGB1555 = 0x15331002
SDL_PIXELFORMAT_RGBA5551 = 0x15441002
SDL_PIXELFORMAT_ABGR1555 = 0x15731002
SDL_PIXELFORMAT_BGRA5551 = 0x15841002
SDL_PIXELFORMAT_RGB565   = 0x15151002
SDL_PIXELFORMAT_BGR565   = 0x15551002
SDL_PIXELFORMAT_RGB24    = 0x17101803
SDL_PIXELFORMAT_BGR24    = 0x17401803
SDL_PIXELFORMAT_RGB888   = 0x16161804
SDL_PIXELFORMAT_RGBX8888 = 0x16261804
SDL_PIXELFORMAT_BGR888   = 0x16561804
SDL_PIXELFORMAT_BGRX8888 = 0x16661804
SDL_PIXELFORMAT_ARGB8888 = 0x16362004
SDL_PIXELFORMAT_RGBA8888 = 0x16462004
SDL_PIXELFORMAT_ABGR8888 = 0x16762004
SDL_PIXELFORMAT_BGRA8888 = 0x16862004

# --- Blend modes ---
SDL_BLENDMODE_NONE    = 0x00000000
SDL_BLENDMODE_BLEND   = 0x00000001
SDL_BLENDMODE_ADD     = 0x00000002
SDL_BLENDMODE_MOD     = 0x00000004
SDL_BLENDMODE_MUL     = 0x00000008

# --- Flip ---
SDL_FLIP_NONE       = 0
SDL_FLIP_HORIZONTAL = 1
SDL_FLIP_VERTICAL   = 2

# --- Event types ---
SDL_QUIT           = 0x100
SDL_DISPLAYEVENT   = 0x150
SDL_WINDOWEVENT    = 0x200
SDL_SYSWMEVENT     = 0x201
SDL_KEYDOWN        = 0x300
SDL_KEYUP          = 0x301
SDL_TEXTEDITING    = 0x302
SDL_TEXTINPUT      = 0x303
SDL_KEYMAPCHANGED  = 0x304
SDL_MOUSEMOTION    = 0x400
SDL_MOUSEBUTTONDOWN = 0x401
SDL_MOUSEBUTTONUP  = 0x402
SDL_MOUSEWHEEL     = 0x403
SDL_JOYAXISMOTION  = 0x600
SDL_JOYBALLMOTION  = 0x601
SDL_JOYHATMOTION   = 0x602
SDL_JOYBUTTONDOWN  = 0x603
SDL_JOYBUTTONUP    = 0x604
SDL_JOYDEVICEADDED   = 0x605
SDL_JOYDEVICEREMOVED = 0x606
SDL_CONTROLLERAXISMOTION     = 0x650
SDL_CONTROLLERBUTTONDOWN     = 0x651
SDL_CONTROLLERBUTTONUP       = 0x652
SDL_CONTROLLERDEVICEADDED    = 0x653
SDL_CONTROLLERDEVICEREMOVED  = 0x654
SDL_CONTROLLERDEVICEREMAPPED = 0x655
SDL_FINGERDOWN   = 0x700
SDL_FINGERUP     = 0x701
SDL_FINGERMOTION = 0x702
SDL_DOLLARGESTURE = 0x800
SDL_MULTIGESTURE  = 0x802
SDL_CLIPBOARDUPDATE = 0x900
SDL_DROPFILE      = 0x1000
SDL_DROPTEXT      = 0x1001
SDL_DROPBEGIN     = 0x1002
SDL_DROPCOMPLETE  = 0x1003
SDL_AUDIODEVICEADDED   = 0x1100
SDL_AUDIODEVICEREMOVED = 0x1101
SDL_SENSORUPDATE  = 0x1200
SDL_USEREVENT     = 0x8000
SDL_LASTEVENT     = 0xFFFF

# --- Mouse buttons ---
SDL_BUTTON_LEFT   = 1
SDL_BUTTON_MIDDLE = 2
SDL_BUTTON_RIGHT  = 3
SDL_BUTTON_X1     = 4
SDL_BUTTON_X2     = 5

SDL_BUTTON_LMASK  = 1 << (SDL_BUTTON_LEFT   - 1)
SDL_BUTTON_MMASK  = 1 << (SDL_BUTTON_MIDDLE - 1)
SDL_BUTTON_RMASK  = 1 << (SDL_BUTTON_RIGHT  - 1)
SDL_BUTTON_X1MASK = 1 << (SDL_BUTTON_X1     - 1)
SDL_BUTTON_X2MASK = 1 << (SDL_BUTTON_X2     - 1)

SDL_MOUSEWHEEL_NORMAL  = 0
SDL_MOUSEWHEEL_FLIPPED = 1

# --- Keyboard scancodes (most common) ---
SDL_SCANCODE_UNKNOWN = 0
SDL_SCANCODE_A = 4;  SDL_SCANCODE_B = 5;  SDL_SCANCODE_C = 6
SDL_SCANCODE_D = 7;  SDL_SCANCODE_E = 8;  SDL_SCANCODE_F = 9
SDL_SCANCODE_G = 10; SDL_SCANCODE_H = 11; SDL_SCANCODE_I = 12
SDL_SCANCODE_J = 13; SDL_SCANCODE_K = 14; SDL_SCANCODE_L = 15
SDL_SCANCODE_M = 16; SDL_SCANCODE_N = 17; SDL_SCANCODE_O = 18
SDL_SCANCODE_P = 19; SDL_SCANCODE_Q = 20; SDL_SCANCODE_R = 21
SDL_SCANCODE_S = 22; SDL_SCANCODE_T = 23; SDL_SCANCODE_U = 24
SDL_SCANCODE_V = 25; SDL_SCANCODE_W = 26; SDL_SCANCODE_X = 27
SDL_SCANCODE_Y = 28; SDL_SCANCODE_Z = 29
SDL_SCANCODE_1 = 30; SDL_SCANCODE_2 = 31; SDL_SCANCODE_3 = 32
SDL_SCANCODE_4 = 33; SDL_SCANCODE_5 = 34; SDL_SCANCODE_6 = 35
SDL_SCANCODE_7 = 36; SDL_SCANCODE_8 = 37; SDL_SCANCODE_9 = 38
SDL_SCANCODE_0 = 39
SDL_SCANCODE_RETURN    = 40
SDL_SCANCODE_ESCAPE    = 41
SDL_SCANCODE_BACKSPACE = 42
SDL_SCANCODE_TAB       = 43
SDL_SCANCODE_SPACE     = 44
SDL_SCANCODE_MINUS     = 45
SDL_SCANCODE_EQUALS    = 46
SDL_SCANCODE_LEFTBRACKET  = 47
SDL_SCANCODE_RIGHTBRACKET = 48
SDL_SCANCODE_BACKSLASH = 49
SDL_SCANCODE_SEMICOLON = 51
SDL_SCANCODE_APOSTROPHE = 52
SDL_SCANCODE_GRAVE     = 53
SDL_SCANCODE_COMMA     = 54
SDL_SCANCODE_PERIOD    = 55
SDL_SCANCODE_SLASH     = 56
SDL_SCANCODE_CAPSLOCK  = 57
SDL_SCANCODE_F1  = 58; SDL_SCANCODE_F2  = 59; SDL_SCANCODE_F3  = 60
SDL_SCANCODE_F4  = 61; SDL_SCANCODE_F5  = 62; SDL_SCANCODE_F6  = 63
SDL_SCANCODE_F7  = 64; SDL_SCANCODE_F8  = 65; SDL_SCANCODE_F9  = 66
SDL_SCANCODE_F10 = 67; SDL_SCANCODE_F11 = 68; SDL_SCANCODE_F12 = 69
SDL_SCANCODE_PRINTSCREEN = 70
SDL_SCANCODE_SCROLLLOCK  = 71
SDL_SCANCODE_PAUSE       = 72
SDL_SCANCODE_INSERT      = 73
SDL_SCANCODE_HOME        = 74
SDL_SCANCODE_PAGEUP      = 75
SDL_SCANCODE_DELETE      = 76
SDL_SCANCODE_END         = 77
SDL_SCANCODE_PAGEDOWN    = 78
SDL_SCANCODE_RIGHT       = 79
SDL_SCANCODE_LEFT        = 80
SDL_SCANCODE_DOWN        = 81
SDL_SCANCODE_UP          = 82
SDL_SCANCODE_KP_DIVIDE   = 84
SDL_SCANCODE_KP_MULTIPLY = 85
SDL_SCANCODE_KP_MINUS    = 86
SDL_SCANCODE_KP_PLUS     = 87
SDL_SCANCODE_KP_ENTER    = 88
SDL_SCANCODE_KP_1 = 89; SDL_SCANCODE_KP_2 = 90; SDL_SCANCODE_KP_3 = 91
SDL_SCANCODE_KP_4 = 92; SDL_SCANCODE_KP_5 = 93; SDL_SCANCODE_KP_6 = 94
SDL_SCANCODE_KP_7 = 95; SDL_SCANCODE_KP_8 = 96; SDL_SCANCODE_KP_9 = 97
SDL_SCANCODE_KP_0 = 98
SDL_SCANCODE_LCTRL  = 224; SDL_SCANCODE_LSHIFT = 225
SDL_SCANCODE_LALT   = 226; SDL_SCANCODE_LGUI   = 227
SDL_SCANCODE_RCTRL  = 228; SDL_SCANCODE_RSHIFT = 229
SDL_SCANCODE_RALT   = 230; SDL_SCANCODE_RGUI   = 231

# --- Key modifiers ---
KMOD_NONE   = 0x0000
KMOD_LSHIFT = 0x0001; KMOD_RSHIFT = 0x0002
KMOD_LCTRL  = 0x0040; KMOD_RCTRL  = 0x0080
KMOD_LALT   = 0x0100; KMOD_RALT   = 0x0200
KMOD_LGUI   = 0x0400; KMOD_RGUI   = 0x0800
KMOD_NUM    = 0x1000; KMOD_CAPS   = 0x2000
KMOD_SCROLL = 0x8000
KMOD_SHIFT  = KMOD_LSHIFT | KMOD_RSHIFT
KMOD_CTRL   = KMOD_LCTRL  | KMOD_RCTRL
KMOD_ALT    = KMOD_LALT   | KMOD_RALT
KMOD_GUI    = KMOD_LGUI   | KMOD_RGUI

# --- Audio formats ---
AUDIO_U8     = 0x0008
AUDIO_S8     = 0x8008
AUDIO_U16LSB = 0x0010
AUDIO_S16LSB = 0x8010
AUDIO_U16MSB = 0x1010
AUDIO_S16MSB = 0x9010
AUDIO_S32LSB = 0x8020
AUDIO_S32MSB = 0x9020
AUDIO_F32LSB = 0x8120
AUDIO_F32MSB = 0x9120
AUDIO_S16    = AUDIO_S16LSB
AUDIO_S32    = AUDIO_S32LSB
AUDIO_F32    = AUDIO_F32LSB

# --- GL attributes ---
SDL_GL_RED_SIZE           = 0
SDL_GL_GREEN_SIZE         = 1
SDL_GL_BLUE_SIZE          = 2
SDL_GL_ALPHA_SIZE         = 3
SDL_GL_BUFFER_SIZE        = 4
SDL_GL_DOUBLEBUFFER       = 5
SDL_GL_DEPTH_SIZE         = 6
SDL_GL_STENCIL_SIZE       = 7
SDL_GL_CONTEXT_MAJOR_VERSION = 17
SDL_GL_CONTEXT_MINOR_VERSION = 18
SDL_GL_CONTEXT_PROFILE_MASK = 21
SDL_GL_CONTEXT_PROFILE_CORE          = 0x0001
SDL_GL_CONTEXT_PROFILE_COMPATIBILITY = 0x0002
SDL_GL_CONTEXT_PROFILE_ES            = 0x0004

# --- Hat positions (joystick) ---
SDL_HAT_CENTERED  = 0x00
SDL_HAT_UP        = 0x01
SDL_HAT_RIGHT     = 0x02
SDL_HAT_DOWN      = 0x04
SDL_HAT_LEFT      = 0x08
SDL_HAT_RIGHTUP   = SDL_HAT_RIGHT | SDL_HAT_UP
SDL_HAT_RIGHTDOWN = SDL_HAT_RIGHT | SDL_HAT_DOWN
SDL_HAT_LEFTUP    = SDL_HAT_LEFT  | SDL_HAT_UP
SDL_HAT_LEFTDOWN  = SDL_HAT_LEFT  | SDL_HAT_DOWN

# --- Hit test ---
SDL_HITTEST_NORMAL          = 0
SDL_HITTEST_DRAGGABLE       = 1
SDL_HITTEST_RESIZE_TOPLEFT  = 2
SDL_HITTEST_RESIZE_TOP      = 3
SDL_HITTEST_RESIZE_TOPRIGHT = 4
SDL_HITTEST_RESIZE_RIGHT    = 5
SDL_HITTEST_RESIZE_BOTTOMRIGHT = 6
SDL_HITTEST_RESIZE_BOTTOM   = 7
SDL_HITTEST_RESIZE_BOTTOMLEFT = 8
SDL_HITTEST_RESIZE_LEFT     = 9

# Struct / buffer sizes
_SZ_EVENT       = 56
_SZ_AUDIOSPEC   = 40
_SZ_DISPLAYMODE = 28
_SZ_RECT        = 16
_SZ_FRECT       = 16
_SZ_POINT       = 8
_SZ_FPOINT      = 8
_SZ_COLOR       = 4
_SZ_VERTEX      = 20   # SDL_Vertex: FPoint pos, Color color, FPoint tex_coord

# ==============================================================================
#  SDL_Rect / SDL_FRect helpers (pure Python — no FFI needed)
# ==============================================================================

fafanua make_rect(x, y, w, h):
    """Allocate and fill an SDL_Rect buffer. Caller must ffi.free() it."""
    buf = ffi.malloc(_SZ_RECT)
    ffi.write_memory_with_offset(buf,  0, ffi.c_int32, x)
    ffi.write_memory_with_offset(buf,  4, ffi.c_int32, y)
    ffi.write_memory_with_offset(buf,  8, ffi.c_int32, w)
    ffi.write_memory_with_offset(buf, 12, ffi.c_int32, h)
    rudisha buf

fafanua make_frect(x, y, w, h):
    """Allocate and fill an SDL_FRect buffer. Caller must ffi.free() it."""
    buf = ffi.malloc(_SZ_FRECT)
    ffi.write_memory_with_offset(buf,  0, ffi.c_float, x)
    ffi.write_memory_with_offset(buf,  4, ffi.c_float, y)
    ffi.write_memory_with_offset(buf,  8, ffi.c_float, w)
    ffi.write_memory_with_offset(buf, 12, ffi.c_float, h)
    rudisha buf

fafanua make_point(x, y):
    buf = ffi.malloc(_SZ_POINT)
    ffi.write_memory_with_offset(buf, 0, ffi.c_int32, x)
    ffi.write_memory_with_offset(buf, 4, ffi.c_int32, y)
    rudisha buf

fafanua _read_i32(buf, off):
    rudisha ffi.read_memory_with_offset(buf, off, ffi.c_int32)

fafanua _read_u32(buf, off):
    rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint32)

fafanua _read_u16(buf, off):
    rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint16)

fafanua _read_u8(buf, off):
    rudisha ffi.read_memory_with_offset(buf, off, ffi.c_uint8)

fafanua _read_f32(buf, off):
    rudisha ffi.read_memory_with_offset(buf, off, ffi.c_float)

# ==============================================================================
#  C Function Bindings
# ==============================================================================

# --- Core ---
_SDL_Init          = _lib.SDL_Init([ffi.c_uint32], ffi.c_int32)
_SDL_InitSubSystem = _lib.SDL_InitSubSystem([ffi.c_uint32], ffi.c_int32)
_SDL_QuitSubSystem = _lib.SDL_QuitSubSystem([ffi.c_uint32], Tupu)
_SDL_Quit          = _lib.SDL_Quit([], Tupu)
_SDL_WasInit       = _lib.SDL_WasInit([ffi.c_uint32], ffi.c_uint32)
_SDL_GetError      = _lib.SDL_GetError([], ffi.c_char_p)
_SDL_ClearError    = _lib.SDL_ClearError([], Tupu)
_SDL_SetHint       = _lib.SDL_SetHint([ffi.c_char_p, ffi.c_char_p], ffi.c_int32)
_SDL_GetHint       = _lib.SDL_GetHint([ffi.c_char_p], ffi.c_char_p)
_SDL_GetVersion    = _lib.SDL_GetVersion([ffi.c_void_p], Tupu)
_SDL_GetRevision   = _lib.SDL_GetRevision([], ffi.c_char_p)

# --- Timer ---
_SDL_GetTicks      = _lib.SDL_GetTicks([], ffi.c_uint32)
_SDL_GetTicks64    = _lib.SDL_GetTicks64([], ffi.c_uint64)
_SDL_GetPerformanceCounter   = _lib.SDL_GetPerformanceCounter([], ffi.c_uint64)
_SDL_GetPerformanceFrequency = _lib.SDL_GetPerformanceFrequency([], ffi.c_uint64)
_SDL_Delay         = _lib.SDL_Delay([ffi.c_uint32], Tupu)
_SDL_AddTimer      = _lib.SDL_AddTimer([ffi.c_uint32, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RemoveTimer   = _lib.SDL_RemoveTimer([ffi.c_int32], ffi.c_int32)

# --- Display ---
_SDL_GetNumVideoDisplays      = _lib.SDL_GetNumVideoDisplays([], ffi.c_int32)
_SDL_GetDisplayName           = _lib.SDL_GetDisplayName([ffi.c_int32], ffi.c_char_p)
_SDL_GetCurrentDisplayMode    = _lib.SDL_GetCurrentDisplayMode(
    [ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_SDL_GetDesktopDisplayMode    = _lib.SDL_GetDesktopDisplayMode(
    [ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_SDL_GetDisplayBounds         = _lib.SDL_GetDisplayBounds(
    [ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_SDL_GetNumDisplayModes       = _lib.SDL_GetNumDisplayModes([ffi.c_int32], ffi.c_int32)
_SDL_GetDisplayMode           = _lib.SDL_GetDisplayMode(
    [ffi.c_int32, ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_SDL_GetDisplayDPI            = _lib.SDL_GetDisplayDPI(
    [ffi.c_int32, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

# --- Window ---
_SDL_CreateWindow    = _lib.SDL_CreateWindow(
    [ffi.c_char_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_uint32],
    ffi.c_void_p)
_SDL_CreateWindowFrom = _lib.SDL_CreateWindowFrom([ffi.c_void_p], ffi.c_void_p)
_SDL_DestroyWindow   = _lib.SDL_DestroyWindow([ffi.c_void_p], Tupu)
_SDL_GetWindowID     = _lib.SDL_GetWindowID([ffi.c_void_p], ffi.c_uint32)
_SDL_GetWindowFromID = _lib.SDL_GetWindowFromID([ffi.c_uint32], ffi.c_void_p)
_SDL_GetWindowTitle  = _lib.SDL_GetWindowTitle([ffi.c_void_p], ffi.c_char_p)
_SDL_SetWindowTitle  = _lib.SDL_SetWindowTitle([ffi.c_void_p, ffi.c_char_p], Tupu)
_SDL_GetWindowSize   = _lib.SDL_GetWindowSize([ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_SetWindowSize   = _lib.SDL_SetWindowSize([ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_SDL_GetWindowPosition  = _lib.SDL_GetWindowPosition(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_SetWindowPosition  = _lib.SDL_SetWindowPosition(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_SDL_GetWindowFlags     = _lib.SDL_GetWindowFlags([ffi.c_void_p], ffi.c_uint32)
_SDL_SetWindowFullscreen = _lib.SDL_SetWindowFullscreen(
    [ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_SDL_ShowWindow      = _lib.SDL_ShowWindow([ffi.c_void_p], Tupu)
_SDL_HideWindow      = _lib.SDL_HideWindow([ffi.c_void_p], Tupu)
_SDL_RaiseWindow     = _lib.SDL_RaiseWindow([ffi.c_void_p], Tupu)
_SDL_MinimizeWindow  = _lib.SDL_MinimizeWindow([ffi.c_void_p], Tupu)
_SDL_MaximizeWindow  = _lib.SDL_MaximizeWindow([ffi.c_void_p], Tupu)
_SDL_RestoreWindow   = _lib.SDL_RestoreWindow([ffi.c_void_p], Tupu)
_SDL_SetWindowBordered  = _lib.SDL_SetWindowBordered([ffi.c_void_p, ffi.c_int32], Tupu)
_SDL_SetWindowResizable = _lib.SDL_SetWindowResizable([ffi.c_void_p, ffi.c_int32], Tupu)
_SDL_SetWindowOpacity   = _lib.SDL_SetWindowOpacity([ffi.c_void_p, ffi.c_float], ffi.c_int32)
_SDL_GetWindowOpacity   = _lib.SDL_GetWindowOpacity(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_SetWindowMinimumSize = _lib.SDL_SetWindowMinimumSize(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_SDL_SetWindowMaximumSize = _lib.SDL_SetWindowMaximumSize(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_SDL_GetWindowDisplayIndex = _lib.SDL_GetWindowDisplayIndex([ffi.c_void_p], ffi.c_int32)
_SDL_SetWindowDisplayMode  = _lib.SDL_SetWindowDisplayMode(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_GetWindowSurface   = _lib.SDL_GetWindowSurface([ffi.c_void_p], ffi.c_void_p)
_SDL_UpdateWindowSurface = _lib.SDL_UpdateWindowSurface([ffi.c_void_p], ffi.c_int32)
_SDL_SetWindowIcon      = _lib.SDL_SetWindowIcon([ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_WarpMouseInWindow  = _lib.SDL_WarpMouseInWindow(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], Tupu)
_SDL_SetWindowGrab      = _lib.SDL_SetWindowGrab([ffi.c_void_p, ffi.c_int32], Tupu)
_SDL_GetWindowGrab      = _lib.SDL_GetWindowGrab([ffi.c_void_p], ffi.c_int32)
_SDL_FlashWindow        = _lib.SDL_FlashWindow([ffi.c_void_p, ffi.c_int32], ffi.c_int32)

SDL_FLASH_CANCEL         = 0
SDL_FLASH_BRIEFLY        = 1
SDL_FLASH_UNTIL_FOCUSED  = 2

# --- Renderer ---
_SDL_CreateRenderer         = _lib.SDL_CreateRenderer(
    [ffi.c_void_p, ffi.c_int32, ffi.c_uint32], ffi.c_void_p)
_SDL_CreateSoftwareRenderer = _lib.SDL_CreateSoftwareRenderer(
    [ffi.c_void_p], ffi.c_void_p)
_SDL_DestroyRenderer        = _lib.SDL_DestroyRenderer([ffi.c_void_p], Tupu)
_SDL_GetRenderer            = _lib.SDL_GetRenderer([ffi.c_void_p], ffi.c_void_p)
_SDL_GetNumRenderDrivers    = _lib.SDL_GetNumRenderDrivers([], ffi.c_int32)
_SDL_RenderSetLogicalSize   = _lib.SDL_RenderSetLogicalSize(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_SDL_RenderGetLogicalSize   = _lib.SDL_RenderGetLogicalSize(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_RenderSetScale         = _lib.SDL_RenderSetScale(
    [ffi.c_void_p, ffi.c_float, ffi.c_float], ffi.c_int32)
_SDL_RenderGetScale         = _lib.SDL_RenderGetScale(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_RenderSetViewport      = _lib.SDL_RenderSetViewport(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderGetViewport      = _lib.SDL_RenderGetViewport(
    [ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_RenderSetClipRect      = _lib.SDL_RenderSetClipRect(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderGetClipRect      = _lib.SDL_RenderGetClipRect(
    [ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_RenderIsClipEnabled    = _lib.SDL_RenderIsClipEnabled([ffi.c_void_p], ffi.c_int32)
_SDL_GetRendererOutputSize  = _lib.SDL_GetRendererOutputSize(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_SetRenderDrawColor     = _lib.SDL_SetRenderDrawColor(
    [ffi.c_void_p, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8], ffi.c_int32)
_SDL_GetRenderDrawColor     = _lib.SDL_GetRenderDrawColor(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_SetRenderDrawBlendMode = _lib.SDL_SetRenderDrawBlendMode(
    [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_GetRenderDrawBlendMode = _lib.SDL_GetRenderDrawBlendMode(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderClear            = _lib.SDL_RenderClear([ffi.c_void_p], ffi.c_int32)
_SDL_RenderPresent          = _lib.SDL_RenderPresent([ffi.c_void_p], Tupu)
_SDL_RenderDrawPoint        = _lib.SDL_RenderDrawPoint(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_SDL_RenderDrawPoints       = _lib.SDL_RenderDrawPoints(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderDrawLine         = _lib.SDL_RenderDrawLine(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32], ffi.c_int32)
_SDL_RenderDrawLines        = _lib.SDL_RenderDrawLines(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderDrawRect         = _lib.SDL_RenderDrawRect(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderDrawRects        = _lib.SDL_RenderDrawRects(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderFillRect         = _lib.SDL_RenderFillRect(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderFillRects        = _lib.SDL_RenderFillRects(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderCopy             = _lib.SDL_RenderCopy(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_RenderCopyEx           = _lib.SDL_RenderCopyEx(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
     ffi.c_double, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderReadPixels       = _lib.SDL_RenderReadPixels(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_uint32,
     ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_SetRenderTarget        = _lib.SDL_SetRenderTarget(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_GetRenderTarget        = _lib.SDL_GetRenderTarget([ffi.c_void_p], ffi.c_void_p)
_SDL_RenderGeometry         = _lib.SDL_RenderGeometry(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
     ffi.c_int32, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_RenderFlush            = _lib.SDL_RenderFlush([ffi.c_void_p], ffi.c_int32)

# --- Texture ---
_SDL_CreateTexture       = _lib.SDL_CreateTexture(
    [ffi.c_void_p, ffi.c_uint32, ffi.c_int32, ffi.c_int32, ffi.c_int32], ffi.c_void_p)
_SDL_CreateTextureFromSurface = _lib.SDL_CreateTextureFromSurface(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_void_p)
_SDL_DestroyTexture      = _lib.SDL_DestroyTexture([ffi.c_void_p], Tupu)
_SDL_QueryTexture        = _lib.SDL_QueryTexture(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p,
     ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_UpdateTexture       = _lib.SDL_UpdateTexture(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_UpdateYUVTexture    = _lib.SDL_UpdateYUVTexture(
    [ffi.c_void_p, ffi.c_void_p,
     ffi.c_void_p, ffi.c_int32,
     ffi.c_void_p, ffi.c_int32,
     ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_LockTexture         = _lib.SDL_LockTexture(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_UnlockTexture       = _lib.SDL_UnlockTexture([ffi.c_void_p], Tupu)
_SDL_SetTextureBlendMode = _lib.SDL_SetTextureBlendMode(
    [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_GetTextureBlendMode = _lib.SDL_GetTextureBlendMode(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_SetTextureColorMod  = _lib.SDL_SetTextureColorMod(
    [ffi.c_void_p, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8], ffi.c_int32)
_SDL_GetTextureColorMod  = _lib.SDL_GetTextureColorMod(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_SetTextureAlphaMod  = _lib.SDL_SetTextureAlphaMod(
    [ffi.c_void_p, ffi.c_uint8], ffi.c_int32)
_SDL_GetTextureAlphaMod  = _lib.SDL_GetTextureAlphaMod(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)

# --- Surface ---
_SDL_CreateRGBSurface        = _lib.SDL_CreateRGBSurface(
    [ffi.c_uint32, ffi.c_int32, ffi.c_int32, ffi.c_int32,
     ffi.c_uint32, ffi.c_uint32, ffi.c_uint32, ffi.c_uint32], ffi.c_void_p)
_SDL_CreateRGBSurfaceFrom    = _lib.SDL_CreateRGBSurfaceFrom(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_int32,
     ffi.c_uint32, ffi.c_uint32, ffi.c_uint32, ffi.c_uint32], ffi.c_void_p)
_SDL_CreateRGBSurfaceWithFormat = _lib.SDL_CreateRGBSurfaceWithFormat(
    [ffi.c_uint32, ffi.c_int32, ffi.c_int32, ffi.c_int32, ffi.c_uint32], ffi.c_void_p)
_SDL_FreeSurface             = _lib.SDL_FreeSurface([ffi.c_void_p], Tupu)
_SDL_FillRect                = _lib.SDL_FillRect(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_SDL_BlitSurface             = _lib.SDL_UpperBlit(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_BlitScaled              = _lib.SDL_UpperBlitScaled(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_ConvertSurface          = _lib.SDL_ConvertSurface(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_uint32], ffi.c_void_p)
_SDL_ConvertSurfaceFormat    = _lib.SDL_ConvertSurfaceFormat(
    [ffi.c_void_p, ffi.c_uint32, ffi.c_uint32], ffi.c_void_p)
_SDL_SetSurfaceBlendMode     = _lib.SDL_SetSurfaceBlendMode(
    [ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_SetColorKey             = _lib.SDL_SetColorKey(
    [ffi.c_void_p, ffi.c_int32, ffi.c_uint32], ffi.c_int32)
_SDL_SetSurfaceAlphaMod      = _lib.SDL_SetSurfaceAlphaMod(
    [ffi.c_void_p, ffi.c_uint8], ffi.c_int32)
_SDL_LockSurface             = _lib.SDL_LockSurface([ffi.c_void_p], ffi.c_int32)
_SDL_UnlockSurface           = _lib.SDL_UnlockSurface([ffi.c_void_p], Tupu)
_SDL_MapRGB                  = _lib.SDL_MapRGB(
    [ffi.c_void_p, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8], ffi.c_uint32)
_SDL_MapRGBA                 = _lib.SDL_MapRGBA(
    [ffi.c_void_p, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8, ffi.c_uint8], ffi.c_uint32)
_SDL_GetRGB                  = _lib.SDL_GetRGB(
    [ffi.c_uint32, ffi.c_void_p,
     ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_SaveBMP_RW              = _lib.SDL_SaveBMP_RW(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32], ffi.c_int32)

# --- Events ---
_SDL_PollEvent    = _lib.SDL_PollEvent([ffi.c_void_p], ffi.c_int32)
_SDL_WaitEvent    = _lib.SDL_WaitEvent([ffi.c_void_p], ffi.c_int32)
_SDL_WaitEventTimeout = _lib.SDL_WaitEventTimeout([ffi.c_void_p, ffi.c_int32], ffi.c_int32)
_SDL_PushEvent    = _lib.SDL_PushEvent([ffi.c_void_p], ffi.c_int32)
_SDL_PeepEvents   = _lib.SDL_PeepEvents(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32, ffi.c_uint32, ffi.c_uint32], ffi.c_int32)
_SDL_FlushEvent   = _lib.SDL_FlushEvent([ffi.c_uint32], Tupu)
_SDL_FlushEvents  = _lib.SDL_FlushEvents([ffi.c_uint32, ffi.c_uint32], Tupu)
_SDL_HasEvent     = _lib.SDL_HasEvent([ffi.c_uint32], ffi.c_int32)
_SDL_HasEvents    = _lib.SDL_HasEvents([ffi.c_uint32, ffi.c_uint32], ffi.c_int32)
_SDL_EventState   = _lib.SDL_EventState([ffi.c_uint32, ffi.c_int32], ffi.c_uint8)
_SDL_RegisterEvents = _lib.SDL_RegisterEvents([ffi.c_int32], ffi.c_uint32)

SDL_ADDEVENT   = 0
SDL_PEEKEVENT  = 1
SDL_GETEVENT   = 2
SDL_ENABLE     = 1
SDL_DISABLE    = 0
SDL_QUERY      = -1
SDL_IGNORE     = 0

# --- Keyboard ---
_SDL_GetKeyboardState = _lib.SDL_GetKeyboardState([ffi.c_void_p], ffi.c_void_p)
_SDL_GetModState      = _lib.SDL_GetModState([], ffi.c_int32)
_SDL_SetModState      = _lib.SDL_SetModState([ffi.c_int32], Tupu)
_SDL_GetKeyName       = _lib.SDL_GetKeyName([ffi.c_int32], ffi.c_char_p)
_SDL_GetScancodeFromName = _lib.SDL_GetScancodeFromName([ffi.c_char_p], ffi.c_int32)
_SDL_StartTextInput   = _lib.SDL_StartTextInput([], Tupu)
_SDL_StopTextInput    = _lib.SDL_StopTextInput([], Tupu)
_SDL_IsTextInputActive = _lib.SDL_IsTextInputActive([], ffi.c_int32)
_SDL_SetTextInputRect  = _lib.SDL_SetTextInputRect([ffi.c_void_p], Tupu)

# --- Mouse ---
_SDL_GetMouseState         = _lib.SDL_GetMouseState(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_uint32)
_SDL_GetGlobalMouseState   = _lib.SDL_GetGlobalMouseState(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_uint32)
_SDL_GetRelativeMouseState = _lib.SDL_GetRelativeMouseState(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_uint32)
_SDL_SetRelativeMouseMode  = _lib.SDL_SetRelativeMouseMode([ffi.c_int32], ffi.c_int32)
_SDL_GetRelativeMouseMode  = _lib.SDL_GetRelativeMouseMode([], ffi.c_int32)
_SDL_ShowCursor            = _lib.SDL_ShowCursor([ffi.c_int32], ffi.c_int32)
_SDL_WarpMouseGlobal       = _lib.SDL_WarpMouseGlobal(
    [ffi.c_int32, ffi.c_int32], ffi.c_int32)
_SDL_CreateCursor          = _lib.SDL_CreateCursor(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_int32, ffi.c_int32,
     ffi.c_int32, ffi.c_int32], ffi.c_void_p)
_SDL_CreateColorCursor     = _lib.SDL_CreateColorCursor(
    [ffi.c_void_p, ffi.c_int32, ffi.c_int32], ffi.c_void_p)
_SDL_CreateSystemCursor    = _lib.SDL_CreateSystemCursor([ffi.c_int32], ffi.c_void_p)
_SDL_SetCursor             = _lib.SDL_SetCursor([ffi.c_void_p], Tupu)
_SDL_GetCursor             = _lib.SDL_GetCursor([], ffi.c_void_p)
_SDL_FreeCursor            = _lib.SDL_FreeCursor([ffi.c_void_p], Tupu)

SDL_SYSTEM_CURSOR_ARROW     = 0
SDL_SYSTEM_CURSOR_IBEAM     = 1
SDL_SYSTEM_CURSOR_WAIT      = 2
SDL_SYSTEM_CURSOR_CROSSHAIR = 3
SDL_SYSTEM_CURSOR_WAITARROW = 4
SDL_SYSTEM_CURSOR_SIZENWSE  = 5
SDL_SYSTEM_CURSOR_SIZENESW  = 6
SDL_SYSTEM_CURSOR_SIZEWE    = 7
SDL_SYSTEM_CURSOR_SIZENS    = 8
SDL_SYSTEM_CURSOR_SIZEALL   = 9
SDL_SYSTEM_CURSOR_NO        = 10
SDL_SYSTEM_CURSOR_HAND      = 11

# --- Clipboard ---
_SDL_GetClipboardText  = _lib.SDL_GetClipboardText([], ffi.c_char_p)
_SDL_SetClipboardText  = _lib.SDL_SetClipboardText([ffi.c_char_p], ffi.c_int32)
_SDL_HasClipboardText  = _lib.SDL_HasClipboardText([], ffi.c_int32)

# --- Audio ---
_SDL_GetNumAudioDrivers  = _lib.SDL_GetNumAudioDrivers([], ffi.c_int32)
_SDL_GetAudioDriver      = _lib.SDL_GetAudioDriver([ffi.c_int32], ffi.c_char_p)
_SDL_GetCurrentAudioDriver = _lib.SDL_GetCurrentAudioDriver([], ffi.c_char_p)
_SDL_GetNumAudioDevices  = _lib.SDL_GetNumAudioDevices([ffi.c_int32], ffi.c_int32)
_SDL_GetAudioDeviceName  = _lib.SDL_GetAudioDeviceName(
    [ffi.c_int32, ffi.c_int32], ffi.c_char_p)
_SDL_OpenAudioDevice     = _lib.SDL_OpenAudioDevice(
    [ffi.c_char_p, ffi.c_int32, ffi.c_void_p, ffi.c_void_p, ffi.c_int32],
    ffi.c_uint32)
_SDL_CloseAudioDevice    = _lib.SDL_CloseAudioDevice([ffi.c_uint32], Tupu)
_SDL_PauseAudioDevice    = _lib.SDL_PauseAudioDevice([ffi.c_uint32, ffi.c_int32], Tupu)
_SDL_QueueAudio          = _lib.SDL_QueueAudio(
    [ffi.c_uint32, ffi.c_void_p, ffi.c_uint32], ffi.c_int32)
_SDL_DequeueAudio        = _lib.SDL_DequeueAudio(
    [ffi.c_uint32, ffi.c_void_p, ffi.c_uint32], ffi.c_uint32)
_SDL_GetQueuedAudioSize  = _lib.SDL_GetQueuedAudioSize([ffi.c_uint32], ffi.c_uint32)
_SDL_ClearQueuedAudio    = _lib.SDL_ClearQueuedAudio([ffi.c_uint32], Tupu)
_SDL_GetAudioDeviceStatus = _lib.SDL_GetAudioDeviceStatus([ffi.c_uint32], ffi.c_int32)
_SDL_LockAudioDevice     = _lib.SDL_LockAudioDevice([ffi.c_uint32], Tupu)
_SDL_UnlockAudioDevice   = _lib.SDL_UnlockAudioDevice([ffi.c_uint32], Tupu)
_SDL_MixAudioFormat      = _lib.SDL_MixAudioFormat(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_uint16, ffi.c_uint32, ffi.c_int32], Tupu)

SDL_AUDIO_STOPPED = 0
SDL_AUDIO_PLAYING = 1
SDL_AUDIO_PAUSED  = 2
SDL_MIX_MAXVOLUME = 128

SDL_AUDIO_ALLOW_FREQUENCY_CHANGE  = 0x00000001
SDL_AUDIO_ALLOW_FORMAT_CHANGE     = 0x00000002
SDL_AUDIO_ALLOW_CHANNELS_CHANGE   = 0x00000004
SDL_AUDIO_ALLOW_SAMPLES_CHANGE    = 0x00000008
SDL_AUDIO_ALLOW_ANY_CHANGE        = 0x0000000F

# --- OpenGL ---
_SDL_GL_CreateContext   = _lib.SDL_GL_CreateContext([ffi.c_void_p], ffi.c_void_p)
_SDL_GL_DeleteContext   = _lib.SDL_GL_DeleteContext([ffi.c_void_p], Tupu)
_SDL_GL_MakeCurrent     = _lib.SDL_GL_MakeCurrent(
    [ffi.c_void_p, ffi.c_void_p], ffi.c_int32)
_SDL_GL_GetCurrentContext = _lib.SDL_GL_GetCurrentContext([], ffi.c_void_p)
_SDL_GL_SwapWindow      = _lib.SDL_GL_SwapWindow([ffi.c_void_p], Tupu)
_SDL_GL_SetSwapInterval = _lib.SDL_GL_SetSwapInterval([ffi.c_int32], ffi.c_int32)
_SDL_GL_GetSwapInterval = _lib.SDL_GL_GetSwapInterval([], ffi.c_int32)
_SDL_GL_SetAttribute    = _lib.SDL_GL_SetAttribute([ffi.c_int32, ffi.c_int32], ffi.c_int32)
_SDL_GL_GetAttribute    = _lib.SDL_GL_GetAttribute(
    [ffi.c_int32, ffi.c_void_p], ffi.c_int32)
_SDL_GL_GetProcAddress  = _lib.SDL_GL_GetProcAddress([ffi.c_char_p], ffi.c_void_p)
_SDL_GL_GetDrawableSize = _lib.SDL_GL_GetDrawableSize(
    [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p], Tupu)
_SDL_GL_LoadLibrary     = _lib.SDL_GL_LoadLibrary([ffi.c_char_p], ffi.c_int32)
_SDL_GL_UnloadLibrary   = _lib.SDL_GL_UnloadLibrary([], Tupu)

# --- RWops (for BMP save) ---
_SDL_RWFromFile         = _lib.SDL_RWFromFile([ffi.c_char_p, ffi.c_char_p], ffi.c_void_p)
_SDL_RWclose            = _lib.SDL_RWclose([ffi.c_void_p], ffi.c_int32)

# ==============================================================================
#  Helpers
# ==============================================================================

fafanua get_error():
    raw = _SDL_GetError()
    rudisha raw ikiwa raw ingine ""

fafanua clear_error():
    _SDL_ClearError()

fafanua _check(ret, label="SDL"):
    ikiwa ret < 0:
        ibua SDLError(umbiza_maneno("{label} failed: {get_error()}"))

ainisha SDLError(Isipokuwa):
    pita

fafanua _enc(s):
    rudisha s.encode("utf-8") ikiwa ni_sampuli(s, maneno) ingine s

fafanua _read_int_buf(buf):
    b = ffi.buffer_to_bytes(buf, 4)
    rudisha b[0] | (b[1] << 8) | (b[2] << 16) | (b[3] << 24)

# ==============================================================================
#  Event class
# ==============================================================================

ainisha Event:
    """
    Wraps a raw SDL_Event buffer (56 bytes) and exposes typed field access.

    Usage:
        ev = Event()
        while ev.poll():
            if ev.type == SDL_QUIT:
                running = False
            elif ev.type == SDL_KEYDOWN:
                print(ev.scancode, ev.sym)
            elif ev.type == SDL_MOUSEBUTTONDOWN:
                print(ev.x, ev.y, ev.button)
    """
    fafanua __anza__(nafsi):
        nafsi._buf = ffi.malloc(_SZ_EVENT)
        nafsi.type = 0

    # --- Polling ---
    fafanua poll(nafsi):
        """Return True if an event was available and fill self."""
        got = _SDL_PollEvent(nafsi._buf)
        ikiwa got:
            nafsi.type = _read_u32(nafsi._buf, 0)
        rudisha got != 0

    fafanua wait(nafsi):
        """Block until an event is available."""
        _SDL_WaitEvent(nafsi._buf)
        nafsi.type = _read_u32(nafsi._buf, 0)

    fafanua wait_timeout(nafsi, ms):
        """Block up to ms milliseconds. Returns True if event received."""
        got = _SDL_WaitEventTimeout(nafsi._buf, ms)
        ikiwa got:
            nafsi.type = _read_u32(nafsi._buf, 0)
        rudisha got != 0

    fafanua push(nafsi):
        """Push this event onto the queue."""
        _read_u32(nafsi._buf, 0)   # ensure type is set
        _SDL_PushEvent(nafsi._buf)

    # --- Common fields ---
    @sifa
    fafanua timestamp(nafsi):            rudisha _read_u32(nafsi._buf,  4)

    # --- Keyboard fields (SDL_KEYDOWN / SDL_KEYUP) ---
    @sifa
    fafanua window_id(nafsi):            rudisha _read_u32(nafsi._buf,  8)
    @sifa
    fafanua state(nafsi):                rudisha _read_u8( nafsi._buf, 12)
    @sifa
    fafanua repeat(nafsi):               rudisha _read_u8( nafsi._buf, 13)
    @sifa
    fafanua scancode(nafsi):             rudisha _read_i32(nafsi._buf, 16)
    @sifa
    fafanua sym(nafsi):                  rudisha _read_i32(nafsi._buf, 20)
    @sifa
    fafanua mod(nafsi):                  rudisha _read_u16(nafsi._buf, 24)

    # --- Mouse motion (SDL_MOUSEMOTION) ---
    @sifa
    fafanua which(nafsi):                rudisha _read_u32(nafsi._buf, 12)
    @sifa
    fafanua mouse_state(nafsi):          rudisha _read_u32(nafsi._buf, 16)
    @sifa
    fafanua x(nafsi):                    rudisha _read_i32(nafsi._buf, 20)
    @sifa
    fafanua y(nafsi):                    rudisha _read_i32(nafsi._buf, 24)
    @sifa
    fafanua xrel(nafsi):                 rudisha _read_i32(nafsi._buf, 28)
    @sifa
    fafanua yrel(nafsi):                 rudisha _read_i32(nafsi._buf, 32)

    # --- Mouse button (SDL_MOUSEBUTTONDOWN / SDL_MOUSEBUTTONUP) ---
    @sifa
    fafanua button(nafsi):               rudisha _read_u8( nafsi._buf, 16)
    @sifa
    fafanua button_state(nafsi):         rudisha _read_u8( nafsi._buf, 17)
    @sifa
    fafanua clicks(nafsi):               rudisha _read_u8( nafsi._buf, 18)

    # --- Mouse wheel (SDL_MOUSEWHEEL) ---
    @sifa
    fafanua wheel_x(nafsi):              rudisha _read_i32(nafsi._buf, 16)
    @sifa
    fafanua wheel_y(nafsi):              rudisha _read_i32(nafsi._buf, 20)
    @sifa
    fafanua wheel_direction(nafsi):      rudisha _read_u32(nafsi._buf, 24)
    @sifa
    fafanua wheel_precise_x(nafsi):      rudisha _read_f32(nafsi._buf, 28)
    @sifa
    fafanua wheel_precise_y(nafsi):      rudisha _read_f32(nafsi._buf, 32)

    # --- Window event (SDL_WINDOWEVENT) ---
    @sifa
    fafanua window_event(nafsi):         rudisha _read_u8( nafsi._buf, 12)
    @sifa
    fafanua window_data1(nafsi):         rudisha _read_i32(nafsi._buf, 16)
    @sifa
    fafanua window_data2(nafsi):         rudisha _read_i32(nafsi._buf, 20)

    # --- Text input (SDL_TEXTINPUT) ---
    @sifa
    fafanua text(nafsi):
        raw = ffi.buffer_to_bytes(nafsi._buf, _SZ_EVENT)
        result = ""
        kwa i katika pengo(12, 44):
            ikiwa raw[i] == 0:
                vunja
            result = result + herufi(raw[i])
        rudisha result

    # --- Touch / finger events ---
    @sifa
    fafanua touch_id(nafsi):
        lo = _read_u32(nafsi._buf,  8)
        hi = _read_u32(nafsi._buf, 12)
        rudisha lo | (hi << 32)
    @sifa
    fafanua finger_id(nafsi):
        lo = _read_u32(nafsi._buf, 16)
        hi = _read_u32(nafsi._buf, 20)
        rudisha lo | (hi << 32)
    @sifa
    fafanua finger_x(nafsi):             rudisha _read_f32(nafsi._buf, 24)
    @sifa
    fafanua finger_y(nafsi):             rudisha _read_f32(nafsi._buf, 28)
    @sifa
    fafanua finger_dx(nafsi):            rudisha _read_f32(nafsi._buf, 32)
    @sifa
    fafanua finger_dy(nafsi):            rudisha _read_f32(nafsi._buf, 36)
    @sifa
    fafanua pressure(nafsi):             rudisha _read_f32(nafsi._buf, 40)

    # --- User event data ---
    @sifa
    fafanua user_code(nafsi):            rudisha _read_i32(nafsi._buf, 12)
    @sifa
    fafanua user_data1(nafsi):           rudisha _read_u32(nafsi._buf, 16)
    @sifa
    fafanua user_data2(nafsi):           rudisha _read_u32(nafsi._buf, 20)

    # --- Helpers ---
    fafanua set_type(nafsi, event_type):
        ffi.write_memory_with_offset(nafsi._buf, 0, ffi.c_uint32, event_type)
        nafsi.type = event_type

    fafanua mod_has(nafsi, flag):
        rudisha (nafsi.mod & flag) != 0

    fafanua free(nafsi):
        ikiwa nafsi._buf:
            ffi.free(nafsi._buf)
            nafsi._buf = Tupu


    fafanua uliza(nafsi, *args, **kwargs):
        rudisha nafsi.poll(*args, **kwargs)

# ==============================================================================
#  Window class
# ==============================================================================

ainisha Window:
    """
    Usage:
        win = Window("My App", 1280, 720)
        win = Window("My App", 1280, 720, SDL_WINDOW_RESIZABLE | SDL_WINDOW_OPENGL)
    """
    fafanua __anza__(nafsi, title, w, h, flags=SDL_WINDOW_SHOWN, x=SDL_WINDOWPOS_CENTERED, y=SDL_WINDOWPOS_CENTERED):
        nafsi.ptr = _SDL_CreateWindow(_enc(title), x, y, w, h, flags)
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("SDL_CreateWindow failed: {get_error()}"))
        nafsi._title = title
        nafsi.w = w
        nafsi.h = h

    # --- Properties ---
    fafanua get_id(nafsi):               rudisha _SDL_GetWindowID(nafsi.ptr)
    fafanua get_title(nafsi):
        raw = _SDL_GetWindowTitle(nafsi.ptr)
        rudisha raw ikiwa raw ingine ""
    fafanua set_title(nafsi, title):
        nafsi._title = title
        _SDL_SetWindowTitle(nafsi.ptr, _enc(title))

    fafanua get_size(nafsi):
        wb = ffi.malloc(4); hb = ffi.malloc(4)
        jaribu:
            _SDL_GetWindowSize(nafsi.ptr, wb, hb)
            rudisha (_read_int_buf(wb), _read_int_buf(hb))
        mwishowe:
            ffi.free(wb); ffi.free(hb)

    fafanua set_size(nafsi, w, h):
        _SDL_SetWindowSize(nafsi.ptr, w, h)

    fafanua get_position(nafsi):
        xb = ffi.malloc(4); yb = ffi.malloc(4)
        jaribu:
            _SDL_GetWindowPosition(nafsi.ptr, xb, yb)
            rudisha (_read_int_buf(xb), _read_int_buf(yb))
        mwishowe:
            ffi.free(xb); ffi.free(yb)

    fafanua set_position(nafsi, x, y):  _SDL_SetWindowPosition(nafsi.ptr, x, y)
    fafanua get_flags(nafsi):            rudisha _SDL_GetWindowFlags(nafsi.ptr)
    fafanua get_display_index(nafsi):    rudisha _SDL_GetWindowDisplayIndex(nafsi.ptr)

    # --- Visibility / state ---
    fafanua show(nafsi):                 _SDL_ShowWindow(nafsi.ptr)
    fafanua hide(nafsi):                 _SDL_HideWindow(nafsi.ptr)
    fafanua raise_window(nafsi):         _SDL_RaiseWindow(nafsi.ptr)
    fafanua minimize(nafsi):             _SDL_MinimizeWindow(nafsi.ptr)
    fafanua maximize(nafsi):             _SDL_MaximizeWindow(nafsi.ptr)
    fafanua restore(nafsi):              _SDL_RestoreWindow(nafsi.ptr)
    fafanua flash(nafsi, op=SDL_FLASH_BRIEFLY):
        _SDL_FlashWindow(nafsi.ptr, op)

    fafanua set_fullscreen(nafsi, flags=SDL_WINDOW_FULLSCREEN_DESKTOP):
        _check(_SDL_SetWindowFullscreen(nafsi.ptr, flags), "SetWindowFullscreen")

    fafanua set_bordered(nafsi, bordered):
        _SDL_SetWindowBordered(nafsi.ptr, 1 ikiwa bordered ingine 0)

    fafanua set_resizable(nafsi, resizable):
        _SDL_SetWindowResizable(nafsi.ptr, 1 ikiwa resizable ingine 0)

    fafanua set_opacity(nafsi, alpha):
        _check(_SDL_SetWindowOpacity(nafsi.ptr, alpha), "SetWindowOpacity")

    fafanua get_opacity(nafsi):
        buf = ffi.malloc(4)
        jaribu:
            _SDL_GetWindowOpacity(nafsi.ptr, buf)
            rudisha _read_f32(buf, 0)
        mwishowe:
            ffi.free(buf)

    fafanua set_min_size(nafsi, w, h):   _SDL_SetWindowMinimumSize(nafsi.ptr, w, h)
    fafanua set_max_size(nafsi, w, h):   _SDL_SetWindowMaximumSize(nafsi.ptr, w, h)
    fafanua set_grab(nafsi, grabbed):    _SDL_SetWindowGrab(nafsi.ptr, 1 ikiwa grabbed ingine 0)
    fafanua get_grab(nafsi):             rudisha _SDL_GetWindowGrab(nafsi.ptr) != 0
    fafanua set_icon(nafsi, surface_ptr): _SDL_SetWindowIcon(nafsi.ptr, surface_ptr)
    fafanua warp_mouse(nafsi, x, y):     _SDL_WarpMouseInWindow(nafsi.ptr, x, y)

    fafanua get_surface(nafsi):
        ptr = _SDL_GetWindowSurface(nafsi.ptr)
        s = Surface.__tengeneza__(Surface)
        s.ptr = ptr
        s._owned = Uongo
        rudisha s

    fafanua update_surface(nafsi):
        _check(_SDL_UpdateWindowSurface(nafsi.ptr), "UpdateWindowSurface")

    # --- GL ---
    fafanua gl_swap(nafsi):              _SDL_GL_SwapWindow(nafsi.ptr)

    fafanua gl_get_drawable_size(nafsi):
        wb = ffi.malloc(4); hb = ffi.malloc(4)
        jaribu:
            _SDL_GL_GetDrawableSize(nafsi.ptr, wb, hb)
            rudisha (_read_int_buf(wb), _read_int_buf(hb))
        mwishowe:
            ffi.free(wb); ffi.free(hb)

    fafanua destroy(nafsi):
        ikiwa nafsi.ptr:
            _SDL_DestroyWindow(nafsi.ptr)
            nafsi.ptr = Tupu

# ==============================================================================
#  Renderer class
# ==============================================================================

ainisha Renderer:
    """
    Usage:
        r = Renderer(window)
        r = Renderer(window, flags=SDL_RENDERER_ACCELERATED|SDL_RENDERER_PRESENTVSYNC)

        r.set_draw_color(255, 0, 0, 255)
        r.clear()
        r.fill_rect(10, 10, 100, 50)
        r.present()
    """
    fafanua __anza__(nafsi, window, index=-1, flags=0):
        win_ptr = window.ptr ikiwa ni_sampuli(window, Window) ingine window
        nafsi.ptr = _SDL_CreateRenderer(win_ptr, index, flags)
        ikiwa (nafsi.ptr ni Tupu au nafsi.ptr.Address == 0) na flags != 0:
            nafsi.ptr = _SDL_CreateRenderer(win_ptr, index, 0)
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            surface = _SDL_GetWindowSurface(win_ptr)
            nafsi.ptr = _SDL_CreateSoftwareRenderer(surface)
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("SDL_CreateRenderer failed: {get_error()}"))

    # --- Draw color ---
    fafanua set_draw_color(nafsi, r, g, b, a=255):
        _SDL_SetRenderDrawColor(nafsi.ptr, r, g, b, a)

    fafanua get_draw_color(nafsi):
        rb = ffi.malloc(1); gb = ffi.malloc(1)
        bb = ffi.malloc(1); ab = ffi.malloc(1)
        jaribu:
            _SDL_GetRenderDrawColor(nafsi.ptr, rb, gb, bb, ab)
            r = ffi.buffer_to_bytes(rb, 1)[0]
            g = ffi.buffer_to_bytes(gb, 1)[0]
            b = ffi.buffer_to_bytes(bb, 1)[0]
            a = ffi.buffer_to_bytes(ab, 1)[0]
            rudisha (r, g, b, a)
        mwishowe:
            ffi.free(rb); ffi.free(gb); ffi.free(bb); ffi.free(ab)

    fafanua set_blend_mode(nafsi, mode):
        _SDL_SetRenderDrawBlendMode(nafsi.ptr, mode)

    # --- Frame ---
    fafanua clear(nafsi):                _SDL_RenderClear(nafsi.ptr)
    fafanua present(nafsi):              _SDL_RenderPresent(nafsi.ptr)
    fafanua flush(nafsi):                _SDL_RenderFlush(nafsi.ptr)

    # --- Primitives ---
    fafanua draw_point(nafsi, x, y):
        _SDL_RenderDrawPoint(nafsi.ptr, x, y)

    fafanua draw_points(nafsi, points):
        """points: list of (x, y) tuples."""
        n   = urefu(points)
        buf = ffi.malloc(n * _SZ_POINT)
        jaribu:
            kwa i katika pengo(n):
                ffi.write_memory_with_offset(buf, i*8,   ffi.c_int32, points[i][0])
                ffi.write_memory_with_offset(buf, i*8+4, ffi.c_int32, points[i][1])
            _SDL_RenderDrawPoints(nafsi.ptr, buf, n)
        mwishowe:
            ffi.free(buf)

    fafanua draw_line(nafsi, x1, y1, x2, y2):
        _SDL_RenderDrawLine(nafsi.ptr, x1, y1, x2, y2)

    fafanua draw_lines(nafsi, points):
        """points: list of (x, y) tuples defining a polyline."""
        n   = urefu(points)
        buf = ffi.malloc(n * _SZ_POINT)
        jaribu:
            kwa i katika pengo(n):
                ffi.write_memory_with_offset(buf, i*8,   ffi.c_int32, points[i][0])
                ffi.write_memory_with_offset(buf, i*8+4, ffi.c_int32, points[i][1])
            _SDL_RenderDrawLines(nafsi.ptr, buf, n)
        mwishowe:
            ffi.free(buf)

    fafanua draw_rect(nafsi, x, y, w, h):
        buf = make_rect(x, y, w, h)
        jaribu:
            _SDL_RenderDrawRect(nafsi.ptr, buf)
        mwishowe:
            ffi.free(buf)

    fafanua fill_rect(nafsi, x, y, w, h):
        buf = make_rect(x, y, w, h)
        jaribu:
            _SDL_RenderFillRect(nafsi.ptr, buf)
        mwishowe:
            ffi.free(buf)

    fafanua fill_screen(nafsi):
        _SDL_RenderFillRect(nafsi.ptr, ffi.c_void_p(0))

    fafanua draw_rects(nafsi, rects):
        """rects: list of (x,y,w,h) tuples."""
        n   = urefu(rects)
        buf = ffi.malloc(n * _SZ_RECT)
        jaribu:
            kwa i katika pengo(n):
                ffi.write_memory_with_offset(buf, i*16,    ffi.c_int32, rects[i][0])
                ffi.write_memory_with_offset(buf, i*16+4,  ffi.c_int32, rects[i][1])
                ffi.write_memory_with_offset(buf, i*16+8,  ffi.c_int32, rects[i][2])
                ffi.write_memory_with_offset(buf, i*16+12, ffi.c_int32, rects[i][3])
            _SDL_RenderDrawRects(nafsi.ptr, buf, n)
        mwishowe:
            ffi.free(buf)

    fafanua fill_rects(nafsi, rects):
        n   = urefu(rects)
        buf = ffi.malloc(n * _SZ_RECT)
        jaribu:
            kwa i katika pengo(n):
                ffi.write_memory_with_offset(buf, i*16,    ffi.c_int32, rects[i][0])
                ffi.write_memory_with_offset(buf, i*16+4,  ffi.c_int32, rects[i][1])
                ffi.write_memory_with_offset(buf, i*16+8,  ffi.c_int32, rects[i][2])
                ffi.write_memory_with_offset(buf, i*16+12, ffi.c_int32, rects[i][3])
            _SDL_RenderFillRects(nafsi.ptr, buf, n)
        mwishowe:
            ffi.free(buf)

    # --- Texture ---
    fafanua copy(nafsi, texture, src=Tupu, dst=Tupu):
        """src / dst: (x,y,w,h) tuples or None for full area."""
        tex_ptr = texture.ptr ikiwa ni_sampuli(texture, Texture) ingine texture
        src_buf = make_rect(*src) ikiwa src ingine ffi.c_void_p(0)
        dst_buf = make_rect(*dst) ikiwa dst ingine ffi.c_void_p(0)
        jaribu:
            _SDL_RenderCopy(nafsi.ptr, tex_ptr, src_buf, dst_buf)
        mwishowe:
            ikiwa src:
                ffi.free(src_buf)
            ikiwa dst:
                ffi.free(dst_buf)

    fafanua copy_ex(nafsi, texture, src, dst, angle, center=Tupu, flip=SDL_FLIP_NONE):
        tex_ptr = texture.ptr ikiwa ni_sampuli(texture, Texture) ingine texture
        src_buf = make_rect(*src) ikiwa src ingine ffi.c_void_p(0)
        dst_buf = make_rect(*dst) ikiwa dst ingine ffi.c_void_p(0)
        ctr_buf = make_point(*center) ikiwa center ingine ffi.c_void_p(0)
        jaribu:
            _SDL_RenderCopyEx(nafsi.ptr, tex_ptr, src_buf, dst_buf, angle, ctr_buf, flip)
        mwishowe:
            ikiwa src:    ffi.free(src_buf)
            ikiwa dst:    ffi.free(dst_buf)
            ikiwa center: ffi.free(ctr_buf)

    fafanua geometry(nafsi, texture, vertices, indices=Tupu):
        """
        Render triangles.  vertices: list of (x, y, r, g, b, a, u, v) tuples.
        SDL_Vertex layout: [float x, float y, uint8 r,g,b,a, float u, float v] = 20 bytes
        """
        tex_ptr = texture.ptr ikiwa ni_sampuli(texture, Texture) ingine (texture ikiwa texture ingine ffi.c_void_p(0))
        n    = urefu(vertices)
        vbuf = ffi.malloc(n * _SZ_VERTEX)
        ibuf = Tupu
        idadi   = 0
        jaribu:
            kwa i katika pengo(n):
                v   = vertices[i]
                off = i * _SZ_VERTEX
                ffi.write_memory_with_offset(vbuf, off,    ffi.c_float,  v[0])
                ffi.write_memory_with_offset(vbuf, off+4,  ffi.c_float,  v[1])
                ffi.write_memory_with_offset(vbuf, off+8,  ffi.c_uint8,  v[2])
                ffi.write_memory_with_offset(vbuf, off+9,  ffi.c_uint8,  v[3])
                ffi.write_memory_with_offset(vbuf, off+10, ffi.c_uint8,  v[4])
                ffi.write_memory_with_offset(vbuf, off+11, ffi.c_uint8,  v[5])
                ffi.write_memory_with_offset(vbuf, off+12, ffi.c_float,  v[6])
                ffi.write_memory_with_offset(vbuf, off+16, ffi.c_float,  v[7])

            ikiwa indices:
                idadi   = urefu(indices)
                ibuf = ffi.malloc(idadi * 4)
                kwa i katika pengo(idadi):
                    ffi.write_memory_with_offset(ibuf, i*4, ffi.c_int32, indices[i])

            _SDL_RenderGeometry(nafsi.ptr, tex_ptr, vbuf, n, ibuf ikiwa ibuf ingine ffi.c_void_p(0), idadi)
        mwishowe:
            ffi.free(vbuf)
            ikiwa ibuf:
                ffi.free(ibuf)

    # --- Target texture ---
    fafanua set_target(nafsi, texture=Tupu):
        ptr = texture.ptr ikiwa ni_sampuli(texture, Texture) ingine (texture ikiwa texture ingine ffi.c_void_p(0))
        _check(_SDL_SetRenderTarget(nafsi.ptr, ptr), "SetRenderTarget")

    fafanua get_target(nafsi):           rudisha _SDL_GetRenderTarget(nafsi.ptr)

    # --- Viewport / clip ---
    fafanua set_viewport(nafsi, x, y, w, h):
        buf = make_rect(x, y, w, h)
        jaribu:
            _SDL_RenderSetViewport(nafsi.ptr, buf)
        mwishowe:
            ffi.free(buf)

    fafanua reset_viewport(nafsi):
        _SDL_RenderSetViewport(nafsi.ptr, ffi.c_void_p(0))

    fafanua set_clip_rect(nafsi, x, y, w, h):
        buf = make_rect(x, y, w, h)
        jaribu:
            _SDL_RenderSetClipRect(nafsi.ptr, buf)
        mwishowe:
            ffi.free(buf)

    fafanua disable_clip(nafsi):
        _SDL_RenderSetClipRect(nafsi.ptr, ffi.c_void_p(0))

    # --- Scale / logical size ---
    fafanua set_logical_size(nafsi, w, h):
        _check(_SDL_RenderSetLogicalSize(nafsi.ptr, w, h), "SetLogicalSize")

    fafanua set_scale(nafsi, sx, sy):
        _check(_SDL_RenderSetScale(nafsi.ptr, sx, sy), "SetScale")

    fafanua get_output_size(nafsi):
        wb = ffi.malloc(4); hb = ffi.malloc(4)
        jaribu:
            _SDL_GetRendererOutputSize(nafsi.ptr, wb, hb)
            rudisha (_read_int_buf(wb), _read_int_buf(hb))
        mwishowe:
            ffi.free(wb); ffi.free(hb)

    # --- Pixel readback ---
    fafanua read_pixels(nafsi, x, y, w, h, fmt=SDL_PIXELFORMAT_ARGB8888):
        pitch  = w * 4
        buf    = ffi.malloc(h * pitch)
        rect   = make_rect(x, y, w, h)
        jaribu:
            _SDL_RenderReadPixels(nafsi.ptr, rect, fmt, buf, pitch)
            rudisha ffi.buffer_to_bytes(buf, h * pitch)
        mwishowe:
            ffi.free(buf)
            ffi.free(rect)

    fafanua destroy(nafsi):
        ikiwa nafsi.ptr:
            _SDL_DestroyRenderer(nafsi.ptr)
            nafsi.ptr = Tupu


    fafanua safisha(nafsi, *args, **kwargs):
        rudisha nafsi.clear(*args, **kwargs)

    fafanua onyesha(nafsi, *args, **kwargs):
        rudisha nafsi.present(*args, **kwargs)

# ==============================================================================
#  Texture class
# ==============================================================================

ainisha Texture:
    """
    Usage:
        tex = Texture(renderer, SDL_PIXELFORMAT_ARGB8888,
                      SDL_TEXTUREACCESS_STREAMING, 800, 600)
        tex.update(None, pixel_bytes, pitch=800*4)
        renderer.copy(tex)
        tex.destroy()
    """
    fafanua __anza__(nafsi, renderer, fmt, access, w, h):
        rptr = renderer.ptr ikiwa ni_sampuli(renderer, Renderer) ingine renderer
        nafsi.ptr = _SDL_CreateTexture(rptr, fmt, access, w, h)
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("SDL_CreateTexture failed: {get_error()}"))
        nafsi.w = w
        nafsi.h = h
        nafsi.fmt = fmt

    @mbinu_tuli
    fafanua from_surface(renderer, surface):
        rptr = renderer.ptr ikiwa ni_sampuli(renderer, Renderer) ingine renderer
        sptr = surface.ptr  ikiwa ni_sampuli(surface,  Surface)  ingine surface
        ptr  = _SDL_CreateTextureFromSurface(rptr, sptr)
        ikiwa ptr ni Tupu au ptr.Address == 0:
            ibua SDLError(umbiza_maneno("CreateTextureFromSurface: {get_error()}"))
        t     = Texture.__tengeneza__(Texture)
        t.ptr = ptr
        t.fmt = 0
        # Query actual size
        wb = ffi.malloc(4); hb = ffi.malloc(4)
        jaribu:
            _SDL_QueryTexture(ptr, ffi.c_void_p(0), ffi.c_void_p(0), wb, hb)
            t.w = _read_int_buf(wb)
            t.h = _read_int_buf(hb)
        mwishowe:
            ffi.free(wb); ffi.free(hb)
        rudisha t

    fafanua update(nafsi, rect, pixels, pitch):
        """pixels: bytes or a C pointer. rect: (x,y,w,h) or None."""
        rect_buf = make_rect(*rect) ikiwa rect ingine ffi.c_void_p(0)
        jaribu:
            _SDL_UpdateTexture(nafsi.ptr, rect_buf, pixels, pitch)
        mwishowe:
            ikiwa rect:
                ffi.free(rect_buf)

    fafanua lock(nafsi, rect=Tupu):
        """Returns (pixel_ptr, pitch). Must call unlock() when done."""
        rect_buf = make_rect(*rect) ikiwa rect ingine ffi.c_void_p(0)
        pxbuf    = ffi.malloc(8)   # void*
        ptbuf    = ffi.malloc(4)   # int
        jaribu:
            _check(_SDL_LockTexture(nafsi.ptr, rect_buf, pxbuf, ptbuf), "LockTexture")
            px    = ffi.read_memory_with_offset(pxbuf, 0, ffi.c_void_p)
            pitch = _read_int_buf(ptbuf)
            rudisha (px, pitch)
        mwishowe:
            ffi.free(pxbuf); ffi.free(ptbuf)
            ikiwa rect: ffi.free(rect_buf)

    fafanua unlock(nafsi):               _SDL_UnlockTexture(nafsi.ptr)

    fafanua set_blend_mode(nafsi, mode): _SDL_SetTextureBlendMode(nafsi.ptr, mode)
    fafanua set_color_mod(nafsi, r, g, b): _SDL_SetTextureColorMod(nafsi.ptr, r, g, b)
    fafanua set_alpha_mod(nafsi, a):     _SDL_SetTextureAlphaMod(nafsi.ptr, a)

    fafanua query(nafsi):
        fmtb = ffi.malloc(4); accb = ffi.malloc(4)
        wb   = ffi.malloc(4); hb   = ffi.malloc(4)
        jaribu:
            _SDL_QueryTexture(nafsi.ptr, fmtb, accb, wb, hb)
            rudisha {
                "format": _read_int_buf(fmtb),
                "access": _read_int_buf(accb),
                "w":      _read_int_buf(wb),
                "h":      _read_int_buf(hb),
            }
        mwishowe:
            ffi.free(fmtb); ffi.free(accb); ffi.free(wb); ffi.free(hb)

    fafanua destroy(nafsi):
        ikiwa nafsi.ptr:
            _SDL_DestroyTexture(nafsi.ptr)
            nafsi.ptr = Tupu


    fafanua sasisha(nafsi, *args, **kwargs):
        rudisha nafsi.update(*args, **kwargs)

    fafanua haribu(nafsi, *args, **kwargs):
        rudisha nafsi.destroy(*args, **kwargs)

# ==============================================================================
#  Surface class
# ==============================================================================

ainisha Surface:
    """
    Usage:
        s = Surface.create(800, 600)
        s = Surface.create_with_format(800, 600, SDL_PIXELFORMAT_ARGB8888)
        s.fill(None, 0xFF000000)
        s.save_bmp("screenshot.bmp")
        s.free()
    """
    fafanua __anza__(nafsi, w, h, depth=32, rmask=0xFF0000, gmask=0x00FF00, bmask=0x0000FF, amask=0xFF000000):
        nafsi.ptr    = _SDL_CreateRGBSurface(0, w, h, depth, rmask, gmask, bmask, amask)
        nafsi._owned = Kweli
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("SDL_CreateRGBSurface: {get_error()}"))

    @mbinu_tuli
    fafanua create(w, h):
        rudisha Surface(w, h)

    @mbinu_tuli
    fafanua create_with_format(w, h, fmt=SDL_PIXELFORMAT_ARGB8888):
        s       = Surface.__tengeneza__(Surface)
        s.ptr   = _SDL_CreateRGBSurfaceWithFormat(0, w, h, 32, fmt)
        s._owned = Kweli
        ikiwa s.ptr ni Tupu au s.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("CreateRGBSurfaceWithFormat: {get_error()}"))
        rudisha s

    @mbinu_tuli
    fafanua from_ptr(ptr, owned=Uongo):
        s        = Surface.__tengeneza__(Surface)
        s.ptr    = ptr
        s._owned = owned
        rudisha s

    fafanua fill(nafsi, rect, color):
        rect_buf = make_rect(*rect) ikiwa rect ingine ffi.c_void_p(0)
        jaribu:
            _SDL_FillRect(nafsi.ptr, rect_buf, color)
        mwishowe:
            ikiwa rect: ffi.free(rect_buf)

    fafanua blit(nafsi, src, src_rect=Tupu, dst_rect=Tupu):
        sptr = src.ptr ikiwa ni_sampuli(src, Surface) ingine src
        sbuf = make_rect(*src_rect) ikiwa src_rect ingine ffi.c_void_p(0)
        dbuf = make_rect(*dst_rect) ikiwa dst_rect ingine ffi.c_void_p(0)
        jaribu:
            _SDL_BlitSurface(sptr, sbuf, nafsi.ptr, dbuf)
        mwishowe:
            ikiwa src_rect: ffi.free(sbuf)
            ikiwa dst_rect: ffi.free(dbuf)

    fafanua blit_scaled(nafsi, src, src_rect=Tupu, dst_rect=Tupu):
        sptr = src.ptr ikiwa ni_sampuli(src, Surface) ingine src
        sbuf = make_rect(*src_rect) ikiwa src_rect ingine ffi.c_void_p(0)
        dbuf = make_rect(*dst_rect) ikiwa dst_rect ingine ffi.c_void_p(0)
        jaribu:
            _SDL_BlitScaled(sptr, sbuf, nafsi.ptr, dbuf)
        mwishowe:
            ikiwa src_rect: ffi.free(sbuf)
            ikiwa dst_rect: ffi.free(dbuf)

    fafanua set_blend_mode(nafsi, mode): _SDL_SetSurfaceBlendMode(nafsi.ptr, mode)
    fafanua set_alpha_mod(nafsi, a):     _SDL_SetSurfaceAlphaMod(nafsi.ptr, a)
    fafanua set_color_key(nafsi, flag, color): _SDL_SetColorKey(nafsi.ptr, flag, color)

    fafanua convert_format(nafsi, fmt=SDL_PIXELFORMAT_ARGB8888):
        ptr = _SDL_ConvertSurfaceFormat(nafsi.ptr, fmt, 0)
        rudisha Surface.from_ptr(ptr, owned=Kweli)

    fafanua lock(nafsi):                 _check(_SDL_LockSurface(nafsi.ptr), "LockSurface")
    fafanua unlock(nafsi):               _SDL_UnlockSurface(nafsi.ptr)

    fafanua save_bmp(nafsi, path):
        rw = _SDL_RWFromFile(_enc(path), b"wb")
        _SDL_SaveBMP_RW(nafsi.ptr, rw, 1)   # 1 = close RW after write

    fafanua free(nafsi):
        ikiwa nafsi._owned na nafsi.ptr:
            _SDL_FreeSurface(nafsi.ptr)
            nafsi.ptr = Tupu

# ==============================================================================
#  Audio class
# ==============================================================================

ainisha AudioDevice:
    """
    Queue-based audio output (no callback).

    Usage:
        dev = AudioDevice(freq=44100, fmt=AUDIO_S16, channels=2, samples=1024)
        dev.queue(pcm_bytes)
        dev.play()
        # in loop:
        while dev.queued_size() > target:
            delay(1)
        dev.close()
    """
    fafanua __anza__(nafsi, device_name=Tupu, is_capture=Uongo, freq=44100, fmt=AUDIO_S16, channels=2, samples=1024):
        spec = ffi.malloc(_SZ_AUDIOSPEC)
        jaribu:
            ffi.write_memory_with_offset(spec,  0, ffi.c_int32,  freq)
            ffi.write_memory_with_offset(spec,  4, ffi.c_uint16, fmt)
            ffi.write_memory_with_offset(spec,  6, ffi.c_uint8,  channels)
            ffi.write_memory_with_offset(spec,  8, ffi.c_uint16, samples)
            # callback = NULL (queue mode)
            ffi.write_memory_with_offset(spec, 16, ffi.c_uint64, 0)

            name = _enc(device_name) ikiwa device_name ingine ffi.c_void_p(0)
            nafsi._id = _SDL_OpenAudioDevice( name, 1 ikiwa is_capture ingine 0, spec, ffi.c_void_p(0), 0)
        mwishowe:
            ffi.free(spec)

        ikiwa nafsi._id == 0:
            ibua SDLError(umbiza_maneno("SDL_OpenAudioDevice: {get_error()}"))

    fafanua play(nafsi):             _SDL_PauseAudioDevice(nafsi._id, 0)
    fafanua pause(nafsi):            _SDL_PauseAudioDevice(nafsi._id, 1)
    fafanua get_status(nafsi):       rudisha _SDL_GetAudioDeviceStatus(nafsi._id)
    fafanua is_playing(nafsi):       rudisha nafsi.get_status() == SDL_AUDIO_PLAYING

    fafanua queue(nafsi, data):
        ikiwa ni_sampuli(data, (baiti, safu_ya_baiti)):
            _check(_SDL_QueueAudio(nafsi._id, data, urefu(data)), "QueueAudio")
        ingine:
            ibua KosaLaAina("data must be bytes or bytearray")

    fafanua dequeue(nafsi, n):
        buf = ffi.malloc(n)
        jaribu:
            got = _SDL_DequeueAudio(nafsi._id, buf, n)
            rudisha ffi.buffer_to_bytes(buf, got)
        mwishowe:
            ffi.free(buf)

    fafanua queued_size(nafsi):      rudisha _SDL_GetQueuedAudioSize(nafsi._id)
    fafanua clear(nafsi):            _SDL_ClearQueuedAudio(nafsi._id)
    fafanua lock(nafsi):             _SDL_LockAudioDevice(nafsi._id)
    fafanua unlock(nafsi):           _SDL_UnlockAudioDevice(nafsi._id)

    fafanua close(nafsi):
        ikiwa nafsi._id:
            _SDL_CloseAudioDevice(nafsi._id)
            nafsi._id = 0

# ==============================================================================
#  OpenGL Context class
# ==============================================================================

ainisha GLContext:
    """
    Usage:
        window = Window("GL", 800, 600, SDL_WINDOW_OPENGL)
        GL.set_attribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3)
        GL.set_attribute(SDL_GL_CONTEXT_MINOR_VERSION, 3)
        GL.set_attribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE)
        ctx = GLContext(window)
        ctx.make_current(window)
        window.gl_swap()
        ctx.delete()
    """
    fafanua __anza__(nafsi, window):
        win_ptr   = window.ptr ikiwa ni_sampuli(window, Window) ingine window
        nafsi.ptr  = _SDL_GL_CreateContext(win_ptr)
        ikiwa nafsi.ptr ni Tupu au nafsi.ptr.Address == 0:
            ibua SDLError(umbiza_maneno("SDL_GL_CreateContext: {get_error()}"))

    fafanua make_current(nafsi, window):
        win_ptr = window.ptr ikiwa ni_sampuli(window, Window) ingine window
        _check(_SDL_GL_MakeCurrent(win_ptr, nafsi.ptr), "GL_MakeCurrent")

    fafanua delete(nafsi):
        ikiwa nafsi.ptr:
            _SDL_GL_DeleteContext(nafsi.ptr)
            nafsi.ptr = Tupu

ainisha GL:
    """Static helpers for OpenGL context configuration."""
    @mbinu_tuli
    fafanua set_attribute(attr, value):
        _check(_SDL_GL_SetAttribute(attr, value), "GL_SetAttribute")

    @mbinu_tuli
    fafanua get_attribute(attr):
        buf = ffi.malloc(4)
        jaribu:
            _SDL_GL_GetAttribute(attr, buf)
            rudisha _read_int_buf(buf)
        mwishowe:
            ffi.free(buf)

    @mbinu_tuli
    fafanua set_swap_interval(interval):
        _check(_SDL_GL_SetSwapInterval(interval), "GL_SetSwapInterval")

    @mbinu_tuli
    fafanua get_swap_interval():
        rudisha _SDL_GL_GetSwapInterval()

    @mbinu_tuli
    fafanua get_proc_address(name):
        rudisha _SDL_GL_GetProcAddress(_enc(name))

    @mbinu_tuli
    fafanua load_library(path=Tupu):
        p = _enc(path) ikiwa path ingine ffi.c_void_p(0)
        _check(_SDL_GL_LoadLibrary(p), "GL_LoadLibrary")

    @mbinu_tuli
    fafanua unload_library():
        _SDL_GL_UnloadLibrary()

# ==============================================================================
#  Cursor class
# ==============================================================================

ainisha Cursor:
    """
    Usage:
        c = Cursor.system(SDL_SYSTEM_CURSOR_HAND)
        c.set()
        c.free()
    """
    fafanua __anza__(nafsi, ptr):
        nafsi.ptr = ptr

    @mbinu_tuli
    fafanua system(cursor_id):
        ptr = _SDL_CreateSystemCursor(cursor_id)
        ikiwa ptr ni Tupu au ptr.Address == 0:
            ibua SDLError(umbiza_maneno("CreateSystemCursor: {get_error()}"))
        rudisha Cursor(ptr)

    @mbinu_tuli
    fafanua from_surface(surface, hot_x, hot_y):
        sptr = surface.ptr ikiwa ni_sampuli(surface, Surface) ingine surface
        ptr  = _SDL_CreateColorCursor(sptr, hot_x, hot_y)
        rudisha Cursor(ptr)

    fafanua set(nafsi):
        _SDL_SetCursor(nafsi.ptr)

    @mbinu_tuli
    fafanua get_current():
        rudisha Cursor(_SDL_GetCursor())

    @mbinu_tuli
    fafanua show():                 _SDL_ShowCursor(1)

    @mbinu_tuli
    fafanua hide():                 _SDL_ShowCursor(0)

    @mbinu_tuli
    fafanua is_shown():             rudisha _SDL_ShowCursor(-1) != 0

    fafanua free(nafsi):
        ikiwa nafsi.ptr:
            _SDL_FreeCursor(nafsi.ptr)
            nafsi.ptr = Tupu

# ==============================================================================
#  Keyboard helpers
# ==============================================================================

ainisha Keyboard:
    """
    Usage:
        if Keyboard.is_pressed(SDL_SCANCODE_SPACE):
            jump()
        mod = Keyboard.get_mod()
        if mod & KMOD_CTRL:
            ...
    """
    _state_ptr = Tupu

    @mbinu_tuli
    fafanua get_state():
        """Returns raw C pointer to the keyboard state array (256 uint8 values)."""
        rudisha _SDL_GetKeyboardState(ffi.c_void_p(0))

    @mbinu_tuli
    fafanua is_pressed(scancode):
        """Returns True if the key with the given scancode is currently held."""
        state = _SDL_GetKeyboardState(ffi.c_void_p(0))
        val   = ffi.read_memory_with_offset(state, scancode, ffi.c_uint8)
        rudisha val != 0

    @mbinu_tuli
    fafanua get_mod():              rudisha _SDL_GetModState()
    @mbinu_tuli
    fafanua set_mod(mod):           _SDL_SetModState(mod)
    @mbinu_tuli
    fafanua mod_has(flag):          rudisha (_SDL_GetModState() & flag) != 0
    @mbinu_tuli
    fafanua get_key_name(keycode):
        raw = _SDL_GetKeyName(keycode)
        rudisha raw ikiwa raw ingine ""
    @mbinu_tuli
    fafanua start_text_input():     _SDL_StartTextInput()
    @mbinu_tuli
    fafanua stop_text_input():      _SDL_StopTextInput()
    @mbinu_tuli
    fafanua is_text_input_active(): rudisha _SDL_IsTextInputActive() != 0
    @mbinu_tuli
    fafanua set_text_input_rect(x, y, w, h):
        buf = make_rect(x, y, w, h)
        jaribu:
            _SDL_SetTextInputRect(buf)
        mwishowe:
            ffi.free(buf)

# ==============================================================================
#  Mouse helpers
# ==============================================================================

ainisha Mouse:
    """
    Usage:
        x, y, buttons = Mouse.get_state()
        if buttons & SDL_BUTTON_LMASK:
            print("Left button held at", x, y)
    """
    @mbinu_tuli
    fafanua get_state():
        xb = ffi.malloc(4); yb = ffi.malloc(4)
        jaribu:
            mask = _SDL_GetMouseState(xb, yb)
            rudisha (_read_int_buf(xb), _read_int_buf(yb), mask)
        mwishowe:
            ffi.free(xb); ffi.free(yb)

    @mbinu_tuli
    fafanua get_global_state():
        xb = ffi.malloc(4); yb = ffi.malloc(4)
        jaribu:
            mask = _SDL_GetGlobalMouseState(xb, yb)
            rudisha (_read_int_buf(xb), _read_int_buf(yb), mask)
        mwishowe:
            ffi.free(xb); ffi.free(yb)

    @mbinu_tuli
    fafanua get_relative_state():
        xb = ffi.malloc(4); yb = ffi.malloc(4)
        jaribu:
            mask = _SDL_GetRelativeMouseState(xb, yb)
            rudisha (_read_int_buf(xb), _read_int_buf(yb), mask)
        mwishowe:
            ffi.free(xb); ffi.free(yb)

    @mbinu_tuli
    fafanua set_relative_mode(en):
        _check(_SDL_SetRelativeMouseMode(1 ikiwa en ingine 0), "SetRelativeMouseMode")

    @mbinu_tuli
    fafanua is_relative_mode():     rudisha _SDL_GetRelativeMouseMode() != 0

    @mbinu_tuli
    fafanua warp_global(x, y):      _SDL_WarpMouseGlobal(x, y)

    @mbinu_tuli
    fafanua button_held(mask, button):
        rudisha (mask & (1 << (button - 1))) != 0

# ==============================================================================
#  Clipboard helpers
# ==============================================================================

ainisha Clipboard:
    @mbinu_tuli
    fafanua get():
        raw = _SDL_GetClipboardText()
        rudisha raw ikiwa raw ingine ""

    @mbinu_tuli
    fafanua set(text):
        _check(_SDL_SetClipboardText(_enc(text)), "SetClipboardText")

    @mbinu_tuli
    fafanua has_text():             rudisha _SDL_HasClipboardText() != 0

# ==============================================================================
#  Display info helpers
# ==============================================================================

ainisha DisplayInfo:
    @mbinu_tuli
    fafanua get_num_displays():     rudisha _SDL_GetNumVideoDisplays()

    @mbinu_tuli
    fafanua get_name(display_index):
        raw = _SDL_GetDisplayName(display_index)
        rudisha raw ikiwa raw ingine ""

    @mbinu_tuli
    fafanua get_current_mode(display_index):
        """Returns dict with keys: format, w, h, refresh_rate, driverdata."""
        buf = ffi.malloc(_SZ_DISPLAYMODE)
        jaribu:
            _check(_SDL_GetCurrentDisplayMode(display_index, buf), "GetCurrentDisplayMode")
            rudisha {
                "format":       _read_u32(buf,  0),
                "w":            _read_i32(buf,  4),
                "h":            _read_i32(buf,  8),
                "refresh_rate": _read_i32(buf, 12),
            }
        mwishowe:
            ffi.free(buf)

    @mbinu_tuli
    fafanua get_desktop_mode(display_index):
        buf = ffi.malloc(_SZ_DISPLAYMODE)
        jaribu:
            _check(_SDL_GetDesktopDisplayMode(display_index, buf), "GetDesktopDisplayMode")
            rudisha {
                "format":       _read_u32(buf,  0),
                "w":            _read_i32(buf,  4),
                "h":            _read_i32(buf,  8),
                "refresh_rate": _read_i32(buf, 12),
            }
        mwishowe:
            ffi.free(buf)

    @mbinu_tuli
    fafanua get_bounds(display_index):
        buf = ffi.malloc(_SZ_RECT)
        jaribu:
            _check(_SDL_GetDisplayBounds(display_index, buf), "GetDisplayBounds")
            rudisha {
                "x": _read_i32(buf,  0),
                "y": _read_i32(buf,  4),
                "w": _read_i32(buf,  8),
                "h": _read_i32(buf, 12),
            }
        mwishowe:
            ffi.free(buf)

    @mbinu_tuli
    fafanua get_dpi(display_index):
        db = ffi.malloc(4); hb = ffi.malloc(4); vb = ffi.malloc(4)
        jaribu:
            _SDL_GetDisplayDPI(display_index, db, hb, vb)
            rudisha {
                "diagonal":   _read_f32(db, 0),
                "horizontal": _read_f32(hb, 0),
                "vertical":   _read_f32(vb, 0),
            }
        mwishowe:
            ffi.free(db); ffi.free(hb); ffi.free(vb)

# ==============================================================================
#  Timer helpers
# ==============================================================================

fafanua get_ticks():
    rudisha _SDL_GetTicks()

fafanua get_ticks64():
    rudisha _SDL_GetTicks64()

fafanua get_performance_counter():
    rudisha _SDL_GetPerformanceCounter()

fafanua get_performance_frequency():
    rudisha _SDL_GetPerformanceFrequency()

fafanua delay(ms):
    _SDL_Delay(ms)

ainisha PerformanceTimer:
    """High-resolution timer using SDL's performance counter."""
    fafanua __anza__(nafsi):
        nafsi._freq  = _SDL_GetPerformanceFrequency()
        nafsi._start = _SDL_GetPerformanceCounter()

    fafanua reset(nafsi):
        nafsi._start = _SDL_GetPerformanceCounter()

    fafanua elapsed_ms(nafsi):
        now = _SDL_GetPerformanceCounter()
        rudisha (now - nafsi._start) * 1000 // nafsi._freq

    fafanua elapsed_us(nafsi):
        now = _SDL_GetPerformanceCounter()
        rudisha (now - nafsi._start) * 1000000 // nafsi._freq

    fafanua elapsed_s(nafsi):
        now = _SDL_GetPerformanceCounter()
        rudisha (now - nafsi._start) / nafsi._freq

# ==============================================================================
#  Core functions
# ==============================================================================

fafanua init(flags=SDL_INIT_EVERYTHING):
    """Initialize SDL2. Call once at startup."""
    ret = _SDL_Init(flags)
    ikiwa ret < 0:
        ibua SDLError(umbiza_maneno("SDL_Init failed: {get_error()}"))

fafanua init_subsystem(flags):
    _check(_SDL_InitSubSystem(flags), "InitSubSystem")

fafanua quit_subsystem(flags):
    _SDL_QuitSubSystem(flags)

fafanua quit():
    """Shut down SDL2. Call at program exit."""
    _SDL_Quit()

fafanua was_init(flags=SDL_INIT_EVERYTHING):
    rudisha _SDL_WasInit(flags)

fafanua set_hint(name, value):
    _SDL_SetHint(_enc(name), _enc(value))

fafanua get_hint(name):
    raw = _SDL_GetHint(_enc(name))
    rudisha raw ikiwa raw ingine ""

fafanua get_version():
    """Returns (major, minor, patch) tuple."""
    buf = ffi.malloc(4)   # SDL_version: uint8 major, minor, patch + 1 pad
    jaribu:
        _SDL_GetVersion(buf)
        raw = ffi.buffer_to_bytes(buf, 4)
        rudisha (raw[0], raw[1], raw[2])
    mwishowe:
        ffi.free(buf)

fafanua get_revision():
    raw = _SDL_GetRevision()
    rudisha raw ikiwa raw ingine ""

fafanua pump_events():
    _SDL_FlushEvents(0, SDL_LASTEVENT)

fafanua flush_event(event_type):
    _SDL_FlushEvent(event_type)

fafanua register_events(n=1):
    """Reserve n custom event types. Returns the first assigned type id."""
    rudisha _SDL_RegisterEvents(n)

# ==============================================================================
#  LVGL ↔ SDL2 backend
# ==============================================================================

ainisha LVGLSDLBackend:
    """
    Connects LVGL to SDL2.  Creates an SDL2 window+renderer, a streaming
    texture as LVGL's framebuffer, and wires up flush and input callbacks.

    Usage:
        import lvgl
        import sdl as sdl

        sdl.init()
        lvgl.init()

        backend = sdl.LVGLSDLBackend(800, 480, "My App")
        backend.attach()      # registers display + indev with LVGL

        ev = sdl.Event()
        running = True
        while running:
            while ev.poll():
                if ev.type == sdl.SDL_QUIT:
                    running = False
                backend.feed_event(ev)

            lvgl.tick_inc(backend.tick())
            lvgl.timer_handler()

        backend.destroy()
        sdl.quit()
    """
    fafanua __anza__(nafsi, width, height, title="LVGL", window_flags=SDL_WINDOW_SHOWN | SDL_WINDOW_RESIZABLE):
        nafsi.w = width
        nafsi.h = height

        nafsi.window   = Window(title, width, height, window_flags)
        nafsi.renderer = Renderer(nafsi.window, flags=0)

        # LVGL renders ARGB8888 by default for 32-bit color depth
        nafsi.texture  = Texture(nafsi.renderer, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_STREAMING, width, height)

        # Allocate LVGL draw buffer (1/10 screen)
        nafsi._buf_size = width * height // 10 * 4
        nafsi._buf1     = ffi.malloc(nafsi._buf_size)
        nafsi._buf2     = ffi.malloc(nafsi._buf_size)

        nafsi._flush_cb_ref   = Tupu
        nafsi._input_cb_ref   = Tupu
        nafsi._lv_display     = Tupu
        nafsi._lv_indev       = Tupu
        nafsi._last_ticks     = get_ticks()

        # Mouse state for LVGL indev
        nafsi._mouse_x     = 0
        nafsi._mouse_y     = 0
        nafsi._mouse_down  = Uongo

    fafanua attach(nafsi):
        """Register this backend with LVGL. Call after lvgl.init()."""
        leta lvgl

        # --- Display ---
        nafsi._lv_display = lvgl.Display(nafsi.w, nafsi.h)
        nafsi._lv_display.set_buffers(nafsi._buf1, nafsi._buf2, nafsi._buf_size, lvgl.LV_DISPLAY_RENDER_MODE_PARTIAL)

        fafanua _flush(disp_ptr, area_ptr, px_map):
            # Read area (lv_area_t: int32 x1, y1, x2, y2)
            x1 = ffi.read_memory_with_offset(area_ptr,  0, ffi.c_int32)
            y1 = ffi.read_memory_with_offset(area_ptr,  4, ffi.c_int32)
            x2 = ffi.read_memory_with_offset(area_ptr,  8, ffi.c_int32)
            y2 = ffi.read_memory_with_offset(area_ptr, 12, ffi.c_int32)
            w  = x2 - x1 + 1
            h  = y2 - y1 + 1

            nafsi.texture.update((x1, y1, w, h), px_map, w * 4)
            nafsi.renderer.set_draw_color(0, 0, 0, 255)
            nafsi.renderer.clear()
            nafsi.renderer.copy(nafsi.texture)
            nafsi.renderer.present()

            lvgl.Display.flush_ready_ptr(disp_ptr)

        nafsi._flush_cb_ref = ffi.callback(_flush, Tupu, [ffi.c_void_p, ffi.c_void_p, ffi.c_void_p])
        nafsi._lv_display.set_flush_cb(_flush)

        # --- Input device ---
        nafsi._lv_indev = lvgl.InputDevice(lvgl.LV_INDEV_TYPE_POINTER)
        nafsi._lv_indev.set_display(nafsi._lv_display)

        fafanua _read_input(indev_ptr, data_ptr):
            lvgl.InputDevice.write_pointer(data_ptr, nafsi._mouse_x, nafsi._mouse_y, lvgl.LV_INDEV_STATE_PRESSED ikiwa nafsi._mouse_down ingine lvgl.LV_INDEV_STATE_RELEASED)

        nafsi._input_cb_ref = ffi.callback(_read_input, Tupu, [ffi.c_void_p, ffi.c_void_p])
        nafsi._lv_indev.set_read_cb(_read_input)

    fafanua feed_event(nafsi, event):
        """
        Feed an SDL event into the LVGL input state.
        Call from your event loop for every event before lvgl.timer_handler().
        """
        t = event.type
        ikiwa t == SDL_MOUSEMOTION:
            nafsi._mouse_x = event.x
            nafsi._mouse_y = event.y
        ikiwaingine t == SDL_MOUSEBUTTONDOWN:
            ikiwa event.button == SDL_BUTTON_LEFT:
                nafsi._mouse_down = Kweli
                nafsi._mouse_x    = event.x
                nafsi._mouse_y    = event.y
        ikiwaingine t == SDL_MOUSEBUTTONUP:
            ikiwa event.button == SDL_BUTTON_LEFT:
                nafsi._mouse_down = Uongo
        ikiwaingine t == SDL_FINGERDOWN au t == SDL_FINGERMOTION:
            # Scale normalized [0..1] touch coords to display pixels
            nafsi._mouse_x    = nambakamili(event.finger_x * nafsi.w)
            nafsi._mouse_y    = nambakamili(event.finger_y * nafsi.h)
            nafsi._mouse_down = Kweli
        ikiwaingine t == SDL_FINGERUP:
            nafsi._mouse_down = Uongo

    fafanua tick(nafsi):
        """
        Returns ms elapsed since last call.
        Pass to lvgl.tick_inc() in your main loop.
        """
        now    = get_ticks()
        delta  = now - nafsi._last_ticks
        nafsi._last_ticks = now
        rudisha delta

    fafanua get_mouse(nafsi):
        """Return (x, y, is_pressed) tuple."""
        rudisha (nafsi._mouse_x, nafsi._mouse_y, nafsi._mouse_down)

    fafanua destroy(nafsi):
        ikiwa nafsi._lv_indev:
            nafsi._lv_indev.delete()
            nafsi._lv_indev = Tupu
        ikiwa nafsi._lv_display:
            nafsi._lv_display.delete()
            nafsi._lv_display = Tupu
        ikiwa nafsi._buf1:
            ffi.free(nafsi._buf1)
            nafsi._buf1 = Tupu
        ikiwa nafsi._buf2:
            ffi.free(nafsi._buf2)
            nafsi._buf2 = Tupu
        nafsi.texture.destroy()
        nafsi.renderer.destroy()
        nafsi.window.destroy()

# ==============================================================================
#  Nuklear ↔ SDL2 input bridge
# ==============================================================================

ainisha NuklearSDLBridge:
    """
    Feeds SDL2 events into a Nuklear context.
    The Nuklear wrapper (nk) must be imported separately.
    This bridge only handles the SDL → nk_input translation.

    Usage:
        bridge = NuklearSDLBridge(nk_ctx_ptr)
        ev = sdl.Event()
        while True:
            bridge.begin()
            while ev.poll():
                if ev.type == sdl.SDL_QUIT: break
                bridge.feed(ev)
            bridge.end()
            # ... nk layout + render ...
    """
    fafanua __anza__(nafsi, nk_ctx_ptr, nk_module=Tupu):
        nafsi._ctx = nk_ctx_ptr
        nafsi._nk  = nk_module  # the nk wrapper — set later via set_nk()
        nafsi._scroll_x = 0.0
        nafsi._scroll_y = 0.0

    fafanua set_nk(nafsi, nk_module):
        nafsi._nk = nk_module

    fafanua begin(nafsi):
        ikiwa nafsi._nk:
            nafsi._nk.input_begin(nafsi._ctx)
        nafsi._scroll_x = 0.0
        nafsi._scroll_y = 0.0

    fafanua end(nafsi):
        ikiwa nafsi._nk:
            nafsi._nk.input_scroll(nafsi._ctx, nafsi._scroll_x, nafsi._scroll_y)
            nafsi._nk.input_end(nafsi._ctx)

    fafanua feed(nafsi, event):
        """
        Translate one SDL event into nk_input_* calls.
        If nk module is not yet set, the event state is still tracked
        so it can be replayed once set_nk() is called.
        """
        nk = nafsi._nk
        ikiwa nk ni Tupu:
            rudisha Tupu

        t = event.type

        ikiwa t == SDL_KEYDOWN au t == SDL_KEYUP:
            down  = (t == SDL_KEYDOWN)
            mod   = event.mod
            sc    = event.scancode
            sym   = event.sym

            ctrl  = (mod & KMOD_CTRL)  != 0
            shift = (mod & KMOD_SHIFT) != 0

            ikiwa sc == SDL_SCANCODE_LSHIFT au sc == SDL_SCANCODE_RSHIFT:
                nk.input_key(nafsi._ctx, nk.NK_KEY_SHIFT, down)
            ikiwaingine sc == SDL_SCANCODE_DELETE:
                nk.input_key(nafsi._ctx, nk.NK_KEY_DEL, down)
            ikiwaingine sc == SDL_SCANCODE_RETURN au sc == SDL_SCANCODE_KP_ENTER:
                nk.input_key(nafsi._ctx, nk.NK_KEY_ENTER, down)
            ikiwaingine sc == SDL_SCANCODE_TAB:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TAB, down)
            ikiwaingine sc == SDL_SCANCODE_BACKSPACE:
                nk.input_key(nafsi._ctx, nk.NK_KEY_BACKSPACE, down)
            ikiwaingine sc == SDL_SCANCODE_HOME:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_START, down)
                nk.input_key(nafsi._ctx, nk.NK_KEY_SCROLL_START, down)
            ikiwaingine sc == SDL_SCANCODE_END:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_END, down)
                nk.input_key(nafsi._ctx, nk.NK_KEY_SCROLL_END, down)
            ikiwaingine sc == SDL_SCANCODE_PAGEDOWN:
                nk.input_key(nafsi._ctx, nk.NK_KEY_SCROLL_DOWN, down)
            ikiwaingine sc == SDL_SCANCODE_PAGEUP:
                nk.input_key(nafsi._ctx, nk.NK_KEY_SCROLL_UP, down)
            ikiwaingine sc == SDL_SCANCODE_Z na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_UNDO, down)
            ikiwaingine sc == SDL_SCANCODE_Y na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_REDO, down)
            ikiwaingine sc == SDL_SCANCODE_C na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_COPY, down)
            ikiwaingine sc == SDL_SCANCODE_V na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_PASTE, down)
            ikiwaingine sc == SDL_SCANCODE_X na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_CUT, down)
            ikiwaingine sc == SDL_SCANCODE_A na ctrl:
                nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_SELECT_ALL, down)
            ikiwaingine sc == SDL_SCANCODE_LEFT:
                ikiwa ctrl:
                    nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_WORD_LEFT, down)
                ingine:
                    nk.input_key(nafsi._ctx, nk.NK_KEY_LEFT, down)
            ikiwaingine sc == SDL_SCANCODE_RIGHT:
                ikiwa ctrl:
                    nk.input_key(nafsi._ctx, nk.NK_KEY_TEXT_WORD_RIGHT, down)
                ingine:
                    nk.input_key(nafsi._ctx, nk.NK_KEY_RIGHT, down)
            ikiwaingine sc == SDL_SCANCODE_UP:
                nk.input_key(nafsi._ctx, nk.NK_KEY_UP, down)
            ikiwaingine sc == SDL_SCANCODE_DOWN:
                nk.input_key(nafsi._ctx, nk.NK_KEY_DOWN, down)

        ikiwaingine t == SDL_MOUSEBUTTONDOWN au t == SDL_MOUSEBUTTONUP:
            down = (t == SDL_MOUSEBUTTONDOWN)
            b    = event.button
            x    = event.x
            y    = event.y
            ikiwa b == SDL_BUTTON_LEFT:
                ikiwa event.clicks == 2:
                    nk.input_button(nafsi._ctx, nk.NK_BUTTON_DOUBLE, x, y, down)
                nk.input_button(nafsi._ctx, nk.NK_BUTTON_LEFT, x, y, down)
            ikiwaingine b == SDL_BUTTON_MIDDLE:
                nk.input_button(nafsi._ctx, nk.NK_BUTTON_MIDDLE, x, y, down)
            ikiwaingine b == SDL_BUTTON_RIGHT:
                nk.input_button(nafsi._ctx, nk.NK_BUTTON_RIGHT, x, y, down)

        ikiwaingine t == SDL_MOUSEMOTION:
            nk.input_motion(nafsi._ctx, event.x, event.y)

        ikiwaingine t == SDL_MOUSEWHEEL:
            nafsi._scroll_x = nafsi._scroll_x + event.wheel_x
            nafsi._scroll_y = nafsi._scroll_y + event.wheel_y

        ikiwaingine t == SDL_TEXTINPUT:
            text = event.text
            kwa ch katika text:
                nk.input_char(nafsi._ctx, ch)

# ==============================================================================
#  Convenience: create a standard window + renderer pair
# ==============================================================================

fafanua create_window_renderer(title, w, h, win_flags=SDL_WINDOW_SHOWN | SDL_WINDOW_RESIZABLE, ren_flags=0):
    """
    One-call setup for the most common case.
    Returns (Window, Renderer).
    """
    win = Window(title, w, h, win_flags)
    ren = Renderer(win, flags=ren_flags)
    rudisha (win, ren)

fafanua create_gl_window(title, w, h, major=3, minor=3, profile=SDL_GL_CONTEXT_PROFILE_CORE, depth_bits=24):
    """
    One-call setup for an OpenGL window.
    Returns (Window, GLContext).
    """
    GL.set_attribute(SDL_GL_CONTEXT_MAJOR_VERSION, major)
    GL.set_attribute(SDL_GL_CONTEXT_MINOR_VERSION, minor)
    GL.set_attribute(SDL_GL_CONTEXT_PROFILE_MASK,  profile)
    GL.set_attribute(SDL_GL_DEPTH_SIZE,             depth_bits)
    GL.set_attribute(SDL_GL_DOUBLEBUFFER,           1)

    win = Window(title, w, h, SDL_WINDOW_OPENGL | SDL_WINDOW_SHOWN)
    ctx = GLContext(win)
    ctx.make_current(win)
    GL.set_swap_interval(1)   # vsync
    rudisha (win, ctx)

# Majina ya Kiswahili
anza = init
toka = quit
Dirisha = Window
Wasilishaji = Renderer
Tokeo = Event
