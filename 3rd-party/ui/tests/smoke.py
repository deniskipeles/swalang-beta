"""Headless smoke test for the Swalang UI toolkit."""

import ui
import lvgl

assert ui.color("#ff0000") == lvgl.color_hex(0xFF0000)
assert ui.color("blue") == lvgl.color_hex(0x2962FF)
assert ui.dimension("100%") == lvgl.lv_pct(100)
assert ui.dimension("auto") == lvgl.LV_SIZE_CONTENT
assert ui.alignment("center") == lvgl.LV_ALIGN_CENTER

styles = ui.Styles().background("#1a1d27").padding(12).gap(8).radius(10)
assert len(styles._ops) == 6

state = ui.State(0)

app = ui.App(title="Smoke", width=320, height=240)
button = ui.Button("Increment", on_click=lambda b: state.set(state.get() + 1))
label = ui.Label(bind=state)
text_input = ui.TextInput(placeholder="Name")
slider = ui.Slider(value=25)
switch = ui.Switch(checked=True)
checkbox = ui.Checkbox("Remember", checked=True)
progress = ui.ProgressBar(value=10)
grid = ui.Grid(columns=2, children=[ui.Label("a"), ui.Label("b")])
items = ui.List()
items.add_text("one")
items.add_button("two")
app.add(
    ui.Card(
        children=[
            label,
            button,
            text_input,
            slider,
            switch,
            checkbox,
            progress,
            grid,
            items,
            ui.Divider(),
            ui.Spinner(size=24),
        ]
    )
)

app.start()
assert button.obj is not None
assert label.get_text() == "0"
button.obj.send_event(lvgl.LV_EVENT_CLICKED)
assert state.get() == 1
assert label.get_text() == "1"

text_input.set_value("Swalang")
assert text_input.get_value() == "Swalang"
assert slider.get_value() == 25
assert switch.is_on() is True
assert checkbox.is_checked() is True

switch.set_on(False)
checkbox.set_checked(False)
progress.set_value(75)
assert switch.is_on() is False
assert checkbox.is_checked() is False
assert progress.value == 75

app.step()
app.stop()
assert app.started is False

print("UI_SMOKE_OK")
