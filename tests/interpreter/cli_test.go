package interpreter_test

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
)

var (
	cliRoot     string
	cliBinaries = map[string]string{}
)

func TestMain(m *testing.M) {
	root, err := filepath.Abs("../..")
	if err != nil {
		fmt.Fprintf(os.Stderr, "resolve repository root: %v\n", err)
		os.Exit(1)
	}
	cliRoot = root

	goBin, err := exec.LookPath("go")
	if err != nil {
		fmt.Fprintf(os.Stderr, "find go executable: %v\n", err)
		os.Exit(1)
	}

	binDir, err := os.MkdirTemp("", "swalang-cli-")
	if err != nil {
		fmt.Fprintf(os.Stderr, "create temporary binary directory: %v\n", err)
		os.Exit(1)
	}

	for _, tag := range []string{"en", "sw"} {
		binary := filepath.Join(binDir, "swalang-"+tag+exeSuffix())
		cmd := exec.Command(goBin, "build", "-tags="+tag, "-o", binary, "./cmd/interpreter")
		cmd.Dir = root
		if output, buildErr := cmd.CombinedOutput(); buildErr != nil {
			fmt.Fprintf(os.Stderr, "build %s interpreter: %v\n%s", tag, buildErr, output)
			os.Exit(1)
		}
		cliBinaries[tag] = binary
	}

	code := m.Run()
	os.RemoveAll(binDir)
	os.Exit(code)
}

func exeSuffix() string {
	if runtime.GOOS == "windows" {
		return ".exe"
	}
	return ""
}

type cliResult struct {
	stdout   string
	stderr   string
	exitCode int
}

func runCLI(t *testing.T, lang, dir, stdin string, args ...string) cliResult {
	t.Helper()

	binary, ok := cliBinaries[lang]
	if !ok {
		t.Fatalf("no interpreter binary built for %q", lang)
	}

	cmd := exec.Command(binary, args...)
	cmd.Dir = dir
	cmd.Env = cliEnvironment()
	if stdin != "" {
		cmd.Stdin = strings.NewReader(stdin)
	}

	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr

	err := cmd.Run()
	exitCode := 0
	if err != nil {
		var exitErr *exec.ExitError
		if errors.As(err, &exitErr) {
			exitCode = exitErr.ExitCode()
		} else {
			t.Fatalf("run interpreter: %v", err)
		}
	}

	return cliResult{
		stdout:   stdout.String(),
		stderr:   stderr.String(),
		exitCode: exitCode,
	}
}

func cliEnvironment() []string {
	stdlib := "SWALANG_STDLIB_PATH=" + filepath.Join(cliRoot, "stdlib")
	env := make([]string, 0, len(os.Environ())+1)
	for _, item := range os.Environ() {
		if !strings.HasPrefix(item, "SWALANG_STDLIB_PATH=") {
			env = append(env, item)
		}
	}
	return append(env, stdlib)
}

func writeScript(t *testing.T, dir, name, body string) string {
	t.Helper()

	path := filepath.Join(dir, name)
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatalf("create script directory: %v", err)
	}
	if err := os.WriteFile(path, []byte(body), 0o644); err != nil {
		t.Fatalf("write script: %v", err)
	}
	return path
}

func TestCLIFullLanguage(t *testing.T) {
	tests := []struct {
		name   string
		lang   string
		helper string
		script string
		marker string
	}{
		{
			name:   "english",
			lang:   "en",
			helper: englishHelper,
			script: englishFullProgram,
			marker: "FULL_OK",
		},
		{
			name:   "swahili",
			lang:   "sw",
			helper: swahiliHelper,
			script: swahiliFullProgram,
			marker: "FULL_SW_OK",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir := t.TempDir()
			helperName := "helper.py"
			if tt.lang == "sw" {
				helperName = "helper.sw"
			}
			writeScript(t, dir, helperName, tt.helper)
			script := writeScript(t, dir, "full.py", tt.script)

			got := runCLI(t, tt.lang, dir, "", script)
			if got.exitCode != 0 {
				t.Fatalf("interpreter exited with %d\nstdout:\n%s\nstderr:\n%s", got.exitCode, got.stdout, got.stderr)
			}
			if got.stderr != "" {
				t.Fatalf("unexpected stderr:\n%s", got.stderr)
			}
			if got.stdout != tt.marker+"\n" {
				t.Fatalf("stdout = %q, want %q", got.stdout, tt.marker+"\n")
			}
		})
	}
}

