"""
ui - a declarative, developer-friendly UI toolkit for Swalang.

The toolkit is a thin layer over the shipped ``lvgl`` and ``sdl2`` wrappers.
Widgets are declared as plain Swalang objects and mounted when an ``App`` starts:

    import ui

    app = ui.App(title="Hello", width=640, height=400)
    app.add(
        ui.Container(
            styles=ui.Styles().padding(24).gap(12),
            children=[
                ui.Label("Hello, Swalang!"),
                ui.Button("Close", on_click=lambda button: app.quit()),
            ],
        )
    )
    app.run()

``Styles`` objects are lazy: they can be created before ``lvgl.init()`` and are
compiled into LVGL styles when a widget is mounted.
"""

import ffi
import lvgl
import sdl2

__version__ = "1.0.0"

# ==============================================================================
#  Values, colours, and layout helpers
# ==============================================================================

_NAMED_COLORS = {
    "transparent": 0x00000000,
    "white": lvgl.color_hex(0xFFFFFF),
    "black": lvgl.color_hex(0x000000),
    "red": lvgl.color_hex(0xFF0000),
    "green": lvgl.color_hex(0x00C853),
    "blue": lvgl.color_hex(0x2962FF),
    "yellow": lvgl.color_hex(0xFFD600),
    "orange": lvgl.color_hex(0xFF9100),
    "purple": lvgl.color_hex(0x7C4DFF),
    "pink": lvgl.color_hex(0xFF4081),
    "grey": lvgl.color_hex(0x808080),
    "gray": lvgl.color_hex(0x808080),
    "silver": lvgl.color_hex(0xC0C0C0),
    "navy": lvgl.color_hex(0x1A237E),
    "teal": lvgl.color_hex(0x009688),
}

_COLOR_OPS = [
    "bg_color",
    "bg_grad_color",
    "border_color",
    "outline_color",
    "shadow_color",
    "text_color",
    "line_color",
    "arc_color",
    "image_recolor",
]

_DIMENSION_OPS = [
    "width",
    "min_width",
    "max_width",
    "height",
    "min_height",
    "max_height",
]

_ALIGNMENTS = {
    "default": lvgl.LV_ALIGN_DEFAULT,
    "top-left": lvgl.LV_ALIGN_TOP_LEFT,
    "top": lvgl.LV_ALIGN_TOP_MID,
    "top-right": lvgl.LV_ALIGN_TOP_RIGHT,
    "bottom-left": lvgl.LV_ALIGN_BOTTOM_LEFT,
    "bottom": lvgl.LV_ALIGN_BOTTOM_MID,
    "bottom-right": lvgl.LV_ALIGN_BOTTOM_RIGHT,
    "left": lvgl.LV_ALIGN_LEFT_MID,
    "right": lvgl.LV_ALIGN_RIGHT_MID,
    "center": lvgl.LV_ALIGN_CENTER,
}

_JUSTIFY = {
    "start": lvgl.LV_FLEX_ALIGN_START,
    "end": lvgl.LV_FLEX_ALIGN_END,
    "center": lvgl.LV_FLEX_ALIGN_CENTER,
    "space-between": lvgl.LV_FLEX_ALIGN_SPACE_BETWEEN,
    "space-around": lvgl.LV_FLEX_ALIGN_SPACE_AROUND,
    "space-evenly": lvgl.LV_FLEX_ALIGN_SPACE_EVENLY,
}

_CROSS = {
    "start": lvgl.LV_FLEX_ALIGN_START,
    "end": lvgl.LV_FLEX_ALIGN_END,
    "center": lvgl.LV_FLEX_ALIGN_CENTER,
    "stretch": lvgl.LV_FLEX_ALIGN_START,
}

_TEXT_ALIGN = {
    "auto": lvgl.LV_TEXT_ALIGN_AUTO,
    "left": lvgl.LV_TEXT_ALIGN_LEFT,
    "center": lvgl.LV_TEXT_ALIGN_CENTER,
    "right": lvgl.LV_TEXT_ALIGN_RIGHT,
}


def color(value):
    """Convert a colour name, ``#RRGGBB`` string, integer, or RGB tuple."""
    if isinstance(value, str):
        text = value.strip().lower()
        if text in _NAMED_COLORS:
            return _NAMED_COLORS[text]
        if text.startswith("#"):
            return lvgl.color_hex_str(text)
        if text.startswith("0x"):
            return lvgl.color_hex(int(text, 16))
        return lvgl.color_hex_str(text)
    if isinstance(value, (list, tuple)):
        if len(value) >= 3:
            return lvgl.color_make(int(value[0]), int(value[1]), int(value[2]))
    return value


