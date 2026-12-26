import { useMemo } from "react";
import type { ExampleEntry } from "../lib/api";

interface Props {
  examples: ExampleEntry[];
  error: string | null;
  onOpen: (example: ExampleEntry) => void;
}

function filename(path: string): string {
  const parts = path.split(/[\\/]/);
  return parts[parts.length - 1] || path;
}

export function ExamplesPane({ examples, error, onOpen }: Props) {
  const grouped = useMemo(() => {
    const map = new Map<string, ExampleEntry[]>();
    for (const example of examples) {
      const key = `${example.language}:${example.topic || "top"}`;
      const list = map.get(key) ?? [];
      list.push(example);
      map.set(key, list);
    }
    return [...map.entries()].sort(([a], [b]) => a.localeCompare(b));
  }, [examples]);

  return (
    <div className="examples-pane">
      {error && <p className="error-banner">{error}</p>}
      <p className="muted small">
        Bundled example programs. English examples run on the <code>en</code> runtime, Swahili ones on
        the <code>sw</code> runtime.
      </p>
      {grouped.map(([key, list]) => {
        const [language, topic] = key.split(":");
        return (
          <div key={key} className="example-group">
            <h3>
              <span className={`chip ${language}`}>{language}</span>
              {topic === "top" ? "Examples" : topic}
            </h3>
            {list.map((example) => (
              <button key={example.path} className="example-item" onClick={() => onOpen(example)}>
                <span className="example-name">{example.name}</span>
                <span className="example-file">{filename(example.path)}</span>
              </button>
            ))}
          </div>
        );
      })}
      {!error && examples.length === 0 && <p className="pane-empty muted">No examples bundled.</p>}
    </div>
  );
}
