# Third-party components

This directory contains the build and setup recipes for third-party code used by
Swalang.  No compiled libraries are committed here: each recipe downloads its
source into `.deps/` and writes the resulting shared library to `bin/<platform>/`.

| Directory | Purpose |
| --- | --- |
| `blis/` | Downloads and builds BLIS, the native linear-algebra backend. |
| `bliss/` | Installs the pure-Swalang `bliss` machine-learning module. |
| `orm/` | Builds SQLite and installs the pure-Swalang `orm` module. |
| `ui/` | A declarative UI toolkit built on the shipped `lvgl` and `sdl2` wrappers. |

## Native dependencies

```bash
bash 3rd-party/blis/build.sh
bash 3rd-party/orm/build.sh
```

Both scripts accept `SWALANG_TARGETS` (space-separated Zig targets) and
`SWALANG_BIN_DIR` / `SWALANG_DEPS_DIR` overrides.  They are idempotent and skip
a target when its shared library already exists; pass `--force` to rebuild.

## Pure-Swalang modules

```bash
bash 3rd-party/bliss/install.sh
bash 3rd-party/orm/install.sh   # module only; run orm/build.sh for SQLite
```

`orm/build.sh` also installs the module after building SQLite.  Pass
`--no-module` to skip that step.

## UI toolkit

`ui/` is a pure-Swalang module.  Install it into the module search path with:

```bash
bash 3rd-party/ui/install.sh
```

Then:

```python
import ui

app = ui.App(title="Hello", width=640, height=400)
app.add(
    ui.Container(
        styles=ui.Styles().padding(24).gap(12),
        children=[
            ui.Label("Hello, Swalang!", styles=ui.Styles().text_color("#ffffff")),
            ui.Button("Close", on_click=lambda button: app.quit()),
        ],
    )
)
app.run()
```
