import { describe, expect, it } from "vitest";

import {
  extractDiagnostics,
  formatBytes,
  formatDuration,
  splitLines,
  stripAnsi,
  toDisplayLines,
} from "./output";

describe("stripAnsi", () => {
  it("removes colour and cursor sequences", () => {
    expect(stripAnsi("\u001b[31mred\u001b[0m plain")).toBe("red plain");
    expect(stripAnsi("\u001b[1;32mbold green\u001b[39m")).toBe("bold green");
    expect(stripAnsi("no escapes")).toBe("no escapes");
  });

  it("removes OSC window-title sequences", () => {
    expect(stripAnsi("\u001b]0;title\u0007text")).toBe("text");
  });
});

describe("splitLines", () => {
  it("splits on newlines without a trailing empty line", () => {
    expect(splitLines("a\nb\n")).toEqual(["a", "b"]);
    expect(splitLines("a\nb")).toEqual(["a", "b"]);
  });

  it("normalises CRLF", () => {
    expect(splitLines("a\r\nb\r\n")).toEqual(["a", "b"]);
  });

  it("treats a carriage return as a line restart (progress bars)", () => {
    expect(splitLines("10%\r50%\r100%\ndone")).toEqual(["100%", "done"]);
  });

  it("keeps blank lines in the middle", () => {
    expect(splitLines("a\n\nb")).toEqual(["a", "", "b"]);
  });
});

describe("extractDiagnostics", () => {
  it("reads English tracebacks", () => {
    const stderr = [
      "Traceback (most recent call last):",
      '  File "/tmp/example.py", line 7',
      "    chapisha(missing)",
      "TypeError: name 'missing' is not defined",
      "",
    ].join("\n");
    expect(extractDiagnostics(stderr)).toEqual([
      { line: 7, message: "TypeError: name 'missing' is not defined" },
    ]);
  });

  it("reads Swahili tracebacks", () => {
    const stderr = [
      "Njia ya kurudi nyuma (mwito wa mwisho uliopita):",
      '  Faili "/tmp/mfano.py", mstari 12',
      "KosaLaAina: operesheni isiyowezekana",
    ].join("\n");
    expect(extractDiagnostics(stderr)).toEqual([
      { line: 12, message: "KosaLaAina: operesheni isiyowezekana" },
    ]);
  });

  it("reads parser diagnostics with line:column", () => {
    const stderr = "Parser errors encountered:\n        line 4:9: expected ')' after expression";
    expect(extractDiagnostics(stderr)).toEqual([
      { line: 4, message: "line 4:9: expected ')' after expression" },
    ]);
  });

  it("deduplicates repeated line numbers", () => {
    const stderr = [
      'File "/a.py", line 3',
      "ValueError: bad",
      'File "/a.py", line 3',
      "ValueError: bad again",
    ].join("\n");
    expect(extractDiagnostics(stderr)).toHaveLength(1);
  });

  it("returns nothing when there is no location", () => {
    expect(extractDiagnostics("VM Runtime Error: TypeError: nope")).toEqual([]);
    expect(extractDiagnostics("")).toEqual([]);
  });

  it("ignores zero and negative line numbers", () => {
    expect(extractDiagnostics('File "/a.py", line 0')).toEqual([]);
  });
});

describe("toDisplayLines", () => {
  it("keeps streams separate", () => {
    const lines = toDisplayLines([
      { stream: "stdout", text: "out\n" },
      { stream: "stderr", text: "err\n" },
    ]);
    expect(lines).toEqual([
      { stream: "stdout", text: "out" },
      { stream: "stderr", text: "err" },
    ]);
  });

  it("joins fragments that do not end with a newline", () => {
    const lines = toDisplayLines([
      { stream: "stdout", text: "Habari" },
      { stream: "stdout", text: ", dunia" },
      { stream: "stdout", text: "!\n" },
    ]);
    expect(lines).toEqual([{ stream: "stdout", text: "Habari, dunia!" }]);
  });

  it("does not join a fragment onto a different stream", () => {
    const lines = toDisplayLines([
      { stream: "stdout", text: "a" },
      { stream: "stderr", text: "b" },
    ]);
    expect(lines).toEqual([
      { stream: "stdout", text: "a" },
      { stream: "stderr", text: "b" },
    ]);
  });

  it("strips ANSI before displaying", () => {
    expect(toDisplayLines([{ stream: "stdout", text: "\u001b[32mok\u001b[0m\n" }])).toEqual([
      { stream: "stdout", text: "ok" },
    ]);
  });
});

describe("formatting helpers", () => {
  it("formats durations", () => {
    expect(formatDuration(12)).toBe("12 ms");
    expect(formatDuration(1500)).toBe("1.50 s");
    expect(formatDuration(12_300)).toBe("12.3 s");
    expect(formatDuration(75_000)).toBe("1m 15s");
  });

  it("formats byte counts", () => {
    expect(formatBytes(512)).toBe("512 B");
    expect(formatBytes(2048)).toBe("2.0 KiB");
    expect(formatBytes(5 * 1024 * 1024)).toBe("5.0 MiB");
  });
});
