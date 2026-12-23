//! Tauri commands that keep one `swalang-lsp` process per keyword set alive and
//! forward its answers to the Monaco editor.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};

use serde::Serialize;
use serde_json::Value;
use tauri::{AppHandle, Emitter, State};

use crate::lsp::{path_to_uri, Session};
use crate::resources::Resources;

/// Pushed whenever the server re-analyses a document.
pub const DIAGNOSTICS_EVENT: &str = "lsp:diagnostics";

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ServerStatus {
    pub language: String,
    pub running: bool,
    pub error: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LspStatus {
    pub servers: Vec<ServerStatus>,
    pub workspace: Option<String>,
}

#[derive(Default)]
pub struct LspState {
    sessions: Arc<Mutex<HashMap<String, Arc<Mutex<Session>>>>>,
    errors: Arc<Mutex<HashMap<String, String>>>,
    workspace: Arc<Mutex<Option<PathBuf>>>,
    versions: Arc<Mutex<HashMap<PathBuf, i64>>>,
}

impl LspState {
    fn session(&self, language: &str) -> Option<Arc<Mutex<Session>>> {
        self.sessions
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .get(language)
            .cloned()
    }

    fn set_error(&self, language: &str, message: Option<String>) {
        let mut errors = self.errors.lock().unwrap_or_else(|poison| poison.into_inner());
        match message {
            Some(text) => errors.insert(language.to_string(), text),
            None => errors.remove(language),
        };
    }

    fn next_version(&self, path: &Path) -> i64 {
        let mut versions = self.versions.lock().unwrap_or_else(|poison| poison.into_inner());
        let version = versions.entry(path.to_path_buf()).or_insert(0);
        *version += 1;
        *version
    }

    fn stop(&self, language: &str) {
        let session = self
            .sessions
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .remove(language);
        if let Some(session) = session {
            let mut guard = session.lock().unwrap_or_else(|poison| poison.into_inner());
            let _ = guard.shutdown();
        }
    }

    fn stop_all(&self) {
        let languages: Vec<String> = self
            .sessions
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .keys()
            .cloned()
            .collect();
        for language in languages {
            self.stop(&language);
        }
    }
}

/// Starts the server for `language` if it is not running yet.
fn ensure_session(
    app: &AppHandle,
    bundle: &Resources,
    state: &LspState,
    language: &str,
) -> Result<Arc<Mutex<Session>>, String> {
    if let Some(session) = state.session(language) {
        return Ok(session);
    }

    let binary = bundle.lsp_binary(language)?;
    if !binary.is_file() {
        let message = format!(
            "{} is not bundled. Rebuild with `npm run resources`.",
            binary.display()
        );
        state.set_error(language, Some(message.clone()));
        return Err(message);
    }

    let workspace = state
        .workspace
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .clone();

    let handle = app.clone();
    let handler: crate::lsp::NotificationHandler = Arc::new(move |message: &Value| {
        let method = message.get("method").and_then(Value::as_str).unwrap_or_default();
        if method == "textDocument/publishDiagnostics" {
            if let Some(params) = message.get("params") {
                let _ = handle.emit(DIAGNOSTICS_EVENT, params.clone());
            }
        }
    });

    let mut session = Session::start(&binary, workspace.as_deref(), handler)?;
    session.initialize(workspace.as_deref())?;
    let session = Arc::new(Mutex::new(session));
    state
        .sessions
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .insert(language.to_string(), session.clone());
    state.set_error(language, None);
    Ok(session)
}

#[tauri::command]
pub fn lsp_status(state: State<'_, LspState>) -> LspStatus {
    let sessions = state
        .sessions
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .keys()
        .cloned()
        .collect::<Vec<_>>();
    let errors = state
        .errors
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .clone();
    let workspace = state
        .workspace
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .clone();
    LspStatus {
        servers: ["en", "sw"]
            .into_iter()
            .map(|language| ServerStatus {
                language: language.to_string(),
                running: sessions.iter().any(|running| running == language),
                error: errors.get(language).cloned(),
            })
            .collect(),
        workspace: workspace.map(|path| path.display().to_string()),
    }
}

/// Points the servers at a project folder. Running servers are restarted, since
/// the workspace is part of the LSP handshake.
#[tauri::command]
pub fn lsp_set_workspace(state: State<'_, LspState>, root: Option<String>) -> Result<(), String> {
    let next = root.map(PathBuf::from);
    {
        let mut workspace = state
            .workspace
            .lock()
            .unwrap_or_else(|poison| poison.into_inner());
        if *workspace == next {
            return Ok(());
        }
        *workspace = next;
    }
    state.stop_all();
    Ok(())
}

#[tauri::command]
pub async fn lsp_open(
    app: AppHandle,
    bundle: State<'_, Resources>,
    state: State<'_, LspState>,
    language: String,
    path: String,
    text: String,
) -> Result<(), String> {
    let session = ensure_session(&app, &bundle, &state, &language)?;
    let version = state.next_version(Path::new(&path));
    tauri::async_runtime::spawn_blocking(move || {
        let mut guard = session
            .lock()
            .map_err(|_| "language server lock poisoned".to_string())?;
        if guard.is_open(Path::new(&path)) {
            guard.did_change(Path::new(&path), &text, version)
        } else {
            guard.did_open(Path::new(&path), &text, "swalang")
        }
    })
    .await
    .map_err(|err| format!("language server task failed: {err}"))?
}

#[tauri::command]
pub async fn lsp_change(
    app: AppHandle,
    bundle: State<'_, Resources>,
    state: State<'_, LspState>,
    language: String,
    path: String,
    text: String,
) -> Result<(), String> {
    let session = ensure_session(&app, &bundle, &state, &language)?;
    let version = state.next_version(Path::new(&path));
    tauri::async_runtime::spawn_blocking(move || {
        let mut guard = session
            .lock()
            .map_err(|_| "language server lock poisoned".to_string())?;
        if guard.is_open(Path::new(&path)) {
            guard.did_change(Path::new(&path), &text, version)
        } else {
            guard.did_open(Path::new(&path), &text, "swalang")
        }
    })
    .await
    .map_err(|err| format!("language server task failed: {err}"))?
}

#[tauri::command]
pub async fn lsp_close(state: State<'_, LspState>, language: String, path: String) -> Result<(), String> {
    let Some(session) = state.session(&language) else {
        return Ok(());
    };
    tauri::async_runtime::spawn_blocking(move || {
        let mut guard = session
            .lock()
            .map_err(|_| "language server lock poisoned".to_string())?;
        if guard.is_open(Path::new(&path)) {
            guard.did_close(Path::new(&path))?;
        }
        Ok(())
    })
    .await
    .map_err(|err| format!("language server task failed: {err}"))?
}

/// Generic passthrough for `textDocument/*` requests (completion, hover,
/// definition, rename, formatting, symbols).
#[tauri::command]
pub async fn lsp_request(
    app: AppHandle,
    bundle: State<'_, Resources>,
    state: State<'_, LspState>,
    language: String,
    method: String,
    params: Value,
) -> Result<Value, String> {
    let session = ensure_session(&app, &bundle, &state, &language)?;
    let started = std::time::Instant::now();
    let result = tauri::async_runtime::spawn_blocking(move || {
        let mut guard = session
            .lock()
            .map_err(|_| "language server lock poisoned".to_string())?;
        guard.request(&method, params)
    })
    .await
    .map_err(|err| format!("language server task failed: {err}"))?;
    if let Err(err) = &result {
        eprintln!("swalang-lsp: request failed after {:?}: {err}", started.elapsed());
    }
    result
}

/// Latest diagnostics for a document, for editors that open after the push.
#[tauri::command]
pub async fn lsp_diagnostics(
    state: State<'_, LspState>,
    language: String,
    path: String,
) -> Result<Value, String> {
    let Some(session) = state.session(&language) else {
        return Ok(Value::Null);
    };
    let uri = path_to_uri(Path::new(&path));
    tauri::async_runtime::spawn_blocking(move || {
        let guard = session
            .lock()
            .map_err(|_| "language server lock poisoned".to_string())?;
        let store = guard.diagnostics_store();
        let store = store.lock().unwrap_or_else(|poison| poison.into_inner());
        Ok(store.get(&uri).cloned().unwrap_or(Value::Null))
    })
    .await
    .map_err(|err| format!("language server task failed: {err}"))?
}

#[tauri::command]
pub fn lsp_restart(state: State<'_, LspState>, language: String) -> Result<(), String> {
    state.stop(&language);
    Ok(())
}

/// Diagnostics helper used by tests and by `lsp_diagnostics`: the wire format is
/// `{ uri, version, diagnostics: [...] }`.
#[allow(dead_code)]
pub fn diagnostics_for(payload: &Value, uri: &str) -> Vec<Value> {
    if payload.get("uri").and_then(Value::as_str) != Some(uri) {
        return Vec::new();
    }
    payload
        .get("diagnostics")
        .and_then(Value::as_array)
        .cloned()
        .unwrap_or_default()
}
