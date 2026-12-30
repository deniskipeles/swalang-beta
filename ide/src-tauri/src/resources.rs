//! Locates the bundled Swalang runtime inside the app bundle (or the source
//! tree during development) and reports what is available.

use std::ffi::OsString;
use std::path::{Path, PathBuf};

use serde::Serialize;

/// Languages the runtime is built for.
pub const LANGUAGES: [&str; 2] = ["en", "sw"];
/// Engines shipped for every language.
pub const ENGINES: [&str; 2] = ["interpreter", "vm"];

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Resources {
    root: PathBuf,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RuntimeEntry {
    pub language: String,
    pub engine: String,
    pub path: String,
    pub available: bool,
    pub size_bytes: u64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LanguageServerEntry {
    pub language: String,
    pub path: String,
    pub available: bool,
    pub size_bytes: u64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RuntimeInfo {
    pub resources_root: String,
    pub stdlib_path: String,
    pub docs_path: String,
    pub examples_path: String,
    pub bin_name: String,
    pub version: String,
    pub built_at: String,
    pub go_version: String,
    pub runtimes: Vec<RuntimeEntry>,
    pub language_servers: Vec<LanguageServerEntry>,
}

#[derive(Debug, serde::Deserialize)]
#[serde(rename_all = "camelCase")]
struct Manifest {
    swalang_version: Option<String>,
    built_at: Option<String>,
    go_version: Option<String>,
}

impl Resources {
    /// Resolution order:
    /// 1. `SWALANG_IDE_RESOURCES` (tests, CI, custom bundles)
    /// 2. the installed bundle's resource directory
    /// 3. `src-tauri/resources` of a development checkout
    /// 4. a few paths relative to the executable (portable/AppImage layouts)
    pub fn resolve(resource_dir: Option<PathBuf>) -> Result<Self, String> {
        let mut candidates: Vec<PathBuf> = Vec::new();
        if let Some(dir) = std::env::var_os("SWALANG_IDE_RESOURCES") {
            candidates.push(PathBuf::from(dir));
        }
        if let Some(dir) = resource_dir {
            candidates.push(dir);
        }
        candidates.push(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("resources"));
        if let Ok(exe) = std::env::current_exe() {
            if let Some(dir) = exe.parent() {
                candidates.push(dir.join("resources"));
                candidates.push(dir.join("../share/swalang-studio"));
            }
        }
        for root in candidates {
            if root.join("runtime").is_dir() {
                return Ok(Self { root });
            }
        }
        Err(
            "could not find the bundled Swalang runtime (runtime/ directory). \
             Run `npm run resources` or reinstall the app."
                .to_string(),
        )
    }

    pub fn from_root(root: impl Into<PathBuf>) -> Self {
        Self { root: root.into() }
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    pub fn stdlib(&self) -> PathBuf {
        self.root.join("stdlib")
    }

    /// Each language build resolves its own standard library directory.
    pub fn stdlib_for(&self, language: &str) -> PathBuf {
        if language == "sw" {
            self.root.join("maktaba_sanifu")
        } else {
            self.stdlib()
        }
    }

    pub fn docs(&self) -> PathBuf {
        self.root.join("docs")
    }

    pub fn examples(&self) -> PathBuf {
        self.root.join("examples")
    }

    /// Directory containing the native libraries for the current platform.
    pub fn native_dir(&self) -> PathBuf {
        let label = if cfg!(windows) {
            "windows-x86_64"
        } else if cfg!(target_os = "macos") {
            if cfg!(target_arch = "aarch64") {
                "macos-arm64"
            } else {
                "macos-x86_64"
            }
        } else {
            "linux-x86_64"
        };
        self.root.join("native").join(label)
    }

    /// Environment entries that let the bundled runtimes find their shared
    /// libraries even when the app is installed outside the build tree.
    pub fn native_env(&self) -> Vec<(String, OsString)> {
        let dir = self.native_dir();
        if !dir.is_dir() {
            return Vec::new();
        }

        let mut vars = vec![(
            "SWALANG_NATIVE_PATH".to_string(),
            dir.clone().into_os_string(),
        )];
        let key = if cfg!(windows) {
            "PATH"
        } else if cfg!(target_os = "macos") {
            "DYLD_LIBRARY_PATH"
        } else {
            "LD_LIBRARY_PATH"
        };
        let mut paths = vec![dir];
        if let Some(current) = std::env::var_os(key) {
            paths.extend(std::env::split_paths(&current));
        }
        if let Ok(joined) = std::env::join_paths(paths) {
            vars.push((key.to_string(), joined));
        }
        vars
    }

    pub fn binary(&self, language: &str, engine: &str) -> Result<PathBuf, String> {
        if !LANGUAGES.contains(&language) {
            return Err(format!("unknown language {language:?}"));
        }
        if !ENGINES.contains(&engine) {
            return Err(format!("unknown engine {engine:?}"));
        }
        let name = if cfg!(windows) {
            "swalang.exe"
        } else {
            "swalang"
        };
        Ok(self
            .root
            .join("runtime")
            .join(language)
            .join(engine)
            .join(name))
    }

    /// Path of the bundled `swalang-lsp` for a keyword set.
    pub fn lsp_binary(&self, language: &str) -> Result<PathBuf, String> {
        if !LANGUAGES.contains(&language) {
            return Err(format!("unknown language {language:?}"));
        }
        let name = if cfg!(windows) {
            "swalang-lsp.exe"
        } else {
            "swalang-lsp"
        };
        Ok(self
            .root
            .join("runtime")
            .join(language)
            .join("lsp")
            .join(name))
    }

    pub fn info(&self) -> RuntimeInfo {
        let manifest: Manifest = std::fs::read_to_string(self.root.join("runtime-manifest.json"))
            .ok()
            .and_then(|raw| serde_json::from_str(&raw).ok())
            .unwrap_or(Manifest {
                swalang_version: None,
                built_at: None,
                go_version: None,
            });

        let mut runtimes = Vec::new();
        for language in LANGUAGES {
            for engine in ENGINES {
                let path = self.binary(language, engine).expect("validated constants");
                let meta = std::fs::metadata(&path);
                runtimes.push(RuntimeEntry {
                    language: language.to_string(),
                    engine: engine.to_string(),
                    path: path.display().to_string(),
                    available: meta.is_ok(),
                    size_bytes: meta.map(|m| m.len()).unwrap_or(0),
                });
            }
        }

        let mut language_servers = Vec::new();
        for language in LANGUAGES {
            let path = self.lsp_binary(language).expect("validated constants");
            let meta = std::fs::metadata(&path);
            language_servers.push(LanguageServerEntry {
                language: language.to_string(),
                path: path.display().to_string(),
                available: meta.is_ok(),
                size_bytes: meta.map(|m| m.len()).unwrap_or(0),
            });
        }

        RuntimeInfo {
            resources_root: self.root.display().to_string(),
            stdlib_path: self.stdlib().display().to_string(),
            docs_path: self.docs().display().to_string(),
            examples_path: self.examples().display().to_string(),
            bin_name: if cfg!(windows) {
                "swalang.exe"
            } else {
                "swalang"
            }
            .to_string(),
            version: manifest
                .swalang_version
                .unwrap_or_else(|| env!("CARGO_PKG_VERSION").to_string()),
            built_at: manifest.built_at.unwrap_or_default(),
            go_version: manifest.go_version.unwrap_or_default(),
            runtimes,
            language_servers,
        }
    }
}

/// Adds the execute bit when a bundle dropped it (zip downloads, some CI
/// artifacts). No-op on Windows and for files that are already executable.
#[cfg(unix)]
pub fn ensure_executable(path: &Path) -> std::io::Result<()> {
    use std::os::unix::fs::PermissionsExt;
    let meta = std::fs::metadata(path)?;
    let mode = meta.permissions().mode();
    if mode & 0o111 == 0 {
        let mut perms = meta.permissions();
        perms.set_mode(mode | 0o755);
        std::fs::set_permissions(path, perms)?;
    }
    Ok(())
}

#[cfg(not(unix))]
pub fn ensure_executable(_path: &Path) -> std::io::Result<()> {
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_unknown_language_and_engine() {
        let res = Resources::from_root("/tmp/none");
        assert!(res.binary("fr", "vm").is_err());
        assert!(res.binary("en", "jit").is_err());
    }

    #[test]
    fn binary_layout_is_language_then_engine() {
        let res = Resources::from_root("/bundle");
        let path = res.binary("sw", "interpreter").unwrap();
        let expected = if cfg!(windows) {
            "runtime/sw/interpreter/swalang.exe"
        } else {
            "runtime/sw/interpreter/swalang"
        };
        assert!(path.ends_with(expected), "{}", path.display());
    }

    #[test]
    fn lsp_layout_is_language_then_lsp() {
        let res = Resources::from_root("/bundle");
        let path = res.lsp_binary("sw").unwrap();
        let expected = if cfg!(windows) {
            "runtime/sw/lsp/swalang-lsp.exe"
        } else {
            "runtime/sw/lsp/swalang-lsp"
        };
        assert!(path.ends_with(expected), "{}", path.display());
        assert!(res.lsp_binary("de").is_err());
    }

    #[test]
    fn info_reports_all_four_runtimes_even_when_missing() {
        let tmp = std::env::temp_dir().join("swalang-ide-info-test");
        let _ = std::fs::remove_dir_all(&tmp);
        std::fs::create_dir_all(&tmp).unwrap();
        let info = Resources::from_root(&tmp).info();
        assert_eq!(info.runtimes.len(), 4);
        assert!(info.runtimes.iter().all(|r| !r.available));
        assert_eq!(info.language_servers.len(), 2);
        assert!(info.language_servers.iter().all(|s| !s.available));
        assert_eq!(info.version, env!("CARGO_PKG_VERSION"));
        let _ = std::fs::remove_dir_all(&tmp);
    }
}