def dimension(value):
    """Convert ``"100%"`` / ``"auto"`` to LVGL size values; pass integers through."""
    if isinstance(value, str):
        text = value.strip().lower()
        if text == "auto":
            return lvgl.LV_SIZE_CONTENT
        if text.endswith("%"):
            return lvgl.lv_pct(int(text[:len(text) - 1]))
    return value


def alignment(value):
    """Resolve an alignment name such as ``"center"`` to an LVGL constant."""
    if isinstance(value, str):
        key = value.strip().lower()
        if key in _ALIGNMENTS:
            return _ALIGNMENTS[key]
        raise ValueError(format_str("unknown alignment: {value}"))
    return value


def pct(value):
    """Shorthand for an LVGL percentage value."""
    return lvgl.lv_pct(value)


# ==============================================================================
#  Theme
# ==============================================================================

class Theme:
    """A small colour and spacing palette used by the default widget styles."""

    def __init__(self, name="dark", background="#0f1117", surface="#1a1d27", primary="#4f8cff", on_primary="#ffffff", text="#f5f7ff", muted="#9aa3b2", border="#2a2f3a", danger="#ff5c5c", success="#3ddc97", warning="#ffb020", radius=12, spacing=12):
        self.name = name
        self.background = background
        self.surface = surface
        self.primary = primary
        self.on_primary = on_primary
        self.text = text
        self.muted = muted
        self.border = border
        self.danger = danger
        self.success = success
        self.warning = warning
        self.radius = radius
        self.spacing = spacing

    @staticmethod
    def dark():
        return Theme()

    @staticmethod
    def light():
        return Theme(
            name="light",
            background="#f5f7fb",
            surface="#ffffff",
            primary="#2563eb",
            on_primary="#ffffff",
            text="#111827",
            muted="#6b7280",
            border="#e5e7eb",
            danger="#dc2626",
            success="#059669",
            warning="#d97706",
        )

    @staticmethod
    def ocean():
        return Theme(
            name="ocean",
            background="#071a2b",
            surface="#0e2a44",
            primary="#22d3ee",
            on_primary="#06202f",
            text="#e6fbff",
            muted="#8bb7c9",
            border="#17435f",
            danger="#fb7185",
            success="#34d399",
            warning="#fbbf24",
        )

    def root_styles(self):
        styles = Styles().background(self.background).padding(self.spacing).gap(self.spacing)
        styles.width("100%").height("100%")
        return styles

    def surface_styles(self):
        styles = Styles().background(self.surface).text_color(self.text).padding(16).gap(8)
        styles.radius(self.radius).border(1, self.border)
        return styles

    def text_styles(self):
        return Styles().text_color(self.text)

    def muted_styles(self):
        return Styles().text_color(self.muted)

    def primary_button_styles(self):
        styles = Styles().background(self.primary).text_color(self.on_primary).padding(10)
        styles.padding_x(18).radius(self.radius).border(0, self.primary)
        return styles

    def input_styles(self):
        styles = Styles().background(self.surface).text_color(self.text).padding(10)
        styles.padding_x(12).radius(8).border(1, self.border)
        return styles


DEFAULT_THEME = Theme.dark()


# ==============================================================================
#  Styles
# ==============================================================================

