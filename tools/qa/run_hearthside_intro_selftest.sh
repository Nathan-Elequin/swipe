#!/usr/bin/env bash
# Headless Wide Hearthside Dialogue Banner (Option A) selftest.
# Usage (repo root):
#   ./tools/qa/run_hearthside_intro_selftest.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

GODOT_BIN="${GODOT:-}"
if [[ -z "$GODOT_BIN" ]]; then
  for c in \
    "$HOME/godot/Godot_v4.7.2-stable_linux.x86_64" \
    "$HOME/Godot_v4.7.2-stable_linux.x86_64" \
    "/tmp/godot/Godot_v4.7.2-stable_linux.x86_64" \
    "Godot_v4.7.2-stable_linux.x86_64" \
    "godot"
  do
    if command -v "$c" >/dev/null 2>&1 || [[ -x "$c" ]]; then
      GODOT_BIN="$c"
      break
    fi
  done
fi

if [[ -z "${GODOT_BIN}" ]] || { ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; }; then
  echo "Godot 4.7.x not found." >&2
  exit 2
fi

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/hearthside-intro-selftest.XXXXXX")"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT
export XDG_DATA_HOME="$WORKDIR/xdg-data"
mkdir -p "$XDG_DATA_HOME"

if [[ ! -f "$ROOT/.godot/global_script_class_cache.cfg" ]]; then
  echo "No .godot cache yet; running one-time --import..."
  mkdir -p "$ROOT/build"
  "$GODOT_BIN" --headless --path "$ROOT" --import >"$ROOT/build/hearthside-import.out" 2>&1 || true
fi

echo "=== hearthside_intro_selftest ==="
set +e
OUT="$("$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/hearthside_intro_selftest.gd 2>&1)"
CODE=$?
set -e
echo "$OUT"
if echo "$OUT" | grep -q "HEARTHSIDE_INTRO_OK"; then
  echo "hearthside_intro_selftest: OK"
  exit 0
fi
echo "hearthside_intro_selftest: FAIL exit=$CODE" >&2
exit 1
