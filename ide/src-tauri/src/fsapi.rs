//! Project workspace: folder selection, file tree, and guarded file IO.
//!
//! Reads are allowed inside the opened project, inside the bundled resources
//! (examples and docs are opened from there), or for paths the user explicitly
//! picked in a native dialog. Writes are allowed inside the project or for such
//! an explicitly granted path - never anywhere else.

use std::collections::HashSet;
use std::path::{Component, Path, PathBuf};
use std::sync::Mutex;

use serde::Serialize;
use tauri::{Manager, State};

const MAX_TEXT_BYTES: u64 = 8 * 1024 * 1024;
const MAX_ENTRIES_PER_DIR: usize = 2000;
const DEFAULT_DEPTH: usize = 8;

const SKIP_DIRS: [&str; 9] = [
    ".git",
    "node_modules",
    "__pycache__",
    ".venv",
    "target",
    "dist",
    ".idea",
    ".vscode",
    ".swalang-cache",
];

#[derive(Default)]
pub struct Workspace {
    root: Mutex<Option<PathBuf>>,
    granted: Mutex<HashSet<PathBuf>>,
    /// Bundled content (examples) the app may read but never write.
    readonly: Mutex<Vec<PathBuf>>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ProjectInfo {
    pub root: String,
    pub name: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TreeNode {
    pub name: String,
    pub path: String,
    pub is_dir: bool,
    pub children: Vec<TreeNode>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TextFile {
    pub path: String,
    pub content: String,
    pub bytes: u64,
}

impl Workspace {
    pub fn root(&self) -> Option<PathBuf> {
        self.root.lock().ok().and_then(|g| g.clone())
    }

    pub fn set_root(&self, path: PathBuf) -> Result<(), String> {
        let canonical = path
            .canonicalize()
            .map_err(|e| format!("cannot open {}: {e}", path.display()))?;
        if !canonical.is_dir() {
            return Err(format!("{} is not a directory", canonical.display()));
        }
        *self.root.lock().map_err(|_| "workspace poisoned")? = Some(canonical);
        Ok(())
    }

    pub fn grant(&self, path: &Path) {
        if let Ok(mut set) = self.granted.lock() {
            set.insert(path.to_path_buf());
        }
    }

    pub fn add_readonly_root(&self, path: PathBuf) {
        if let Ok(mut roots) = self.readonly.lock() {
            roots.push(path);
        }
    }

    fn readable(&self, path: &Path) -> bool {
        if self.root().is_some_and(|root| is_within(&root, path)) {
            return true;
        }
        if self
            .readonly
            .lock()
            .map(|roots| roots.iter().any(|root| is_within(root, path)))
            .unwrap_or(false)
        {
            return true;
        }
        if self
            .granted
            .lock()
            .map(|set| set.iter().any(|g| g == path))
            .unwrap_or(false)
        {
            return true;
        }
        false
    }

    fn writable(&self, path: &Path) -> bool {
        // Writes never go into bundled content, only into the project folder or
        // a path the user picked in a native dialog.
        if self.root().is_some_and(|root| is_within(&root, path)) {
            return true;
        }
        self.granted
            .lock()
            .map(|set| set.iter().any(|g| g == path))
            .unwrap_or(false)
    }
}

/// True when `candidate` is `root` or lives below it. Both sides are
/// canonicalised so `..` and symlinks cannot escape the project.
pub fn is_within(root: &Path, candidate: &Path) -> bool {
    let Ok(root) = root.canonicalize() else {
        return false;
    };
    let Ok(candidate) = candidate.canonicalize() else {
        return false;
    };
    candidate.starts_with(&root)
}

fn rejected_components(path: &Path) -> bool {
    path.components().any(|c| matches!(c, Component::ParentDir))
}

#[tauri::command]
pub fn set_project_root(
    workspace: State<'_, Workspace>,
    path: String,
) -> Result<ProjectInfo, String> {
    let path = PathBuf::from(path);
    workspace.set_root(path.clone())?;
    let root = workspace.root().ok_or("workspace not set")?;
    let name = root
        .file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .unwrap_or_else(|| root.display().to_string());
    Ok(ProjectInfo {
        root: root.display().to_string(),
        name,
    })
}

#[tauri::command]
pub fn project_root(workspace: State<'_, Workspace>) -> Option<ProjectInfo> {
    workspace.root().map(|root| ProjectInfo {
        name: root
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_else(|| root.display().to_string()),
        root: root.display().to_string(),
    })
}

/// Creates an empty file in the app cache for "New file" buffers, so every
/// tab has a real path (relative imports and error locations need one).
#[tauri::command]
pub fn scratch_path(
    app: tauri::AppHandle,
    workspace: State<'_, Workspace>,
    language: Option<String>,
) -> Result<String, String> {
    use std::sync::atomic::{AtomicU64, Ordering};
    static COUNTER: AtomicU64 = AtomicU64::new(0);
    let dir = app
        .path()
        .app_cache_dir()
        .map_err(|e| format!("no cache directory: {e}"))?
        .join("scratch");
    std::fs::create_dir_all(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    let n = COUNTER.fetch_add(1, Ordering::Relaxed) + 1;
    let extension = if language.as_deref() == Some("sw") {
        "sw"
    } else {
        "py"
    };
    let path = dir.join(format!("untitled-{n}.{extension}"));
    std::fs::write(&path, b"").map_err(|e| format!("{}: {e}", path.display()))?;
    workspace.grant(&path);
    Ok(path.display().to_string())
}

#[tauri::command]
pub fn grant_path(workspace: State<'_, Workspace>, path: String) {
    workspace.grant(&PathBuf::from(path));
}

#[tauri::command]
pub fn list_tree(workspace: State<'_, Workspace>) -> Result<Vec<TreeNode>, String> {
    let root = workspace.root().ok_or("Open a folder first.")?;
    Ok(walk(&root, 0))
}

fn walk(dir: &Path, depth: usize) -> Vec<TreeNode> {
    if depth >= DEFAULT_DEPTH {
        return Vec::new();
    }
    let Ok(entries) = std::fs::read_dir(dir) else {
        return Vec::new();
    };
    let mut dirs = Vec::new();
    let mut files = Vec::new();
    for (count, entry) in entries.flatten().enumerate() {
        if count >= MAX_ENTRIES_PER_DIR {
            break;
        }
        let path = entry.path();
        let name = entry.file_name().to_string_lossy().into_owned();
        if name.starts_with('.') && name != ".env" {
            continue;
        }
        let Ok(file_type) = entry.file_type() else {
            continue;
        };
        if file_type.is_dir() {
            if SKIP_DIRS.contains(&name.as_str()) {
                continue;
            }
            dirs.push(TreeNode {
                name,
                path: path.display().to_string(),
                is_dir: true,
                children: walk(&path, depth + 1),
            });
        } else if file_type.is_file() {
            files.push(TreeNode {
                name,
                path: path.display().to_string(),
                is_dir: false,
                children: Vec::new(),
            });
        }
    }
    dirs.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));
    files.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));
    dirs.extend(files);
    dirs
}