func TestCLIScriptArguments(t *testing.T) {
	tests := []struct {
		name   string
		lang   string
		script string
	}{
		{
			name: "english",
			lang: "en",
			script: `import sys
print(sys.argv[1])
print(sys.argv[2])
print(sys.argv[3])
`,
		},
		{
			name: "swahili",
			lang: "sw",
			script: `leta sys
andika(sys.argv[1])
andika(sys.argv[2])
andika(sys.argv[3])
`,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir := t.TempDir()
			script := writeScript(t, dir, "args.py", tt.script)

			got := runCLI(t, tt.lang, dir, "", script, "first", "second")
			if got.exitCode != 0 {
				t.Fatalf("interpreter exited with %d: %s", got.exitCode, got.stderr)
			}
			want := script + "\nfirst\nsecond\n"
			if got.stdout != want {
				t.Fatalf("stdout = %q, want %q", got.stdout, want)
			}
		})
	}
}

func TestCLIRuntimeError(t *testing.T) {
	tests := []struct {
		name      string
		lang      string
		script    string
		traceback string
		nameError string
	}{
		{
			name:      "english",
			lang:      "en",
			script:    "print(missing_name)\n",
			traceback: "Traceback (most recent call last):",
			nameError: "name 'missing_name' is not defined",
		},
		{
			name:      "swahili",
			lang:      "sw",
			script:    "andika(jina_lisilopo)\n",
			traceback: "Njia ya kurudi nyuma (mwito wa mwisho uliopita):",
			nameError: "jina 'jina_lisilopo' halijafafanuliwa",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir := t.TempDir()
			script := writeScript(t, dir, "error.py", tt.script)

			got := runCLI(t, tt.lang, dir, "", script)
			if got.exitCode != 1 {
				t.Fatalf("exit code = %d, want 1\nstdout:\n%s\nstderr:\n%s", got.exitCode, got.stdout, got.stderr)
			}
			if got.stdout != "" {
				t.Errorf("unexpected stdout: %q", got.stdout)
			}
			for _, want := range []string{
				tt.traceback,
				script,
				tt.nameError,
			} {
				if !strings.Contains(got.stderr, want) {
					t.Errorf("stderr does not contain %q:\n%s", want, got.stderr)
				}
			}
		})
	}
}

func TestCLIParserError(t *testing.T) {
	tests := []struct {
		name   string
		lang   string
		script string
		header string
		detail string
	}{
		{name: "english", lang: "en", script: "if True\n", header: "Parser errors encountered:", detail: "expected next token to be :"},
		{name: "swahili", lang: "sw", script: "ikiwa Kweli\n", header: "Makosa ya mchanganuzi yametokea:", detail: "ilitegemewa tokeni inayofuata iwe :"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir := t.TempDir()
			script := writeScript(t, dir, "parse_error.py", tt.script)

			got := runCLI(t, tt.lang, dir, "", script)
			if got.exitCode != 1 {
				t.Fatalf("exit code = %d, want 1", got.exitCode)
			}
			if got.stdout != "" {
				t.Errorf("unexpected stdout: %q", got.stdout)
			}
			if !strings.Contains(got.stderr, tt.header) {
				t.Errorf("stderr does not contain parser error header:\n%s", got.stderr)
			}
			if !strings.Contains(got.stderr, tt.detail) {
				t.Errorf("stderr does not contain parser detail:\n%s", got.stderr)
			}
		})
	}
}

func TestCLIMissingScript(t *testing.T) {
	dir := t.TempDir()
	missing := filepath.Join(dir, "does_not_exist.py")

	got := runCLI(t, "en", dir, "", missing)
	if got.exitCode != 1 {
		t.Fatalf("exit code = %d, want 1", got.exitCode)
	}
	if !strings.Contains(got.stderr, "Error reading file") {
		t.Fatalf("stderr does not contain read error:\n%s", got.stderr)
	}
	if !strings.Contains(got.stderr, missing) {
		t.Fatalf("stderr does not contain missing path:\n%s", got.stderr)
	}
}

