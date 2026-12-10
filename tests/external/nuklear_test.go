//go:build en

package external_test

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/deniskipeles/swalang/tests/helpers"
)

// nuklearTestRoot prepares a process working directory and environment that
// let the Swalang standard library load the SDL2/Nuklear shared objects.
func nuklearTestRoot(t *testing.T) {
	t.Helper()

	libPath := getLibPath("", "nuklear", "nuklear")
	if _, err := os.Stat(libPath); os.IsNotExist(err) {
		t.Skip("Nuklear shared library not built")
	}

	wd, err := os.Getwd()
	if err != nil {
		t.Fatalf("getwd: %v", err)
	}
	root := filepath.Clean(filepath.Join(wd, "..", ".."))

	t.Setenv("SDL_VIDEODRIVER", "dummy")
	t.Setenv("SWALANG_STDLIB_PATH", filepath.Join(root, "stdlib"))

	if err := os.Chdir(root); err != nil {
		t.Fatalf("chdir root: %v", err)
	}
	t.Cleanup(func() { _ = os.Chdir(wd) })
}

func TestNuklearFontAndText(t *testing.T) {
	nuklearTestRoot(t)

	t.Run("font atlas and glyph metrics", func(t *testing.T) {
		input := `
import nuklear
import ffi

atlas = nuklear.FontAtlas()
atlas.begin()
font = atlas.add_default(14)
raw, width, height = atlas.bake()
assert width > 0
assert height > 0
assert len(raw) == width * height * 4

info = ffi.malloc(44)
glyph = nuklear._nk_font_find_glyph(font.user_font_ptr, 65)
assert glyph.Address != 0
assert nuklear._nk_glyph_info(glyph, info) == 1
assert nuklear._rf(info, 24) > 0.0
assert nuklear._rf(info, 36) > nuklear._rf(info, 28)
ffi.free(info)
atlas.clear()
True
`
		result := helpers.Eval(t, input)
		helpers.TestBooleanObject(t, result, true)
	})

	t.Run("label text reaches the framebuffer", func(t *testing.T) {
		input := `
import nuklear

app = nuklear.NuklearApp('Text', 400, 300)
app.frame_begin()
app.ctx.begin('Text', 0, 0, 400, 300,
              nuklear.NK_WINDOW_BORDER | nuklear.NK_WINDOW_TITLE)
app.ctx.layout_row_dynamic(30, 1)
app.ctx.label('HELLO WORLD', nuklear.NK_TEXT_LEFT)
app.ctx.end()
app.frame_input_end()
app.frame_end()

raw = app.renderer.read_pixels(0, 0, 400, 300)
light = 0
i = 0
while i < len(raw):
    r = raw[i + 2]
    g = raw[i + 1]
    b = raw[i]
    if r > 100 and g > 100 and b > 100:
        light = light + 1
    i = i + 4
app.destroy()

assert light > 50
True
`
		result := helpers.Eval(t, input)
		helpers.TestBooleanObject(t, result, true)
	})

	t.Run("widgets and canvas commands", func(t *testing.T) {
		input := `
import nuklear

app = nuklear.NuklearApp('Widgets', 640, 480, theme=nuklear.theme_dark())
app.frame_begin()
flags = nuklear.NK_WINDOW_BORDER | nuklear.NK_WINDOW_TITLE
if app.ctx.begin('Widgets', 0, 0, 640, 480, flags):
    app.ctx.menubar_begin()
    if app.ctx.menu_begin_symbol_label('File', nuklear.NK_SYMBOL_CIRCLE_SOLID, nuklear.NK_TEXT_LEFT, 80, 25):
        app.ctx.menu_item_label('Quit')
        app.ctx.menu_end()
    app.ctx.menubar_end()

    app.ctx.layout_row_dynamic(30, 2)
    app.ctx.button_label('Button')
    app.ctx.label('Label', nuklear.NK_TEXT_LEFT)

    app.ctx.layout_row_dynamic(30, 1)
    checked = [1]
    app.ctx.checkbox_label('Check', checked)
    value = [0.5]
    app.ctx.slider_float(0, value, 1, 0.1)
    progress = [50]
    app.ctx.progress(progress, 100, False)

    app.ctx.layout_row_dynamic(30, 1)
    selected = app.ctx.combo(['one', 'two'], 0, 25, 100, 100)
    assert selected == 0

    app.ctx.layout_row_dynamic(30, 1)
    if app.ctx.tree_push(nuklear.NK_TREE_NODE, 'Tree'):
        app.ctx.label('inside', nuklear.NK_TEXT_LEFT)
        app.ctx.tree_pop()
    if app.ctx.group_begin('Group'):
        app.ctx.label('grouped', nuklear.NK_TEXT_LEFT)
        app.ctx.group_end()

    if app.ctx.chart_begin(nuklear.NK_CHART_LINES, 5, 0, 1):
        app.ctx.chart_push(0.1)
        app.ctx.chart_push(0.9)
        app.ctx.chart_end()

    app.ctx.layout_row_dynamic(30, 1)
    prop = [0.5]
    app.ctx.property_float('Prop', 0, prop, 1, 0.1)
    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.edit_string(nuklear.NK_EDIT_SIMPLE, 'name', 32)

    canvas = app.ctx.get_canvas()
    canvas.fill_rect(10, 10, 100, 50, 0, nuklear.Color(255, 0, 0))
    canvas.fill_circle(150, 100, 40, 40, nuklear.Color(0, 255, 0))
    canvas.stroke_line(0, 0, 100, 100, 1, nuklear.Color(255, 255, 255))
    canvas.stroke_rect(10, 120, 50, 30, 0, 2, nuklear.Color(0, 0, 255))
    canvas.fill_triangle(200, 200, 240, 200, 220, 240, nuklear.Color(255, 255, 0))
    canvas.stroke_polyline([(10, 200), (50, 240), (90, 200)], 2, nuklear.Color(255, 0, 255))
    canvas.draw_text(100, 250, 100, 20, 'canvas', app._default_font.user_font_ptr, nuklear.Color(0, 0, 0), nuklear.Color(255, 255, 255))
app.ctx.end()
app.frame_input_end()
app.frame_end()
app.destroy()
True
`
		result := helpers.Eval(t, input)
		helpers.TestBooleanObject(t, result, true)
	})
}

