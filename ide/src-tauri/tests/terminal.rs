//! The integrated terminal must run a real shell on a PTY, stream what it
//! prints, accept keystrokes, and report when the shell exits.

#[cfg(unix)]
use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use swalang_studio_lib::terminal::{spawn_shell, TerminalEvent};

#[derive(Default)]
struct Recorder {
    output: String,
    started: Option<(String, String)>,
    exit: Option<Option<i32>>,
}

fn wait_until<F: Fn(&Recorder) -> bool>(
    seen: &Arc<Mutex<Recorder>>,
    limit: Duration,
    check: F,
) -> bool {
    let deadline = Instant::now() + limit;
    while Instant::now() < deadline {
        if check(&seen.lock().unwrap()) {
            return true;
        }
        std::thread::sleep(Duration::from_millis(25));
    }
    check(&seen.lock().unwrap())
}

#[cfg(unix)]
#[test]
fn shell_echoes_what_it_is_told_and_reports_its_exit() {
    let seen = Arc::new(Mutex::new(Recorder::default()));
    let sink = seen.clone();
    let handle = spawn_shell(None, 100, 30, move |event| {
        let mut recorder = sink.lock().unwrap();
        match event {
            TerminalEvent::Started { shell, cwd } => recorder.started = Some((shell, cwd)),
            TerminalEvent::Data { data } => recorder.output.push_str(&data),
            TerminalEvent::Exit { code } => recorder.exit = Some(code),
        }
    })
    .expect("pty starts");

    handle
        .lock()
        .unwrap()
        .write("echo hello-from-terminal\nexit 0\n")
        .expect("write to the shell");

    let saw_output = wait_until(&seen, Duration::from_secs(15), |recorder| {
        recorder.output.contains("hello-from-terminal")
    });
    assert!(
        saw_output,
        "shell output: {:?}",
        seen.lock().unwrap().output
    );

    let exited = wait_until(&seen, Duration::from_secs(15), |recorder| {
        recorder.exit.is_some()
    });
    assert!(exited, "the PTY should close when the shell exits");
    assert_eq!(seen.lock().unwrap().exit, Some(Some(0)));

    let (shell, cwd) = seen.lock().unwrap().started.clone().expect("started event");
    assert!(!shell.is_empty(), "the shell path is reported");
    assert!(
        PathBuf::from(&cwd).is_dir(),
        "the working directory exists: {cwd}"
    );
}

#[cfg(unix)]
#[test]
fn terminal_runs_inside_the_requested_directory() {
    let dir = std::env::temp_dir().join(format!("swalang-ide-term-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("marker.txt"), "here\n").unwrap();

    let seen = Arc::new(Mutex::new(Recorder::default()));
    let sink = seen.clone();
    let handle = spawn_shell(Some(&dir), 100, 30, move |event| {
        if let TerminalEvent::Data { data } = event {
            sink.lock().unwrap().output.push_str(&data);
        }
    })
    .expect("pty starts");

    handle
        .lock()
        .unwrap()
        .write("cat marker.txt\nexit\n")
        .expect("write to the shell");

    assert!(
        wait_until(&seen, Duration::from_secs(15), |recorder| {
            recorder.output.contains("here")
        }),
        "the shell starts in the project directory: {:?}",
        seen.lock().unwrap().output
    );

    handle.lock().unwrap().close().expect("close");
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn resize_and_close_do_not_error() {
    let seen = Arc::new(Mutex::new(Recorder::default()));
    let sink = seen.clone();
    let handle = spawn_shell(None, 80, 24, move |event| {
        let mut recorder = sink.lock().unwrap();
        match event {
            TerminalEvent::Data { data } => recorder.output.push_str(&data),
            TerminalEvent::Exit { code } => recorder.exit = Some(code),
            TerminalEvent::Started { .. } => {}
        }
    })
    .expect("pty starts");

    handle.lock().unwrap().resize(120, 40).expect("resize");
    handle.lock().unwrap().resize(60, 20).expect("resize again");
    handle.lock().unwrap().close().expect("close");

    assert!(
        wait_until(&seen, Duration::from_secs(10), |recorder| recorder
            .exit
            .is_some()),
        "closing the terminal ends the shell"
    );
}
