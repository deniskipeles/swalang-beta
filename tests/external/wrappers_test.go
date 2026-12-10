//go:build en

package external_test

import (
	"bytes"
	"context"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/deniskipeles/swalang/internal/object"
	"github.com/deniskipeles/swalang/tests/helpers"
)

func wrapperRoot(t *testing.T) string {
	t.Helper()
	wd, err := os.Getwd()
	if err != nil {
		t.Fatalf("could not get working directory: %v", err)
	}
	return filepath.Clean(filepath.Join(wd, "..", ".."))
}

// evalWrapper runs a Swalang program from the repository root so the stdlib
// wrappers can find their relative bin/<platform>/<lib>/ directories.
func evalWrapper(t *testing.T, code string) {
	t.Helper()

	root := wrapperRoot(t)
	oldWD, err := os.Getwd()
	if err != nil {
		t.Fatalf("could not get working directory: %v", err)
	}
	if err := os.Chdir(root); err != nil {
		t.Fatalf("could not change to project root: %v", err)
	}
	t.Cleanup(func() { _ = os.Chdir(oldWD) })
	t.Setenv("SWALANG_STDLIB_PATH", filepath.Join(root, "stdlib"))

	result := helpers.Eval(t, code)
	if object.IsError(result) {
		t.Fatalf("wrapper program failed:\n%s\n=> %s", code, result.Inspect())
	}
}

func TestCJSONWrapper(t *testing.T) {
	evalWrapper(t, `
import cjson

payload = {
    "name": "Swalang",
    "count": 3,
    "active": True,
    "missing": None,
    "items": ["one", "two", "three"],
    "nested": {"answer": 42},
}

text = cjson.dumps(payload)
assert "Swalang" in text
parsed = cjson.loads(text)
assert parsed["name"] == "Swalang"
assert parsed["count"] == 3
assert parsed["active"] == True
assert parsed["missing"] == None
assert parsed["items"][1] == "two"
assert parsed["nested"]["answer"] == 42

assert cjson.dumps([1, 2, 3]) == "[1,2,3]"
pretty = cjson.dumps({"a": [1, 2]}, indent=True)
assert "\n" in pretty

try:
    cjson.loads("{not json}")
    assert False
except cjson.CJSONError:
    pass
`)
}

func TestYYJSONWrapper(t *testing.T) {
	evalWrapper(t, `
import yyjson

payload = {
    "name": "Swalang",
    "count": 3,
    "active": True,
    "missing": None,
    "items": ["one", "two", "three"],
    "nested": {"answer": 42},
}

text = yyjson.dumps(payload)
assert "Swalang" in text
parsed = yyjson.loads(text)
assert parsed["name"] == "Swalang"
assert parsed["count"] == 3
assert parsed["active"] == True
assert parsed["missing"] == None
assert parsed["items"][2] == "three"
assert parsed["nested"]["answer"] == 42

assert yyjson.loads(yyjson.dumps([1, 2, 3])) == [1, 2, 3]
assert yyjson.loads("null") == None
assert yyjson.loads('{"x": 1}')["x"] == 1

try:
    yyjson.loads("this is not json")
    assert False
except yyjson.YYJSONError:
    pass
`)
}

func TestSQLiteWrapper(t *testing.T) {
	evalWrapper(t, `
import sqlite

db = sqlite.connect(":memory:")
cur = db.cursor()

cur.execute("CREATE TABLE scores (id INTEGER PRIMARY KEY, name TEXT, score REAL)")
cur.execute("INSERT INTO scores (name, score) VALUES (?, ?)", ("Amani", 95.5))
assert cur.lastrowid == 1
cur.execute("INSERT INTO scores (name, score) VALUES (?, ?)", ("Neema", 88))
cur.execute("INSERT INTO scores (name, score) VALUES (?, ?)", (None, 70))
assert cur.rowcount == 1

cur.execute("SELECT id, name, score FROM scores ORDER BY id")
row = cur.fetchone()
assert row[0] == 1
assert row[1] == "Amani"
assert row[2] == 95.5

rows = cur.fetchall()
assert len(rows) == 2
assert rows[0][1] == "Neema"
assert rows[1][1] == None

cur.execute("UPDATE scores SET score = ? WHERE name = ?", (99.0, "Amani"))
assert cur.rowcount == 1

cur.execute("SELECT name, score FROM scores WHERE score >= ? ORDER BY score DESC", (90.0,))
top = cur.fetchall()
assert len(top) == 1
assert top[0][0] == "Amani"
assert top[0][1] == 99.0

try:
    cur.execute("SELECT * FROM missing_table")
    assert False
except sqlite.Error:
    pass

cur.close()
db.close()
`)
}

