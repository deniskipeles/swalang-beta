"""
33 - Nuklear Immediate-Mode UI
=============================

Goal
----
Build a minimal immediate-mode interface with Nuklear on top of SDL2:

* initialize SDL2 and a Nuklear context
* feed SDL events into Nuklear's input helper
* declare a window and widgets every frame
* react to a button click
* clear the context and present the frame

Nuklear is an immediate-mode library: the UI is rebuilt from scratch on every
iteration, and widget calls return their current state.

Requirement
-----------
SDL2 and Nuklear shared libraries must be available, and the environment must be
able to open a window.

Run it with::

    ./bin/swalang examples/en/33_nuklear_ui.py

Close the window to exit.
"""

import sdl2
import nuklear

print("--- initializing SDL2 and Nuklear ---")

# NuklearApp owns the SDL window, renderer, baked font atlas, and renderer.
app = nuklear.NuklearApp("Nuklear UI via Swalang", 800, 600)
event = sdl2.Event()

print("--- entering the UI loop ---")

clicks = 0
running = True

while running:
    # ------------------------------------------------------------------
    # 1. Gather input
    # ------------------------------------------------------------------
    app.frame_begin()

    while event.poll():
        if event.type == sdl2.SDL_QUIT:
            running = False

        # Feed every SDL event to the Nuklear input adapter.
        app.feed(event)

    app.frame_input_end()

    # ------------------------------------------------------------------
    # 2. Declare the UI for this frame
    # ------------------------------------------------------------------
    window_flags = (
        nuklear.NK_WINDOW_BORDER
        | nuklear.NK_WINDOW_MOVABLE
        | nuklear.NK_WINDOW_TITLE
    )

    if app.ctx.begin("Demo Window", 50, 50, 250, 200, window_flags):
        app.ctx.layout_row_dynamic(30, 1)
        app.ctx.label(f"Clicks: {clicks}", nuklear.NK_TEXT_CENTERED)

        app.ctx.layout_row_dynamic(30, 1)
        if app.ctx.button_label("Click Me!"):
            clicks = clicks + 1
            print(f"button clicked {clicks} time(s)")

    app.ctx.end()

    # ------------------------------------------------------------------
    # 3. Render the frame
    # ------------------------------------------------------------------
    app.frame_end()
    sdl2.delay(16)

print("--- cleaning up ---")
event.free()
app.destroy()
print("Nuklear example complete.")
