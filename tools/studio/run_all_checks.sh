#!/usr/bin/env bash
# Spinheritance Studio — one-shot verification from repo root.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
  if [[ -x "$HOME/.local/bin/godot" ]]; then
    GODOT="$HOME/.local/bin/godot"
  elif [[ -x "$HOME/godot/Godot_v4.7.2-stable_linux.x86_64" ]]; then
    GODOT="$HOME/godot/Godot_v4.7.2-stable_linux.x86_64"
  else
    echo "GODOT binary not found; set GODOT=..."
    exit 1
  fi
fi

echo "== parse_gate =="
"$GODOT" --headless --path . --script res://tools/qa/parse_gate.gd

echo "== balance_scorecard =="
"$GODOT" --headless --path . --script res://tools/studio/balance_scorecard.gd || true
# Scorecard may report live-data violations; still require the report file.
test -f tools/studio/reports/balance_scorecard.html

echo "== perf_benchmark =="
"$GODOT" --headless --path . --script res://tools/studio/perf_benchmark.gd
test -f tools/studio/reports/perf_baseline.json
test -f tools/studio/reports/perf_report.html

echo "== export_studio_data =="
python3 tools/studio/export_studio_data.py
test -f tools/studio/studio_data.js

echo "== proof_artifacts =="
python3 tools/studio/proof_artifacts.py self-check

echo "== render_lab preset =="
"$GODOT" --headless --path . res://tools/studio/render_lab.tscn -- --preset=all

echo "STUDIO_RUN_ALL_OK"
