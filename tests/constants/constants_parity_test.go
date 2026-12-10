package constants_test

import (
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strings"
	"testing"
)

var constantDeclaration = regexp.MustCompile(`(?m)^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=`)

func declaredConstants(t *testing.T, path string) map[string]bool {
	t.Helper()

	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read %s: %v", path, err)
	}

	names := make(map[string]bool)
	for _, match := range constantDeclaration.FindAllStringSubmatch(string(data), -1) {
		names[match[1]] = true
	}
	return names
}

func TestLanguageConstantParity(t *testing.T) {
	_, file, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("cannot locate test source")
	}
	root := filepath.Clean(filepath.Join(filepath.Dir(file), "..", ".."))
	enFiles, err := filepath.Glob(filepath.Join(root, "internal", "constants", "*_en.go"))
	if err != nil {
		t.Fatalf("glob constants: %v", err)
	}
	if len(enFiles) == 0 {
		t.Fatal("no English constants files found")
	}

	for _, enFile := range enFiles {
		swFile := strings.TrimSuffix(enFile, "_en.go") + "_sw.go"
		if _, err := os.Stat(swFile); err != nil {
			t.Errorf("missing Swahili mirror for %s: %v", filepath.Base(enFile), err)
			continue
		}

		enNames := declaredConstants(t, enFile)
		swNames := declaredConstants(t, swFile)
		for name := range enNames {
			if !swNames[name] {
				t.Errorf("%s declares %s but %s does not", filepath.Base(enFile), name, filepath.Base(swFile))
			}
		}
		for name := range swNames {
			if !enNames[name] {
				t.Errorf("%s declares %s but %s does not", filepath.Base(swFile), name, filepath.Base(enFile))
			}
		}
	}
}
