//! Drives the real `swalang-lsp` binaries through the IDE's client.
//!
//! These cover the contract the editor depends on: the server starts, answers
//! the handshake, publishes diagnostics for a document the IDE opened, and
//! returns completions, hovers, and symbols in the shapes Monaco consumes.

use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use serde_json::{json, Value};
use swalang_studio_lib::lsp::{path_to_uri, NotificationHandler, Session};

const BIN: &str = if cfg!(windows) { "swalang-lsp.exe" } else { "swalang-lsp" };

fn bundle_root() -> Option<PathBuf> {
    if let Some(dir) = std::env::var_os("SWALANG_IDE_RESOURCES") {
        let dir = PathBuf::from(dir);
        return dir.join("runtime").is_dir().then_some(dir);
    }
    let local = Path::new(env!("CARGO_MANIFEST_DIR")).join("resources");
    local.join("runtime").is_dir().then_some(local)
}

fn lsp_binary(language: &str) -> Option<PathBuf> {
    let root = match bundle_root() {
        Some(root) => root,
        None => {
            if std::env::var("SWALANG_REQUIRE_RUNTIMES").ok().as_deref() == Some("1") {
                panic!("runtime bundle missing: run `npm run resources`");
            }
            eprintln!("note: skipping, LSP bundle not built (run `npm run resources`)");
            return None;
        }
    };
    let path = root.join("runtime").join(language).join("lsp").join(BIN);
    path.is_file().then_some(path)
}

