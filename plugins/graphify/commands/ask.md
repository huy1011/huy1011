---
description: Answer a question about this codebase from the Graphify graph first
argument-hint: "<question>"
---

Answer this question about the codebase: $ARGUMENTS

Use the graphify skill workflow: query the graph first (query_graph / get_node / shortest_path / affected),
then read only the specific file ranges it points to. At the end, list the files and lines you relied on.
