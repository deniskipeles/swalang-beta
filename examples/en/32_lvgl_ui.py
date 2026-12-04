"""
32 - LVGL User Interface
=======================

Goal
----
Build a small LVGL interface on top of an SDL2 window:

* initialize SDL2 and LVGL
* create an SDL texture that receives LVGL's rendered pixels
* register a display buffer and a flush callback
* register a pointer input device
* create a button and a label
* handle click events
* run the SDL event loop and feed ticks to LVGL

This example is intentionally close to a real integration: the flush callback
copies pixels out of LVGL's buffer and uploads them to an SDL texture.

Requirement
-----------
SDL2 and LVGL shared libraries must be available, and the environment must be
able to open a window.

Run it with::

    ./bin/swalang examples/en/32_lvgl_ui.py

Close the window to exit.
"""

import sdl2
import lvgl
import ffi

# Shared state between the SDL loop and LVGL callbacks.
mouse = {"x": 0, "y": 0, "pressed": False}
clicks = 0

print("--- initializing SDL2 and LVGL ---")
sdl2.init(sdl2.SDL_INIT_VIDEO | sdl2.SDL_INIT_EVENTS)
lvgl.init()

W = 800
H = 600

window = sdl2.Window("LVGL UI via Swalang", W, H)
renderer = sdl2.Renderer(window)

# LVGL renders RGB565 pixels, so the texture uses the same format.
texture = sdl2.Texture(
    renderer,
    sdl2.SDL_PIXELFORMAT_RGB565,
    sdl2.SDL_TEXTUREACCESS_STREAMING,
    W,
    H,
)

print("--- configuring the LVGL display ---")
display = lvgl.Display(W, H)
buffer_size = W * H * 2
draw_buffer = ffi.malloc(buffer_size)
display.set_buffers(
    draw_buffer,
    None,
    buffer_size,
    lvgl.LV_DISPLAY_RENDER_MODE_PARTIAL,
)

# A second buffer receives the pixels from the flush callback. Copying them out
# of LVGL's buffer lets us call ``flush_ready`` immediately and upload the
# texture later in the main loop.
pixel_buffer = ffi.malloc(buffer_size)
pending_flush = {"active": False, "x1": 0, "y1": 0, "w": 0, "h": 0}


def flush_callback(display_ptr, area_ptr, pixel_map_ptr):
    # ``area_ptr`` points to an lv_area_t with four int32 fields.
    x1 = ffi.read_memory_with_offset(area_ptr, 0, ffi.c_int32)
    y1 = ffi.read_memory_with_offset(area_ptr, 4, ffi.c_int32)
    x2 = ffi.read_memory_with_offset(area_ptr, 8, ffi.c_int32)
    y2 = ffi.read_memory_with_offset(area_ptr, 12, ffi.c_int32)

    width = (x2 - x1) + 1
    height = (y2 - y1) + 1

    # Each RGB565 pixel is two bytes.
    ffi.memcpy(pixel_buffer, pixel_map_ptr, width * height * 2)

    pending_flush["active"] = True
    pending_flush["x1"] = x1
    pending_flush["y1"] = y1
    pending_flush["w"] = width
    pending_flush["h"] = height

    # Tell LVGL that the buffer can be reused.
    display.flush_ready()


display.set_flush_cb(flush_callback)

print("--- configuring input ---")
input_device = lvgl.InputDevice(lvgl.LV_INDEV_TYPE_POINTER)
input_device.set_display(display)


def read_input(indev_ptr, data_ptr):
    state = (
        lvgl.LV_INDEV_STATE_PRESSED
        if mouse["pressed"]
        else lvgl.LV_INDEV_STATE_RELEASED
    )
    lvgl.InputDevice.write_pointer(data_ptr, mouse["x"], mouse["y"], state)


input_device.set_read_cb(read_input)

print("--- building the UI ---")
screen = lvgl.screen_active()
screen.set_size(W, H)

button = lvgl.Button(screen.ptr)
button.set_size(200, 60)
button.align(lvgl.LV_ALIGN_CENTER, 0, 0)

label = lvgl.Label(button.ptr)
label.set_text("Click Me! (Swalang)")
label.align(lvgl.LV_ALIGN_CENTER, 0, 0)

# Force LVGL to calculate the initial layout.
lvgl.tick_inc(100)
lvgl.timer_handler()

print(
    f"button area: x={button.get_x()}..{button.get_x() + button.get_width()} "
    f"y={button.get_y()}..{button.get_y() + button.get_height()}"
)


def button_clicked(event_ptr):
    global clicks
    clicks = clicks + 1
    print(f"button clicked {clicks} time(s)")
    label.set_text(f"Clicked {clicks} times")


def button_pressed(event_ptr):
    print("button pressed")


def button_released(event_ptr):
    print("button released")


button.on(lvgl.LV_EVENT_CLICKED, button_clicked)
button.on(lvgl.LV_EVENT_PRESSED, button_pressed)
button.on(lvgl.LV_EVENT_RELEASED, button_released)

print("--- entering the main loop ---")
event = sdl2.Event()
running = True
last_tick = sdl2.get_ticks()

while running:
    while event.poll():
        event_type = event.type

        if event_type == sdl2.SDL_QUIT:
            running = False
        elif event_type == sdl2.SDL_MOUSEMOTION:
            mouse["x"] = event.x
            mouse["y"] = event.y
        elif event_type == sdl2.SDL_MOUSEBUTTONDOWN:
            mouse["x"] = event.x
            mouse["y"] = event.y
            mouse["pressed"] = True
            # Process the press immediately so the button reacts promptly.
            lvgl.tick_inc(33)
            lvgl.timer_handler()
        elif event_type == sdl2.SDL_MOUSEBUTTONUP:
            mouse["x"] = event.x
            mouse["y"] = event.y
            mouse["pressed"] = False
            lvgl.tick_inc(33)
            lvgl.timer_handler()

    # Advance LVGL by the elapsed wall-clock time.
    now = sdl2.get_ticks()
    elapsed = now - last_tick
    last_tick = now
    if elapsed > 0:
        lvgl.tick_inc(elapsed)
    lvgl.timer_handler()

    # Upload any region that LVGL flushed during this iteration.
    if pending_flush["active"]:
        texture.update(
            (
                pending_flush["x1"],
                pending_flush["y1"],
                pending_flush["w"],
                pending_flush["h"],
            ),
            pixel_buffer,
            pending_flush["w"] * 2,
        )
        pending_flush["active"] = False

        renderer.clear()
        renderer.copy(texture)
        renderer.present()

    sdl2.delay(5)

print("--- cleaning up ---")
event.free()
ffi.free(draw_buffer)
ffi.free(pixel_buffer)
texture.destroy()
renderer.destroy()
window.destroy()
sdl2.quit()
print("LVGL example complete.")
