/** Documentation helpers: sections, link rewriting, outline, slugs. */
import type { DocEntry } from "./api";

export const SECTION_LABELS: Record<string, string> = {
  "": "Guides",
  swalang: "Language reference",
  stdlib: "Standard library",
  "swalang-dev": "Internals",
  "language-maintainance": "Language maintenance",
};

export function sectionLabel(section: string): string {
  return SECTION_LABELS[section] ?? section;
}

export interface DocGroup {
  section: string;
  label: string;
  entries: DocEntry[];
}

const SECTION_ORDER = ["", "swalang", "stdlib", "swalang-dev", "language-maintainance"];

export function groupDocs(entries: DocEntry[]): DocGroup[] {
  const bySection = new Map<string, DocEntry[]>();
  for (const entry of entries) {
    const list = bySection.get(entry.section) ?? [];
    list.push(entry);
    bySection.set(entry.section, list);
  }
  return [...bySection.entries()]
    .map(([section, list]) => ({
      section,
      label: sectionLabel(section),
      entries: [...list].sort((a, b) => a.title.localeCompare(b.title)),
    }))
    .sort((a, b) => {
      const left = SECTION_ORDER.indexOf(a.section);
      const right = SECTION_ORDER.indexOf(b.section);
      return (left === -1 ? 99 : left) - (right === -1 ? 99 : right) || a.label.localeCompare(b.label);
    });
}

/** Slugs are paths relative to the docs root without the `.md` suffix. */
export function docDirectory(slug: string): string {
  const index = slug.lastIndexOf("/");
  return index === -1 ? "" : slug.slice(0, index);
}

/**
 * Resolves a link found inside `currentSlug` to another documentation page.
 * Returns null for anchors, external URLs, and non-markdown targets.
 */
export function resolveDocLink(currentSlug: string, href: string): string | null {
  if (!href || href.startsWith("#")) return null;
  if (/^[a-z]+:/i.test(href) || href.startsWith("//")) return null;
  const withoutAnchor = href.split("#")[0];
  if (!withoutAnchor.endsWith(".md")) return null;
  const base = docDirectory(currentSlug);
  const joined = withoutAnchor.startsWith("/")
    ? withoutAnchor.slice(1)
    : [base, withoutAnchor].filter(Boolean).join("/");
  const parts: string[] = [];
  for (const part of joined.split("/")) {
    if (part === "." || part === "") continue;
    if (part === "..") {
      if (parts.length === 0) return null;
      parts.pop();
      continue;
    }
    parts.push(part);
  }
  return parts.join("/").replace(/\.md$/, "");
}

export function isExternalLink(href: string): boolean {
  return /^https?:\/\//i.test(href) || href.startsWith("mailto:");
}

export interface Heading {
  level: number;
  text: string;
  id: string;
}

export function outline(markdown: string): Heading[] {
  const headings: Heading[] = [];
  let inFence = false;
  for (const line of markdown.split("\n")) {
    if (line.trimStart().startsWith("```")) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    const match = /^(#{1,3})\s+(.*)$/.exec(line);
    if (!match) continue;
    const text = match[2].replace(/`/g, "").trim();
    headings.push({ level: match[1].length, text, id: headingId(text) });
  }
  return headings;
}

export function headingId(text: string): string {
  return text
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s-]/gu, "")
    .trim()
    .replace(/\s+/g, "-");
}
