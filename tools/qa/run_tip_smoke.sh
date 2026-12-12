#!/usr/bin/env bash
# Tip smoke — headless tutorial rail invariants (no F5 / no Autopilot play-agent).
# Usage (repo root):
#   ./tools/qa/run_tip_smoke.sh
#   GODOT=/path/to/Godot_v4.7.2-stable_* ./tools/qa/run_tip_smoke.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

GODOT_BIN="${GODOT:-}"
if [[ -z "$GODOT_BIN" ]]; then
  for c in \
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

echo "Using Godot: $GODOT_BIN"
"$GODOT_BIN" --version || true

# Godot 4.7.2 --import can flaky double-free near the end of a cold reimport
# ("double free or corruption" / exit 134 on player-copy.csv). Tip CI sometimes
# gets a clean import; a crashed import that we "continue" past leaves
# .import remaps pointing at missing .godot/imported dests. The next short
# --script run then starts a reimport and dies mid-way, so KEYWORD_TIPS_SMOKE
# fails opening OpenSans / keyword PNGs. Match tools/dev/godot-check.ps1:
# retry import, require exit 0 + a font canary before any selftest that loads art.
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
for attempt in 1 2 3; do
	if [[ "$attempt" -gt 1 ]]; then
		echo "Godot --import retry $attempt (wiping .godot for a clean pass)..."
		rm -rf .godot
	fi
	set +e
	"$GODOT_BIN" --headless --path "$ROOT" --import >/tmp/tip-smoke-import.out 2>&1
	IMP=$?
	set -e
	# Exit 134 after fonts are on disk is the known late double-free — keep the
	# cache. Only wipe/retry when the font canary is missing (early abort).
	if _font_canary; then
		IMPORT_OK=1
		if [[ "$IMP" -ne 0 ]]; then
			echo "Note: --import exited $IMP after canary ok (known late crash; continuing)"
		fi
		break
	fi
	echo "Note: --import attempt $attempt exited $IMP (font canary missing; see /tmp/tip-smoke-import.out)"
done
if [[ "$IMPORT_OK" -ne 1 ]]; then
	echo "Godot --import failed after retries — keyword tips need imported fonts/textures." >&2
	tail -20 /tmp/tip-smoke-import.out >&2 || true
	exit 2
fi

set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tip_smoke_selftest.gd
CODE=$?
set -e
if [[ "$CODE" -ne 0 ]]; then
	echo "TIP_SMOKE failed (exit $CODE)" >&2
	exit "$CODE"
fi

# Direction A keyword tips (defs round-trip + keep-out + parchment API).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/keyword_tips_selftest.gd
KW=$?
set -e
if [[ "$KW" -ne 0 ]]; then
	echo "KEYWORD_TIPS_SMOKE failed (exit $KW)" >&2
	exit "$KW"
fi

# Phantom Shroud presentation (full-black curse veil) — headless card check.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/phantom_shroud_selftest.gd
SHROUD=$?
set -e
if [[ "$SHROUD" -ne 0 ]]; then
  echo "PHANTOM_SHROUD_SMOKE failed (exit $SHROUD)" >&2
  exit "$SHROUD"
fi

# Lucky Nickel random coin restore (not choose picker) — die chance icons + both RNG sides.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/lucky_nickel_random_selftest.gd
NICKEL=$?
set -e
if [[ "$NICKEL" -ne 0 ]]; then
  echo "LUCKY_NICKEL_RANDOM_SMOKE failed (exit $NICKEL)" >&2
  exit "$NICKEL"
fi

# Hotbar face fit after dense-row shrink (Signpost / Nickel / Sneaks / take-hit C).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/face_fit_selftest.gd
FACEFIT=$?
set -e
if [[ "$FACEFIT" -ne 0 ]]; then
  echo "FACE_FIT_SMOKE failed (exit $FACEFIT)" >&2
  exit "$FACEFIT"
fi

# Icon-audit wire: new glyph keys + plate budget for every AUDIT failer.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/icon_audit_selftest.gd
ICONAUDIT=$?
set -e
if [[ "$ICONAUDIT" -ne 0 ]]; then
  echo "ICON_AUDIT_SMOKE failed (exit $ICONAUDIT)" >&2
  exit "$ICONAUDIT"
