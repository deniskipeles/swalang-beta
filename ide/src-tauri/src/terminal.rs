//! Integrated terminal: a real PTY running the user's shell inside the project.

use std::collections::HashMap;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use portable_pty::{native_pty_system, Child, CommandBuilder, MasterPty, PtySize};
use serde::{Deserialize, Serialize};
use tauri::ipc::Channel;
use tauri::State;

use crate::runner::Utf8Stream;

#[derive(Debug, Clone, Serialize)]
#[serde(tag = "kind", rename_all = "camelCase")]
pub enum TerminalEvent {
    Started { shell: String, cwd: String },
    Data { data: String },
    Exit { code: Option<i32> },
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalOptions {
    pub cols: u16,
    pub rows: u16,
    pub cwd: Option<String>,
}

type SharedChild = Arc<Mutex<Option<Box<dyn Child + Send + Sync>>>>;

pub struct TerminalHandle {
    master: Box<dyn MasterPty + Send>,
    writer: Box<dyn Write + Send>,
    child: SharedChild,
}

impl TerminalHandle {
    pub fn write(&mut self, data: &str) -> Result<(), String> {
        self.writer
            .write_all(data.as_bytes())
            .and_then(|_| self.writer.flush())
            .map_err(|err| format!("write to terminal: {err}"))
    }

    pub fn resize(&self, cols: u16, rows: u16) -> Result<(), String> {
        self.master
            .resize(PtySize {
                rows: rows.max(2),
                cols: cols.max(20),
                pixel_width: 0,
                pixel_height: 0,
            })
            .map_err(|err| format!("resize terminal: {err}"))
    }

    /// Kills the shell if it is still running and reaps it.
    pub fn close(&self) -> Result<(), String> {
        let child = self
            .child
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .take();
        if let Some(mut child) = child {
            let _ = child.kill();
            let _ = child.wait();
        }
        Ok(())
    }
}

#[derive(Default)]
pub struct TerminalState {
    active: Arc<Mutex<HashMap<u64, Arc<Mutex<TerminalHandle>>>>>,
    counter: AtomicU64,
}

impl TerminalState {
    fn next_id(&self) -> u64 {
        self.counter.fetch_add(1, Ordering::Relaxed) + 1
    }

    fn take(&self, id: u64) -> Option<Arc<Mutex<TerminalHandle>>> {
        self.active
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .remove(&id)
    }

