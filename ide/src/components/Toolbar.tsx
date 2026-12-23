import type { RuntimeInfo } from "../lib/api";

interface Props {
  info: RuntimeInfo | null;
  language: "en" | "sw";
  engine: "interpreter" | "vm";
  running: boolean;
  canRun: boolean;
  theme: "dark" | "light";
  onLanguage: (language: "en" | "sw") => void;
  onEngine: (engine: "interpreter" | "vm") => void;
  onRun: () => void;
  onStop: () => void;
  onSave: () => void;
  onSaveAs: () => void;
  onNewFile: () => void;
  onOpenFile: () => void;
  onOpenFolder: () => void;
  onToggleTheme: () => void;
  onShowDocs: () => void;
}

export function Toolbar(props: Props) {
  const available = props.info?.runtimes.filter((entry) => entry.available) ?? [];
  const runtimeMissing = props.info !== null && available.length < 4;
  const servers = props.info?.languageServers ?? [];
  const lspMissing = props.info !== null && servers.filter((entry) => entry.available).length < servers.length;

  return (
    <header className="toolbar">
      <div className="brand">
        <span className="brand-mark">&gt;_</span>
        <span className="brand-name">Swalang Studio</span>
      </div>

      <div className="toolbar-group">
        <button className="ghost" onClick={props.onNewFile} title="New file (Ctrl+N)">
          New
        </button>
        <button className="ghost" onClick={props.onOpenFile} title="Open file (Ctrl+O)">
          Open
        </button>
        <button className="ghost" onClick={props.onOpenFolder} title="Open folder (Ctrl+K Ctrl+O)">
          Folder
        </button>
        <button className="ghost" onClick={props.onSave} title="Save (Ctrl+S)">
          Save
        </button>
        <button className="ghost" onClick={props.onSaveAs} title="Save as…">
          Save as
        </button>
      </div>

      <div className="toolbar-group selectors">
        <label>
          <span>Language</span>
          <select
            value={props.language}
            onChange={(event) => props.onLanguage(event.target.value as "en" | "sw")}
            title="Keyword set used to tokenize and run the file"
          >
            <option value="en">English</option>
            <option value="sw">Swahili</option>
          </select>
        </label>
        <label>
          <span>Engine</span>
          <select
            value={props.engine}
            onChange={(event) => props.onEngine(event.target.value as "interpreter" | "vm")}
            title="Tree-walking interpreter or bytecode VM"
          >
            <option value="interpreter">Interpreter</option>
            <option value="vm">VM (bytecode)</option>
          </select>
        </label>
      </div>

      <div className="toolbar-group run-group">
        {props.running ? (
          <button className="primary stop" onClick={props.onStop}>
            Stop
          </button>
        ) : (
          <button className="primary" onClick={props.onRun} disabled={!props.canRun} title="Run (Ctrl+Enter)">
            ▶ Run
          </button>
        )}
      </div>

      <div className="toolbar-fill" />

      <div className="toolbar-group">
        <button
          className="ghost docs-button"
          onClick={props.onShowDocs}
          title="Swalang documentation, bundled offline (F1)"
        >
          <span aria-hidden="true">📖</span> Swalang Docs
        </button>
        <button
          className="ghost icon"
          onClick={props.onToggleTheme}
          title={props.theme === "dark" ? "Switch to light theme" : "Switch to dark theme"}
        >
          {props.theme === "dark" ? "☀" : "☾"}
        </button>
      </div>

      {runtimeMissing && (
        <span className="badge warn" title="Only some of the four runtimes are available">
          {available.length}/4 runtimes
        </span>
      )}
      {lspMissing && (
        <span className="badge warn" title="The language servers are missing from the bundle">
          no language server
        </span>
      )}
    </header>
  );
}
