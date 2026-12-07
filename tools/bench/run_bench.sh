#!/usr/bin/env bash
# Headless benchmark: N scripted turns (item use, Take, slash, map idle).
# Usage (repo root, Git Bash on Cherry or Linux):
#   ./tools/bench/run_bench.sh [label]
#   GODOT=/path/to/Godot_v4.7.2-stable_* BENCH_TURNS=12 ./tools/bench/run_bench.sh before
# Writes build/bench/<label>/{summary.json,actions.csv,frames.csv,log.txt}.
# The game's save folder (user://) is pointed at a throwaway temp dir, so a
# bench run never touches a real Spinheritance save.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

LABEL="${1:-run-$(date +%Y%m%d-%H%M%S)}"
GODOT_BIN="${GODOT:-}"
if [[ -z "$GODOT_BIN" ]]; then
	for c in \
		"/c/Users/Natha/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" \
		"$HOME/godot/Godot_v4.7.2-stable_linux.x86_64" \
		"Godot_v4.7.2-stable_linux.x86_64" \
		"godot"
	do
		if command -v "$c" >/dev/null 2>&1 || [[ -x "$c" ]]; then
			GODOT_BIN="$c"
			break
		fi
	done
fi
if [[ -z "$GODOT_BIN" ]]; then
	echo "Godot 4.7.2 not found. Set GODOT=/path/to/Godot_v4.7.2-stable_*." >&2
	exit 2
fi

winpath() {
	if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else echo "$1"; fi
}

OUT="$ROOT/build/bench/$LABEL"
mkdir -p "$OUT"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

if [[ ! -d .godot/imported ]]; then
	echo "No .godot/imported yet; running a one-time --import first..."
	"$GODOT_BIN" --headless --path "$ROOT" --import >"$OUT/import.txt" 2>&1 || true
fi

echo "Bench label=$LABEL out=$OUT"
set +e
APPDATA="$(winpath "$SANDBOX")" XDG_DATA_HOME="$SANDBOX" BENCH_OUT="$(winpath "$OUT")" BENCH_LABEL="$LABEL" \
	"$GODOT_BIN" --headless --path "$ROOT" --script res://tools/bench/bench_turns.gd >"$OUT/log.txt" 2>&1
CODE=$?
set -e
grep -E '^BENCH_(SUM|HOT|NODES|HANG|FAIL|OUT|OK)' "$OUT/log.txt" || true
# Godot 4.7.2 headless can segfault while freeing the scene after quit();
# the BENCH_OK token (printed after every file is written) is the real result.
if grep -q '^BENCH_OK' "$OUT/log.txt"; then
	[[ "$CODE" -ne 0 ]] && echo "Note: Godot exited $CODE after BENCH_OK (known late teardown crash)."
	exit 0
fi
echo "BENCH failed (exit $CODE). See $OUT/log.txt" >&2
exit 1
