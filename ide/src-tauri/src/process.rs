//! Helpers for spawning background processes without a console window.
//!
//! The IDE runs language servers and the user's program as sidecars. On
//! Windows a plain `Command` can allocate a console window for each one; the
//! `CREATE_NO_WINDOW` flag keeps them invisible.

#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x0800_0000;

#[cfg(windows)]
pub fn hide_console(command: &mut std::process::Command) {
    use std::os::windows::process::CommandExt;
    command.creation_flags(CREATE_NO_WINDOW);
}

#[cfg(not(windows))]
pub fn hide_console(_command: &mut std::process::Command) {}

#[cfg(windows)]
pub fn hide_console_tokio(command: &mut tokio::process::Command) {
    use std::os::windows::process::CommandExt;
    command.as_std_mut().creation_flags(CREATE_NO_WINDOW);
}

#[cfg(not(windows))]
pub fn hide_console_tokio(_command: &mut tokio::process::Command) {}
