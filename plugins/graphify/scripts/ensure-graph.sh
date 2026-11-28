#!/usr/bin/env bash
# Hook entry point. Keeps <project>/graphify-out/graph.json built and fresh.
#   session-start : build the graph if missing, otherwise refresh it; tell Claude how to use it
#   stop          : refresh the graph if code changed since the last build (throttled)
# All builds are code-only (tree-sitter AST, GRAPHIFY_BACKEND=none), run in the
# background, and never block or fail the session.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"

MODE="${1:-session-start}"
cat >/dev/null 2>&1 || true   # drain hook JSON on stdin

[ "${GRAPHIFY_PLUGIN_DISABLE:-0}" = "1" ] && exit 0
PROJECT_DIR="$(graphify_project_dir)"
[ -d "$PROJECT_DIR" ] || exit 0
# Never map the home directory or filesystem root.
case "$(cd "$PROJECT_DIR" && pwd -P)" in "/"|"$(cd "$HOME" 2>/dev/null && pwd -P)") exit 0 ;; esac
graphify_available || exit 0

OUT="$PROJECT_DIR/graphify-out"
GRAPH="$OUT/graph.json"
LOCK="$OUT/.plugin-build.lock"
LOG="$OUT/.plugin-build.log"
THROTTLE_SECS="${GRAPHIFY_REFRESH_THROTTLE:-120}"

mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0; }

# Keep graphify-out/ out of git without touching the project's .gitignore.
exclude_from_git() {
  local gitdir
  gitdir="$(git -C "$PROJECT_DIR" rev-parse --git-dir 2>/dev/null)" || return 0
  case "$gitdir" in /*) ;; *) gitdir="$PROJECT_DIR/$gitdir" ;; esac
  git -C "$PROJECT_DIR" check-ignore -q graphify-out/graph.json 2>/dev/null && return 0
  mkdir -p "$gitdir/info" && echo "graphify-out/" >> "$gitdir/info/exclude"
}

# Start a background `graphify update` unless one is already running.
start_build() {
  mkdir -p "$OUT"
  if [ -d "$LOCK" ]; then
    # Clear a lock left behind for more than 30 minutes.
    if [ $(( $(date +%s) - $(mtime "$LOCK") )) -lt 1800 ]; then return 1; fi
    rmdir "$LOCK" 2>/dev/null
  fi
  mkdir "$LOCK" 2>/dev/null || return 1
  (
    cd "$PROJECT_DIR" || exit 0
    echo "[$(date '+%F %T')] graphify update ($MODE)" >> "$LOG"
    "$HERE/graphify.sh" update . >> "$LOG" 2>&1
    echo "[$(date '+%F %T')] done (exit $?)" >> "$LOG"
    rmdir "$LOCK" 2>/dev/null
  ) </dev/null >/dev/null 2>&1 &
  disown 2>/dev/null || true
  return 0
}

# Any source file newer than graph.json (ignores output, VCS and dependency dirs)?
code_changed_since_build() {
  [ -f "$GRAPH" ] || return 0
  local hit
  hit="$(cd "$PROJECT_DIR" && find . \
      \( -name .git -o -name graphify-out -o -name node_modules -o -name .venv -o -name venv \
         -o -name __pycache__ -o -name dist -o -name build -o -name target -o -name .next \) -prune \
      -o -type f -newer "$GRAPH" -print -quit 2>/dev/null)"
  [ -n "$hit" ]
}

context() {
  # Emit SessionStart additionalContext as JSON.
  python3 - "$1" <<'PY' 2>/dev/null || printf '%s\n' "$1"
import json, sys
print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": sys.argv[1]}}))
PY
}

case "$MODE" in
  session-start)
    exclude_from_git
    if [ -f "$GRAPH" ]; then
      start_build >/dev/null || true
      context "Graphify: a knowledge graph of this project exists at graphify-out/graph.json (refreshing in the background). For questions about how this codebase is structured, where something lives, what calls/depends on what, or what a change would affect, query it FIRST with the graphify MCP tools (query_graph, get_node, get_neighbors, shortest_path, affected, god_nodes, get_community) and only open the specific files/lines it points to. Use the graphify skill for details."
    else
      start_build >/dev/null || true
      context "Graphify: building a code knowledge graph of this project in the background (graphify-out/graph.json, code-only, no LLM). Once it exists, prefer the graphify MCP tools (query_graph, get_node, shortest_path, affected) over grepping/reading many files. If a tool reports the graph is missing, it is still building: check graphify-out/.plugin-build.log."
    fi
    ;;
  stop)
    [ -f "$GRAPH" ] || exit 0
    [ $(( $(date +%s) - $(mtime "$GRAPH") )) -lt "$THROTTLE_SECS" ] && exit 0
    code_changed_since_build && start_build >/dev/null
    ;;
esac
exit 0
