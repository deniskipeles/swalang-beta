"""A small dashboard showing layout, themes, inputs, and progress."""

import ui

volume = ui.State(40)
enabled = ui.State(True)

app = ui.App(title="Dashboard", width=760, height=520, theme=ui.Theme.dark())

app.add(
    ui.Row(
        gap=16,
        children=[
            ui.Card(
                children=[
                    ui.Label("Controls", styles=ui.Styles().text_color("#ffffff")),
                    ui.Label("Volume", styles=ui.Theme.dark().muted_styles()),
                    ui.Slider(
                        value=volume.get(),
                        on_change=lambda value: volume.set(value),
                    ),
                    ui.Switch(checked=enabled.get(), on_change=lambda value: enabled.set(value)),
                    ui.Checkbox("Enable notifications", checked=True),
                    ui.TextInput(placeholder="Search..."),
                ],
            ),
            ui.Card(
                children=[
                    ui.Label("Status", styles=ui.Styles().text_color("#ffffff")),
                    ui.ProgressBar(value=64),
                    ui.Label(bind=volume),
                    ui.Spinner(size=32),
                    ui.Button("Quit", on_click=lambda button: app.quit()),
                ],
            ),
        ],
    )
)

app.run()