class Styles:
    """
    A chainable, lazy style description.

    ``Styles`` records property operations and compiles them into an LVGL
    ``Style`` only when a widget is mounted.  This means styles can be created
    before ``lvgl.init()`` and shared safely between widgets.

        Styles().background("#1e1e2e").padding(16).gap(8).radius(12)
    """

    def __init__(self, background=None, text_color=None, padding=None, gap=None, width=None, height=None, radius=None, border=None, shadow=None, opacity=None, **kwargs):
        self._ops = []
        if background is not None:
            self.background(background)
        if text_color is not None:
            self.text_color(text_color)
        if padding is not None:
            self.padding(padding)
        if gap is not None:
            self.gap(gap)
        if width is not None:
            self.width(width)
        if height is not None:
            self.height(height)
        if radius is not None:
            self.radius(radius)
        if border is not None:
            if isinstance(border, (list, tuple)):
                if len(border) >= 2:
                    self.border(border[0], border[1])
                else:
                    self.border(border[0])
            else:
                self.border(border)
        if shadow is not None:
            if isinstance(shadow, bool):
                if shadow:
                    self.shadow()
            elif isinstance(shadow, (list, tuple)):
                if len(shadow) >= 2:
                    self.shadow(shadow[0], shadow[1])
                else:
                    self.shadow(shadow[0])
            else:
                self.shadow(shadow)
        if opacity is not None:
            self.opacity(opacity)

    # --- background ---
    def background(self, value):
        self._ops.append(("bg_color", value))
        self._ops.append(("bg_opa", 255))
        return self

    def background_opacity(self, value):
        self._ops.append(("bg_opa", value))
        return self

    def background_gradient(self, value, direction="vertical", main_stop=0, grad_stop=255):
        self._ops.append(("bg_grad_color", value))
        self._ops.append(("bg_grad_dir", lvgl.LV_GRAD_DIR_VER if direction == "vertical" else lvgl.LV_GRAD_DIR_HOR))
        self._ops.append(("bg_main_stop", main_stop))
        self._ops.append(("bg_grad_stop", grad_stop))
        return self

    # --- text ---
    def text_color(self, value):
        self._ops.append(("text_color", value))
        return self

    def text_opacity(self, value):
        self._ops.append(("text_opa", value))
        return self

    def font(self, value):
        self._ops.append(("text_font", value))
        return self

    def letter_space(self, value):
        self._ops.append(("text_letter_space", value))
        return self

    def line_space(self, value):
        self._ops.append(("text_line_space", value))
        return self

    def text_align(self, value):
        if isinstance(value, str):
            key = value.strip().lower()
            if key not in _TEXT_ALIGN:
                raise ValueError(format_str("unknown text alignment: {value}"))
            value = _TEXT_ALIGN[key]
        self._ops.append(("text_align", value))
        return self

    # --- padding / margin / gap ---
    def padding(self, value):
        self._ops.append(("pad_all", value))
        return self

    def padding_x(self, value):
        self._ops.append(("pad_hor", value))
        return self

    def padding_y(self, value):
        self._ops.append(("pad_ver", value))
        return self

    def padding_top(self, value):
        self._ops.append(("pad_top", value))
        return self

    def padding_bottom(self, value):
        self._ops.append(("pad_bottom", value))
        return self

    def padding_left(self, value):
        self._ops.append(("pad_left", value))
        return self

    def padding_right(self, value):
        self._ops.append(("pad_right", value))
        return self

    def margin(self, value):
        self._ops.append(("margin_top", value))
        self._ops.append(("margin_bottom", value))
        self._ops.append(("margin_left", value))
        self._ops.append(("margin_right", value))
        return self

    def margin_x(self, value):
        self._ops.append(("margin_left", value))
        self._ops.append(("margin_right", value))
        return self

    def margin_y(self, value):
        self._ops.append(("margin_top", value))
        self._ops.append(("margin_bottom", value))
        return self

    def gap(self, value):
        self._ops.append(("pad_row", value))
        self._ops.append(("pad_column", value))
        return self

    def gap_x(self, value):
        self._ops.append(("pad_column", value))
        return self

    def gap_y(self, value):
        self._ops.append(("pad_row", value))
        return self

    # --- sizing ---
    def size(self, width, height):
        self.width(width)
        self.height(height)
        return self

    def width(self, value):
        self._ops.append(("width", value))
        return self

    def height(self, value):
        self._ops.append(("height", value))
        return self

    def min_width(self, value):
        self._ops.append(("min_width", value))
        return self

    def max_width(self, value):
        self._ops.append(("max_width", value))
        return self

    def min_height(self, value):
        self._ops.append(("min_height", value))
        return self

    def max_height(self, value):
        self._ops.append(("max_height", value))
        return self

    def radius(self, value):
        self._ops.append(("radius", value))
        return self

    def clip_corner(self, value):
        self._ops.append(("clip_corner", value))
        return self

    def opacity(self, value):
        self._ops.append(("opa", value))
        return self

    # --- borders, outlines, shadows ---
    def border(self, width=1, color_value="#ffffff", opacity=255):
        self._ops.append(("border_width", width))
        self._ops.append(("border_color", color_value))
        self._ops.append(("border_opa", opacity))
        return self

    def border_color(self, value):
        self._ops.append(("border_color", value))
        return self

    def border_width(self, value):
        self._ops.append(("border_width", value))
        return self

    def border_side(self, value):
        self._ops.append(("border_side", value))
        return self

    def outline(self, width=2, color_value="#ffffff", opacity=255):
        self._ops.append(("outline_width", width))
        self._ops.append(("outline_color", color_value))
        self._ops.append(("outline_opa", opacity))
        return self

    def shadow(self, width=8, color_value="#000000", opacity=80, offset_x=0, offset_y=2, spread=0):
        self._ops.append(("shadow_width", width))
        self._ops.append(("shadow_color", color_value))
        self._ops.append(("shadow_opa", opacity))
        self._ops.append(("shadow_offset_x", offset_x))
        self._ops.append(("shadow_offset_y", offset_y))
        self._ops.append(("shadow_spread", spread))
        return self

    # --- lines, arcs, images ---
    def line(self, width=2, color_value="#ffffff", opacity=255):
        self._ops.append(("line_width", width))
        self._ops.append(("line_color", color_value))
        self._ops.append(("line_opa", opacity))
        return self

    def arc(self, width=4, color_value="#ffffff", opacity=255):
        self._ops.append(("arc_width", width))
        self._ops.append(("arc_color", color_value))
        self._ops.append(("arc_opa", opacity))
        return self

    def image_opacity(self, value):
        self._ops.append(("image_opa", value))
        return self

    # --- composition ---
    def merge(self, other):
        for op in other._ops:
            self._ops.append(op)
        return self

    def clone(self):
        result = Styles()
        result.merge(self)
        return result

    def apply(self, obj, selector=0):
        """Compile the recorded operations and attach them to an LVGL object."""
        if len(self._ops) == 0:
            return None
        style = lvgl.Style()
        for op in self._ops:
            name = op[0]
            value = op[1]
            if name in _COLOR_OPS:
                value = color(value)
            elif name in _DIMENSION_OPS:
                value = dimension(value)
            getattr(style, name)(value)
        obj.add_style(style, selector)
        return style

    def __repr__(self):
        return "Styles(" + str(len(self._ops)) + " properties)"


