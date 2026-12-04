//go:build en

package external_test

import (
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/deniskipeles/pylearn/tests/helpers"
)

func getLibPath(target, lib, baseName string) string {
	ext := ".so"
	prefix := "lib"
	platform := "x86_64-linux"

	if runtime.GOOS == "windows" {
		ext = ".dll"
		prefix = ""
		platform = "x86_64-windows-gnu"
	}

	wd, err := os.Getwd()
	if err == nil {
		root := filepath.Clean(filepath.Join(wd, "..", ".."))
		path := filepath.Join(root, "bin", platform, lib, prefix+baseName+ext)
		if _, err := os.Stat(path); err == nil {
			return path
		}
	}

	return fmt.Sprintf("bin/%s/%s/%s%s%s", platform, lib, prefix, baseName, ext)
}

func TestExternalLibraries(t *testing.T) {
	// Skip if libraries are not built
	libPath := getLibPath("", "mongoose", "mongoose")
	if _, err := os.Stat(libPath); os.IsNotExist(err) {
		t.Skip("External libraries not built, skipping TestExternalLibraries")
	}

	t.Run("Mongoose Load", func(t *testing.T) {
		path := getLibPath("", "mongoose", "mongoose")
		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("Mongoose loaded")
    mgr = ffi.malloc(8192)
    lib.mg_mgr_init([ffi.c_void_p], None)(mgr)
    lib.mg_mgr_free([ffi.c_void_p], None)(mgr)
    ffi.free(mgr)
    print("Mongoose manager lifecycle OK")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})

	t.Run("YYJSON Load", func(t *testing.T) {
		path := getLibPath("", "yyjson", "yyjson")
		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("YYJSON loaded")
    version_fn = lib.yyjson_get_version([], ffi.c_uint32)
    v = version_fn()
    print(f"YYJSON version: {v}")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})

	t.Run("PCRE2 Load", func(t *testing.T) {
		path := getLibPath("", "pcre2", "pcre2-8")
		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("PCRE2 loaded")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})

	t.Run("MbedTLS Load", func(t *testing.T) {
		path := getLibPath("", "mbedtls", "mbedcrypto")
		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("MbedTLS Crypto loaded")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})

	t.Run("Libuv Load", func(t *testing.T) {
		path := getLibPath("", "libuv", "uv")
		if runtime.GOOS != "windows" {
			path = getLibPath("", "libuv", "uv") // should be libuv.so
		}

		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("Libuv loaded")
    version_fn = lib.uv_version_string([], ffi.c_char_p)
    v = version_fn()
    print(f"Libuv version: {v}")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})

	t.Run("XZ (liblzma) Load", func(t *testing.T) {
		path := getLibPath("", "xz", "lzma")
		input := fmt.Sprintf(`
import ffi
lib_path = %q
try:
    lib = ffi.CDLL(lib_path)
    print("XZ loaded")
    version_fn = lib.lzma_version_string([], ffi.c_char_p)
    v = version_fn()
    print(f"XZ version: {v}")
except Exception as e:
    print(f"Error: {e}")
    raise e
`, path)
		helpers.Eval(t, input)
	})
}
