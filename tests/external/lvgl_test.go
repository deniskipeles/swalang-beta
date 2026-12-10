//go:build en

package external_test

import (
	"os"
	"testing"

	"github.com/deniskipeles/pylearn/tests/helpers"
)

func TestLVGLInputLayoutAndEvents(t *testing.T) {
	if _, err := os.Stat(getLibPath("", "lvgl", "lvgl")); os.IsNotExist(err) {
		t.Skip("LVGL shared library not built")
	}

	helpers.Eval(t, `
import ffi
import lvgl

assert lvgl.LV_EVENT_CLICKED == 10
assert lvgl.LV_EVENT_RELEASED == 11
assert lvgl.LV_EVENT_VALUE_CHANGED == 35
assert lvgl.LV_EVENT_DELETE == 42

data = ffi.malloc(104)
lvgl.InputDevice.write_pointer(data, 123, 456, lvgl.LV_INDEV_STATE_PRESSED)
assert ffi.read_memory_with_offset(data, 72, ffi.c_uint32) == lvgl.LV_INDEV_STATE_PRESSED
assert ffi.read_memory_with_offset(data, 76, ffi.c_int32) == 123
assert ffi.read_memory_with_offset(data, 80, ffi.c_int32) == 456
assert ffi.read_memory_with_offset(data, 100, ffi.c_uint8) == 0
ffi.free(data)
print("LVGL input layout and event codes OK")
`)
}
