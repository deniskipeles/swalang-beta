//! End-to-end tests against the four bundled runtime binaries.
//!
//! These exercise the same contract the IDE relies on: every runtime exists,
//! runs a script with `SWALANG_STDLIB_PATH` pointing at the bundled stdlib, and
//! the interpreter and the VM agree on what a program prints.
//!
//! Run them with:
//!
//! ```text
//! npm run resources              # builds runtime/{en,sw}/{interpreter,vm}
//! cd src-tauri && cargo test --test runtimes
//! ```
//!
//! Without a bundle the tests print a notice and pass; set
//! `SWALANG_REQUIRE_RUNTIMES=1` to turn that into a failure (used in CI).

use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

const BIN: &str = if cfg!(windows) {
    "swalang.exe"
} else {
    "swalang"
};
const BIN_LSP: &str = if cfg!(windows) {
    "swalang-lsp.exe"
} else {
    "swalang-lsp"
};

struct Outcome {
    code: Option<i32>,
    stdout: String,
    stderr: String,
}

fn bundle_root() -> Option<PathBuf> {
    if let Some(dir) = std::env::var_os("SWALANG_IDE_RESOURCES") {
        let dir = PathBuf::from(dir);
        return dir.join("runtime").is_dir().then_some(dir);
    }
    let local = Path::new(env!("CARGO_MANIFEST_DIR")).join("resources");
    local.join("runtime").is_dir().then_some(local)
}

fn require_bundle() -> Option<PathBuf> {
    match bundle_root() {
        Some(root) => Some(root),
        None => {
            if std::env::var("SWALANG_REQUIRE_RUNTIMES").ok().as_deref() == Some("1") {
                panic!("runtime bundle missing: run `npm run resources`");
            }
            eprintln!("note: skipping, runtime bundle not built (run `npm run resources`)");
            None
        }
    }
}

fn repo_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .parent()
        .expect("src-tauri has a parent")
        .parent()
        .expect("ide has a parent")
        .to_path_buf()
}

fn stdlib_dir(root: &Path, language: &str) -> PathBuf {
    if language == "sw" {
        root.join("maktaba_sanifu")
    } else {
        root.join("stdlib")
    }
}

fn run(root: &Path, language: &str, engine: &str, script: &Path, stdin: Option<&str>) -> Outcome {
    let binary = root.join("runtime").join(language).join(engine).join(BIN);
    let mut child = Command::new(&binary)
        .arg(script)
        .current_dir(script.parent().unwrap_or(Path::new(".")))
        .env("SWALANG_STDLIB_PATH", stdlib_dir(root, language))
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap_or_else(|err| panic!("failed to start {}: {err}", binary.display()));

    if let Some(input) = stdin {
        let mut pipe = child.stdin.take().expect("stdin piped");
        pipe.write_all(input.as_bytes()).expect("write stdin");
    } else {
        drop(child.stdin.take());
    }

    let output = child.wait_with_output().expect("runtime output");
    Outcome {
        code: output.status.code(),
        stdout: String::from_utf8_lossy(&output.stdout).into_owned(),
        stderr: String::from_utf8_lossy(&output.stderr).into_owned(),
    }
}

fn temp_script(name: &str, contents: &str) -> PathBuf {
    let dir = std::env::temp_dir().join("swalang-studio-tests");
    std::fs::create_dir_all(&dir).expect("temp dir");
    let path = dir.join(name);
    std::fs::write(&path, contents).expect("write script");
    path
}

const HELLO_EN: &str = "print(\"hello\")\nprint(1 + 1)\nprint(len([1, 2, 3]))\n";
const HELLO_SW: &str = "andika(\"habari\")\nandika(1 + 1)\nandika(urefu([1, 2, 3]))\n";

#[test]
fn all_four_runtimes_print_hello() {
    let Some(root) = require_bundle() else { return };

    for (language, source, expected) in [
        ("en", HELLO_EN, "hello\n2\n3\n"),
        ("sw", HELLO_SW, "habari\n2\n3\n"),
    ] {
        let script = temp_script(&format!("hello_{language}.py"), source);
        for engine in ["interpreter", "vm"] {
            let out = run(&root, language, engine, &script, None);
            assert_eq!(
                out.code,
                Some(0),
                "{language}/{engine} stderr: {}",
                out.stderr
            );
            assert_eq!(out.stdout, expected, "{language}/{engine} stdout");
            assert!(
                out.stderr.is_empty(),
                "{language}/{engine} stderr: {}",
                out.stderr
            );
        }
    }
}

