/** Monaco setup: local worker, the `swalang` language, themes, completions. */
import * as monaco from "monaco-editor";
import { loader } from "@monaco-editor/react";
import EditorWorker from "monaco-editor/editor/editor.worker.js?worker";

import { BUILTINS, DUNDERS, EN_KEYWORDS, SW_KEYWORDS } from "./keywords.generated";

export const LANGUAGE_ID = "swalang";

export const ALL_KEYWORDS: readonly string[] = [...new Set([...EN_KEYWORDS, ...SW_KEYWORDS])].sort();

export interface SwalangSnippet {
  label: string;
  detail: string;
  insertText: string;
}

/** Snippets offered in both keyword sets. Tabs match the lexer's indent rules. */
export const SWALANG_SNIPPETS: readonly SwalangSnippet[] = [
  { label: "def", detail: "function (en)", insertText: "def ${1:name}(${2:args}):\n\t$0" },
  { label: "fafanua", detail: "function (sw)", insertText: "fafanua ${1:jina}(${2:hoja}):\n\t$0" },
  {
    label: "class",
    detail: "class with constructor (en)",
    insertText: "class ${1:Name}(${2:object}):\n\tdef __init__(self, ${3:args}):\n\t\t$0",
  },
  {
    label: "ainisha",
    detail: "class with constructor (sw)",
    insertText: "ainisha ${1:Jina}(${2:object}):\n\tfafanua __anza__(nafsi, ${3:hoja}):\n\t\t$0",
  },
  { label: "if", detail: "if block (en)", insertText: "if ${1:condition}:\n\t$0" },
  { label: "ikiwa", detail: "if block (sw)", insertText: "ikiwa ${1:sharti}:\n\t$0" },
  {
    label: "ifelse",
    detail: "if/elif/else block (en)",
    insertText: "if ${1:condition}:\n\t$2\nelif ${3:other}:\n\t$4\nelse:\n\t$0",
  },
  {
    label: "ikiwaingine",
    detail: "if/elif/else block (sw)",
    insertText: "ikiwa ${1:sharti}:\n\t$2\nikiwaingine ${3:sharti_engine}:\n\t$4\ningine:\n\t$0",
  },
  { label: "for", detail: "for loop (en)", insertText: "for ${1:item} in ${2:items}:\n\t$0" },
  { label: "kwa", detail: "for loop (sw)", insertText: "kwa ${1:kitu} katika ${2:vitu}:\n\t$0" },
  { label: "while", detail: "while loop (en)", insertText: "while ${1:condition}:\n\t$0" },
  { label: "wakati", detail: "while loop (sw)", insertText: "wakati ${1:sharti}:\n\t$0" },
  {
    label: "try",
    detail: "try/except/finally (en)",
    insertText: "try:\n\t$1\nexcept ${2:Exception} as ${3:error}:\n\t$4\nfinally:\n\t$0",
  },
  {
    label: "jaribu",
    detail: "try/except/finally (sw)",
    insertText: "jaribu:\n\t$1\nisipokuwa ${2:Isipokuwa} kama ${3:kosa}:\n\t$4\nmwishowe:\n\t$0",
  },
  {
    label: "with",
    detail: "context manager (en)",
    insertText: "with ${1:open(path, \"r\")} as ${2:handle}:\n\t$0",
  },
  {
    label: "pamoja",
    detail: "context manager (sw)",
    insertText: "pamoja ${1:fungua(njia, \"r\")} kama ${2:faili}:\n\t$0",
  },
  {
    label: "import",
    detail: "import module (en)",
    insertText: "import ${1:module}",
  },
  {
    label: "leta",
    detail: "import module (sw)",
    insertText: "leta ${1:moduli}",
  },
  {
    label: "fromimport",
    detail: "from module import name (en)",
    insertText: "from ${1:module} import ${2:name}",
  },
  {
    label: "kutoka",
    detail: "from module import name (sw)",
    insertText: "kutoka ${1:moduli} leta ${2:jina}",
  },
  {
    label: "main",
    detail: "main guard (en)",
    insertText: "if __name__ == \"__main__\":\n\t$0",
  },
  {
    label: "kuu",
    detail: "main guard (sw)",
    insertText: "ikiwa __jina__ == \"__kuu__\":\n\t$0",
  },
  {
    label: "comprehension",
    detail: "list comprehension (en)",
    insertText: "[${1:item} for ${1:item} in ${2:items} if ${3:condition}]",
  },
  {
    label: "orodha_kompyuta",
    detail: "list comprehension (sw)",
    insertText: "[${1:kitu} kwa ${1:kitu} katika ${2:vitu} ikiwa ${3:sharti}]",
  },
  {
    label: "async",
    detail: "async function (en)",
    insertText: "async def ${1:name}(${2:args}):\n\t$0",
  },
  {
    label: "sambamba",
    detail: "async function (sw)",
    insertText: "sambamba fafanua ${1:jina}(${2:hoja}):\n\t$0",
  },
  {
    label: "docstring",
    detail: "function/class docstring",
    insertText: "\"\"\"${1:Summary.}\"\"\"\n$0",
  },
];

