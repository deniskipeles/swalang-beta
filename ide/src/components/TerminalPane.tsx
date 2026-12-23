/** Integrated shell: xterm.js on top of a PTY owned by the Rust side. */
import { useCallback, useEffect, useRef, useState } from "react";
import { Terminal } from "@xterm/xterm";
import { FitAddon } from "@xterm/addon-fit";
import "@xterm/xterm/css/xterm.css";

import { api, isTauri } from "../lib/api";

interface Props {
  cwd: string | null;
  theme: "dark" | "light";
  active: boolean;
}

const THEMES = {
  dark: {
    background: "#070b14",
    foreground: "#dbe6f3",
    cursor: "#38bdf8",
    selectionBackground: "#1d3b5b",
    black: "#0d1524",
    red: "#f87171",
    green: "#34d399",
    yellow: "#fbbf24",
    blue: "#38bdf8",
    magenta: "#c4b5fd",
    cyan: "#22d3ee",
    white: "#dbe6f3",
  },
  light: {
    background: "#f6f8fb",
    foreground: "#16202e",
    cursor: "#0284c7",
    selectionBackground: "#cfe4f5",
    black: "#16202e",
    red: "#dc2626",
    green: "#059669",
    yellow: "#b45309",
    blue: "#0284c7",
    magenta: "#6d28d9",
    cyan: "#0e7490",
    white: "#16202e",
  },
};

export function TerminalPane({ cwd, theme, active }: Props) {
  const hostRef = useRef<HTMLDivElement | null>(null);
  const termRef = useRef<Terminal | null>(null);
  const fitRef = useRef<FitAddon | null>(null);
  const sessionRef = useRef<number | null>(null);
  const startedRef = useRef(false);
  const [status, setStatus] = useState<"idle" | "running" | "exited">("idle");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const host = hostRef.current;
    if (!host) return;

    const terminal = new Terminal({
      fontFamily: "'JetBrains Mono', 'Fira Code', ui-monospace, monospace",
      fontSize: 13,
      cursorBlink: true,
      scrollback: 8000,
      theme: THEMES[theme],
      allowProposedApi: true,
    });
    const fit = new FitAddon();
    terminal.loadAddon(fit);
    terminal.open(host);
    termRef.current = terminal;
    fitRef.current = fit;
    try {
      fit.fit();
    } catch {
      // The pane can be hidden at mount; the observer fits it once visible.
    }

    const data = terminal.onData((chunk) => {
      if (sessionRef.current !== null) {
        void api.terminalWrite(sessionRef.current, chunk).catch(() => undefined);
      }
    });

    const observer = new ResizeObserver(() => {
      try {
        fit.fit();
      } catch {
        return;
      }
      if (sessionRef.current !== null) {
        void api
          .terminalResize(sessionRef.current, terminal.cols, terminal.rows)
          .catch(() => undefined);
      }
    });
    observer.observe(host);

    return () => {
      observer.disconnect();
      data.dispose();
      if (sessionRef.current !== null) {
        void api.terminalClose(sessionRef.current).catch(() => undefined);
      }
      terminal.dispose();
      termRef.current = null;
      fitRef.current = null;
      sessionRef.current = null;
      startedRef.current = false;
    };
  }, []);

  useEffect(() => {
    if (termRef.current) termRef.current.options.theme = THEMES[theme];
  }, [theme]);

  const start = useCallback(async () => {
    const terminal = termRef.current;
    if (!terminal) return;
    if (!isTauri()) {
      setError("The terminal needs the desktop app (run `npm run tauri dev`).");
      return;
    }
    setError(null);
    setStatus("running");
    try {
      const id = await api.terminalStart(
        { cols: terminal.cols || 80, rows: terminal.rows || 24, cwd },
        (event) => {
          if (event.kind === "data") {
            terminal.write(event.data);
          } else if (event.kind === "started") {
            terminal.writeln(`\x1b[2m${event.shell} · ${event.cwd}\x1b[0m`);
          } else if (event.kind === "exit") {
            sessionRef.current = null;
            setStatus("exited");
            terminal.writeln(
              `\r\n\x1b[2m[process exited${event.code === null ? "" : ` with code ${event.code}`}]\x1b[0m`,
            );
          }
        },
      );
      sessionRef.current = id;
      terminal.focus();
    } catch (failure) {
      setStatus("exited");
      setError(String(failure instanceof Error ? failure.message : failure));
    }
  }, [cwd]);

  useEffect(() => {
    if (!active || startedRef.current) return;
    startedRef.current = true;
    void start();
  }, [active, start]);

  useEffect(() => {
    if (!active) return;
    const fit = fitRef.current;
    const terminal = termRef.current;
    if (!fit || !terminal) return;
    const timer = setTimeout(() => {
      try {
        fit.fit();
      } catch {
        return;
      }
      if (sessionRef.current !== null) {
        void api.terminalResize(sessionRef.current, terminal.cols, terminal.rows).catch(() => undefined);
      }
      terminal.focus();
    }, 30);
    return () => clearTimeout(timer);
  }, [active]);

  const restart = async () => {
    if (sessionRef.current !== null) {
      const id = sessionRef.current;
      sessionRef.current = null;
      await api.terminalStop(id).catch(() => undefined);
    }
    termRef.current?.reset();
    await start();
  };

  return (
    <div className="terminal-pane" onMouseDown={() => termRef.current?.focus()}>
      <div className="terminal-host" ref={hostRef} />
      {error && <p className="terminal-error">{error}</p>}
      <div className="terminal-actions">
        <button className="ghost" onClick={() => void restart()} disabled={status === "running" && false}>
          Restart shell
        </button>
        <button
          className="ghost"
          onClick={() => termRef.current?.clear()}
          disabled={!termRef.current}
        >
          Clear
        </button>
        <span className={`badge ${status === "running" ? "ok" : "muted"}`}>
          {status === "running" ? "shell running" : status === "exited" ? "shell exited" : "not started"}
        </span>
      </div>
    </div>
  );
}
