"""
31 - SDL2 Window and Animation
==============================

Goal
----
Open a native window and draw an animated rectangle with SDL2:

* initialize SDL video and event subsystems
* create a window, renderer, and event object
* poll events for quit and Escape
* draw and present frames
* clean up native resources

Requirement
-----------
The SDL2 shared library must be available, and the environment must be able to
open a window.

Run it with::

    ./bin/swalang examples/en/31_sdl2_window.py

Close the window or press Escape to exit.
"""

import sdl2

print("--- initializing SDL2 ---")

# Initializing only video and events avoids failures on machines without audio.
sdl2.init(sdl2.SDL_INIT_VIDEO | sdl2.SDL_INIT_EVENTS)

window = sdl2.Window("Swalang SDL2 Animation", 800, 600)
renderer = sdl2.Renderer(window)
event = sdl2.Event()

print("animation loop started; close the window or press Escape")

running = True
box_x = 100
box_y = 100
box_dx = 5
box_dy = 4

while running:
    # ------------------------------------------------------------------
    # 1. Handle input
    # ------------------------------------------------------------------
    while event.poll():
        if event.type == sdl2.SDL_QUIT:
            running = False
        elif event.type == sdl2.SDL_KEYDOWN:
            if event.scancode == sdl2.SDL_SCANCODE_ESCAPE:
                running = False

    # ------------------------------------------------------------------
    # 2. Update the animation state
    # ------------------------------------------------------------------
    box_x = box_x + box_dx
    box_y = box_y + box_dy

    # Bounce the 50x50 box off the 800x600 window edges.
    if box_x <= 0 or box_x >= (800 - 50):
        box_dx = -box_dx
    if box_y <= 0 or box_y >= (600 - 50):
        box_dy = -box_dy

    # ------------------------------------------------------------------
    # 3. Draw one frame
    # ------------------------------------------------------------------
    renderer.set_draw_color(45, 20, 85, 255)
    renderer.clear()

    renderer.set_draw_color(0, 255, 255, 255)
    renderer.fill_rect(box_x, box_y, 50, 50)

    renderer.present()

    # Cap the loop at roughly 60 frames per second.
    sdl2.delay(16)

print("--- cleaning up ---")
event.free()
renderer.destroy()
window.destroy()
sdl2.quit()
print("SDL2 example complete.")