func TestMbedTLSHashAndEncoding(t *testing.T) {
	evalWrapper(t, `
import mbedtls

assert mbedtls.sha256_hex(b"hello world") == "b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9"
assert mbedtls.sha512_hex(b"hello world") == "309ecc489c12d6eb4cc40f50c902f2b4d0ed77ee511a7c7a9bcd3ca86d4cd86f989dd35bc5ff499670da34255b45b0cfd830e81f605dcf7dc5542e93ae9cd76f"

h = mbedtls.sha256()
h.update(b"hello ")
h.update(b"world")
assert h.hexdigest() == "b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9"
h.free()

assert mbedtls.hmac_sha256_hex(b"secret-key", b"hello world") == "095d5a21fe6d0646db223fdf3de6436bb8dfb2fab0b51677ecf6441fcf5f2a67"

hm = mbedtls.hmac_sha256(b"secret-key")
hm.update(b"hello ")
hm.update(b"world")
assert hm.hexdigest() == "095d5a21fe6d0646db223fdf3de6436bb8dfb2fab0b51677ecf6441fcf5f2a67"
hm.free()

assert mbedtls.b64encode_str(b"Swalang") == "U3dhbGFuZw=="
assert mbedtls.b64decode_str("U3dhbGFuZw==") == b"Swalang"

rng = mbedtls.Random()
a = rng.read(16)
b = rng.read(16)
assert len(a) == 16
assert len(b) == 16
assert a != b
rng.free()
`)
}

func TestMbedTLSAES(t *testing.T) {
	evalWrapper(t, `
import mbedtls

key = b"0123456789abcdef"
iv = b"abcdefghijklmnop"
plain = b"0123456789abcdef"

cbc = mbedtls.AES_CBC(key)
ct = cbc.encrypt(iv, plain)
assert len(ct) == 16
assert cbc.decrypt(iv, ct) == plain
cbc.free()

gcm = mbedtls.AES_GCM(key)
ct2, tag = gcm.encrypt(iv, b"hello", aad=b"header")
assert len(ct2) == 5
assert len(tag) == 16
assert gcm.decrypt(iv, ct2, tag, aad=b"header") == b"hello"

try:
    gcm.decrypt(iv, ct2, b"\x00" * 16, aad=b"header")
    assert False
except mbedtls.MbedError:
    pass
gcm.free()
`)
}

func TestZlibWrapper(t *testing.T) {
	evalWrapper(t, `
import zlib

payload = b"Swalang compression round-trip " * 100
packed = zlib.compress(payload)
assert packed != payload
assert zlib.decompress(packed) == payload
assert zlib.decompress(zlib.compress(b"")) == b""
assert zlib.decompress(zlib.compress("hello")) == b"hello"
assert zlib.crc32(b"123456789") == 0xCBF43926

try:
    zlib.decompress(b"this is not zlib data")
    assert False
except zlib.ZlibError:
    pass
`)
}

func TestLZMAWrapper(t *testing.T) {
	evalWrapper(t, `
import lzma

payload = b"Swalang LZMA round-trip " * 100
packed = lzma.compress(payload)
assert packed != payload
assert lzma.decompress(packed) == payload
assert lzma.decompress(lzma.compress(b"")) == b""
assert lzma.decompress(lzma.compress("hello")) == b"hello"

try:
    lzma.decompress(b"this is not xz data")
    assert False
except lzma.LZMAError:
    pass
`)
}

func TestZstdWrapper(t *testing.T) {
	evalWrapper(t, `
import zstd

payload = b"Swalang Zstandard round-trip " * 100
packed = zstd.compress(payload)
assert packed != payload
assert zstd.decompress(packed) == payload
assert zstd.decompress(zstd.compress(b"")) == b""
assert zstd.decompress(zstd.compress("hello")) == b"hello"
assert zstd.compress_bound(100) > 0
assert zstd.is_error(0) == False

try:
    zstd.decompress(b"this is not zstd data")
    assert False
except zstd.ZstdError:
    pass

try:
    zstd.decompress(packed, max_size=10)
    assert False
except zstd.ZstdError:
    pass
`)
}

