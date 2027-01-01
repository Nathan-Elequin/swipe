#!/usr/bin/env bash
# Tip smoke: does the game load, and does every headless self-test pass?
#
# Usage (repo root, Linux CI or Git Bash on Windows):
#   ./tools/qa/run_tip_smoke.sh
#   GODOT=/path/to/Godot_v4.7.2-stable_* ./tools/qa/run_tip_smoke.sh
#   SMOKE_ONLY='sling|undo' ./tools/qa/run_tip_smoke.sh   # only checks whose name matches (a regex)
#   SMOKE_JOBS=6 ./tools/qa/run_tip_smoke.sh               # parallel Godot workers (default: nproc, max 8)
#
# What it does, in order:
#   1. Import (retried; the 4.7.2 importer has a known late crash).
#   2. LOAD GATE. Every shipped script must parse, and the main scene must boot with no
#      script error. If this fails the run stops here: nothing else can be trusted.
#   3. EVERY self-test runs, even after one fails. Godot .gd self-tests run in a parallel
#      worker pool (each with its own throwaway save folder). Shell helpers stay serial.
#      The curated list runs first (in its old order of enqueue), then every other
#      scripts/dev/*selftest*.gd found on disk, so a new self-test is picked up without
#      editing this file.
#   4. The banned-word check for text players read, and the web loading page check.
#   5. One summary. Exit 1 if anything failed that is not listed in
#      tools/qa/smoke_known_failing.txt.
#
# tools/qa/smoke_known_failing.txt holds checks that were already red when the full list
# was first switched on. They still run and are still reported, but do not fail the run.
# The list may only shrink: fix a test, then delete its line.
#
# Save safety: the game's save folder (user://) is pointed at a throwaway temp folder for
# everything this script starts, so a run never touches a real Spinheritance save.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

GODOT_BIN="${GODOT:-}"
if [[ -z "$GODOT_BIN" ]]; then
	for c in \
		"/c/Users/Natha/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" \
		"$HOME/godot/Godot_v4.7.2-stable_linux.x86_64" \
		"$HOME/Godot_v4.7.2-stable_linux.x86_64" \
		"Godot_v4.7.2-stable_linux.x86_64" \
		"godot" \
		"/usr/local/bin/godot"
	do
		if command -v "$c" >/dev/null 2>&1 || [[ -x "$c" ]]; then
			GODOT_BIN="$c"
			break
		fi
	done
fi
if [[ -z "${GODOT_BIN}" ]] || { ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; }; then
	echo "Godot 4.7.x not found. Set GODOT to Godot_v4.7.2-stable_* (matches project.godot features)." >&2
	exit 2
fi
export GODOT="$GODOT_BIN"

winpath() {
	if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else echo "$1"; fi
}

# Throwaway save folder for this script and every script it starts.
SANDBOX="$(mktemp -d)"
LOG_DIR="${SMOKE_LOG_DIR:-$ROOT/build/smoke}"
mkdir -p "$LOG_DIR"
trap 'rm -rf "$SANDBOX"' EXIT
if command -v cygpath >/dev/null 2>&1; then
	export APPDATA="$(winpath "$SANDBOX")"
	export LOCALAPPDATA="$(winpath "$SANDBOX")"
fi
export XDG_DATA_HOME="$SANDBOX"

echo "Using Godot: $GODOT_BIN"
"$GODOT_BIN" --version || true

KNOWN_FILE="$ROOT/tools/qa/smoke_known_failing.txt"
ONLY="${SMOKE_ONLY:-}"
CHECK_TIMEOUT="${SMOKE_CHECK_SEC:-300}"
# Parallel Godot workers. Serial was ~33–39 min for ~250 process boots and brushed
# the 40-minute Actions timeout. Each worker gets its own throwaway save folder.
_SMOKE_NPROC="$(nproc 2>/dev/null || echo 4)"
SMOKE_JOBS="${SMOKE_JOBS:-$_SMOKE_NPROC}"
if [[ "$SMOKE_JOBS" -lt 1 ]]; then SMOKE_JOBS=1; fi
if [[ "$SMOKE_JOBS" -gt 8 ]]; then SMOKE_JOBS=8; fi
ERROR_RE='SCRIPT ERROR|Parse Error'
# How a self-test says "this went wrong", whichever of the house styles it uses:
# "THING_FAIL ...", "FAIL name", "  FAIL  name", "thing_selftest: FAIL", with or without
# Godot's own "ERROR: " in front when the test used push_error.
FAIL_LINE_RE='^[[:space:]]*(USER )?(ERROR: )?([a-z0-9_]+: )?([A-Z0-9_]+_)?FAIL([^A-Za-z0-9_]|$)'

