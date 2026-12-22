#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-27901}"
MODE="${MODE:-2}"
MAP="${MAP:-tidal_watch}"
LOGS="$(mktemp -d)"
PIDS=()
cleanup() {
  for pid in "${PIDS[@]}"; do kill "$pid" 2>/dev/null || true; done
  rm -rf "$LOGS"
}
trap cleanup EXIT
"$GODOT" --headless --path . --script tests/smoke.gd -- host "$PORT" "$MODE" "$MAP" >"$LOGS/host" 2>&1 &
PIDS+=("$!")
sleep 1
for i in {1..7}; do
  "$GODOT" --headless --path . --script tests/smoke.gd -- client "$PORT" "$MODE" "$MAP" >"$LOGS/client-$i" 2>&1 &
  PIDS+=("$!")
done
result=0
for pid in "${PIDS[@]}"; do wait "$pid" || result=1; done
for log in "$LOGS"/*; do echo "--- $(basename "$log") ---"; cat "$log"; done
if grep -Eq 'SCRIPT ERROR|ERROR:' "$LOGS"/*; then result=1; fi
exit "$result"
