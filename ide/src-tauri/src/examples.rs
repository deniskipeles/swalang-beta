//! Bundled example programs (`examples/en`, `examples/sw`).

use std::path::Path;

use serde::Serialize;
use tauri::State;

use crate::resources;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ExampleEntry {
    /// File name without its suffix, humanised.
    pub name: String,
    pub path: String,
    /// "en" or "sw" - taken from the folder the example lives in.
    pub language: String,
    /// "basics", "oop", ... - the sub-folder, empty at the top level.
    pub topic: String,
}

#[tauri::command]
pub fn list_examples(bundle: State<'_, resources::Resources>) -> Result<Vec<ExampleEntry>, String> {
    let root = bundle.examples();
    if !root.is_dir() {
        return Err(format!("examples are not bundled ({})", root.display()));
    }
    let mut out = Vec::new();
    for language in resources::LANGUAGES {
        let dir = root.join(language);
        collect(&root, &dir, language, &mut out);
    }
    out.sort_by(|a, b| (&a.language, &a.topic, &a.name).cmp(&(&b.language, &b.topic, &b.name)));
    Ok(out)
}

fn collect(root: &Path, dir: &Path, language: &str, out: &mut Vec<ExampleEntry>) {
    let Ok(entries) = std::fs::read_dir(dir) else {
        return;
    };
    let mut paths: Vec<_> = entries.flatten().map(|e| e.path()).collect();
    paths.sort();
    for path in paths {
        if path.is_dir() {
            collect(root, &path, language, out);
            continue;
        }
        if !is_example_file(&path) {
            continue;
        }
        let rel = path.strip_prefix(root).unwrap_or(&path);
        let topic = rel
            .parent()
            .and_then(|p| p.strip_prefix(language).ok())
            .map(|p| p.to_string_lossy().replace(std::path::MAIN_SEPARATOR, "/"))
            .unwrap_or_default();
        let stem = path
            .file_stem()
            .map(|s| s.to_string_lossy().into_owned())
            .unwrap_or_default();
        out.push(ExampleEntry {
            name: humanise(&stem),
            path: path.display().to_string(),
            language: language.to_string(),
            topic,
        });
    }
}

fn is_example_file(path: &Path) -> bool {
    matches!(
        path.extension().and_then(|e| e.to_str()),
        Some("py" | "sw" | "swa")
    )
}

fn humanise(stem: &str) -> String {
    let trimmed = stem
        .trim_start_matches(|c: char| c.is_ascii_digit() || c == '_')
        .trim_start_matches('_');
    let source = if trimmed.is_empty() { stem } else { trimmed };
    let mut out = String::new();
    for (i, word) in source.split('_').filter(|w| !w.is_empty()).enumerate() {
        if i > 0 {
            out.push(' ');
        }
        let mut chars = word.chars();
        if let Some(first) = chars.next() {
            out.push(first.to_uppercase().next().unwrap_or(first));
            out.push_str(chars.as_str());
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::{humanise, is_example_file};
    use std::path::Path;

    #[test]
    fn strips_numeric_prefix_and_title_cases() {
        assert_eq!(humanise("01_hello_world"), "Hello World");
        assert_eq!(humanise("classes"), "Classes");
        assert_eq!(humanise("_draft"), "Draft");
    }

    #[test]
    fn accepts_both_language_extensions() {
        assert!(is_example_file(Path::new("examples/en/01_hello_world.py")));
        assert!(is_example_file(Path::new("examples/sw/01_hello_world.sw")));
        assert!(is_example_file(Path::new("examples/sw/legacy.swa")));
        assert!(!is_example_file(Path::new("examples/sw/README.md")));
    }
}