NAMES=()
STATES=()   # pass | FAIL | known | fixed
NOTES=()
RAN_GD=" "
GD_QUEUE=()  # entries: name|token|strict|sandbox
SMOKE_T0="$(date +%s)"

is_known() {
	[[ -f "$KNOWN_FILE" ]] && grep -qE "^$1([[:space:]]|#|\$)" "$KNOWN_FILE"
}

record() { # name ok(0/1) note
	local name="$1" ok="$2" note="${3:-}" state
	if [[ "$ok" -eq 1 ]]; then
		if is_known "$name"; then state="fixed"; else state="pass"; fi
	else
		if is_known "$name"; then state="known"; else state="FAIL"; fi
	fi
	NAMES+=("$name"); STATES+=("$state"); NOTES+=("$note")
	printf '[%s] %s%s\n' "$state" "$name" "${note:+  ($note)}"
	if [[ "$state" == "FAIL" ]]; then
		echo "----- last lines of $LOG_DIR/$name.log -----"
		tail -n 25 "$LOG_DIR/$name.log" 2>/dev/null | cut -c1-400
		echo "-----"
	fi
}

wanted() { [[ -z "$ONLY" || "$1" =~ $ONLY ]]; }

run_capped() { # logfile cmd...
	local log="$1"; shift
	# The outer braces swallow bash's own "Segmentation fault" notice: Godot 4.7.2 often
	# crashes while quitting after the work is done, and each check judges that itself.
	{
		if command -v timeout >/dev/null 2>&1; then
			timeout "$CHECK_TIMEOUT" "$@" >"$log" 2>&1
		else
			"$@" >"$log" 2>&1
		fi
	} 2>/dev/null
}

# check_gd NAME.gd [TOKEN [strict]]      (a script in scripts/dev)
# Keep the ".gd" file name on each line below: several self-tests read this file and
# assert their own file name is in it.
#   no TOKEN        pass when Godot exits 0
#   TOKEN           pass when the token is printed (a crash while quitting afterwards is fine)
#   TOKEN strict    pass when the token is printed AND Godot exits 0
# Enqueues for the parallel pool. Call flush_gd_queue after the list is complete.
# Optional CHECK_GD_SANDBOX=/path overrides the throwaway save folder for one enqueue.
check_gd() {
	local name="${1%.gd}" token="${2:-}" strict="${3:-}"
	RAN_GD+="$name "
	wanted "$name" || return 0
	GD_QUEUE+=("${name}|${token}|${strict}|${CHECK_GD_SANDBOX:-}")
}

# True when every SCRIPT ERROR in the log sits after the first OK token line.
# Godot 4.7.2 often SCRIPT ERRORs while tearing down after the test already printed OK.
_script_errors_only_after_ok() {
	local log="$1" token="$2"
	local ok_line err_line
	ok_line="$(grep -nE "$token" "$log" | head -n1 | cut -d: -f1)"
	[[ -z "$ok_line" ]] && return 1
	while IFS= read -r err_line; do
		[[ -z "$err_line" ]] && continue
		if (( err_line < ok_line )); then
			return 1
		fi
	done < <(grep -nE '^SCRIPT ERROR' "$log" | cut -d: -f1)
	return 0
}

