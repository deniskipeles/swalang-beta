import { describe, expect, it } from "vitest";

import {
  MarkerSeverity,
  pathToUri,
  toCompletionSuggestion,
  toMarkers,
  toMonacoRange,
} from "./lspProtocol";

describe("pathToUri", () => {
  it("matches the URI the Rust client sends", () => {
    expect(pathToUri("/home/me/app.py")).toBe("file:///home/me/app.py");
  });

  it("encodes spaces and non-ASCII bytes", () => {
    expect(pathToUri("/tmp/Swalang Studio/a b.py")).toBe(
      "file:///tmp/Swalang%20Studio/a%20b.py",
    );
    expect(pathToUri("/tmp/habari-ñ.py")).toBe("file:///tmp/habari-%C3%B1.py");
  });

  it("gives relative paths a leading slash", () => {
    expect(pathToUri("examples/hello.py")).toBe("file:///examples/hello.py");
  });
});

describe("toMonacoRange", () => {
  it("shifts LSP positions to Monaco's 1-based columns", () => {
    expect(
      toMonacoRange({ start: { line: 0, character: 0 }, end: { line: 2, character: 5 } }),
    ).toEqual({ startLineNumber: 1, startColumn: 1, endLineNumber: 3, endColumn: 6 });
  });
});

describe("toMarkers", () => {
  const diagnostic = (severity?: number) => ({
    range: { start: { line: 1, character: 4 }, end: { line: 1, character: 9 } },
    severity,
    code: "syntax-error",
    source: "swalang",
    message: "10: no prefix parse function for : found",
  });

  it("maps every LSP severity onto a Monaco marker severity", () => {
    expect(toMarkers([diagnostic(1)], 10)[0].severity).toBe(MarkerSeverity.Error);
    expect(toMarkers([diagnostic(2)], 10)[0].severity).toBe(MarkerSeverity.Warning);
    expect(toMarkers([diagnostic(3)], 10)[0].severity).toBe(MarkerSeverity.Info);
    expect(toMarkers([diagnostic(4)], 10)[0].severity).toBe(MarkerSeverity.Hint);
    expect(toMarkers([diagnostic(undefined)], 10)[0].severity).toBe(MarkerSeverity.Error);
  });

  it("keeps the server message, code, and source", () => {
    const [marker] = toMarkers([diagnostic(1)], 10);
    expect(marker.message).toContain("no prefix parse function");
    expect(marker.code).toBe("syntax-error");
    expect(marker.source).toBe("swalang");
    expect(marker.startLineNumber).toBe(2);
    expect(marker.startColumn).toBe(5);
  });

  it("clamps ranges that point past the last line", () => {
    const marker = toMarkers(
      [
        {
          range: { start: { line: 40, character: 0 }, end: { line: 44, character: 3 } },
          message: "beyond the document",
        },
      ],
      5,
    )[0];
    expect(marker.startLineNumber).toBe(5);
    expect(marker.endLineNumber).toBe(5);
  });

  it("returns nothing for a clean file", () => {
    expect(toMarkers([], 3)).toEqual([]);
  });
});

describe("toCompletionSuggestion", () => {
  const fallback = { startLineNumber: 3, startColumn: 1, endLineNumber: 3, endColumn: 4 };

  it("converts LSP kinds to Monaco kinds", () => {
    expect(toCompletionSuggestion({ label: "print", kind: 3 }, fallback).kind).toBe(1); // Function
    expect(toCompletionSuggestion({ label: "x", kind: 6 }, fallback).kind).toBe(4); // Variable
    expect(toCompletionSuggestion({ label: "True", kind: 14 }, fallback).kind).toBe(12); // Keyword
    expect(toCompletionSuggestion({ label: "mystery", kind: 99 }, fallback).kind).toBe(0); // Text
  });

  it("uses the server's text edit range and replacement text", () => {
    const suggestion = toCompletionSuggestion(
      {
        label: "andika",
        kind: 3,
        textEdit: {
          range: { start: { line: 4, character: 0 }, end: { line: 4, character: 3 } },
          newText: "andika(",
        },
      },
      fallback,
    );
    expect(suggestion.insertText).toBe("andika(");
    expect(suggestion.range).toEqual({
      startLineNumber: 5,
      startColumn: 1,
      endLineNumber: 5,
      endColumn: 4,
    });
  });

  it("falls back to the typed word range and the label", () => {
    const suggestion = toCompletionSuggestion({ label: "len", detail: "builtin" }, fallback);
    expect(suggestion.insertText).toBe("len");
    expect(suggestion.range).toEqual(fallback);
    expect(suggestion.detail).toBe("builtin");
  });

  it("normalises documentation to markdown", () => {
    expect(
      toCompletionSuggestion({ label: "print", documentation: "Built-in function `print`" }, fallback)
        .documentation,
    ).toEqual({ value: "Built-in function `print`" });
    expect(
      toCompletionSuggestion(
        { label: "print", documentation: { kind: "markdown", value: "Prints" } },
        fallback,
      ).documentation,
    ).toEqual({ value: "Prints" });
    expect(toCompletionSuggestion({ label: "print" }, fallback).documentation).toBeUndefined();
  });
});