let configured = false;

export function setupMonaco(): void {
  if (configured) return;
  configured = true;

  // Bundle the worker instead of loading it from a CDN: the IDE must work offline.
  self.MonacoEnvironment = { getWorker: () => new EditorWorker() };
  loader.config({ monaco });

  monaco.languages.register({
    id: LANGUAGE_ID,
    extensions: [".py", ".sw", ".swa", ".swalang"],
    aliases: ["Swalang", "swalang"],
  });
  monaco.languages.setLanguageConfiguration(LANGUAGE_ID, {
    comments: { lineComment: "#" },
    brackets: [
      ["{", "}"],
      ["[", "]"],
      ["(", ")"],
    ],
    autoClosingPairs: [
      { open: "{", close: "}" },
      { open: "[", close: "]" },
      { open: "(", close: ")" },
      { open: "'", close: "'" },
      { open: '"', close: '"' },
      { open: '"""', close: '"""' },
    ],
    surroundingPairs: [
      { open: "{", close: "}" },
      { open: "[", close: "]" },
      { open: "(", close: ")" },
      { open: "'", close: "'" },
      { open: '"', close: '"' },
    ],
    indentationRules: {
      // A block opens after a colon at the end of the line.
      increaseIndentPattern: /^\s*(?:.*:\s*)$/,
      decreaseIndentPattern: /^\s*(?:else|elif|except|finally|ingine|ikiwaingine|isipokuwa|mwishowe)\b.*:\s*$/,
    },
  });
  monaco.languages.setMonarchTokensProvider(LANGUAGE_ID, monarch());

  registerThemes();
  registerCompletions();
}

