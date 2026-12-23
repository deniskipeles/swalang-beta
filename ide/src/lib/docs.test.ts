import { describe, expect, it } from "vitest";

import type { DocEntry } from "./api";
import { docDirectory, groupDocs, headingId, isExternalLink, outline, resolveDocLink, sectionLabel } from "./docs";

const entry = (slug: string, title: string, section: string): DocEntry => ({
  slug,
  title,
  section,
  words: 10,
});

describe("resolveDocLink", () => {
  it("resolves sibling pages", () => {
    expect(resolveDocLink("syntax", "introduction.md")).toBe("introduction");
    expect(resolveDocLink("swalang/keywords_mapping", "../syntax.md")).toBe("syntax");
  });

  it("resolves root-absolute links", () => {
    expect(resolveDocLink("swalang/keywords_mapping", "/stdlib_reference.md")).toBe("stdlib_reference");
  });

  it("keeps the anchor out of the slug", () => {
    expect(resolveDocLink("syntax", "introduction.md#installation")).toBe("introduction");
  });

  it("ignores anchors, external URLs and non-markdown targets", () => {
    expect(resolveDocLink("syntax", "#overview")).toBeNull();
    expect(resolveDocLink("syntax", "https://swalang.dev")).toBeNull();
    expect(resolveDocLink("syntax", "mailto:hi@example.com")).toBeNull();
    expect(resolveDocLink("syntax", "diagram.png")).toBeNull();
    expect(resolveDocLink("syntax", "")).toBeNull();
  });

  it("refuses to walk above the docs root", () => {
    expect(resolveDocLink("syntax", "../../etc/passwd.md")).toBeNull();
  });

  it("reports the containing directory", () => {
    expect(docDirectory("swalang/keywords_mapping")).toBe("swalang");
    expect(docDirectory("syntax")).toBe("");
  });

  it("classifies external links", () => {
    expect(isExternalLink("https://example.com")).toBe(true);
    expect(isExternalLink("http://example.com")).toBe(true);
    expect(isExternalLink("mailto:a@b.c")).toBe(true);
    expect(isExternalLink("introduction.md")).toBe(false);
  });
});

describe("groupDocs", () => {
  it("orders sections and sorts entries by title", () => {
    const groups = groupDocs([
      entry("swalang/keywords_mapping", "Keyword mapping", "swalang"),
      entry("introduction", "Introduction", ""),
      entry("syntax", "Syntax", ""),
      entry("swalang-dev/architecture", "Architecture", "swalang-dev"),
    ]);
    expect(groups.map((group) => group.label)).toEqual([
      "Guides",
      "Language reference",
      "Internals",
    ]);
    expect(groups[0].entries.map((item) => item.title)).toEqual(["Introduction", "Syntax"]);
  });

  it("falls back to the raw section name", () => {
    expect(sectionLabel("custom")).toBe("custom");
    expect(groupDocs([entry("custom/page", "Page", "custom")])[0].label).toBe("custom");
  });
});

describe("outline", () => {
  it("collects headings up to level three and skips code fences", () => {
    const markdown = [
      "# Title",
      "",
      "```python",
      "# not a heading",
      "```",
      "",
      "## Section",
      "### Detail",
      "#### Too deep",
    ].join("\n");
    expect(outline(markdown).map((heading) => heading.text)).toEqual(["Title", "Section", "Detail"]);
  });

  it("removes inline code markers from heading text", () => {
    expect(outline("## `chapisha` builtin")[0]).toEqual({
      level: 2,
      text: "chapisha builtin",
      id: "chapisha-builtin",
    });
  });
});

describe("headingId", () => {
  it("slugifies headings the way the docs pane does", () => {
    expect(headingId("Getting Started")).toBe("getting-started");
    expect(headingId("chapisha() — printing")).toBe("chapisha-printing");
    expect(headingId("  spaced  out  ")).toBe("spaced-out");
  });
});