fi

# Ball & Chain Flee → Spin land → Draw once; cancel/invalid = no consume.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/ballchain_flee_spin_draw_selftest.gd
BALLCHAIN=$?
set -e
if [[ "$BALLCHAIN" -ne 0 ]]; then
  echo "BALLCHAIN_FLEE_SPIN_DRAW_SMOKE failed (exit $BALLCHAIN)" >&2
  exit "$BALLCHAIN"
fi

# Sling Discard + Marble; Bag of Holding parity; Adventure seat cap.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/sling_discard_selftest.gd
SLING_DISCARD=$?
set -e
if [[ "$SLING_DISCARD" -ne 0 ]]; then
  echo "SLING_DISCARD_SMOKE failed (exit $SLING_DISCARD)" >&2
  exit "$SLING_DISCARD"
fi

# House rooms unlock after first successful full dungeon return (cabin doors only).
chmod +x "$ROOT/tools/qa/run_house_unlock_first_return.sh"
set +e
GODOT="$GODOT_BIN" "$ROOT/tools/qa/run_house_unlock_first_return.sh"
HOUSE=$?
set -e
if [[ "$HOUSE" -ne 0 ]]; then
  echo "HOUSE_UNLOCK_FIRST_RETURN_SMOKE failed (exit $HOUSE)" >&2
  exit "$HOUSE"
fi

# Fight callout idle matches wheel seat (shared strip, strip framing, 200ms timing).
chmod +x "$ROOT/tools/qa/run_callout_wheel_match.sh"
set +e
GODOT="$GODOT_BIN" "$ROOT/tools/qa/run_callout_wheel_match.sh"
CALLOUT=$?
set -e
if [[ "$CALLOUT" -ne 0 ]]; then
  echo "CALLOUT_WHEEL_MATCH_SMOKE failed (exit $CALLOUT)" >&2
  exit "$CALLOUT"
fi

# Living trophy room title visual layer (assets, options, progress, goal/ticker, settings, text sweep).
chmod +x "$ROOT/tools/qa/run_title_visual_selftest.sh"
set +e
GODOT="$GODOT_BIN" "$ROOT/tools/qa/run_title_visual_selftest.sh"
TITLEVIS=$?
set -e
if [[ "$TITLEVIS" -ne 0 ]]; then
  echo "TITLE_VISUAL_SMOKE failed (exit $TITLEVIS)" >&2
  exit "$TITLEVIS"
fi

# Batch-2 title presenters (6-frame bows, dirt-free gargoyle, biome lookup).
chmod +x "$ROOT/tools/qa/run_title_presenters_v2_selftest.sh"
set +e
GODOT="$GODOT_BIN" "$ROOT/tools/qa/run_title_presenters_v2_selftest.sh"
PRESV2=$?
set -e
if [[ "$PRESV2" -ne 0 ]]; then
  echo "TITLE_PRESENTERS_V2_SMOKE failed (exit $PRESV2)" >&2
  exit "$PRESV2"
fi

# Endless clear tally-and-fly (centered Continue/title, counter +1 once).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/endless_clear_tally_selftest.gd
ENDLESS_CLEAR=$?
set -e
if [[ "$ENDLESS_CLEAR" -ne 0 ]]; then
  echo "ENDLESS_CLEAR_TALLY_SMOKE failed (exit $ENDLESS_CLEAR)" >&2
  exit "$ENDLESS_CLEAR"
fi

# SPI-5 empty-wheel draft/busy freeze guard (source locks; no main boot).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/empty_busy_freeze_guard_selftest.gd
FREEZE_GUARD=$?
set -e
if [[ "$FREEZE_GUARD" -ne 0 ]]; then
  echo "EMPTY_BUSY_FREEZE_GUARD_SMOKE failed (exit $FREEZE_GUARD)" >&2
  exit "$FREEZE_GUARD"
fi

# Slice 2: lever / Abyss-cabinet fresh-start eligibility.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/biome_start_eligibility_selftest.gd
ELIG=$?
set -e
if [[ "$ELIG" -ne 0 ]]; then
  echo "BIOME_START_ELIGIBILITY_SMOKE failed (exit $ELIG)" >&2
  exit "$ELIG"