# Judge one Godot log the same way the old serial check_gd did. Prints name|ok|note.
_judge_gd_log() {
	local name="$1" token="$2" strict="$3" log="$4" code="$5"
	local ok=0 note=""
	# 134=SIGABRT, 137=SIGKILL/OOM under parallel workers, 139=SIGSEGV — all fine after OK.
	local late_crash_codes='^(134|137|139)$'
	if [[ -n "$token" ]]; then
		if grep -q "$token" "$log"; then
			if [[ "$strict" == "strict" && "$code" -ne 0 ]]; then note="printed $token but exit $code"; else ok=1; fi
			[[ "$ok" -eq 1 && "$code" -ne 0 ]] && note="exit $code after $token, known late crash"
		else
			note="no $token, exit $code"
		fi
	elif [[ "$code" -eq 0 ]]; then
		ok=1
	elif [[ "$code" =~ $late_crash_codes ]] \
		&& grep -qE '^[A-Z0-9_]+_OK\b' "$log" && ! grep -qE "$FAIL_LINE_RE" "$log"; then
		ok=1
		note="exit $code after its OK line, known late crash"
	else
		note="exit $code"
		[[ "$code" -eq 124 ]] && note="timed out after ${CHECK_TIMEOUT}s"
		grep -qE 'Parse Error' "$log" && note="$note, a script it loads does not parse"
	fi
	if [[ "$ok" -eq 1 ]] && grep -qE '^SCRIPT ERROR' "$log"; then
		local trust_token="$token"
		if [[ -z "$trust_token" ]]; then
			trust_token='^[A-Z0-9_]+_OK\b'
		fi
		if _script_errors_only_after_ok "$log" "$trust_token"; then
			note="${note:+$note; }SCRIPT ERROR only after OK (late quit)"
		else
			ok=0
			note="a script crashed mid-test ($(grep -cE '^SCRIPT ERROR' "$log") in the log), so its OK line cannot be trusted"
		fi
	fi
	if [[ "$ok" -eq 1 ]] && grep -qE "$FAIL_LINE_RE" "$log"; then
		ok=0
		note="exit $code, but the test printed $(grep -cE "$FAIL_LINE_RE" "$log") FAIL line(s) of its own"
	fi
	# Result line: ok is 0/1; note may contain spaces — keep as name<TAB>ok<TAB>note
	printf '%s\t%s\t%s\n' "$name" "$ok" "$note"
}

_run_one_gd_job() {
	local name="$1" token="$2" strict="$3" sandbox_override="$4"
	local log="$LOG_DIR/$name.log" result="$LOG_DIR/$name.result" code
	local job_sandbox="$sandbox_override"
	if [[ -z "$job_sandbox" ]]; then
		job_sandbox="$(mktemp -d "$SANDBOX/job.XXXXXX")"
	else
		mkdir -p "$job_sandbox"
	fi
	# Isolate user:// so parallel workers never share a save folder.
	if command -v cygpath >/dev/null 2>&1; then
		export APPDATA="$(winpath "$job_sandbox")"
		export LOCALAPPDATA="$(winpath "$job_sandbox")"
	fi
	export XDG_DATA_HOME="$job_sandbox"
	run_capped "$log" "$GODOT_BIN" --headless --path "$ROOT" --script "res://scripts/dev/$name.gd"
	code=$?
	_judge_gd_log "$name" "$token" "$strict" "$log" "$code" >"$result"
}

flush_gd_queue() {
	local total="${#GD_QUEUE[@]}"
	[[ "$total" -eq 0 ]] && return 0
	echo "Running $total Godot self-tests with $SMOKE_JOBS workers..."
	local active=0
	local entry name token strict sandbox_override
	for entry in "${GD_QUEUE[@]}"; do
		IFS='|' read -r name token strict sandbox_override <<<"$entry"
		if (( active >= SMOKE_JOBS )); then
			if wait -n 2>/dev/null; then
				((active--)) || true
			else
				# Older bash without wait -n: drain the pool, then continue.
				wait || true
				active=0
			fi
		fi
		_run_one_gd_job "$name" "$token" "$strict" "$sandbox_override" &
		((active++)) || true
	done
	wait || true
	# Record in enqueue order so the summary stays readable.
	for entry in "${GD_QUEUE[@]}"; do
		IFS='|' read -r name token strict sandbox_override <<<"$entry"
		if [[ -f "$LOG_DIR/$name.result" ]]; then
			IFS=$'\t' read -r _rname rok rnote <"$LOG_DIR/$name.result"
			record "$name" "$rok" "$rnote"
		else
			record "$name" 0 "missing result file (worker crashed?)"
		fi
	done
	GD_QUEUE=()
}

# check_sh NAME  runs tools/qa/NAME.sh; pass when it exits 0.
# Flushes any queued Godot jobs first so shell helpers stay serial and ordered.
check_sh() {
	local name="$1" script="$ROOT/tools/qa/$1.sh"
	local ref
	for ref in $(grep -oE 'scripts/dev/[a-z0-9_]+\.gd' "$script" 2>/dev/null | sed -E 's#scripts/dev/##; s#\.gd$##'); do
		RAN_GD+="$ref "
	done
	wanted "$name" || return 0
	flush_gd_queue
	local log="$LOG_DIR/$name.log" code
	chmod +x "$script" 2>/dev/null || true
	run_capped "$log" "$script"
	code=$?
	if [[ "$code" -ne 0 ]]; then
		record "$name" 0 "exit $code"
	elif grep -qE "$FAIL_LINE_RE" "$log"; then
		record "$name" 0 "exit 0, but it printed $(grep -cE "$FAIL_LINE_RE" "$log") FAIL line(s) of its own"
	else
		record "$name" 1
	fi
}

