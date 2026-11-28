---
name: graphify
description: Query the project's Graphify knowledge graph instead of grepping or reading many files. Use whenever you need to understand how this codebase is structured, find where a symbol/feature lives, trace what calls or depends on something, see what a change would break, or get an architecture overview — before opening files. Also use when the user mentions graphify, the code graph, graph.json or GRAPH_REPORT.md, or asks to build/refresh the graph.
---

# Graphify: query the map, not the files

This plugin keeps a knowledge graph of the current project at `graphify-out/graph.json`.
It is built locally with tree-sitter (code only, no LLM, nothing leaves the machine) and
refreshed in the background at session start and after turns that changed code.

Reading files costs tokens on every read. A graph query returns just the relevant nodes,
their file and line, and how they connect. Use the graph to find the 2–3 places that matter,
then read only those lines.

## Workflow

1. **Orient** — broad question about the codebase:
   `query_graph` with a plain-language `question` (default `token_budget` ~2000; raise it only
   if the result says TRUNCATED and the answer is likely among the cut nodes, or narrow with
   `context_filter`). For an architecture overview use `god_nodes` (hubs) and `get_community`.
2. **Zoom in** — a specific symbol or file: `get_node`, then `get_neighbors`.
3. **Connect** — how A reaches B: `shortest_path`.
4. **Impact** — before changing something shared: `affected` (reverse traversal: what breaks).
5. **Read** — open only the files/line ranges the graph pointed to (`src=… loc=L…`).

Edge tags: `EXTRACTED` = explicit in source (imports, defs); `INFERRED` = resolved by graphify
(e.g. call targets, with a confidence score). Treat INFERRED as a strong hint and confirm in code
when correctness matters.

## If MCP tools are unavailable

Use the CLI through the plugin wrapper (works with an installed `graphify` or via `uvx`):

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/graphify.sh" query "how is auth handled"   # --budget N, --depth N
"${CLAUDE_PLUGIN_ROOT}/scripts/graphify.sh" explain "UserService"
"${CLAUDE_PLUGIN_ROOT}/scripts/graphify.sh" path "LoginController" "Database"
```

## Graph missing or stale

- Missing: the first build runs in the background at session start. Check
  `graphify-out/.plugin-build.log`, or build now with `/graphify:build`.
- Stale after big refactors that delete code: `graphify update` refuses to shrink the graph;
  run `/graphify:build --force`.
- `GRAPH_REPORT.md` is a long human-oriented summary — prefer targeted queries over reading it whole.
- Docs/PDF/image semantic extraction needs an LLM backend and is **not** run by this plugin
  automatically (it would spend tokens). Only do it if the user asks (`graphify extract`).

## Don't

- Don't read whole directories "to get context" when a graph query can answer.
- Don't commit `graphify-out/` (the plugin adds it to `.git/info/exclude`).