func TestNuklearWidgetCoverage(t *testing.T) {
	nuklearTestRoot(t)

	input := `
import nuklear
import ffi

app = nuklear.NuklearApp('Exhaustive', 800, 600, font_size=14)
app.frame_begin()
flags = nuklear.NK_WINDOW_BORDER | nuklear.NK_WINDOW_TITLE
if app.ctx.begin('Exhaustive', 0, 0, 800, 600, flags):
    app.ctx.menubar_begin()
    if app.ctx.menu_begin_label('File', nuklear.NK_TEXT_LEFT, 80, 25):
        app.ctx.menu_item_label('Quit')
        app.ctx.menu_end()
    if app.ctx.menu_begin_symbol_label('Edit', nuklear.NK_SYMBOL_PLUS, nuklear.NK_TEXT_LEFT, 80, 25):
        app.ctx.menu_item_symbol_label(nuklear.NK_SYMBOL_X, 'Close')
        app.ctx.menu_end()
    app.ctx.menubar_end()

    app.ctx.layout_row_dynamic(30, 2)
    app.ctx.button_label('B')
    app.ctx.button_text('T')
    app.ctx.label('L', nuklear.NK_TEXT_LEFT)
    app.ctx.label_colored('C', nuklear.NK_TEXT_LEFT, nuklear.Color(255, 0, 0))
    app.ctx.label_wrap('wrap')
    app.ctx.label_colored_wrap('wrapc', nuklear.Color(0, 255, 0))
    app.ctx.text('text', nuklear.NK_TEXT_LEFT)
    app.ctx.text_wrap('textwrap')
    app.ctx.button_color(nuklear.Color(1, 2, 3))
    app.ctx.button_symbol(nuklear.NK_SYMBOL_X)
    app.ctx.button_symbol_label(nuklear.NK_SYMBOL_X, 'X')
    app.ctx.button_set_behavior(nuklear.NK_BUTTON_DEFAULT)

    app.ctx.layout_row_dynamic(30, 1)
    cb = [1]
    app.ctx.checkbox_label('checkbox', cb)
    rb = [1]
    app.ctx.radio_label('radio', rb)
    sb = [1]
    app.ctx.selectable_label('selectable', nuklear.NK_TEXT_LEFT, sb)

    app.ctx.layout_row_dynamic(30, 1)
    sf = [1]
    app.ctx.slider_float(0, sf, 10, 1)
    si = [1]
    app.ctx.slider_int(0, si, 10, 1)
    pr = [1]
    app.ctx.progress(pr, 10, False)

    app.ctx.layout_row_dynamic(30, 1)
    pi = [1]
    app.ctx.property_int('pi', 0, pi, 10, 1, 1)
    pf = [1]
    app.ctx.property_float('pf', 0, pf, 10, 1, 1)

    app.ctx.layout_row_dynamic(30, 1)
    if app.ctx.chart_begin(nuklear.NK_CHART_LINES, 5, 0, 1):
        app.ctx.chart_push(1)
        app.ctx.chart_push_slot(1, 0)
        app.ctx.chart_end()
    if app.ctx.chart_begin_colored(nuklear.NK_CHART_COLUMN, nuklear.Color(1,2,3), nuklear.Color(4,5,6), 5, 0, 1):
        app.ctx.chart_push(1)
        app.ctx.chart_end()
    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.plot(nuklear.NK_CHART_LINES, [0, 1, 0, 1], 0)

    app.ctx.layout_row_dynamic(30, 1)
    if app.ctx.combo_begin_label('combo', 100, 100):
        app.ctx.combo_item_label('item')
        app.ctx.combo_item_symbol_label(nuklear.NK_SYMBOL_X, 'x')
        app.ctx.combo_close()
        app.ctx.combo_end()
    if app.ctx.combo_begin_color(nuklear.Color(1,2,3), 100, 100):
        app.ctx.combo_close()
        app.ctx.combo_end()
    if app.ctx.combo_begin_symbol(nuklear.NK_SYMBOL_X, 100, 100):
        app.ctx.combo_close()
        app.ctx.combo_end()

    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.tooltip_begin(100)
    app.ctx.tooltip_end()

    app.ctx.layout_row_dynamic(30, 1)
    if app.ctx.tree_push(nuklear.NK_TREE_NODE, 'tree'):
        app.ctx.label('inside', nuklear.NK_TEXT_LEFT)
        app.ctx.tree_pop()
    sel = [0]
    if app.ctx.tree_element_push(nuklear.NK_TREE_NODE, 'elem', nuklear.NK_MINIMIZED, sel):
        app.ctx.tree_element_pop()
    if app.ctx.group_begin('group'):
        app.ctx.label('g', nuklear.NK_TEXT_LEFT)
        app.ctx.group_end()
    if app.ctx.group_begin_titled('g2', 'Group 2'):
        app.ctx.group_set_scroll('g2', 0, 0)
        app.ctx.group_end()

    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.edit_set_text('edit', 'hello', 32)
    ev, txt = app.ctx.edit_string(nuklear.NK_EDIT_SIMPLE, 'edit', 32)
    app.ctx.edit_focus(nuklear.NK_EDIT_SIMPLE)
    app.ctx.edit_unfocus()

    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.layout_row_begin(nuklear.NK_STATIC, 30, 1)
    app.ctx.layout_row_push(100)
    app.ctx.label('row', nuklear.NK_TEXT_LEFT)
    app.ctx.layout_row_end()
    app.ctx.layout_row(nuklear.NK_STATIC, 30, [100])
    app.ctx.label('row2', nuklear.NK_TEXT_LEFT)
    app.ctx.layout_row_template_begin(30)
    app.ctx.layout_row_template_push_dynamic()
    app.ctx.layout_row_template_end()
    app.ctx.spacer()

    app.ctx.layout_space_begin(nuklear.NK_STATIC, 100, 1)
    app.ctx.layout_space_push(0, 0, 100, 30)
    app.ctx.label('space', nuklear.NK_TEXT_LEFT)
    app.ctx.layout_space_end()
    app.ctx.layout_row_dynamic(30, 1)

    app.ctx.layout_row_dynamic(30, 1)
    if app.ctx.popup_begin(nuklear.NK_POPUP_STATIC, 'pop', nuklear.NK_WINDOW_BORDER, 0, 0, 100, 100):
        app.ctx.popup_close()
        app.ctx.popup_end()
    if app.ctx.contextual_begin(0, 100, 100, 0, 0, 10, 10):
        app.ctx.contextual_item_label('ctx')
        app.ctx.contextual_close()
        app.ctx.contextual_end()

    app.ctx.layout_row_dynamic(30, 1)
    app.ctx.tooltip('tip')
    app.ctx.style_set_colors({nuklear.NK_COLOR_TEXT: nuklear.Color(255,255,255)})
    app.ctx.style_default()

    c = app.ctx.get_canvas()
    c.push_scissor(0, 0, 100, 100)
    c.fill_rect(0, 0, 100, 100, 0, nuklear.Color(1,2,3))
    c.fill_rect_multicolor(0, 0, 10, 10, nuklear.Color(1,1,1), nuklear.Color(2,2,2), nuklear.Color(3,3,3), nuklear.Color(4,4,4))
    c.fill_circle(0, 0, 10, 10, nuklear.Color(1,2,3))
    c.fill_arc(0, 0, 10, 0, 1, nuklear.Color(1,2,3))
    c.fill_triangle(0, 0, 1, 1, 2, 2, nuklear.Color(1,2,3))
    c.stroke_line(0, 0, 1, 1, 1, nuklear.Color(1,2,3))
    c.stroke_curve(0, 0, 1, 1, 2, 2, 3, 3, 1, nuklear.Color(1,2,3))
    c.stroke_rect(0, 0, 10, 10, 0, 1, nuklear.Color(1,2,3))
    c.stroke_circle(0, 0, 10, 10, 1, nuklear.Color(1,2,3))
    c.stroke_arc(0, 0, 10, 0, 1, 1, nuklear.Color(1,2,3))
    c.stroke_triangle(0, 0, 1, 1, 2, 2, 1, nuklear.Color(1,2,3))
    c.stroke_polyline([(0,0),(1,1)], 1, nuklear.Color(1,2,3))
    c.stroke_polygon([(0,0),(1,1)], 1, nuklear.Color(1,2,3))
    c.draw_text(0, 0, 100, 20, 'canvas', app._default_font.user_font_ptr, nuklear.Color(0,0,0), nuklear.Color(255,255,255))

app.ctx.end()
app.frame_input_end()
app.frame_end()
app.destroy()
True
`
	result := helpers.Eval(t, input)
	helpers.TestBooleanObject(t, result, true)
}

func TestNuklearSDLSoftwareFallback(t *testing.T) {
	nuklearTestRoot(t)

	input := `
import sdl2

sdl2.init(sdl2.SDL_INIT_VIDEO)
window = sdl2.Window('Fallback', 64, 64)
renderer = sdl2.Renderer(window, flags=sdl2.SDL_RENDERER_ACCELERATED)
assert renderer.ptr.Address != 0
renderer.set_draw_color(10, 20, 30, 255)
renderer.clear()
renderer.present()
pixels = renderer.read_pixels(0, 0, 1, 1)
assert pixels[0] == 30
assert pixels[1] == 20
assert pixels[2] == 10
renderer.destroy()
window.destroy()
sdl2.quit()
True
`
	result := helpers.Eval(t, input)
	helpers.TestBooleanObject(t, result, true)
}