# ---------------------------------------------------------------- 1. import
# Godot 4.7.2 --import can flaky double-free near the end of a cold reimport
# ("double free or corruption" / exit 134 on player-copy.csv). A crashed import that we
# "continue" past leaves .import remaps pointing at missing .godot/imported dests, and the
# next short --script run dies mid-reimport. So: retry, and require a font canary before
# anything that loads art.
_font_canary() {
	local imp="assets/ui/fonts/open_sans/OpenSans-SemiBold.ttf.import"
	local dest=""
	if [[ -f "$imp" ]]; then
		dest="$(awk -F= '/^path=/{gsub(/"/,"",$2); print $2; exit}' "$imp")"
	fi
	if [[ -n "$dest" ]]; then
		dest="${dest#res://}"
		[[ -f "$dest" ]]
		return $?
	fi
	compgen -G ".godot/imported/OpenSans-SemiBold*.fontdata" >/dev/null
}

IMPORT_OK=0
if [[ "${SMOKE_SKIP_IMPORT:-0}" == "1" ]] && _font_canary; then
	echo "Skipping --import (SMOKE_SKIP_IMPORT=1 and the import cache is present)."
	IMPORT_OK=1
else
	for attempt in 1 2 3; do
		if [[ "$attempt" -gt 1 ]]; then
			echo "Godot --import retry $attempt (wiping .godot for a clean pass)..."
			rm -rf .godot
		fi
		"$GODOT_BIN" --headless --path "$ROOT" --import >"$LOG_DIR/import.log" 2>&1
		IMP=$?
		# Exit 134 after fonts are on disk is the known late double-free: keep the cache.
		# Only wipe and retry when the font canary is missing (early abort).
		if _font_canary; then
			IMPORT_OK=1
			[[ "$IMP" -ne 0 ]] && echo "Note: --import exited $IMP after canary ok (known late crash; continuing)"
			break
		fi
		echo "Note: --import attempt $attempt exited $IMP (font canary missing; see $LOG_DIR/import.log)"
	done
fi
if [[ "$IMPORT_OK" -ne 1 ]]; then
	echo "Godot --import failed after retries. Nothing can run without imported fonts/textures." >&2
	tail -20 "$LOG_DIR/import.log" >&2 || true
	exit 2
fi

# ---------------------------------------------------------------- 2. load gate
if wanted "load_gate"; then
	echo "== Load gate: every shipped script parses =="
	run_capped "$LOG_DIR/load_gate_parse.log" "$GODOT_BIN" --headless --path "$ROOT" --script res://tools/qa/parse_gate.gd
	grep -E '^PARSE_GATE_' "$LOG_DIR/load_gate_parse.log" || true
	# A script that fails to compile can still load as an object, so the OK line alone
	# is not enough: any script error in this log fails the gate.
	if ! grep -q '^PARSE_GATE_OK' "$LOG_DIR/load_gate_parse.log" || grep -qE "$ERROR_RE" "$LOG_DIR/load_gate_parse.log"; then
		echo "LOAD GATE FAILED: a shipped script does not parse. The game will not start (F5 will not load)." >&2
		grep -E "$ERROR_RE" "$LOG_DIR/load_gate_parse.log" | awk '!seen[$0]++' | head -n 30 >&2
		echo "Fix this first. No self-test was run." >&2
		exit 1
	fi

	echo "== Load gate: the main scene boots =="
	run_capped "$LOG_DIR/load_gate_boot.log" "$GODOT_BIN" --headless --path "$ROOT" --quit-after "${SMOKE_BOOT_FRAMES:-240}"
	if grep -qE "$ERROR_RE" "$LOG_DIR/load_gate_boot.log"; then
		echo "LOAD GATE FAILED: the main scene printed script errors while starting." >&2
		grep -E -A2 "$ERROR_RE" "$LOG_DIR/load_gate_boot.log" | head -n 40 >&2
		echo "Fix this first. No self-test was run." >&2
		exit 1
	fi
	echo "LOAD_GATE_OK"
fi

# ---------------------------------------------------------------- 3. self-tests
echo "== Self-tests (all of them; failures do not stop the run; Godot jobs ×$SMOKE_JOBS) =="
TREE_BEFORE="$(git status --porcelain 2>/dev/null || true)"

