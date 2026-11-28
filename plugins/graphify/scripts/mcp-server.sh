#!/usr/bin/env bash
# Start the Graphify MCP server (stdio) for the current project.
# The graph is loaded lazily and reloaded when graph.json changes, so the server
# can start before the first build finishes.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
PROJECT_DIR="$(graphify_project_dir)"
GRAPH="${GRAPHIFY_GRAPH:-$PROJECT_DIR/graphify-out/graph.json}"
cd "$PROJECT_DIR"
graphify_exec graphify-mcp "$GRAPH"
