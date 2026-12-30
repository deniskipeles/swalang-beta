import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { open as openDialog, save as saveDialog } from "@tauri-apps/plugin-dialog";

import {
  api,
  isTauri,
  type ExampleEntry,
  type RuntimeInfo,
  type TreeNode,
} from "./lib/api";
import { extractDiagnostics, type OutputChunk } from "./lib/output";
import { EditorPane, type Tab } from "./components/EditorPane";
import { ExamplesPane } from "./components/ExamplesPane";
import { DocsPane } from "./components/DocsPane";
import { FileTree } from "./components/FileTree";
import { OutputPane, chunkText, type BottomTab, type RunStatus } from "./components/OutputPane";
import { TerminalPane } from "./components/TerminalPane";
import { Toolbar } from "./components/Toolbar";
import { registerLspProviders, setLspDialect } from "./lib/lsp";

type SidebarTab = "files" | "docs" | "examples";
type Language = "en" | "sw";
type Engine = "interpreter" | "vm";

const MAX_OUTPUT_CHARS = 600_000;

let tabSequence = 0;
const nextTabId = () => `tab-${++tabSequence}`;

function basename(path: string): string {
  const parts = path.split(/[\\/]/);
  return parts[parts.length - 1] || path;
}

export default function App() {
  const [info, setInfo] = useState<RuntimeInfo | null>(null);
  const [bootError, setBootError] = useState<string | null>(null);
  const [project, setProject] = useState<{ root: string; name: string } | null>(null);
  const [tree, setTree] = useState<TreeNode[]>([]);
  const [examples, setExamples] = useState<ExampleEntry[]>([]);
  const [examplesError, setExamplesError] = useState<string | null>(null);
  const [examplesLoaded, setExamplesLoaded] = useState(false);
  const [tabs, setTabs] = useState<Tab[]>([]);
  const [activeId, setActiveId] = useState<string | null>(null);
  // Examples are bundled, so they give a new user something to run immediately.
  const [sidebar, setSidebar] = useState<SidebarTab>("examples");
  const [language, setLanguage] = useState<Language>("en");
  const [engine, setEngine] = useState<Engine>("interpreter");
  const [chunks, setChunks] = useState<OutputChunk[]>([]);
  const [status, setStatus] = useState<RunStatus>({ status: "idle" });
  const [stdin, setStdin] = useState("");
  const [cursor, setCursor] = useState({ line: 1, column: 1 });
  const [theme, setTheme] = useState<"dark" | "light">(
    () => (localStorage.getItem("swalang.theme") as "dark" | "light") ?? "dark",
  );
  const [toast, setToast] = useState<string | null>(null);
  const [outputHeight, setOutputHeight] = useState(240);
  const [panel, setPanel] = useState<BottomTab>("output");
  const [lspServers, setLspServers] = useState<string[]>([]);
  const [contextMenu, setContextMenu] = useState<{ x: number; y: number } | null>(null);
  const contextMenuRef = useRef<HTMLDivElement | null>(null);

  const activeTab = useMemo(() => tabs.find((tab) => tab.id === activeId) ?? null, [tabs, activeId]);
  const diagnostics = useMemo(
    () => extractDiagnostics(chunks.filter((chunk) => chunk.stream === "stderr").map((c) => c.text).join("")),
    [chunks],
  );

  const notify = useCallback((message: string) => {
    setToast(message);
  }, []);

  useEffect(() => {
    registerLspProviders();
  }, []);

  useEffect(() => {
    setLspDialect(language);
  }, [language]);

  useEffect(() => {
    if (!isTauri()) return undefined;
    void api.lspSetWorkspace(project?.root ?? null).catch(() => undefined);
    const timer = setInterval(() => {
      void api
        .lspStatus()
        .then((status) => setLspServers(status.servers.filter((s) => s.running).map((s) => s.language)))
        .catch(() => setLspServers([]));
    }, 4000);
    void api
      .lspStatus()
      .then((status) => setLspServers(status.servers.filter((s) => s.running).map((s) => s.language)))
      .catch(() => setLspServers([]));
    return () => clearInterval(timer);
  }, [project?.root]);

  useEffect(() => {
    if (!toast) return;
    const timer = setTimeout(() => setToast(null), 5000);
    return () => clearTimeout(timer);
  }, [toast]);

  useEffect(() => {
    document.documentElement.dataset.theme = theme;
    localStorage.setItem("swalang.theme", theme);
  }, [theme]);

  useEffect(() => {
    if (!isTauri()) {
      setBootError(
        "Swalang Studio is a desktop app. Start it with `npm run tauri dev` instead of opening the dev server in a browser.",
      );
      return;
    }
    api
      .runtimeInfo()
      .then(setInfo)
      .catch((err: Error) => setBootError(err.message));
    api
      .projectRoot()
      .then(async (current) => {
        if (!current) return;
        setProject(current);
        setTree(await api.listTree());
      })
      .catch(() => undefined);
    api
      .listExamples()
      .then(setExamples)
      .catch((err: Error) => setExamplesError(err.message))
      .finally(() => setExamplesLoaded(true));
  }, []);

  const appendChunk = useCallback((chunk: OutputChunk) => {
    setChunks((previous) => {
      const next = [...previous, chunk];
      let total = next.reduce((sum, item) => sum + item.text.length, 0);
      while (total > MAX_OUTPUT_CHARS && next.length > 1) {
        const removed = next.shift();
        total -= removed ? removed.text.length : 0;
      }
      return next;
    });
  }, []);

  const addTab = useCallback((tab: Tab) => {
    setTabs((previous) => [...previous, tab]);
    setActiveId(tab.id);
  }, []);

  const openPath = useCallback(
    async (path: string, options: { hint?: Language | null; kind?: Tab["kind"] } = {}) => {
      const existing = tabs.find((tab) => tab.path === path);
      if (existing) {
        setActiveId(existing.id);
        return;
      }
      const inferred =
        options.hint ?? (/\.swa?$/i.test(path) ? "sw" : /\.py$/i.test(path) ? "en" : null);
      if (inferred) setLanguage(inferred);
      try {
        const file = await api.readTextFile(path);
        addTab({
          id: nextTabId(),
          title: basename(path),
          path,
          content: file.content,
          savedContent: file.content,
          hint: inferred,
          kind: options.kind ?? "file",
        });
      } catch (err) {
        notify((err as Error).message);
      }
    },
    [addTab, notify, tabs],
  );

  // A file passed on the command line opens once the example index has loaded,
  // so a Swahili example also selects the Swahili runtime.
  const [launchFile, setLaunchFile] = useState<string | null>(null);
  useEffect(() => {
    if (!isTauri()) return;
    void api.launchPath().then(setLaunchFile).catch(() => undefined);
  }, []);

  useEffect(() => {
    if (!launchFile || !examplesLoaded) return;
    const normalized = launchFile.replace(/\\/g, "/");
    const tail = normalized.includes("/examples/")
      ? normalized.slice(normalized.lastIndexOf("/examples/") + 1)
      : normalized;
    const example =
      examples.find(
        (entry) =>
          entry.path.replace(/\\/g, "/") === normalized ||
          entry.path.replace(/\\/g, "/").endsWith(tail),
      ) ?? null;
    const hint: Language | null = example ? (example.language === "sw" ? "sw" : "en") : null;
    if (hint) setLanguage(hint);
    void api.grantPath(launchFile).catch(() => undefined);
    void openPath(launchFile, { hint, kind: example ? "example" : "file" });
    setLaunchFile(null);
  }, [examples, examplesLoaded, launchFile, openPath]);

  const saveTab = useCallback(async (tab: Tab) => {
    if (!tab.path) return;
    await api.writeTextFile(tab.path, tab.content);
    setTabs((previous) =>
      previous.map((item) => (item.id === tab.id ? { ...item, savedContent: item.content } : item)),
    );
  }, []);

  const saveActive = useCallback(async () => {
    if (!activeTab) return;
    try {
      await saveTab(activeTab);
      notify(`Saved ${activeTab.title}`);
    } catch (err) {
      notify((err as Error).message);
    }
  }, [activeTab, notify, saveTab]);

  const saveActiveAs = useCallback(async () => {
    if (!activeTab) return;
    try {
      const target = await saveDialog({
        title: "Save Swalang file",
        defaultPath: activeTab.path ?? (language === "sw" ? "program.sw" : "program.py"),
        filters: [{ name: "Swalang", extensions: ["py", "sw", "swa"] }],
      });
      if (!target) return;
      await api.grantPath(target);
      await api.writeTextFile(target, activeTab.content);
      setTabs((previous) =>
        previous.map((item) =>
          item.id === activeTab.id
            ? {
                ...item,
                path: target,
                title: basename(target),
                savedContent: item.content,
                kind: "file",
              }
            : item,
        ),
      );
      notify(`Saved ${basename(target)}`);
    } catch (err) {
      notify((err as Error).message);
    }
  }, [activeTab, language, notify]);

  const newFile = useCallback(async () => {
    try {
      const path = await api.scratchPath(language);
      addTab({
        id: nextTabId(),
        title: basename(path),
        path,
        content: "",
        savedContent: "",
        hint: language,
        kind: "scratch",
      });
    } catch (err) {
      notify((err as Error).message);
    }
  }, [addTab, language, notify]);

  const openFile = useCallback(async () => {
    try {
      const picked = await openDialog({
        multiple: false,
        title: "Open Swalang file",
        filters: [
          { name: "Swalang", extensions: ["py", "sw", "swa"] },
          { name: "All files", extensions: ["*"] },
        ],
      });
      if (typeof picked !== "string") return;
      await api.grantPath(picked);
      await openPath(picked);
    } catch (err) {
      notify((err as Error).message);
    }
  }, [notify, openPath]);

  const openFolder = useCallback(async () => {
    try {
      const picked = await openDialog({
        directory: true,
        multiple: false,
        title: "Open Swalang project folder",
      });
      if (typeof picked !== "string") return;
      const opened = await api.setProjectRoot(picked);
      setProject(opened);
      setTree(await api.listTree());
      setSidebar("files");
    } catch (err) {
      notify((err as Error).message);
    }
  }, [notify]);

  const closeTab = useCallback(
    (id: string) => {
      const tab = tabs.find((item) => item.id === id);
      if (!tab) return;
      if (tab.content !== tab.savedContent && !window.confirm(`Close ${tab.title} without saving?`)) {
        return;
      }
      setTabs((previous) => previous.filter((item) => item.id !== id));
      if (activeId === id) {
        const index = tabs.findIndex((item) => item.id === id);
        const next = tabs[index + 1] ?? tabs[index - 1] ?? null;
        setActiveId(next ? next.id : null);
      }
    },
    [activeId, tabs],
  );

  const runActive = useCallback(async () => {
    if (!activeTab || !activeTab.path) {
      notify("Open or create a file before running.");
      return;
    }
    if (status.status === "running") return;
    try {
      if (activeTab.content !== activeTab.savedContent) {
        await saveTab(activeTab);
      }
    } catch (err) {
      notify(`Cannot run: ${(err as Error).message}`);
      return;
    }
    const startedAt = performance.now();
    setChunks([
      {
        stream: "meta",
        text: `$ swalang ${activeTab.path}   (${language} / ${engine})\n`,
      },
    ]);
    setStatus({ status: "running", script: activeTab.path, startedAt });
    try {
      await api.runProgram(
        {
          language,
          engine,
          path: activeTab.path,
          stdin: stdin.length > 0 ? stdin : null,
        },
        (event) => {
          switch (event.kind) {
            case "stdout":
            case "stderr": {
              const chunk = chunkText(event);
              if (chunk) appendChunk(chunk);
              break;
            }
            case "exit":
              setStatus({
                status: "done",
                code: event.code,
                durationMs: event.durationMs,
                timedOut: event.timedOut,
              });
              break;
            case "failed":
              appendChunk({ stream: "stderr", text: `${event.message}\n` });
              setStatus({
                status: "done",
                code: null,
                durationMs: performance.now() - startedAt,
                timedOut: false,
              });
              break;
            default:
              break;
          }
        },
      );
    } catch (err) {
      appendChunk({ stream: "stderr", text: `${(err as Error).message}\n` });
      setStatus({
        status: "done",
        code: null,
        durationMs: performance.now() - startedAt,
        timedOut: false,
      });
    }
  }, [activeTab, appendChunk, engine, language, notify, saveTab, status.status, stdin]);

  const stopRun = useCallback(async () => {
    try {
      await api.stopProgram();
    } catch (err) {
      notify((err as Error).message);
    }
  }, [notify]);

  const openExample = useCallback(
    async (example: ExampleEntry) => {
      setLanguage(example.language === "sw" ? "sw" : "en");
      await openPath(example.path, { hint: example.language === "sw" ? "sw" : "en", kind: "example" });
    },
    [openPath],
  );

  const actions = useRef({ runActive, saveActive, saveActiveAs, newFile, openFile, openFolder });
  actions.current = { runActive, saveActive, saveActiveAs, newFile, openFile, openFolder };

  useEffect(() => {
    const handler = (event: KeyboardEvent) => {
      if (event.key === "F1") {
        event.preventDefault();
        setSidebar("docs");
        return;
      }
      const mod = event.ctrlKey || event.metaKey;
      if (!mod) return;
      if (event.key === "`") {
        event.preventDefault();
        setPanel((current) => (current === "terminal" ? "output" : "terminal"));
        return;
      }
      const key = event.key.toLowerCase();
      if (key === "enter") {
        event.preventDefault();
        void actions.current.runActive();
      } else if (key === "s") {
        event.preventDefault();
        void actions.current.saveActive();
      } else if (key === "n") {
        event.preventDefault();
        void actions.current.newFile();
      } else if (key === "o") {
        event.preventDefault();
        void actions.current.openFile();
      }
    };
    window.addEventListener("keydown", handler);
    return () => window.removeEventListener("keydown", handler);
  }, []);

  // The webview otherwise shows the browser's page menu. Monaco keeps its own
  // editor menu (cut/copy/command palette); everywhere else gets IDE actions.
  useEffect(() => {
    const close = () => setContextMenu(null);
    const onContextMenu = (event: MouseEvent) => {
      event.preventDefault();
      const target = event.target as Element | null;
      if (target?.closest(".monaco-editor")) {
        setContextMenu(null);
        return;
      }
      if (target?.closest(".context-menu")) return;
      const width = 232;
      const height = 380;
      setContextMenu({
        x: Math.max(8, Math.min(event.clientX, window.innerWidth - width - 8)),
        y: Math.max(8, Math.min(event.clientY, window.innerHeight - height - 8)),
      });
    };
    const onPointerDown = (event: MouseEvent) => {
      if (!contextMenuRef.current?.contains(event.target as Node)) close();
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") close();
    };
    document.addEventListener("contextmenu", onContextMenu);
    document.addEventListener("mousedown", onPointerDown);
    document.addEventListener("keydown", onKeyDown);
    window.addEventListener("blur", close);
    window.addEventListener("resize", close);
    return () => {
      document.removeEventListener("contextmenu", onContextMenu);
      document.removeEventListener("mousedown", onPointerDown);
      document.removeEventListener("keydown", onKeyDown);
      window.removeEventListener("blur", close);
      window.removeEventListener("resize", close);
    };
  }, []);

  const startResize = (event: React.MouseEvent) => {
    event.preventDefault();
    const startY = event.clientY;
    const startHeight = outputHeight;
    const move = (moveEvent: MouseEvent) => {
      const next = Math.min(Math.max(startHeight + (startY - moveEvent.clientY), 120), window.innerHeight - 260);
      setOutputHeight(next);
    };
    const up = () => {
      window.removeEventListener("mousemove", move);
      window.removeEventListener("mouseup", up);
    };
    window.addEventListener("mousemove", move);
    window.addEventListener("mouseup", up);
  };

  const availableRuntimes = info?.runtimes.filter((entry) => entry.available).length ?? 0;

  return (
    <div className="app">
      <Toolbar
        info={info}
        language={language}
        engine={engine}
        running={status.status === "running"}
        canRun={Boolean(activeTab?.path)}
        theme={theme}
        onLanguage={setLanguage}
        onEngine={setEngine}
        onRun={() => void runActive()}
        onStop={() => void stopRun()}
        onSave={() => void saveActive()}
        onSaveAs={() => void saveActiveAs()}
        onNewFile={() => void newFile()}
        onOpenFile={() => void openFile()}
        onOpenFolder={() => void openFolder()}
        onToggleTheme={() => setTheme(theme === "dark" ? "light" : "dark")}
        onShowDocs={() => setSidebar("docs")}
      />

      {bootError && <div className="boot-banner">{bootError}</div>}
      {info && availableRuntimes < 4 && (
        <div className="boot-banner warn">
          Only {availableRuntimes} of 4 runtimes were found in {info.resourcesRoot || "the bundle"}. Run{" "}
          <code>npm run resources</code> and restart.
        </div>
      )}

      <div className="workspace">
        <aside className="sidebar">
          <nav className="sidebar-tabs" role="tablist">
            {(["files", "examples", "docs"] as SidebarTab[]).map((tab) => (
              <button
                key={tab}
                role="tab"
                aria-selected={sidebar === tab}
                className={sidebar === tab ? "active" : ""}
                onClick={() => setSidebar(tab)}
              >
                {tab === "files" ? "Explorer" : tab === "docs" ? "Docs" : "Examples"}
              </button>
            ))}
          </nav>
          <div className="sidebar-body">
            {sidebar === "files" && (
              <FileTree nodes={tree} root={project?.root ?? null} onOpen={(path) => void openPath(path)} activePath={activeTab?.path ?? null} />
            )}
            {sidebar === "examples" && (
              <ExamplesPane examples={examples} error={examplesError} onOpen={(example) => void openExample(example)} />
            )}
            {sidebar === "docs" && <DocsPane />}
          </div>
        </aside>

        <main className="main-area">
          <div className="editor-wrap">
            <EditorPane
              tabs={tabs}
              activeId={activeId}
              theme={theme}
              diagnostics={diagnostics}
              onSelect={setActiveId}
              onClose={closeTab}
              onChange={(id, content) =>
                setTabs((previous) => previous.map((tab) => (tab.id === id ? { ...tab, content } : tab)))
              }
              onCursor={(line, column) => setCursor({ line, column })}
              onSave={() => void saveActive()}
              onRun={() => void runActive()}
            />
          </div>
          <div className="output-resizer" onMouseDown={startResize} role="separator" aria-orientation="horizontal" />
          <div className="output-wrap" style={{ height: outputHeight }}>
            <OutputPane
              chunks={chunks}
              status={status}
              stdin={stdin}
              onStdin={setStdin}
              onClear={() => setChunks([])}
              onStop={() => void stopRun()}
              tab={panel}
              onTab={setPanel}
              terminal={
                <TerminalPane cwd={project?.root ?? null} theme={theme} active={panel === "terminal"} />
              }
            />
          </div>
        </main>
      </div>

      <footer className="status-bar">
        <span>{project ? `📁 ${project.name}` : "No folder"}</span>
        <span className="sep">|</span>
        <span>
          {language === "sw" ? "Kiswahili" : "English"} · {engine === "vm" ? "VM" : "Interpreter"}
        </span>
        <span className="sep">|</span>
        <span>
          Ln {cursor.line}, Col {cursor.column}
        </span>
        <span className="sep">|</span>
        <span
          className={`lsp-status ${lspServers.includes(language) ? "on" : "off"}`}
          title={
            lspServers.includes(language)
              ? `swalang-lsp (${language}) is analysing this file`
              : "The language server starts when you edit a file"
          }
        >
          <span className="dot" /> LSP {lspServers.includes(language) ? "on" : "idle"}
        </span>
        <span className="status-fill" />
        <span title={info?.resourcesRoot}>{info ? `Swalang ${info.version}` : "runtime unknown"}</span>
      </footer>

      {contextMenu && (
        <div
          ref={contextMenuRef}
          className="context-menu"
          role="menu"
          style={{ left: contextMenu.x, top: contextMenu.y }}
        >
          <button
            role="menuitem"
            disabled={!activeTab?.path || status.status === "running"}
            onClick={() => {
              setContextMenu(null);
              void actions.current.runActive();
            }}
          >
            <span>Run</span>
            <kbd>Ctrl+Enter</kbd>
          </button>
          <button
            role="menuitem"
            disabled={!activeTab?.path || activeTab.content === activeTab.savedContent}
            onClick={() => {
              setContextMenu(null);
              void actions.current.saveActive();
            }}
          >
            <span>Save</span>
            <kbd>Ctrl+S</kbd>
          </button>
          <button
            role="menuitem"
            disabled={!activeTab}
            onClick={() => {
              setContextMenu(null);
              void actions.current.saveActiveAs();
            }}
          >
            <span>Save As…</span>
          </button>
          <div className="context-menu-separator" role="separator" />
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              void actions.current.newFile();
            }}
          >
            <span>New File</span>
            <kbd>Ctrl+N</kbd>
          </button>
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              void actions.current.openFile();
            }}
          >
            <span>Open File…</span>
            <kbd>Ctrl+O</kbd>
          </button>
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              void actions.current.openFolder();
            }}
          >
            <span>Open Folder…</span>
          </button>
          <div className="context-menu-separator" role="separator" />
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              setSidebar("docs");
            }}
          >
            <span>Show Documentation</span>
            <kbd>F1</kbd>
          </button>
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              setPanel((current) => (current === "terminal" ? "output" : "terminal"));
            }}
          >
            <span>{panel === "terminal" ? "Show Output" : "Show Terminal"}</span>
            <kbd>Ctrl+`</kbd>
          </button>
          <button
            role="menuitem"
            onClick={() => {
              setContextMenu(null);
              setTheme(theme === "dark" ? "light" : "dark");
            }}
          >
            <span>Toggle {theme === "dark" ? "Light" : "Dark"} Theme</span>
          </button>
        </div>
      )}

      {toast && (
        <div className="toast" role="status" onClick={() => setToast(null)}>
          {toast}
        </div>
      )}
    </div>
  );
}
