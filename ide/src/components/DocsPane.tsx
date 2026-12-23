import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import DOMPurify from "dompurify";
import { marked } from "marked";
import { openUrl } from "@tauri-apps/plugin-opener";

import { api, type DocEntry, type DocHit, type DocPage } from "../lib/api";
import { groupDocs, headingId, isExternalLink, outline, resolveDocLink } from "../lib/docs";

export function DocsPane() {
  const [entries, setEntries] = useState<DocEntry[]>([]);
  const [page, setPage] = useState<DocPage | null>(null);
  const [query, setQuery] = useState("");
  const [hits, setHits] = useState<DocHit[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const bodyRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    api
      .listDocs()
      .then((docs) => {
        setEntries(docs);
        const intro = docs.find((doc) => doc.slug === "introduction") ?? docs[0];
        if (intro) void openDoc(intro.slug);
      })
      .catch((err: Error) => setError(err.message));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const openDoc = useCallback(async (slug: string) => {
    setLoading(true);
    try {
      const doc = await api.readDoc(slug);
      setPage(doc);
      setError(null);
      requestAnimationFrame(() => {
        bodyRef.current?.scrollTo({ top: 0 });
      });
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    if (query.trim().length < 2) {
      setHits([]);
      return;
    }
    const timer = setTimeout(() => {
      api
        .searchDocs(query)
        .then(setHits)
        .catch(() => setHits([]));
    }, 220);
    return () => clearTimeout(timer);
  }, [query]);

  const html = useMemo(() => {
    if (!page) return "";
    const raw = marked.parse(page.markdown, { async: false, gfm: true }) as string;
    return DOMPurify.sanitize(raw, { USE_PROFILES: { html: true } });
  }, [page]);

  useEffect(() => {
    const root = bodyRef.current;
    if (!root) return;
    root.querySelectorAll<HTMLElement>("h1, h2, h3").forEach((heading) => {
      heading.id = headingId(heading.textContent ?? "");
    });
  }, [html]);

  const headings = useMemo(() => (page ? outline(page.markdown) : []), [page]);
  const groups = useMemo(() => groupDocs(entries), [entries]);

  const handleClick = (event: React.MouseEvent) => {
    const anchor = (event.target as HTMLElement).closest("a");
    if (!anchor || !page) return;
    const href = anchor.getAttribute("href") ?? "";
    const slug = resolveDocLink(page.slug, href);
    event.preventDefault();
    if (slug) {
      void openDoc(slug);
    } else if (isExternalLink(href)) {
      void openUrl(href).catch(() => undefined);
    } else if (href.startsWith("#")) {
      const target = bodyRef.current?.querySelector<HTMLElement>(`#${CSS.escape(href.slice(1))}`);
      target?.scrollIntoView({ behavior: "smooth", block: "start" });
    }
  };

  return (
    <div className="docs-pane">
      <div className="docs-search">
        <input
          type="search"
          value={query}
          placeholder="Search the documentation…"
          onChange={(event) => setQuery(event.target.value)}
        />
        {hits.length > 0 && (
          <div className="search-hits">
            {hits.map((hit, index) => (
              <button key={`${hit.slug}-${hit.line}-${index}`} onClick={() => void openDoc(hit.slug)}>
                <span className="hit-title">{hit.title}</span>
                <span className="hit-line">line {hit.line}</span>
                <span className="hit-snippet">{hit.snippet}</span>
              </button>
            ))}
          </div>
        )}
      </div>
      <div className="docs-layout">
        <nav className="docs-index">
          {groups.map((group) => (
            <div key={group.section || "root"} className="docs-group">
              <h3>{group.label}</h3>
              {group.entries.map((entry) => (
                <button
                  key={entry.slug}
                  className={page?.slug === entry.slug ? "active" : ""}
                  onClick={() => void openDoc(entry.slug)}
                  title={`${entry.words} words`}
                >
                  {entry.title}
                </button>
              ))}
            </div>
          ))}
        </nav>
        <article className="docs-content" ref={bodyRef} onClick={handleClick}>
          {error && <p className="error-banner">{error}</p>}
          {loading && <p className="muted">Loading…</p>}
          {page && (
            <>
              <div className="docs-breadcrumb">{page.slug.replace(/\//g, " › ")}</div>
              {headings.length > 1 && (
                <details className="docs-outline">
                  <summary>On this page</summary>
                  <ul>
                    {headings.map((heading) => (
                      <li key={heading.id} className={`level-${heading.level}`}>
                        <a href={`#${heading.id}`}>{heading.text}</a>
                      </li>
                    ))}
                  </ul>
                </details>
              )}
              <div className="markdown" dangerouslySetInnerHTML={{ __html: html }} />
            </>
          )}
        </article>
      </div>
    </div>
  );
}