func TestMongooseWrapper(t *testing.T) {
	evalWrapper(t, `
import mongoose

assert mongoose.url_decode("hello%20world") == "hello world"
assert mongoose.url_decode("a+b") == "a b"
assert mongoose.url_decode("a+b", False) == "a+b"

manager = mongoose.Manager()
manager.poll(1)
manager.free()
`)
}

func buildTestInterpreter(t *testing.T, root string) string {
	t.Helper()

	goBin := filepath.Join(runtime.GOROOT(), "bin", "go")
	if _, err := os.Stat(goBin); err != nil {
		goBin = "go"
	}

	bin := filepath.Join(t.TempDir(), "swalang")
	cmd := exec.Command(goBin, "build", "-tags=en", "-o", bin, "./cmd/interpreter")
	cmd.Dir = root
	if out, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("could not build interpreter: %v\n%s", err, out)
	}
	return bin
}

func freePort(t *testing.T) int {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("could not reserve a port: %v", err)
	}
	defer listener.Close()
	return listener.Addr().(*net.TCPAddr).Port
}

func TestMongooseHTTPIntegration(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping subprocess HTTP test in short mode")
	}

	root := wrapperRoot(t)
	bin := buildTestInterpreter(t, root)
	port := freePort(t)

	serverCode := fmt.Sprintf(`
import mongoose

def handle_request(connection, event, request):
    if event != "HTTP_REQUEST":
        return None
    mongoose.http_reply(connection, 200, "Content-Type: text/plain\r\n", "pong")

manager = mongoose.Manager()
try:
    manager.http_listen("http://127.0.0.1:%d", handle_request)
    while True:
        manager.poll(50)
finally:
    manager.free()
`, port)

	clientCode := fmt.Sprintf(`
import mongoose

finished = False
body = ""

def handle_response(connection, event, response):
    global finished, body
    if event == "CONNECT":
        mongoose.send(connection, "GET /ping HTTP/1.0\r\nHost: localhost\r\n\r\n")
    elif event == "RESPONSE":
        body = response.body
        finished = True
    elif event == "ERROR":
        finished = True

manager = mongoose.Manager()
try:
    manager.http_connect("http://127.0.0.1:%d/ping", handle_response)
    while not finished:
        manager.poll(50)
finally:
    manager.free()

print(body)
`, port)

	tmp := t.TempDir()
	serverPath := filepath.Join(tmp, "server.py")
	clientPath := filepath.Join(tmp, "client.py")
	if err := os.WriteFile(serverPath, []byte(serverCode), 0o644); err != nil {
		t.Fatalf("could not write server script: %v", err)
	}
	if err := os.WriteFile(clientPath, []byte(clientCode), 0o644); err != nil {
		t.Fatalf("could not write client script: %v", err)
	}

	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	var serverOut bytes.Buffer
	server := exec.CommandContext(ctx, bin, serverPath)
	server.Dir = root
	server.Env = append(os.Environ(), "SWALANG_STDLIB_PATH="+filepath.Join(root, "stdlib"))
	server.Stdout = &serverOut
	server.Stderr = &serverOut
	if err := server.Start(); err != nil {
		t.Fatalf("could not start server: %v", err)
	}
	defer func() {
		cancel()
		_ = server.Wait()
	}()

	deadline := time.Now().Add(10 * time.Second)
	for {
		conn, err := net.DialTimeout("tcp", fmt.Sprintf("127.0.0.1:%d", port), 100*time.Millisecond)
		if err == nil {
			conn.Close()
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("server did not start listening: %s", serverOut.String())
		}
		time.Sleep(100 * time.Millisecond)
	}

	clientCtx, clientCancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer clientCancel()
	client := exec.CommandContext(clientCtx, bin, clientPath)
	client.Dir = root
	client.Env = append(os.Environ(), "SWALANG_STDLIB_PATH="+filepath.Join(root, "stdlib"))
	out, err := client.CombinedOutput()
	if err != nil {
		t.Fatalf("client failed: %v\n%s", err, out)
	}
	if !strings.Contains(string(out), "pong") {
		t.Fatalf("client did not receive the server body; output:\n%s", out)
	}
}
