# Swalang UI

`ui` is a declarative UI toolkit for Swalang built on the shipped `lvgl` and
`sdl2` wrappers.  It gives you a small, friendly vocabulary for building desktop
interfaces without touching C pointers, buffers, or flush callbacks.

## Install

```bash
bash 3rd-party/ui/install.sh
```

The installer copies the module into `modules/ui`.  Use `--link` to create a
symlink while developing.  The native `lvgl` and `sdl2` libraries must be built
(see `scripts/build-ui-libs.sh`) before an app can start.

## Quick start

```python
import ui

app = ui.App(title="Hello", width=640, height=400)
app.add(
    ui.Card(
        children=[
            ui.Label("Hello, Swalang!", styles=ui.Styles().text_color("#ffffff")),
            ui.Button("Close", on_click=lambda button: app.quit()),
        ],
    )
)
app.run()
```

## App

`ui.App(title="Swalang UI", width=800, height=600, theme=None, children=None,
root=None, resizable=True, fps=60, on_quit=None)`

- `start()` initializes SDL2/LVGL and mounts the widget tree.
- `run(max_frames=0)` runs the event loop until the window closes or Escape is
  pressed.  `max_frames` is useful for demos and tests.
- `run_once()` renders one frame and shuts down.
- `step()` polls events and processes one LVGL frame.
- `quit()` asks the loop to stop.
- `stop()` / `close()` release every native resource.
- `add(child)` / `mount(child)` append a widget to the root container.

## Layout

| Widget | Description |
| --- | --- |
| `Container(children=[], direction="column", gap=None, padding=None, justify="start", cross="start", wrap=False, scroll=False)` | Flex container. |
| `Row(...)` | Horizontal container. |
| `Column(...)` | Vertical container. |
| `Grid(columns=2, children=[])` | Wrapping row with equal-width cells. |
| `Card(children=[])` | Surface with padding, radius, border, and shadow. |
| `Divider()` | One-pixel horizontal rule. |
| `Spacer()` | Flexible gap that grows to fill available space. |

## Content

| Widget | Description |
| --- | --- |
| `Label(text="", bind=None)` | Text label; `bind` accepts a `State`. |
| `Button(text="", on_click=None)` | Button with a centered label. |
| `TextInput(text="", placeholder="", password=False, on_change=None)` | Single-line text field. |
| `Slider(value=0, min_value=0, max_value=100, on_change=None)` | Horizontal slider. |
| `Switch(checked=False, on_change=None)` | On/off switch. |
| `Checkbox(text="", checked=False, on_change=None)` | Checkbox with label. |
| `ProgressBar(value=0, min_value=0, max_value=100)` | Progress bar. |
| `Spinner(size=48)` | Animated spinner. |
| `Image(src=None)` | Image from a path or LVGL image descriptor. |
| `List(children=[])` | Vertical list with `add_text()` and `add_button()`. |

Every widget accepts `styles`, `width`, `height`, `align`, `x`, `y`, `visible`,
and `on_click`.

## Styles

`Styles` is lazy: create and share style objects before `lvgl.init()`.

```python
card_style = (
    ui.Styles()
    .background("#1a1d27")
    .text_color("#f5f7ff")
    .padding(16)
    .gap(8)
    .radius(12)
    .border(1, "#2a2f3a")
)
```

Common methods: `background`, `background_opacity`, `background_gradient`,
`text_color`, `text_align`, `padding`, `padding_x`, `padding_y`, `margin`,
`margin_x`, `margin_y`, `gap`, `gap_x`, `gap_y`, `size`, `width`, `height`,
`min_width`, `max_width`, `min_height`, `max_height`, `radius`, `opacity`,
`border`, `outline`, `shadow`, `line`, `arc`, `merge`, `clone`, and `apply`.

`width` and `height` accept integers, `"auto"`, or percentages such as `"100%"`.

## Themes

`ui.Theme.dark()`, `ui.Theme.light()`, and `ui.Theme.ocean()` return palettes.
`Theme` also provides `root_styles()`, `surface_styles()`, `text_styles()`,
`muted_styles()`, `primary_button_styles()`, and `input_styles()`.

```python
app = ui.App(theme=ui.Theme.light())
```

`ui.DEFAULT_THEME` is the dark theme used by default widget styles.

## Reactive state

```python
count = ui.State(0)

app.add(
    ui.Column(
        children=[
            ui.Label(bind=count),
            ui.Button("Increment", on_click=lambda button: count.update(lambda value: value + 1)),
        ],
    )
)
```

`State` supports `get()`, `set(value)`, `update(function)`, and
`subscribe(listener)`.

## Headless testing

Use SDL's dummy video driver to exercise an app in CI:

```bash
SDL_VIDEODRIVER=dummy SWALANG_STDLIB_PATH="$PWD/stdlib" \
    ./bin/swalang 3rd-party/ui/examples/counter.py
```

`App.run_once()` is convenient for a single frame; `App.run(max_frames=2)` is
useful for checking that event handling and rendering both complete.