    fn get(&self, id: u64) -> Option<Arc<Mutex<TerminalHandle>>> {
        self.active
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .get(&id)
            .cloned()
    }
}

fn default_shell() -> (String, Vec<String>) {
    if cfg!(windows) {
        let shell = std::env::var("SWALANG_STUDIO_SHELL")
            .or_else(|_| std::env::var("COMSPEC"))
            .unwrap_or_else(|_| "powershell.exe".into());
        let lower = shell.to_ascii_lowercase();
        let args = if lower.ends_with("cmd.exe") || lower.ends_with("\\cmd") {
            Vec::new()
        } else {
            vec!["-NoLogo".into()]
        };
        (shell, args)
    } else {
        let shell = std::env::var("SHELL").unwrap_or_else(|_| "/bin/bash".into());
        (shell, vec!["-l".into()])
    }
}

/// Starts a shell on a fresh PTY and streams what it prints to `sink`.
pub fn spawn_shell<F>(
    cwd: Option<&Path>,
    cols: u16,
    rows: u16,
    sink: F,
) -> Result<Arc<Mutex<TerminalHandle>>, String>
where
    F: Fn(TerminalEvent) + Send + Sync + 'static,
{
    let cwd = cwd
        .filter(|dir| dir.is_dir())
        .map(Path::to_path_buf)
        .or_else(|| std::env::current_dir().ok())
        .unwrap_or_else(|| PathBuf::from("/"));

    let pair = native_pty_system()
        .openpty(PtySize {
            rows: rows.max(2),
            cols: cols.max(20),
            pixel_width: 0,
            pixel_height: 0,
        })
        .map_err(|err| format!("open pty: {err}"))?;

    let (shell, args) = default_shell();
    let mut builder = CommandBuilder::new(&shell);
    for arg in &args {
        builder.arg(arg);
    }
    builder.cwd(&cwd);
    builder.env("TERM", "xterm-256color");
    builder.env("SWALANG_STUDIO", "1");

    let child = pair
        .slave
        .spawn_command(builder)
        .map_err(|err| format!("start {shell}: {err}"))?;
    drop(pair.slave);

    let mut reader = pair
        .master
        .try_clone_reader()
        .map_err(|err| format!("pty reader: {err}"))?;
    let writer = pair
        .master
        .take_writer()
        .map_err(|err| format!("pty writer: {err}"))?;
    let child: SharedChild = Arc::new(Mutex::new(Some(child)));

    let sink = Arc::new(sink);
    sink(TerminalEvent::Started {
        shell: shell.clone(),
        cwd: cwd.display().to_string(),
    });

    let reader_sink = sink.clone();
    let reader_child = child.clone();
    std::thread::Builder::new()
        .name("swalang-terminal".into())
        .spawn(move || {
            let mut decoder = Utf8Stream::new();
            let mut buffer = [0u8; 8192];
            loop {
                match reader.read(&mut buffer) {
                    Ok(0) => break,
                    Ok(n) => {
                        let text = decoder.push(&buffer[..n]);
                        if !text.is_empty() {
                            reader_sink(TerminalEvent::Data { data: text });
                        }
                    }
                    Err(_) => break,
                }
            }
            let tail = decoder.finish();
            if !tail.is_empty() {
                reader_sink(TerminalEvent::Data { data: tail });
            }
            // The shell owns the pty: EOF means it exited.
            let status = reader_child
                .lock()
                .unwrap_or_else(|poison| poison.into_inner())
                .take()
                .and_then(|mut child| child.wait().ok());
            reader_sink(TerminalEvent::Exit {
                code: status.map(|status| status.exit_code() as i32),
            });
        })
        .map_err(|err| format!("spawn terminal reader: {err}"))?;

    Ok(Arc::new(Mutex::new(TerminalHandle {
        master: pair.master,
        writer,
        child,
    })))
}

#[tauri::command]
pub async fn terminal_start(
    state: State<'_, TerminalState>,
    options: TerminalOptions,
    on_event: Channel<TerminalEvent>,
) -> Result<u64, String> {
    let handle = spawn_shell(
        options.cwd.as_deref().map(Path::new),
        options.cols,
        options.rows,
        move |event| {
            let _ = on_event.send(event);
        },
    )?;
    let id = state.next_id();
    state
        .active
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .insert(id, handle);
    Ok(id)
}

#[tauri::command]
pub fn terminal_write(
    state: State<'_, TerminalState>,
    id: u64,
    data: String,
) -> Result<(), String> {
    let terminal = state
        .get(id)
        .ok_or_else(|| format!("terminal {id} is not running"))?;
    let mut guard = terminal.lock().unwrap_or_else(|poison| poison.into_inner());
    guard.write(&data)
}

#[tauri::command]
pub fn terminal_resize(
    state: State<'_, TerminalState>,
    id: u64,
    cols: u16,
    rows: u16,
) -> Result<(), String> {
    let terminal = state
        .get(id)
        .ok_or_else(|| format!("terminal {id} is not running"))?;
    let guard = terminal.lock().unwrap_or_else(|poison| poison.into_inner());
    guard.resize(cols, rows)
}

#[tauri::command]
pub fn terminal_stop(state: State<'_, TerminalState>, id: u64) -> Result<bool, String> {
    match state.take(id) {
        Some(terminal) => {
            let guard = terminal.lock().unwrap_or_else(|poison| poison.into_inner());
            guard.close()?;
            Ok(true)
        }
        None => Ok(false),
    }
}

#[tauri::command]
pub fn terminal_close(state: State<'_, TerminalState>, id: u64) -> Result<bool, String> {
    terminal_stop(state, id)
}

#[tauri::command]
pub fn terminal_status(state: State<'_, TerminalState>) -> Vec<u64> {
    state
        .active
        .lock()
        .unwrap_or_else(|poison| poison.into_inner())
        .keys()
        .copied()
        .collect()
}
