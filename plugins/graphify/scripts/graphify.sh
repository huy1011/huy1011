#!/usr/bin/env bash
# Run the graphify CLI (installed copy, or uvx fallback).
set -euo pipefail
. "$(dirname "$0")/lib.sh"
# Hooks/commands from this plugin never spend LLM tokens unless the user opts in.
export GRAPHIFY_BACKEND="${GRAPHIFY_BACKEND:-none}"
graphify_exec graphify "$@"
