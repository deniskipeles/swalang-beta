/**
 * Output helpers: ANSI stripping, line splitting, and error extraction.
 *
 * The runtime prints errors in one of two shapes, depending on language:
 *
 *   Traceback (most recent call last):
 *     File "/path/script.py", line 12
 *   TypeError: unsupported operand
 *
 *   Parser errors encountered:
 *           line 4:9: expected ')' after expression
 *
 * and the Swahili build translates the framing:
 *
 *   Njia ya kurudi nyuma (mwito wa mwisho uliopita):
 *     Faili "/path/script.py", mstari 12
 *
 * The VM prints `VM Runtime Error: TypeError: ...` without a line, and
 * compilation errors as free text, so line extraction is best-effort.
 */

export type OutputStream = "stdout" | "stderr";

export interface Diagnostic {
  line: number;
  message: string;
}

// CSI sequences (colours, cursor movement) and OSC titles.
const ANSI_CSI = /\u001b\[[0-9;?]*[ -/]*[@-~]/g;
const ANSI_OSC = /\u001b\][^\u0007\u001b]*(?:\u0007|\u001b\\)/g;

export function stripAnsi(text: string): string {
  return text.replace(ANSI_OSC, "").replace(ANSI_CSI, "");
}

/**
 * Splits raw output into display lines. Handles `\r\n`, bare `\r` (progress
 * bars redraw the same line) and a trailing newline without adding an empty
 * final line.
 */
export function splitLines(text: string): string[] {
  const normalised = text.replace(/\r\n/g, "\n");
  const lines: string[] = [];
  let current = "";
  for (const ch of normalised) {
    if (ch === "\n") {
      lines.push(current);
      current = "";
    } else if (ch === "\r") {
      current = ""; // carriage return: restart the line
    } else {
      current += ch;
    }
  }
  if (current.length > 0) {
    lines.push(current);
  }
  return lines;
}

const FILE_LINE = [
  /(?:File|Faili)\s+"[^"]*",\s*(?:line|mstari)\s+(\d+)/gi,
  /\bline\s+(\d+)(?::\d+)?\s*:/gi,
];

// "TypeError: ...", "KosaLaAina: ...", "ValueError: ..." - a bare name followed
// by a colon. Traceback headers ("Traceback (most recent call last):") do not
// match because of the space before the parenthesis.
const ERROR_MESSAGE = /^[A-Za-z_][A-Za-z0-9_.]*(?:Error|Exception|Kosa|Hitilafu)?:/;

/**
 * Finds source lines mentioned in stderr and pairs them with the closest
 * following error message. Duplicate line numbers keep the first message.
 */
export function extractDiagnostics(stderr: string): Diagnostic[] {
  const lines = splitLines(stripAnsi(stderr));
  const found: Diagnostic[] = [];
  const seen = new Set<number>();

  for (let i = 0; i < lines.length; i++) {
    const text = lines[i];
    for (const pattern of FILE_LINE) {
      pattern.lastIndex = 0;
      const match = pattern.exec(text);
      if (!match) continue;
      const line = Number.parseInt(match[1], 10);
      if (!Number.isFinite(line) || line <= 0 || seen.has(line)) break;
      seen.add(line);
      found.push({ line, message: messageAfter(lines, i) ?? text.trim() });
      break;
    }
  }
  return found;
}

/**
 * Tracebacks put the offending source line between the `File "...", line N`
 * frame and the exception line, so scan for an error-shaped line first and
 * only fall back to the nearest non-empty line.
 */
function messageAfter(lines: string[], from: number): string | null {
  const limit = Math.min(lines.length, from + 6);
  for (let i = from + 1; i < limit; i++) {
    const candidate = lines[i].trim();
    if (!candidate) continue;
    if (/^(Traceback|Njia ya|Parser errors|Makosa ya)/.test(candidate)) return null;
    if (ERROR_MESSAGE.test(candidate)) return candidate;
  }
  for (let i = from + 1; i < limit; i++) {
    const candidate = lines[i].trim();
    if (candidate) return candidate;
  }
  return null;
}

export function formatDuration(ms: number): string {
  if (ms < 1000) return `${Math.round(ms)} ms`;
  if (ms < 60_000) return `${(ms / 1000).toFixed(ms < 10_000 ? 2 : 1)} s`;
  const minutes = Math.floor(ms / 60_000);
  const seconds = Math.round((ms % 60_000) / 1000);
  return `${minutes}m ${seconds}s`;
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KiB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MiB`;
}

export interface OutputChunk {
  stream: OutputStream | "meta";
  text: string;
}

export interface DisplayLine {
  stream: OutputStream | "meta";
  text: string;
}

/**
 * Turns the streamed chunks into display lines, appending chunk fragments that
 * do not end on a newline to the previous line of the same stream.
 */
export function toDisplayLines(chunks: OutputChunk[]): DisplayLine[] {
  const lines: DisplayLine[] = [];
  let current: DisplayLine | null = null;

  const flush = () => {
    if (current) {
      lines.push(current);
      current = null;
    }
  };

  for (const chunk of chunks) {
    // `\r` overwrites the line in place (progress bars).
    const segments = stripAnsi(chunk.text)
      .split("\n")
      .map((segment) => segment.slice(segment.lastIndexOf("\r") + 1));
    segments.forEach((segment, index) => {
      if (index > 0) flush();
      if (current && current.stream !== chunk.stream) flush();
      if (!current) {
        if (segment === "" && index === segments.length - 1) return;
        current = { stream: chunk.stream, text: "" };
      }
      current.text += segment;
    });
  }
  flush();
  return lines;
}
