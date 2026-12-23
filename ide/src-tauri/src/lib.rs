//! Swalang Studio - a desktop IDE for the Swalang language.
//!
//! The app ships four runtime binaries (English/Swahili x interpreter/VM), the
//! standard library, the documentation, and the example programs, so it works
//! without a network connection or a local Go toolchain.

mod docs;
mod examples;
mod fsapi;
mod resources;
mod runner;

use tauri::Manager;

use fsapi::Workspace;
use resources::Resources;
use runner::RunState;

#[tauri::command]
fn runtime_info(bundle: tauri::State<'_, Resources>) -> resources::RuntimeInfo {
    bundle.info()
}

pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_opener::init())
        .manage(RunState::default())
        .manage(Workspace::default())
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
        ])
        .run(tauri::generate_context!())
        .expect("error while running Swalang Studio");
}
