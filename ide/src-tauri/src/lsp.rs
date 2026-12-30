//! Client for the bundled `swalang-lsp` language servers.
//!
//! One process runs per keyword set (`en`, `sw`); the server is the authority on
//! diagnostics, completion, hover, symbols, and formatting, so the IDE shows the
//! same answers as the VS Code extension and any other LSP client.

use std::collections::{HashMap, HashSet};
use std::io::{BufRead, BufReader, Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Child, ChildStdin, Command, Stdio};
use std::sync::mpsc::{channel, Receiver, RecvTimeoutError};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use serde_json::{json, Value};

/// Notifications the server pushes while a request is in flight or while idle.
pub type NotificationHandler = Arc<dyn Fn(&Value) + Send + Sync>;

pub const DEFAULT_TIMEOUT: Duration = Duration::from_secs(10);

pub struct Session {
    child: Child,
    stdin: ChildStdin,
    rx: Receiver<Value>,
    next_id: i64,
    timeout: Duration,
    diagnostics: Arc<Mutex<HashMap<String, Value>>>,
    binary: PathBuf,
    open: HashSet<PathBuf>,
}

impl Session {
    /// Starts the server and an initializes-handshake is expected from the caller.
    pub fn start(
        binary: &Path,
        workspace: Option<&Path>,
        on_notification: NotificationHandler,
    ) -> Result<Self, String> {
        crate::resources::ensure_executable(binary)
            .map_err(|err| format!("chmod {}: {err}", binary.display()))?;

        let mut command = Command::new(binary);
        command
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::null());
        if let Some(root) = workspace {
            command.current_dir(root);
        }
        if let Some(root) = binary
            .parent()
            .and_then(|path| path.parent())
            .and_then(|path| path.parent())
            .and_then(|path| path.parent())
        {
            for (key, value) in crate::resources::Resources::from_root(root).native_env() {
                command.env(key, value);
            }
        }
        crate::process::hide_console(&mut command);
        let mut child = command
            .spawn()
            .map_err(|err| format!("failed to start {}: {err}", binary.display()))?;

        let stdin = child.stdin.take().expect("stdin is piped");
        let stdout = child.stdout.take().expect("stdout is piped");
        let (tx, rx) = channel();

        std::thread::Builder::new()
            .name("swalang-lsp-reader".into())
            .spawn(move || {
                let mut reader = BufReader::new(stdout);
                while let Ok(Some(message)) = read_message(&mut reader) {
                    let is_response =
                        message.get("method").is_none() && message.get("id").is_some();
                    if is_response {
                        if tx.send(message).is_err() {
                            return;
                        }
                    } else {
                        on_notification(&message);
                    }
                }
            })
            .map_err(|err| format!("spawn reader thread: {err}"))?;

