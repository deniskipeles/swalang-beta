/** Typed wrappers around the Rust commands. */
import { Channel, invoke } from "@tauri-apps/api/core";

export interface RuntimeEntry {
  language: string;
  engine: string;
  path: string;
  available: boolean;
  sizeBytes: number;
}

export interface RuntimeInfo {
  resourcesRoot: string;
  stdlibPath: string;
  docsPath: string;
  examplesPath: string;
  binName: string;
  version: string;
  builtAt: string;
  goVersion: string;
  runtimes: RuntimeEntry[];
}

export interface ProjectInfo {
  root: string;
  name: string;
}

export interface TreeNode {
  name: string;
  path: string;
  isDir: boolean;
  children: TreeNode[];
}

export interface TextFile {
  path: string;
  content: string;
  bytes: number;
}

export interface DocEntry {
  slug: string;
  title: string;
  section: string;
  words: number;
}

export interface DocPage {
  slug: string;
  title: string;
  markdown: string;
}

export interface DocHit {
  slug: string;
  title: string;
  line: number;
  snippet: string;
}

export interface ExampleEntry {
  name: string;
  path: string;
  language: string;
  topic: string;
}

export type RunEvent =
  | { kind: "started"; pid: number | null; script: string }
  | { kind: "stdout"; chunk: string }
  | { kind: "stderr"; chunk: string }
  | { kind: "exit"; code: number | null; durationMs: number; timedOut: boolean }
  | { kind: "failed"; message: string };

export interface RunRequest {
  language: string;
  engine: string;
  path: string;
  source?: string | null;
  stdin?: string | null;
  args?: string[];
  timeoutMs?: number | null;
}

export function isTauri(): boolean {
  return typeof window !== "undefined" && "__TAURI_INTERNALS__" in window;
}

function guard<T>(promise: Promise<T>): Promise<T> {
  if (!isTauri()) {
    return Promise.reject(
      new Error("This feature needs the desktop app (run `npm run tauri dev`)."),
    );
  }
  return promise;
}

export const api = {
  runtimeInfo: () => guard(invoke<RuntimeInfo>("runtime_info")),
  projectRoot: () => guard(invoke<ProjectInfo | null>("project_root")),
  setProjectRoot: (path: string) => guard(invoke<ProjectInfo>("set_project_root", { path })),
  grantPath: (path: string) => guard(invoke<void>("grant_path", { path })),
  scratchPath: () => guard(invoke<string>("scratch_path")),
  listTree: () => guard(invoke<TreeNode[]>("list_tree")),
  readTextFile: (path: string) => guard(invoke<TextFile>("read_text_file", { path })),
  writeTextFile: (path: string, content: string) =>
    guard(invoke<number>("write_text_file", { path, content })),
  listDocs: () => guard(invoke<DocEntry[]>("list_docs")),
  readDoc: (slug: string) => guard(invoke<DocPage>("read_doc", { slug })),
  searchDocs: (query: string) => guard(invoke<DocHit[]>("search_docs", { query })),
  listExamples: () => guard(invoke<ExampleEntry[]>("list_examples")),
  runProgram: (request: RunRequest, onEvent: (event: RunEvent) => void) => {
    const channel = new Channel<RunEvent>();
    channel.onmessage = onEvent;
    return guard(invoke<string>("run_program", { request, onEvent: channel }));
  },
  stopProgram: () => guard(invoke<boolean>("stop_program")),
  isRunning: () => guard(invoke<boolean>("is_running")),
};
