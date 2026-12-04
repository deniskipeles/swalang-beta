//go:build en

package external_test

import (
	"os"
	"path/filepath"
	"testing"
)

func TestMain(m *testing.M) {
	if wd, err := os.Getwd(); err == nil {
		root := filepath.Clean(filepath.Join(wd, "..", ".."))
		os.Setenv("SWALANG_STDLIB_PATH", filepath.Join(root, "stdlib"))
	}
	os.Exit(m.Run())
}
