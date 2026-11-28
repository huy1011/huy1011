---
description: Build or refresh the Graphify knowledge graph for this project (code-only, no LLM)
argument-hint: "[--force]"
allowed-tools: Bash
---

Build or refresh this project's Graphify graph now, in the foreground.

Run (from the project root):

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/graphify.sh" update . $ARGUMENTS
```

Then report, briefly in the user's language: node/edge/community counts from the output, the build time,
and that `graphify-out/graph.html` can be opened in a browser. If it refused because the new graph
has fewer nodes, explain that and suggest `/graphify:build --force`.