#[test]
fn interpreter_and_vm_agree_on_examples() {
    let Some(root) = require_bundle() else { return };
    // Known engine divergences, excluded from this comparison:
    // - 06_collections.py / 07_strings_and_formatting.py: the VM returns an
    //   empty result for negative-step slices (`[::-1]`).
    // - 04_control_flow.py / 05_functions_and_closures.py: dictionary
    //   iteration order differs (the interpreter keeps insertion order).
    let examples = repo_root().join("examples").join("en");
    for name in [
        "03_operators_and_expressions.py",
        "08_classes_and_objects.py",
        "10_exception_handling.py",
        "11_generators.py",
        "14_context_managers.py",
        "15_builtin_functions.py",
    ] {
        let script = examples.join(name);
        assert!(script.is_file(), "missing example {name}");
        let interpreted = run(&root, "en", "interpreter", &script, None);
        let compiled = run(&root, "en", "vm", &script, None);
        assert_eq!(
            interpreted.code,
            Some(0),
            "{name} (interpreter): {}",
            interpreted.stderr
        );
        assert_eq!(compiled.code, Some(0), "{name} (vm): {}", compiled.stderr);
        assert_eq!(
            interpreted.stdout, compiled.stdout,
            "{name}: engines disagree"
        );
    }
}

#[test]
fn swahili_example_runs_on_both_engines() {
    let Some(root) = require_bundle() else { return };
    let script = repo_root()
        .join("examples")
        .join("sw")
        .join("01_hello_world.sw");
    assert!(script.is_file(), "missing Swahili example");

    let interpreted = run(&root, "sw", "interpreter", &script, None);
    let compiled = run(&root, "sw", "vm", &script, None);
    assert_eq!(
        interpreted.code,
        Some(0),
        "sw interpreter: {}",
        interpreted.stderr
    );
    assert_eq!(compiled.code, Some(0), "sw vm: {}", compiled.stderr);
    assert_eq!(interpreted.stdout, compiled.stdout, "sw engines disagree");
    assert!(
        interpreted.stdout.contains("Habari, Dunia!"),
        "expected Swahili greeting, got: {}",
        interpreted.stdout
    );
}

#[test]
fn english_keywords_are_rejected_by_the_swahili_runtime() {
    let Some(root) = require_bundle() else { return };
    // `print` is localised to `andika`, so the Swahili build must not know it.
    let script = temp_script("wrong_language.py", HELLO_EN);
    let out = run(&root, "sw", "interpreter", &script, None);
    assert_ne!(out.code, Some(0), "sw runtime accepted English keywords");
    assert!(
        out.stderr.contains("print") || out.stderr.to_lowercase().contains("error"),
        "unexpected stderr: {}",
        out.stderr
    );
}

#[test]
fn runtime_errors_exit_non_zero() {
    let Some(root) = require_bundle() else { return };
    let script = temp_script(
        "failing_runtime.py",
        "print(\"before\")\nx = 1 / 0\nprint(\"after\")\n",
    );
    for engine in ["interpreter", "vm"] {
        let out = run(&root, "en", engine, &script, None);
        assert_ne!(
            out.code,
            Some(0),
            "{engine} reported success for a failing program"
        );
        assert!(
            out.stdout.contains("before"),
            "{engine} lost stdout before the error"
        );
        assert!(
            !out.stdout.contains("after"),
            "{engine} kept running after the error"
        );
        assert!(
            out.stderr.to_lowercase().contains("division by zero"),
            "{engine} stderr: {}",
            out.stderr
        );
    }
    // Only the interpreter reports a source line for runtime errors; the VM
    // prints "VM Runtime Error: <class>: <message>" without one.
    let interpreted = run(&root, "en", "interpreter", &script, None);
    assert!(
        interpreted.stderr.contains("line 2"),
        "stderr: {}",
        interpreted.stderr
    );
}

