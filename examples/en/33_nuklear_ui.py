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
sdl2.init(sdl2.SDL_INIT_VIDEO | sdl2.SDL_INIT_EVENTS)

window = sdl2.Window("Nuklear UI via Swalang", 800, 600)
renderer = sdl2.Renderer(window)
event = sdl2.Event()

context = nuklear.Context()
context.init()

# The helper translates SDL events into Nuklear input events.
nuklear_input = nuklear.NuklearSDLInput(context)

print("--- entering the UI loop ---")

clicks = 0
running = True

while running:
    # ------------------------------------------------------------------
    # 1. Gather input
    # ------------------------------------------------------------------
    nuklear_input.begin()

    while event.poll():
        if event.type == sdl2.SDL_QUIT:
            running = False

        # Feed every SDL event to the Nuklear input adapter.
        nuklear_input.feed(event)

    nuklear_input.end()

    # ------------------------------------------------------------------
    # 2. Declare the UI for this frame
    # ------------------------------------------------------------------
    window_flags = (
        nuklear.NK_WINDOW_BORDER
        | nuklear.NK_WINDOW_MOVABLE
        | nuklear.NK_WINDOW_TITLE
    )

    if context.begin("Demo Window", 50, 50, 250, 200, window_flags):
        context.layout_row_dynamic(30, 1)
        context.label(f"Clicks: {clicks}", nuklear.NK_TEXT_CENTERED)

        context.layout_row_dynamic(30, 1)
        if context.button_label("Click Me!"):
            clicks = clicks + 1
            print(f"button clicked {clicks} time(s)")

    context.end()

    # ------------------------------------------------------------------
    # 3. Render the frame
    # ------------------------------------------------------------------
    renderer.set_draw_color(30, 30, 30, 255)
    renderer.clear()

    # A full Nuklear renderer backend would draw the command list here.
    # This example focuses on input handling and widget state.
    context.clear()

    renderer.present()
    sdl2.delay(16)

print("--- cleaning up ---")
context.free()
event.free()
renderer.destroy()
window.destroy()
sdl2.quit()
print("Nuklear example complete.")