check_gd tip_smoke_selftest.gd                      # tutorial rail invariants
check_gd dec24_visual_audit_batch1_selftest.gd DEC24_VISUAL_AUDIT_BATCH1_OK  # Dec 24 visual audit batch 1 (OOM-prone under parallel; OK-then-137 is fine)
check_gd dec24_visual_audit_batch3_selftest.gd DEC24_VISUAL_AUDIT_BATCH3_OK  # unlock boards / cutscene / codesigner / journal layout
check_gd release_mode_selftest.gd RELEASE_MODE_OK   # ReleaseConfig playtest vs release HUD chrome
check_gd keyword_tips_selftest.gd                   # keyword tips: defs round-trip, keep-out, parchment API
check_gd phantom_shroud_selftest.gd                 # Phantom Shroud full-black curse veil
check_gd lucky_nickel_random_selftest.gd            # Lucky Nickel random coin restore, both RNG sides
check_gd face_fit_selftest.gd                       # hotbar face fit after dense-row shrink
check_gd icon_audit_selftest.gd                     # icon-audit glyph keys + plate budget
check_gd ballchain_flee_spin_draw_selftest.gd       # Ball & Chain Flee, Spin land, Draw once
check_gd sling_discard_selftest.gd                  # Sling Discard + Marble; Bag of Holding parity
check_sh run_house_unlock_first_return           # house rooms unlock after first full dungeon return
check_sh run_callout_wheel_match                 # fight callout idle matches the wheel
check_sh run_title_visual_selftest               # living trophy room title visual layer
check_sh run_title_presenters_v2_selftest        # batch-2 title presenters
check_gd endless_clear_tally_selftest.gd            # Endless clear tally-and-fly
check_gd empty_busy_freeze_guard_selftest.gd        # SPI-5 empty-wheel draft/busy freeze guard
check_gd biome_start_eligibility_selftest.gd        # lever / Abyss-cabinet fresh-start eligibility
check_gd shortcut_grant_retired_selftest.gd         # shortcut grants / reads retired
check_gd shortcut_save_migration_selftest.gd        # shortcut save migration
check_gd portal_end_reveal_selftest.gd              # portal end-beat
check_gd portal_cutscene_copy_selftest.gd           # lever cutscene / reveal copy
check_gd portal_biome_tints_selftest.gd             # per-biome portal tint table
check_gd tithe_lantern_selftest.gd                  # Grandpa's Lantern
check_gd tithe_lantern_grant_selftest.gd            # TITHE_LANTERN_GRANT_SMOKE: lantern copy + Verdant-only opening grant
check_gd tithe_ceremony_selftest.gd                 # Abyss-open ceremony + pegboard loadout
check_gd tithe_lantern_mantel_selftest.gd           # TITHE_LANTERN_MANTEL_SMOKE: mantel lantern always present
check_gd tithe_throw_ending_selftest.gd             # Lantern throw ending vs normal Abyss victory
check_gd item_record_selftest.gd ITEM_RECORD_OK strict   # journal: your history with each item
check_gd lever_flow_chain_selftest.gd               # full lever-unlock chain
check_gd haul_score_selftest.gd HAUL_SCORE_OK strict   # postcard haul score and its hover
check_gd spi7_hud_layout_selftest.gd                # fight HUD layout, no overlap
check_gd story_caption_layout_selftest.gd STORY_CAPTION_LAYOUT_OK   # story caption bar below the picture
check_gd force_aspect_letterbox_selftest.gd         # force design aspect + letterbox
check_gd biome_hud_title_color_selftest.gd          # biome splash title tint
check_gd web_music_loop_selftest.gd WEB_MUSIC_LOOP_OK                         # web biome music uses Stream playback
check_gd cheat_codes_selftest.gd                    # cabin 5-digit cheat codes
check_gd cheat_codes_selftest.gd                    # cabin 3-digit cheat codes
check_gd brag_meter_selftest.gd BRAG_METER_OK strict   # Brag-o-Meter rows, real monster pool, Lantern
check_gd handout_codes_selftest.gd HANDOUT_CODES_OK  # lockbox codes Nathan hands out (a card early)
check_gd fx_oneshot_pool_selftest.gd                # FxOneShot recycle pool
check_gd web_slash_reaction_budget_selftest.gd WEB_SLASH_REACTION_BUDGET_OK   # refresh coalescing under slash/reactions
check_gd held_map_web_budget_selftest.gd HELD_MAP_WEB_BUDGET_OK               # Grandpa's Map web budget (4.7 can abort after OK)
check_gd held_map_v3_selftest.gd HELD_MAP_V3_OK                               # Map v3 wax badges (4.7 can abort after OK)
check_gd held_map_hover_selftest.gd HELD_MAP_HOVER_OK                         # Map slips off + walker hover capsule
check_gd held_map_launch_selftest.gd HELD_MAP_LAUNCH_OK                       # Map launch hits / no START HERE
check_gd export_exclude_preload_selftest.gd         # shipped scripts must not preload export-excluded paths
check_gd lever_portal_cabin_land_selftest.gd        # lever portal ends in the cabin trophy hall
check_gd combat_log_cap_selftest.gd COMBAT_LOG_CAP_OK strict                  # combat log keeps the last 200 lines
check_gd combat_log_capsules_selftest.gd COMBAT_LOG_CAPSULES_OK                # Batch 5 Option C capsules + expand + wheel lock
check_gd combat_outer_chrome_selftest.gd COMBAT_OUTER_CHROME_OK                 # Option A outer chrome: oak/brass corners + strip + log frame + wheel lock
check_gd slash_cutin_rank_strips_selftest.gd SLASH_CUTIN_RANK_STRIPS_OK         # Batch 5 Option B slash strips by Minion/Elite/Boss
check_gd log_words_selftest.gd LOG_WORDS_OK strict            # fight log lines read as plain sentences
check_gd monster_record_selftest.gd MONSTER_RECORD_OK strict   # journal: your record against each monster
check_gd kept_previews_selftest.gd                  # kept Dec 9 art previews
check_gd next_spin_selftest.gd NEXT_SPIN_OK strict              # what the next Spin does for certain, and when it would finish you
check_gd soup_rules_selftest.gd SOUP_RULES_OK strict            # soup pot: what items pay, what it buys
check_gd starter_hand_balance_selftest.gd STARTER_HAND_BALANCE_OK strict  # Slice 6: opening-hand Attack/Block balance Monte Carlo
check_gd postcard_picture_selftest.gd POSTCARD_PICTURE_OK        # postcard picture: file name, lines that fit
check_gd hand_text_selftest.gd HAND_TEXT_OK                    # "Copy my hand": the words a friend gets
check_gd debug_dump_selftest.gd DEBUG_DUMP_OK                   # F5 Copy debug log dump for Cursor
check_gd designed_with_selftest.gd DESIGNED_WITH_OK              # "Designed with": card field, journal line, cabinet list
check_gd soup_pot_selftest.gd SOUP_POT_OK                       # soup pot in the real game, campaign and Endless
check_gd defeat_recap_selftest.gd DEFEAT_RECAP_OK strict        # defeat screen: last five HP changes, right blame, "Was that fair?"
check_gd run_bests_selftest.gd RUN_BESTS_OK strict              # personal bests: counting, records broken, old saves
check_gd will_rules_selftest.gd WILL_RULES_OK strict            # Grandpa's Will: points, notches, reveal order, save
check_gd will_points_selftest.gd WILL_POINTS_OK                 # Grandpa's Will: points earned in the real game, Undo, home and fall
check_gd will_reveals_selftest.gd WILL_REVEALS_OK             # Grandpa's Will: cards open one by one, new ones reach the next deal and the soup
check_gd will_screen_selftest.gd WILL_SCREEN_OK               # Grandpa's Will on screen: the scroll, the cards it turns over, the pot waits for them
check_gd will_midrun_rollover_selftest.gd WILL_MIDRUN_ROLLOVER_OK  # Grandpa's Will mid-run seal stamp, leftover share, waiting pips, area burst
check_gd will_areas_selftest.gd WILL_AREAS_OK                 # Grandpa's Will: which areas open, the Abyss wants the Lantern, clearing it opens Endless
check_gd will_cabinets_selftest.gd WILL_CABINETS_OK           # Grandpa's Will: three shelves by rank, every item once, outline / revealed / brought home
mkdir -p "$SANDBOX/fresh" # this one writes old saves, so it wants a save folder nobody has used
CHECK_GD_SANDBOX="$SANDBOX/fresh" check_gd will_fresh_start_selftest.gd WILL_FRESH_START_OK     # An older save starts over: areas and collection reset, journal kept, old files set aside
unset CHECK_GD_SANDBOX
check_gd will_long_game_selftest.gd WILL_LONG_GAME_OK     # A whole game of Grandpa's Will, fights skipped: everything comes out, nothing sticks
check_gd will_shelf_labels_selftest.gd WILL_SHELF_LABELS_OK  # Trophy shelf Will: animate⇔pts>0, first-time float, used-new remainder
check_gd will_shelf_burst_sfx_selftest.gd WILL_SHELF_BURST_SFX_OK  # Shelf→Will burst + rising tick SFX + 0-pt skip
check_gd run_end_cause_selftest.gd RUN_END_CAUSE_OK strict      # what ended a run, as the playtest board is told it
check_gd cheer_rules_selftest.gd CHEER_RULES_OK strict          # cheers: every trigger, ranks, the off switch, the words
check_gd death_ask_selftest.gd DEATH_ASK_OK strict              # "This will kill you. Do it anyway?" rules
check_gd undo_why_selftest.gd UNDO_WHY_OK strict                # the word under a grey Undo
check_gd lever_progress_selftest.gd LEVER_PROGRESS_OK strict      # next lever: finds still needed, what climbing home adds
check_gd playtest_board_selftest.gd PLAYTEST_BOARD_OK strict      # public board of playtesters: one player's line
check_gd ability_families_selftest.gd ABILITY_FAMILIES_OK strict   # every monster has an ability family; no shared family icon
check_gd combat_pace_chain_timing_selftest.gd COMBAT_PACE_CHAIN_TIMING_OK  # On-Spin first/repeat pacing (4.7 can abort after OK)
check_gd clarity_pillar1_selftest.gd CLARITY_PILLAR1_OK              # causal travel/hold + announce wiring
check_gd onspin_bonus_order_selftest.gd ONSPIN_BONUS_ORDER_OK        # On Spin finishes before bonus Spin
check_gd hex_held_defeat_selftest.gd HEX_HELD_DEFEAT_OK              # Hex held defeat order
check_gd domino_beat_selftest.gd DOMINO_BEAT_OK                      # domino-beat anticipation + pitch + cleanup
check_gd domino_beat_reduce_motion_selftest.gd DOMINO_BEAT_REDUCE_MOTION_OK  # Reduce Motion skips AbilityLink arcs on whole chain

