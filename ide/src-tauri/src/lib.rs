//! Swalang Studio - a desktop IDE for the Swalang language.
//!
//! The app ships four runtime binaries (English/Swahili x interpreter/VM), the
//! standard library, the documentation, and the example programs, so it works
//! without a network connection or a local Go toolchain.

mod docs;
mod examples;
mod fsapi;
pub mod lsp;
mod lsp_bridge;
mod process;
mod resources;
mod runner;
pub mod terminal;

use tauri::Manager;

use fsapi::Workspace;
use lsp_bridge::LspState;
use resources::Resources;
use runner::RunState;
use terminal::TerminalState;

#[tauri::command]
fn runtime_info(bundle: tauri::State<'_, Resources>) -> resources::RuntimeInfo {
    bundle.info()
}

/// File passed on the command line (`swalang-studio path/to/app.py`), if any.
#[tauri::command]
fn launch_path() -> Option<String> {
    let candidate = std::env::args().nth(1)?;
    let path = std::fs::canonicalize(&candidate).ok()?;
    path.is_file().then(|| path.display().to_string())
}

pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_opener::init())
        .manage(RunState::default())
        .manage(Workspace::default())
        .manage(LspState::default())
        .manage(TerminalState::default())
        .setup(|app| {
            let resource_dir = app.path().resource_dir().ok();
            // A missing bundle must not abort startup: the UI reports it and
            // the docs/editor still work.
            let bundle = Resources::resolve(resource_dir).unwrap_or_else(|err| {
                eprintln!("swalang-studio: {err}");
                Resources::from_root("")
            });
            eprintln!(
                "swalang-studio: runtime bundle at {}",
                bundle.root().display()
            );
            let workspace = app.state::<Workspace>();
            workspace.add_readonly_root(bundle.examples());
            app.manage(bundle);
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            runtime_info,
            launch_path,
            fsapi::set_project_root,
            fsapi::project_root,
            fsapi::grant_path,
            fsapi::scratch_path,
            fsapi::list_tree,
            fsapi::read_text_file,
            fsapi::write_text_file,
            docs::list_docs,
            docs::read_doc,
            docs::search_docs,
            examples::list_examples,
            runner::run_program,
            runner::stop_program,
            runner::is_running,
            lsp_bridge::lsp_status,
            lsp_bridge::lsp_set_workspace,
            lsp_bridge::lsp_open,
            lsp_bridge::lsp_change,
            lsp_bridge::lsp_close,
            lsp_bridge::lsp_request,
            lsp_bridge::lsp_diagnostics,
            lsp_bridge::lsp_restart,
            terminal::terminal_start,
            terminal::terminal_write,
            terminal::terminal_resize,
            terminal::terminal_stop,
            terminal::terminal_close,
            terminal::terminal_status,
        ])
        .run(tauri::generate_context!())
        .expect("error while running Swalang Studio");
}
