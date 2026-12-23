/**
 * Monaco bridge to the bundled `swalang-lsp` servers.
 *
 * The Rust side owns the processes and the JSON-RPC framing; this module turns
 * its answers into Monaco providers and editor markers.
 */
import { listen } from "@tauri-apps/api/event";
import * as monaco from "monaco-editor";

import { api, isTauri, type Diagnostic, type PublishDiagnostics } from "./api";
import { LANGUAGE_ID } from "./monaco";
import {
  pathToUri,
  toCompletionSuggestion,
  toMarkers,
  toMonacoRange,
  type WireCompletionItem,
} from "./lspProtocol";

export type Dialect = "en" | "sw";

let dialect: Dialect = "en";

export function currentDialect(): Dialect {
  return dialect;
}

const tracked = new Map<string, { model: monaco.editor.ITextModel; path: string }>();
const timers = new Map<string, ReturnType<typeof setTimeout>>();

function wordRange(model: monaco.editor.ITextModel, position: monaco.Position): monaco.IRange {
  const word = model.getWordUntilPosition(position);
  return {
    startLineNumber: position.lineNumber,
    startColumn: word.startColumn,
    endLineNumber: position.lineNumber,
    endColumn: word.endColumn,
  };
}

function trackedPath(model: monaco.editor.ITextModel): string | null {
  const uri = model.uri.toString();
  for (const entry of tracked.values()) {
    if (entry.model === model) return entry.path;
  }
  return uri.startsWith("file://") ? uri.slice("file://".length) : null;
}

async function request<T>(method: string, params: unknown): Promise<T | null> {
  if (!isTauri()) return null;
  try {
    return await api.lspRequest<T>(dialect, method, params);
  } catch (error) {
    console.warn(`swalang-lsp ${method} failed`, error);
    return null;
  }
}

let registered = false;

