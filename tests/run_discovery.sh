#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --script tests/discovery.gd -- host &
host_pid=$!
trap 'kill "$host_pid" 2>/dev/null || true' EXIT
sleep 1
"$GODOT" --headless --path . --script tests/discovery.gd -- client "$@"
wait "$host_pid"
trap - EXIT