        Ok(Self {
            child,
            stdin,
            rx,
            next_id: 1,
            timeout: DEFAULT_TIMEOUT,
            diagnostics: Arc::new(Mutex::new(HashMap::new())),
            binary: binary.to_path_buf(),
            open: HashSet::new(),
        })
    }

    #[allow(dead_code)]
    pub fn binary(&self) -> &Path {
        &self.binary
    }

    #[allow(dead_code)]
    pub fn set_timeout(&mut self, timeout: Duration) {
        self.timeout = timeout;
    }

    /// Shared with the notification handler so the UI can pull the latest state
    /// for a document it just opened.
    pub fn diagnostics_store(&self) -> Arc<Mutex<HashMap<String, Value>>> {
        self.diagnostics.clone()
    }

    pub fn initialize(&mut self, workspace: Option<&Path>) -> Result<Value, String> {
        let root_uri = workspace.map(path_to_uri);
        let params = json!({
            "processId": std::process::id(),
            "clientInfo": { "name": "Swalang Studio", "version": env!("CARGO_PKG_VERSION") },
            "rootUri": root_uri,
            "workspaceFolders": root_uri.map(|uri| vec![json!({ "uri": uri, "name": "workspace" })]),
            "capabilities": {
                "textDocument": {
                    "synchronization": { "didSave": true },
                    "completion": {
                        "completionItem": {
                            "snippetSupport": false,
                            "documentationFormat": ["markdown", "plaintext"]
                        }
                    },
                    "hover": { "contentFormat": ["markdown", "plaintext"] },
                    "documentSymbol": { "hierarchicalDocumentSymbolSupport": true },
                    "publishDiagnostics": { "relatedInformation": true }
                },
                "workspace": { "symbol": {} }
            },
            "initializationOptions": {}
        });
        let result = self.request("initialize", params)?;
        self.notify("initialized", json!({}))?;
        Ok(result)
    }

    pub fn request(&mut self, method: &str, params: Value) -> Result<Value, String> {
        let id = self.next_id;
        self.next_id += 1;
        self.write(&json!({
            "jsonrpc": "2.0",
            "id": id,
            "method": method,
            "params": params,
        }))?;

        let deadline = Instant::now() + self.timeout;
        loop {
            let remaining = deadline.saturating_duration_since(Instant::now());
            if remaining.is_zero() {
                return Err(format!(
                    "the language server did not answer {method} within {:?}",
                    self.timeout
                ));
            }
            match self.rx.recv_timeout(remaining) {
                Ok(message) => {
                    if message.get("id").and_then(Value::as_i64) != Some(id) {
                        continue;
                    }
                    if let Some(error) = message.get("error") {
                        let text = error
                            .get("message")
                            .and_then(Value::as_str)
                            .unwrap_or("unknown error");
                        return Err(format!("{method}: {text}"));
                    }
                    return Ok(message.get("result").cloned().unwrap_or(Value::Null));
                }
                Err(RecvTimeoutError::Timeout) => continue,
                Err(RecvTimeoutError::Disconnected) => {
                    return Err(format!("{} exited during {method}", self.binary.display()))
                }
            }
        }
    }

    pub fn notify(&mut self, method: &str, params: Value) -> Result<(), String> {
        self.write(&json!({ "jsonrpc": "2.0", "method": method, "params": params }))
    }

    pub fn is_open(&self, path: &Path) -> bool {
        self.open.contains(path)
    }

    pub fn did_open(&mut self, path: &Path, text: &str, language_id: &str) -> Result<(), String> {
        self.open.insert(path.to_path_buf());
        let uri = path_to_uri(path);
        self.notify(
            "textDocument/didOpen",
            json!({
                "textDocument": {
                    "uri": uri,
                    "languageId": language_id,
                    "version": 1,
                    "text": text,
                }
            }),
        )
    }

    /// Swalang's server advertises incremental sync but also accepts a single
    /// full-document change, which keeps the editor side simple and correct.
    pub fn did_change(&mut self, path: &Path, text: &str, version: i64) -> Result<(), String> {
        let uri = path_to_uri(path);
        self.notify(
            "textDocument/didChange",
            json!({
                "textDocument": { "uri": uri, "version": version },
                "contentChanges": [{ "text": text }],
            }),
        )
    }

    pub fn did_close(&mut self, path: &Path) -> Result<(), String> {
        self.open.remove(path);
        let uri = path_to_uri(path);
        self.notify(
            "textDocument/didClose",
            json!({ "textDocument": { "uri": uri } }),
        )
    }

    pub fn shutdown(&mut self) -> Result<(), String> {
        let _ = self.request("shutdown", Value::Null);
        let _ = self.notify("exit", Value::Null);
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            match self.child.try_wait() {
                Ok(Some(_)) => return Ok(()),
                Ok(None) => std::thread::sleep(Duration::from_millis(20)),
                Err(_) => break,
            }
        }
        let _ = self.child.kill();
        let _ = self.child.wait();
        Ok(())
    }

    fn write(&mut self, message: &Value) -> Result<(), String> {
        let body = serde_json::to_vec(message).map_err(|err| format!("encode message: {err}"))?;
        let header = format!("Content-Length: {}\r\n\r\n", body.len());
        self.stdin
            .write_all(header.as_bytes())
            .and_then(|_| self.stdin.write_all(&body))
            .and_then(|_| self.stdin.flush())
            .map_err(|err| format!("write to {}: {err}", self.binary.display()))
    }
}