export function registerLspProviders(): void {
  if (registered) return;
  registered = true;

  monaco.languages.registerCompletionItemProvider(LANGUAGE_ID, {
    triggerCharacters: [".", "(", ","],
    provideCompletionItems: async (model, position) => {
      const path = trackedPath(model);
      if (!path) return { suggestions: [] };
      const result = await request<{ items?: WireCompletionItem[] } | WireCompletionItem[]>(
        "textDocument/completion",
        {
          textDocument: { uri: pathToUri(path) },
          position: { line: position.lineNumber - 1, character: position.column - 1 },
        },
      );
      if (!result) return { suggestions: [] };
      const items = Array.isArray(result) ? result : (result.items ?? []);
      const fallback = wordRange(model, position);
      return {
        suggestions: items.map((item) => toCompletionSuggestion(item, fallback)),
      };
    },
  });

  monaco.languages.registerHoverProvider(LANGUAGE_ID, {
    provideHover: async (model, position) => {
      const path = trackedPath(model);
      if (!path) return null;
      const result = await request<{
        contents: string | { kind: string; value: string } | Array<string | { value: string }>;
        range?: Diagnostic["range"];
      }>("textDocument/hover", {
        textDocument: { uri: pathToUri(path) },
        position: { line: position.lineNumber - 1, character: position.column - 1 },
      });
      if (!result) return null;
      const contents = Array.isArray(result.contents) ? result.contents : [result.contents];
      const value = contents
        .map((entry) => (typeof entry === "string" ? entry : entry.value))
        .join("\n\n");
      if (!value.trim()) return null;
      return {
        contents: [{ value }],
        range: result.range ? toMonacoRange(result.range) : undefined,
      };
    },
  });

  monaco.languages.registerDefinitionProvider(LANGUAGE_ID, {
    provideDefinition: async (model, position) => {
      const path = trackedPath(model);
      if (!path) return null;
      const result = await request<
        | { uri: string; range: Diagnostic["range"] }
        | Array<{ uri: string; range: Diagnostic["range"] }>
        | null
      >("textDocument/definition", {
        textDocument: { uri: pathToUri(path) },
        position: { line: position.lineNumber - 1, character: position.column - 1 },
      });
      if (!result) return null;
      const locations = Array.isArray(result) ? result : [result];
      return locations
        .filter((location) => location && location.uri)
        .map((location) => ({
          uri: monaco.Uri.parse(location.uri),
          range: toMonacoRange(location.range),
        }));
    },
  });

  monaco.languages.registerRenameProvider(LANGUAGE_ID, {
    resolveRenameLocation: async (model, position) => {
      const path = trackedPath(model);
      if (!path) throw new Error("no document");
      const result = await request<{ range: Diagnostic["range"]; placeholder?: string } | null>(
        "textDocument/prepareRename",
        {
          textDocument: { uri: pathToUri(path) },
          position: { line: position.lineNumber - 1, character: position.column - 1 },
        },
      );
      if (!result) throw new Error("this symbol cannot be renamed");
      return { range: toMonacoRange(result.range), text: result.placeholder ?? model.getWordAtPosition(position)?.word ?? "" };
    },
    provideRenameEdits: async (model, position, newName) => {
      const path = trackedPath(model);
      if (!path) return null;
      const result = await request<{ changes?: Record<string, Array<{ range: Diagnostic["range"]; newText: string }>> }>(
        "textDocument/rename",
        {
          textDocument: { uri: pathToUri(path) },
          position: { line: position.lineNumber - 1, character: position.column - 1 },
          newName,
        },
      );
      if (!result?.changes) return null;
      const edits: monaco.languages.IWorkspaceTextEdit[] = Object.entries(result.changes).flatMap(
        ([uri, changes]) =>
          changes.map((change) => ({
            resource: monaco.Uri.parse(uri),
            versionId: undefined,
            textEdit: { range: toMonacoRange(change.range), text: change.newText },
          })),
      );
      return { edits };
    },
  });

  monaco.languages.registerDocumentFormattingEditProvider(LANGUAGE_ID, {
    provideDocumentFormattingEdits: async (model) => {
      const path = trackedPath(model);
      if (!path) return [];
      const result = await request<Array<{ range: Diagnostic["range"]; newText: string }> | null>(
        "textDocument/formatting",
        {
          textDocument: { uri: pathToUri(path) },
          options: { tabSize: 4, insertSpaces: false },
        },
      );
      if (!result) return [];
      return result.map((edit) => ({ range: toMonacoRange(edit.range), text: edit.newText }));
    },
  });

  if (isTauri()) {
    void listen<PublishDiagnostics>("lsp:diagnostics", (event) => {
      const payload = event.payload;
      const entry = tracked.get(payload.uri);
      if (!entry) return;
      monaco.editor.setModelMarkers(
        entry.model,
        "swalang-lsp",
        toMarkers(payload.diagnostics, entry.model.getLineCount()),
      );
    });
  }
}

/** Sends `didOpen` and keeps the server in sync while the model is edited. */
export function trackDocument(path: string, model: monaco.editor.ITextModel): () => void {
  if (!isTauri()) return () => {};
  const uri = pathToUri(path);
  tracked.set(uri, { model, path });

  void api.lspOpen(dialect, path, model.getValue()).catch((error) => {
    console.warn("swalang-lsp didOpen failed", error);
  });

  const change = model.onDidChangeContent(() => {
    const pending = timers.get(uri);
    if (pending) clearTimeout(pending);
    timers.set(
      uri,
      setTimeout(() => {
        timers.delete(uri);
        void api.lspChange(dialect, path, model.getValue()).catch((error) => {
          console.warn("swalang-lsp didChange failed", error);
        });
      }, 200),
    );
  });

  return () => {
    change.dispose();
    const pending = timers.get(uri);
    if (pending) clearTimeout(pending);
    timers.delete(uri);
    tracked.delete(uri);
    monaco.editor.setModelMarkers(model, "swalang-lsp", []);
    void api.lspClose(dialect, path).catch(() => undefined);
  };
}

/** Switches keyword sets: every open document moves to the other server. */
export function setLspDialect(next: Dialect): void {
  if (next === dialect) return;
  const previous = dialect;
  dialect = next;
  for (const { model, path } of tracked.values()) {
    monaco.editor.setModelMarkers(model, "swalang-lsp", []);
    void api.lspClose(previous, path).catch(() => undefined);
    void api.lspOpen(next, path, model.getValue()).catch(() => undefined);
  }
}
