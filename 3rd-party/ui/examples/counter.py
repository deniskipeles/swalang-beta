"""A reactive counter with buttons and a bound label."""

import ui

count = ui.State(0)

app = ui.App(title="Counter", width=480, height=360)

app.add(
    ui.Card(
        children=[
            ui.Label("Counter", styles=ui.Styles().text_color("#ffffff")),
            ui.Label(bind=count, styles=ui.Styles().text_color("#4f8cff")),
            ui.Row(
                gap=8,
                children=[
                    ui.Button(
                        "Decrement",
                        on_click=lambda button: count.update(lambda value: value - 1),
                    ),
                    ui.Button(
                        "Increment",
                        on_click=lambda button: count.update(lambda value: value + 1),
                    ),
                ],
            ),
            ui.Button("Quit", on_click=lambda button: app.quit()),
        ],
    )
)

app.run()
