//! Spawns the bundled Swalang runtime and streams its output to the UI.

use std::path::PathBuf;
use std::sync::Arc;
use std::sync::Mutex as StdMutex;
use std::time::{Duration, Instant};

use serde::{Deserialize, Serialize};
use tauri::ipc::Channel;
use tauri::{AppHandle, Manager, State};
use tokio::io::{AsyncReadExt, AsyncWriteExt};

use crate::resources;

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RunRequest {
    pub language: String,
    pub engine: String,
    /// Absolute path of the script. Relative imports resolve against this
    /// file's directory, exactly like the `swalang` CLI.
    pub path: String,
    /// When set, the source is written to a temporary sibling file and run
    /// from there, so unsaved editor buffers execute their current contents.
    pub source: Option<String>,
    pub stdin: Option<String>,
    pub args: Option<Vec<String>>,
    /// 0 or None means "no limit".
    pub timeout_ms: Option<u64>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(tag = "kind", rename_all = "camelCase")]
pub enum RunEvent {
    Started { pid: Option<u32>, script: String },
    Stdout { chunk: String },
    Stderr { chunk: String },
    Exit {
        code: Option<i32>,
        duration_ms: u64,
        timed_out: bool,
    },
    Failed { message: String },
}

#[derive(Default)]
pub struct RunState {
    active: StdMutex<Option<Active>>,
}

struct Active {
    id: String,
    child: Arc<tokio::sync::Mutex<tokio::process::Child>>,
}

/// Incremental UTF-8 decoder. Child output arrives in arbitrary byte chunks
/// that may split a multi-byte character; decoding each chunk independently
/// would corrupt non-ASCII text.
#[derive(Default)]
pub struct Utf8Stream {
    pending: Vec<u8>,
}

impl Utf8Stream {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn push(&mut self, bytes: &[u8]) -> String {
        self.pending.extend_from_slice(bytes);
        let mut out = String::new();
        loop {
            match std::str::from_utf8(&self.pending) {
                Ok(text) => {
                    out.push_str(text);
                    self.pending.clear();
                    break;
                }
                Err(err) => {
                    let valid = err.valid_up_to();
                    // SAFETY: `valid_up_to` guarantees this prefix is UTF-8.
                    out.push_str(std::str::from_utf8(&self.pending[..valid]).unwrap());
                    match err.error_len() {
                        Some(bad) => {
                            out.push('\u{FFFD}');
                            self.pending.drain(..valid + bad);
                        }
                        // Incomplete trailing sequence: keep it for the next read.
                        None => {
                            self.pending.drain(..valid);
                            break;
                        }
                    }
                }
            }
        }
        out
    }

    /// Flushes the tail; an incomplete sequence at EOF becomes U+FFFD.
    pub fn finish(&mut self) -> String {
        let tail = String::from_utf8_lossy(&self.pending).into_owned();
        self.pending.clear();
        tail
    }
}

