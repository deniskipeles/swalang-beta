import { useMemo } from "react";
import type { RunEvent } from "../lib/api";
import { formatDuration, toDisplayLines, type OutputChunk } from "../lib/output";

export type RunStatus =
  | { status: "idle" }
  | { status: "running"; script: string; startedAt: number }
  | { status: "done"; code: number | null; durationMs: number; timedOut: boolean };

interface Props {
  chunks: OutputChunk[];
  status: RunStatus;
  stdin: string;
  onStdin: (value: string) => void;
  onClear: () => void;
  onStop: () => void;
}

export function OutputPane({ chunks, status, stdin, onStdin, onClear, onStop }: Props) {
  const lines = useMemo(() => toDisplayLines(chunks), [chunks]);

  const running = status.status === "running";

  return (
    <section className="output-pane">
      <header className="output-header">
        <div className="output-tabs">
          <span className="output-title">Output</span>
          {status.status === "done" && (
            <span className={`badge ${status.code === 0 ? "ok" : "fail"}`}>
              {status.timedOut ? "timeout" : status.code === 0 ? "exit 0" : `exit ${status.code ?? "?"}`}
              <span className="muted"> · {formatDuration(status.durationMs)}</span>
            </span>
          )}
          {running && (
            <span className="badge running">
              <span className="spinner" /> running
            </span>
          )}
        </div>
        <div className="output-actions">
          <button className="ghost" onClick={onClear} disabled={chunks.length === 0}>
            Clear
          </button>
          <button className="ghost danger" onClick={onStop} disabled={!running}>
            Stop
          </button>
        </div>
      </header>
      <div className="output-body" role="log" aria-live="polite">
        {lines.length === 0 && (
          <p className="output-placeholder">
            Run a program to see its output. The runtime’s stdout and stderr are streamed here.
          </p>
        )}
        {lines.map((line, index) => (
          <div key={index} className={`output-line ${line.stream}`}>
            {line.text || "\u00a0"}
          </div>
        ))}
      </div>
      <details className="stdin-box">
        <summary>Standard input (sent to the program, then closed)</summary>
        <textarea
          value={stdin}
          spellCheck={false}
          placeholder={"Lines typed here become the program's stdin.\nUseful for input() calls."}
          onChange={(event) => onStdin(event.target.value)}
        />
      </details>
    </section>
  );
}

export function chunkText(event: RunEvent): OutputChunk | null {
  switch (event.kind) {
    case "stdout":
      return { stream: "stdout", text: event.chunk };
    case "stderr":
      return { stream: "stderr", text: event.chunk };
    default:
      return null;
  }
}