fi

# Slice 3: shortcut grants / reads retired (save fields tolerant).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/shortcut_grant_retired_selftest.gd
SHORTCUT=$?
set -e
if [[ "$SHORTCUT" -ne 0 ]]; then
  echo "SHORTCUT_GRANT_RETIRED_SMOKE failed (exit $SHORTCUT)" >&2
  exit "$SHORTCUT"
fi

# Slice 4: shortcut save migration (union into map_pieces; drop fields).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/shortcut_save_migration_selftest.gd
MIG=$?
set -e
if [[ "$MIG" -ne 0 ]]; then
  echo "SHORTCUT_SAVE_MIGRATION_SMOKE failed (exit $MIG)" >&2
  exit "$MIG"
fi

# Slice 5: portal end-beat (reveal cabinet ctx + always land start picker).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/portal_end_reveal_selftest.gd
PORTAL_END=$?
set -e
if [[ "$PORTAL_END" -ne 0 ]]; then
  echo "PORTAL_END_REVEAL_SMOKE failed (exit $PORTAL_END)" >&2
  exit "$PORTAL_END"
fi

# Slice 6: lever cutscene / reveal copy for Crystal, Ashen, Cinder.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/portal_cutscene_copy_selftest.gd
PORTAL_COPY=$?
set -e
if [[ "$PORTAL_COPY" -ne 0 ]]; then
  echo "PORTAL_CUTSCENE_COPY_SMOKE failed (exit $PORTAL_COPY)" >&2
  exit "$PORTAL_COPY"
fi

# Slice 7: per-biome portal tint table + Crystal fallback + beat window.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/portal_biome_tints_selftest.gd
PORTAL_TINTS=$?
set -e
if [[ "$PORTAL_TINTS" -ne 0 ]]; then
  echo "PORTAL_BIOME_TINTS_SMOKE failed (exit $PORTAL_TINTS)" >&2
  exit "$PORTAL_TINTS"
fi

# Slice 8: Grandpa's Lantern / tithe_lantern (grant-only + Scythe-style multi-defeat).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tithe_lantern_selftest.gd
TITHE=$?
set -e
if [[ "$TITHE" -ne 0 ]]; then
  echo "TITHE_LANTERN_SMOKE failed (exit $TITHE)" >&2
  exit "$TITHE"
fi

# SPI-14 PR1: lantern copy + Verdant-only opening grant.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tithe_lantern_grant_selftest.gd
TITHE_GRANT=$?
set -e
if [[ "$TITHE_GRANT" -ne 0 ]]; then
  echo "TITHE_LANTERN_GRANT_SMOKE failed (exit $TITHE_GRANT)" >&2
  exit "$TITHE_GRANT"
fi

# Slice 9: Abyss-open Tithe ceremony + pegboard loadout ownership.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tithe_ceremony_selftest.gd
TITHE_CER=$?
set -e
if [[ "$TITHE_CER" -ne 0 ]]; then
  echo "TITHE_CEREMONY_SMOKE failed (exit $TITHE_CER)" >&2
  exit "$TITHE_CER"
fi

# SPI-14 PR2: mantel lantern always present + unlock Nib beat + Verdant grant intact.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tithe_lantern_mantel_selftest.gd
TITHE_MANTEL=$?
set -e
if [[ "$TITHE_MANTEL" -ne 0 ]]; then
  echo "TITHE_LANTERN_MANTEL_SMOKE failed (exit $TITHE_MANTEL)" >&2
  exit "$TITHE_MANTEL"
fi

# Slice 10: Tithe throw ending vs normal Abyss victory + hint.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/tithe_throw_ending_selftest.gd
TITHE_THROW=$?
set -e
if [[ "$TITHE_THROW" -ne 0 ]]; then
  echo "TITHE_THROW_ENDING_SMOKE failed (exit $TITHE_THROW)" >&2
  exit "$TITHE_THROW"
fi