#[tauri::command]
pub async fn run_program(
    app: AppHandle,
    bundle: State<'_, resources::Resources>,
    state: State<'_, RunState>,
    request: RunRequest,
    on_event: Channel<RunEvent>,
) -> Result<String, String> {
    let binary = bundle.binary(&request.language, &request.engine)?;
    if !binary.is_file() {
        return Err(format!(
            "{} is not bundled. Rebuild the bundle with `npm run resources`.",
            binary.display()
        ));
    }
    resources::ensure_executable(&binary).map_err(|e| format!("chmod {}: {e}", binary.display()))?;

    let logical = PathBuf::from(&request.path);
    let script = match request.source {
        Some(source) => {
            let dir = logical
                .parent()
                .map(|p| p.to_path_buf())
                .filter(|p| p.is_dir())
                .unwrap_or_else(std::env::temp_dir);
            let id = next_id();
            let temp = dir.join(format!(".swalang-studio-{id}.py"));
            std::fs::write(&temp, source).map_err(|e| format!("write {}: {e}", temp.display()))?;
            temp
        }
        None => {
            if !logical.is_file() {
                return Err(format!("script not found: {}", logical.display()));
            }
            logical.clone()
        }
    };
    let temp_file = (script != logical).then(|| script.clone());

    let mut command = tokio::process::Command::new(&binary);
    command.arg(&script);
    for arg in request.args.unwrap_or_default() {
        command.arg(arg);
    }
    command.current_dir(script.parent().unwrap_or(std::path::Path::new(".")));
    command.env("SWALANG_STDLIB_PATH", bundle.stdlib_for(&request.language));
    for (key, value) in bundle.native_env() {
        command.env(key, value);
    }
    command.stdin(std::process::Stdio::piped());
    command.stdout(std::process::Stdio::piped());
    command.stderr(std::process::Stdio::piped());
    command.kill_on_drop(true);
    crate::process::hide_console_tokio(&mut command);

    let mut child = command
        .spawn()
        .map_err(|e| format!("failed to start {}: {e}", binary.display()))?;
    let pid = child.id();
    let stdout = child.stdout.take();
    let stderr = child.stderr.take();
    let stdin = child.stdin.take();

    let id = next_id();
    let child = Arc::new(tokio::sync::Mutex::new(child));
    {
        let mut active = state.active.lock().unwrap_or_else(|poison| poison.into_inner());
        if active.is_some() {
            let _ = child.try_lock().map(|mut c| c.start_kill());
            return Err("A program is already running. Stop it first.".into());
        }
        *active = Some(Active {
            id: id.clone(),
            child: child.clone(),
        });
    }

    if let Some(mut pipe) = stdin {
        match request.stdin {
            Some(text) => {
                tauri::async_runtime::spawn(async move {
                    let _ = pipe.write_all(text.as_bytes()).await;
                    let _ = pipe.flush().await;
                    // dropping closes the pipe so `input()` sees EOF
                });
            }
            None => drop(pipe),
        }
    }

    let _ = on_event.send(RunEvent::Started {
        pid,
        script: logical.display().to_string(),
    });

    if let Some(out) = stdout {
        let chan = on_event.clone();
        tauri::async_runtime::spawn(async move { pump(out, chan, false).await });
    }
    if let Some(err) = stderr {
        let chan = on_event.clone();
        tauri::async_runtime::spawn(async move { pump(err, chan, true).await });
    }

    let started = Instant::now();
    let timeout = Duration::from_millis(request.timeout_ms.unwrap_or(0));
    let watch_app = app.clone();
    let watch_id = id.clone();
    tauri::async_runtime::spawn(async move {
        let mut timed_out = false;
        let status = loop {
            tokio::time::sleep(Duration::from_millis(50)).await;
            let mut guard = child.lock().await;
            match guard.try_wait() {
                Ok(Some(status)) => break Some(status),
                Ok(None) => {}
                Err(err) => {
                    let _ = on_event.send(RunEvent::Failed {
                        message: format!("waiting for the runtime failed: {err}"),
                    });
                    break None;
                }
            }
            drop(guard);
            if !timeout.is_zero() && started.elapsed() >= timeout && !timed_out {
                timed_out = true;
                let mut guard = child.lock().await;
                let _ = guard.start_kill();
            }
        };

        let finish = |app: &AppHandle| {
            if let Some(temp) = temp_file {
                let _ = std::fs::remove_file(temp);
            }
            let state = app.state::<RunState>();
            let mut active = state.active.lock().unwrap_or_else(|poison| poison.into_inner());
            if active.as_ref().is_some_and(|a| a.id == watch_id) {
                *active = None;
            }
        };

        if let Some(status) = status {
            let _ = on_event.send(RunEvent::Exit {
                code: status.code(),
                duration_ms: started.elapsed().as_millis() as u64,
                timed_out,
            });
        }
        finish(&watch_app);
    });

    Ok(id)
}

#[tauri::command]
pub async fn stop_program(state: State<'_, RunState>) -> Result<bool, String> {
    let child = state
        .active
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .as_ref()
        .map(|active| active.child.clone());
    match child {
        Some(child) => {
            let mut guard = child.lock().await;
            guard.start_kill().map_err(|e| e.to_string())?;
            Ok(true)
        }
        None => Ok(false),
    }
}

#[tauri::command]
pub fn is_running(state: State<'_, RunState>) -> bool {
    state
        .active
        .lock()
        .map(|active| active.is_some())
        .unwrap_or(false)
}

async fn pump<R>(mut reader: R, chan: Channel<RunEvent>, stderr: bool)
where
    R: AsyncReadExt + Unpin,
{
    let emit = |chunk: String| {
        if chunk.is_empty() {
            return;
        }
        let event = if stderr {
            RunEvent::Stderr { chunk }
        } else {
            RunEvent::Stdout { chunk }
        };
        let _ = chan.send(event);
    };
    let mut decoder = Utf8Stream::new();
    let mut buf = [0u8; 8192];
    loop {
        match reader.read(&mut buf).await {
            Ok(0) => break,
            Ok(n) => emit(decoder.push(&buf[..n])),
            Err(_) => break,
        }
    }
    emit(decoder.finish());
}

fn next_id() -> String {
    use std::sync::atomic::{AtomicU64, Ordering};
    static COUNTER: AtomicU64 = AtomicU64::new(0);
    let n = COUNTER.fetch_add(1, Ordering::Relaxed);
    format!("{}-{}", std::process::id(), n)
}

#[cfg(test)]
mod tests {
    use super::Utf8Stream;

    #[test]
    fn decodes_multibyte_split_across_chunks() {
        // "Habari, duniani! 🙂" with the emoji split in the middle.
        let text = "Habari 🙂";
        let bytes = text.as_bytes();
        let split = bytes.len() - 2;
        let mut stream = Utf8Stream::new();
        let first = stream.push(&bytes[..split]);
        let second = stream.push(&bytes[split..]);
        assert_eq!(format!("{first}{second}"), text);
        assert!(stream.finish().is_empty());
    }

    #[test]
    fn replaces_invalid_bytes_instead_of_stalling() {
        let mut stream = Utf8Stream::new();
        let out = stream.push(&[0x61, 0xFF, 0x62]);
        assert_eq!(out, "a\u{FFFD}b");
    }

    #[test]
    fn flushes_incomplete_tail_at_eof() {
        let mut stream = Utf8Stream::new();
        let partial = &"é".as_bytes()[0..1];
        assert_eq!(stream.push(partial), "");
        assert!(!stream.finish().is_empty());
    }
}