# Everything else on disk. A self-test added later runs here with no edit to this file.
for f in scripts/dev/*selftest*.gd; do
	name="$(basename "$f" .gd)"
	[[ "$RAN_GD" == *" $name "* ]] && continue
	check_gd "$name"
done
flush_gd_queue

# ---------------------------------------------------------------- 4. other checks
if wanted "banned_words"; then
	PY_BIN=""
	for c in python3 py python; do
		if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys" >/dev/null 2>&1; then PY_BIN="$c"; break; fi
	done
	if [[ -n "$PY_BIN" ]]; then
		"$PY_BIN" tools/qa/check_banned_words.py >"$LOG_DIR/banned_words.log" 2>&1
		BW=$?
		grep -E '^BANNED_WORDS_' "$LOG_DIR/banned_words.log" || true
		if [[ "$BW" -eq 0 ]]; then record banned_words 1; else record banned_words 0 "new retired words in player text"; fi
	else
		echo "Note: no Python found; banned-word check skipped."
	fi
fi

# The web loading page is a template Godot fills in at export. A lost placeholder means a
# page that never starts the game, so check it here, without needing an export.
if wanted "web_shell"; then
	PY_BIN=""
	for c in python3 py python; do
		if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys" >/dev/null 2>&1; then PY_BIN="$c"; break; fi
	done
	if [[ -n "$PY_BIN" ]]; then
		"$PY_BIN" tools/qa/check_web_shell.py >"$LOG_DIR/web_shell.log" 2>&1
		WS=$?
		grep -E '^WEB_SHELL_' "$LOG_DIR/web_shell.log" || true
		if [[ "$WS" -eq 0 ]]; then record web_shell 1; else record web_shell 0 "web loading page is broken"; fi
	else
		echo "Note: no Python found; web loading page check skipped."
	fi
fi

# Cards: the catalog stays the one record of card text, and every card in play has at
# least a picture (the stand-in counts only for cards on the known list) and card text.
if wanted "card_data"; then
	PY_BIN=""
	for c in python3 py python; do
		if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys" >/dev/null 2>&1; then PY_BIN="$c"; break; fi
	done
	if [[ -n "$PY_BIN" ]]; then
		PYTHONIOENCODING=utf-8 "$PY_BIN" tools/qa/check_one_record.py >"$LOG_DIR/card_data.log" 2>&1
		CD1=$?
		PYTHONIOENCODING=utf-8 "$PY_BIN" tools/qa/card_pieces.py --check >>"$LOG_DIR/card_data.log" 2>&1
		CD2=$?
		grep -E '^(ONE_RECORD|CARD_PIECES)_' "$LOG_DIR/card_data.log" || true
		## The bot's copy of the recipe rules, when Node is here to run it.
		if command -v node >/dev/null 2>&1; then
			node tools/playbot/recipe_test.js >>"$LOG_DIR/card_data.log" 2>&1 || CD2=1
			grep -E '^RECIPE_BOT_' "$LOG_DIR/card_data.log" || true
		fi
		if [[ "$CD1" -eq 0 && "$CD2" -eq 0 ]]; then record card_data 1; else record card_data 0 "card text is duplicated in code, or a card in play has no picture or text"; fi
	else
		echo "Note: no Python found; card data checks skipped."
	fi
fi

# The devlog tool turns the "What's new" notes into post drafts. Check it still makes a
# full draft from the notes as they are today. It writes to a temp folder only.
if wanted "devlog"; then
	PY_BIN=""
	for c in python3 py python; do
		if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys" >/dev/null 2>&1; then PY_BIN="$c"; break; fi
	done
	if [[ -n "$PY_BIN" ]]; then
		PYTHONIOENCODING=utf-8 "$PY_BIN" tools/devlog/test_make_devlog.py >"$LOG_DIR/devlog.log" 2>&1
		DL=$?
		grep -E '^DEVLOG_TEST_' "$LOG_DIR/devlog.log" || true
		if [[ "$DL" -eq 0 ]]; then record devlog 1; else record devlog 0 "the devlog tool cannot make a draft from the What's new notes"; fi
	else
		echo "Note: no Python found; devlog tool check skipped."
	fi
fi

# ---------------------------------------------------------------- 5. summary
PASS=0; FAILED=0; KNOWN=0; FIXED=0
for s in "${STATES[@]}"; do
	case "$s" in
		pass) PASS=$((PASS + 1)) ;;
		FAIL) FAILED=$((FAILED + 1)) ;;
		known) KNOWN=$((KNOWN + 1)) ;;
		fixed) FIXED=$((FIXED + 1)) ;;
	esac
done
SMOKE_T1="$(date +%s)"
SMOKE_SECS=$((SMOKE_T1 - SMOKE_T0))
echo
echo "================ TIP SMOKE SUMMARY ================"
echo "ran ${#NAMES[@]}: $PASS passed, $FAILED FAILED, $KNOWN known-failing, $FIXED fixed-but-still-listed"
echo "wall clock: ${SMOKE_SECS}s (Godot workers: $SMOKE_JOBS)"
for i in "${!NAMES[@]}"; do
	[[ "${STATES[$i]}" == "FAIL" ]] && echo "  FAIL   ${NAMES[$i]}${NOTES[$i]:+  (${NOTES[$i]})}"
done
for i in "${!NAMES[@]}"; do
	[[ "${STATES[$i]}" == "fixed" ]] && echo "  fixed  ${NAMES[$i]}  (now passes: delete its line from tools/qa/smoke_known_failing.txt)"
done
for i in "${!NAMES[@]}"; do
	[[ "${STATES[$i]}" == "known" ]] && echo "  known  ${NAMES[$i]}${NOTES[$i]:+  (${NOTES[$i]})}"
done
echo "logs: $LOG_DIR"
TREE_AFTER="$(git status --porcelain 2>/dev/null || true)"
if [[ "${TREE_BEFORE:-}" != "$TREE_AFTER" ]]; then
	CHANGED="$(diff <(echo "${TREE_BEFORE:-}") <(echo "$TREE_AFTER") | grep '^>' | sed 's/^> //' || true)"
	IMPORTS="$(echo "$CHANGED" | grep -c '\.import$' || true)"
	OTHERS="$(echo "$CHANGED" | grep -v '\.import$' | grep -v '^$' || true)"
	echo "Note: this run changed files in the repo. Review or discard before committing:"
	[[ "$IMPORTS" -gt 0 ]] && echo "  $IMPORTS .import files (import churn; tools/dev/clean-import-churn.ps1 undoes it)"
	[[ -n "$OTHERS" ]] && echo "$OTHERS" | sed 's/^/  /'
fi
if [[ "$FAILED" -ne 0 ]]; then
	echo "TIP_SMOKE FAILED ($FAILED) in ${SMOKE_SECS}s" >&2
	exit 1
fi
echo "TIP_SMOKE OK (${SMOKE_SECS}s)"
exit 0
