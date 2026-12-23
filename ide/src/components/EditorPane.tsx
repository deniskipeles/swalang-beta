import { useEffect, useRef } from "react";
import Editor, { type OnMount } from "@monaco-editor/react";
import * as monaco from "monaco-editor";

import { LANGUAGE_ID } from "../lib/monaco";
import { trackDocument } from "../lib/lsp";
import type { Diagnostic } from "../lib/output";

export interface Tab {
  id: string;
  title: string;
  path: string | null;
  content: string;
  savedContent: string;
  /** "en" / "sw" for example programs, null for user code. */
  hint: "en" | "sw" | null;
  kind: "file" | "example" | "scratch";
}

interface Props {
  tabs: Tab[];
  activeId: string | null;
  theme: "dark" | "light";
  diagnostics: Diagnostic[];
  onSelect: (id: string) => void;
  onClose: (id: string) => void;
  onChange: (id: string, content: string) => void;
  onCursor: (line: number, column: number) => void;
  onSave: () => void;
  onRun: () => void;
}

/** Documents that are not on disk yet still need a stable URI for the server. */
export function documentPath(tab: Pick<Tab, "id" | "path">): string {
  return tab.path ?? `/swalang-studio/scratch/${tab.id}.py`;
}

export function EditorPane(props: Props) {
  const editorRef = useRef<monaco.editor.IStandaloneCodeEditor | null>(null);
  const active = props.tabs.find((tab) => tab.id === props.activeId) ?? null;
  const untrack = useRef<(() => void) | null>(null);

  const mount: OnMount = (editor) => {
    editorRef.current = editor;
    editor.onDidChangeCursorPosition((event) => {
      props.onCursor(event.position.lineNumber, event.position.column);
    });
    editor.addCommand(monaco.KeyMod.CtrlCmd | monaco.KeyCode.Enter, () => props.onRun());
    editor.addCommand(monaco.KeyMod.CtrlCmd | monaco.KeyCode.KeyS, () => props.onSave());

    const model = editor.getModel();
    if (model && active) {
      untrack.current?.();
      untrack.current = trackDocument(documentPath(active), model);
    }
  };

  useEffect(
    () => () => {
      untrack.current?.();
      untrack.current = null;
    },
    [],
  );

  useEffect(() => {
    const model = editorRef.current?.getModel();
    if (!model) return;
    monaco.editor.setModelMarkers(
      model,
      "swalang",
      props.diagnostics.map((diagnostic) => {
        const line = Math.min(Math.max(1, diagnostic.line), model.getLineCount());
        return {
          severity: monaco.MarkerSeverity.Error,
          message: diagnostic.message,
          startLineNumber: line,
          startColumn: 1,
          endLineNumber: line,
          endColumn: model.getLineMaxColumn(line),
        };
      }),
    );
  }, [props.diagnostics, props.activeId]);

  return (
    <section className="editor-pane">
      <div className="tab-bar" role="tablist">
        {props.tabs.map((tab) => {
          const dirty = tab.content !== tab.savedContent;
          return (
            <div
              key={tab.id}
              role="tab"
              aria-selected={tab.id === props.activeId}
              className={`tab ${tab.id === props.activeId ? "active" : ""}`}
              onClick={() => props.onSelect(tab.id)}
              onAuxClick={(event) => {
                if (event.button === 1) props.onClose(tab.id);
              }}
              title={tab.path ?? tab.title}
            >
              {tab.hint && (
                <span className={`lang-dot ${tab.hint}`} title={tab.hint === "sw" ? "Swahili" : "English"} />
              )}
              <span className="tab-title">{tab.title}</span>
              {dirty && <span className="dirty-dot" aria-label="unsaved" />}
              <button
                className="tab-close"
                aria-label={`Close ${tab.title}`}
                onClick={(event) => {
                  event.stopPropagation();
                  props.onClose(tab.id);
                }}
              >
                ×
              </button>
            </div>
          );
        })}
        <div className="tab-bar-fill" />
      </div>
      {active ? (
        <Editor
          key={active.id}
          path={active.path ?? active.id}
          defaultLanguage={LANGUAGE_ID}
          value={active.content}
          theme={props.theme === "dark" ? "swalang-dark" : "swalang-light"}
          onChange={(value) => props.onChange(active.id, value ?? "")}
          onMount={mount}
          options={{
            fontFamily:
              "'JetBrains Mono', 'Fira Code', 'Cascadia Code', ui-monospace, SFMono-Regular, Menlo, monospace",
            fontSize: 14,
            fontLigatures: true,
            minimap: { enabled: false },
            scrollBeyondLastLine: false,
            renderWhitespace: "selection",
            smoothScrolling: true,
            cursorBlinking: "smooth",
            padding: { top: 12, bottom: 12 },
            tabSize: 4,
            insertSpaces: false,
            automaticLayout: true,
            bracketPairColorization: { enabled: true },
            guides: { indentation: true },
          }}
        />
      ) : (
        <div className="empty-state">
          <h2>Swalang Studio</h2>
          <p>Open a folder, pick an example, or create a new file to start.</p>
          <ul>
            <li>
              <kbd>Ctrl</kbd> + <kbd>Enter</kbd> runs the active file
            </li>
            <li>
              <kbd>Ctrl</kbd> + <kbd>S</kbd> saves
            </li>
            <li>Both English and Swahili keyword sets are built in.</li>
          </ul>
        </div>
      )}
    </section>
  );
}