#[tauri::command]
pub fn read_text_file(workspace: State<'_, Workspace>, path: String) -> Result<TextFile, String> {
    let path = PathBuf::from(&path);
    if rejected_components(&path) {
        return Err("path must not contain '..'".into());
    }
    if !workspace.readable(&path) {
        return Err(format!(
            "{} is outside the opened folder. Use Open File to grant access.",
            path.display()
        ));
    }
    let meta = std::fs::metadata(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    if meta.len() > MAX_TEXT_BYTES {
        return Err(format!(
            "{} is {} bytes; the editor limit is {} bytes",
            path.display(),
            meta.len(),
            MAX_TEXT_BYTES
        ));
    }
    let bytes = std::fs::read(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    if bytes.iter().take(8192).any(|b| *b == 0) {
        return Err(format!("{} looks like a binary file", path.display()));
    }
    let content =
        String::from_utf8(bytes).map_err(|_| format!("{} is not valid UTF-8", path.display()))?;
    Ok(TextFile {
        path: path.display().to_string(),
        bytes: meta.len(),
        content,
    })
}

#[tauri::command]
pub fn write_text_file(
    workspace: State<'_, Workspace>,
    path: String,
    content: String,
) -> Result<u64, String> {
    let path = PathBuf::from(&path);
    if rejected_components(&path) {
        return Err("path must not contain '..'".into());
    }
    let probe = if path.exists() {
        path.clone()
    } else {
        path.parent().unwrap_or(Path::new("/")).to_path_buf()
    };
    if !workspace.writable(&probe) {
        return Err(format!(
            "{} is outside the opened folder; refusing to write.",
            path.display()
        ));
    }
    if content.len() as u64 > MAX_TEXT_BYTES {
        return Err("file is too large to save from the editor".into());
    }
    if let Some(parent) = path.parent() {
        std::fs::create_dir_all(parent).map_err(|e| format!("{}: {e}", parent.display()))?;
    }
    std::fs::write(&path, content.as_bytes()).map_err(|e| format!("{}: {e}", path.display()))?;
    Ok(content.len() as u64)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn is_within_rejects_parent_escapes() {
        let base = std::env::temp_dir().join("swalang-ide-within-test");
        let inner = base.join("inner");
        std::fs::create_dir_all(&inner).unwrap();
        let outside = std::env::temp_dir().join("swalang-ide-outside.txt");
        std::fs::write(&outside, b"x").unwrap();

        assert!(is_within(&base, &inner));
        assert!(!is_within(&base, &outside));
        assert!(!is_within(
            &base,
            &base.join("..").join("swalang-ide-outside.txt")
        ));

        let _ = std::fs::remove_dir_all(&base);
        let _ = std::fs::remove_file(outside);
    }

    #[test]
    fn parent_components_are_rejected() {
        assert!(rejected_components(Path::new("/tmp/../etc/passwd")));
        assert!(!rejected_components(Path::new("/tmp/a/b.py")));
    }

    #[test]
    fn tree_skips_noise_directories() {
        let base = std::env::temp_dir().join("swalang-ide-tree-test");
        let _ = std::fs::remove_dir_all(&base);
        std::fs::create_dir_all(base.join("src")).unwrap();
        std::fs::create_dir_all(base.join("node_modules/pkg")).unwrap();
        std::fs::write(base.join("src/main.py"), b"chapisha(1)").unwrap();

        let tree = walk(&base, 0);
        let names: Vec<&str> = tree.iter().map(|n| n.name.as_str()).collect();
        assert!(names.contains(&"src"));
        assert!(!names.contains(&"node_modules"));
        let src = tree.iter().find(|n| n.name == "src").unwrap();
        assert_eq!(src.children[0].name, "main.py");

        let _ = std::fs::remove_dir_all(&base);
    }
}
