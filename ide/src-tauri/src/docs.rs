//! Bundled documentation browser: index, page loading, and full-text search.

use std::path::{Path, PathBuf};

use serde::Serialize;
use tauri::State;

use crate::resources;

const MAX_DOC_BYTES: u64 = 2 * 1024 * 1024;
const MAX_SEARCH_HITS: usize = 80;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DocEntry {
    /// Path relative to the docs directory without the `.md` suffix.
    pub slug: String,
    pub title: String,
    /// Top-level folder, mapped to a display name.
    pub section: String,
    pub words: usize,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DocPage {
    pub slug: String,
    pub title: String,
    pub markdown: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DocHit {
    pub slug: String,
    pub title: String,
    pub line: usize,
    pub snippet: String,
}

#[tauri::command]
pub fn list_docs(bundle: State<'_, resources::Resources>) -> Result<Vec<DocEntry>, String> {
    let root = bundle.docs();
    if !root.is_dir() {
        return Err(format!("documentation is not bundled ({})", root.display()));
    }
    let mut docs = Vec::new();
    collect(&root, &root, &mut docs)?;
    docs.sort_by(|a, b| (section_rank(&a.section), &a.title).cmp(&(section_rank(&b.section), &b.title)));
    Ok(docs)
}

#[tauri::command]
pub fn read_doc(bundle: State<'_, resources::Resources>, slug: String) -> Result<DocPage, String> {
    let path = resolve_slug(&bundle.docs(), &slug)?;
    let markdown = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    Ok(DocPage {
        title: title_of(&markdown).unwrap_or_else(|| slug.clone()),
        slug,
        markdown,
    })
}

#[tauri::command]
pub fn search_docs(
    bundle: State<'_, resources::Resources>,
    query: String,
) -> Result<Vec<DocHit>, String> {
    let needle = query.trim().to_lowercase();
    if needle.len() < 2 {
        return Ok(Vec::new());
    }
    let root = bundle.docs();
    let mut entries = Vec::new();
    collect(&root, &root, &mut entries)?;

    let mut hits = Vec::new();
    for entry in entries {
        let path = resolve_slug(&root, &entry.slug)?;
        let Ok(text) = std::fs::read_to_string(&path) else {
            continue;
        };
        for (index, line) in text.lines().enumerate() {
            if !line.to_lowercase().contains(&needle) {
                continue;
            }
            hits.push(DocHit {
                slug: entry.slug.clone(),
                title: entry.title.clone(),
                line: index + 1,
                snippet: line.trim().chars().take(240).collect(),
            });
            if hits.len() >= MAX_SEARCH_HITS {
                return Ok(hits);
            }
        }
    }
    Ok(hits)
}

fn collect(root: &Path, dir: &Path, out: &mut Vec<DocEntry>) -> Result<(), String> {
    let entries = std::fs::read_dir(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    for entry in entries.flatten() {
        let path = entry.path();
        if path.is_dir() {
            collect(root, &path, out)?;
            continue;
        }
        if path.extension().and_then(|e| e.to_str()) != Some("md") {
            continue;
        }
        let meta = std::fs::metadata(&path).map_err(|e| e.to_string())?;
        if meta.len() > MAX_DOC_BYTES {
            continue;
        }
        let Ok(text) = std::fs::read_to_string(&path) else {
            continue;
        };
        let rel = path.strip_prefix(root).unwrap_or(&path);
        let slug = rel
            .with_extension("")
            .to_string_lossy()
            .replace(std::path::MAIN_SEPARATOR, "/");
        let section = slug.split('/').next().unwrap_or("").to_string();
        let section = if slug.contains('/') { section } else { String::new() };
        out.push(DocEntry {
            title: title_of(&text).unwrap_or_else(|| slug.clone()),
            section,
            words: text.split_whitespace().count(),
            slug,
        });
    }
    Ok(())
}

/// Rejects absolute paths, `..`, and anything that resolves outside the docs
/// root, so the frontend cannot read arbitrary files through this command.
pub fn resolve_slug(root: &Path, slug: &str) -> Result<PathBuf, String> {
    if slug.is_empty() || slug.starts_with('/') || slug.contains('\\') || slug.starts_with("..") {
        return Err(format!("invalid documentation slug {slug:?}"));
    }
    if slug.split('/').any(|part| part == ".." || part.is_empty()) {
        return Err(format!("invalid documentation slug {slug:?}"));
    }
    let candidate = root.join(format!("{slug}.md"));
    let canonical_root = root.canonicalize().map_err(|e| format!("{}: {e}", root.display()))?;
    let canonical = candidate
        .canonicalize()
        .map_err(|_| format!("no documentation page named {slug:?}"))?;
    if !canonical.starts_with(&canonical_root) {
        return Err(format!("invalid documentation slug {slug:?}"));
    }
    Ok(canonical)
}

fn title_of(markdown: &str) -> Option<String> {
    markdown
        .lines()
        .find(|line| line.starts_with("# "))
        .map(|line| line.trim_start_matches("# ").trim().to_string())
}

fn section_rank(section: &str) -> usize {
    match section {
        "" => 0,
        "introduction" => 0,
        "swalang" => 1,
        "syntax" => 1,
        "stdlib" => 2,
        "swalang-dev" => 3,
        "language-maintainance" => 4,
        _ => 5,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn slug_rejects_traversal() {
        let root = std::env::temp_dir().join("swalang-ide-docs-test");
        std::fs::create_dir_all(&root).unwrap();
        std::fs::write(root.join("intro.md"), b"# Intro\n").unwrap();

        assert!(resolve_slug(&root, "intro").is_ok());
        assert!(resolve_slug(&root, "../intro").is_err());
        assert!(resolve_slug(&root, "/etc/passwd").is_err());
        assert!(resolve_slug(&root, "a/../../b").is_err());
        assert!(resolve_slug(&root, "missing").is_err());

        let _ = std::fs::remove_dir_all(&root);
    }

    #[test]
    fn title_uses_first_h1() {
        assert_eq!(title_of("intro\n\n# Hello\n\ntext"), Some("Hello".to_string()));
        assert_eq!(title_of("no heading"), None);
    }
}
