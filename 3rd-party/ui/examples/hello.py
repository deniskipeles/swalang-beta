"""A minimal Swalang UI application."""

import ui

app = ui.App(title="Hello Swalang", width=640, height=400)

app.add(
    ui.Card(
        children=[
            ui.Label(
                "Hello, Swalang!",
                styles=ui.Styles().text_color("#ffffff"),
            ),
            ui.Label(
                "This window is built with the lvgl and sdl2 wrappers.",
                styles=ui.Styles().text_color("#9aa3b2"),
            ),
            ui.Button("Close", on_click=lambda button: app.quit()),
        ],
    )
)

app.run()
