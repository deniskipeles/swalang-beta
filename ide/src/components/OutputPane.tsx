import { useMemo, type ReactNode } from "react";
import type { RunEvent } from "../lib/api";
import { formatDuration, toDisplayLines, type OutputChunk } from "../lib/output";

export type RunStatus =
  | { status: "idle" }
  | { status: "running"; script: string; startedAt: number }
  | { status: "done"; code: number | null; durationMs: number; timedOut: boolean };

export type BottomTab = "output" | "terminal";

interface Props {
  chunks: OutputChunk[];
  status: RunStatus;
  stdin: string;
  onStdin: (value: string) => void;
  onClear: () => void;
  onStop: () => void;
  tab: BottomTab;
  onTab: (tab: BottomTab) => void;
  terminal: ReactNode;
}

export function OutputPane({
  chunks,
  status,
  stdin,
  onStdin,
  onClear,
  onStop,
  tab,
  onTab,
  terminal,
}: Props) {
  const lines = useMemo(() => toDisplayLines(chunks), [chunks]);

  const running = status.status === "running";

  return (
    <section className="output-pane">
      <header className="output-header">
        <div className="output-tabs" role="tablist">
          <button
            role="tab"
            aria-selected={tab === "output"}
            className={`panel-tab ${tab === "output" ? "active" : ""}`}
            onClick={() => onTab("output")}
          >
            Output
          </button>
          <button
            role="tab"
            aria-selected={tab === "terminal"}
            className={`panel-tab ${tab === "terminal" ? "active" : ""}`}
            onClick={() => onTab("terminal")}
            title="A shell inside the project folder"
          >
            Terminal
          </button>
          {tab === "output" && status.status === "done" && (
            <span className={`badge ${status.code === 0 ? "ok" : "fail"}`}>
              {status.timedOut ? "timeout" : status.code === 0 ? "exit 0" : `exit ${status.code ?? "?"}`}
              <span className="muted"> · {formatDuration(status.durationMs)}</span>
            </span>
          )}
          {tab === "output" && running && (
            <span className="badge running">
              <span className="spinner" /> running
            </span>
          )}
        </div>
        <div className="output-actions">
          {tab === "output" && (
            <>
              <button className="ghost" onClick={onClear} disabled={chunks.length === 0}>
                Clear
              </button>
              <button className="ghost danger" onClick={onStop} disabled={!running}>
                Stop
              </button>
            </>
          )}
        </div>
      </header>
      {tab === "terminal" ? (
        terminal
      ) : (
        <>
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
        </>
      )}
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
