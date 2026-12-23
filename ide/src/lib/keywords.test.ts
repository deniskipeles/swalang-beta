import { describe, expect, it } from "vitest";

import {
  BUILTINS,
  DUNDERS,
  EN_BUILTINS,
  EN_KEYWORDS,
  KEYWORD_PAIRS,
  SW_BUILTINS,
  SW_KEYWORDS,
} from "./keywords.generated";

describe("keyword tables", () => {
  it("has a Swahili translation for every English keyword", () => {
    expect(KEYWORD_PAIRS.length).toBeGreaterThanOrEqual(30);
    expect(EN_KEYWORDS).toHaveLength(KEYWORD_PAIRS.length);
    expect(SW_KEYWORDS).toHaveLength(KEYWORD_PAIRS.length);
  });

  it("contains no duplicates on either side", () => {
    expect(new Set(EN_KEYWORDS).size).toBe(EN_KEYWORDS.length);
    expect(new Set(SW_KEYWORDS).size).toBe(SW_KEYWORDS.length);
    expect(new Set(KEYWORD_PAIRS.map(([en]) => en)).size).toBe(KEYWORD_PAIRS.length);
  });

  it("matches the lexer mappings documented in docs/swalang/keywords_mapping.md", () => {
    const pairs = new Map(KEYWORD_PAIRS);
    expect(pairs.get("def")).toBe("fafanua");
    expect(pairs.get("class")).toBe("ainisha");
    expect(pairs.get("if")).toBe("ikiwa");
    expect(pairs.get("elif")).toBe("ikiwaingine");
    expect(pairs.get("else")).toBe("ingine");
    expect(pairs.get("for")).toBe("kwa");
    expect(pairs.get("while")).toBe("wakati");
    expect(pairs.get("return")).toBe("rudisha");
    expect(pairs.get("True")).toBe("Kweli");
    expect(pairs.get("False")).toBe("Uongo");
    expect(pairs.get("None")).toBe("Tupu");
    // `lambda` is the same word in both keyword sets.
    expect(pairs.get("lambda")).toBe("lambda");
  });

  it("never maps two English keywords onto the same Swahili word (lambda excepted)", () => {
    const seen = new Map<string, string>();
    for (const [en, sw] of KEYWORD_PAIRS) {
      if (en === "lambda") continue;
      expect(seen.has(sw)).toBe(false);
      seen.set(sw, en);
    }
  });
});

describe("builtin tables", () => {
  it("ships builtins for both keyword sets", () => {
    expect(EN_BUILTINS.length).toBeGreaterThan(40);
    expect(SW_BUILTINS).toHaveLength(EN_BUILTINS.length);
  });

  it("translates print/input but keeps protocol names in English", () => {
    expect(EN_BUILTINS).toContain("print");
    expect(EN_BUILTINS).toContain("input");
    expect(SW_BUILTINS).toContain("andika");
    expect(SW_BUILTINS).toContain("ingiza");
    // Every builtin is localised too: len/range/str become urefu/pengo/maneno.
    expect(EN_BUILTINS).toContain("len");
    expect(EN_BUILTINS).toContain("range");
    expect(SW_BUILTINS).toContain("urefu");
    expect(SW_BUILTINS).toContain("pengo");
    expect(SW_BUILTINS).not.toContain("len");
  });

  it("exposes the union for highlighting", () => {
    for (const name of [...EN_BUILTINS, ...SW_BUILTINS]) {
      expect(BUILTINS).toContain(name);
    }
  });

  it("lists dunder protocol methods", () => {
    expect(DUNDERS).toContain("__init__");
    expect(DUNDERS).toContain("__str__");
    expect(DUNDERS.every((name) => name.startsWith("__") && name.endsWith("__"))).toBe(true);
  });
});