func TestCLIModuleAsMain(t *testing.T) {
	tests := []struct {
		name   string
		lang   string
		module string
	}{
		{
			name: "english",
			lang: "en",
			module: `import sys
print(__name__)
print(sys.argv[1])
print(__file__)
`,
		},
		{
			name: "swahili",
			lang: "sw",
			module: `leta sys
andika(__jina__)
andika(sys.argv[1])
andika(__faili__)
`,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir := t.TempDir()
			initName := "__init__.py"
			if tt.lang == "sw" {
				initName = "__anza__.sw"
			}
			modulePath := writeScript(t, dir, filepath.Join("package_under_test", initName), tt.module)

			got := runCLI(t, tt.lang, dir, "", "-m", "package_under_test", "argument")
			if got.exitCode != 0 {
				t.Fatalf("interpreter exited with %d: %s", got.exitCode, got.stderr)
			}
			if got.stderr != "" {
				t.Fatalf("unexpected stderr:\n%s", got.stderr)
			}
			wantMain := "__main__\n"
			if tt.lang == "sw" {
				wantMain = "__kuu__\n"
			}
			want := wantMain + "argument\n" + modulePath + "\n"
			if got.stdout != want {
				t.Fatalf("stdout = %q, want %q", got.stdout, want)
			}
		})
	}
}

func TestCLIModuleFromPath(t *testing.T) {
	t.Run("file", func(t *testing.T) {
		dir := t.TempDir()
		module := writeScript(t, dir, "single.py", "print(\"single-module\")\n")

		got := runCLI(t, "en", dir, "", "-m", module)
		if got.exitCode != 0 {
			t.Fatalf("interpreter exited with %d: %s", got.exitCode, got.stderr)
		}
		if got.stdout != "single-module\n" {
			t.Fatalf("stdout = %q, want %q", got.stdout, "single-module\n")
		}
	})

	t.Run("directory", func(t *testing.T) {
		dir := t.TempDir()
		moduleDir := filepath.Join(dir, "directory_module")
		writeScript(t, moduleDir, "__init__.py", "print(\"directory-module\")\n")

		got := runCLI(t, "en", dir, "", "-m", moduleDir)
		if got.exitCode != 0 {
			t.Fatalf("interpreter exited with %d: %s", got.exitCode, got.stderr)
		}
		if got.stdout != "directory-module\n" {
			t.Fatalf("stdout = %q, want %q", got.stdout, "directory-module\n")
		}
	})
}

func TestCLIModuleNotFound(t *testing.T) {
	got := runCLI(t, "en", t.TempDir(), "", "-m", "module_that_does_not_exist")
	if got.exitCode != 1 {
		t.Fatalf("exit code = %d, want 1", got.exitCode)
	}
	if !strings.Contains(got.stderr, "No module named 'module_that_does_not_exist'") {
		t.Fatalf("stderr does not contain module error:\n%s", got.stderr)
	}
}