# Slice 11: full lever-unlock chain + shortcut migration + Abyss copy locks.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/lever_flow_chain_selftest.gd
LEVER_CHAIN=$?
set -e
if [[ "$LEVER_CHAIN" -ne 0 ]]; then
  echo "LEVER_FLOW_CHAIN_SMOKE failed (exit $LEVER_CHAIN)" >&2
  exit "$LEVER_CHAIN"
fi

# SPI-7: fight HUD — goal chip top-right, F2 hint bottom-left, no overlap.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/spi7_hud_layout_selftest.gd
SPI7_HUD=$?
set -e
if [[ "$SPI7_HUD" -ne 0 ]]; then
  echo "SPI7_HUD_LAYOUT_SMOKE failed (exit $SPI7_HUD)" >&2
  exit "$SPI7_HUD"
fi

# Force design aspect (keep) + letterbox; splash covers design; no expand.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/force_aspect_letterbox_selftest.gd
FORCE_ASPECT=$?
set -e
if [[ "$FORCE_ASPECT" -ne 0 ]]; then
  echo "FORCE_ASPECT_LETTERBOX_SMOKE failed (exit $FORCE_ASPECT)" >&2
  exit "$FORCE_ASPECT"
fi

# Biome splash chrome title tint = map stamp wax color per biome.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/biome_hud_title_color_selftest.gd
BIOME_TITLE=$?
set -e
if [[ "$BIOME_TITLE" -ne 0 ]]; then
  echo "BIOME_HUD_TITLE_COLOR_SMOKE failed (exit $BIOME_TITLE)" >&2
  exit "$BIOME_TITLE"
fi

# SPI-13: web biome music uses Stream playback (Sample ignores loop_offset).
# Expect token WEB_MUSIC_LOOP_OK from scripts/dev/web_music_loop_selftest.gd
WEB_MUSIC_OUT="$(mktemp)"
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/web_music_loop_selftest.gd >"$WEB_MUSIC_OUT" 2>&1
WEB_MUSIC_LOOP=$?
set -e
cat "$WEB_MUSIC_OUT"
if grep -q "WEB_MUSIC_LOOP_OK" "$WEB_MUSIC_OUT"; then
  rm -f "$WEB_MUSIC_OUT"
  if [[ "$WEB_MUSIC_LOOP" -ne 0 ]]; then
    echo "Note: web_music_loop_selftest exited $WEB_MUSIC_LOOP after OK (continuing)"
  fi
else
  echo "WEB_MUSIC_LOOP_SMOKE failed (exit $WEB_MUSIC_LOOP)" >&2
  rm -f "$WEB_MUSIC_OUT"
  exit 1
fi

# SPI-8: cabin 3-digit cheat codes → save flags + backup.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/cheat_codes_selftest.gd
SPI8_CHEAT=$?
set -e
if [[ "$SPI8_CHEAT" -ne 0 ]]; then
  echo "CHEAT_CODES_SMOKE failed (exit $SPI8_CHEAT)" >&2
  exit "$SPI8_CHEAT"
fi

# SPI-4 PR2: FxOneShot recycle pool (reuse after release, no host leaks).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/fx_oneshot_pool_selftest.gd
SPI4_FX_POOL=$?
set -e
if [[ "$SPI4_FX_POOL" -ne 0 ]]; then
  echo "FX_ONESHOT_POOL_SMOKE failed (exit $SPI4_FX_POOL)" >&2
  exit "$SPI4_FX_POOL"
fi

# SPI-4 PR3+PR4: coalesce refresh under slash/reactions; web opaque rects; snap pool.
# Expect token WEB_SLASH_REACTION_BUDGET_OK from scripts/dev/web_slash_reaction_budget_selftest.gd
SLASH_REACT_OUT="$(mktemp)"
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/web_slash_reaction_budget_selftest.gd >"$SLASH_REACT_OUT" 2>&1
SLASH_REACT=$?
set -e
cat "$SLASH_REACT_OUT"
if grep -q "WEB_SLASH_REACTION_BUDGET_OK" "$SLASH_REACT_OUT"; then
  rm -f "$SLASH_REACT_OUT"
  if [[ "$SLASH_REACT" -ne 0 ]]; then
    echo "Note: web_slash_reaction_budget_selftest exited $SLASH_REACT after OK (continuing)"
  fi
