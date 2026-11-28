#!/usr/bin/env bash
# Shared helpers for the graphify plugin. Sourced, not executed.

# Package spec used when graphify is not installed and we fall back to uvx.
GRAPHIFY_SPEC="${GRAPHIFY_SPEC:-graphifyy[mcp]>=0.9.122}"

# Project the session is working in.
graphify_project_dir() {
  printf '%s\n' "${CLAUDE_PROJECT_DIR:-$PWD}"
}

# Run a graphify executable ("graphify" or "graphify-mcp").
# Order: $GRAPHIFY_BIN_DIR, PATH, ~/.local/bin, then uvx (downloads on first use).
graphify_exec() {
  local exe="$1"; shift
  local candidate
  for candidate in \
    "${GRAPHIFY_BIN_DIR:+$GRAPHIFY_BIN_DIR/$exe}" \
    "$(command -v "$exe" 2>/dev/null)" \
    "$HOME/.local/bin/$exe"; do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then
      exec "$candidate" "$@"
    fi
  done
  if command -v uvx >/dev/null 2>&1; then
    exec uvx --quiet --from "$GRAPHIFY_SPEC" "$exe" "$@"
  fi
  echo "graphify plugin: '$exe' not found. Install it with: uv tool install 'graphifyy[mcp]'  (or: pipx install 'graphifyy[mcp]')" >&2
  exit 127
}

graphify_available() {
  [ -n "${GRAPHIFY_BIN_DIR:-}" ] && [ -x "$GRAPHIFY_BIN_DIR/graphify" ] && return 0
  command -v graphify >/dev/null 2>&1 && return 0
  [ -x "$HOME/.local/bin/graphify" ] && return 0
  command -v uvx >/dev/null 2>&1 && return 0
  return 1
}
