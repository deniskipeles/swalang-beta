import { useState } from "react";
import type { TreeNode } from "../lib/api";

interface Props {
  nodes: TreeNode[];
  root: string | null;
  onOpen: (path: string) => void;
  activePath: string | null;
}

export function FileTree({ nodes, root, onOpen, activePath }: Props) {
  if (!root) {
    return (
      <div className="pane-empty">
        <p>No folder open.</p>
        <p className="muted">Use “Open folder” to load a project.</p>
      </div>
    );
  }
  return (
    <div className="file-tree" role="tree">
      {nodes.map((node) => (
        <Node key={node.path} node={node} depth={0} onOpen={onOpen} activePath={activePath} />
      ))}
      {nodes.length === 0 && <p className="pane-empty muted">This folder is empty.</p>}
    </div>
  );
}

function Node({
  node,
  depth,
  onOpen,
  activePath,
}: {
  node: TreeNode;
  depth: number;
  onOpen: (path: string) => void;
  activePath: string | null;
}) {
  const [open, setOpen] = useState(depth === 0);
  const indent = { paddingLeft: `${8 + depth * 14}px` };

  if (node.isDir) {
    return (
      <div role="treeitem" aria-expanded={open}>
        <button className="tree-row dir" style={indent} onClick={() => setOpen(!open)}>
          <span className={`chevron ${open ? "open" : ""}`}>▸</span>
          <span className="tree-icon">📁</span>
          <span className="tree-name">{node.name}</span>
        </button>
        {open &&
          node.children.map((child) => (
            <Node key={child.path} node={child} depth={depth + 1} onOpen={onOpen} activePath={activePath} />
          ))}
      </div>
    );
  }

  return (
    <button
      role="treeitem"
      className={`tree-row file ${activePath === node.path ? "active" : ""}`}
      style={indent}
      onClick={() => onOpen(node.path)}
      title={node.path}
    >
      <span className="tree-icon">{iconFor(node.name)}</span>
      <span className="tree-name">{node.name}</span>
    </button>
  );
}

function iconFor(name: string): string {
  if (name.endsWith(".py") || name.endsWith(".swalang")) return "◆";
  if (name.endsWith(".md")) return "▤";
  if (name.endsWith(".json")) return "{}";
  return "·";
}