impl Drop for Session {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

fn read_message(
    reader: &mut BufReader<std::process::ChildStdout>,
) -> std::io::Result<Option<Value>> {
    let mut length: Option<usize> = None;
    loop {
        let mut line = String::new();
        let read = reader.read_line(&mut line)?;
        if read == 0 {
            return Ok(None);
        }
        let trimmed = line.trim_end_matches(['\r', '\n']);
        if trimmed.is_empty() {
            break;
        }
        if let Some((name, value)) = trimmed.split_once(':') {
            if name.trim().eq_ignore_ascii_case("content-length") {
                length = value.trim().parse::<usize>().ok();
            }
        }
    }
    let Some(length) = length else {
        return Ok(None);
    };
    let mut body = vec![0u8; length];
    reader.read_exact(&mut body)?;
    serde_json::from_slice(&body)
        .map(Some)
        .map_err(|err| std::io::Error::new(std::io::ErrorKind::InvalidData, err))
}

/// `file:///home/me/a b.py` style URI for the server.
///
/// Windows paths become `file:///C:/...`, and UNC paths become
/// `file://server/share`, as required by LSP clients and servers.
pub fn path_to_uri(path: &Path) -> String {
    let text = path.to_string_lossy().replace('\\', "/");
    let mut uri = String::from("file://");
    if let Some(unc) = text.strip_prefix("//") {
        uri.push_str(unc);
    } else if text.starts_with('/') {
        uri.push_str(&text);
    } else {
        uri.push('/');
        uri.push_str(&text);
    }
    let mut encoded = String::with_capacity(uri.len());
    for byte in uri.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'.' | b'_' | b'~' | b'/' | b':' => {
                encoded.push(byte as char)
            }
            _ => encoded.push_str(&format!("%{byte:02X}")),
        }
    }
    encoded
}

/// Inverse of [`path_to_uri`] for the documents the server reports back.
#[allow(dead_code)]
pub fn uri_to_path(uri: &str) -> Option<PathBuf> {
    let rest = uri.strip_prefix("file://")?;
    let mut bytes = Vec::with_capacity(rest.len());
    let raw = rest.as_bytes();
    let mut index = 0;
    while index < raw.len() {
        if raw[index] == b'%' && index + 2 < raw.len() {
            let hex = std::str::from_utf8(&raw[index + 1..index + 3]).ok()?;
            bytes.push(u8::from_str_radix(hex, 16).ok()?);
            index += 3;
        } else {
            bytes.push(raw[index]);
            index += 1;
        }
    }
    let decoded = String::from_utf8(bytes).ok()?;

    #[cfg(windows)]
    {
        let mut path = decoded.replace('/', "\\");
        if path.starts_with('\\') && path.as_bytes().get(2) == Some(&b':') {
            path.remove(0);
        } else if !path.starts_with('\\') {
            // `file://server/share` names a UNC path.
            path.insert_str(0, "\\\\");
        }
        Some(PathBuf::from(path))
    }
    #[cfg(not(windows))]
    {
        Some(PathBuf::from(decoded))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[cfg(unix)]
    #[test]
    fn unix_uris_round_trip_including_spaces() {
        let path = Path::new("/tmp/Swalang Studio/a b.py");
        let uri = path_to_uri(path);
        assert_eq!(uri, "file:///tmp/Swalang%20Studio/a%20b.py");
        assert_eq!(uri_to_path(&uri).as_deref(), Some(path));
    }

    #[cfg(windows)]
    #[test]
    fn windows_drive_uris_round_trip_including_spaces() {
        let path = Path::new(r"C:\Users\Swalang Studio\a b.py");
        let uri = path_to_uri(path);
        assert_eq!(uri, "file:///C:/Users/Swalang%20Studio/a%20b.py");
        assert_eq!(uri_to_path(&uri).as_deref(), Some(path));
    }

    #[cfg(windows)]
    #[test]
    fn windows_unc_paths_use_a_server_authority() {
        let path = Path::new(r"\\server\share\a b.py");
        let uri = path_to_uri(path);
        assert_eq!(uri, "file://server/share/a%20b.py");
        assert_eq!(uri_to_path(&uri).as_deref(), Some(path));
    }

    #[test]
    fn relative_paths_get_a_leading_slash() {
        assert_eq!(path_to_uri(Path::new("a.py")), "file:///a.py");
    }

    #[test]
    fn rejects_non_file_uris() {
        assert!(uri_to_path("https://example.com/a.py").is_none());
    }
}