# ==============================================================================
#  Reactive state
# ==============================================================================

class State:
    """A tiny observable value used for binding labels and other widgets."""

    def __init__(self, value=None):
        self._value = value
        self._listeners = []

    def get(self):
        return self._value

    def set(self, value):
        self._value = value
        for listener in self._listeners:
            listener(value)
        return value

    def update(self, function):
        return self.set(function(self._value))

    def subscribe(self, listener):
        self._listeners.append(listener)
        return listener

    def __str__(self):
        return str(self._value)


# ==============================================================================
#  Widget base
# ==============================================================================

class Widget:
    """Base class for every declarative UI element."""

    def __init__(self, styles=None, width=None, height=None, align=None, x=None, y=None, visible=True, on_click=None, **kwargs):
        if styles is None:
            styles = self.default_styles()
        self.styles = styles
        self.width_value = width
        self.height_value = height
        self.align_value = align
        self.x_value = x
        self.y_value = y
        self.visible = visible
        self.on_click = on_click
        self.obj = None
        self.parent = None
        self._click_cb = None

    def default_styles(self):
        return Styles()

    def create(self, parent_ptr):
        raise NotImplementedError(type(self).__name__ + " must implement create()")

    def mount(self, parent):
        """Create the underlying LVGL object and attach it to ``parent``."""
        if self.obj is not None:
            return self
        if isinstance(parent, Widget):
            parent_ptr = parent.obj.ptr
        elif hasattr(parent, "ptr"):
            parent_ptr = parent.ptr
        else:
            parent_ptr = parent
        self.parent = parent
        self.obj = self.create(parent_ptr)
        self.styles.apply(self.obj)
        if self.width_value is not None:
            self.obj.set_width(dimension(self.width_value))
        if self.height_value is not None:
            self.obj.set_height(dimension(self.height_value))
        if self.align_value is not None:
            self.obj.align(alignment(self.align_value))
        if self.x_value is not None or self.y_value is not None:
            x = self.x_value if self.x_value is not None else 0
            y = self.y_value if self.y_value is not None else 0
            self.obj.set_pos(x, y)
        if not self.visible:
            self.obj.hide()
        if self.on_click is not None:
            self._click_cb = self.obj.on(lvgl.LV_EVENT_CLICKED, self._handle_click)
        self.after_mount()
        return self

    def after_mount(self):
        pass

    def _handle_click(self, event):
        if self.on_click is not None:
            self.on_click(self)

    def add_style(self, styles, selector=0):
        if self.obj is not None:
            styles.apply(self.obj, selector)
        else:
            self.styles.merge(styles)
        return self

    def set_size(self, width, height):
        self.width_value = width
        self.height_value = height
        if self.obj is not None:
            self.obj.set_width(dimension(width))
            self.obj.set_height(dimension(height))
        return self

    def set_pos(self, x, y):
        self.x_value = x
        self.y_value = y
        if self.obj is not None:
            self.obj.set_pos(x, y)
        return self

    def set_align(self, value):
        self.align_value = value
        if self.obj is not None:
            self.obj.align(alignment(value))
        return self

    def set_visible(self, visible):
        self.visible = visible
        if self.obj is not None:
            if visible:
                self.obj.show()
            else:
                self.obj.hide()
        return self

    def show(self):
        return self.set_visible(True)

    def hide(self):
        return self.set_visible(False)

    def set_enabled(self, enabled):
        if self.obj is not None:
            if enabled:
                self.obj.remove_state(lvgl.LV_STATE_DISABLED)
            else:
                self.obj.add_state(lvgl.LV_STATE_DISABLED)
        return self

    def destroy(self):
        if self.obj is not None:
            self.obj.delete()
            self.obj = None

    def __repr__(self):
        return "<" + type(self).__name__ + " mounted=" + str(self.obj is not None) + ">"


