---
description: Show the state of this project's Graphify graph
allowed-tools: Bash, mcp__plugin_graphify_graphify__graph_stats
---

Report the Graphify graph status for this project:

1. Call the graphify MCP `graph_stats` tool (nodes, edges, communities, built-at commit vs HEAD).
   If MCP is unavailable, run `ls -la graphify-out/` and `tail -5 graphify-out/.plugin-build.log`.
2. Say whether a background build is running (`graphify-out/.plugin-build.lock` exists).
3. Keep it to a few lines, in the user's language.
