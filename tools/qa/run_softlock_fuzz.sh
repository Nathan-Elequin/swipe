#!/usr/bin/env bash
# Soft-lock fuzz: random legal inputs over many seeds; fails on blocked input.
# Usage (repo root, Git Bash on Cherry or Linux):
#   ./tools/qa/run_softlock_fuzz.sh                       # seeds 1..12
#   FUZZ_SEED_START=7 FUZZ_SEEDS=1 ./tools/qa/run_softlock_fuzz.sh   # replay one seed
#   GODOT=/path/to/Godot_v4.7.2-stable_* FUZZ_SEEDS=40 ./tools/qa/run_softlock_fuzz.sh
# Knobs: FUZZ_SEEDS FUZZ_SEED_START FUZZ_ACTIONS FUZZ_BLOCK_SEC FUZZ_SEED_SEC FUZZ_UNDO
# FUZZ_BLK (see tools/qa/softlock_fuzz.gd), FUZZ_FREEZE_SEC (30, this script's
# watchdog). Full log: build/fuzz/softlock-<start>-<n>.txt
# The game's save folder (user://) points at a throwaway temp dir for the run.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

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

mkdir -p "$ROOT/build/fuzz"
LOG="$ROOT/build/fuzz/softlock-${FUZZ_SEED_START:-1}-${FUZZ_SEEDS:-12}.txt"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

if [[ ! -d .godot/imported ]]; then
	echo "No .godot/imported yet; running a one-time --import first..."
	"$GODOT_BIN" --headless --path "$ROOT" --import >"$ROOT/build/fuzz/import.txt" 2>&1 || true
fi

kill_tree() {
	# Git Bash: the console wrapper starts the real Godot as a child; kill the Windows tree.
	if [[ -r "/proc/$1/winpid" ]] && command -v taskkill >/dev/null 2>&1; then
		taskkill //F //T //PID "$(cat "/proc/$1/winpid")" >/dev/null 2>&1 || true
	fi
	kill -9 "$1" 2>/dev/null || true
}

# Freeze watchdog: the fuzz prints FUZZ_HB every 5 s from the main loop. If the log
# stops growing for FUZZ_FREEZE_SEC the main thread is frozen (an in-game watchdog
# cannot fire then), so kill Godot and report the seed that was running.
FREEZE_SEC="${FUZZ_FREEZE_SEC:-30}"
FROZE=0
set +e
APPDATA="$(winpath "$SANDBOX")" XDG_DATA_HOME="$SANDBOX" \
	"$GODOT_BIN" --headless --path "$ROOT" --script res://tools/qa/softlock_fuzz.gd >"$LOG" 2>&1 &
GPID=$!
LAST_SIZE=-1
STILL=0
while kill -0 "$GPID" 2>/dev/null; do
	sleep 2
	SIZE=$(wc -c <"$LOG" 2>/dev/null || echo 0)
	if [[ "$SIZE" -eq "$LAST_SIZE" ]]; then
		STILL=$((STILL + 2))
	else
		STILL=0
		LAST_SIZE=$SIZE
	fi
	if [[ "$STILL" -ge "$FREEZE_SEC" ]] && ! grep -qE '^FUZZ_(OK|FAIL)$' "$LOG"; then
		FROZE=1
		kill_tree "$GPID"
		break
	fi
done
wait "$GPID"
CODE=$?
set -e
grep -E '^FUZZ_(SEED|FAIL_DETAIL|SUMMARY|OK|FAIL|ERROR)' "$LOG" || true
if [[ "$FROZE" -eq 1 ]]; then
	echo "FUZZ_FREEZE no output for ${FREEZE_SEC}s; Godot killed. Seed running:"
	grep -E '^FUZZ_START' "$LOG" | tail -n 1
	echo "Last inputs:"
	grep -E '^FUZZ_ACT' "$LOG" | tail -n 6
	echo "Soft-lock fuzz: game froze (main thread hang). Log: $LOG" >&2
	exit 1
fi
# Godot 4.7.2 headless can segfault while tearing down after quit(); trust the token.
if grep -q '^FUZZ_OK' "$LOG"; then
	[[ "$CODE" -ne 0 ]] && echo "Note: Godot exited $CODE after FUZZ_OK (known late teardown crash)."
	exit 0
fi
if grep -q '^FUZZ_FAIL$' "$LOG"; then
	echo "Soft-lock fuzz found failing seeds (see FUZZ_FAIL_DETAIL above). Log: $LOG" >&2
	exit 1
fi
echo "Soft-lock fuzz did not finish (exit $CODE). Log: $LOG" >&2
exit 2