# ==============================================================================
#  Layout widgets
# ==============================================================================

class Container(Widget):
    """
    A flexbox-like container.

    ``direction`` is ``"column"`` or ``"row"``; set ``wrap=True`` for wrapping.
    ``justify`` controls main-axis alignment and ``cross`` controls cross-axis
    alignment.  ``gap`` and ``padding`` are applied to the container style.
    """

    def __init__(self, children=None, direction="column", gap=None, padding=None, justify="start", cross="start", wrap=False, scroll=False, **kwargs):
        super().__init__(**kwargs)
        self.children = []
        if children is not None:
            for child in children:
                self.children.append(child)
        self.direction = direction
        self.justify = justify
        self.cross = cross
        self.wrap = wrap
        self.scroll = scroll
        if gap is not None:
            self.styles.gap(gap)
        if padding is not None:
            self.styles.padding(padding)

    def create(self, parent_ptr):
        return lvgl.Obj(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        flow = lvgl.LV_FLEX_FLOW_COLUMN
        if self.direction == "row":
            flow = lvgl.LV_FLEX_FLOW_ROW_WRAP if self.wrap else lvgl.LV_FLEX_FLOW_ROW
        else:
            flow = lvgl.LV_FLEX_FLOW_COLUMN_WRAP if self.wrap else lvgl.LV_FLEX_FLOW_COLUMN
        self.obj.set_flex_flow(flow)
        self.obj.set_flex_align(_JUSTIFY.get(self.justify, lvgl.LV_FLEX_ALIGN_START), _CROSS.get(self.cross, lvgl.LV_FLEX_ALIGN_START), lvgl.LV_FLEX_ALIGN_START)
        if self.scroll:
            self.obj.set_scrollbar_mode(lvgl.LV_SCROLLBAR_MODE_AUTO)
        for child in self.children:
            child.mount(self)

    def add(self, child):
        self.children.append(child)
        if self.obj is not None:
            child.mount(self)
        return child

    def remove(self, child):
        if child in self.children:
            self.children.remove(child)
            child.destroy()
        return self

    def clear(self):
        for child in self.children:
            child.destroy()
        self.children = []
        if self.obj is not None:
            self.obj.clean()
        return self

    def destroy(self):
        for child in self.children:
            child.obj = None
        Widget.destroy(self)


class Row(Container):
    def __init__(self, children=None, **kwargs):
        super().__init__(children=children, direction="row", **kwargs)


class Column(Container):
    def __init__(self, children=None, **kwargs):
        super().__init__(children=children, direction="column", **kwargs)


class Grid(Container):
    """A wrapping row whose children share the available width equally."""

    def __init__(self, columns=2, children=None, **kwargs):
        super().__init__(children=children, direction="row", wrap=True, **kwargs)
        self.columns = columns

    def after_mount(self):
        Container.after_mount(self)
        if self.columns > 0:
            share = int(100 / self.columns)
            for child in self.children:
                if child.width_value is None and child.obj is not None:
                    child.obj.set_width(lvgl.lv_pct(share))


class Card(Container):
    def __init__(self, children=None, **kwargs):
        super().__init__(children=children, direction="column", gap=8, padding=16, **kwargs)

    def default_styles(self):
        return DEFAULT_THEME.surface_styles()


class Divider(Widget):
    def default_styles(self):
        return Styles().background(DEFAULT_THEME.border).height(1).width("100%")

    def create(self, parent_ptr):
        return lvgl.Obj(parent_ptr)


class Spacer(Widget):
    def default_styles(self):
        return Styles().background("#000000").background_opacity(0)

    def create(self, parent_ptr):
        return lvgl.Obj(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        self.obj.set_flex_grow(1)


# ==============================================================================
#  Content widgets
# ==============================================================================

class Label(Widget):
    """A text label.  Pass ``bind=State(...)`` to update the text reactively."""

    def __init__(self, text="", bind=None, **kwargs):
        super().__init__(**kwargs)
        self.bind = bind
        if bind is not None and text == "":
            text = bind.get()
        self.text = text

    def default_styles(self):
        return DEFAULT_THEME.text_styles()

    def create(self, parent_ptr):
        return lvgl.Label(parent_ptr, str(self.text))

    def after_mount(self):
        Widget.after_mount(self)
        if self.bind is not None:
            self.bind.subscribe(self._on_state)

    def _on_state(self, value):
        self.set_text(value)

    def set_text(self, text):
        if text is None:
            text = ""
        self.text = text
        if self.obj is not None:
            self.obj.set_text(str(text))
        return self

    def get_text(self):
        if self.obj is not None:
            return self.obj.get_text()
        return str(self.text)


class Button(Widget):
    """A clickable button with a centered text label."""

    def __init__(self, text="", on_click=None, text_color=None, **kwargs):
        super().__init__(on_click=on_click, **kwargs)
        self.text = text
        self.text_color = text_color if text_color is not None else DEFAULT_THEME.on_primary
        self.label = None

    def default_styles(self):
        return DEFAULT_THEME.primary_button_styles()

    def create(self, parent_ptr):
        button = lvgl.Button(parent_ptr)
        self.label = lvgl.Label(button.ptr, str(self.text))
        self.label.center()
        Styles().text_color(self.text_color).apply(self.label)
        return button

    def after_mount(self):
        Widget.after_mount(self)
        pressed = Styles().background(DEFAULT_THEME.primary).background_opacity(180)
        pressed.apply(self.obj, lvgl.LV_PART_MAIN | lvgl.LV_STATE_PRESSED)

    def set_text(self, text):
        self.text = text
        if self.label is not None:
            self.label.set_text(str(text))
        return self


class TextInput(Widget):
    """A single-line text field."""

    def __init__(self, text="", placeholder="", password=False, on_change=None, **kwargs):
        super().__init__(**kwargs)
        self.text = text
        self.placeholder = placeholder
        self.password = password
        self.on_change = on_change
        if self.width_value is None:
            self.width_value = "100%"

    def default_styles(self):
        return DEFAULT_THEME.input_styles()

    def create(self, parent_ptr):
        return lvgl.Textarea(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        self.obj.set_one_line(True)
        if self.placeholder != "":
            self.obj.set_placeholder_text(self.placeholder)
        if self.password:
            self.obj.set_password_mode(True)
        if self.text != "":
            self.obj.set_text(self.text)
        if self.on_change is not None:
            self.obj.on(lvgl.LV_EVENT_VALUE_CHANGED, self._handle_change)

    def _handle_change(self, event):
        if self.on_change is not None:
            self.on_change(self.get_value())

    def get_value(self):
        if self.obj is not None:
            return self.obj.get_text()
        return self.text

    def set_value(self, value):
        self.text = value
        if self.obj is not None:
            self.obj.set_text(str(value))
        return self


class Slider(Widget):
    def __init__(self, value=0, min_value=0, max_value=100, on_change=None, **kwargs):
        super().__init__(**kwargs)
        self.value = value
        self.min_value = min_value
        self.max_value = max_value
        self.on_change = on_change

    def create(self, parent_ptr):
        return lvgl.Slider(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        self.obj.set_range(self.min_value, self.max_value)
        self.obj.set_value(self.value, lvgl.LV_ANIM_OFF)
        if self.on_change is not None:
            self.obj.on(lvgl.LV_EVENT_VALUE_CHANGED, self._handle_change)

    def _handle_change(self, event):
        if self.on_change is not None:
            self.on_change(self.get_value())

    def get_value(self):
        if self.obj is not None:
            return self.obj.get_value()
        return self.value

    def set_value(self, value):
        self.value = value
        if self.obj is not None:
            self.obj.set_value(value, lvgl.LV_ANIM_OFF)
        return self


class Switch(Widget):
    def __init__(self, checked=False, on_change=None, **kwargs):
        super().__init__(**kwargs)
        self.checked = checked
        self.on_change = on_change

    def create(self, parent_ptr):
        return lvgl.Switch(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        if self.checked:
            self.obj.turn_on(lvgl.LV_ANIM_OFF)
        if self.on_change is not None:
            self.obj.on(lvgl.LV_EVENT_VALUE_CHANGED, self._handle_change)

    def _handle_change(self, event):
        if self.on_change is not None:
            self.on_change(self.is_on())

    def is_on(self):
        if self.obj is not None:
            return self.obj.is_on()
        return self.checked

    def set_on(self, value):
        self.checked = value
        if self.obj is not None:
            if value:
                self.obj.turn_on(lvgl.LV_ANIM_OFF)
            else:
                self.obj.turn_off(lvgl.LV_ANIM_OFF)
        return self


class Checkbox(Widget):
    def __init__(self, text="", checked=False, on_change=None, **kwargs):
        super().__init__(**kwargs)
        self.text = text
        self.checked = checked
        self.on_change = on_change

    def create(self, parent_ptr):
        return lvgl.Checkbox(parent_ptr, str(self.text))

    def after_mount(self):
        Widget.after_mount(self)
        if self.checked:
            self.obj.check()
        if self.on_change is not None:
            self.obj.on(lvgl.LV_EVENT_VALUE_CHANGED, self._handle_change)

    def _handle_change(self, event):
        if self.on_change is not None:
            self.on_change(self.is_checked())

    def is_checked(self):
        if self.obj is not None:
            return self.obj.is_checked()
        return self.checked

    def set_checked(self, value):
        self.checked = value
        if self.obj is not None:
            if value:
                self.obj.check()
            else:
                self.obj.uncheck()
        return self


class ProgressBar(Widget):
    def __init__(self, value=0, min_value=0, max_value=100, **kwargs):
        super().__init__(**kwargs)
        self.value = value
        self.min_value = min_value
        self.max_value = max_value
        if self.width_value is None:
            self.width_value = "100%"

    def default_styles(self):
        return Styles().background(DEFAULT_THEME.border).radius(999)

    def create(self, parent_ptr):
        return lvgl.Bar(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        self.obj.set_range(self.min_value, self.max_value)
        self.obj.set_value(self.value, lvgl.LV_ANIM_OFF)

    def set_value(self, value):
        self.value = value
        if self.obj is not None:
            self.obj.set_value(value, lvgl.LV_ANIM_OFF)
        return self


class Spinner(Widget):
    def __init__(self, size=48, **kwargs):
        super().__init__(**kwargs)
        self.styles.width(size).height(size)

    def create(self, parent_ptr):
        return lvgl.Spinner(parent_ptr)


class Image(Widget):
    def __init__(self, src=None, **kwargs):
        super().__init__(**kwargs)
        self.src = src

    def create(self, parent_ptr):
        return lvgl.Image(parent_ptr)

    def after_mount(self):
        Widget.after_mount(self)
        if self.src is not None:
            self.obj.set_src(self.src)

    def set_src(self, src):
        self.src = src
        if self.obj is not None:
            self.obj.set_src(src)
        return self


class List(Container):
    """A vertical list with convenience helpers for labels and buttons."""

    def __init__(self, children=None, **kwargs):
        super().__init__(children=children, direction="column", gap=8, **kwargs)

    def add_text(self, text, **kwargs):
        return self.add(Label(text, **kwargs))

    def add_button(self, text, on_click=None, **kwargs):
        return self.add(Button(text, on_click=on_click, **kwargs))


# ==============================================================================
#  Application
# ==============================================================================

class App:
    """
    Owns the SDL2 window, the LVGL display, the input device, and the widget
    tree.  Call ``run()`` for a blocking event loop, or ``run_once()`` for a
    single frame (useful in tests and headless environments).
    """

    def __init__(self, title="Swalang UI", width=800, height=600, theme=None, children=None, root=None, resizable=True, fps=60, on_quit=None, **kwargs):
        self.title = title
        self.width = width
        self.height = height
        self.theme = theme if theme is not None else DEFAULT_THEME
        self.fps = fps
        self.on_quit = on_quit
        self.resizable = resizable
        self.running = False
        self.started = False
        self.window = None
        self.renderer = None
        self.texture = None
        self.display = None
        self.indev = None
        self.event = None
        self.screen = None
        self.draw_buffer = None
        self._last_ticks = 0
        self._mouse_x = 0
        self._mouse_y = 0
        self._mouse_down = False
        if root is None:
            self.root = Container(
                children=children,
                styles=self.theme.root_styles(),
                direction="column",
            )
        else:
            self.root = root

    def add(self, child):
        return self.root.add(child)

    def mount(self, child):
        return self.add(child)

    def start(self):
        if self.started:
            return self
        sdl2.init(sdl2.SDL_INIT_VIDEO | sdl2.SDL_INIT_EVENTS)
        lvgl.init()

        flags = sdl2.SDL_WINDOW_SHOWN
        if self.resizable:
            flags = flags | sdl2.SDL_WINDOW_RESIZABLE
        self.window = sdl2.Window(self.title, self.width, self.height, flags)
        self.renderer = sdl2.Renderer(self.window)
        self.texture = sdl2.Texture(
            self.renderer,
            sdl2.SDL_PIXELFORMAT_RGB565,
            sdl2.SDL_TEXTUREACCESS_STREAMING,
            self.width,
            self.height,
        )

        self.display = lvgl.Display(self.width, self.height)
        self.draw_buffer = ffi.malloc(self.width * self.height * 2)
        self.display.set_buffers(
            self.draw_buffer,
            None,
            self.width * self.height * 2,
            lvgl.LV_DISPLAY_RENDER_MODE_PARTIAL,
        )
        self.display.set_flush_cb(self._flush)

        self.indev = lvgl.InputDevice(lvgl.LV_INDEV_TYPE_POINTER)
        self.indev.set_display(self.display)
        self.indev.set_read_cb(self._read_input)

        self.screen = lvgl.screen_active()
        self.screen.set_size(self.width, self.height)
        self.root.mount(self.screen)

        self.event = sdl2.Event()
        self._last_ticks = sdl2.get_ticks()
        self.started = True
        self.running = True
        return self

    def _flush(self, display_ptr, area_ptr, pixel_map):
        x1 = ffi.read_memory_with_offset(area_ptr, 0, ffi.c_int32)
        y1 = ffi.read_memory_with_offset(area_ptr, 4, ffi.c_int32)
        x2 = ffi.read_memory_with_offset(area_ptr, 8, ffi.c_int32)
        y2 = ffi.read_memory_with_offset(area_ptr, 12, ffi.c_int32)
        width = x2 - x1 + 1
        height = y2 - y1 + 1
        if width > 0 and height > 0:
            self.texture.update((x1, y1, width, height), pixel_map, width * 2)
            self.renderer.set_draw_color(0, 0, 0, 255)
            self.renderer.clear()
            self.renderer.copy(self.texture)
            self.renderer.present()
        self.display.flush_ready()

    def _read_input(self, indev_ptr, data_ptr):
        state = lvgl.LV_INDEV_STATE_PRESSED if self._mouse_down else lvgl.LV_INDEV_STATE_RELEASED
        lvgl.InputDevice.write_pointer(data_ptr, self._mouse_x, self._mouse_y, state)

    def feed_event(self, event):
        t = event.type
        if t == sdl2.SDL_MOUSEMOTION:
            self._mouse_x = event.x
            self._mouse_y = event.y
        elif t == sdl2.SDL_MOUSEBUTTONDOWN:
            if event.button == sdl2.SDL_BUTTON_LEFT:
                self._mouse_down = True
                self._mouse_x = event.x
                self._mouse_y = event.y
        elif t == sdl2.SDL_MOUSEBUTTONUP:
            if event.button == sdl2.SDL_BUTTON_LEFT:
                self._mouse_down = False
        elif t == sdl2.SDL_FINGERDOWN or t == sdl2.SDL_FINGERMOTION:
            self._mouse_x = int(event.finger_x * self.width)
            self._mouse_y = int(event.finger_y * self.height)
            self._mouse_down = True
        elif t == sdl2.SDL_FINGERUP:
            self._mouse_down = False

    def _tick(self):
        now = sdl2.get_ticks()
        delta = now - self._last_ticks
        self._last_ticks = now
        if delta < 0:
            delta = 0
        return delta

    def step(self):
        if not self.started:
            self.start()
        while self.event.poll():
            if self.event.type == sdl2.SDL_QUIT:
                self.running = False
            elif self.event.type == sdl2.SDL_KEYDOWN and self.event.scancode == sdl2.SDL_SCANCODE_ESCAPE:
                self.running = False
            self.feed_event(self.event)
        lvgl.tick_inc(self._tick())
        lvgl.timer_handler()
        return self.running

    def run(self, max_frames=0):
        self.start()
        self.running = True
        frames = 0
        try:
            while self.running:
                self.step()
                frames = frames + 1
                if max_frames > 0 and frames >= max_frames:
                    break
                sdl2.delay(int(1000 / self.fps))
        finally:
            self.stop()
        if self.on_quit is not None:
            self.on_quit()

    def run_once(self):
        self.start()
        self.running = True
        self.step()
        self.stop()

    def quit(self):
        self.running = False
        return self

    def set_title(self, title):
        self.title = title
        if self.window is not None:
            self.window.set_title(title)
        return self

    def stop(self):
        if not self.started:
            return
        if self.root is not None:
            self.root.destroy()
        if self.indev is not None:
            self.indev.delete()
            self.indev = None
        if self.display is not None:
            self.display.delete()
            self.display = None
        if self.draw_buffer is not None:
            ffi.free(self.draw_buffer)
            self.draw_buffer = None
        if self.texture is not None:
            self.texture.destroy()
            self.texture = None
        if self.renderer is not None:
            self.renderer.destroy()
            self.renderer = None
        if self.window is not None:
            self.window.destroy()
            self.window = None
        if self.event is not None:
            self.event.free()
            self.event = None
        lvgl.deinit()
        sdl2.quit()
        self.started = False
        self.running = False

    def close(self):
        self.stop()