else
  echo "WEB_SLASH_REACTION_BUDGET_SMOKE failed (exit $SLASH_REACT)" >&2
  rm -f "$SLASH_REACT_OUT"
  exit 1
fi

# Grandpa's Map web budget: lane-capped living walkers, facing cache, pause when hidden.
# Godot 4.7 headless can abort (exit 134) after HELD_MAP_WEB_BUDGET_OK while
# freeing looping patrol tweens — treat the OK token as success (music_devchrome pattern).
HELD_MAP_OUT="$(mktemp)"
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/held_map_web_budget_selftest.gd >"$HELD_MAP_OUT" 2>&1
HELD_MAP_BUDGET=$?
set -e
cat "$HELD_MAP_OUT"
if grep -q "HELD_MAP_WEB_BUDGET_OK" "$HELD_MAP_OUT"; then
  if [[ "$HELD_MAP_BUDGET" -ne 0 ]]; then
    echo "Note: held_map_web_budget_selftest exited $HELD_MAP_BUDGET after OK (known late crash; continuing)"
  fi
  rm -f "$HELD_MAP_OUT"
else
  echo "HELD_MAP_WEB_BUDGET_SMOKE failed (exit $HELD_MAP_BUDGET)" >&2
  rm -f "$HELD_MAP_OUT"
  exit 1
fi

# Guard: shipped scripts must not const-preload export-excluded paths (blank web build).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/export_exclude_preload_selftest.gd
EXPORT_PRELOAD=$?
set -e
if [[ "$EXPORT_PRELOAD" -ne 0 ]]; then
  echo "EXPORT_EXCLUDE_PRELOAD_SMOKE failed (exit $EXPORT_PRELOAD)" >&2
  exit "$EXPORT_PRELOAD"
fi

# P0: lever portal ends in cabin trophy hall (not start picker / empty wheel run).
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/lever_portal_cabin_land_selftest.gd
LEVER_CABIN=$?
set -e
if [[ "$LEVER_CABIN" -ne 0 ]]; then
  echo "LEVER_PORTAL_CABIN_LAND_SMOKE failed (exit $LEVER_CABIN)" >&2
  exit "$LEVER_CABIN"
fi

# Combat log keeps the last 200 lines (oldest drop, open capsule kept, nodes flat).
# Expect token COMBAT_LOG_CAP_OK from scripts/dev/combat_log_cap_selftest.gd
LOG_CAP_OUT="$(mktemp)"
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/combat_log_cap_selftest.gd >"$LOG_CAP_OUT" 2>&1
LOG_CAP=$?
set -e
cat "$LOG_CAP_OUT"
if grep -q "COMBAT_LOG_CAP_OK" "$LOG_CAP_OUT" && [[ "$LOG_CAP" -eq 0 ]]; then
  rm -f "$LOG_CAP_OUT"
else
  echo "COMBAT_LOG_CAP_SMOKE failed (exit $LOG_CAP)" >&2
  rm -f "$LOG_CAP_OUT"
  exit 1
fi

# Kept Dec 9 art previews: plates hide with overlays; wheel rect unchanged.
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/kept_previews_selftest.gd
KEPT_PREVIEWS=$?
set -e
if [[ "$KEPT_PREVIEWS" -ne 0 ]]; then
  echo "KEPT_PREVIEWS_SMOKE failed (exit $KEPT_PREVIEWS)" >&2
  exit "$KEPT_PREVIEWS"
fi

# Carry-3 pack screen: real ItemCards, new-star, plate bounds, bag fill.
PACK_OUT="$(mktemp)"
set +e
"$GODOT_BIN" --headless --path "$ROOT" --script res://scripts/dev/carry3_pack_screen_selftest.gd >"$PACK_OUT" 2>&1
PACK=$?
set -e
cat "$PACK_OUT"
if grep -q "CARRY3_PACK_SCREEN_OK" "$PACK_OUT" && [[ "$PACK" -eq 0 ]]; then
  rm -f "$PACK_OUT"
else
  echo "CARRY3_PACK_SCREEN_SMOKE failed (exit $PACK)" >&2
  rm -f "$PACK_OUT"
  exit 1
fi

echo "TIP_SMOKE local run OK"
exit 0