function monarch(): monaco.languages.IMonarchLanguage {
  return {
    defaultToken: "",
    tokenPostfix: ".swalang",
    keywords: [...ALL_KEYWORDS],
    builtins: [...BUILTINS],
    dunders: [...DUNDERS],
    brackets: [
      { open: "[", close: "]", token: "delimiter.bracket" },
      { open: "{", close: "}", token: "delimiter.bracket" },
      { open: "(", close: ")", token: "delimiter.parenthesis" },
    ],
    operators: [
      "+", "-", "*", "/", "//", "%", "**", "=", "+=", "-=", "*=", "/=", "%=",
      "==", "!=", "<", ">", "<=", ">=", "&", "|", "^", "~", "<<", ">>", "->",
      ":=", "@",
    ],
    symbols: /[=!<>+\-*/%&|^~@:]+/,
    tokenizer: {
      root: [
        [/#.*$/, "comment"],
        [/"""/, { token: "string.quote", bracket: "@open", next: "@tripleDouble" }],
        [/'''/, { token: "string.quote", bracket: "@open", next: "@tripleSingle" }],
        [/([rRbBfFuU]{0,2})(")/, ["string.affix", { token: "string.quote", bracket: "@open", next: "@double" }]],
        [/([rRbBfFuU]{0,2})(')/, ["string.affix", { token: "string.quote", bracket: "@open", next: "@single" }]],
        [/\b0[xX][0-9a-fA-F_]+\b/, "number.hex"],
        [/\b0[bB][01_]+\b/, "number.binary"],
        [/\b0[oO][0-7_]+\b/, "number.octal"],
        [/\b\d[\d_]*\.\d[\d_]*(?:[eE][+-]?\d+)?\b/, "number.float"],
        [/\b\d[\d_]*[eE][+-]?\d+\b/, "number.float"],
        [/\b\d[\d_]*[jJ]?\b/, "number"],
        [/@[A-Za-z_][\w.]*/, "annotation"],
        [/__[A-Za-z0-9_]+__/, "keyword.dunder"],
        [/[A-Za-z_]\w*/, {
          cases: {
            "@keywords": "keyword",
            "@builtins": "predefined",
            "@dunders": "keyword.dunder",
            "@default": "identifier",
          },
        }],
        [/[;,.]/, "delimiter"],
        [/[{}()[\]]/, "@brackets"],
        [/[+\-*/%=!<>&|^~:@]+/, "operator"],
      ],
      double: [
        [/[^\\"]+/, "string"],
        [/\\./, "string.escape"],
        [/"/, { token: "string.quote", bracket: "@close", next: "@pop" }],
      ],
      single: [
        [/[^\\']+/, "string"],
        [/\\./, "string.escape"],
        [/'/, { token: "string.quote", bracket: "@close", next: "@pop" }],
      ],
      tripleDouble: [
        [/[^"\\]+/, "string"],
        [/\\./, "string.escape"],
        [/"""/, { token: "string.quote", bracket: "@close", next: "@pop" }],
      ],
      tripleSingle: [
        [/[^'\\]+/, "string"],
        [/\\./, "string.escape"],
        [/'''/, { token: "string.quote", bracket: "@close", next: "@pop" }],
      ],
    },
  };
}

function registerThemes(): void {
  monaco.editor.defineTheme("swalang-dark", {
    base: "vs-dark",
    inherit: true,
    rules: [
      { token: "comment", foreground: "6b7f8f", fontStyle: "italic" },
      { token: "keyword", foreground: "7dd3fc", fontStyle: "bold" },
      { token: "keyword.dunder", foreground: "c4b5fd" },
      { token: "predefined", foreground: "86efac" },
      { token: "string", foreground: "fcd34d" },
      { token: "string.escape", foreground: "fda4af" },
      { token: "number", foreground: "fdba74" },
      { token: "annotation", foreground: "f0abfc" },
      { token: "operator", foreground: "94a3b8" },
    ],
    colors: {
      "editor.background": "#0b1220",
      "editor.lineHighlightBackground": "#131c2e",
      "editorLineNumber.foreground": "#3f4f63",
      "editorLineNumber.activeForeground": "#93a4b8",
      "editorIndentGuide.background1": "#1b2637",
      "editor.selectionBackground": "#1e3a5f",
    },
  });
  monaco.editor.defineTheme("swalang-light", {
    base: "vs",
    inherit: true,
    rules: [
      { token: "comment", foreground: "6b7280", fontStyle: "italic" },
      { token: "keyword", foreground: "0369a1", fontStyle: "bold" },
      { token: "keyword.dunder", foreground: "6d28d9" },
      { token: "predefined", foreground: "15803d" },
      { token: "string", foreground: "a16207" },
      { token: "number", foreground: "c2410c" },
      { token: "annotation", foreground: "a21caf" },
    ],
    colors: {
      "editor.background": "#ffffff",
    },
  });
}

function registerCompletions(): void {
  monaco.languages.registerCompletionItemProvider(LANGUAGE_ID, {
    triggerCharacters: [".", "@"],
    provideCompletionItems: (model, position) => {
      const word = model.getWordUntilPosition(position);
      const range = new monaco.Range(
        position.lineNumber,
        word.startColumn,
        position.lineNumber,
        word.endColumn,
      );
      const keywordItems = ALL_KEYWORDS.map((keyword) => ({
        label: keyword,
        kind: monaco.languages.CompletionItemKind.Keyword,
        insertText: keyword,
        range,
      }));
      const builtinItems = BUILTINS.map((name) => ({
        label: name,
        kind: monaco.languages.CompletionItemKind.Function,
        detail: "builtin",
        insertText: `${name}($0)`,
        insertTextRules: monaco.languages.CompletionItemInsertTextRule.InsertAsSnippet,
        range,
      }));
      const dunderItems = DUNDERS.map((name) => ({
        label: name,
        kind: monaco.languages.CompletionItemKind.Method,
        detail: "dunder",
        insertText: `${name}($0)`,
        insertTextRules: monaco.languages.CompletionItemInsertTextRule.InsertAsSnippet,
        range,
      }));
      const snippets = SWALANG_SNIPPETS.map((snippet) => ({
        ...snippet,
        kind: monaco.languages.CompletionItemKind.Snippet,
        insertTextRules: monaco.languages.CompletionItemInsertTextRule.InsertAsSnippet,
        range,
      }));
      return { suggestions: [...keywordItems, ...builtinItems, ...dunderItems, ...snippets] };
    },
  });
}