func TestCLIReplMultilineIndentation(t *testing.T) {
	tests := []struct {
		name   string
		lang   string
		stdin  string
		expect []string
	}{
		{
			name: "english",
			lang: "en",
			stdin: `def classify(n):
    if n > 0:
        return "positive"
    elif n < 0:
        return "negative"
    else:
        return "zero"

print(classify(-1))
print(classify(0))
print(classify(2))
value = (
    1 +
    2
)
print(value)
def add(
    a,
    b,
):
    return a + b
print(add(2, 3))
def nested():
    total = (
        1 +
        2
    )
    return total * 2
print(nested())
`,
			expect: []string{"negative", "zero", "positive", "3", "5", "6"},
		},
		{
			name: "swahili",
			lang: "sw",
			stdin: `fafanua tofauti(n):
    ikiwa n > 0:
        rudisha "chanya"
    ikiwaingine n < 0:
        rudisha "hasi"
    ingine:
        rudisha "sifuri"

andika(tofauti(-1))
andika(tofauti(0))
andika(tofauti(2))
thamani = (
    1 +
    2
)
andika(thamani)
fafanua ongeza(
    a,
    b,
):
    rudisha a + b
andika(ongeza(2, 3))
fafanua ndani():
    jumla = (
        1 +
        2
    )
    rudisha jumla * 2
andika(ndani())
`,
			expect: []string{"hasi", "sifuri", "chanya", "3", "5", "6"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := runCLI(t, tt.lang, t.TempDir(), tt.stdin)
			if got.exitCode != 0 {
				t.Fatalf("exit code = %d, want 0: %s", got.exitCode, got.stderr)
			}
			if strings.Contains(got.stderr, "Parser errors encountered") {
				t.Fatalf("unexpected parser errors:\n%s", got.stderr)
			}
			if !strings.Contains(got.stderr, "swalang... ") {
				t.Errorf("stderr does not contain continuation prompt:\n%s", got.stderr)
			}
			for _, want := range tt.expect {
				if !strings.Contains(got.stdout, want) {
					t.Errorf("stdout does not contain %q:\n%s", want, got.stdout)
				}
			}
		})
	}
}

func TestCLIModuleWithoutName(t *testing.T) {
	got := runCLI(t, "en", t.TempDir(), "", "-m")
	if got.exitCode != 2 {
		t.Fatalf("exit code = %d, want 2", got.exitCode)
	}
	if !strings.Contains(got.stderr, "-m requires a module name") {
		t.Fatalf("stderr does not contain usage error:\n%s", got.stderr)
	}
}

func TestCLIRepl(t *testing.T) {
	tests := []struct {
		name         string
		lang         string
		stdin        string
		welcome      string
		goodbye      string
		runtimeError string
	}{
		{
			name:         "english",
			lang:         "en",
			stdin:        "missing_name\n1 + 2\nprint(\"repl-ok\")\n",
			welcome:      "Welcome to Swalang REPL!",
			goodbye:      "Goodbye!",
			runtimeError: "Runtime Error:",
		},
		{
			name:         "swahili",
			lang:         "sw",
			stdin:        "jina_lisilopo\n1 + 2\nandika(\"repl-ok\")\n",
			welcome:      "Karibu kwenye Swalang REPL!",
			goodbye:      "Kwaheri!",
			runtimeError: "Kosa la Wakati wa Uendeshaji:",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := runCLI(t, tt.lang, t.TempDir(), tt.stdin)
			if got.exitCode != 0 {
				t.Fatalf("exit code = %d, want 0: %s", got.exitCode, got.stderr)
			}
			for _, want := range []string{tt.welcome, "3", "repl-ok", tt.goodbye} {
				if !strings.Contains(got.stdout, want) {
					t.Errorf("stdout does not contain %q:\n%s", want, got.stdout)
				}
			}
			if !strings.Contains(got.stderr, tt.runtimeError) {
				t.Errorf("stderr does not contain REPL runtime error:\n%s", got.stderr)
			}
		})
	}
}

const englishHelper = `def triple(value):
    return value * 3
`

const englishFullProgram = `import helper

def fib(n):
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)

def make_adder(step):
    def add(value):
        return value + step
    return add

class Base:
    def __init__(self, name):
        self.name = name

    def label(self):
        return "base:" + self.name

class Child(Base):
    def __init__(self, name, power):
        Base.__init__(self, name)
        self.power = power

    def label(self):
        return "child:" + self.name

    def __str__(self):
        return self.label()

class Manager:
    def __init__(self):
        self.entered = False
        self.exited = False

    def __enter__(self):
        self.entered = True
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        self.exited = True
        return False

def squares(limit):
    for i in range(limit):
        yield i * i

values = [1, 2, 3, 4]
values.append(5)
values.pop()
assert values == [1, 2, 3, 4]
assert values[1:3] == [2, 3]
assert (1, 2, 3)[1:] == (2, 3)
assert {"a": 1}["a"] == 1
assert len({1, 2, 3}) == 3
assert "abc".upper() == "ABC"
assert f"fib={fib(10)}" == "fib=55"
assert make_adder(7)(5) == 12
assert helper.triple(4) == 12

total = 0
for value in range(6):
    if value == 2:
        continue
    if value == 5:
        break
    total = total + value
assert total == 8

count = 0
while count < 3:
    count = count + 1
assert count == 3

child = Child("swalang", 9)
assert child.label() == "child:swalang"
assert str(child) == "child:swalang"
assert isinstance(child, Base)

cleaned = False
try:
    raise ValueError("boom")
except ValueError as error:
    assert "boom" in str(error)
finally:
    cleaned = True
assert cleaned

manager = Manager()
with manager as active:
    assert active.entered
assert manager.exited

assert [x * x for x in range(4)] == [0, 1, 4, 9]
assert list(squares(4)) == [0, 1, 4, 9]
print("FULL_OK")
`