fn temp_dir(name: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("swalang-ide-lsp-{name}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir
}

struct Harness {
    session: Session,
    notifications: Arc<Mutex<Vec<Value>>>,
}

impl Harness {
    fn start(language: &str, workspace: &Path) -> Option<Self> {
        let binary = lsp_binary(language)?;
        let notifications = Arc::new(Mutex::new(Vec::new()));
        let sink = notifications.clone();
        let handler: NotificationHandler = Arc::new(move |message: &Value| {
            sink.lock().unwrap().push(message.clone());
        });
        let mut session = Session::start(&binary, Some(workspace), handler).ok()?;
        session.initialize(Some(workspace)).expect("initialize handshake");
        Some(Self { session, notifications })
    }

    fn wait_for_diagnostics(&self, uri: &str) -> Value {
        let deadline = Instant::now() + Duration::from_secs(10);
        loop {
            {
                let seen = self.notifications.lock().unwrap();
                for message in seen.iter() {
                    if message.get("method").and_then(Value::as_str)
                        != Some("textDocument/publishDiagnostics")
                    {
                        continue;
                    }
                    let params = message.get("params").cloned().unwrap_or(Value::Null);
                    if params.get("uri").and_then(Value::as_str) == Some(uri) {
                        return params;
                    }
                }
            }
            if Instant::now() > deadline {
                panic!("no diagnostics published for {uri}");
            }
            std::thread::sleep(Duration::from_millis(25));
        }
    }
}

#[test]
fn server_publishes_diagnostics_for_an_opened_document() {
    let dir = temp_dir("diagnostics");
    let path = dir.join("broken.py");
    // `ifer` is not a keyword, so the parser reports a syntax error.
    std::fs::write(&path, "x = 1\nifer x > 0:\n    print(x)\n").unwrap();

    let Some(mut harness) = Harness::start("en", &dir) else {
        return;
    };

    harness
        .session
        .did_open(&path, &std::fs::read_to_string(&path).unwrap(), "swalang")
        .unwrap();

    let params = harness.wait_for_diagnostics(&path_to_uri(&path));
    let diagnostics = params["diagnostics"].as_array().expect("diagnostics array");
    assert!(!diagnostics.is_empty(), "expected a syntax error: {params}");
    let first = &diagnostics[0];
    assert_eq!(first["severity"], 1, "errors are severity 1: {first}");
    assert_eq!(first["source"], "swalang");
    assert!(
        first["range"]["start"]["line"].as_u64() == Some(1),
        "the error points at line 1: {first}"
    );

    // Editing the file clears the diagnostics again.
    harness
        .session
        .did_change(&path, "x = 1\nif x > 0:\n    print(x)\n", 2)
        .unwrap();
    let deadline = Instant::now() + Duration::from_secs(10);
    let mut cleared = false;
    while Instant::now() < deadline && !cleared {
        std::thread::sleep(Duration::from_millis(25));
        let seen = harness.notifications.lock().unwrap();
        cleared = seen.iter().rev().take(3).any(|message| {
            message.get("params").is_some_and(|params| {
                params["uri"] == path_to_uri(&path) && params["diagnostics"] == json!([])
            })
        });
    }
    assert!(cleared, "fixing the file should publish an empty diagnostic list");

    let _ = harness.session.shutdown();
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn completion_hover_and_symbols_come_from_the_server() {
    let dir = temp_dir("requests");
    let path = dir.join("app.py");
    let source = "def greet(name):\n    return name\n\nvalue = greet(\"a\")\nprint(value)\n";
    std::fs::write(&path, source).unwrap();

    let Some(mut harness) = Harness::start("en", &dir) else {
        return;
    };
    harness.session.did_open(&path, source, "swalang").unwrap();
    let uri = path_to_uri(&path);

    let completion = harness
        .session
        .request(
            "textDocument/completion",
            json!({ "textDocument": { "uri": uri }, "position": { "line": 4, "character": 0 } }),
        )
        .expect("completion request");
    let items = completion
        .get("items")
        .and_then(Value::as_array)
        .cloned()
        .or_else(|| completion.as_array().cloned())
        .expect("completion items");
    assert!(!items.is_empty(), "expected completion items");
    assert!(
        items.iter().any(|item| item["label"] == "print"),
        "builtins are offered: {:?}",
        &items[..items.len().min(8)]
    );

    let hover = harness
        .session
        .request(
            "textDocument/hover",
            json!({ "textDocument": { "uri": uri }, "position": { "line": 4, "character": 1 } }),
        )
        .expect("hover request");
    let text = hover["contents"]["value"]
        .as_str()
        .or_else(|| hover["contents"].as_str())
        .unwrap_or_default()
        .to_string();
    assert!(text.contains("print"), "hover describes print: {hover}");

    let symbols = harness
        .session
        .request("textDocument/documentSymbol", json!({ "textDocument": { "uri": uri } }))
        .expect("documentSymbol request");
    let symbols = symbols.as_array().cloned().unwrap_or_default();
    assert!(
        symbols.iter().any(|symbol| symbol["name"] == "greet"),
        "symbols include the function: {symbols:?}"
    );

    let definition = harness
        .session
        .request(
            "textDocument/definition",
            json!({ "textDocument": { "uri": uri }, "position": { "line": 3, "character": 9 } }),
        )
        .expect("definition request");
    assert!(
        !definition.is_null(),
        "jumping to the definition of greet returns a location: {definition}"
    );

    let formatted = harness
        .session
        .request(
            "textDocument/formatting",
            json!({
                "textDocument": { "uri": uri },
                "options": { "tabSize": 4, "insertSpaces": true }
            }),
        )
        .expect("formatting request");
    assert!(
        formatted.is_null() || formatted.is_array(),
        "formatting returns TextEdits or null: {formatted}"
    );

    let _ = harness.session.shutdown();
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn swahili_server_uses_the_swahili_keywords() {
    let dir = temp_dir("swahili");
    let path = dir.join("habari.py");
    // English `print` is not a builtin in the Swahili build.
    std::fs::write(&path, "x = 1\nprint(x)\n").unwrap();

    let Some(mut harness) = Harness::start("sw", &dir) else {
        return;
    };
    let source = "x = 1\nprint(x)\n";
    harness.session.did_open(&path, source, "swalang").unwrap();
    let params = harness.wait_for_diagnostics(&path_to_uri(&path));
    let messages = params["diagnostics"]
        .as_array()
        .map(|items| {
            items
                .iter()
                .filter_map(|item| item["message"].as_str())
                .collect::<Vec<_>>()
                .join(" | ")
        })
        .unwrap_or_default();
    assert!(
        !params["diagnostics"].as_array().map(Vec::is_empty).unwrap_or(true),
        "the Swahili server should flag `print`: {params}"
    );
    assert!(
        messages.to_lowercase().contains("print") || messages.to_lowercase().contains("undefined"),
        "the message names the offending symbol: {messages}"
    );

    // The Swahili spelling of print is accepted.
    harness.session.did_change(&path, "x = 1\nandika(x)\n", 2).unwrap();
    let deadline = Instant::now() + Duration::from_secs(10);
    let mut clean = false;
    while Instant::now() < deadline && !clean {
        std::thread::sleep(Duration::from_millis(25));
        let seen = harness.notifications.lock().unwrap();
        clean = seen.iter().rev().take(3).any(|message| {
            message.get("params").is_some_and(|params| {
                params["uri"] == path_to_uri(&path) && params["diagnostics"] == json!([])
            })
        });
    }
    assert!(clean, "andika() should analyse cleanly");

    let _ = harness.session.shutdown();
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn closing_a_document_keeps_the_server_usable() {
    let dir = temp_dir("lifecycle");
    let path = dir.join("a.py");
    std::fs::write(&path, "print(1)\n").unwrap();

    let Some(mut harness) = Harness::start("en", &dir) else {
        return;
    };
    harness.session.did_open(&path, "print(1)\n", "swalang").unwrap();
    harness.session.did_close(&path).unwrap();

    let again = harness
        .session
        .request(
            "textDocument/documentSymbol",
            json!({ "textDocument": { "uri": path_to_uri(&path) } }),
        )
        .expect("server still answers after didClose");
    assert!(again.is_null() || again.is_array(), "unexpected result: {again}");

    // Reopening the same path must be treated as a fresh open, not a change.
    harness.session.did_open(&path, "print(2)\n", "swalang").unwrap();
    assert!(harness.session.is_open(&path));

    let _ = harness.session.shutdown();
    let _ = std::fs::remove_dir_all(&dir);
}