#[test]
fn compile_errors_exit_non_zero() {
    let Some(root) = require_bundle() else { return };
    let script = temp_script(
        "failing_compile.py",
        "print(\"before\")\nundefined_name + 1\n",
    );
    let interpreted = run(&root, "en", "interpreter", &script, None);
    assert_ne!(interpreted.code, Some(0));
    assert!(
        interpreted.stdout.contains("before"),
        "stdout: {}",
        interpreted.stdout
    );
    assert!(
        interpreted.stderr.contains("line 2"),
        "stderr: {}",
        interpreted.stderr
    );

    // The VM rejects undefined names while compiling, before running anything.
    let compiled = run(&root, "en", "vm", &script, None);
    assert_ne!(compiled.code, Some(0));
    assert!(
        compiled.stderr.contains("Compilation failed") || compiled.stderr.contains("undefined"),
        "stderr: {}",
        compiled.stderr
    );
}

#[test]
fn stdin_reaches_input() {
    let Some(root) = require_bundle() else { return };
    let script = temp_script(
        "stdin.py",
        "name = input(\"name? \")\nprint(\"hello \" + name)\n",
    );
    let out = run(&root, "en", "interpreter", &script, Some("dunia\n"));
    assert_eq!(out.code, Some(0), "stderr: {}", out.stderr);
    assert!(out.stdout.contains("hello dunia"), "stdout: {}", out.stdout);
}

#[test]
fn bundled_stdlib_is_present() {
    let Some(root) = require_bundle() else { return };
    for (language, dir, extension) in [("en", "stdlib", "py"), ("sw", "maktaba_sanifu", "sw")] {
        let stdlib = root.join(dir);
        assert!(
            stdlib.is_dir(),
            "{language} stdlib missing at {}",
            stdlib.display()
        );
        for module in [
            "asyncio".to_string(),
            "json".to_string(),
            format!("time.{extension}"),
            format!("string_utils.{extension}"),
        ] {
            assert!(
                stdlib.join(&module).exists(),
                "{language} stdlib is missing {module} ({})",
                stdlib.display()
            );
        }
    }
}

#[test]
fn payloads_are_bundled_for_the_ide() {
    let Some(root) = require_bundle() else { return };
    let docs = root.join("docs");
    assert!(
        docs.join("introduction.md").is_file(),
        "docs missing introduction.md"
    );
    assert!(
        docs.join("swalang").join("keywords_mapping.md").is_file(),
        "docs missing swalang/keywords_mapping.md"
    );
    assert!(
        docs.join("swalang-dev").join("architecture.md").is_file(),
        "docs missing swalang-dev/architecture.md"
    );
    assert!(
        docs.join("language-maintainance").is_dir(),
        "docs missing language-maintainance/"
    );
    let manifest = std::fs::read_to_string(root.join("runtime-manifest.json")).expect("manifest");
    let value: serde_json::Value = serde_json::from_str(&manifest).expect("manifest is JSON");
    let runtimes = value["runtimes"].as_array().expect("runtimes array");
    assert_eq!(
        runtimes.len(),
        4,
        "manifest lists {} runtimes",
        runtimes.len()
    );
    for entry in runtimes {
        let file = entry["file"].as_str().expect("file");
        assert!(
            root.join(file).is_file(),
            "manifest references missing {file}"
        );
        assert_eq!(
            entry["sha256"].as_str().map(str::len),
            Some(64),
            "bad digest for {file}"
        );
    }

    let servers = value["languageServers"]
        .as_array()
        .expect("languageServers array");
    assert_eq!(
        servers.len(),
        2,
        "manifest lists {} language servers",
        servers.len()
    );
    for language in ["en", "sw"] {
        assert!(
            root.join("runtime")
                .join(language)
                .join("lsp")
                .join(BIN_LSP)
                .is_file(),
            "language server for {language} is bundled"
        );
    }
    for entry in servers {
        let file = entry["file"].as_str().expect("file");
        assert!(
            root.join(file).is_file(),
            "manifest references missing {file}"
        );
        assert_eq!(
            entry["sha256"].as_str().map(str::len),
            Some(64),
            "bad digest for {file}"
        );
    }
}
