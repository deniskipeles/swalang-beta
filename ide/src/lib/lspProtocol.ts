/**
 * Pure conversions between the LSP wire format and the shapes Monaco wants.
 *
 * Kept free of `monaco-editor` imports so they can be unit tested in jsdom; the
 * numbers are the enum values of `monaco.MarkerSeverity` and
 * `monaco.languages.CompletionItemKind`.
 */
import type * as monaco from "monaco-editor";

import type { Diagnostic } from "./api";

export const MarkerSeverity = {
  Hint: 1,
  Info: 2,
  Warning: 4,
  Error: 8,
} as const;

export const CompletionItemKind = {
  Method: 0,
  Function: 1,
  Constructor: 2,
  Field: 3,
  Variable: 4,
  Class: 5,
  Interface: 6,
  Module: 7,
  Property: 8,
  Unit: 9,
  Value: 10,
  Enum: 11,
  Keyword: 12,
  Snippet: 13,
  Color: 14,
  File: 15,
  Reference: 16,
  Folder: 17,
  EnumMember: 18,
  Constant: 19,
  Struct: 20,
  Event: 21,
  Operator: 22,
  TypeParameter: 23,
} as const;

export interface LspRange {
  start: { line: number; character: number };
  end: { line: number; character: number };
}

export interface WireCompletionItem {
  label: string;
  kind?: number;
  detail?: string;
  documentation?: string | { kind: string; value: string };
  insertText?: string;
  insertTextFormat?: number;
  sortText?: string;
  filterText?: string;
  textEdit?: { range: LspRange; newText: string };
}





/** `file://` URI exactly as the Rust side builds it. */
export function pathToUri(path: string): string {
  const encoded = Array.from(new TextEncoder().encode(path.startsWith("/") ? path : `/${path}`))
    .map((byte) =>
      (byte >= 0x30 && byte <= 0x39) ||
      (byte >= 0x41 && byte <= 0x5a) ||
      (byte >= 0x61 && byte <= 0x7a) ||
      byte === 0x2d ||
      byte === 0x2e ||
      byte === 0x5f ||
      byte === 0x7e ||
      byte === 0x2f
        ? String.fromCharCode(byte)
        : `%${byte.toString(16).toUpperCase().padStart(2, "0")}`,
    )
    .join("");
  return `file://${encoded}`;
}

/** Monaco ranges are 1-based; LSP positions are 0-based UTF-16. */
export function toMonacoRange(range: LspRange) {
  return {
    startLineNumber: range.start.line + 1,
    startColumn: range.start.character + 1,
    endLineNumber: range.end.line + 1,
    endColumn: range.end.character + 1,
  };
}

export function markerSeverity(severity?: number): monaco.MarkerSeverity {
  switch (severity) {
    case 2:
      return MarkerSeverity.Warning;
    case 3:
      return MarkerSeverity.Info;
    case 4:
      return MarkerSeverity.Hint;
    default:
      return MarkerSeverity.Error;
  }
}

/** Turns `publishDiagnostics` into markers, clamping ranges to the document. */
export function toMarkers(diagnostics: Diagnostic[], lineCount: number): monaco.editor.IMarkerData[] {
  const clamp = (line: number) => Math.min(Math.max(1, line), Math.max(1, lineCount));
  return diagnostics.map((diagnostic) => {
    const range = toMonacoRange(diagnostic.range);
    return {
      severity: markerSeverity(diagnostic.severity),
      message: diagnostic.message,
      code: diagnostic.code === undefined ? undefined : String(diagnostic.code),
      source: diagnostic.source,
      startLineNumber: clamp(range.startLineNumber),
      startColumn: range.startColumn,
      endLineNumber: clamp(range.endLineNumber),
      endColumn: range.endColumn,
    };
  });
}

const COMPLETION_KIND: Record<number, number> = {
  2: CompletionItemKind.Method,
  3: CompletionItemKind.Function,
  4: CompletionItemKind.Constructor,
  5: CompletionItemKind.Field,
  6: CompletionItemKind.Variable,
  7: CompletionItemKind.Class,
  8: CompletionItemKind.Interface,
  9: CompletionItemKind.Module,
  10: CompletionItemKind.Property,
  11: CompletionItemKind.Unit,
  12: CompletionItemKind.Value,
  13: CompletionItemKind.Enum,
  14: CompletionItemKind.Keyword,
  15: CompletionItemKind.Snippet,
  21: CompletionItemKind.Constant,
  22: CompletionItemKind.Struct,
  23: CompletionItemKind.Event,
  24: CompletionItemKind.Operator,
  25: CompletionItemKind.TypeParameter,
};

export function toCompletionSuggestion(
  item: WireCompletionItem,
  fallbackRange: monaco.IRange,
): monaco.languages.CompletionItem {
  const documentation = item.documentation
    ? { value: typeof item.documentation === "string" ? item.documentation : item.documentation.value }
    : undefined;
  return {
    label: item.label,
    kind: (COMPLETION_KIND[item.kind ?? 1] ?? 0) as monaco.languages.CompletionItemKind,
    detail: item.detail,
    documentation,
    insertText: item.textEdit?.newText ?? item.insertText ?? item.label,
    insertTextRules:
      item.insertTextFormat === 2
        ? (2 as monaco.languages.CompletionItemInsertTextRule)
        : undefined,
    filterText: item.filterText,
    sortText: item.sortText,
    range: item.textEdit ? toMonacoRange(item.textEdit.range) : fallbackRange,
  };
}