const swahiliHelper = `fafanua mara_tatu(x):
    rudisha x * 3
`

const swahiliFullProgram = `leta helper

fafanua fib(n):
    ikiwa n < 2:
        rudisha n
    rudisha fib(n - 1) + fib(n - 2)

fafanua tengeneza_ongeza(hatua):
    fafanua ongeza(thamo):
        rudisha thamo + hatua
    rudisha ongeza

ainisha Msingi:
    fafanua __anza__(nafsi, jina):
        nafsi.jina = jina

    fafanua lebo(nafsi):
        rudisha "msingi:" + nafsi.jina

ainisha Mtoto(Msingi):
    fafanua __anza__(nafsi, jina, nguvu):
        Msingi.__anza__(nafsi, jina)
        nafsi.nguvu = nguvu

    fafanua lebo(nafsi):
        rudisha "mtoto:" + nafsi.jina

    fafanua __maneno__(nafsi):
        rudisha nafsi.lebo()

ainisha Msimamizi:
    fafanua __anza__(nafsi):
        nafsi.ameingia = Uongo
        nafsi.ametoka = Uongo

    fafanua __ingia__(nafsi):
        nafsi.ameingia = Kweli
        rudisha nafsi

    fafanua __toka__(nafsi, aina_ya_kosa, thamani, traceback):
        nafsi.ametoka = Kweli
        rudisha Uongo

fafanua miraba(kikomo):
    kwa i katika pengo(kikomo):
        zalisha i * i

thamani = [1, 2, 3, 4]
thamani.append(5)
thamani.pop()
hakikisha thamani == [1, 2, 3, 4]
hakikisha thamani[1:3] == [2, 3]
hakikisha (1, 2, 3)[1:] == (2, 3)
hakikisha {"a": 1}["a"] == 1
hakikisha urefu(seti([1, 2, 3])) == 3
hakikisha "abc".upper() == "ABC"
hakikisha f"fib={fib(10)}" == "fib=55"
hakikisha tengeneza_ongeza(7)(5) == 12
hakikisha helper.mara_tatu(4) == 12

jumla = 0
kwa thamani katika pengo(6):
    ikiwa thamani == 2:
        endelea
    ikiwa thamani == 5:
        vunja
    jumla = jumla + thamani
hakikisha jumla == 8

hesabu = 0
wakati hesabu < 3:
    hesabu = hesabu + 1
hakikisha hesabu == 3

mtoto = Mtoto("swalang", 9)
hakikisha mtoto.lebo() == "mtoto:swalang"
hakikisha maneno(mtoto) == "mtoto:swalang"
hakikisha ni_sampuli(mtoto, Msingi)

imesafishwa = Uongo
jaribu:
    ibua ValueError("boom")
isipokuwa ValueError kama kosa:
    hakikisha "boom" katika maneno(kosa)
mwishowe:
    imesafishwa = Kweli
hakikisha imesafishwa

msimamizi = Msimamizi()
pamoja msimamizi kama hai:
    hakikisha hai.ameingia
hakikisha msimamizi.ametoka

hakikisha [x * x kwa x katika pengo(4)] == [0, 1, 4, 9]
hakikisha orodha(miraba(4)) == [0, 1, 4, 9]
andika("FULL_SW_OK")
`
