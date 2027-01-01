extends ColorRect
## Cabin is the main menu. Collection only — no spend. Gear is cosmetic.

signal closed
signal inspect_wanted(card_id: String)
signal item_hovered(card_id: String, slot: Control)
signal item_unhovered
signal held_map_wanted
signal tutorial_wanted
signal tutorial_short_wanted
## Dev-menu only: Slice 4 pop-in tutorial comparison.
signal tutorial_popin_wanted
## Road-frame O1 Skip (or mid-tutorial Skip): declined → pool-1 reveal → arrive.
signal road_skip_wanted
signal quit_wanted
signal comment_wanted(card_id: String)
## Workshop Matchup table — opens Matchup Mode without leaving the cabin.
signal matchup_wanted
## Workshop Feedback Box — opens the F2 feedback sheet with no card attached.
signal feedback_wanted
## Fired when a walk-in homecoming finishes and the player has cabin control again.
## kind matches open_cabin kind ("win" | "loss" | "tutorial" | …).
signal arrive_settled(kind: String)

const SAVE_PATH := "user://home_cabin.json"
## When false, `_save` is a no-op (selftests / dry runs). Default true for play.
## Direct script invoke must set this false before any ack — do not rely on runner alone.
var _persist_writes: bool = true
## Optional override for isolated QA. Empty → SAVE_PATH. Never set this to the live profile path from tests.
var _save_path_override: String = ""
const COPY := preload("res://scripts/player_copy.gd")
const SCREEN_FADE := preload("res://scripts/fx/screen_fade.gd")
const PLAYTEST_FLAG := preload("res://scripts/playtest_flag.gd")
const PlaytestUx := preload("res://scripts/playtest_ux.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const DESIGNED_WITH := preload("res://scripts/designed_with.gd")
const PX := 4.0
const ARRIVE_WALK_SPEED := 32.0
const ARRIVE_INT_SPEED := 51.2
const ROOM_W := 1680.0
const ROOM_H := 1040.0
const VIEW_FRAME := preload("res://scripts/ui/view_frame.gd")
## Left of fireplace: study → workshop → loft. Right: trophy hall.
const ROOM_ORDER: Array[String] = ["loft", "workshop", "study", "main", "hall"]
## Cabin slice 1: rooms sit on a grid, not one strip. The Loft is ABOVE the Workshop (the
## ladder goes up); Workshop, Study, Front Room and Will Hall stay side by side below it.
## ROOM_ORDER is still the list of rooms; it no longer says where a room is.
const ROOM_GRID: Dictionary = {
	"loft": Vector2(0, 0),
	"workshop": Vector2(0, 1),
	"study": Vector2(1, 1),
	"main": Vector2(2, 1),
	"hall": Vector2(3, 1),
}
const ROOM_GRID_SIZE := Vector2(4, 2)
## The ground floor, left to right: what the left / right keys walk along.
const ROOM_ROW: Array[String] = ["workshop", "study", "main", "hall"]
## The room a diagonal move turns its corner in (the foot of the ladder).
const ROOM_CORNER := "workshop"
## Where each door, the ladder and the hatch lead.
const DOOR_DEST: Dictionary = {
	"main": {"SideDoor": "hall", "LeftDoor": "study"},
	"study": {"SideDoor": "workshop", "BackDoor": "main"},
	"workshop": {"BackDoor": "study", "Ladder": "loft"},
	"loft": {"Hatch": "workshop"},
	"hall": {"BackDoor": "main"},
}
## Sideways pan: soft ease in and out, no overshoot. Each extra room adds a little.
const PAN_SIDE_S := 0.6
const PAN_SIDE_EXTRA_S := 0.1
const PAN_SIDE_MAX_S := 0.8
## Ladder / hatch pan (one room up or down).
const PAN_CLIMB_S := 0.62
## Reduce motion: a very short move, no flourish.
const PAN_RM_S := 0.1
## The door swings open this long before the view starts to move.
const DOOR_BEAT_S := 0.16
## Two rung grips on the ladder before the view climbs.
const LADDER_BEAT_S := 0.28
const CAMPAIGN_SHELL := preload("res://scripts/campaign_shell.gd")
const RUN_RECORD := preload("res://scripts/run_record.gd")
const RUN_DARES := preload("res://scripts/run_dares.gd")
const RUN_BESTS := preload("res://scripts/run_bests.gd")
const LEVER_PROGRESS := preload("res://scripts/lever_progress.gd")
const DAILY := preload("res://scripts/daily_mountain.gd")
const CHEAT_CODES := preload("res://scripts/cabin/cheat_codes.gd")
const BRAG := preload("res://scripts/cabin/brag_meter.gd")
const GAZETTE := preload("res://scripts/ui/gazette_card.gd")
const HANDOUT_CODES := preload("res://scripts/cabin/handout_codes.gd")
const HOMECOMING_SCR := preload("res://scripts/cabin/homecoming.gd")
const NIB_HOST := preload("res://scripts/cabin/nib_host.gd")
const ITEM_RECORD := preload("res://scripts/item_record.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const MONSTER_RECORD := preload("res://scripts/monster_record.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const STATION_BEDS := ["cabin", "station_inn", "station_rag", "station_harp"]
## SCREEN §9 — hall idle x (native) after relocation.
const NIB_HALL_IDLE_X := 382.0
const RUG_SECRET_ID := "poison_flask"
const RUG_COPY := {
	"nib.rug.1": "Grandpa stuffed a Poison Flask under the rug. He said the mice had it coming.",
	"nib.rug.2": "There's only one thing that can be done with this.",
	"nib.rug.3": "And that one thing is to drop it right back where it belongs — the dungeon mill already knows about these.",
	"nib.rug.again": "Already checked. Nothing else under there.",
	"cabin.rug.unlock": "You found Grandpa's stash under the rug.",
}

var seen: Dictionary = {}
var swiped: Dictionary = {}
var new_unseen: Dictionary = {}
## Card ids the player has actually used in combat. Clears the hotbar new-star.
var used: Dictionary = {}
## Your history with each item: times used, times brought home (scripts/item_record.gd).
var item_record: Dictionary = {}
var intro_seen: bool = false
var intro_pack: int = 1
var nib_first_done: bool = false
var tutorial_done: bool = false
var tutorial_declined: bool = false
## True when the last tutorial this player finished was the short one. Nib then teaches
## Moves, Bosses and the automatic re-Spin in their first real dungeon.
var tutorial_short: bool = false
## Start at the fireplace.
## Trophy hall is open from the first cabin visit (Nathan lock 2026-11-14).
## Key-ring after run 1 unlocks the other rooms only (study / workshop / loft).
var rooms_unlocked: Array = ["main", "hall"]
var key_ring_seen: bool = false
## Keyword tip first-sighting teach — ids dismissed at least once on this save.
var seen_keywords: Array = []
## Package E: Nib lives in the trophy hall after the first successful return.
var nib_in_hall: bool = false
var invert_scroll: bool = false
## Package E wires the settings toggle. Package C/D read this defensively.
var reduce_motion: bool = false
## Web: freeze fireplace / lantern / hotspot pulses while Grandpa's Map is open.
var _map_backdrop_frozen: bool = false
var _frozen_sprites: Array = []
var _frozen_pulses: Array = []
## Flow overhaul (2026-11-14): first-return / first-light / dead-portal oneshots.
var first_return_homecoming_done: bool = false
var first_light_seen: bool = false
var first_board_hover_done: bool = false
## Card id that gently pulses until the player hovers it once (first return).
var board_pulse_id: String = ""
## Dead portal cold-arch Nib line (once per save).
var portal_cold_said: bool = false
var ending_seen: bool = false
var deepest_belly: int = 0
## Most areas cleared in one outing with Grandpa's Lantern still in hand, unlit.
var lantern_best: int = 0
## Lifetime dungeon clears across runs (Nathan lock). Drives Rope Exit wall tallies.
## Not the same as deepest_belly (best depth) or main.dungeons_cleared (per-run).
var lifetime_dungeons_cleared: int = 0
var met_monsters: Dictionary = {}
var last_route: String = ""
var radio_station: int = 0
var gear_worn: Dictionary = {"head": "", "eyes": "", "belt": ""}
var letters_read: Array = []
## Workbench Gazette: id of the newest issue the player has opened (same cabin save).
var gazette_last_read: String = ""
var bestiary_read: Array = []
var will_read: bool = false
## Cabin slice 2: Will points the player has already seen at the Front Room ledger
## (-1 = never looked). More points than this is "new progress".
var will_ledger_seen: int = -1
var drawer_hint_said: bool = false
var drawer_opened: bool = false
var geode_on_mantel: bool = false
var drawer_stuck_index: int = 0
var milestones_said: Array = []
var nib_idle_index: int = 0
var rug_secret_found: bool = false
## Soft-lock secret ending (Freeze Ray forever-block). Persistent achievement flag.
var broke_the_game: bool = false
var counters: Dictionary = {"delves": 0, "homecomings": 0, "hauls": 0, "losses": 0}
## Presentation-only reveal queue. Bank ledger (swiped/banked) is authoritative credit;
## this list only tracks which newly banked IDs still need the S7 hall ceremony.
## Backwards-compatible default: missing save key → []. Never reconstructed from historic banked.
var bank_pending: Array = []
## One-shot Spin lessons (cabin save). Do not invent alternate wording.
var lesson_new_mark_said: bool = false
var lesson_extract_haul_said: bool = false
var lesson_five_finds_said: bool = false
var lesson_five_threshold_said: bool = false
var lesson_tutorial_return_said: bool = false
## Retired with the packing screen; kept so older saves still load.
var lesson_carry_pips_said: bool = false
var lesson_carry_expire_said: bool = false
## First item offer that has a Reroll: bigger monsters, better loot, rerolls are scarce.
var lesson_loot_reroll_said: bool = false
## Lessons added after the fixed ones above keep their "said" flag here, by id, so a new
## one needs no new variable. "*" means every lesson counts as said (completed saves).
var lesson_flags: Dictionary = {}
## Set by main at boot when a run left mid-dungeon was ended. Nib says so once. Not saved.
var run_left_behind: bool = false
## Things this player has done at least once (blocked, moved, undone, hovered). Nib's
## run coaching reads these so it only speaks to someone who has never done the thing.
var coach_seen: Dictionary = {}
## Your record against each monster: met, beaten, beat you (scripts/monster_record.gd).
var monster_record: Dictionary = {}
## The last ten outings, newest first (see scripts/run_record.gd).
var run_history: Array = []
## Grandpa's dare for the outing in hand ("" until the map or the outing asks for one),
## and how many times each dare has been done.
var dare_current: String = ""
var dare_stamps: Dictionary = {}
## Personal bests, kept for good (scripts/run_bests.gd).
var bests: Dictionary = RUN_BESTS.clean({})
## Today's mountain (see scripts/daily_mountain.gd). `daily_armed` is the day the deal
## now waiting on the map was rolled for ("" when it is an ordinary deal); `daily_last`
## is the last day whose mountain was set out on.
var daily_armed: String = ""
var daily_last: String = ""
var _raw_save: Dictionary = {}
var lore: Dictionary = {}
var layout: Dictionary = {}
var extra: Dictionary = {}
var catalog: Dictionary = {}
var return_room: String = "main"
var trunk_open: bool = false
var _current_room: String = "main"
var _overlay_name: String = ""
var _pan_busy: bool = false
## A door or ladder beat is playing before its pan. A clock, not a flag, so it cannot stick.
var _nav_beat_until_ms: int = 0
var _climb_cue_ms: int = -100000
var _menu_on: bool = false
var _homecoming_kind: String = ""
var _held_ids: Array = []
var _new_ids: Array = []
var _gear_last: String = ""
var _geode_line: int = 0
var settings_ui

var art
var sfx
var items_by_id: Dictionary = {}
var tex_by_item: Dictionary = {}
var buckets_open: int = 0

var _ext_root: Control
var _int_root: Control
var _rooms_clip: Control
var _rooms_host: Control
var _rooms: Dictionary = {}
var _toast: TextureRect
var _toast_lab
var _hover_tag
var _overlays: Control
var _dialog
var _cutscene
var _road_frame
var _story_seq: int = 0
## Nib offers an unfinished lesson again once per visit to the game, not on every room change.
var _lesson_offer_asked: bool = false
var _radio
var _journal
var _will
var _drawer
var _card
## Workbench Gazette (What's New parchment with Prev/Next).
var _gazette
## Co-Designer Credits dedicated cabin room (Visual Picker redesign).
var _codesigner
var _editor_strip: VBoxContainer
var _gauge: TextureProgressBar
var _hero_layers: Dictionary = {}
## Cropped worn-gear atlases for the 128×128 rock Sprout (keyed by piece id).
var _wear_atlas: Dictionary = {}
var _rocking: bool = false
var _rock_i: int = 1
## Arrive splash: side-profile idle loop facing Nib (Wave 2 Priority 2).
var _arrive_side_idle: bool = false
var _arrive_side_i: int = 0
var _limp: Sprite2D
var _ext_bg: TextureRect
var _int_bg: TextureRect
var _door: TextureRect
var _door_hit: Button
var _lantern: AnimatedSprite2D
var _smoke: AnimatedSprite2D
var _cat: TextureRect
var _hero: Sprite2D
## Temporary Nib on the exterior porch during the arrive splash only.
var _arrive_nib: AnimatedSprite2D
var _sack: Sprite2D
var _fire: AnimatedSprite2D
var _rock: AnimatedSprite2D
var _chair_empty: Sprite2D
var _chair_hit: Control
var _arrive_pending_name: String = ""
var _arrive_pending_room: String = ""
var _step_fi: int = -1
var _cat_sfx_t: float = 8.0
var _fade: ColorRect
var _back: Button
var _room: int = 0
var _max_room: int = 0
var _max_bucket: int = 0
var _room_busy: bool = false
var _by_bucket: Dictionary = {}
var _campaign_rules: Dictionary = {}
## CampaignShell instance from main. Cabinet counts and shelved trophies read banked.
var _campaign_shell = null
## Slice 9: six-slot optional loadout pegboard (hooks; lantern visual is mantel).
var _tithe_pegboard = null
## SPI-14 PR2: dedicated fireplace mantel for Grandpa's Lantern (always present).
var _tithe_mantel = null
var _tithe_ceremony_busy: bool = false
## Splash-art hook for the lantern ceremony. Pixel lands the plate here; hidden if missing.
var _tithe_ceremony_splash: TextureRect = null
## Wave 2 Priority 2: full Nib lantern-quest plate (1280×720). Mantel art is fallback only.
const TITHE_CEREMONY_SPLASH := "res://assets/dungeon/home/cutscenes/lantern_quest_nib.png"
const TITHE_CEREMONY_SPLASH_FALLBACK := "res://assets/ui/cabin/tithe_lantern_mantel.png"
var _bank_hold: Dictionary = {}
## Skip map-piece ceremony for this homecoming (Push interrupt under 5/5).
## Push-block also suppresses S7 FX + "give these a home" handoff (intentional).
var _bank_from_push_block: bool = false
var _bank_fresh: String = ""
var _bank_busy: bool = false
var _bank_played: bool = false
## True while auto-staging pan→hall→ceremony so Escape/doors cannot divert mid-await.
var _homecoming_bank_staging: bool = false
## Per-ceremony ownership. Bumped on begin / abort / release so a cancelled
## coroutine cannot ack pending or clear a newer ceremony's locks after await.
var _bank_ceremony_gen: int = 0
## Staging claim token for pan→hall. Stale pan continuation must not clear a newer claim.
var _homecoming_staging_gen: int = 0
## Tweens owned by the active bank ceremony; killed on invalidate so callbacks cannot late-fire.
## NOTE: Tween.kill() does NOT emit finished — awaiters must use `_await_bank_ceremony_tween`.
var _bank_ceremony_tweens: Array = []
## Transient FX nodes (arc spr, smoke blob, rays, loud-count label). Freed on invalidate.
var _bank_ceremony_fx_nodes: Array = []
## Fired after ceremony FX kill+free so helpers waiting on tween.finished / anim signals resume.
signal bank_ceremony_fx_aborted
## Bumped with each abort pulse so awaiters that connect after kill still settle (no hang).
var _bank_ceremony_fx_abort_gen: int = 0
## Session-only trophy hall page memory + map pulse target.
const ROOM_WALK := 1.5
const ROOM_WIPE_AT := 1.0
var _window_glow: TextureRect
var _door_glow: TextureRect
var _lantern_glow: TextureRect
var _fire_glow: TextureRect
var _hover_id: String = ""
var _arriving: bool = false
var _arrive_skip: int = 0
var _arrive_gen: int = 0
## Owns in-flight play_key_ring across awaits/finalizer (separate from arrive).
var _key_ring_gen: int = 0
## Owns ordinary pan_to / cabin motion / dialog waits (bumped at every async entry
## and on hide/show_menu/stop_story invalidate).
var _cabin_session: int = 0
var _arrive_motion: Tween
## Owning pan/nib tween for cabin motion; kill only this on invalidate.
var _cabin_motion: Tween
## Probe/observability: last arrive callback gate outcome (reject|apply).
var _arrive_last_outcome: String = ""
var _arrive_last_gen: int = -1
var _arrive_reject_count: int = 0
var _arrive_apply_count: int = 0
## Probe/observability: ordinary pan_to gate outcome.
var _pan_last_outcome: String = ""
var _pan_last_session: int = -1
## Probe/observability: nested keyring helper mid-await phase + post-await outcome.
var _nested_phase: String = ""
var _nested_last_helper: String = ""
var _nested_last_outcome: String = ""
var _nested_last_owner_gen: int = -1
var _door_busy: bool = false
var _glints: Array = []
var _just_mounted: Array = []
var _glows: Array = []
var _cat_state: String = "hold"
var _cat_t: float = 0.0
var _cat_hold: float = 3.0
var _cat_breath: Tween
var _nib_watch_timer: SceneTreeTimer
var _nib_watch_wired: bool = false
var _door_glow_open: bool = false
var _beat: String = ""
var _rng := RandomNumberGenerator.new()

var _trophy_board = null
var _board_sequences = null
var _cheat_modal = null
var board_face: int = 0
var board_viewed: Dictionary = {}
## Session-only: pulse this stamp next time the start picker / held map opens.
var _map_focus_pool: String = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_playtest_fab()


func setup(p_art = null, p_sfx = null, p_lore: Dictionary = {}, p_layout: Dictionary = {}, p_catalog: Dictionary = {}) -> void:
	art = p_art
	sfx = p_sfx
	lore = p_lore
	layout = p_layout
	extra = layout.get("extra", {}) if typeof(layout.get("extra", {})) == TYPE_DICTIONARY else {}
	catalog = p_catalog
	name = "CabinRoot"
	visible = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color(0, 0, 0, 1)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_load_save()
	_build()
	_apply_view_frame()
	resized.connect(_apply_view_frame)


func note_seen(id: String) -> void:
	var sid: String = str(id)
	if sid == "" or sid == "spider_egg":
		return
	if bool(seen.get(sid, false)):
		return
	seen[sid] = true
	_save()


func note_used(id: String) -> void:
	var sid: String = str(id)
	if sid == "" or sid == "spider_egg":
		return
	if bool(used.get(sid, false)):
		return
	used[sid] = true
	## Seen/used data stay compatible — using an item also counts as seen.
	seen[sid] = true
	_save()


## An outing has ended: add its uses and items brought home.
func note_item_record(tally: Dictionary) -> void:
	item_record = ITEM_RECORD.merge(item_record, tally)
	_save()


## The line under an item in the journal: times used, times brought home.
func item_record_line(item_id: String) -> String:
	return ITEM_RECORD.line(item_record, item_id)


func is_used(id: String) -> bool:
	return bool(used.get(str(id), false))


func bind_campaign(shell) -> void:
	_campaign_shell = shell
	if shell != null and typeof(shell.rules) == TYPE_DICTIONARY:
		_campaign_rules = shell.rules
	# Prefer banked as the ledger, then absorb any classic-only swipes so both agree.
	sync_swiped_from_banked()
	mirror_swiped_into_banked()


func sync_swiped_from_banked() -> void:
	if _campaign_shell == null:
		return
	var banked: Dictionary = _campaign_shell.state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		return
	var changed := false
	for id in banked.keys():
		var sid := str(id)
		if sid == "":
			continue
		if not bool(swiped.get(sid, false)):
			swiped[sid] = true
			changed = true
		seen[sid] = true
	if changed:
		_save()


## Mirror classic cabin swipes into CampaignShell.banked so both ledgers agree.
func mirror_swiped_into_banked() -> void:
	if _campaign_shell == null:
		return
	var pools := {}
	var ids: Array = []
	for id in swiped.keys():
		var sid := str(id)
		var pool := _live_pool(items_by_id.get(sid, {}))
		if pool == "":
			continue
		ids.append(sid)
		pools[sid] = pool
	if ids.is_empty():
		return
	CampaignShell.bank(_campaign_shell.rules, _campaign_shell.state, ids, pools)
	if _campaign_shell.has_method("write"):
		_campaign_shell.write()


func _is_shelved(id: String) -> bool:
	var sid := str(id)
	if _bank_hold.has(sid):
		return false
	if _campaign_shell != null:
		var banked: Dictionary = _campaign_shell.state.get("banked", {})
		if typeof(banked) == TYPE_DICTIONARY and banked.has(sid):
			return true
		# Fall through so a classic swipe that has not mirrored yet still shows.
	return bool(swiped.get(sid, false))


func swipe_ids(ids: Array) -> Array:
	var changed := false
	_just_mounted.clear()
	var news: Array = []
	for raw in ids:
		var sid: String = str(raw)
		if sid == "" or sid == "spider_egg":
			continue
		## Tokens and curses never enter the home collection (includes Exhaustion).
		if BucketRules.CURSE_DUD_IDS.has(sid):
			continue
		var card: Dictionary = items_by_id.get(sid, {})
		if card.is_empty():
			card = {"id": sid, "card_id": sid}
		if BucketRules.is_token_or_curse(card) or BucketRules.is_token(card):
			continue
		seen[sid] = true
		used[sid] = true
		if not bool(swiped.get(sid, false)):
			swiped[sid] = true
			_just_mounted.append(sid)
			_bank_hold[sid] = true
			## Queue presentation without re-crediting. Duplicates never enter this branch.
			if not bank_pending.has(sid):
				bank_pending.append(sid)
			new_unseen[sid] = true
			news.append(sid)
			changed = true
	if changed:
		_bank_played = false
		_save()
		mirror_swiped_into_banked()
		## Do not start mid-arrive / mid-keyring. Staging runs after settle.
		call_deferred("_offer_bank_sequence")
	return news


## Drop one ID from the reveal queue after its mount presentation finishes.
## Never touches swiped/banked credit. Stale ceremony_gen must not ack.
func _ack_bank_presented(step_id: String, ceremony_gen: int = -1) -> void:
	if ceremony_gen >= 0 and not _owns_bank_ceremony(ceremony_gen):
		return
	var sid := str(step_id)
	if sid == "":
		return
	_bank_hold.erase(sid)
	var idx := bank_pending.find(sid)
	if idx >= 0:
		bank_pending.remove_at(idx)
		_save()


func _begin_bank_ceremony() -> int:
	_bank_ceremony_gen += 1
	_bank_busy = true
	## Retire staging claim — ceremony now owns the flow; stale pan must not clear flags.
	_homecoming_staging_gen += 1
	_homecoming_bank_staging = false
	return _bank_ceremony_gen


func _owns_bank_ceremony(ceremony_gen: int) -> bool:
	return ceremony_gen == _bank_ceremony_gen


## Live owner only. Retire gen / clear locks BEFORE kill+abort so sync resume is already stale.
func _release_bank_ceremony(ceremony_gen: int) -> void:
	if ceremony_gen != _bank_ceremony_gen:
		return
	_bank_busy = false
	_homecoming_bank_staging = false
	_bank_ceremony_gen += 1
	_abort_bank_ceremony_fx()


## Cancel / hide / reentry: retire ownership FIRST, then kill FX / pulse abort.
## Never emit abort while the cancelled gen still owns — sync resume must see stale.
func _invalidate_bank_ceremony() -> void:
	_bank_ceremony_gen += 1
	_homecoming_staging_gen += 1
	_bank_busy = false
	_homecoming_bank_staging = false
	_abort_bank_ceremony_fx()


func _claim_homecoming_staging() -> int:
	_homecoming_staging_gen += 1
	_homecoming_bank_staging = true
	return _homecoming_staging_gen


func _owns_homecoming_staging(token: int) -> bool:
	return token == _homecoming_staging_gen and _homecoming_bank_staging


## Only the staging claimant may clear the flag — stale pan must not clear a newer owner.
func _clear_homecoming_staging(token: int) -> void:
	if token != _homecoming_staging_gen:
		return
	_homecoming_bank_staging = false


func _track_bank_ceremony_tween(tw: Tween) -> void:
	if tw == null:
		return
	_bank_ceremony_tweens.append(tw)


func _track_bank_ceremony_fx(node: Node) -> void:
	if node == null:
		return
	_bank_ceremony_fx_nodes.append(node)


func _untrack_bank_ceremony_fx(node: Node) -> void:
	if node == null:
		return
	_bank_ceremony_fx_nodes.erase(node)


## One-shot race gate: tween/anim completion OR ceremony FX abort.
## Never `await settled` after settle_once already fired (signal would hang).
class _BankFxGate extends RefCounted:
	signal settled
	var fired: bool = false

	func settle_once(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void:
		if fired:
			return
		fired = true
		settled.emit()


## Reentry guard: abort pulse may resume code that invalidates again.
var _bank_ceremony_fx_aborting: bool = false


## Kill owned tweens, free tracked temp FX, then pulse abort.
## Caller MUST retire ceremony gen / clear ownership BEFORE this (see invalidate/release).
## Godot: killed Tween does not emit `finished`.
func _abort_bank_ceremony_fx() -> void:
	if _bank_ceremony_fx_aborting:
		return
	_bank_ceremony_fx_aborting = true
	for raw in _bank_ceremony_tweens:
		var tw: Tween = raw as Tween
		if tw != null and is_instance_valid(tw) and tw.is_valid():
			tw.kill()
	_bank_ceremony_tweens.clear()
	for raw in _bank_ceremony_fx_nodes:
		var n: Node = raw as Node
		if n != null and is_instance_valid(n):
			n.queue_free()
	_bank_ceremony_fx_nodes.clear()
	_bank_ceremony_fx_abort_gen += 1
	bank_ceremony_fx_aborted.emit()
	_bank_ceremony_fx_aborting = false


## Back-compat name used by older call sites / source QA — same as abort.
func _kill_bank_ceremony_tweens() -> void:
	_abort_bank_ceremony_fx()


## Cancellation-safe tween wait. `ceremony_gen < 0` = non-ceremony plain `finished`.
## Races `finished` vs abort pulse (signal + gen). Never awaits an already-settled gate.
func _await_bank_ceremony_tween(tw: Tween, ceremony_gen: int = -1) -> void:
	if tw == null:
		return
	if ceremony_gen < 0:
		if is_instance_valid(tw) and tw.is_valid():
			await tw.finished
		return
	if not is_instance_valid(tw) or not tw.is_valid():
		return
	var abort_at: int = _bank_ceremony_fx_abort_gen
	var gate := _BankFxGate.new()
	var on_finish := func() -> void:
		gate.settle_once()
	var on_abort := func() -> void:
		gate.settle_once()
	tw.finished.connect(on_finish, CONNECT_ONE_SHOT)
	bank_ceremony_fx_aborted.connect(on_abort, CONNECT_ONE_SHOT)
	## Abort may have fired between validity check and connect.
	if not tw.is_valid() or _bank_ceremony_fx_abort_gen != abort_at:
		gate.settle_once()
	## Never await an already-emitted settled (would hang forever).
	if gate.fired:
		if bank_ceremony_fx_aborted.is_connected(on_abort):
			bank_ceremony_fx_aborted.disconnect(on_abort)
		if is_instance_valid(tw) and tw.finished.is_connected(on_finish):
			tw.finished.disconnect(on_finish)
		return
	await gate.settled
	## Drop surviving completion emitters so late finished cannot re-enter.
	if bank_ceremony_fx_aborted.is_connected(on_abort):
		bank_ceremony_fx_aborted.disconnect(on_abort)
	if is_instance_valid(tw) and tw.finished.is_connected(on_finish):
		tw.finished.disconnect(on_finish)


## Cancellation-safe node signal wait (e.g. animation_finished) under ceremony ownership.
func _await_bank_ceremony_node_signal(sig: Signal, ceremony_gen: int = -1) -> void:
	if ceremony_gen < 0:
		await sig
		return
	var abort_at: int = _bank_ceremony_fx_abort_gen
	var gate := _BankFxGate.new()
	var on_sig := func() -> void:
		gate.settle_once()
	var on_abort := func() -> void:
		gate.settle_once()
	sig.connect(on_sig, CONNECT_ONE_SHOT)
	bank_ceremony_fx_aborted.connect(on_abort, CONNECT_ONE_SHOT)
	if _bank_ceremony_fx_abort_gen != abort_at:
		gate.settle_once()
	if gate.fired:
		if bank_ceremony_fx_aborted.is_connected(on_abort):
			bank_ceremony_fx_aborted.disconnect(on_abort)
		if sig.is_connected(on_sig):
			sig.disconnect(on_sig)
		return
	await gate.settled
	if bank_ceremony_fx_aborted.is_connected(on_abort):
		bank_ceremony_fx_aborted.disconnect(on_abort)
	if sig.is_connected(on_sig):
		sig.disconnect(on_sig)


func _effective_save_path() -> String:
	if _save_path_override != "":
		return _save_path_override
	return SAVE_PATH


## Rebuild session hold from persisted pending only (never all historic banked).
func _restore_bank_hold_from_pending() -> void:
	_bank_hold.clear()
	var kept: Array = []
	for raw in bank_pending:
		var sid := str(raw)
		if sid == "":
			continue
		## Stale pending with no ledger credit → drop (cannot re-bank).
		if not bool(swiped.get(sid, false)):
			continue
		_bank_hold[sid] = true
		kept.append(sid)
	if kept.size() != bank_pending.size():
		bank_pending = kept
		_save()
	if not _bank_hold.is_empty():
		_bank_played = false


func mark_lesson_said(flag: String) -> void:
	match flag:
		"new_mark":
			if lesson_new_mark_said:
				return
			lesson_new_mark_said = true
		"extract_haul":
			if lesson_extract_haul_said:
				return
			lesson_extract_haul_said = true
			## Same Spin five-finds teaching line as post-return under-quota lesson.
			lesson_five_finds_said = true
		"five_finds":
			if lesson_five_finds_said:
				return
			lesson_five_finds_said = true
		"five_threshold":
			if lesson_five_threshold_said:
				return
			lesson_five_threshold_said = true
		"tutorial_return":
			if lesson_tutorial_return_said:
				return
			lesson_tutorial_return_said = true
		"carry_pips":
			if lesson_carry_pips_said:
				return
			lesson_carry_pips_said = true
		"carry_expire":
			if lesson_carry_expire_said:
				return
			lesson_carry_expire_said = true
		"loot_reroll":
			if lesson_loot_reroll_said:
				return
			lesson_loot_reroll_said = true
		_:
			if flag == "" or lesson_flags.has(flag):
				return
			lesson_flags[flag] = true
	_save()


func needs_lesson(flag: String) -> bool:
	match flag:
		"new_mark":
			return not lesson_new_mark_said
		"extract_haul":
			return not lesson_extract_haul_said
		"five_finds":
			return not lesson_five_finds_said
		"five_threshold":
			return not lesson_five_threshold_said
		"tutorial_return":
			return not lesson_tutorial_return_said
		"carry_pips":
			return not lesson_carry_pips_said
		"carry_expire":
			return not lesson_carry_expire_said
		"loot_reroll":
			return not lesson_loot_reroll_said
	if flag == "" or lesson_flags.has("*"):
		return false
	return not lesson_flags.has(flag)


## Grandpa's dare for the outing in hand. Chosen the first time it is asked for (the
## map shows it before the outing starts) and kept until that outing is written down.
func current_dare(deeper_open: bool) -> String:
	if dare_current == "" or not RUN_DARES.exists(dare_current):
		dare_current = RUN_DARES.pick(int(counters.get("delves", 0)), dare_stamps, deeper_open)
		if dare_current != "":
			_save()
	return dare_current


## True when today's mountain has not been set out on yet and its deal is not already
## the one waiting on the map.
func daily_wants_arming() -> bool:
	if not DAILY.on:
		return false
	var today: String = DAILY.today_key()
	return daily_last != today and daily_armed != today


## Note which day the deal now waiting was rolled for ("" for an ordinary deal).
func daily_note_armed(key: String) -> void:
	if daily_armed == key:
		return
	daily_armed = key
	_save()


## An outing is starting. Returns the day whose mountain it is ("" for an ordinary
## outing) and marks that day as set out on.
func daily_take() -> String:
	var key: String = daily_armed
	if key == "":
		return ""
	if not DAILY.on:
		## A deal rolled before the day's mountain was hidden plays as an ordinary one.
		daily_armed = ""
		_save()
		return ""
	daily_armed = ""
	daily_last = key
	_save()
	return key


## Write an outing into the journal: newest first, thirty kept, personal bests never
## dropped (scripts/run_record.gd). A dare that was done gets
## its stamp, and the next outing gets a new slip.
func add_run_record(rec: Dictionary) -> void:
	var clean: Dictionary = RUN_RECORD.build(rec)
	run_history = RUN_RECORD.push(run_history, clean)
	var dare: String = str(clean.get("dare", ""))
	if dare != "" and bool(clean.get("dare_done", false)):
		dare_stamps[dare] = int(dare_stamps.get(dare, 0)) + 1
	dare_current = ""
	_save()


## An outing has ended: keep any new personal best. Returns the records just broken.
func note_outing_bests(tally: Dictionary) -> Array:
	var got: Dictionary = RUN_BESTS.update(bests, tally)
	bests = got["bests"]
	## The "Deepest" dial and the telescope read this; nothing else was feeding it.
	deepest_belly = maxi(deepest_belly, int(bests.get("dungeons", 0)))
	_save()
	return got["broken"]


## The areas in the order the mountain has them, for listing bests.
func area_order() -> Array:
	var out: Array = []
	for raw in CAMPAIGN_SHELL.biomes_of(_biome_rules()):
		if typeof(raw) == TYPE_DICTIONARY:
			out.append(str((raw as Dictionary).get("id", "")))
	return out


## How many different monsters can turn up on the wheel in the campaign. One met some
## other way (called in by another monster, say) is counted too, so "met" never passes it.
func monsters_total() -> int:
	var can: Dictionary = {}
	var live: Variant = CAMPAIGN_SHELL.read_json("res://data/runtime.json").get("monsters", [])
	var mons: Variant = catalog.get("monsters", [])
	if typeof(live) == TYPE_ARRAY and typeof(mons) == TYPE_ARRAY:
		for raw in mons:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var card: Dictionary = raw
			var mid: String = str(card.get("id", ""))
			var st: String = str(card.get("status", "live"))
			if mid == "" or st == "retired" or st == "hold" or not (live as Array).has(mid):
				continue
			if BucketRules.of_card(card) < 1 or not ModePool.allows(card, ModePool.ADVENTURE):
				continue
			can[mid] = true
	for id in met_monsters.keys():
		can[str(id)] = true
	return can.size()


## Record that the player has done `what` at least once. Saves only the first time.
func note_coach_seen(what: String) -> void:
	if what == "" or coach_seen.has(what):
		return
	coach_seen[what] = true
	_save()


func has_coach_seen(what: String) -> bool:
	return coach_seen.has(what)


## An outing has ended: add its record against each monster.
func note_monster_record(tally: Dictionary) -> void:
	monster_record = MONSTER_RECORD.merge(monster_record, tally)
	_save()


## The line on a monster's journal page: met, beaten, beat you.
func monster_record_line(monster_id: String) -> String:
	return MONSTER_RECORD.line(monster_record, monster_id)


func note_met(monster_id: String) -> void:
	var sid: String = str(monster_id)
	if sid == "" or bool(met_monsters.get(sid, false)):
		return
	met_monsters[sid] = true
	_save()


func has_seen_keyword(id: String) -> bool:
	var kid: String = id.strip_edges().to_lower()
	return kid != "" and seen_keywords.has(kid)


func mark_keyword_seen(id: String) -> void:
	var kid: String = id.strip_edges().to_lower()
	if kid == "" or seen_keywords.has(kid):
		return
	seen_keywords.append(kid)
	_save()


func note_belly(n: int) -> void:
	if n > deepest_belly:
		deepest_belly = n
		_save()


## Another area cleared with Grandpa's Lantern carried unlit; n is this outing's run of them.
func note_lantern_carry(n: int) -> void:
	if n > lantern_best:
		lantern_best = n
		_save()


## One lifetime tally mark every time the player clears a dungeon. Survives home / new runs.
func note_dungeon_clear() -> void:
	lifetime_dungeons_cleared = maxi(0, lifetime_dungeons_cleared) + 1
	_save()


## Soft-lock secret: ten stalemate spins on the same Monster. Survives home / new runs.
func note_broke_the_game() -> void:
	if broke_the_game:
		return
	broke_the_game = true
	_save()


## House rooms: first successful full dungeon return (survive + return home), even with
## 0 new unique items. Tutorial-only arrive is NOT a successful dungeon return.
## Cabinet / D2 / shortcut thresholds stay in campaign shell — this gate is cabin doors only.
func counts_as_successful_dungeon_return(kind: String = "") -> bool:
	var k: String = kind if kind != "" else str(_homecoming_kind)
	return k == "win" and int(lifetime_dungeons_cleared) >= 1


## True when this walk-in is the first post-run return (win or limp-home).
func is_first_run_return() -> bool:
	if first_return_homecoming_done:
		return false
	var k := str(_homecoming_kind)
	return k == "win" or k == "loss"


## One more outing set out on: the number on the area title and the Brag-o-Meter, and what
## moves Grandpa's dare along when the last one was not done.
func note_outing_started() -> void:
	counters.delves = int(counters.get("delves", 0)) + 1
	_save()


## Credit arrive/push-block homecoming counters. Returns true when key-ring tour is due.
## Nathan lock 2026-11-14: first limp-home OR first win both unlock the other rooms
## AFTER the trophy-room satchel beat (hall is already open).
func _credit_homecoming_counters() -> bool:
	counters.homecomings = int(counters.get("homecomings", 0)) + 1
	if _homecoming_kind == "loss":
		counters.losses = int(counters.get("losses", 0)) + 1
		return not key_ring_seen
	if counts_as_successful_dungeon_return():
		counters.hauls = int(counters.get("hauls", 0)) + 1
		_sync_progress_doors()
		return not key_ring_seen
	## Non-win / non-loss (tutorial walk-in): never start the key tour.
	return false


func is_swiped(id: String) -> bool:
	return bool(swiped.get(str(id), false))


## True only after the unique sits on the trophy cabinet (ceremony ack / shelved).
## Combat use, draft sighting, and satchel haul still waiting to unpack do not count.
func is_cabinet_claimed(id: String) -> bool:
	var sid := str(id)
	if sid == "":
		return false
	if bank_pending.has(sid) or _bank_hold.has(sid):
		return false
	return _is_shelved(sid)


func cabinet_progress() -> Vector2i:
	var total := 0
	var home_n := 0
	for id in items_by_id.keys():
		var card: Dictionary = items_by_id[id]
		if str(card.get("status", "live")) in ["retired", "hold"]:
			continue
		if BucketRules.is_token(card):
			continue
		total += 1
		if _is_shelved(str(id)) or bool(swiped.get(str(id), false)):
			home_n += 1
	if _campaign_shell != null:
		home_n = CampaignShell.total_uniques(_campaign_shell.state)
	return Vector2i(home_n, total)


func is_room_unlocked(id: String) -> bool:
	return rooms_unlocked.has(id)


func shelf_page() -> int:
	return _room


func shelf_page_max() -> int:
	return _max_room


func journal_has_unread() -> bool:
	for id in met_monsters.keys():
		if not bestiary_read.has(str(id)):
			return true
	return false


func mark_bestiary_read(id: String) -> void:
	if id == "" or bestiary_read.has(id):
		return
	if bool(met_monsters.get(id, false)):
		bestiary_read.append(id)
		_save()


func trunk_has_unread() -> bool:
	for letter in lore.get("letters", []):
		if typeof(letter) != TYPE_DICTIONARY:
			continue
		var need: int = int(letter.get("unlock_pct", 100))
		var p: Vector2i = cabinet_progress()
		var pct: int = 0 if p.y <= 0 else int(round(100.0 * float(p.x) / float(p.y)))
		if pct >= need and not letters_read.has(str(letter.get("id", ""))):
			return true
	return false


## True when the newest Gazette issue is newer than the last one opened on this save.
func gazette_has_unread() -> bool:
	var latest: String = GAZETTE.latest_id()
	if latest == "":
		return false
	return gazette_last_read != latest


func mark_gazette_read(issue_id: String = "") -> void:
	var id: String = issue_id.strip_edges()
	if id == "":
		id = GAZETTE.latest_id()
	if id == "":
		return
	## Always remember the newest issue the player has opened (ribbon tracks latest).
	var latest: String = GAZETTE.latest_id()
	if latest != "" and (gazette_last_read == "" or id == latest):
		gazette_last_read = latest
	elif gazette_last_read == "":
		gazette_last_read = id
	_save()
	var shop = _rooms.get("workshop", null)
	if shop != null and shop.has_method("refresh_gazette_ribbon"):
		shop.refresh_gazette_ribbon()


func intro_pending() -> bool:
	return not intro_seen and _beat != "intro" and not (_cutscene and _cutscene.is_playing())


func cutscene_playing() -> bool:
	return (_cutscene != null and _cutscene.is_playing()) or (_road_frame != null and _road_frame.is_open())


## True while the hero is still walking home outside the cabin.
func arriving() -> bool:
	return _arriving


func dialog_open() -> bool:
	return _dialog != null and _dialog.has_method("is_open") and _dialog.is_open()


func skip_blocking_first_speech() -> void:
	## Kept for callers that must land in a free cabin with the welcome already spent.
	nib_first_done = true
	_save()


func _first_speech_ready() -> bool:
	## Welcome lines belong in the cabin after the opening scenes, not on top of them.
	if nib_first_done or _dialog == null:
		return false
	if not intro_seen:
		return false
	if cutscene_playing():
		return false
	if _beat == "intro" or _beat == "road" or _beat == "arrive":
		return false
	return true


func _say_first_speech() -> void:
	if not _first_speech_ready():
		return
	nib_first_done = true
	_save()
	## Keep Nib visible in the entryway (by the door — layout note), never hidden.
	var main_room = _rooms.get("main")
	if main_room != null and main_room.get("nib") != null:
		(main_room.nib as CanvasItem).visible = true
		## Wave 2: seat Nib slightly left of Melodeon so the talk bar can sit right.
		(main_room.nib as Node2D).position = KIT.pt(KIT.MAIN_NIB_IDLE_NATIVE.x, KIT.MAIN_NIB_IDLE_NATIVE.y)
	if _dialog != null and _dialog.has_method("set_clear_nib"):
		_dialog.set_clear_nib(true)
	_dialog.say(["nib.first.1", "nib.first.2", "nib.first.3"])
	await _dialog.finished
	if _dialog != null and _dialog.has_method("set_clear_nib"):
		_dialog.set_clear_nib(false)


## After the welcome lines: point at Grandpa's map so the first-run prompt is clear.
## Pointer lives only while that dialogue line is up (clears on advance / close / room change).
func _point_map_after_first_speech() -> void:
	var map_hit := _map_hotspot()
	## Existing line that already pushes the mission; pointer carries the "click map" read.
	if _dialog != null:
		var main_room = _rooms.get("main")
		if main_room != null and main_room.get("nib") != null and main_room.nib.sprite_frames \
				and main_room.nib.sprite_frames.has_animation("point"):
			main_room.nib.play("point")
		if _copy_key_exists("nib.first.map_point"):
			## Open the line first so the talk bar has a real rect, then seat the hand.
			_dialog.say(["nib.first.map_point"])
			await get_tree().process_frame
			await get_tree().process_frame
			if map_hit != null and is_instance_valid(map_hit):
				show_nib_pointer_at(map_hit)
				ensure_nib_pointer().set_long_arrow(true)
			else:
				clear_nib_pointer()
			await _dialog.finished
	## Do not re-show after the line — pointer must not linger into other rooms.


func _point_map_continue_mission() -> void:
	## After key unlock: tell the player to keep collecting uniques, gesture at the map.
	## Stay in the entryway with a visible Nib + pointer — do NOT relocate to the hall yet
	## (that used to leave main with Nib.visible=false and no map gesture).
	if _current_room != "main":
		## Leaving the hall: drop any leftover parchment tag from trophy clicks.
		_clear_trophy_popups()
		await pan_to("main")
	## Force entryway Nib on for this beat (nib_in_hall may have been set by a stale save).
	nib_in_hall = false
	var main_room = _rooms.get("main")
	if main_room != null and main_room.get("nib") != null:
		(main_room.nib as CanvasItem).visible = true
		var nib_hot = null
		if typeof(main_room.get("spots")) == TYPE_DICTIONARY:
			nib_hot = (main_room.spots as Dictionary).get("Nib", null)
		if nib_hot is CanvasItem:
			(nib_hot as CanvasItem).visible = true
			if nib_hot is Control:
				(nib_hot as Control).mouse_filter = Control.MOUSE_FILTER_STOP
		if main_room.nib.sprite_frames and main_room.nib.sprite_frames.has_animation("point"):
			main_room.nib.play("point")
	## Prefer an existing mission line; placeholder key for a dedicated continue prompt.
	## COPY OWNER: nib.return.continue_mission (+ .will while Grandpa's Will is on).
	var map_hit := _map_hotspot()
	if _dialog != null:
		## Prefer a dedicated key when Jam/Nathan adds it; fall back to five_finds.
		## COPY OWNER: nib.return.continue_mission / nib.lesson.five_finds
		var COPY := preload("res://scripts/player_copy.gd")
		var will_on: bool = _will_on()
		var keys: Array = [COPY.unlock_key("nib.lesson.five_finds", will_on)]
		if _copy_key_exists("nib.return.continue_mission") or _copy_key_exists("nib.return.continue_mission.will"):
			keys = [COPY.unlock_key("nib.return.continue_mission", will_on)]
		## Open the line first so the talk bar has a real rect, then seat the hand on the map only.
		## (Showing the hand before say parked it on the dialog edge while the ring hit the map.)
		_dialog.say(keys)
		await get_tree().process_frame
		await get_tree().process_frame
		if map_hit != null and is_instance_valid(map_hit):
			show_nib_pointer_at(map_hit)
			ensure_nib_pointer().set_long_arrow(true)
		else:
			clear_nib_pointer()
		await _dialog.finished
	## Keep entryway Nib visible; do not re-show the pointer after the line.
	if main_room != null and main_room.get("nib") != null:
		(main_room.nib as CanvasItem).visible = true
		if main_room.nib.sprite_frames and main_room.nib.sprite_frames.has_animation("idle"):
			main_room.nib.play("idle")
	## Hall relocate runs only on Trophy Hall entry (_maybe_catchup_nib_hall), not on map/run start.


func _map_hotspot() -> Control:
	var main_room = _rooms.get("main")
	if main_room == null:
		return null
	var spots = main_room.get("spots")
	if typeof(spots) != TYPE_DICTIONARY:
		return null
	var hit = (spots as Dictionary).get("Map", null)
	return hit as Control if hit is Control else null


## Slice 5 stuck helper / review reel: the wall map hotspot in the Front Room.
func map_hotspot() -> Control:
	return _map_hotspot()


func _copy_key_exists(key: String) -> bool:
	if key == "":
		return false
	var t := KIT.copy_text(key)
	## copy_text returns the key itself when missing.
	return t != "" and t != key


func _sync_playtest_fab() -> void:
	var main = get_parent()
	if main != null and main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()


func open_cabin(p_items: Dictionary, p_tex: Dictionary, p_buckets: int, walk_in: bool, kind: String = "win", new_ids: Array = [], held_ids: Array = []) -> void:
	items_by_id = p_items
	tex_by_item = p_tex
	buckets_open = p_buckets
	_homecoming_kind = kind
	_new_ids = new_ids.duplicate()
	_held_ids = held_ids.duplicate()
	visible = true
	_arriving = walk_in
	_door_busy = false
	_room_busy = false
	_door_glow_open = false
	_menu_on = true
	if not walk_in:
		_just_mounted.clear()
	_room = _start_room()
	if walk_in:
		## Fresh return: allow empty/loss or unpack ceremony once. Guard in
		## `_stage_homecoming_bank` uses `not _bank_played and bank_pending.is_empty()`
		## style checks so a drained unpack cannot restage "Nothing new".
		_bank_played = false
		_arrive_gen += 1
		## Capture at schedule time. Timer must not read a newer gen when it fires.
		var scheduled_gen: int = _arrive_gen
		_arrive_skip = 0
		_arrive_pending_name = ""
		_arrive_pending_room = ""
		_set_idle_hero_visible(false)
		if _rock:
			_rock.visible = false
		_hide_arrive_dev_chrome()
		_show_exterior()
		## Cabin bed through the whole return (exterior → unlock → hall unpack).
		## music_to is a no-op when the cabin bed is already playing.
		_play_station()
		_rebuild_shelves()
		_beat = "pan"
		var t := get_tree().create_timer(0.02, true, true, true)
		t.timeout.connect(_play_arrive.bind(scheduled_gen), CONNECT_ONE_SHOT)
	else:
		show_menu("main")


func show_menu(room: String = "main") -> void:
	items_by_id = items_by_id
	if _dw_busy and _codesigner != null and _codesigner.visible:
		_codesigner.close()
	_dw_abort()
	visible = true
	_menu_on = true
	_dismiss_locked_bubble()
	## Take ownership of the cabin idle surface. Bump arrive/key-ring/session gens
	## so in-flight coroutines become stale and must not clear these locks later.
	_arrive_gen += 1
	_key_ring_gen += 1
	_cabin_session += 1
	_kill_cabin_motion()
	_arriving = false
	_room_busy = false
	_pan_busy = false
	_door_busy = false
	_ext_root.visible = false
	_int_root.visible = true
	_current_room = room if is_room_unlocked(room) else "main"
	_apply_view_frame()
	_snap_to(_current_room)
	_start_interior_loops()
	_rebuild_shelves()
	_refresh_rooms()
	_beat = "idle"
	_play_station()
	_restore_arrive_dev_chrome()
	_sync_progress_doors()
	_start_rock()
	if _chair_hit:
		_chair_hit.visible = true
		_chair_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_hide_limp_sack()
	_clear_stuck_cabin_fades()
	if _lesson_cut_short():
		if await _offer_lesson_again():
			return
	if _first_speech_ready():
		await _say_first_speech()
		await _point_map_after_first_speech()
	if run_left_behind and _dialog != null and not _gate_on():
		run_left_behind = false
		_dialog.say(["nib.run_left_behind.1", "nib.run_left_behind.2"], [], {}, {
			"nib.run_left_behind.1": "You walked off in the middle of a dungeon. Whatever you were carrying stayed down there.",
			"nib.run_left_behind.2": "Quit in a rest room next time. I'll hold your spot.",
		})
		await _dialog.finished
	_apply_gate()
	## First-cabin / menu entry: player has control — unpause (main paused on open).
	_release_cabin_tree_pause()
	## Reload / free cabin entry: resume unfinished reveal without re-banking.
	## Skip while Push-block owns the hall handoff (that path mounts after its dialog).
	if not bank_pending.is_empty() and is_room_unlocked("hall") and not _bank_from_push_block:
		call_deferred("_resume_pending_bank_if_idle")
	else:
		call_deferred("_maybe_play_tithe_ceremony")


## The game was closed partway through Nib's lesson (or the road scene before it): the
## opening has played, but the tutorial was neither finished nor skipped.
func _lesson_cut_short() -> bool:
	if _lesson_offer_asked or not intro_seen or not _gate_on():
		return false
	return visible and _dialog != null and not cutscene_playing()


## Offer the lesson again. Yes runs the tutorial from the top; No takes the same road as
## Skip (first items reveal, then the walk in). True when the cabin handed off.
func _offer_lesson_again() -> bool:
	_lesson_offer_asked = true
	var session: int = _cabin_session
	_dialog.say(["cabin.lesson_again.ask"], ["cabin.dummy.yes", "cabin.dummy.no"], {}, {
		"cabin.lesson_again.ask": "We got cut off in the middle of my lesson. Want to run through it again?",
		"cabin.dummy.yes": "Sure (Start Tutorial)",
		"cabin.dummy.no": "No Thanks",
	})
	var ch: int = await _dialog.finished
	if session != _cabin_session or not visible:
		return true
	if ch == 0:
		return_room = "main"
		tutorial_wanted.emit()
		return true
	if ch == 1:
		tutorial_declined = true
		_save()
		road_skip_wanted.emit()
		return true
	## Closed without a choice: leave the cabin as it was; ask again next visit.
	return false


func _resume_pending_bank_if_idle() -> void:
	if _busy() or _arriving or bank_pending.is_empty():
		return
	if not is_room_unlocked("hall"):
		return
	await _stage_homecoming_bank()


func hide_for_run() -> void:
	item_unhovered.emit()
	_silence_cabin()
	_stop_rock()
	visible = false
	_menu_on = false
	_beat = ""
	## Invalidate in-flight arrive/key-ring/session coroutines, then drop
	## interaction locks this hide is aborting. Stale resumes must not clear a later owner.
	_arrive_gen += 1
	_key_ring_gen += 1
	_cabin_session += 1
	_kill_cabin_motion()
	_kill_arrive_motion()
	_abort_cabin_interaction()
	## Map may have frozen us; thaw so a later open is not stuck.
	if _map_backdrop_frozen:
		set_map_backdrop_frozen(false)


## Pause cabin ambience (fire, lantern, smoke, firefly, hotspot pulse, glow ticks)
## while the held map covers the screen. Desktop callers no-op unless force.
## Web path: main calls this with force=false and relies on OS.has_feature("web").
func set_map_backdrop_frozen(on: bool, force: bool = false) -> void:
	if not force and not OS.has_feature("web"):
		return
	if on == _map_backdrop_frozen:
		return
	_map_backdrop_frozen = on
	set_process(not on)
	for room_v in _rooms.values():
		if room_v is Node:
			(room_v as Node).set_process(not on)
	if on:
		_frozen_sprites.clear()
		_frozen_pulses.clear()
		_freeze_backdrop_descendants(self)
	else:
		for spr_v in _frozen_sprites:
			if spr_v is AnimatedSprite2D and is_instance_valid(spr_v):
				var spr: AnimatedSprite2D = spr_v
				if spr.sprite_frames != null and spr.animation != "":
					spr.play(spr.animation)
		_frozen_sprites.clear()
		for tw_v in _frozen_pulses:
			if tw_v is Tween and is_instance_valid(tw_v) and (tw_v as Tween).is_valid():
				(tw_v as Tween).play()
		_frozen_pulses.clear()
		## Interior loops that were paused mid-play.
		if visible and _fire != null and is_instance_valid(_fire) and _fire.sprite_frames and not _fire.is_playing():
			_fire.play("burn")
		if visible and _lantern != null and is_instance_valid(_lantern) and _lantern.sprite_frames and not _lantern.is_playing():
			_lantern.play("swing")
		if visible and _smoke != null and is_instance_valid(_smoke) and _smoke.sprite_frames and not _smoke.is_playing():
			_smoke.play("puff")


func map_backdrop_frozen() -> bool:
	return _map_backdrop_frozen


func _freeze_backdrop_descendants(n: Node) -> void:
	if n is AnimatedSprite2D:
		var spr: AnimatedSprite2D = n
		if spr.is_playing():
			_frozen_sprites.append(spr)
			spr.pause()
	## Radio / hotspot idle pulses keep stepping under the map scrim otherwise.
	if n.get("_pulse") != null:
		var pulse: Variant = n.get("_pulse")
		if pulse is Tween and is_instance_valid(pulse) and (pulse as Tween).is_valid():
			(pulse as Tween).pause()
			_frozen_pulses.append(pulse)
	if n.get("_prompt_tw") != null:
		var ptw: Variant = n.get("_prompt_tw")
		if ptw is Tween and is_instance_valid(ptw) and (ptw as Tween).is_valid():
			(ptw as Tween).pause()
			_frozen_pulses.append(ptw)
	for c in n.get_children():
		_freeze_backdrop_descendants(c)


func play_homecoming(kind: String, new_ids: Array, held_ids: Array) -> void:
	_homecoming_kind = kind
	_new_ids = new_ids.duplicate()
	_held_ids = held_ids.duplicate()
	open_cabin(items_by_id, tex_by_item, buckets_open, true, kind, new_ids, held_ids)


## Call before swipe_ids on the Push-block path so a deferred bank cannot stamp a piece.
func begin_push_block_bank() -> void:
	_bank_from_push_block = true


func play_intro(is_replay: bool = false) -> void:
	visible = true
	_menu_on = true
	_arriving = false
	_ext_root.visible = false
	_beat = "intro"
	## Brand New opens the cabin menu before this. That menu must not leave Nib's welcome on the panels.
	if _dialog and _dialog.has_method("dismiss"):
		_dialog.dismiss()
	_story_seq += 1
	var seq: int = _story_seq
	if is_replay:
		## Replay shows the cabin under the full p1–p5 cutscene (no road frame).
		_int_root.visible = true
		if not is_room_unlocked("study"):
			_grant_all_rooms()
		_snap_to("study")
		_start_interior_loops()
		if sfx and sfx.has_method("set_combat_music"):
			sfx.set_combat_music(false)
		_play_station()
	else:
		## CA-A: Brand New keeps cabin chrome + cabin music off until post-tutorial
		## arrive (intro_p5). Cutscene / road frame paint on solid black only.
		_hide_cabin_under_road()
		_snap_to("main")
	if _cutscene:
		## First-run: p1–p3 only. Road frame owns approach (p4/A1) → ambush → overlay.
		## Replay keeps full p1–p5 including arrive.
		_cutscene.play("intro", {"replay": is_replay, "road_frame": not is_replay})
		_sync_playtest_fab()
		await _cutscene.finished
		_sync_playtest_fab()
	if seq != _story_seq or not visible:
		return
	if is_replay:
		_beat = "idle"
		_play_station()
		_snap_to("study")
		_refresh_rooms()
		return
	## Road solid-black cover, then drop the intro cutscene hold-black.
	if _road_frame != null and _road_frame.has_method("arm_cover"):
		_road_frame.arm_cover()
	if _cutscene:
		_cutscene.visible = false
	intro_seen = true
	_save()
	if not tutorial_done and not tutorial_declined:
		await _play_road_frame(seq)
		return
	show_menu("main")


func _play_road_frame(seq: int) -> void:
	## A1 approach → A2 ambush → O1 Yes/Skip. No Nib portrait/VO before the choice.
	## Cabin scene stays hidden; combat bed starts on ambush; cabin theme only on arrive.
	if _road_frame == null:
		show_menu("main")
		return
	_hide_cabin_under_road()
	_beat = "road"
	_sync_playtest_fab()
	var yes: bool = await _road_frame.play_and_ask()
	_sync_playtest_fab()
	if seq != _story_seq or not visible:
		if _road_frame and _road_frame.has_method("abort"):
			_road_frame.abort()
		return
	if yes:
		_beat = "idle"
		## Emit first so main._start_tutorial can hide_for_run under the black cover.
		tutorial_wanted.emit()
		if _road_frame and _road_frame.has_method("abort"):
			_road_frame.abort()
		return
	## Skip: declined → main runs reveal → arrive splash → free cabin.
	tutorial_declined = true
	_save()
	_beat = "idle"
	road_skip_wanted.emit()
	## Skip path immediately hide_for_run; drop cover after that signal returns.
	if _road_frame and _road_frame.has_method("abort"):
		_road_frame.abort()


func silence_for_road() -> void:
	## Public hook for road_frame: drop cabin/station ambience without showing rooms.
	_silence_cabin()


func _hide_cabin_under_road() -> void:
	## Exterior + interior off so approach/ambush/overlay never z-fight cabin art.
	if _ext_root:
		_ext_root.visible = false
	if _int_root:
		_int_root.visible = false
	_silence_cabin()
	## Do not start station / cabin music here — arrive splash owns music_cabin.


func play_arrive_splash() -> void:
	## B55 arrive: full-screen cabin_exterior + closed door/glows + Sprout/Nib at the door.
	## Caption uses intro.p5_nib on the cutscene dialog band (not the old framed intro_p5).
	## Cabin theme may already be started by main._road_finish_to_cabin before this.
	if _cutscene == null:
		return
	_beat = "arrive"
	## Exterior cast is armed by cutscene_player when the live_exterior panel opens.
	_cutscene.play("arrive", {})
	_sync_playtest_fab()
	await _cutscene.finished
	_sync_playtest_fab()
	set_arrive_splash_exterior(false)
	_beat = "idle"


## Top of a 32-tall figure whose feet rest on the doorstep stone.
const DOORSTEP_Y := 171


## Cutscene arrive / replay p5: show live exterior under the caption band. Door is not clickable.
func set_arrive_splash_exterior(on: bool) -> void:
	visible = true
	_menu_on = true
	if not on:
		_arrive_side_idle = false
		if _arrive_nib != null and is_instance_valid(_arrive_nib):
			_arrive_nib.visible = false
		if _hero != null and is_instance_valid(_hero):
			_hero.visible = false
		if _door_hit != null:
			_door_hit.disabled = false
		return
	if _int_root:
		_int_root.visible = false
	if _ext_root == null:
		return
	_ext_root.visible = true
	_ext_root.position = Vector2.ZERO
	if _door != null:
		_door.texture = _home("cabin_door_closed")
	_door_glow_open = false
	if _door_hit != null:
		_door_hit.disabled = true
	if _lantern != null and is_instance_valid(_lantern) and _lantern.sprite_frames:
		_lantern.play("swing")
	if _smoke != null and is_instance_valid(_smoke) and _smoke.sprite_frames:
		_smoke.play("puff")
	_host_hero(_ext_root)
	_hero.z_index = 6
	_hero.flip_h = false
	_hero.visible = true
	## The chair's rock would swap Sprout back to the sitting picture out here.
	_stop_rock()
	## Side-profile Sprout faces right toward Nib (Wave 2 Priority 2 idle loop).
	_place_hero(Vector2(225, DOORSTEP_Y))
	_arrive_side_idle = true
	_arrive_side_i = 0
	_set_hero_frame("hero_side_idle", 0)
	_tick_arrive_side_idle()
	_ensure_arrive_nib()
	_arrive_nib.visible = true
	_arrive_nib.z_index = 6
	_arrive_nib.scale = Vector2.ONE
	_arrive_nib.position = _pt(270, DOORSTEP_Y)
	if _arrive_nib.sprite_frames and _arrive_nib.sprite_frames.has_animation("idle"):
		_arrive_nib.play("idle")


func _ensure_arrive_nib() -> void:
	if _arrive_nib != null and is_instance_valid(_arrive_nib):
		if _arrive_nib.get_parent() != _ext_root and _ext_root != null:
			var p: Node = _arrive_nib.get_parent()
			if p:
				p.remove_child(_arrive_nib)
			_ext_root.add_child(_arrive_nib)
		return
	_arrive_nib = AnimatedSprite2D.new()
	_arrive_nib.name = "ArriveNib"
	_arrive_nib.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arrive_nib.centered = false
	_arrive_nib.z_index = 6
	_arrive_nib.visible = false
	var sf := SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 1.0)
	sf.set_animation_loop("idle", true)
	for stem in ["nib/nib_idle_f0.png", "nib/nib_idle_f1.png"]:
		var tex: Texture2D = _home(stem)
		if tex == null:
			tex = KIT.load_tex(stem)
		if tex:
			sf.add_frame("idle", tex)
	_arrive_nib.sprite_frames = sf
	if _ext_root:
		_ext_root.add_child(_arrive_nib)


func play_key_ring() -> void:
	if key_ring_seen:
		return
	_key_ring_gen += 1
	var gen: int = _key_ring_gen
	## Bind cabin session for nested motion/dialog waits in this keyring run.
	_begin_cabin_session()
	## Keys / unveil starts with no leftover board pointer from first-return hover.
	clear_nib_pointer()
	visible = true
	_menu_on = true
	_ext_root.visible = false
	_int_root.visible = true
	_beat = "keyring"
	_room_busy = true
	_snap_to("main")
	_start_interior_loops()
	## Visible Nib must unlock the rooms — never an invisible key-runner.
	nib_in_hall = false
	var main_room = _rooms.get("main")
	var nib = main_room.nib if main_room else null
	if nib != null:
		nib.visible = true
		if nib.sprite_frames:
			nib.play("gasp")
	KIT.cue(sfx, &"speech.nib_gasp")
	await _wait(0.5)
	if _key_ring_aborted(gen):
		return
	if nib and nib.sprite_frames:
		nib.play("walk")
	if not await _move_nib_x(108.0, 0.6, gen):
		return
	if not await _move_nib_x(204.0, 0.6, gen):
		return
	if nib and nib.sprite_frames:
		nib.play("idle")
	if _cutscene:
		_cutscene.play("keyring")
		await _cutscene.finished
	if _key_ring_aborted(gen):
		return
	var ring: AnimatedSprite2D = KIT.anim_sprite(
		["props/key_ring_f0.png", "props/key_ring_f1.png", "props/key_ring_f2.png"],
		"k", 1000.0 / 120.0, true, Vector2(14, 8)
	)
	ring.name = "KeyRingHold"
	ring.z_index = 6
	if nib:
		nib.add_child(ring)
		if ring.sprite_frames:
			ring.play("k")
	KIT.cue(sfx, &"cabin.key_jingle")
	if nib and nib.sprite_frames:
		nib.play("walk")
	## LeftDoor is at native x=6 (study / rest of house). Hall SideDoor stays on the
	## right and is already unlocked — walk LEFT from the mantle (204), not right to 340.
	## 68 mirrors the old 204→340 distance and stands ~30px past LeftDoor's right edge.
	if not await _move_nib_x(68.0, 1.0, gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if nib and nib.sprite_frames:
		nib.play("idle")
	## Nathan lock 2026-11-14: hall/trophy is already open. Visible Nib unlocks the
	## other rooms only (study → workshop → loft). Never an invisible key-runner.
	## Nested helpers own gen checks before post-await side effects.
	_ensure_hall_unlocked()
	if nib != null:
		nib.visible = true
	if not await _unlock_spot("main", "LeftDoor", "study", "", false, gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _pan_unlocked("study", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _say_key("keyring.door.study", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _unlock_spot("study", "SideDoor", "workshop", "", false, gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _pan_unlocked("workshop", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _say_key("keyring.door.workshop", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _unlock_spot("workshop", "Ladder", "loft", "", true, gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _pan_unlocked("loft", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _say_key("keyring.door.loft", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _pan_unlocked("main", gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if not await _move_nib_x(204.0, 0.6, gen):
		if is_instance_valid(ring):
			ring.queue_free()
		return
	if is_instance_valid(ring):
		ring.queue_free()
	if nib:
		nib.flip_h = false
		if nib.sprite_frames:
			nib.play("idle")
	if _dialog:
		_dialog.say(["keyring.done"])
		await _dialog.finished
	## Finalizer: stale generation must not clear B's lock or stamp key_ring_seen.
	if gen != _key_ring_gen:
		return
	key_ring_seen = true
	_save()
	## Stay in the entryway for the map-pointer beat. Relocate to the hall after.
	if gen != _key_ring_gen:
		return
	_room_busy = false
	_beat = "idle"
	_save()
	for r in _rooms.values():
		if r.has_method("request_bg"):
			r.request_bg()
			r.ensure_bg()
	_refresh_rooms()
	_apply_gate()


func _key_ring_owns(gen: int) -> bool:
	return gen == _key_ring_gen


## True when this key-ring coroutine must stop.
## Gen mismatch = stale resume after hide/show_menu/newer play_key_ring — no lock clears.
## Matching gen + hidden = release only this sequence's room_busy.
func _key_ring_aborted(gen: int) -> bool:
	if not _key_ring_owns(gen):
		return true
	if visible:
		return false
	_room_busy = false
	if _beat == "keyring":
		_beat = "idle"
	return true


func _begin_cabin_session() -> int:
	_cabin_session += 1
	return _cabin_session


func _owns_cabin_session(session: int) -> bool:
	return session == _cabin_session


func _kill_cabin_motion() -> void:
	## Killed Tweens stay alive as RefCounted; use is_valid(), not only is_instance_valid.
	if _cabin_motion != null and is_instance_valid(_cabin_motion) and _cabin_motion.is_valid():
		_cabin_motion.kill()
	_cabin_motion = null


func _nested_mark(helper: String, outcome: String, owner_gen: int) -> void:
	_nested_last_helper = helper
	_nested_last_outcome = outcome
	_nested_last_owner_gen = owner_gen
	_nested_phase = ""


func _tween_still_active(tw: Tween) -> bool:
	return tw != null and is_instance_valid(tw) and tw.is_valid()


## Await cabin motion with required session ownership.
## Uses Tween.is_valid() so a killed RefCounted tween cannot poll forever.
## Never clears _cabin_motion / locks belonging to a newer session.
func _await_cabin_tween(tw: Tween, session: int) -> bool:
	if tw == null:
		return false
	var done: Array = [false]
	if _tween_still_active(tw):
		tw.finished.connect(func() -> void:
			done[0] = true
		, CONNECT_ONE_SHOT)
	while _tween_still_active(tw) and not bool(done[0]):
		if not _owns_cabin_session(session):
			## Lost ownership: kill only if this tween is still the tracked owner.
			if _cabin_motion == tw:
				if _tween_still_active(tw):
					tw.kill()
				_cabin_motion = null
			return false
		await get_tree().create_timer(0.02, true, true, true).timeout
	## Tween finished or became invalid (killed). Clear pointer only if we still own it.
	if _cabin_motion == tw:
		_cabin_motion = null
	if not _owns_cabin_session(session):
		return false
	if not bool(done[0]):
		## Killed / cancelled without finished — do not treat as success.
		return false
	return is_inside_tree()


## Bounded dialog wait: exits when session/keyring ownership is lost so a canceled
## say cannot hang forever on dialog.finished.
func _await_dialog_owned(session: int, owner_gen: int = -1) -> bool:
	if _dialog == null:
		return _owns_cabin_session(session) and (owner_gen < 0 or _key_ring_owns(owner_gen))
	while _dialog.is_open():
		if not _owns_cabin_session(session):
			return false
		if owner_gen >= 0 and not _key_ring_owns(owner_gen):
			return false
		await get_tree().create_timer(0.02, true, true, true).timeout
	return _owns_cabin_session(session) and (owner_gen < 0 or _key_ring_owns(owner_gen))


func play_ending() -> void:
	if ending_seen:
		return
	visible = true
	_menu_on = true
	_ext_root.visible = false
	_int_root.visible = true
	_beat = "ending"
	_story_seq += 1
	var seq: int = _story_seq
	_snap_to("main")
	_start_interior_loops()
	if _cutscene:
		_cutscene.play("ending")
		_sync_playtest_fab()
		await _cutscene.finished
		_sync_playtest_fab()
	if seq != _story_seq or not visible:
		return
	ending_seen = true
	_save()
	show_menu("main")
	await _play_cheer()
	if seq != _story_seq:
		return
	if _dialog:
		_dialog.say([], ["ending.continue"])
		await _dialog.finished
	if seq != _story_seq:
		return
	_play_station()
	_beat = "idle"
	await _wait(0.6)
	if seq != _story_seq:
		return
	if not drawer_hint_said:
		KIT.cue(sfx, &"cabin.drawer_unlatch")
		if _dialog:
			_dialog.say(["drawer.hint"])
			await _dialog.finished
		drawer_hint_said = true
		_save()
		_refresh_rooms()
	_apply_gate()


## Slice 10: Tithe Lantern true ending — reuse ending frames with a dark tint.
## Click / Space skips. Does not set ending_seen (collection ending stays separate).
func play_tithe_throw_ending() -> void:
	visible = true
	_menu_on = true
	_ext_root.visible = false
	_int_root.visible = true
	_beat = "tithe_throw"
	_story_seq += 1
	var seq: int = _story_seq
	_snap_to("main")
	_start_interior_loops()
	_release_cabin_tree_pause()
	if _cutscene:
		_cutscene.play("tithe_throw")
		_sync_playtest_fab()
		await _cutscene.finished
		_sync_playtest_fab()
	elif _dialog:
		var keys: Array = [
			"nib.ending.tithe.1",
			"nib.ending.tithe.2",
			"nib.ending.tithe.3",
			"nib.ending.tithe.4",
		]
		var fb := {
			"nib.ending.tithe.1": "I threw the lantern like a fetch toy.",
			"nib.ending.tithe.2": "The thing in the dark chased it — gleeful, like a landlord collecting rent.",
			"nib.ending.tithe.3": "My luck and loot? That was the deal. It always wanted the light back.",
			"nib.ending.tithe.4": "You carried it the whole way. I am sorry. And grateful.",
		}
		_dialog.say(keys, [], {}, fb)
		await _dialog.finished
	if seq != _story_seq:
		return
	_beat = "idle"
	_play_station()
	_apply_gate()


func _sync_progress_doors() -> void:
	var hauls: int = int(counters.get("hauls", 0))
	if not key_ring_seen and hauls < 1:
		return
	var changed := false
	for id in ROOM_ORDER:
		if not rooms_unlocked.has(id):
			rooms_unlocked.append(id)
			changed = true
	if changed:
		_save()
		_refresh_rooms()


func _grant_all_rooms() -> void:
	for id in ROOM_ORDER:
		if not rooms_unlocked.has(id):
			rooms_unlocked.append(id)
	key_ring_seen = true
	_save()
	_refresh_rooms()
	for r in _rooms.values():
		if r.has_method("request_bg"):
			r.request_bg()
			r.ensure_bg()


func close_cabin() -> void:
	item_unhovered.emit()
	_silence_cabin()
	if sfx and sfx.has_method("play_event"):
		sfx.play_event(&"cabin.close")
	visible = false
	closed.emit()


func _silence_cabin() -> void:
	if _radio and _radio.has_method("stop_static"):
		_radio.stop_static()
	if _radio:
		_radio.visible = false
	_overlay_name = ""
	## Stop the rocking loop itself — pausing the sprite alone left _tick_rock
	## firing cabin.rock during the road "tutorial with Nib" prompt (B1-21).
	_stop_rock()
	if sfx and sfx.has_method("stop_cue_voices"):
		sfx.stop_cue_voices(&"cabin.rock")
	if sfx and sfx.has_method("loop_stop_all"):
		sfx.loop_stop_all(0.8)


func _home(name: String) -> Texture2D:
	if art and art.has_method("home_tex"):
		var t: Texture2D = art.home_tex(name)
		if t:
			return t
	return KIT.load_tex(name)


func _px(n: float) -> float:
	return n * PX


func _pt(x: float, y: float) -> Vector2:
	return Vector2(x, y) * PX


func _wait(sec: float, ignore_skip: bool = false) -> void:
	if sec <= 0.0:
		return
	var left: float = sec
	while left > 0.0:
		if not ignore_skip and _arriving and _arrive_skip != 0:
			return
		var step: float = minf(left, 0.04)
		await get_tree().create_timer(step, true, true, true).timeout
		left -= step


func _make_arrive_tween() -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.pause()
	_arrive_motion = tw
	return tw


func _await_arrive_tween(tw: Tween) -> void:
	if tw == null or not is_instance_valid(tw):
		return
	if _arrive_skip != 0:
		tw.kill()
		if _arrive_motion == tw:
			_arrive_motion = null
		return
	var done: Array = [false]
	tw.finished.connect(func() -> void:
		done[0] = true
	, CONNECT_ONE_SHOT)
	tw.play()
	while is_instance_valid(tw) and not bool(done[0]):
		if _arrive_skip != 0:
			tw.kill()
			break
		await get_tree().create_timer(0.02, true, true, true).timeout
	if _arrive_motion == tw:
		_arrive_motion = null


func _build() -> void:
	_ext_root = Control.new()
	_ext_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ext_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ext_root)
	_ext_bg = _full_bg(_ext_root)
	_window_glow = _overlay(_ext_root, "window_glow", 170, 208)
	_door_glow = _overlay(_ext_root, "door_glow", 216, 201)
	_lantern_glow = _overlay(_ext_root, "lantern_glow", 288, 133)
	_glows = [
		_glow_d(_window_glow, 0.85, 1.0, 2.5, 4.0, 0.04, 0.08, 0.12),
		_glow_d(_door_glow, 0.82, 1.0, 2.5, 4.0, 0.04, 0.08, 0.12),
		_glow_d(_lantern_glow, 0.75, 1.0, 0.8, 1.6, 0.06, 0.07, 0.11),
	]
	_glows[1]["lag"] = _rng.randf_range(0.2, 0.4)
	_glows[1]["follow"] = 0
	_smoke = AnimatedSprite2D.new()
	_smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_smoke.centered = false
	_smoke.position = _pt(290, 0)
	_ext_root.add_child(_smoke)
	_cat = TextureRect.new()
	_cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cat.stretch_mode = TextureRect.STRETCH_KEEP
	_cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cat.position = _pt(202, 64)
	_cat.size = Vector2(64, 60)
	_ext_root.add_child(_cat)
	_door = TextureRect.new()
	_door.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_door.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_door.stretch_mode = TextureRect.STRETCH_KEEP
	_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door.position = _pt(236, 134)
	_door.size = _pt(52, 66)
	_ext_root.add_child(_door)
	_lantern = AnimatedSprite2D.new()
	_lantern.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lantern.centered = false
	_lantern.position = _pt(297, 139)
	_ext_root.add_child(_lantern)
	_hero = Sprite2D.new()
	_hero.name = "Hero"
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.centered = false
	_hero.visible = false
	_hero.z_index = 1
	_ext_root.add_child(_hero)
	_door_hit = Button.new()
	_door_hit.text = ""
	_door_hit.flat = true
	_door_hit.position = _pt(232, 126)
	_door_hit.size = _pt(60, 74)
	_door_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_door_hit.z_index = 8
	_door_hit.pressed.connect(_on_door)
	_ext_root.add_child(_door_hit)
	_clear_button(_door_hit)

	_rooms_clip = Control.new()
	_rooms_clip.name = "RoomsClip"
	_rooms_clip.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_rooms_clip.position = Vector2.ZERO
	_rooms_clip.size = Vector2(ROOM_W, ROOM_H)
	_rooms_clip.clip_contents = true
	_rooms_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_rooms_clip.visible = false
	add_child(_rooms_clip)
	_int_root = _rooms_clip
	_rooms_host = Control.new()
	_rooms_host.name = "RoomsHost"
	_rooms_host.position = Vector2.ZERO
	_rooms_host.size = Vector2(ROOM_W, ROOM_H) * ROOM_GRID_SIZE
	_rooms_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rooms_clip.add_child(_rooms_host)
	_build_rooms()
	_build_chrome()
	_build_overlays()
	_fade = ColorRect.new()
	_fade.name = "CabinRoomFade"
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	_fade.z_index = 20
	add_child(_fade)
	_ensure_fade()
	_apply_art()


## Named full-screen wipe for BoardSequences portal/shortcut fades. Reused forever.
func _ensure_fade() -> ColorRect:
	var wipe = get_node_or_null("BoardFadeWipe")
	if wipe is ColorRect:
		var existing := wipe as ColorRect
		existing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return existing
	wipe = ColorRect.new()
	wipe.name = "BoardFadeWipe"
	wipe.color = Color("0B0706")
	wipe.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe.z_index = 200
	wipe.visible = false
	wipe.modulate.a = 0.0
	add_child(wipe)
	return wipe as ColorRect


## After limp-home / portal: never leave a full-screen wipe eating clicks or the view.
func _clear_stuck_cabin_fades() -> void:
	if _fade != null and is_instance_valid(_fade):
		_fade.color = Color(0, 0, 0, 0)
		_fade.visible = false
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wipe := _ensure_fade()
	wipe.modulate.a = 0.0
	wipe.visible = false
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in get_children():
		if child is ColorRect and child != _fade and child != wipe:
			var cr := child as ColorRect
			if cr.z_index >= 100 and cr.modulate.a > 0.05:
				cr.modulate.a = 0.0
				cr.visible = false
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Matching unpause for main.gd's get_tree().paused = true on cabin open.
	_release_cabin_tree_pause()


## Player has control in the cabin — SceneTree must not stay paused (QA P07 / return-flow).
func _release_cabin_tree_pause() -> void:
	if not is_inside_tree():
		return
	get_tree().paused = false


## Idle cabin must never sit with SceneTree.paused (defeat / limp / homecoming).
## Call after any path that can leave the player in control; also polled in _process.
func _guard_cabin_idle_unpaused() -> void:
	if not visible or not is_inside_tree():
		return
	## Still mid arrive / keyring / bank / dialog / overlay — pause may be intentional.
	if _arriving or _bank_busy or _homecoming_bank_staging or _room_busy or _pan_busy:
		return
	if _beat != "idle" and _beat != "" and _beat != "rock":
		return
	if _dialog != null and _dialog.has_method("is_open") and _dialog.is_open():
		return
	if _overlay_name != "":
		return
	if _cutscene != null and _cutscene.is_playing():
		return
	if get_tree().paused:
		_release_cabin_tree_pause()


## Drop trophy parchment / hover chrome when leaving the hall (or starting a new beat).
func _clear_trophy_popups() -> void:
	if _trophy_board != null and is_instance_valid(_trophy_board):
		if _trophy_board.has_method("hide_item_tag"):
			_trophy_board.hide_item_tag()
	hide_hover_tag()


func ensure_nib_pointer() -> Control:
	var existing = get_node_or_null("NibPointer")
	if existing != null:
		return existing
	var ptr = load("res://scripts/cabin/nib_pointer.gd").new()
	## Above the talk bar so the hand is never drawn under the panel.
	ptr.z_index = 220
	ptr.z_as_relative = false
	add_child(ptr)
	_wire_nib_pointer_lifecycle()
	return ptr


## Pointer + ring belong to one dialogue line in the current room.
## Clear on line advance / close (dialog signals) and on room / relocate / wipe.
func _wire_nib_pointer_lifecycle() -> void:
	if _dialog == null:
		return
	if _dialog.has_signal("line_changed") and not _dialog.line_changed.is_connected(_on_dialog_line_changed_clear_pointer):
		_dialog.line_changed.connect(_on_dialog_line_changed_clear_pointer)
	if _dialog.has_signal("closed") and not _dialog.closed.is_connected(_on_dialog_closed_clear_pointer):
		_dialog.closed.connect(_on_dialog_closed_clear_pointer)


func _on_dialog_line_changed_clear_pointer(_line_index: int) -> void:
	clear_nib_pointer()


func _on_dialog_closed_clear_pointer() -> void:
	clear_nib_pointer()


func show_nib_pointer_at(target: Control) -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		clear_nib_pointer()
		return
	## Layout must be real — a size read right after add_child does not count.
	if not target.is_inside_tree():
		clear_nib_pointer()
		return
	var target_rect: Rect2 = target.get_global_rect()
	if target_rect.size.x < 2.0 or target_rect.size.y < 2.0:
		## One deferred retry after the next layout pass; never park a stale hand.
		if not target.has_meta("_nib_ptr_retry"):
			target.set_meta("_nib_ptr_retry", true)
			call_deferred("show_nib_pointer_at", target)
		else:
			target.remove_meta("_nib_ptr_retry")
			clear_nib_pointer()
		return
	if target.has_meta("_nib_ptr_retry"):
		target.remove_meta("_nib_ptr_retry")
	## Off-page / other-room targets: hide rather than point at a ghost.
	var view := get_viewport_rect() if is_inside_tree() else Rect2(Vector2.ZERO, Vector2(1680, 1040))
	if not view.intersects(target_rect):
		clear_nib_pointer()
		return
	## Dock the talk bar clear of the target before reading the arrow origin.
	if _dialog != null and _dialog.has_method("set_pointer_avoid"):
		_dialog.set_pointer_avoid(target_rect)
	var ptr = ensure_nib_pointer()
	var dialog_r := _nib_dialog_rect()
	if ptr.has_method("set_dialog_rect"):
		ptr.set_dialog_rect(dialog_r)
	var from := Vector2(840, 900)
	var centre: Vector2 = target_rect.get_center()
	if _dialog != null and _dialog.has_method("talk_bar_anchor_toward"):
		from = _dialog.talk_bar_anchor_toward(centre)
	elif _dialog != null and _dialog.has_method("talk_bar_anchor"):
		from = _dialog.talk_bar_anchor()
	elif dialog_r.size.x > 8.0:
		from = dialog_r.position + Vector2(dialog_r.size.x * 0.55, 8.0)
	if ptr.has_method("point_at"):
		ptr.point_at(from, target)


func _nib_dialog_rect() -> Rect2:
	if _dialog == null:
		return Rect2()
	var box = _dialog.get("_box")
	if box is Control and (box as Control).visible:
		return (box as Control).get_global_rect()
	if _dialog is Control and (_dialog as Control).visible:
		return (_dialog as Control).get_global_rect()
	return Rect2()


## Dialog finished laying out — refresh an active pointer so the hand is not under the bar.
func refresh_nib_pointer_after_dialog() -> void:
	var ptr = get_node_or_null("NibPointer")
	if ptr == null or not ptr.get("_active"):
		return
	var dialog_r := _nib_dialog_rect()
	if ptr.has_method("refresh_after_dialog_layout"):
		ptr.refresh_after_dialog_layout(dialog_r)


func clear_nib_pointer() -> void:
	var ptr = get_node_or_null("NibPointer")
	if ptr != null and ptr.has_method("clear"):
		ptr.clear()
	if _dialog != null and _dialog.has_method("clear_pointer_avoid"):
		_dialog.clear_pointer_avoid()


func is_nib_pointer_visible() -> bool:
	var ptr = get_node_or_null("NibPointer")
	if ptr == null:
		return false
	if ptr.get("_active") == true:
		return true
	return bool(ptr.visible)


func _full_bg(host: Control) -> TextureRect:
	var bg := TextureRect.new()
	bg.name = "bg"
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bg)
	return bg


func _overlay(host: Control, stem: String, x: float, y: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = _pt(x, y)
	tr.texture = _home(stem)
	if tr.texture:
		tr.size = tr.texture.get_size()
	host.add_child(tr)
	return tr


func _glow_d(node: TextureRect, min_a: float, max_a: float, pmin: float, pmax: float, namp: float, ndmin: float, ndmax: float) -> Dictionary:
	return {
		"node": node,
		"min": min_a,
		"max": max_a,
		"pmin": pmin,
		"pmax": pmax,
		"namp": namp,
		"ndmin": ndmin,
		"ndmax": ndmax,
		"t": _rng.randf() * 10.0,
		"period": _rng.randf_range(pmin, pmax),
		"noise": 0.0,
		"nt": 0.0,
		"nevery": _rng.randf_range(ndmin, ndmax),
		"lag": 0.0,
		"follow": -1,
		"a": (min_a + max_a) * 0.5,
	}


func _clear_button(b: Button) -> void:
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	b.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	b.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))


func _apply_art() -> void:
	_ext_bg.texture = _home("cabin_exterior")
	if _int_bg:
		_int_bg.texture = _home("cabin_interior")
	_door.texture = _home("cabin_door_closed")
	_window_glow.texture = _home("window_glow")
	_door_glow.texture = _home("door_glow")
	_lantern_glow.texture = _home("lantern_glow")
	if _fire_glow:
		_fire_glow.texture = _home("rooms/room_main_fire_glow.png")
	_lantern.sprite_frames = _frames("swing", ["lantern_swing_f0", "lantern_swing_f1", "lantern_swing_f2", "lantern_swing_f1"], 5.0, true)
	_smoke.sprite_frames = _frames("puff", ["smoke_puff_f0", "smoke_puff_f1", "smoke_puff_f2"], 1000.0 / 260.0, true)
	if _fire:
		_fire.sprite_frames = _frames("burn", ["fire_f0", "fire_f1", "fire_f2"], 1000.0 / 150.0, true)
	if _rock:
		_rock.sprite_frames = _frames("rock", ["hero_rock_f1", "hero_rock_f2", "hero_rock_f3", "hero_rock_f0"], 4.0, true)
	if _chair_empty:
		_chair_empty.texture = _home("chair_empty")
	_cat.texture = _home("cat_idle_f0")
	if _sack:
		_sack.texture = _home("loot_sack_dropped")


func _frames(anim: String, stems: Array, fps: float, loop: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for stem in stems:
		var tex: Texture2D = _home(str(stem))
		if tex:
			sf.add_frame(anim, tex)
	return sf


func _show_exterior() -> void:
	item_unhovered.emit()
	_ext_root.visible = true
	_int_root.visible = false
	_door_hit.disabled = false
	_door.texture = _home("cabin_door_closed")
	_door_glow_open = false
	## Always plant at x=0. The old +280 pan wiped the exterior in from the right
	## under the climb reveal and showed old Sprout parked in the void.
	_ext_root.position = Vector2.ZERO
	_host_hero(_ext_root)
	_hero.flip_h = false
	_hero.visible = false
	_stop_rock()
	_hide_arrive_dev_chrome()
	if _lantern.sprite_frames:
		_lantern.play("swing")
	if _smoke.sprite_frames:
		_smoke.play("puff")
	_cat_state = "hold"
	_cat_t = 0.0
	_cat_hold = _rng.randf_range(2.0, 6.0)


## Developer Test / Play Latest strip must stay off during climb→exterior walk-in.
## Also never show inside cabin / hall / Rope Exit / return flow (title owns those buttons).
func _hide_arrive_dev_chrome() -> void:
	hide_cabin_dev_strip()


func _restore_arrive_dev_chrome() -> void:
	## Intentionally never restores. Strip is title/dev-menu only.
	hide_cabin_dev_strip()


func hide_cabin_dev_strip() -> void:
	if _editor_strip != null and is_instance_valid(_editor_strip):
		_editor_strip.visible = false


func _host_hero(host: Control) -> void:
	var p: Node = _hero.get_parent()
	if p == host:
		return
	if p:
		p.remove_child(_hero)
	host.add_child(_hero)


func _place_hero(origin: Vector2) -> void:
	var x: float = origin.x
	if _hero.flip_h:
		x += 32.0
	_hero.position = _pt(x, origin.y)


func _arrive_alive(gen: int) -> bool:
	return visible and gen == _arrive_gen


## True when this arrive coroutine must stop.
## Gen mismatch = stale resume after a newer open_cabin / show_menu / hide_for_run.
## Stale coroutines must NOT clear locks owned by the newer generation.
func _arrive_aborted(gen: int) -> bool:
	if gen != _arrive_gen:
		return true
	if visible:
		return false
	## This generation still owns the cabin but was hidden mid-await.
	_abort_cabin_interaction()
	return true


## scheduled_gen is captured when open_cabin arms the 0.02s timer. Reject stale
## callbacks before any mutation so A→hide→B within that window cannot run as B.
func _play_arrive(scheduled_gen: int = -1) -> void:
	var gen: int = scheduled_gen if scheduled_gen >= 0 else _arrive_gen
	if gen != _arrive_gen:
		_arrive_last_outcome = "reject"
		_arrive_last_gen = gen
		_arrive_reject_count += 1
		return
	if not visible:
		_arrive_last_outcome = "reject"
		_arrive_last_gen = gen
		_arrive_reject_count += 1
		return
	_arrive_last_outcome = "apply"
	_arrive_last_gen = gen
	_arrive_apply_count += 1
	_arriving = true
	_door_busy = false
	_door_hit.disabled = false
	_set_idle_hero_visible(false)
	if _rock:
		_rock.visible = false
	_hide_arrive_dev_chrome()
	## Empty exterior at x=0. No horizontal slide. Sprout stays hidden until walk.
	_beat = "hold"
	_host_hero(_ext_root)
	_hero.z_index = 1
	_hero.visible = false
	_hero.flip_h = false
	_set_wide_offset(false)
	_ext_root.position = Vector2.ZERO
	_place_hero(Vector2(-30, 218))
	if _homecoming_kind == "loss" and _arrive_skip == 0:
		_place_hero(Vector2(140, 218))
	if _arrive_skip == 0:
		_beat = "walk"
		_hero.visible = true
		_set_hero_frame(_walk_family(true), 0)
		await _walk_path()
		if _arrive_aborted(gen):
			return
	if _arrive_skip == 0:
		_place_hero(Vector2(242, 175))
		_set_hero_frame("hero_idle_blink", 0)
		_beat = "door"
		if sfx:
			sfx.play("door_open", -10.0)
		for stem in ["cabin_door_open_f0", "cabin_door_open_f1", "cabin_door_open_f2"]:
			var tex: Texture2D = _home(stem)
			if tex:
				_door.texture = tex
			await _wait(0.05)
			if _arrive_skip != 0:
				break
		_door_glow_open = true
		_beat = "enter"
		_hero.z_index = 2
		if _arrive_skip == 0:
			await _walk_hero(Vector2(242, 175), Vector2(248, 148), true, false)
			if _arrive_aborted(gen):
				return
	if _arrive_skip != 0 or _ext_root.visible:
		_beat = "fade"
		await _cut_arrive_to_interior()
		if _arrive_aborted(gen):
			return
		if _arrive_skip == 1:
			_arrive_skip = 0
	if _arrive_aborted(gen):
		return
	## Package C: exterior click fades straight into the trophy hall (or main for
	## key-ring / locked hall). Skip the old main-room sack/chair walk when landing
	## in the hall — Left from the board still pans to main.
	_arriving = false
	_door_busy = false
	_door_hit.disabled = true
	_hero.visible = false
	_set_idle_hero_visible(false)
	_show_empty_chair(false)
	## Wave 2 Batch B: hall-first return used to leave Sprout invisible forever.
	## Re-arm the rock loop on the main-room chair even while Nib is in the hall.
	_start_rock()
	if _arrive_pending_name != "":
		var pending_n: String = _arrive_pending_name
		var pending_r: String = _arrive_pending_room
		_arrive_pending_name = ""
		_arrive_pending_room = ""
		_credit_homecoming_counters()
		_save()
		_beat = "idle"
		_play_station()
		_restore_arrive_dev_chrome()
		_clear_stuck_cabin_fades()
		_apply_gate()
		_release_cabin_tree_pause()
		arrive_settled.emit(str(_homecoming_kind))
		_on_hotspot(pending_n, pending_r)
		return
	var want_key_ring: bool = _credit_homecoming_counters()
	_beat = "idle"
	## First cabin visit (Brand New / show_menu) uses main + first speech separately.
	## Post-run arrive always lands in the trophy hall first (see _interior_arrive_room).
	if _first_speech_ready() and _current_room == "main":
		await _say_first_speech()
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
		await _point_map_after_first_speech()
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
	## Tutorial clear → cabin with zero bank credit. Teach once; never fake a haul.
	if _held_ids.is_empty() and _new_ids.is_empty() and tutorial_done and not tutorial_declined \
			and needs_lesson("tutorial_return") and _dialog != null:
		mark_lesson_said("tutorial_return")
		_dialog.say(["nib.lesson.tutorial_return"])
		await _dialog.finished
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
	var p: Vector2i = cabinet_progress()
	if p.y > 0 and _homecoming_kind != "loss":
		var pct: int = int(round(100.0 * float(p.x) / float(p.y)))
		for m in [25, 50, 75]:
			if pct >= m and not milestones_said.has(m):
				milestones_said.append(m)
				if _dialog:
					_dialog.say(["nib.milestone.%d" % m])
		if pct >= 100 and not ending_seen:
			_save()
			await play_ending()
			_release_cabin_tree_pause()
			arrive_settled.emit(str(_homecoming_kind))
			return
	## Nathan lock 2026-11-14: trophy explanations FIRST, then entryway key unlock.
	_ensure_hall_unlocked()
	if is_room_unlocked("hall"):
		if _current_room != "hall":
			_snap_to("hall")
			rebuild_board()
		await _stage_homecoming_bank()
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
	## After the trophy beat on the first return: visible Nib unlocks other rooms, then map.
	if want_key_ring:
		_save()
		## Back to the entryway for the key tour (hall already open — skip that door).
		if _current_room != "main":
			_clear_trophy_popups()
			await pan_to("main")
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
		await play_key_ring()
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
		await _point_map_continue_mission()
		if _arrive_aborted(gen):
			_release_cabin_tree_pause()
			return
	_save()
	_beat = "idle"
	_play_station()
	_restore_arrive_dev_chrome()
	_clear_stuck_cabin_fades()
	_apply_gate()
	## Limp-home / win return settled — player has control; tree must be unpaused.
	_release_cabin_tree_pause()
	arrive_settled.emit(str(_homecoming_kind))
	call_deferred("_maybe_play_tithe_ceremony")


func _place_sack(origin: Vector2) -> void:
	var x: float = origin.x
	if _sack.flip_h:
		x += 32.0
	_sack.position = _pt(x, origin.y)


func _walk_path() -> void:
	var p0 := Vector2(-14, 248)
	var p1 := Vector2(70, 250)
	var p2 := Vector2(170, 214)
	var p3 := Vector2(258, 205)
	var dist := 0.0
	var prev := p0
	for i in 33:
		var t: float = float(i) / 32.0
		var pt: Vector2 = _cubic(p0, p1, p2, p3, t)
		if i > 0:
			dist += prev.distance_to(pt)
		prev = pt
	var dur: float = maxf(0.8, dist / ARRIVE_WALK_SPEED)
	_hero.flip_h = false
	var tw := _make_arrive_tween()
	tw.set_trans(Tween.TRANS_LINEAR)
	tw.tween_method(func(t: float) -> void:
		var feet: Vector2 = _cubic(p0, p1, p2, p3, t)
		_place_hero(Vector2(feet.x - 16.0, feet.y - 30.0))
		var fi: int = int(t * dur * 8.0) % 4
		_foot(fi)
		_set_hero_frame(_walk_family(true), fi)
	, 0.0, 1.0, dur)
	await _await_arrive_tween(tw)
	if _arrive_skip == 0:
		_place_hero(Vector2(242, 175))


func _begin_walk(from: Vector2, to: Vector2, loot: bool, flipped: bool, dur: float) -> Tween:
	_hero.flip_h = flipped
	_place_hero(from)
	var tw := _make_arrive_tween()
	tw.set_trans(Tween.TRANS_LINEAR)
	tw.tween_method(func(t: float) -> void:
		_place_hero(from.lerp(to, t))
		var fi: int = int(t * dur * 8.0) % 4
		_foot(fi)
		_set_hero_frame(_walk_family(loot), fi)
	, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		_place_hero(to)
	)
	return tw


func _walk_hero(from: Vector2, to: Vector2, loot: bool, flipped: bool, dur: float = -1.0, speed: float = ARRIVE_WALK_SPEED) -> void:
	var dist: float = from.distance_to(to)
	if dur < 0.0:
		dur = maxf(0.25, dist / speed)
	var tw: Tween = _begin_walk(from, to, loot, flipped, dur)
	await _await_arrive_tween(tw)


func _play_drop() -> void:
	await _play_sack_dump()


func _play_sack_dump() -> void:
	_hero.flip_h = true
	_place_hero(Vector2(70, 205))
	_set_wide_offset(true)
	var durs := [0.12, 0.20, 0.26, 0.26, 0.30]
	for i in durs.size():
		_set_hero_frame("hero_sack_dump", i)
		if i == 2:
			_bump()
			_spawn_land_dust_ring(_hero.position + Vector2(16, 30) * PX if _hero else Vector2(70, 235) * PX)
			KIT.cue(sfx, &"cabin.hero_yip")
			await _spawn_sack_pops()
		await _wait(durs[i])
	_set_wide_offset(false)


func _play_sack_shake() -> void:
	_hero.flip_h = true
	_place_hero(Vector2(70, 205))
	_set_wide_offset(true)
	var durs := [0.12, 0.16, 0.16, 0.16, 0.40, 0.50]
	for i in durs.size():
		_set_hero_frame("hero_sack_shake", i)
		if i == 0:
			KIT.cue(sfx, &"cabin.sack")
		if i == 1:
			KIT.cue(sfx, &"cabin.sack_shake")
		if i == 2:
			_spawn_moth()
		if i == 4:
			KIT.cue(sfx, &"cabin.sack_empty")
			KIT.cue(sfx, &"sting.empty")
		if i == 5:
			KIT.cue(sfx, &"cabin.hero_sigh")
		await _wait(durs[i])
	_set_wide_offset(false)
	_spawn_limp_sack()


func _sit_into_chair(fast: bool = false) -> void:
	_kill_arrive_motion()
	_set_idle_hero_visible(false)
	_hero.visible = true
	_hero.z_index = 4
	await _play_sit(fast)
	_settle_arrive_chair()


func _play_sit(fast: bool = false) -> void:
	_show_empty_chair(false)
	_hero.flip_h = false
	_hero.z_index = 4
	_hero.visible = true
	_place_hero(Vector2(10, 205))
	var durs := [0.08, 0.06, 0.06, 0.10, 0.12] if fast else [0.15, 0.12, 0.11, 0.20, 0.25]
	_set_wide_offset(false)
	for i in durs.size():
		_set_hero_frame("hero_sit", i)
		if i == 3:
			_bump()
			if sfx and sfx.has_method("play_event"):
				sfx.play_event(&"cabin.sit")
		await _wait(durs[i], true)


func _foot(fi: int) -> void:
	if fi == _step_fi:
		return
	_step_fi = fi
	if sfx and sfx.has_method("play_event"):
		sfx.play_event(&"cabin.step")


func _hook_rock() -> void:
	if _rock == null or _rock.animation_looped.is_connected(_on_rock_loop):
		return
	_rock.animation_looped.connect(_on_rock_loop)


func _on_rock_loop() -> void:
	if not visible or _rock == null or not _rock.visible or not _rock.is_playing():
		return
	if sfx and sfx.has_method("play_event"):
		sfx.play_event(&"cabin.rock")


func _bump() -> void:
	## Dust always; damped offset unless reduce-motion.
	_spawn_dust_puff(_hero.position + Vector2(16, 30) * PX if _hero else Vector2(70, 235) * PX)
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		offset_top = 0.0
		offset_bottom = 0.0
		return
	offset_top = 0.0
	offset_bottom = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	## 0→+4 (0.03 EASE_OUT) → −1.5 (0.06) → 0 (0.07 BACK).
	tw.tween_method(func(v: float) -> void:
		offset_top = v
		offset_bottom = v
	, 0.0, 4.0, 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		offset_top = v
		offset_bottom = v
	, 4.0, -1.5, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v: float) -> void:
		offset_top = v
		offset_bottom = v
	, -1.5, 0.0, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_dust_puff(at_px: Vector2) -> void:
	var rels := ["fx/dust_puff_f0.png", "fx/dust_puff_f1.png", "fx/dust_puff_f2.png"]
	if KIT.load_tex(rels[0]) == null:
		return
	var host: Node = _rooms.get(_current_room) if _rooms.has(_current_room) else self
	if host == null:
		host = self
	var puff: AnimatedSprite2D = KIT.anim_sprite(rels, "dust", 1000.0 / 80.0, false, Vector2.ZERO)
	puff.centered = true
	puff.position = at_px
	puff.z_index = 9
	host.add_child(puff)
	if puff.sprite_frames:
		puff.play("dust")
		puff.animation_finished.connect(func() -> void:
			puff.queue_free()
		, CONNECT_ONE_SHOT)
	else:
		puff.queue_free()


func _spawn_land_dust_ring(at_px: Vector2) -> void:
	## Unused land_dust_f0..f2 — wide ground ring at the sack foot (×PX, 14 fps, z 9).
	var frames: Array = []
	for fi in range(3):
		var path := "res://assets/dungeon/home/overlays/land_dust_f%d.png" % fi
		if ResourceLoader.exists(path):
			frames.append(load(path))
	if frames.is_empty():
		return
	var host: Node = _rooms.get(_current_room) if _rooms.has(_current_room) else self
	if host == null:
		host = self
	var gpos: Vector2 = at_px
	if host is CanvasItem:
		gpos = (host as CanvasItem).get_global_transform() * at_px
	FX_ONESHOT.play(host, frames, gpos, PX, 14.0, false, 9)


func _fade_to_interior(target: String = "main") -> void:
	if not rooms_unlocked.has(target):
		target = "main"
	_hero.visible = false
	_set_idle_hero_visible(false)
	_fade.visible = true
	_fade.color = Color(SCREEN_FADE.COLOR, 0.0)
	_play_iris_wipe_overlay(SCREEN_FADE.SECONDS)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", 1.0, SCREEN_FADE.SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_ext_root.visible = false
	_int_root.visible = true
	_current_room = target
	_snap_to(target)
	_set_idle_hero_visible(false)
	_start_interior_loops()
	_rebuild_shelves()
	if target == "main":
		var main_room = _rooms.get("main", null)
		if main_room:
			_host_hero(main_room)
	_play_iris_wipe_overlay(SCREEN_FADE.SECONDS)
	tw = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", 0.0, SCREEN_FADE.SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_fade.visible = false


## Batch B #20 — optional iris ring over cabin fades. Timings unchanged.
func _play_iris_wipe_overlay(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var frames: Array = DUNGEON_ART.new().fx_frames("iris_ring")
	if frames.is_empty() or frames.size() < 4:
		return
	var loop_frames: Array = frames.slice(0, mini(4, frames.size()))
	var at: Vector2 = Vector2(ROOM_W * 0.5, ROOM_H * 0.5)
	var spr: AnimatedSprite2D = FX_ONESHOT.play(self, loop_frames, at, 6.0, 10.0, true, 71)
	if spr == null:
		return
	spr.modulate = Color(1, 1, 1, 0.85)
	spr.scale = Vector2(8.0, 8.0)
	var tw := spr.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(spr, "scale", Vector2(1.2, 1.2), seconds)
	tw.tween_callback(func() -> void:
		if is_instance_valid(spr):
			spr.queue_free()
	)

func _start_interior_loops() -> void:
	if _fire.sprite_frames:
		_fire.play("burn")
	_ensure_hearth_embers()
	## The fire's "whoomp" and crackle belong to the Front Room; the purr to the Loft.
	## _sync_room_ambience starts whichever loop the current room owns.
	if sfx and _current_room == "main":
		if sfx.has_method("play_event"):
			sfx.play_event(&"cabin.fire_start")
		else:
			sfx.play("confirm", -12.0)
	_sync_trophy_room_ambience()


func _ensure_hearth_embers() -> void:
	## #61 — drifting hearth embers; emitting follows fire play; RM / web off.
	if _fire == null or not is_instance_valid(_fire):
		return
	var embers: CPUParticles2D = _fire.get_node_or_null("HearthEmbers") as CPUParticles2D
	if embers == null:
		embers = CPUParticles2D.new()
		embers.name = "HearthEmbers"
		embers.amount = 8
		embers.lifetime = 1.6
		embers.explosiveness = 0.0
		embers.randomness = 0.4
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(10, 4)
		embers.direction = Vector2(0, -1)
		embers.spread = 28.0
		embers.gravity = Vector2(0, -6)
		embers.initial_velocity_min = 18.0
		embers.initial_velocity_max = 34.0
		embers.scale_amount_min = 1.0
		embers.scale_amount_max = 2.0
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color("ffb347"),
			Color("e8572a"),
			Color(0.91, 0.34, 0.16, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		embers.color_ramp = grad
		## 2×2 px squares.
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		var tex := ImageTexture.create_from_image(img)
		embers.texture = tex
		embers.position = Vector2(18, 8) ## near fire mouth in fire sprite space
		embers.z_index = 1
		_fire.add_child(embers)
	var allow: bool = not reduce_motion and not JuiceUi.reduce_motion_enabled(self) and not OS.has_feature("web")
	embers.emitting = allow and _fire.is_playing()


## Nathan 2026-11-15: trophy-room amb bed removed (layered rumble over fire + music).
## Cabin slice 1 (Nathan, 2026-12-26): the Will Hall gets a room tone back, but a new,
## much quieter one (amb.will_hall), and the fire no longer plays under it.
## Keep this hook so room enters still ensure any leftover old loop is stopped.
func _sync_trophy_room_ambience() -> void:
	if sfx == null:
		return
	if sfx.has_method("loop_stop"):
		sfx.loop_stop(&"amb.trophy_room", 0.8)
	_sync_room_ambience()


## Each loop belongs to one room: fire crackle to the Front Room, cat purr to the Loft,
## the low room tone to the Will Hall. Called with the room being walked INTO when a pan
## starts, so the old room fades out during the walk, and again on arrival.
func _sync_room_ambience(room: String = "", fade_s: float = 0.8) -> void:
	if sfx == null or not sfx.has_method("loop_start") or not sfx.has_method("loop_stop"):
		return
	## Only while the inside of the cabin is on screen. Leaving the cabin stops every loop
	## elsewhere; a room snap made while the cabin is hidden must not start one.
	if not visible or _int_root == null or not _int_root.visible:
		return
	if room == "":
		room = _current_room
	for pair in ROOM_LOOPS:
		var loop_id: StringName = pair[0]
		if str(pair[1]) == room:
			sfx.loop_start(loop_id, fade_s)
		else:
			sfx.loop_stop(loop_id, fade_s)


const ROOM_LOOPS: Array = [
	[&"amb.fire", "main"],
	[&"amb.cat_purr", "loft"],
	[&"amb.will_hall", "hall"],
]


## A quiet one-shot for the room just walked into (never on a snap or on cabin entry).
func _cue_room_arrival(room: String, from_room: String) -> void:
	if room == from_room:
		return
	KIT.cue(sfx, StringName("cabin.arrive.%s" % room))


func _make_gallery_door(left: bool) -> Control:
	var wrap := Control.new()
	wrap.z_index = 6
	wrap.size = _pt(36, 88)
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rim := ColorRect.new()
	rim.name = "rim"
	rim.set_anchors_preset(PRESET_FULL_RECT)
	rim.offset_left = -6
	rim.offset_top = -6
	rim.offset_right = 6
	rim.offset_bottom = 6
	rim.color = Color("e8c36a00")
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(rim)
	var pic := TextureRect.new()
	pic.name = "pic"
	pic.set_anchors_preset(PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var custom: String = "gallery_door_left" if left else "gallery_door_right"
	var tex: Texture2D = _home(custom)
	if tex == null:
		tex = _home("cabin_door_closed")
		pic.flip_h = left
	pic.texture = tex
	wrap.add_child(pic)
	var hit := Button.new()
	hit.set_anchors_preset(PRESET_FULL_RECT)
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_clear_button(hit)
	hit.pressed.connect(_on_nav.bind(-1 if left else 1))
	hit.mouse_entered.connect(func() -> void:
		if wrap.modulate.a < 0.5:
			return
		pic.modulate = Color(1.18, 1.12, 0.92)
		rim.color = Color("e8c36a88")
	)
	hit.mouse_exited.connect(func() -> void:
		pic.modulate = Color.WHITE
		rim.color = Color("e8c36a00")
	)
	wrap.add_child(hit)
	return wrap


func _screen_of_bucket(b: int) -> int:
	if b <= 0:
		return 0
	return 1 + int((b - 1) / 3)


func _start_room() -> int:
	for id in _just_mounted:
		var card: Dictionary = items_by_id.get(str(id), {})
		var b: int = BucketRules.of_card(card)
		if b >= 0:
			return _screen_of_bucket(b)
	return 0


func _cubic(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return a * (u * u * u) + b * (3.0 * u * u * t) + c * (3.0 * u * t * t) + d * (t * t * t)


func _kill_arrive_motion() -> void:
	if _arrive_motion and is_instance_valid(_arrive_motion):
		_arrive_motion.kill()
	_arrive_motion = null


func _set_idle_hero_visible(on: bool) -> void:
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var hs = main_room.spots.get("Hero", null)
	if hs:
		hs.visible = on


func _show_empty_chair(on: bool) -> void:
	if _chair_empty == null:
		return
	if on and _chair_empty.texture == null:
		var tex: Texture2D = _home("chair_empty")
		if tex:
			_chair_empty.texture = tex
	_chair_empty.visible = on
	if _chair_hit:
		_chair_hit.visible = on
		_chair_hit.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func _on_empty_chair_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if _arriving and _int_root.visible:
		_arrive_skip = maxi(_arrive_skip, 2)
		_kill_arrive_motion()
		get_viewport().set_input_as_handled()
		return
	if _busy():
		return
	_on_chair()
	get_viewport().set_input_as_handled()


func _cut_arrive_to_interior() -> void:
	_kill_arrive_motion()
	_ext_root.position = Vector2.ZERO
	if _arrive_skip != 0:
		var open_tex: Texture2D = _home("cabin_door_open_f2")
		if open_tex:
			_door.texture = open_tex
		_door_glow_open = true
		if sfx:
			sfx.play("door_open", -10.0)
	_set_idle_hero_visible(false)
	if _rock:
		_rock.visible = false
	await _fade_to_interior(_interior_arrive_room())
	_door_hit.disabled = true


func _settle_arrive_chair() -> void:
	_kill_arrive_motion()
	_hero.visible = false
	_show_empty_chair(false)
	_set_idle_hero_visible(false)
	if _sack and _homecoming_kind != "loss":
		_sack.visible = true
		_sack.texture = _home("loot_sack_dropped")
		_sack.flip_h = true
		_place_sack(Vector2(70, 205))
	_start_rock()
	_snap_to("main")


func _on_door() -> void:
	if _arriving and _ext_root.visible:
		_arrive_skip = maxi(_arrive_skip, 1)
		_kill_arrive_motion()
		return
	if _int_root.visible or _door_busy:
		return
	_door_busy = true
	_door_hit.disabled = true
	if sfx:
		sfx.play("door_open", -10.0)
	for stem in ["cabin_door_open_f0", "cabin_door_open_f1", "cabin_door_open_f2"]:
		var tex: Texture2D = _home(stem)
		if tex:
			_door.texture = tex
		await _wait(0.08)
	_door_glow_open = true
	await _fade_to_interior(_interior_arrive_room())
	_set_idle_hero_visible(false)
	_show_empty_chair(false)
	_start_rock()
	_door_busy = false


func _collect_buckets() -> void:
	_by_bucket.clear()
	_max_bucket = 0
	for id in items_by_id.keys():
		var card: Dictionary = items_by_id[id]
		if str(card.get("status", "live")) == "retired" or str(card.get("status", "live")) == "hold":
			continue
		if BucketRules.is_token(card):
			continue
		var b: int = BucketRules.of_card(card)
		if b < 0:
			continue
		_max_bucket = maxi(_max_bucket, b)
		if not _by_bucket.has(b):
			_by_bucket[b] = []
		(_by_bucket[b] as Array).append(card)
	for b2 in _by_bucket.keys():
		(_by_bucket[b2] as Array).sort_custom(func(a, c): return str(a.get("name", "")).to_lower() < str(c.get("name", "")).to_lower())
	# One wall of five biome cases. Bucket pages used to walk this room.
	_max_room = 0
	_room = 0


func _mount_cell() -> Vector2:
	var tex: Texture2D = _home("trophy_mount")
	if tex:
		return tex.get_size()
	return _pt(32, 40)


func _carve(count: int, hole: Vector2, cell: Vector2) -> Dictionary:
	var n: int = maxi(1, count)
	var best_cols := n
	var best_rows := 1
	var best_score := -1.0
	var best_s := 0.0
	var best_cell := cell
	for rows in range(1, n + 1):
		var cols: int = int(ceil(float(n) / float(rows)))
		var slot := Vector2(hole.x / float(cols), hole.y / float(rows))
		var s: float = minf(slot.x / cell.x, slot.y / cell.y) * 0.94
		var leftover: int = cols * rows - n
		var score: float = s
		score *= 1.0 - 0.28 * float(leftover) / float(maxi(1, cols * rows))
		score /= 1.0 + 0.22 * float(absi(cols - rows))
		if score > best_score:
			best_score = score
			best_s = s
			best_cols = cols
			best_rows = rows
			best_cell = slot
	if best_s < 0.35:
		best_s = 0.35
	var grid := Vector2(best_cell.x * float(best_cols), best_cell.y * float(best_rows))
	var origin := Vector2((hole.x - grid.x) * 0.5, (hole.y - grid.y) * 0.5)
	return {
		"cols": best_cols,
		"rows": best_rows,
		"scale": best_s,
		"origin": origin,
		"slot": best_cell,
		"size": cell * best_s,
	}


func _place_nav() -> void:
	var hall = _rooms.get("hall", null)
	if hall and hall.has_method("refresh_locks"):
		hall.refresh_locks()


func _rebuild_pips() -> void:
	pass


func _on_pip(dest: int) -> void:
	_on_nav(dest - _room)


func _on_nav(delta: int) -> void:
	## Shelf paging retired — five fixed plate cases. Arrows walk room neighbors.
	if delta == 0 or _room_busy or _arriving or _door_busy or _pan_busy:
		return
	_arrow(delta)


func _change_room(nxt: int) -> void:
	if nxt == _room:
		return
	_room_busy = true
	item_unhovered.emit()
	var going_next: bool = nxt > _room
	await _wipe_pan(going_next, nxt)
	_beat = "idle"
	_room_busy = false
	_place_nav()


func _nudge_door(pic: TextureRect) -> void:
	if pic == null:
		return
	if sfx:
		sfx.play("door_open", -12.0)
	if _home("gallery_door_right") != null:
		pic.modulate = Color(1.25, 1.18, 0.9)
		await _wait(0.12)
		pic.modulate = Color.WHITE
		return
	for stem in ["cabin_door_open_f0", "cabin_door_open_f1", "cabin_door_open_f2"]:
		var tex: Texture2D = _home(stem)
		if tex:
			pic.texture = tex
		await _wait(0.05)
	pic.texture = _home("cabin_door_closed")


func _wipe_pan(_going_next: bool, nxt: int) -> void:
	_room = nxt


func _play_stand() -> void:
	_stop_rock()
	_show_empty_chair(false)
	_host_hero(_int_root)
	_hero.visible = true
	_hero.z_index = 4
	_hero.flip_h = false
	_set_wide_offset(false)
	_place_hero(Vector2(10, 205))
	var durs := [0.06, 0.05, 0.05, 0.06, 0.08]
	for i in durs.size():
		_set_hero_frame("hero_sit", 4 - i)
		await _wait(durs[i])
	_show_empty_chair(true)
	_set_hero_frame("hero_walk", 0)
	await _play_chair_settle()


func _play_chair_settle() -> void:
	if _chair_empty == null:
		return
	var rels := ["chair_settle_f0", "chair_settle_f1", "chair_settle_f2", "chair_settle_f3"]
	if _home(rels[0]) == null:
		return
	_chair_empty.visible = true
	for stem in rels:
		var tex: Texture2D = _home(str(stem))
		if tex:
			_chair_empty.texture = tex
		await _wait(0.08)
	var rest: Texture2D = _home("chair_empty")
	if rest:
		_chair_empty.texture = rest


func _fade_shelf(_out: bool) -> void:
	pass


func _rebuild_shelves() -> void:
	_collect_buckets()
	rebuild_board()


func _live_pool(card: Dictionary) -> String:
	if str(card.get("status", "live")) in ["retired", "hold"]:
		return ""
	if BucketRules.is_token(card):
		return ""
	var b: int = BucketRules.of_card(card)
	if b < 0:
		return ""
	return CampaignShell.pool_for_bucket(_biome_rules(), b)


func focus_biome_case(pool_id: String) -> void:
	## Package B: slide the trophy board to that biome face.
	if _trophy_board != null and is_instance_valid(_trophy_board):
		var want := str(pool_id)
		var faces: Array = TrophyBoardModel.faces(_biome_rules(), items_by_id)
		for i in faces.size():
			if str((faces[i] as Dictionary).get("pool_id", "")) == want:
				board_face = i
				_trophy_board.slide_to(i, true)
				return


func set_map_focus_pool(pool_id: String) -> void:
	_map_focus_pool = str(pool_id)


## One-shot for main / campaign_map: pulse then clear.
func consume_map_focus_pool() -> String:
	var pool := _map_focus_pool
	_map_focus_pool = ""
	return pool


## Catalog monsters keyed by id for trophy-board boss mounts.
func _monsters_by_id_for_board() -> Dictionary:
	var out := {}
	var mons: Variant = catalog.get("monsters", []) if typeof(catalog) == TYPE_DICTIONARY else []
	if typeof(mons) != TYPE_ARRAY:
		return out
	for raw in mons as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		var id := str(card.get("id", ""))
		if id != "":
			out[id] = card
	return out


## Rebuild the Package B trophy board from live pool data (also after pool editor save).
func rebuild_board() -> void:
	var hall = _rooms.get("hall", null)
	if hall == null:
		return
	var rules := _biome_rules()
	## Prefer live in-memory campaign state — disk re-reads can lag behind bank/swipe.
	var state := _campaign_shell_live_state()
	var held: Array = []
	## Presentation hold must match bank_pending (not only _bank_hold keys) so lights
	## and silhouette stay unclaimed until Homecoming lands each item.
	if not bank_pending.is_empty():
		for raw in bank_pending:
			var sid := str(raw)
			if sid != "" and not held.has(sid):
				held.append(sid)
	for raw2 in _bank_hold.keys():
		var hid := str(raw2)
		if hid != "" and not held.has(hid):
			held.append(hid)
	if _trophy_board == null or not is_instance_valid(_trophy_board):
		_trophy_board = preload("res://scripts/cabin/trophy_board.gd").new()
		_trophy_board.face_changed.connect(func(i: int) -> void:
			board_face = i
			_save()
		)
		_trophy_board.wants_pan_left.connect(func() -> void:
			if not _busy():
				_arrow(-1)
		)
		_trophy_board.slot_clicked.connect(func(cid: String) -> void:
			## Board opens its own parchment tag — do not forward to combat fly tip.
			if board_pulse_id != "" and str(cid) == board_pulse_id:
				_clear_board_pulse()
		)
		_trophy_board.inspect_wanted.connect(func(cid: String) -> void:
			## Wave 2: trophy click opens that card's Grandpa's Journal entry on this screen.
			_open_journal_for_card(str(cid))
		)
		_trophy_board.hover_tip.connect(func(text: String, anchor: Control) -> void:
			if _hover_tag == null:
				return
			_hover_tag.set_plain(text)
			_hover_tag.z_index = 60
			if anchor:
				_place_hover_tag_above(anchor)
				_place_hover_tag_above.call_deferred(anchor)
			_hover_tag.visible = true
			## First-return pulse clears on first hover of the pulsed card.
			if board_pulse_id != "" and anchor != null and str(anchor.get("card_id")) == board_pulse_id:
				_clear_board_pulse()
		)
		_trophy_board.hover_clear.connect(hide_hover_tag)
		_trophy_board.lever_pulled.connect(func(fi: int) -> void:
			_on_trophy_lever_pulled(fi)
		)
		if _trophy_board.has_signal("crest_clicked"):
			_trophy_board.crest_clicked.connect(func(_fi: int) -> void:
				## Collector's Crest click opens Grandpa's Journal (items shelf).
				_open_journal()
			)
		if hall.has_method("attach_trophy_board"):
			hall.attach_trophy_board(_trophy_board)
		else:
			hall.add_child(_trophy_board)
	_trophy_board.reduce_motion = reduce_motion
	_trophy_board.invert_scroll = invert_scroll
	_trophy_board.set_sfx(sfx)
	_trophy_board.set_item_textures(tex_by_item)
	_trophy_board.set_board_viewed(board_viewed)
	_trophy_board.setup(rules, items_by_id, state, _hall_seen_dict(), held)
	## Option C Collector's Crest + boss mounts: cabin monster record (beaten defaults 0).
	if _trophy_board.has_method("set_monster_data"):
		_trophy_board.set_monster_data(_monsters_by_id_for_board(), monster_record, met_monsters)
	_trophy_board.slide_to(board_face, true)
	if first_light_seen and _trophy_board.has_method("set_lever_faint_glow"):
		_trophy_board.set_lever_faint_glow(true)
	if board_pulse_id != "" and not first_board_hover_done and _trophy_board.has_method("set_pulse_id"):
		_trophy_board.set_pulse_id(board_pulse_id)
	_wire_nib_watch_slots()
	_ensure_board_sequences()


func _wire_nib_watch_slots() -> void:
	## #63 — Nib looks at trophy slots on hover (no trophy_board.gd edits).
	if _trophy_board == null or not is_instance_valid(_trophy_board):
		return
	var slots: Array = _trophy_board.find_children("*", "TrophyBoardSlot", true, false)
	for slot in slots:
		if slot == null or not is_instance_valid(slot):
			continue
		if bool(slot.get_meta("nib_watch_wired", false)):
			continue
		slot.set_meta("nib_watch_wired", true)
		if slot.has_signal("hovered"):
			slot.hovered.connect(func(_cid: String, _st: StringName) -> void:
				_on_trophy_slot_nib_watch(true)
			)
		elif slot is Control:
			(slot as Control).mouse_entered.connect(func() -> void:
				_on_trophy_slot_nib_watch(true)
			)
		if slot.has_signal("unhovered"):
			slot.unhovered.connect(func(_cid: String) -> void:
				_on_trophy_slot_nib_watch(false)
			)
		elif slot is Control:
			(slot as Control).mouse_exited.connect(func() -> void:
				_on_trophy_slot_nib_watch(false)
			)


func _on_trophy_slot_nib_watch(on: bool) -> void:
	## Skip while Nib is talking.
	if _dialog != null and _dialog.has_method("is_open") and _dialog.is_open():
		return
	if on:
		NIB_HOST.play(self, "watch")
		return
	## Return to idle 1.2s after unhover.
	var tree := get_tree()
	if tree == null:
		NIB_HOST.play(self, "idle")
		return
	_nib_watch_timer = tree.create_timer(1.2, true, false, true)
	var gen_timer := _nib_watch_timer
	gen_timer.timeout.connect(func() -> void:
		if gen_timer != _nib_watch_timer:
			return
		if _dialog != null and _dialog.has_method("is_open") and _dialog.is_open():
			return
		NIB_HOST.play(self, "idle")
	, CONNECT_ONE_SHOT)


func _ensure_board_sequences() -> void:
	var main_n = _main_ref()
	var map_n = null
	if main_n != null and main_n.get("campaign_map") != null:
		map_n = main_n.campaign_map
	if _board_sequences != null and is_instance_valid(_board_sequences):
		_board_sequences.cabin = self
		_board_sequences.board = _trophy_board
		_board_sequences.sfx = sfx
		_board_sequences.main_ref = main_n
		_board_sequences.set_campaign_map(map_n)
		return
	_board_sequences = preload("res://scripts/cabin/board_sequences.gd").new()
	add_child(_board_sequences)
	_board_sequences.setup(self, _trophy_board, sfx, null, main_n)
	_board_sequences.set_campaign_map(map_n)


func _main_ref():
	var n: Node = get_parent()
	while n:
		if n.has_method("bucket_reveal_for") or n.has_method("_bucket_entries"):
			return n
		n = n.get_parent()
	return null


func _on_trophy_lever_pulled(face_index: int) -> void:
	_ensure_board_sequences()
	if _board_sequences == null:
		return
	## Portal owns the screen — never leave Developer Test / title tools up.
	hide_cabin_dev_strip()
	_release_cabin_tree_pause()
	await _board_sequences.portal(face_index)
	hide_cabin_dev_strip()
	_release_cabin_tree_pause()
	## Portal ends in the trophy hall (cabin). Do not steal control with board-complete
	## ceremony here (that still runs after homecoming via _maybe_run_board_complete_sequences).
	hide_cabin_dev_strip()
	## Belt-and-suspenders escape: unlock plate / goal picker / map must not soft-lock.
	var main_n = _main_ref()
	if main_n != null and main_n.has_method("return_to_cabin_after_portal"):
		main_n.return_to_cabin_after_portal()
	elif main_n != null and main_n.has_method("escape_overlays_after_cabin_portal"):
		main_n.escape_overlays_after_cabin_portal()
	## Ensure we are still in the hall with cabin visible and input live after the sequence.
	if not is_room_unlocked("hall"):
		_grant_all_rooms()
	if str(_current_room) != "hall":
		_snap_to("hall")
	visible = true
	if _int_root != null:
		_int_root.visible = true
	_release_cabin_tree_pause()


## After homecoming (or portal), run shortcut / Abyss-complete for newly finished boards.
func _maybe_run_board_complete_sequences() -> void:
	_ensure_board_sequences()
	if _board_sequences == null or _trophy_board == null:
		return
	var rules := _biome_rules()
	var state := _campaign_shell_state()
	if _campaign_shell != null and typeof(_campaign_shell.state) == TYPE_DICTIONARY:
		state = _campaign_shell.state
	var faces: Array = TrophyBoardModel.faces(rules, items_by_id)
	var seen: Array = state.get("board_complete_seen", [])
	if typeof(seen) != TYPE_ARRAY:
		seen = []
	for face in faces:
		var pool := str(face.get("pool_id", ""))
		var idx := int(face.get("index", 0))
		if pool == "" or seen.has(pool):
			continue
		if TrophyBoardModel.is_complete(state, face):
			await _board_sequences.shortcut(idx)
			seen = state.get("board_complete_seen", [])
			if typeof(seen) != TYPE_ARRAY:
				seen = []
	await _maybe_show_all_done_note(state, faces)


## Every trophy board is full: once, a short note from Nathan. There is no more yet,
## and the Feedback button is how to help make the next part.
func _maybe_show_all_done_note(state: Dictionary, faces: Array) -> void:
	if faces.is_empty() or has_coach_seen("all_done_note"):
		return
	for face in faces:
		if not TrophyBoardModel.is_complete(state, face):
			return
	if _card == null:
		return
	note_coach_seen("all_done_note")
	_overlay_name = "all_done"
	_card.open_card("cabin.all_done.title", KIT.copy_text("cabin.all_done.body"), "cabin.all_done.close")
	await _card.closed


func _hall_banked_dict() -> Dictionary:
	var out := {}
	if _campaign_shell != null:
		var banked: Variant = _campaign_shell.state.get("banked", {})
		if typeof(banked) == TYPE_DICTIONARY:
			for id in (banked as Dictionary).keys():
				if not _bank_hold.has(str(id)):
					out[str(id)] = true
	for id in swiped.keys():
		if bool(swiped[id]) and not _bank_hold.has(str(id)):
			out[str(id)] = true
	return out


func _hall_seen_dict() -> Dictionary:
	var out := {}
	for id in seen.keys():
		if bool(seen[id]):
			out[str(id)] = true
	for id in _hall_banked_dict().keys():
		out[str(id)] = true
	for id in _bank_hold.keys():
		out[str(id)] = true
	return out

func _interior_arrive_room() -> String:
	## Nathan lock 2026-11-14: every post-run return lands in the trophy hall first
	## (hall is unlocked from the start). Key-ring happens after satchel, in main.
	_ensure_hall_unlocked()
	return "hall" if is_room_unlocked("hall") else "main"


func _ensure_hall_unlocked() -> void:
	if not rooms_unlocked.has("hall"):
		rooms_unlocked.append("hall")
		_save()
		_refresh_rooms()

func _biome_rules() -> Dictionary:
	if _campaign_rules.is_empty():
		_campaign_rules = CampaignShell.read_json(CampaignShell.DATA_PATH)
	return _campaign_rules


func _campaign_shell_state() -> Dictionary:
	var disk: Dictionary = CampaignShell.read_json(CampaignShell.SAVE_PATH)
	if disk.is_empty():
		return CampaignShell.fresh_state()
	CampaignShell.normalize(disk)
	return disk


## Live campaign state for homecoming / lever_state. Bound shell wins over disk.
func _campaign_shell_live_state() -> Dictionary:
	if _campaign_shell != null and typeof(_campaign_shell.state) == TYPE_DICTIONARY:
		return _campaign_shell.state
	return _campaign_shell_state()


## Sync bank_pending / _bank_hold from Homecoming.build_haul (one model per return).
func apply_homecoming_haul(haul: Dictionary) -> void:
	if typeof(haul) != TYPE_DICTIONARY:
		return
	var ordered: Array = haul.get("ordered_ids", [])
	bank_pending = []
	_bank_hold.clear()
	for raw in ordered:
		var sid := str(raw)
		if sid == "" or bank_pending.has(sid):
			continue
		bank_pending.append(sid)
		_bank_hold[sid] = true
	if _trophy_board != null and is_instance_valid(_trophy_board) and _trophy_board.has_method("set_hold"):
		_trophy_board.set_hold(bank_pending)


func _show_lore_panel(_item_id: String, _peg: Control, _peg_state: int) -> void:
	pass


func _hide_lore_panel() -> void:
	pass

func _offer_bank_sequence() -> void:
	## swipe_ids defers here. Only stage when the cabin is already idle in-hall.
	if _arriving or _bank_busy or _homecoming_bank_staging or _bank_from_push_block:
		return
	if bank_pending.is_empty() or not is_room_unlocked("hall"):
		return
	if not _int_root.visible:
		return
	call_deferred("_stage_homecoming_bank")


func stage_homecoming_bank() -> void:
	await _stage_homecoming_bank()


func _stage_homecoming_bank() -> void:
	## Pan to hall if needed, then run Package C Homecoming (satchel timeline).
	## Empty pending still runs (Nib empty/loss line). Push-block skips FX.
	## After a pending unpack drains bank_pending, do not restage an empty
	## homecoming (guard with _bank_played) so a unique return never says
	## "Nothing new". Pattern kept for flow_overhaul / ladder_wipe selftests:
	## not _bank_played and bank_pending.is_empty()
	if _bank_busy or _bank_from_push_block:
		return
	if not is_room_unlocked("hall"):
		return
	if _bank_played and bank_pending.is_empty():
		return
	if not _bank_played and bank_pending.is_empty():
		## Still run once for true empty/loss lines (loss + win-with-nothing).
		pass
	var tok: int = _claim_homecoming_staging()
	if _current_room != "hall":
		_snap_to("hall")
		rebuild_board()
	if not _owns_homecoming_staging(tok):
		return
	_clear_homecoming_staging(tok)
	await _play_bank_sequence()


func _haul_includes_pool(seq: Array, pool_id: String) -> bool:
	for raw in seq:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if str((raw as Dictionary).get("pool", "")) == pool_id:
			return true
	return false


func _play_bank_sequence(_ceremony_gen: int = -1) -> void:
	## Package C: TrophyBoard homecoming owns the timeline (and ceremony gen).
	## After items, Homecoming prompts lever READY then hands off to BoardSequences
	## via _maybe_run_board_complete_sequences (Package D — do not duplicate).
	## Gated: never starts until key-ring / Nib relocate have finished (_room_busy clear).
	## Reconcile pending/hold from the haul model before rebuild so board routing
	## and Nib empty/new lines share one source.
	var haul: Dictionary = HOMECOMING_SCR.build_haul(self)
	apply_homecoming_haul(haul)
	rebuild_board()
	_ensure_board_sequences()
	if _trophy_board == null or not is_instance_valid(_trophy_board):
		return
	if _trophy_board.has_method("set_hold"):
		_trophy_board.set_hold(bank_pending)
	if _trophy_board.has_method("set_campaign_state"):
		_trophy_board.set_campaign_state(_campaign_shell_live_state())
	if _board_sequences != null and is_instance_valid(_board_sequences):
		_board_sequences.reduce_motion = reduce_motion
	## Grandpa's Will shelf→strip ceremony: slide in before scoring items, burst on place.
	var main_n = _main_ref()
	if main_n != null and main_n.has_method("_will_shelf_prepare"):
		await main_n._will_shelf_prepare()
	await HOMECOMING_SCR.run(_trophy_board, self, sfx)
	if main_n != null and main_n.has_method("_will_shelf_finish"):
		await main_n._will_shelf_finish()
	_bank_played = true
	_bank_fresh = ""
	if _trophy_board != null and is_instance_valid(_trophy_board) and _trophy_board.has_method("board_viewed"):
		## Do not mark fresh claims viewed during the ceremony — pips stay until dwell.
		board_viewed = _trophy_board.board_viewed()
	if board_pulse_id != "" and _trophy_board.has_method("set_pulse_id"):
		_trophy_board.set_pulse_id(board_pulse_id)
	_save()
	## Slice 9: 5th Cinder unique → queue Abyss-open lantern letter (play when idle).
	_queue_tithe_ceremony_from_cabin()
	call_deferred("_maybe_play_tithe_ceremony")


func _clear_board_pulse() -> void:
	board_pulse_id = ""
	first_board_hover_done = true
	clear_nib_pointer()
	if _trophy_board != null and is_instance_valid(_trophy_board) and _trophy_board.has_method("set_pulse_id"):
		_trophy_board.set_pulse_id("")
	_save()


func _bank_is_push_block() -> bool:
	# S2/S3 set this before interrupt banks; absent on tips without that wire.
	if "_bank_from_push_block" in self:
		return bool(get("_bank_from_push_block"))
	return false


func _clear_bank_anim() -> void:
	## Session FX flags only. bank_pending stays on disk until acknowledged.
	_bank_hold.clear()
	_bank_fresh = ""
	_bank_played = false
	_bank_from_push_block = false
	_invalidate_bank_ceremony()


func _paint_cordon(_locked: bool, _origin: Vector2, _grid: Vector2) -> void:
	## Package A: cabinet cordon host removed; Trophy Board owns hall chrome.
	pass


func _mount_stem(is_swiped: bool, is_seen: bool) -> String:
	if is_swiped:
		return "trophy_mount"
	if is_seen:
		return "trophy_mount_seen" if _home("trophy_mount_seen") else "trophy_mount"
	return "trophy_mount_unseen" if _home("trophy_mount_unseen") else "trophy_mount"


func _mount_slot(card: Dictionary, pos: Vector2, msize: Vector2, room_locked: bool) -> Control:
	var wrap := Control.new()
	wrap.position = pos
	wrap.size = msize
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	var id: String = str(card.get("id", ""))
	wrap.name = "Mount_%s" % id
	var is_swiped: bool = (not room_locked) and _is_shelved(id)
	var is_seen: bool = (bool(seen.get(id, false)) or is_swiped or _bank_hold.has(id) or (_campaign_shell != null and (_campaign_shell.state.get("banked", {}) as Dictionary).has(id))) and not room_locked
	var fresh: bool = false
	if is_swiped and _bank_fresh == id:
		fresh = true
	elif is_swiped and _bank_fresh == "" and _bank_hold.is_empty() and not _bank_played and _just_mounted.has(id):
		fresh = true
	var stem: String = _mount_stem(is_swiped, is_seen)
	var rest_tex: Texture2D = _home(stem)
	if rest_tex == null:
		rest_tex = _home("trophy_mount")
	var hover_stem: String = "trophy_mount_hover"
	if is_seen and not is_swiped:
		hover_stem = "trophy_mount_seen_hover" if _home("trophy_mount_seen_hover") else stem
	elif not is_seen:
		hover_stem = stem
	var hover_tex: Texture2D = _home(hover_stem)
	if hover_tex == null:
		hover_tex = rest_tex
	var mount := TextureRect.new()
	mount.name = "mount"
	mount.texture = rest_tex
	mount.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mount.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mount.stretch_mode = TextureRect.STRETCH_SCALE
	mount.set_anchors_preset(PRESET_FULL_RECT)
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_swiped and not is_seen:
		mount.modulate = Color(0.62, 0.55, 0.48)
	wrap.add_child(mount)
	if is_seen and not is_swiped and _home("trophy_mount_seen") == null:
		var dull := ColorRect.new()
		var plate: Rect2 = _plate_rect(msize)
		dull.position = plate.position + Vector2(4, 2)
		dull.size = plate.size - Vector2(8, 4)
		dull.color = Color("5a3a24")
		dull.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(dull)
	var well: Rect2 = _well_rect(msize)
	var item := TextureRect.new()
	item.position = well.position
	item.size = well.size
	item.pivot_offset = well.size * 0.5
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = tex_by_item.get(id, null)
	if tex == null and art != null:
		tex = art.item_tex(id)
	item.texture = tex
	if is_swiped or is_seen:
		item.modulate = Color.WHITE
	else:
		item.modulate = Color(0.09, 0.07, 0.06, 1.0)
	wrap.add_child(item)
	# Seen-but-not-owned: grey frame over the 16x16 recess (item_seen_overlay).
	if is_seen and not is_swiped:
		var seen_ov: Texture2D = _home("item_seen_overlay")
		if seen_ov:
			var ov := TextureRect.new()
			ov.name = "SeenOverlay"
			ov.texture = seen_ov
			ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ov.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ov.stretch_mode = TextureRect.STRETCH_SCALE
			ov.position = well.position
			ov.size = well.size
			ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ov.z_index = 2
			wrap.add_child(ov)
	if fresh:
		item.scale = Vector2.ZERO
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(item, "scale", Vector2(1.15, 1.15), 0.12)
		tw.tween_property(item, "scale", Vector2.ONE, 0.13)
		_play_burst(wrap)
		if bool(new_unseen.get(id, false)):
			_play_new_burst(wrap)
	if is_seen:
		# Hall mounts: icon + trophy_mount plate only — no FitLabelBox name plaques,
		# no plaque glint, no yellow GateLine (stripped with biome case build).
		# Hover highlights the mount texture; left-click opens inspect (not hover).
		wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		wrap.mouse_entered.connect(func() -> void:
			_hover_id = id
			if hover_tex:
				mount.texture = hover_tex
		)
		wrap.mouse_exited.connect(func() -> void:
			if _hover_id == id:
				_hover_id = ""
			mount.texture = rest_tex
		)
		wrap.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed:
				if event.button_index == MOUSE_BUTTON_LEFT:
					inspect_wanted.emit(id)
					wrap.accept_event()
				elif event.button_index == MOUSE_BUTTON_RIGHT and PLAYTEST_FLAG.chrome():
					comment_wanted.emit(id)
					wrap.accept_event()
		)
	else:
		wrap.mouse_entered.connect(func() -> void:
			show_hover_tag("cabin.tip.locked", wrap)
		)
		wrap.mouse_exited.connect(func() -> void:
			hide_hover_tag()
		)
	if bool(new_unseen.get(id, false)) and is_swiped:
		var glow := AnimatedSprite2D.new()
		glow.centered = false
		glow.position = Vector2(-16, -16)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.sprite_frames = _frames("ng", ["fx/shelf_new_glow_f0", "fx/shelf_new_glow_f1", "fx/shelf_new_glow_f2", "fx/shelf_new_glow_f3"], 1000.0 / 160.0, true)
		wrap.add_child(glow)
		if glow.sprite_frames:
			glow.play("ng")
		var tag := TextureRect.new()
		tag.texture = _home("fx/new_tag.png")
		tag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tag.position = Vector2(msize.x - 8.0, -8.0)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(tag)
	return wrap


func _well_rect(mount_size: Vector2) -> Rect2:
	var cell: Vector2 = _mount_cell()
	var s: float = mount_size.x / cell.x
	if cell.x >= 150.0:
		return Rect2(Vector2(48, 40) * s, Vector2(64, 64) * s)
	return Rect2(Vector2(32, 32) * s, Vector2(64, 64) * s)


func _plate_rect(mount_size: Vector2) -> Rect2:
	var cell: Vector2 = _mount_cell()
	var s: float = mount_size.x / cell.x
	var native_h: float = 40.0 if cell.x < 150.0 else 56.0
	var plate_n: float = 8.0 if cell.x < 150.0 else 14.0
	var h: float = cell.y * s
	var plate_h: float = plate_n / native_h * h
	return Rect2(0.0, h - plate_h, mount_size.x, plate_h)


func _play_burst(wrap: Control) -> void:
	var burst := AnimatedSprite2D.new()
	burst.centered = false
	var s: float = wrap.size.x / _mount_cell().x
	burst.position = Vector2(-8, -4) * 4.0 * s
	burst.scale = Vector2(s, s)
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	burst.material = mat
	var sf := SpriteFrames.new()
	sf.add_animation("burst")
	sf.set_animation_speed("burst", 1.0)
	sf.set_animation_loop("burst", false)
	var stems := [
		"trophy_place_burst_f0", "trophy_place_burst_f1", "trophy_place_burst_f2",
		"trophy_place_burst_f3", "trophy_place_burst_f4",
	]
	var durs := [0.06, 0.07, 0.08, 0.09, 0.10]
	for i in stems.size():
		var tex: Texture2D = _home(stems[i])
		if tex:
			sf.add_frame("burst", tex, durs[i])
	burst.sprite_frames = sf
	wrap.add_child(burst)
	burst.play("burst")
	if sfx and sfx.has_method("play_event"):
		sfx.play_event(&"cabin.trophy")
	burst.animation_finished.connect(func() -> void:
		burst.queue_free()
	)


func _play_new_burst(wrap: Control) -> void:
	var rels := [
		"fx/new_burst_f0.png", "fx/new_burst_f1.png", "fx/new_burst_f2.png",
		"fx/new_burst_f3.png", "fx/new_burst_f4.png", "fx/new_burst_f5.png",
	]
	if KIT.load_tex(rels[0]) == null:
		return
	var burst: AnimatedSprite2D = KIT.anim_sprite(rels, "nb", 1000.0 / 60.0, false, Vector2.ZERO)
	burst.centered = true
	var s: float = wrap.size.x / _mount_cell().x
	# Centre (24,24) native on 48x48 canvas → mount recess centre.
	burst.position = Vector2(wrap.size.x * 0.5, wrap.size.y * 0.4)
	burst.scale = Vector2(s, s)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	burst.material = mat
	burst.z_index = 6
	wrap.add_child(burst)
	if burst.sprite_frames:
		burst.play("nb")
		burst.animation_finished.connect(func() -> void:
			burst.queue_free()
		, CONNECT_ONE_SHOT)
	else:
		burst.queue_free()


func _set_glint(id: String, hovered: bool) -> void:
	for g in _glints:
		if str(g.get("id", "")) != id:
			continue
		var node: AnimatedSprite2D = g.get("node")
		if node == null or node.sprite_frames == null:
			continue
		if not bool(g.get("swiped", false)):
			node.stop()
			node.visible = false
			continue
		node.visible = true
		if hovered:
			node.sprite_frames.set_animation_speed("glint", 4.0 / 0.4)
			node.play("glint")
			if sfx and sfx.has_method("play_event"):
				sfx.play_event(&"cabin.glint")
		else:
			node.sprite_frames.set_animation_speed("glint", 4.0 / 1.2)
			node.play("glint")


func raise_editor_strip() -> void:
	## Strip is title/dev-menu only — never raise it over cabin/hall/return UI.
	hide_cabin_dev_strip()


func _process(delta: float) -> void:
	if not visible:
		return
	if _editor_strip != null and _editor_strip.visible:
		raise_editor_strip()
	_tick_glows(delta)
	## Unbuilt / bare selftest instances have no exterior root yet.
	if _ext_root != null and _ext_root.visible:
		_tick_cat(delta)
	## Never leave Front Room / hall idle with tree.paused after limp / homecoming.
	_guard_cabin_idle_unpaused()


func _tick_glows(delta: float) -> void:
	var window_a: float = 1.0
	for i in _glows.size():
		var g: Dictionary = _glows[i]
		var node: TextureRect = g.get("node")
		if node == null or not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		g["t"] = float(g["t"]) + delta
		g["nt"] = float(g["nt"]) + delta
		if float(g["nt"]) >= float(g["nevery"]):
			g["nt"] = 0.0
			g["nevery"] = _rng.randf_range(float(g["ndmin"]), float(g["ndmax"]))
			g["noise"] = _rng.randf_range(-float(g["namp"]), float(g["namp"]))
		var period: float = float(g["period"])
		if period < 0.2:
			period = 1.0
		if float(g["t"]) >= period:
			g["t"] -= period
			g["period"] = _rng.randf_range(float(g["pmin"]), float(g["pmax"]))
		var t: float = float(g["t"])
		var follow_i: int = int(g.get("follow", -1))
		if follow_i >= 0 and follow_i < _glows.size():
			t = float(_glows[follow_i]["t"]) - float(g.get("lag", 0.0))
		var wave: float = 0.5 + 0.5 * sin(t / period * TAU)
		var a: float = lerpf(float(g["min"]), float(g["max"]), wave) + float(g["noise"])
		if node == _door_glow and _door_glow_open:
			a = 1.0
		if node == _fire_glow and _fire and _fire.is_playing() and _fire.frame == 1:
			a += 0.05
		a = clampf(a, float(g["min"]), 1.0)
		g["a"] = lerpf(float(g["a"]), a, clampf(delta * 12.0, 0.0, 1.0))
		node.modulate.a = float(g["a"])
		_glows[i] = g


func _tick_cat(delta: float) -> void:
	_cat_t += delta
	_cat_sfx_t += delta
	match _cat_state:
		"hold":
			_cat.texture = _home("cat_idle_f0")
			_ensure_cat_breath()
			if _cat_t >= _cat_hold:
				_cat_t = 0.0
				if _rng.randf() < 0.7:
					_cat_state = "blink"
				else:
					_cat_state = "flick"
				if _cat_sfx_t >= 8.0 and _rng.randf() < 0.35 and sfx and sfx.has_method("play_event"):
					_cat_sfx_t = 0.0
					sfx.play_event(&"cabin.cat")
		"blink":
			_stop_cat_breath()
			_cat.texture = _home("cat_idle_f1")
			if _cat_t >= 0.13:
				_cat_state = "hold"
				_cat_t = 0.0
				_cat_hold = _rng.randf_range(2.0, 6.0)
		"flick":
			_stop_cat_breath()
			var step: int = int(_cat_t / 0.16)
			if step <= 0:
				_cat.texture = _home("cat_idle_f2")
			elif step == 1:
				_cat.texture = _home("cat_idle_f3")
			elif step == 2:
				_cat.texture = _home("cat_idle_f2")
			else:
				_cat_state = "hold"
				_cat_t = 0.0
				_cat_hold = _rng.randf_range(2.0, 6.0)


func _ensure_cat_breath() -> void:
	if _cat == null or not is_instance_valid(_cat):
		return
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		_stop_cat_breath()
		_cat.scale = Vector2.ONE
		return
	if _cat_breath != null and is_instance_valid(_cat_breath):
		return
	_cat.pivot_offset = Vector2(_cat.size.x * 0.5, _cat.size.y)
	_cat_breath = create_tween()
	_cat_breath.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_cat_breath.set_loops()
	_cat_breath.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cat_breath.tween_property(_cat, "scale", Vector2(1.0, 1.02), 1.6)
	_cat_breath.tween_property(_cat, "scale", Vector2.ONE, 1.6)


func _stop_cat_breath() -> void:
	if _cat_breath != null and is_instance_valid(_cat_breath):
		_cat_breath.kill()
	_cat_breath = null


func _spawn_cat_heart_motes() -> void:
	if reduce_motion or JuiceUi.reduce_motion_enabled(self) or _cat == null:
		return
	var heart_tex: Texture2D = null
	if ResourceLoader.exists("res://assets/icons/heart.svg"):
		heart_tex = load("res://assets/icons/heart.svg") as Texture2D
	var host: Node = _cat.get_parent() if _cat.get_parent() else self
	for i in range(2):
		var mote: CanvasItem
		if heart_tex != null:
			var tr := TextureRect.new()
			tr.texture = heart_tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP
			tr.size = Vector2(16, 16)
			tr.modulate = Color(1.0, 0.55, 0.7, 1.0)
			mote = tr
		else:
			var box := ColorRect.new()
			box.color = Color(1.0, 0.55, 0.7, 1.0)
			box.size = Vector2(4, 4)
			mote = box
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.z_index = 12
		var start: Vector2 = _cat.position + Vector2(_cat.size.x * 0.5 + float(i * 8 - 4), 4.0)
		(mote as Control).position = start
		host.add_child(mote)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(mote, "position:y", start.y - 28.0, 0.6)
		tw.tween_method(func(t: float) -> void:
			if is_instance_valid(mote):
				(mote as Control).position.x = start.x + sin(t * TAU * 2.0) * 6.0
		, 0.0, 1.0, 0.6)
		tw.tween_property(mote, "modulate:a", 0.0, 0.6)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(mote):
				mote.queue_free()
		)


func _load_save() -> void:
	seen.clear()
	swiped.clear()
	new_unseen.clear()
	used.clear()
	met_monsters.clear()
	_clear_bank_anim()
	_raw_save.clear()
	## Respect override so isolated QA never reads the live profile path by accident.
	var f := FileAccess.open(_effective_save_path(), FileAccess.READ)
	if f == null:
		_apply_defaults()
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_apply_defaults()
		return
	var before_will: bool = _will_on() and not bool(parsed.get("will_started", false))
	if before_will:
		_set_aside_for_will(parsed)
	_raw_save = (parsed as Dictionary).duplicate(true)
	for id in parsed.get("seen", []):
		seen[str(id)] = true
	for id2 in parsed.get("swiped", []):
		swiped[str(id2)] = true
		seen[str(id2)] = true
	if not parsed.has("version"):
		_migrate_v1()
		return
	_read_v2(parsed)


## Everyone starts Grandpa's Will from nothing: an older save keeps its journal, records
## and rooms, and loses its collection. The old file is copied next to it first.
func _set_aside_for_will(parsed: Dictionary) -> void:
	if _persist_writes:
		var f := FileAccess.open(_effective_save_path().get_basename() + "_before_will.json", FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(parsed))
	for key in ["swiped", "used", "new_unseen", "bank_pending", "board_viewed"]:
		parsed.erase(key)
	parsed["board_face"] = 0
	parsed["board_pulse_id"] = ""
	parsed["lesson_extract_haul_said"] = false


func _apply_defaults() -> void:
	run_left_behind = false
	intro_seen = false
	intro_pack = 1
	nib_first_done = false
	tutorial_done = false
	tutorial_declined = false
	rooms_unlocked = ["main", "hall"]
	key_ring_seen = false
	seen_keywords = []
	nib_in_hall = false
	invert_scroll = false
	reduce_motion = false
	first_return_homecoming_done = false
	first_light_seen = false
	first_board_hover_done = false
	board_pulse_id = ""
	portal_cold_said = false
	ending_seen = false
	deepest_belly = 0
	lantern_best = 0
	lifetime_dungeons_cleared = 0
	last_route = ""
	radio_station = 0
	gear_worn = {"head": "", "eyes": "", "belt": ""}
	letters_read = []
	gazette_last_read = ""
	bestiary_read = []
	will_read = false
	will_ledger_seen = -1
	drawer_hint_said = false
	drawer_opened = false
	geode_on_mantel = false
	drawer_stuck_index = 0
	milestones_said = []
	nib_idle_index = 0
	rug_secret_found = false
	broke_the_game = false
	counters = {"delves": 0, "homecomings": 0, "hauls": 0, "losses": 0}
	bank_pending = []
	lesson_new_mark_said = false
	lesson_extract_haul_said = false
	lesson_five_finds_said = false
	lesson_five_threshold_said = false
	lesson_tutorial_return_said = false
	lesson_carry_pips_said = false
	lesson_carry_expire_said = false
	lesson_loot_reroll_said = false
	lesson_flags = {}
	coach_seen = {}
	monster_record = {}
	run_history = []
	bests = RUN_BESTS.clean({})
	dare_current = ""
	dare_stamps = {}
	item_record = {}
	tutorial_short = false


func _migrate_v1() -> void:
	_apply_defaults()
	intro_seen = false
	tutorial_declined = true
	nib_first_done = true
	if swiped.size() > 0:
		counters.hauls = 1
	deepest_belly = 0
	met_monsters.clear()


func _read_v2(parsed: Dictionary) -> void:
	for id in parsed.get("new_unseen", []):
		new_unseen[str(id)] = true
	used.clear()
	for uid in parsed.get("used", []):
		used[str(uid)] = true
	## Compat: already-banked items count as used so the hotbar star stays cleared.
	for sid in swiped.keys():
		if bool(swiped[sid]):
			used[str(sid)] = true
	intro_seen = bool(parsed.get("intro_seen", false))
	intro_pack = int(parsed.get("intro_pack", 0))
	if intro_pack < 1:
		intro_seen = false
		intro_pack = 1
	nib_first_done = bool(parsed.get("nib_first_done", false))
	tutorial_done = bool(parsed.get("tutorial_done", false))
	tutorial_short = bool(parsed.get("tutorial_short", false))
	tutorial_declined = bool(parsed.get("tutorial_declined", false))
	rooms_unlocked = []
	for r in parsed.get("rooms_unlocked", ["main"]):
		rooms_unlocked.append(str(r))
	if rooms_unlocked.is_empty():
		rooms_unlocked = ["main"]

	## Package A migration: Outpost (mudroom) removed — strip unlock + coerce room.
	var cleaned: Array = []
	for r2 in rooms_unlocked:
		var rid := str(r2)
		if rid == "mudroom" or rid == "":
			continue
		if not cleaned.has(rid):
			cleaned.append(rid)
	rooms_unlocked = cleaned
	if rooms_unlocked.is_empty():
		rooms_unlocked = ["main", "hall"]
	## Nathan lock 2026-11-14: trophy hall is always available (even on older saves).
	if not rooms_unlocked.has("main"):
		rooms_unlocked.insert(0, "main")
	if not rooms_unlocked.has("hall"):
		rooms_unlocked.append("hall")
	var rr := str(parsed.get("return_room", return_room))
	if rr == "mudroom" or not is_room_unlocked(rr):
		rr = "hall" if rooms_unlocked.has("hall") else "main"
	return_room = rr
	if _current_room == "mudroom" or not is_room_unlocked(_current_room):
		_current_room = return_room
	key_ring_seen = bool(parsed.get("key_ring_seen", false))
	seen_keywords = []
	for sk in parsed.get("seen_keywords", []):
		var sid := str(sk).strip_edges().to_lower()
		if sid != "" and not seen_keywords.has(sid):
			seen_keywords.append(sid)
	nib_in_hall = bool(parsed.get("nib_in_hall", false))
	invert_scroll = bool(parsed.get("invert_scroll", false))
	reduce_motion = bool(parsed.get("reduce_motion", false))
	first_return_homecoming_done = bool(parsed.get("first_return_homecoming_done", false))
	first_light_seen = bool(parsed.get("first_light_seen", false))
	first_board_hover_done = bool(parsed.get("first_board_hover_done", false))
	board_pulse_id = str(parsed.get("board_pulse_id", ""))
	portal_cold_said = bool(parsed.get("portal_cold_said", false))
	board_face = int(parsed.get("board_face", 0))
	board_viewed.clear()
	var bv: Variant = parsed.get("board_viewed", {})
	if typeof(bv) == TYPE_DICTIONARY:
		for k in (bv as Dictionary).keys():
			board_viewed[str(k)] = true
	elif typeof(bv) == TYPE_ARRAY:
		for k2 in bv as Array:
			board_viewed[str(k2)] = true
	ending_seen = bool(parsed.get("ending_seen", false))
	deepest_belly = int(parsed.get("deepest_belly", 0))
	lantern_best = maxi(0, int(parsed.get("lantern_best", 0)))
	lifetime_dungeons_cleared = int(parsed.get("lifetime_dungeons_cleared", 0))
	for m in parsed.get("met_monsters", []):
		met_monsters[str(m)] = true
	last_route = str(parsed.get("last_route", ""))
	radio_station = int(parsed.get("radio_station", 0))
	var gw: Variant = parsed.get("gear_worn", {})
	if typeof(gw) == TYPE_DICTIONARY:
		gear_worn = {"head": str(gw.get("head", "")), "eyes": str(gw.get("eyes", "")), "belt": str(gw.get("belt", ""))}
	letters_read = []
	gazette_last_read = ""
	for l in parsed.get("letters_read", []):
		letters_read.append(str(l))
	gazette_last_read = str(parsed.get("gazette_last_read", "")).strip_edges()
	bestiary_read = []
	for b in parsed.get("bestiary_read", []):
		bestiary_read.append(str(b))
	will_read = bool(parsed.get("will_read", false))
	will_ledger_seen = int(parsed.get("will_ledger_seen", -1))
	drawer_hint_said = bool(parsed.get("drawer_hint_said", false))
	drawer_opened = bool(parsed.get("drawer_opened", false))
	geode_on_mantel = bool(parsed.get("geode_on_mantel", false))
	drawer_stuck_index = int(parsed.get("drawer_stuck_index", 0))
	milestones_said = []
	for ms in parsed.get("milestones_said", []):
		milestones_said.append(int(ms) if typeof(ms) != TYPE_STRING else str(ms))
	nib_idle_index = int(parsed.get("nib_idle_index", 0))
	rug_secret_found = bool(parsed.get("rug_secret_found", false))
	broke_the_game = bool(parsed.get("broke_the_game", false))
	var c: Variant = parsed.get("counters", {})
	if typeof(c) == TYPE_DICTIONARY:
		counters = {
			## Outings went uncounted for a while. Every one that ended in a haul or a
			## loss was still written down, so the count is never less than those.
			"delves": maxi(int(c.get("delves", 0)), int(c.get("hauls", 0)) + int(c.get("losses", 0))),
			"homecomings": int(c.get("homecomings", 0)),
			"hauls": int(c.get("hauls", 0)),
			"losses": int(c.get("losses", 0)),
		}
	## Backwards-compatible: absent keys → empty / false. Never treat historic swiped as pending.
	bank_pending = []
	for raw_bp in parsed.get("bank_pending", []):
		var bpid := str(raw_bp)
		if bpid != "" and not bank_pending.has(bpid):
			bank_pending.append(bpid)
	lesson_new_mark_said = bool(parsed.get("lesson_new_mark_said", false))
	lesson_extract_haul_said = bool(parsed.get("lesson_extract_haul_said", false))
	lesson_five_finds_said = bool(parsed.get("lesson_five_finds_said", false))
	lesson_five_threshold_said = bool(parsed.get("lesson_five_threshold_said", false))
	lesson_tutorial_return_said = bool(parsed.get("lesson_tutorial_return_said", false))
	lesson_carry_pips_said = bool(parsed.get("lesson_carry_pips_said", false))
	lesson_carry_expire_said = bool(parsed.get("lesson_carry_expire_said", false))
	lesson_loot_reroll_said = bool(parsed.get("lesson_loot_reroll_said", false))
	var lf: Variant = parsed.get("lesson_flags", {})
	lesson_flags = (lf as Dictionary).duplicate() if typeof(lf) == TYPE_DICTIONARY else {}
	var cs: Variant = parsed.get("coach_seen", {})
	coach_seen = (cs as Dictionary).duplicate() if typeof(cs) == TYPE_DICTIONARY else {}
	run_history = []
	var rh: Variant = parsed.get("run_history", [])
	if typeof(rh) == TYPE_ARRAY:
		for raw_rec in rh:
			if typeof(raw_rec) == TYPE_DICTIONARY and run_history.size() < RUN_RECORD.KEEP:
				run_history.append(RUN_RECORD.build(raw_rec))
	## A save from before bests were kept starts from what its last outings show.
	bests = RUN_BESTS.clean(parsed.get("bests")) if parsed.has("bests") else RUN_BESTS.seed_from_history(run_history)
	daily_armed = str(parsed.get("daily_armed", ""))
	daily_last = str(parsed.get("daily_last", ""))
	if not DAILY.is_key(daily_armed):
		daily_armed = ""
	if not DAILY.is_key(daily_last):
		daily_last = ""
	## A save from before the record was kept starts from what its outings show.
	if parsed.has("monster_record"):
		monster_record = MONSTER_RECORD.clean(parsed.get("monster_record"))
	else:
		monster_record = MONSTER_RECORD.seed_from_history(run_history, catalog.get("monsters", []))
	dare_current = str(parsed.get("dare_current", ""))
	if not RUN_DARES.exists(dare_current):
		dare_current = ""
	## A save from before the item history was kept starts from what its outings show.
	if parsed.has("item_record"):
		item_record = ITEM_RECORD.clean(parsed.get("item_record"))
	else:
		item_record = ITEM_RECORD.seed_from_history(run_history, catalog.get("items", []))
	dare_stamps = {}
	var ds: Variant = parsed.get("dare_stamps", {})
	if typeof(ds) == TYPE_DICTIONARY:
		for k in (ds as Dictionary).keys():
			if RUN_DARES.exists(str(k)) and int((ds as Dictionary)[k]) > 0:
				dare_stamps[str(k)] = int((ds as Dictionary)[k])
	## "Deepest dungeon" was only written on some walks through the portal. A save from
	## before that was fixed starts from the deepest area its outings name.
	deepest_belly = maxi(deepest_belly, BRAG.deepest_from_history(run_history, _area_names()))
	_restore_bank_hold_from_pending()
	_sync_progress_doors()


func _save() -> void:
	## Selftests / dry runs: never touch disk (guards user://home_cabin.json).
	if not _persist_writes:
		return
	var data: Dictionary = _raw_save.duplicate(true)
	data["version"] = 2
	data["will_started"] = _will_on()
	data["seen"] = seen.keys()
	data["swiped"] = swiped.keys()
	data["new_unseen"] = new_unseen.keys()
	data["used"] = used.keys()
	data["intro_seen"] = intro_seen
	data["intro_pack"] = intro_pack
	data["nib_first_done"] = nib_first_done
	data["tutorial_done"] = tutorial_done
	data["tutorial_short"] = tutorial_short
	data["tutorial_declined"] = tutorial_declined
	data["rooms_unlocked"] = rooms_unlocked
	data["key_ring_seen"] = key_ring_seen
	data["seen_keywords"] = seen_keywords.duplicate()
	data["nib_in_hall"] = nib_in_hall
	data["invert_scroll"] = invert_scroll
	data["reduce_motion"] = reduce_motion
	data["first_return_homecoming_done"] = first_return_homecoming_done
	data["first_light_seen"] = first_light_seen
	data["first_board_hover_done"] = first_board_hover_done
	data["board_pulse_id"] = board_pulse_id
	data["portal_cold_said"] = portal_cold_said
	data["board_face"] = board_face
	if _trophy_board != null and is_instance_valid(_trophy_board) and _trophy_board.has_method("board_viewed"):
		board_viewed = _trophy_board.board_viewed()
	data["board_viewed"] = board_viewed.keys()
	data["ending_seen"] = ending_seen
	data["deepest_belly"] = deepest_belly
	data["lantern_best"] = lantern_best
	data["lifetime_dungeons_cleared"] = lifetime_dungeons_cleared
	data["met_monsters"] = met_monsters.keys()
	data["last_route"] = last_route
	data["radio_station"] = radio_station
	data["gear_worn"] = gear_worn
	data["letters_read"] = letters_read
	data["gazette_last_read"] = gazette_last_read
	data["bestiary_read"] = bestiary_read
	data["will_read"] = will_read
	data["will_ledger_seen"] = will_ledger_seen
	data["drawer_hint_said"] = drawer_hint_said
	data["drawer_opened"] = drawer_opened
	data["geode_on_mantel"] = geode_on_mantel
	data["drawer_stuck_index"] = drawer_stuck_index
	data["milestones_said"] = milestones_said
	data["nib_idle_index"] = nib_idle_index
	data["rug_secret_found"] = rug_secret_found
	data["broke_the_game"] = broke_the_game
	data["counters"] = counters
	data["bank_pending"] = bank_pending.duplicate()
	data["lesson_new_mark_said"] = lesson_new_mark_said
	data["lesson_extract_haul_said"] = lesson_extract_haul_said
	data["lesson_five_finds_said"] = lesson_five_finds_said
	data["lesson_five_threshold_said"] = lesson_five_threshold_said
	data["lesson_tutorial_return_said"] = lesson_tutorial_return_said
	data["lesson_carry_pips_said"] = lesson_carry_pips_said
	data["lesson_carry_expire_said"] = lesson_carry_expire_said
	data["lesson_loot_reroll_said"] = lesson_loot_reroll_said
	data["lesson_flags"] = lesson_flags
	data["coach_seen"] = coach_seen
	data["monster_record"] = monster_record
	data["run_history"] = run_history
	data["bests"] = bests
	data["daily_armed"] = daily_armed
	data["daily_last"] = daily_last
	data["dare_current"] = dare_current
	data["dare_stamps"] = dare_stamps
	data["item_record"] = item_record
	data.erase("mudroom_loadout")
	_raw_save = data
	var f := FileAccess.open(_effective_save_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "	"))


func _mcp_state() -> Dictionary:
	var hero_tex := ""
	if _hero and _hero.texture:
		hero_tex = String(_hero.texture.resource_path).get_file()
	var door_tex := ""
	if _door and _door.texture:
		door_tex = String(_door.texture.resource_path).get_file()
	var prog: Vector2i = cabinet_progress()
	return {
		"beat": _beat,
		"cabin_on": visible,
		"ext": _ext_root.visible if _ext_root else false,
		"intv": _int_root.visible if _int_root else false,
		"arriving": _arriving,
		"hero_vis": _hero.visible if _hero else false,
		"hero_flip": _hero.flip_h if _hero else false,
		"hero_tex": hero_tex,
		"door_tex": door_tex,
		"lantern_on": _lantern.is_playing() if _lantern else false,
		"smoke_on": _smoke.is_playing() if _smoke else false,
		"fire_on": _fire.is_playing() if _fire else false,
		"rock_on": _rock.is_playing() if _rock else false,
		"rock_vis": _rock.visible if _rock else false,
		"sack_vis": _sack.visible if _sack else false,
		"just_n": _just_mounted.size(),
		"swiped_n": swiped.size(),
		"buckets": buckets_open,
		"room": _current_room,
		"shelf_page": _room,
		"max_room": _max_room,
		"max_bucket": _max_bucket,
		"overlay": _cutscene.kind if _cutscene and _cutscene.is_playing() else _overlay_name,
		"cut_panel": _cutscene.panel_index if _cutscene and _cutscene.is_playing() else -1,
		"rooms_unlocked": rooms_unlocked,
		"tutorial_done": tutorial_done,
		"new_unseen": new_unseen.size(),
		"progress": [prog.x, prog.y],
		"intro_seen": intro_seen,
		"ending_seen": ending_seen,
		"drawer_opened": drawer_opened,
		"geode_on_mantel": geode_on_mantel,
	}


func debug_seed(owned: int, seen_only: int, buckets: int) -> void:
	swiped.clear()
	seen.clear()
	_just_mounted.clear()
	var ids: Array = items_by_id.keys()
	ids.sort()
	var n: int = 0
	for id in ids:
		var card: Dictionary = items_by_id[id]
		if str(card.get("status", "live")) == "retired" or str(card.get("status", "live")) == "hold":
			continue
		if BucketRules.is_token(card):
			continue
		if n < owned:
			swiped[str(id)] = true
			seen[str(id)] = true
			if n < 3:
				_just_mounted.append(str(id))
		elif n < owned + seen_only:
			seen[str(id)] = true
		n += 1
	buckets_open = buckets
	_clear_bank_anim()
	mirror_swiped_into_banked()
	_rebuild_shelves()


func debug_pose(beat: String) -> void:
	_dw_abort()
	_arriving = false
	_door_busy = false
	_beat = beat
	visible = true
	_menu_on = true
	_overlay_name = ""
	if _radio and _radio.has_method("close"):
		_radio.close()
	if _journal and _journal.has_method("close"):
		_journal.close()
	if _will and _will.has_method("close"):
		_will.close()
	if _drawer and _drawer.has_method("close"):
		_drawer.close()
	if _card and _card.has_method("close"):
		_card.close()
	if _codesigner and _codesigner.has_method("close"):
		_codesigner.close()
	if _dialog:
		_dialog.visible = false
	match beat:
		"walk":
			_show_exterior()
			_hero.visible = true
			_hero.flip_h = false
			_place_hero(Vector2(140, 188))
			_set_hero_frame("hero_walk_loot", 1)
		"intro", "intro_p1":
			intro_seen = false
			play_intro()
		"nib_first", "main_gate":
			tutorial_done = false
			tutorial_declined = false
			nib_first_done = true
			show_menu("main")
			_apply_gate()
		"radio":
			show_menu("main")
			_open_radio()
		"gear":
			gear_worn = {"head": "helm", "eyes": "goggles", "belt": "rope"}
			show_menu("main")
			_refresh_rooms()
		"rope_exit":
			pass
		"sack_peek":
			pass
		"pause_give_up", "pause_in_run":
			pass
		"caught":
			pass
		"homecoming_loss", "loss":
			_homecoming_kind = "loss"
			show_menu("main")
		"homecoming_win", "win":
			_homecoming_kind = "win"
			show_menu("main")
		"keyring", "key_ring":
			key_ring_seen = false
			seen_keywords = []
			rooms_unlocked = ["main", "hall"]
			_refresh_rooms()
			play_key_ring()
		"hall", "trophy":
			if not is_room_unlocked("hall"):
				_grant_all_rooms()
			show_menu("hall")
		"study", "journal", "will":
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			show_menu("study")
			if beat == "journal" and _journal:
				_open_journal()
			if beat == "will" and _will:
				_open_will()
		"workshop":
			if not is_room_unlocked("workshop"):
				_grant_all_rooms()
			show_menu("workshop")
		"codesigner", "designed_with", "co_designer":
			if not is_room_unlocked("workshop"):
				_grant_all_rooms()
			show_menu("workshop")
			_open_designed_with()
		"loft":
			if not is_room_unlocked("loft"):
				_grant_all_rooms()
			show_menu("loft")
		"ending":
			ending_seen = false
			play_ending()
		"drawer_stuck":
			ending_seen = false
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			ending_seen = false
			show_menu("study")
		"drawer_hint":
			ending_seen = true
			drawer_hint_said = false
			show_menu("main")
		"drawer_ajar":
			ending_seen = true
			drawer_opened = false
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			show_menu("study")
			_refresh_rooms()
		"drawer_open":
			ending_seen = true
			drawer_opened = true
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			show_menu("study")
			if _drawer:
				_drawer.open_drawer()
		"geode":
			geode_on_mantel = true
			show_menu("main")
			_refresh_rooms()
		"will_replay":
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			show_menu("study")
			if _journal:
				_overlay_name = "journal"
				_sync_playtest_fab()
				_journal.open_journal("will")
		"intro_replay":
			if not is_room_unlocked("study"):
				_grant_all_rooms()
			play_intro(true)
		"declined":
			tutorial_declined = true
			tutorial_done = false
			show_menu("main")
			_apply_gate()
		"drop":
			show_menu("main")
			_hero.visible = true
			_hero.flip_h = true
			_place_hero(Vector2(70, 205))
			_set_wide_offset(true)
			_set_hero_frame("hero_sack_dump", 2)
		"sit", "rock", "interior":
			show_menu("main")
		"rest":
			_show_exterior()
		_:
			show_menu("main")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if PlaytestUx.feedback_open(get_tree()):
		return
	if _authoring_desk_open():
		return
	if settings_ui and settings_ui.visible:
		return
	## Typing in the journal's search box: Space and the arrows are letters, not cabin keys.
	if _journal and _journal.has_method("typing") and _journal.typing() and not (event is InputEventKey and event.keycode == KEY_ESCAPE):
		return
	if _cutscene and _cutscene.is_playing():
		## B1-09: wheel never advances cutscenes — only Space/Enter (or click on the player).
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("ui_cancel"):
			_open_pause()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_cutscene.request_advance()
				get_viewport().set_input_as_handled()
		return
	if _space_key(event):
		if _dialog != null and _dialog.has_method("is_open") and _dialog.is_open():
			if _dialog.has_method("advance_or_pick"):
				_dialog.advance_or_pick()
			get_viewport().set_input_as_handled()
			return
		if _picker_open():
			_ask_held_map()
			get_viewport().set_input_as_handled()
			return
		if _busy():
			return
		_ask_held_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _picker_open():
			_ask_held_map()
			get_viewport().set_input_as_handled()
			return
		_escape()
		get_viewport().set_input_as_handled()
		return
	if _journal and _journal.visible and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_journal.handle_page(-1 if event.is_action_pressed("ui_left") else 1)
		get_viewport().set_input_as_handled()
		return
	## Package B: hall board consumes ←/→ / 1–5 before room pan.
	if _int_root.visible and _current_room == "hall" and _trophy_board != null \
			and is_instance_valid(_trophy_board) and not _busy():
		if event is InputEventKey and event.pressed and not event.echo:
			var kc: int = (event as InputEventKey).keycode
			if kc >= KEY_1 and kc <= KEY_5:
				_trophy_board.slide_to(kc - KEY_1)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("ui_left"):
			_trophy_board.handle_nav(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_right"):
			_trophy_board.handle_nav(1)
			get_viewport().set_input_as_handled()
			return
	## Same busy/story locks as hotspot nav: do not pan during keyring/dialog/arrive.
	## Stealing cabin_session mid-tour orphans _room_busy when the tour aborts.
	if event.is_action_pressed("ui_left") and _int_root.visible:
		if not _busy():
			_arrow(-1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right") and _int_root.visible:
		if not _busy():
			_arrow(1)
		get_viewport().set_input_as_handled()
		return
	## The ladder: up from the Workshop, down from the Loft. Other rooms leave the keys alone.
	if event.is_action_pressed("ui_up") and _int_root.visible and _current_room == "workshop":
		_arrow_climb(-1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down") and _int_root.visible and _current_room == "loft":
		_arrow_climb(1)
		get_viewport().set_input_as_handled()
		return


func _escape() -> void:
	if _arriving:
		_arrive_skip = 2
		_kill_arrive_motion()
		get_viewport().set_input_as_handled()
		return
	if _dialog and _dialog.is_open():
		if _dialog.has_choices():
			return
		_dialog.advance()
		return
	if _close_top_overlay():
		return
	if _cheat_modal != null and _cheat_modal.visible:
		_cheat_modal.close()
		return
	if _current_room != "main":
		## Same busy policy as arrows/hotspots. Escape→pan_to("main") mid-keyring
		## (dialog closed, room_busy) must not steal cabin_session / orphan room_busy.
		## Dialog advance, overlay close, arrive-skip, and post-tour Escape preserved above/below.
		if _busy():
			return
		pan_to("main")
		return
	if settings_ui and settings_ui.visible:
		settings_ui.close_menu()
		return
	_open_pause()


func _open_pause() -> void:
	if settings_ui == null or not settings_ui.has_method("open_menu"):
		return
	if _cutscene and _cutscene.is_playing():
		_cutscene.set_held(true)
	if "show_tutorial" in settings_ui:
		settings_ui.show_tutorial = can_replay_tutorial()
		if settings_ui.has_signal("tutorial_pressed") and not settings_ui.tutorial_pressed.is_connected(_on_pause_tutorial):
			settings_ui.tutorial_pressed.connect(_on_pause_tutorial)
		if settings_ui.has_signal("tutorial_short_pressed") and not settings_ui.tutorial_short_pressed.is_connected(_on_pause_tutorial_short):
			settings_ui.tutorial_short_pressed.connect(_on_pause_tutorial_short)
		if settings_ui.has_signal("tutorial_popin_pressed") and not settings_ui.tutorial_popin_pressed.is_connected(_on_pause_tutorial_popin):
			settings_ui.tutorial_popin_pressed.connect(_on_pause_tutorial_popin)
	## How close the next lever is, once there has been an outing to count from.
	if "lever_note" in settings_ui:
		var lever_on: bool = int(counters.get("delves", 0)) > 0
		settings_ui.lever_note = LEVER_PROGRESS.pause_line(_biome_rules(), _campaign_shell_live_state(), LEVER_PROGRESS.faces_for(_biome_rules(), items_by_id)) if lever_on and not _will_on() else ""
	settings_ui.open_menu(false)


## True when the cabin is idle and Nib could walk the player through the basics again.
## False on the very first visit: the road scene asks that question itself.
func can_replay_tutorial() -> bool:
	## "rock" is the everyday state: the goblin in the rocking chair, nothing going on.
	if not visible or _gate_on() or (_beat != "idle" and _beat != "" and _beat != "rock"):
		return false
	return not _busy()


## "Replay tutorial" in the cabin's pause menu. Same thing the practice dummy offers.
func _on_pause_tutorial() -> void:
	if settings_ui and settings_ui.visible:
		await settings_ui.close_menu()
	if not can_replay_tutorial():
		return
	return_room = _current_room if is_room_unlocked(_current_room) else "main"
	tutorial_wanted.emit()


## "Short tutorial" in the cabin's pause menu.
func _on_pause_tutorial_short() -> void:
	if settings_ui and settings_ui.visible:
		await settings_ui.close_menu()
	if not can_replay_tutorial():
		return
	return_room = _current_room if is_room_unlocked(_current_room) else "main"
	tutorial_short_wanted.emit()


## Developer Mode only: pop-in tutorial comparison (Slice 4 Option B).
func _on_pause_tutorial_popin() -> void:
	if settings_ui and settings_ui.visible:
		await settings_ui.close_menu()
	if not can_replay_tutorial():
		return
	return_room = _current_room if is_room_unlocked(_current_room) else "main"
	tutorial_popin_wanted.emit()


func on_pause_closed() -> void:
	if _cutscene and _cutscene.is_playing():
		_cutscene.set_held(false)


func stop_story() -> void:
	_story_seq += 1
	_arrive_gen += 1
	_key_ring_gen += 1
	_cabin_session += 1
	_kill_cabin_motion()
	_kill_arrive_motion()
	if _cutscene and _cutscene.is_playing():
		_cutscene.abort()
	if _road_frame and _road_frame.has_method("abort"):
		_road_frame.abort()
	if _dialog and _dialog.has_method("close"):
		_dialog.visible = false
	elif _dialog:
		_dialog.visible = false
	## Whatever stops the story also stops a walk through the Designed with Friends door.
	_dw_abort()
	if _codesigner != null and _codesigner.visible:
		_codesigner.close()
	_close_top_overlay()
	_arriving = false
	_room_busy = false
	_pan_busy = false
	_door_busy = false
	_beat = "idle"


func clear_to_fresh_save() -> void:
	stop_story()
	seen.clear()
	swiped.clear()
	new_unseen.clear()
	used.clear()
	met_monsters.clear()
	_just_mounted.clear()
	_clear_bank_anim()
	_raw_save.clear()
	_apply_defaults()
	_save()
	_rebuild_shelves()
	_refresh_rooms()
	_apply_gate()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func fill_middle_save() -> void:
	stop_story()
	seen.clear()
	swiped.clear()
	new_unseen.clear()
	used.clear()
	met_monsters.clear()
	_just_mounted.clear()
	_clear_bank_anim()
	_apply_defaults()
	intro_seen = true
	nib_first_done = true
	tutorial_done = true
	tutorial_declined = true
	key_ring_seen = true
	ending_seen = false
	counters = {"delves": 3, "homecomings": 3, "hauls": 3, "losses": 0}
	deepest_belly = 3
	last_route = "gatehouse"
	var owned := 0
	var ids: Array = items_by_id.keys()
	ids.sort()
	for id in ids:
		var card: Dictionary = items_by_id[id]
		if str(card.get("status", "live")) in ["retired", "hold"]:
			continue
		if BucketRules.is_token(card):
			continue
		if BucketRules.of_card(card) > 3:
			continue
		var sid: String = str(id)
		if sid == "spider_egg":
			continue
		seen[sid] = true
		if owned < 8:
			swiped[sid] = true
			owned += 1
	var mons: Variant = catalog.get("monsters", [])
	if typeof(mons) == TYPE_ARRAY:
		for raw in mons:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var st: String = str(raw.get("status", "live"))
			if st == "retired" or st == "hold":
				continue
			if BucketRules.of_card(raw) > 3:
				continue
			var mid: String = str(raw.get("id", ""))
			if mid != "":
				met_monsters[mid] = true
	_save()
	_sync_progress_doors()
	_rebuild_shelves()
	_refresh_rooms()
	_apply_gate()
	for r in _rooms.values():
		if r.has_method("request_bg"):
			r.request_bg()
			r.ensure_bg()


func fill_complete_save() -> void:
	stop_story()
	seen.clear()
	swiped.clear()
	new_unseen.clear()
	used.clear()
	met_monsters.clear()
	_just_mounted.clear()
	_bank_hold.clear()
	bank_pending.clear()
	_clear_bank_anim()
	_apply_defaults()
	_apply_dev_cabin_floor("complete")
	for id2 in items_by_id.keys():
		var card: Dictionary = items_by_id[id2]
		if str(card.get("status", "live")) in ["retired", "hold"]:
			continue
		if BucketRules.is_token(card):
			continue
		var sid: String = str(id2)
		if sid == "spider_egg":
			continue
		swiped[sid] = true
		seen[sid] = true
		used[sid] = true
	_fill_all_met_monsters(false)
	_mark_bestiary_all_read()
	mirror_swiped_into_banked()
	_save()
	_rebuild_shelves()
	_mark_all_boards_viewed()
	_place_nib_in_hall_quiet()
	_refresh_rooms()
	_apply_gate()
	for r in _rooms.values():
		if r.has_method("request_bg"):
			r.request_bg()
			r.ensure_bg()


## DEV: cabin flags for a playtest path. Does not fill the full collection.
func fill_playtest_path_save(kind: String) -> void:
	stop_story()
	seen.clear()
	swiped.clear()
	new_unseen.clear()
	used.clear()
	met_monsters.clear()
	_just_mounted.clear()
	_bank_hold.clear()
	bank_pending.clear()
	_clear_bank_anim()
	_apply_defaults()
	_apply_dev_cabin_floor(kind)
	_save()
	_rebuild_shelves()
	if str(kind) == "big":
		_place_nib_in_hall_quiet()
	_refresh_rooms()
	_apply_gate()
	for r in _rooms.values():
		if r.has_method("request_bg"):
			r.request_bg()
			r.ensure_bg()


func _apply_dev_cabin_floor(kind: String) -> void:
	var k := str(kind).strip_edges().to_lower()
	intro_seen = true
	intro_pack = 1
	nib_first_done = true
	tutorial_done = true
	tutorial_declined = false
	key_ring_seen = true
	first_return_homecoming_done = true
	first_light_seen = true
	first_board_hover_done = true
	board_pulse_id = ""
	portal_cold_said = true
	lesson_new_mark_said = true
	lesson_extract_haul_said = true
	lesson_five_finds_said = true
	lesson_five_threshold_said = true
	lesson_tutorial_return_said = true
	lesson_carry_pips_said = true
	lesson_carry_expire_said = true
	lesson_loot_reroll_said = true
	lesson_flags = {"*": true}
	seen_keywords = []
	for kid in KeywordDefs.ids():
		var sid := str(kid).strip_edges().to_lower()
		if sid != "" and not seen_keywords.has(sid):
			seen_keywords.append(sid)
	if k == "quick":
		rooms_unlocked = ["main", "hall"]
		nib_in_hall = false
		ending_seen = false
		drawer_hint_said = false
		drawer_opened = false
		geode_on_mantel = false
		will_read = false
		letters_read = []
		gazette_last_read = ""
		rug_secret_found = false
		milestones_said = []
		counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
		deepest_belly = 1
		lifetime_dungeons_cleared = 1
		return
	for id in ROOM_ORDER:
		if not rooms_unlocked.has(id):
			rooms_unlocked.append(id)
	nib_in_hall = k == "complete" or k == "big"
	if k == "complete":
		ending_seen = true
		drawer_hint_said = true
		drawer_opened = true
		geode_on_mantel = true
		will_read = true
		letters_read = []
		gazette_last_read = ""
		for letter in lore.get("letters", []):
			if typeof(letter) != TYPE_DICTIONARY:
				continue
			var lid := str(letter.get("id", ""))
			if lid != "" and not letters_read.has(lid):
				letters_read.append(lid)
		rug_secret_found = true
		milestones_said = [25, 50, 75]
		counters = {"delves": 12, "homecomings": 12, "hauls": 12, "losses": 0}
		deepest_belly = 12
		lifetime_dungeons_cleared = 12
	elif k == "big":
		ending_seen = false
		drawer_hint_said = false
		drawer_opened = false
		geode_on_mantel = false
		will_read = false
		letters_read = []
		gazette_last_read = ""
		rug_secret_found = false
		milestones_said = [25, 50, 75]
		counters = {"delves": 8, "homecomings": 8, "hauls": 8, "losses": 0}
		deepest_belly = 8
		lifetime_dungeons_cleared = 8
	else:
		ending_seen = false
		drawer_hint_said = false
		drawer_opened = false
		geode_on_mantel = false
		will_read = false
		letters_read = []
		gazette_last_read = ""
		rug_secret_found = false
		milestones_said = [25]
		counters = {"delves": 3, "homecomings": 3, "hauls": 3, "losses": 0}
		deepest_belly = 3
		lifetime_dungeons_cleared = 3


func _fill_all_met_monsters(limit_early_buckets: bool) -> void:
	var mons: Variant = catalog.get("monsters", [])
	if typeof(mons) != TYPE_ARRAY:
		return
	for raw in mons:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var st: String = str(raw.get("status", "live"))
		if st == "retired" or st == "hold":
			continue
		if limit_early_buckets and BucketRules.of_card(raw) > 3:
			continue
		var mid: String = str(raw.get("id", ""))
		if mid != "":
			met_monsters[mid] = true


func _mark_bestiary_all_read() -> void:
	bestiary_read = []
	for id in met_monsters.keys():
		var mid := str(id)
		if mid != "" and not bestiary_read.has(mid):
			bestiary_read.append(mid)


func _mark_all_boards_viewed() -> void:
	board_viewed.clear()
	var faces: Array = TrophyBoardModel.faces(_biome_rules(), items_by_id)
	for raw in faces:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var pid := str(raw.get("pool_id", ""))
		if pid != "":
			board_viewed[pid] = true
	if _trophy_board != null and is_instance_valid(_trophy_board) and _trophy_board.has_method("set_board_viewed"):
		_trophy_board.set_board_viewed(board_viewed)


func _place_nib_in_hall_quiet() -> void:
	if not nib_in_hall:
		return
	var hall = _rooms.get("hall", null)
	if hall != null and typeof(hall) == TYPE_OBJECT and hall.has_method("set_nib_in_hall"):
		hall.set_nib_in_hall(true)
	NIB_HOST.apply_visibility(self)


func _arrow(delta: int) -> void:
	## Align with hotspot `_busy()` gate. Internal keyring pans use `_pan_unlocked`,
	## not this path — ordinary left/right must not cancel an in-flight tour.
	if _busy():
		return
	## Left / right walk the ground floor only. The Loft is reached by the ladder (up / down).
	var i: int = ROOM_ROW.find(_current_room)
	var nxt: int = i + delta
	if i < 0 or nxt < 0 or nxt >= ROOM_ROW.size():
		_bump()
		return
	var dest: String = ROOM_ROW[nxt]
	if is_room_unlocked(dest):
		pan_to(dest)
	else:
		## Locked: the view stays completely still, so it never reads as a failed pan.
		KIT.cue(sfx, &"cabin.locked")
		say_bubble("cabin.locked")


## Up in the Workshop climbs the ladder; down in the Loft takes the hatch.
func _arrow_climb(delta: int) -> void:
	if _busy():
		return
	if delta < 0 and _current_room == "workshop":
		_on_room_door("workshop", "Ladder")
	elif delta > 0 and _current_room == "loft":
		_on_room_door("loft", "Hatch")


## Top-left corner of a room inside the rooms host.
static func room_origin(room: String) -> Vector2:
	var cell: Vector2 = ROOM_GRID.get(room, ROOM_GRID["main"])
	return Vector2(cell.x * ROOM_W, cell.y * ROOM_H)


## Which way the view moves through a door: (-1,0) left, (1,0) right, (0,-1) up, (0,1) down.
static func door_dir(room: String, node_name: String) -> Vector2:
	var dest: String = str((DOOR_DEST.get(room, {}) as Dictionary).get(node_name, ""))
	if dest == "":
		return Vector2.ZERO
	var d: Vector2 = room_origin(dest) - room_origin(room)
	return Vector2(signf(d.x), signf(d.y))


func _apply_door_hints() -> void:
	for room_id in DOOR_DEST.keys():
		var room = _rooms.get(room_id)
		if room == null:
			continue
		for node_name in (DOOR_DEST[room_id] as Dictionary).keys():
			var hs = room.spots.get(node_name, null)
			if hs is CabinHotspot:
				(hs as CabinHotspot).set_dir_hint(door_dir(str(room_id), str(node_name)))


func _build_rooms() -> void:
	var scripts := {
		"main": preload("res://scripts/cabin/room_main.gd"),
		"hall": preload("res://scripts/cabin/room_hall.gd"),
		"study": preload("res://scripts/cabin/room_study.gd"),
		"workshop": preload("res://scripts/cabin/room_workshop.gd"),
		"loft": preload("res://scripts/cabin/room_loft.gd"),
	}
	var rooms_layout: Dictionary = layout.get("rooms", {})
	for i in ROOM_ORDER.size():
		var id: String = ROOM_ORDER[i]
		var room = scripts[id].new()
		room.name = "Room" + id.capitalize()
		room.position = room_origin(id)
		room.setup(self, id, rooms_layout.get(id, []), extra)
		room.hotspot_activated.connect(_on_hotspot.bind(id))
		room.hotspot_hovered.connect(_on_spot_hover)
		room.hotspot_unhovered.connect(_on_spot_unhover)
		_rooms_host.add_child(room)
		_rooms[id] = room
	_apply_door_hints()
	var main_room = _rooms.get("main")
	_fire_glow = main_room.spots.get("room_main_fire_glow", null)
	_fire = AnimatedSprite2D.new()
	_fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fire.centered = false
	_fire.position = _pt(76, 164)
	_fire.z_index = 4
	main_room.add_child(_fire)
	_sack = Sprite2D.new()
	_sack.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sack.centered = false
	_sack.visible = false
	_sack.position = _pt(70, 205)
	_sack.flip_h = true
	_sack.z_index = 5
	main_room.add_child(_sack)
	_rock = AnimatedSprite2D.new()
	_rock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rock.centered = false
	_rock.position = _pt(10, 205)
	_rock.visible = false
	_rock.z_index = 5
	main_room.add_child(_rock)
	_chair_empty = Sprite2D.new()
	_chair_empty.name = "EmptyChair"
	_chair_empty.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chair_empty.centered = false
	_chair_empty.position = _pt(10, 205)
	_chair_empty.visible = false
	_chair_empty.z_index = 3
	main_room.add_child(_chair_empty)
	_chair_hit = Control.new()
	_chair_hit.name = "EmptyChairHit"
	_chair_hit.position = _pt(10, 205)
	_chair_hit.size = _pt(32, 32)
	_chair_hit.visible = false
	_chair_hit.z_index = 6
	_chair_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chair_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_chair_hit.gui_input.connect(_on_empty_chair_input)
	main_room.add_child(_chair_hit)
	## Package E: main vs hall Nib visibility from save flag.
	NIB_HOST.apply_visibility(self)
	## Slice 9: optional loadout pegboard hooks by the door.
	_ensure_tithe_pegboard()
	## SPI-14 PR2: mantel spot always in the entryway (lantern when owned).
	_ensure_tithe_mantel()


func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	if _trophy_board != null and is_instance_valid(_trophy_board):
		_trophy_board.reduce_motion = on
	if _board_sequences != null and is_instance_valid(_board_sequences):
		_board_sequences.reduce_motion = on
	_save()


func _build_chrome() -> void:
	_toast = TextureRect.new()
	_toast.texture = KIT.load_tex("ui/room_toast.png")
	_toast.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_toast.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast.size = _toast.texture.get_size() if _toast.texture else _pt(120, 26)
	_toast.position = Vector2((1680.0 - _toast.size.x) * 0.5, -26.0 * PX)
	_toast.z_index = 4
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	_toast_lab = Label.new()
	GAME_FONTS.dress_title(_toast_lab, 36)
	_toast_lab.add_theme_color_override("font_color", KIT.CREAM)
	_toast_lab.add_theme_color_override("font_outline_color", Color("2a180c"))
	_toast_lab.add_theme_constant_override("outline_size", 6)
	_toast_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	## The words sit on the plank, not across the ropes it hangs from.
	_toast_lab.position = TOAST_PLANK.position
	_toast_lab.size = TOAST_PLANK.size
	_toast_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(_toast_lab)
	_hover_tag = KIT.framed("", 20, "ui/tooltip_parchment_9.png", Vector2(8, 8), KIT.INK, true)
	_hover_tag.grow_to_text = true
	_hover_tag.max_width = 420
	_hover_tag.z_index = 5
	_hover_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_tag.visible = false
	add_child(_hover_tag)
	_editor_strip = VBoxContainer.new()
	_editor_strip.position = Vector2(16, 16)
	_editor_strip.z_index = 9
	_editor_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_editor_strip.visible = false
	add_child(_editor_strip)


func _build_overlays() -> void:
	_overlays = Control.new()
	_overlays.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_overlays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlays.z_index = 6
	add_child(_overlays)
	_radio = preload("res://scripts/cabin/radio_overlay.gd").new()
	_radio.setup(self, extra, sfx)
	_radio.closed.connect(func() -> void:
		_overlay_name = ""
		_overlays.z_index = 6
	)
	_overlays.add_child(_radio)
	_journal = preload("res://scripts/cabin/journal_overlay.gd").new()
	_journal.setup(self, extra, lore, catalog, art)
	_journal.closed.connect(func() -> void:
		_overlay_name = ""
		_sync_playtest_fab()
	)
	## Any open/close (including harness / show_beat that skip `_open_journal`) re-syncs chrome.
	_journal.visibility_changed.connect(_sync_playtest_fab)
	_journal.replay_intro.connect(func() -> void:
		play_intro(true)
	)
	_overlays.add_child(_journal)
	_will = preload("res://scripts/cabin/will_overlay.gd").new()
	_will.setup(self, extra)
	_will.closed.connect(func() -> void:
		_overlay_name = ""
		_sync_playtest_fab()
	)
	_will.visibility_changed.connect(_sync_playtest_fab)
	_overlays.add_child(_will)
	_drawer = preload("res://scripts/cabin/drawer_overlay.gd").new()
	_drawer.setup(self, extra)
	_drawer.closed.connect(func() -> void:
		_overlay_name = ""
	)
	_drawer.take_geode.connect(_on_take_geode)
	_drawer.open_note.connect(_on_drawer_note)
	_overlays.add_child(_drawer)
	_card = preload("res://scripts/cabin/parchment_card.gd").new()
	_card.setup()
	_card.closed.connect(func() -> void:
		_overlay_name = ""
	)
	_overlays.add_child(_card)
	_gazette = GAZETTE.new()
	_gazette.setup()
	_gazette.closed.connect(func() -> void:
		_overlay_name = ""
		hide_hover_tag()
		var shop_g = _rooms.get("workshop", null)
		if shop_g != null and shop_g.has_method("refresh_gazette_ribbon"):
			shop_g.refresh_gazette_ribbon()
	)
	_gazette.issue_opened.connect(func(issue_id: String) -> void:
		mark_gazette_read(issue_id)
	)
	## Full-screen What's New parchment — sits above cabin overlays.
	add_child(_gazette)
	_codesigner = preload("res://scripts/cabin/room_codesigner.gd").new()
	_codesigner.setup(self, catalog, art)
	_codesigner.closed.connect(func() -> void:
		_overlay_name = ""
		hide_hover_tag()
	)
	_overlays.add_child(_codesigner)
	_cheat_modal = preload("res://scripts/cabin/cheat_code_modal.gd").new()
	_cheat_modal.setup()
	_cheat_modal.closed.connect(func() -> void:
		_overlay_name = ""
	)
	_cheat_modal.submitted.connect(_on_cheat_code_submitted)
	_overlays.add_child(_cheat_modal)
	_dialog = preload("res://scripts/cabin/cabin_dialog.gd").new()
	_dialog.setup(self)
	add_child(_dialog)
	_wire_nib_pointer_lifecycle()
	_cutscene = preload("res://scripts/cabin/cutscene_player.gd").new()
	_cutscene.setup(self)
	add_child(_cutscene)
	_road_frame = preload("res://scripts/cabin/road_frame.gd").new()
	_road_frame.setup(self)
	add_child(_road_frame)


func attach_editor(main) -> void:
	if main == null or not DevFlag.on():
		return
	## Populate for rare debug reparent, but keep hidden in cabin/hall/return.
	_editor_strip.visible = false
	for pair in [["Mill filter", "latest"], ["Developer Test", "dev"], ["Roster", "roster"], ["Script", "script"]]:
		var b := Button.new()
		b.text = str(pair[0])
		b.pressed.connect(func() -> void:
			if main.settings_ui:
				main.settings_ui.mode_picked.emit(str(pair[1]))
		)
		_editor_strip.add_child(b)
	hide_cabin_dev_strip()
	_sync_playtest_fab()


func _play_station() -> void:
	if sfx == null:
		return
	## Hidden cabin (map→biome / hide_for_run) must not re-assert cabin/station
	## over the biome intro that already started on splash.
	if not visible or not _menu_on:
		return
	var bed: String = STATION_BEDS[clampi(radio_station, 0, 3)]
	if sfx.has_method("music_to"):
		sfx.music_to(StringName(bed), 0.8)
	elif sfx.has_method("music_cabin"):
		sfx.music_cabin()


func _apply_view_frame() -> void:
	if _rooms_clip == null:
		return
	var view: Vector2 = size
	if view.x < 8.0 or view.y < 8.0:
		view = get_viewport_rect().size
	var fr: Rect2 = VIEW_FRAME.frame_rect(view)
	_rooms_clip.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_rooms_clip.position = fr.position
	_rooms_clip.size = fr.size
	_rooms_clip.clip_contents = true
	if _rooms_host:
		_rooms_host.size = Vector2(ROOM_W, ROOM_H) * ROOM_GRID_SIZE
	_snap_to(_current_room)


func _snap_to(room: String) -> void:
	## Room / view change: pointer must not linger from a prior line.
	if room != _current_room:
		clear_nib_pointer()
	_current_room = room
	if _rooms_host:
		_rooms_host.position = -room_origin(room)
	var r = _rooms.get(room)
	if r and r.has_method("ensure_bg"):
		r.ensure_bg()
	_sync_trophy_room_ambience()
	if room == "hall":
		call_deferred("_maybe_catchup_nib_hall")
	## Hall = Trophy Wall: tuck Grandpa's Will HUD (and refresh corner tags).
	call_deferred("_sync_playtest_fab")


func pan_to(room: String) -> void:
	_sync_progress_doors()
	if _pan_busy or not is_room_unlocked(room):
		if not is_room_unlocked(room):
			## Locked: no camera nudge. The door rattles; the view stays put.
			KIT.cue(sfx, &"cabin.locked")
			say_bubble("cabin.locked")
		return
	if not ROOM_GRID.has(room):
		return
	var from_room: String = _current_room
	## Camera slide / room change clears any line-bound pointer.
	if room != _current_room:
		clear_nib_pointer()
	## Leaving the trophy hall: clear any open parchment tag so it does not stick
	## on the entryway (QA leftover-tag after keys beat).
	if _current_room == "hall" and room != "hall":
		_clear_trophy_popups()
	## Capture session at async entry — required; no default-owner await.
	var session: int = _begin_cabin_session()
	_pan_busy = true
	_rooms_host.mouse_filter = Control.MOUSE_FILTER_STOP
	var r = _rooms.get(room)
	if r and r.has_method("request_bg"):
		r.request_bg()
		r.ensure_bg()
	var tw: Tween = _pan_tween_to(room)
	_nested_phase = "pan_to_await"
	var pan_ok: bool = await _await_cabin_tween(tw, session)
	## Stale A must not clear B's pan_busy / room / presentation / motion pointer.
	if not pan_ok or not _owns_cabin_session(session) or not visible:
		_pan_last_outcome = "reject"
		_pan_last_session = session
		_nested_mark("pan_to", "reject", session)
		return
	_pan_last_outcome = "apply"
	_pan_last_session = session
	_nested_mark("pan_to", "apply", session)
	_current_room = room
	_pan_busy = false
	_rooms_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rooms_host.position = -room_origin(room)
	_cue_room_arrival(room, from_room)
	_show_toast("cabin.room.%s" % room)
	_sync_trophy_room_ambience()
	if room == "hall":
		call_deferred("_maybe_catchup_nib_hall")
		call_deferred("_offer_bank_sequence")
	## Entering / leaving Trophy Wall: refresh Will HUD tuck + corner chrome.
	call_deferred("_sync_playtest_fab")


func _cabin_rm() -> bool:
	return reduce_motion or JuiceUi.reduce_motion_enabled(self)


## The one camera move for every room change. The view goes sideways along the ground
## floor and straight up or down the ladder; a move that needs both (Loft to Front Room)
## turns its corner at the foot of the ladder, so it never cuts across empty space.
## Each leg changes one axis only, so there is no drift on the other.
func _pan_tween_to(room: String) -> Tween:
	var tw := create_tween()
	_cabin_motion = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var rm: bool = _cabin_rm()
	var at: Vector2 = _rooms_host.position
	var goal: Vector2 = -room_origin(room)
	var stops: Array[Vector2] = []
	if absf(at.x - goal.x) > 0.5 and absf(at.y - goal.y) > 0.5:
		stops.append(-room_origin(ROOM_CORNER))
	stops.append(goal)
	## The room being left starts to fade out now, the new one to fade in.
	_sync_room_ambience(room, 0.7)
	var legs: int = 0
	for stop in stops:
		var d: Vector2 = stop - at
		if d.length() < 0.5:
			continue
		var climb: bool = absf(d.y) > absf(d.x)
		if legs == 0:
			_cue_pan_leg(climb)
		else:
			tw.tween_callback(_cue_pan_leg.bind(climb))
		var dur: float = PAN_RM_S
		if not rm:
			if climb:
				dur = PAN_CLIMB_S
			else:
				var rooms_far: float = maxf(1.0, absf(d.x) / ROOM_W)
				dur = minf(PAN_SIDE_MAX_S, PAN_SIDE_S + PAN_SIDE_EXTRA_S * (rooms_far - 1.0))
		## Soft ease in and out, no overshoot and no settle bounce.
		tw.tween_property(_rooms_host, "position", stop, dur) \
			.set_trans(Tween.TRANS_SINE if rm or climb else Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_IN_OUT)
		at = stop
		legs += 1
	if legs == 0:
		tw.tween_interval(0.01)
	return tw


## Sound of one leg of a room change. Sideways: a soft door creak and wooden footsteps.
## Up or down: the ladder's own rung grips. No whoosh.
func _cue_pan_leg(climb: bool) -> void:
	if climb:
		_cue_ladder_climb()
		return
	KIT.cue(sfx, &"cabin.door_creak")
	KIT.cue(sfx, &"cabin.pan")


## The ladder beat and the climb that follows it are one sound, not two.
func _cue_ladder_climb() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _climb_cue_ms < 700:
		return
	_climb_cue_ms = now
	KIT.cue(sfx, &"cabin.ladder_climb")


## Returns false when owner_gen/session is stale — no room/pan/bank side effects after await.
func _pan_unlocked(room: String, owner_gen: int) -> bool:
	var session: int = _cabin_session
	if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("pan_unlocked", "reject", owner_gen)
		return false
	if not is_room_unlocked(room):
		if not rooms_unlocked.has(room):
			rooms_unlocked.append(room)
			_save()
			_refresh_rooms()
	if not ROOM_GRID.has(room):
		return _key_ring_owns(owner_gen) and _owns_cabin_session(session)
	var from_room: String = _current_room
	if room != _current_room:
		clear_nib_pointer()
	_pan_busy = true
	var r = _rooms.get(room)
	if r and r.has_method("request_bg"):
		r.request_bg()
		r.ensure_bg()
	var tw: Tween = _pan_tween_to(room)
	_nested_phase = "pan_unlocked_await"
	var ok: bool = await _await_cabin_tween(tw, session)
	## Ownership check BEFORE room change / pan_busy clear / bank defer.
	if not ok or not _key_ring_owns(owner_gen) or not _owns_cabin_session(session) or not visible:
		_nested_mark("pan_unlocked", "reject", owner_gen)
		return false
	_nested_mark("pan_unlocked", "apply", owner_gen)
	_current_room = room
	_pan_busy = false
	_rooms_host.position = -room_origin(room)
	_cue_room_arrival(room, from_room)
	_show_toast("cabin.room.%s" % room)
	_sync_trophy_room_ambience()
	if room == "hall":
		call_deferred("_offer_bank_sequence")
	return true


## Returns false when owner_gen/session is stale after the nib tween.
## Resolves the live Nib host via Package E NibHost (main until relocation, then hall).
## Faces the walk direction (`flip_h`) and mirrors a held KeyRingHold into the forward hand.
func _move_nib_x(x_native: float, dur: float, owner_gen: int) -> bool:
	var session: int = _cabin_session
	if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("move_nib_x", "reject", owner_gen)
		return false
	var room = NIB_HOST.room_node(self)
	if room == null:
		## During key-ring, host is still main even if flag is false.
		room = _rooms.get("main")
	if room == null:
		return _key_ring_owns(owner_gen) and _owns_cabin_session(session)
	var nib = room.get("nib")
	var spots = room.get("spots")
	var hs = spots.get("Nib", null) if typeof(spots) == TYPE_DICTIONARY else null
	if nib:
		var cur_native_x: float = float(nib.position.x) / PX
		var face_left: bool = x_native < cur_native_x - 0.5
		nib.flip_h = face_left
		_place_key_ring_hold(nib, face_left)
	var tw := create_tween()
	_cabin_motion = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	if nib:
		tw.tween_property(nib, "position:x", x_native * PX, dur)
	if hs is Control:
		tw.tween_property(hs, "position:x", x_native * PX, dur)
	_nested_phase = "move_nib_x_await"
	var ok: bool = await _await_cabin_tween(tw, session)
	if not ok or not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("move_nib_x", "reject", owner_gen)
		return false
	_nested_mark("move_nib_x", "apply", owner_gen)
	return true


## Key-ring prop is a child of Nib; flip_h on the parent does not move children.
## Keep the ring in the forward hand (native +14 when facing right, mirrored when left).
func _place_key_ring_hold(nib: Node, face_left: bool) -> void:
	if nib == null or not is_instance_valid(nib):
		return
	var ring = nib.get_node_or_null("KeyRingHold")
	if ring == null or not (ring is Node2D):
		return
	var hold_native := Vector2(14, 8)
	(ring as Node2D).position = Vector2(
		(-hold_native.x if face_left else hold_native.x) * PX,
		hold_native.y * PX
	)
	if ring is AnimatedSprite2D:
		(ring as AnimatedSprite2D).flip_h = face_left


## Package E — one-time walk into the trophy hall (SCREEN §9).
## `catchup` = short walk-in from the left doorway when the player enters the hall
## after key_ring_seen (fresh or old save). Never start this from map/run commit —
## only from hall entry (`_maybe_catchup_nib_hall` / key-ring owner path).
## Returns false when the owning gen/session went stale, or the cabin is no longer
## the active surface (player left for a dungeon run). Flag is stamped only on success.
func _relocate_nib_to_hall(owner_gen: int = -1, catchup: bool = false) -> bool:
	if nib_in_hall:
		NIB_HOST.apply_visibility(self)
		return true
	if not is_room_unlocked("hall"):
		return true
	## Never play cabin relocate dialogue over combat / outside the cabin.
	if not _cabin_surface_active():
		return false
	var session: int = _cabin_session
	if owner_gen >= 0 and not _key_ring_owns(owner_gen):
		return false
	if not _owns_cabin_session(session):
		return false
	## Nib relocate / room handoff: drop any map or board pointer.
	clear_nib_pointer()
	_room_busy = true
	## Walk main Nib to the side door (full path only — catch-up skips this).
	if not catchup:
		var main_room = _rooms.get("main")
		var main_nib = main_room.nib if main_room else null
		if main_nib and main_nib.sprite_frames:
			main_nib.play("walk")
		## SideDoor is near x ≈ 380 native on the right of main.
		if owner_gen >= 0:
			if not await _move_nib_x(368.0, 0.8, owner_gen):
				_room_busy = false
				return false
		else:
			await _tween_nib_in_room("main", 380.0, 0.8)
		if main_nib and main_nib.sprite_frames:
			main_nib.play("idle")
	if not _cabin_surface_active() or not _owns_cabin_session(session):
		_room_busy = false
		return false
	var hall = _rooms.get("hall")
	## Place hall Nib at the left doorway, then walk to idle — feet stay on hall floor.
	var hall_nib = hall.nib if hall else null
	var hall_spots = hall.spots if hall else {}
	var hall_hs = hall_spots.get("Nib", null) if typeof(hall_spots) == TYPE_DICTIONARY else null
	var floor_top: Vector2 = NIB_HOST.hall_idle_top_left()
	if hall_nib:
		NIB_HOST.apply_hall_scale(hall_nib)
		hall_nib.position = Vector2(0.0, floor_top.y)
		hall_nib.visible = true
		if hall_nib.sprite_frames:
			hall_nib.play("walk")
	if hall_hs is Control:
		(hall_hs as Control).position = Vector2(0.0, floor_top.y)
		(hall_hs as Control).size = NIB_HOST.nib_drawn_size()
		(hall_hs as Control).visible = true
		(hall_hs as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	if _current_room != "hall":
		if owner_gen >= 0:
			if not await _pan_unlocked("hall", owner_gen):
				_room_busy = false
				return false
		else:
			await pan_to("hall")
	if not _cabin_surface_active() or not _owns_cabin_session(session):
		_room_busy = false
		return false
	_sync_trophy_room_ambience()
	await _tween_nib_in_room("hall", NIB_HALL_IDLE_X, 1.6)
	if owner_gen >= 0 and not _key_ring_owns(owner_gen):
		_room_busy = false
		return false
	if not _cabin_surface_active() or not _owns_cabin_session(session):
		_room_busy = false
		return false
	if hall_nib and hall_nib.sprite_frames:
		hall_nib.play("idle")
	## Turn and say the two SCREEN lines — only while the cabin still owns the screen.
	if _dialog and _cabin_surface_active():
		_dialog.say(["nib.board.move.1", "nib.board.move.2"])
		await _dialog.finished
	if owner_gen >= 0 and not _key_ring_owns(owner_gen):
		_room_busy = false
		return false
	if not _cabin_surface_active() or not _owns_cabin_session(session):
		_room_busy = false
		return false
	## Commit only after the walk + lines succeed.
	nib_in_hall = true
	if hall != null and typeof(hall) == TYPE_OBJECT and hall.has_method("set_nib_in_hall"):
		hall.set_nib_in_hall(true)
	NIB_HOST.apply_visibility(self)
	_save()
	_room_busy = false
	return true


## Tween Nib (and hotspot) in a named room — used by hall relocation.
## Hall walks keep feet planted on HALL_FLOOR_Y.
func _tween_nib_in_room(room_id: String, x_native: float, dur: float) -> void:
	var room = _rooms.get(room_id)
	if room == null:
		return
	var nib = room.get("nib")
	var spots = room.get("spots")
	var hs = spots.get("Nib", null) if typeof(spots) == TYPE_DICTIONARY else null
	var dest_x: float = x_native * PX
	var dest_y: float = -1.0
	if room_id == "hall":
		dest_y = NIB_HOST.hall_idle_top_left().y
		if nib is AnimatedSprite2D:
			NIB_HOST.apply_hall_scale(nib)
		if hs is Control:
			(hs as Control).size = NIB_HOST.nib_drawn_size()
	var tw := create_tween()
	_cabin_motion = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	var d: float = dur / maxf(Engine.time_scale, 0.001)
	if nib:
		tw.tween_property(nib, "position:x", dest_x, d)
		if dest_y >= 0.0:
			tw.tween_property(nib, "position:y", dest_y, d)
	if hs is Control:
		tw.tween_property(hs, "position:x", dest_x, d)
		if dest_y >= 0.0:
			tw.tween_property(hs, "position:y", dest_y, d)
	await tw.finished


## After key_ring_seen, play Nib's Trophy Hall walk-in the next time the player
## is actually in the hall (door click before Run 2, or return after a run).
## Never from map/run commit — that used to fire "I'll keep watch…" over combat.
func _maybe_catchup_nib_hall() -> void:
	if nib_in_hall or not key_ring_seen:
		return
	if not is_room_unlocked("hall"):
		return
	if _current_room != "hall":
		return
	## Player left for a dungeon: hide_for_run made us invisible — do not talk over combat.
	if not _cabin_surface_active():
		return
	await _relocate_nib_to_hall(-1, true)


## True while the cabin is the live surface (interior open). False after hide_for_run.
func _cabin_surface_active() -> bool:
	if not visible:
		return false
	if _int_root != null and not _int_root.visible:
		return false
	return true


func nib_react() -> void:
	NIB_HOST.react(self, sfx)


func nib_gasp() -> void:
	NIB_HOST.gasp(self, sfx)


## Returns false when owner_gen is stale — unlock/save/refresh/hotspot apply skipped.
func _unlock_spot(
	room_id: String,
	node_name: String,
	unlock_room: String,
	line_key: String,
	ladder: bool,
	owner_gen: int
) -> bool:
	var session: int = _cabin_session
	if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("unlock_spot", "reject", owner_gen)
		return false
	var room = _rooms.get(room_id)
	if room == null:
		return false
	var hs = room.spots.get(node_name, null)
	var origin := Vector2.ZERO
	if hs is CabinHotspot:
		origin = hs.origin_native
		hs.visible = false
	var rels: Array = (
		["doors/ladder_unlock_f0.png", "doors/ladder_unlock_f1.png", "doors/ladder_unlock_f2.png", "doors/ladder_unlock_f3.png"]
		if ladder else
		["doors/side_door_unlock_f0.png", "doors/side_door_unlock_f1.png", "doors/side_door_unlock_f2.png", "doors/side_door_unlock_f3.png"]
	)
	var anim: AnimatedSprite2D = KIT.anim_sprite(rels, "u", 1000.0 / 110.0, false, origin)
	anim.z_index = 6
	room.add_child(anim)
	if anim.sprite_frames:
		anim.play("u")
	var spark: AnimatedSprite2D = KIT.anim_sprite(
		["doors/unlock_sparkle_f0.png", "doors/unlock_sparkle_f1.png", "doors/unlock_sparkle_f2.png", "doors/unlock_sparkle_f3.png"],
		"s", 1000.0 / 110.0, false, origin + Vector2(0, 16)
	)
	spark.z_index = 7
	room.add_child(spark)
	if spark.sprite_frames:
		spark.play("s")
	KIT.cue(sfx, &"cabin.unlock")
	KIT.cue(sfx, &"sting.unlock")
	if not ladder:
		var t := get_tree().create_timer(0.22, true, true, true)
		t.timeout.connect(func() -> void:
			KIT.cue(sfx, &"cabin.chain_drop")
		, CONNECT_ONE_SHOT)
	_nested_phase = "unlock_spot_await"
	await _wait_owned(0.44, owner_gen, session)
	if is_instance_valid(anim):
		anim.queue_free()
	if is_instance_valid(spark):
		spark.queue_free()
	## Ownership check BEFORE unlock append / save / refresh / hotspot restore path.
	if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("unlock_spot", "reject", owner_gen)
		## Restore hotspot visibility we hid; do not unlock rooms.
		if hs:
			hs.visible = true
		return false
	_nested_mark("unlock_spot", "apply", owner_gen)
	if not rooms_unlocked.has(unlock_room):
		rooms_unlocked.append(unlock_room)
	_save()
	_refresh_rooms()
	if hs:
		hs.visible = true
	if not await _say_key(line_key, owner_gen, session):
		return false
	return true


## Returns false when owner_gen/session is stale (before or after dialog).
func _say_key(key: String, owner_gen: int, session: int = -1) -> bool:
	if session < 0:
		session = _cabin_session
	if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
		_nested_mark("say_key", "reject", owner_gen)
		return false
	if key == "" or _dialog == null:
		return _key_ring_owns(owner_gen) and _owns_cabin_session(session)
	_dialog.say([key])
	_nested_phase = "say_key_await"
	if not await _await_dialog_owned(session, owner_gen):
		_nested_mark("say_key", "reject", owner_gen)
		return false
	_nested_mark("say_key", "apply", owner_gen)
	return true


## Like _wait, but exits early when keyring/session ownership is lost mid-timer.
func _wait_owned(sec: float, owner_gen: int, session: int = -1) -> bool:
	if session < 0:
		session = _cabin_session
	if sec <= 0.0:
		return _key_ring_owns(owner_gen) and _owns_cabin_session(session)
	var left: float = sec
	while left > 0.0:
		if not _key_ring_owns(owner_gen) or not _owns_cabin_session(session):
			return false
		if _arriving and _arrive_skip != 0:
			return _key_ring_owns(owner_gen) and _owns_cabin_session(session)
		var step: float = minf(left, 0.04)
		await get_tree().create_timer(step, true, true, true).timeout
		left -= step
	return _key_ring_owns(owner_gen) and _owns_cabin_session(session)


func _play_cheer() -> void:
	var main_room = _rooms.get("main")
	_stop_rock()
	_set_idle_hero_visible(false)
	_host_hero(main_room if main_room else _int_root)
	_hero.visible = true
	_set_wide_offset(false)
	var origin: Vector2 = Vector2(70, 205) if _arriving else Vector2(10, 205)
	_place_hero(origin)
	_set_hero_frame("hero_cheer", 0)
	await _wait(0.14)
	_set_hero_frame("hero_cheer", 1)
	var base_y: float = _hero.position.y
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_hero, "position:y", base_y - _px(4), 0.12)
	tw.tween_property(_hero, "position:y", base_y, 0.14)
	await _wait(0.26)


const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
## The wooden plank inside the room-sign picture (the rest of it is rope).
const TOAST_PLANK := Rect2(16, 34, 448, 62)
const TOAST_HOLD_S := 2.4
var _toast_tw: Tween


func _show_toast(key: String, vars: Dictionary = {}) -> void:
	_toast_lab.text = KIT.fill_text(key, vars) if vars.size() > 0 else KIT.copy_text(key)
	_toast.position.y = -26.0 * PX
	KIT.cue(sfx, &"cabin.room_sign")
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	var tw := create_tween()
	_toast_tw = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast, "position:y", 0.0, 0.18)
	tw.tween_interval(TOAST_HOLD_S)
	tw.tween_property(_toast, "position:y", -26.0 * PX, 0.18)


## SPI-8: Mountain Model → Grandfather's combination (tester codes on public itch).
func _open_cheat_code_modal() -> void:
	if _cheat_modal == null:
		return
	hide_hover_tag()
	_overlay_name = "cheat_code"
	_overlays.z_index = 20
	_cheat_modal.open_modal()


func _cheat_code_entries() -> Array:
	var main_n = _main_ref()
	if main_n != null and main_n.has_method("_campaign_item_entries"):
		var live: Array = main_n._campaign_item_entries()
		if not live.is_empty():
			return live
	## Synthetic fallback so codes still bank when main is unavailable.
	var out: Array = []
	for pool in ["b1", "b2", "b3", "b4", "b5"]:
		for i in 12:
			out.append({"id": "cheat_%s_%d" % [pool, i], "pool": pool})
	return out


func _on_cheat_code_submitted(code: String) -> void:
	if _campaign_shell == null or typeof(_campaign_shell.state) != TYPE_DICTIONARY:
		if _cheat_modal:
			_cheat_modal.show_wrong()
		return
	var rules: Dictionary = _campaign_rules if not _campaign_rules.is_empty() else _campaign_shell.rules
	var ctx := {
		"rules": rules,
		"state": _campaign_shell.state,
		"entries": _cheat_code_entries(),
	}
	var res: Dictionary = CHEAT_CODES.apply(str(code), ctx)
	## G14: not a tester code? Try the codes Nathan hands out (a card early, say).
	if not bool(res.get("ok", false)) and str(res.get("id", "")) == "":
		ctx["items_by_id"] = items_by_id
		res = HANDOUT_CODES.apply(str(code), ctx, HANDOUT_CODES.load_rows())
	if not bool(res.get("ok", false)):
		if _cheat_modal:
			if bool(res.get("skipped", false)) or bool(res.get("status", false)):
				_cheat_modal.show_status_key(str(res.get("toast_key", "cabin.dev.code.wrong")))
			else:
				_cheat_modal.show_wrong()
		return
	## The codes were written for cabinets; put Grandpa's Will at the matching place.
	var at: Variant = CHEAT_CODES.WILL_AT.get(str(res.get("id", "")), null)
	if _will_on() and at != null and _main_ref() != null:
		_main_ref()._dev_will_jump(str(at[0]), bool(at[1]))
		if str(res.get("action", "")) == "portal":
			res["action"] = "reload_cabin" ## there is no lever to pull
	if _campaign_shell.has_method("write"):
		_campaign_shell.write()
	sync_swiped_from_banked()
	var toast_key := str(res.get("toast_key", ""))
	var toast_vars: Dictionary = res.get("toast_vars", {})
	if typeof(toast_vars) != TYPE_DICTIONARY:
		toast_vars = {}
	var detail := str(res.get("detail", ""))
	if detail != "" and toast_key == "cabin.dev.code.toast.migration":
		## Surface migration report in toast body via status, then toast.
		if _cheat_modal:
			_cheat_modal.show_status_key(toast_key)
	if _cheat_modal:
		_cheat_modal.close()
	if toast_key != "":
		_show_toast(toast_key, toast_vars)
	await _run_cheat_action(str(res.get("action", "")), str(res.get("detail", "")))


func _run_cheat_action(action: String, detail: String) -> void:
	match action:
		"fresh_all":
			clear_to_fresh_save()
			_snap_to("main")
			_refresh_trophy_after_cheat()
		"reload_cabin":
			_snap_to("main")
			_refresh_trophy_after_cheat()
		"portal":
			_refresh_trophy_after_cheat()
			if not is_room_unlocked("hall"):
				_grant_all_rooms()
			_snap_to("hall")
			await _on_trophy_lever_pulled(int(detail))
		"ceremony":
			_snap_to("main")
			_refresh_trophy_after_cheat()
			call_deferred("_maybe_play_tithe_ceremony")
		"true_ending":
			_snap_to("main")
			_refresh_trophy_after_cheat()
			var pending := CAMPAIGN_SHELL.take_tithe_ending_pending(_campaign_shell.state)
			if _campaign_shell.has_method("write"):
				_campaign_shell.write()
			if pending == "true":
				await play_tithe_throw_ending()
		_:
			_refresh_trophy_after_cheat()


func _refresh_trophy_after_cheat() -> void:
	if _trophy_board != null and is_instance_valid(_trophy_board):
		var rules: Dictionary = _campaign_rules if not _campaign_rules.is_empty() else (
			_campaign_shell.rules if _campaign_shell != null else {}
		)
		var state := _campaign_shell_live_state()
		_trophy_board.setup(rules, items_by_id, state, _hall_seen_dict(), [])
		_trophy_board.set_campaign_state(state)
	_refresh_tithe_pegboard()
	_refresh_rooms()


func show_hover_tag(key: String, hit: Control, vars: Dictionary = {}, fallback: String = "") -> void:
	_hover_avoid = []
	var t: String = KIT.fill_text(key, vars) if vars.size() > 0 else KIT.copy_text(key)
	if t == "":
		t = fallback
	if t == "":
		return
	_hover_tag.set_plain(t)
	_hover_tag.z_index = 60
	if hit:
		_place_hover_tag_above(hit)
		## FitLabelBox grows a frame later — re-seat so Study tops don't clip.
		_place_hover_tag_above.call_deferred(hit)
	_hover_tag.visible = true


## Cabin slice 3: the same label, kept off the signs and plaques in `avoid` (Controls),
## so hovering a door never covers the words on that door's own sign.
var _hover_avoid: Array = []


func show_hover_tag_clear(key: String, hit: Control, avoid: Array, vars: Dictionary = {}, fallback: String = "") -> void:
	show_hover_tag(key, hit, vars, fallback)
	if hit == null or not _hover_tag.visible:
		return
	_hover_avoid = avoid
	_hover_tag_dodge(hit)
	## The label takes a frame to grow to its text; dodge again once it has.
	_hover_tag_dodge.call_deferred(hit)


func _hover_tag_dodge(hit: Control) -> void:
	if hit == null or not is_instance_valid(hit) or _hover_tag == null or not _hover_tag.visible:
		return
	var rects: Array[Rect2] = []
	for c in _hover_avoid:
		if c is Control and is_instance_valid(c) and (c as Control).is_visible_in_tree():
			rects.append((c as Control).get_global_rect().grow(6.0))
	if rects.is_empty():
		return
	var r: Rect2 = hit.get_global_rect()
	var sz: Vector2 = _hover_tag.size
	var view: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(KIT.ROOM_W, KIT.ROOM_H)
	var gap: float = 4.0 * PX
	var top: float = r.position.y
	for a in rects:
		top = minf(top, a.position.y)
	## Where it already is, then above the sign, beside the door, and last below it.
	var tries: Array[Vector2] = [
		_hover_tag.global_position,
		Vector2(r.position.x, top - gap - sz.y),
		Vector2(r.end.x + gap, r.position.y),
		Vector2(r.position.x - gap - sz.x, r.position.y),
		Vector2(r.position.x, r.end.y + gap),
	]
	for want in tries:
		var p := Vector2(
			clampf(want.x, 16.0, maxf(16.0, view.x - sz.x - 16.0)),
			clampf(want.y, 16.0, maxf(16.0, view.y - sz.y - 16.0))
		)
		var box := Rect2(p, sz)
		var clear := true
		for a in rects:
			if box.intersects(a):
				clear = false
				break
		if clear:
			_hover_tag.global_position = p
			return


## The hover label as a box on screen (empty when hidden). For selftests.
func hover_tag_rect() -> Rect2:
	if _hover_tag == null or not _hover_tag.visible:
		return Rect2()
	return _hover_tag.get_global_rect()


## Seat a hover tag just above `hit`, clamped on-screen (Study portrait / lockbox).
func _place_hover_tag_above(hit: Control) -> void:
	if hit == null or not is_instance_valid(hit) or _hover_tag == null:
		return
	var r: Rect2 = hit.get_global_rect()
	var sz: Vector2 = _hover_tag.size
	var view: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(KIT.ROOM_W, KIT.ROOM_H)
	var gap: float = 4.0 * PX
	var y: float = r.position.y - gap - sz.y
	## Prefer above; if that would clip the top, sit just under the hit instead.
	if y < 16.0:
		y = mini(view.y - sz.y - 16.0, r.end.y + gap)
	y = clampf(y, 16.0, maxf(16.0, view.y - sz.y - 16.0))
	var x: float = clampf(r.position.x, 16.0, maxf(16.0, view.x - sz.x - 16.0))
	_hover_tag.global_position = Vector2(x, y)


## For things at the right edge of the screen (the journal's tabs): the label sits to
## the left of the thing, on top of whatever is open, so none of it is cut off.
func show_hover_tag_left(key: String, hit: Control, vars: Dictionary = {}, fallback: String = "") -> void:
	show_hover_tag(key, hit, vars, fallback)
	if hit == null or not _hover_tag.visible:
		return
	_hover_tag.z_index = 60
	_place_hover_tag_left(hit)
	## The label takes a frame to grow to its text; place it again once it has.
	_place_hover_tag_left.call_deferred(hit)


func _place_hover_tag_left(hit: Control) -> void:
	if hit == null or not is_instance_valid(hit) or not _hover_tag.visible:
		return
	var r: Rect2 = hit.get_global_rect()
	var sz: Vector2 = _hover_tag.size
	_hover_tag.global_position = Vector2(r.position.x - sz.x - 4.0 * PX, r.position.y + (r.size.y - sz.y) * 0.5)


func hide_hover_tag() -> void:
	_hover_tag.visible = false
	_hover_tag.z_index = 5


func say_bubble(key: String, vars: Dictionary = {}) -> void:
	if _dialog:
		_dialog.say_bubble(key, NIB_HOST.bubble_anchor_native(self), vars)


func nib_talk(on: bool) -> void:
	NIB_HOST.talk(self, on)


func _gate_on() -> bool:
	return not tutorial_done and not tutorial_declined


func _apply_gate() -> void:
	var main_room = _rooms.get("main")
	if main_room and main_room.has_method("set_gate"):
		var talking: bool = _dialog != null and _dialog.has_method("is_open") and _dialog.is_open()
		main_room.set_gate(_gate_on() and not talking)
	_refresh_rooms()
	_guard_cabin_idle_unpaused()


func _refresh_rooms() -> void:
	for r in _rooms.values():
		if r.has_method("refresh_locks"):
			r.refresh_locks()
	_refresh_gauge()
	_refresh_tithe_pegboard()
	_refresh_tithe_mantel()


func _ensure_tithe_pegboard() -> void:
	if _tithe_pegboard != null and is_instance_valid(_tithe_pegboard):
		_refresh_tithe_pegboard()
		return
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var board = preload("res://scripts/cabin/tithe_pegboard.gd").new()
	board.setup(self)
	main_room.add_child(board)
	_tithe_pegboard = board
	_refresh_tithe_pegboard()


func _refresh_tithe_pegboard() -> void:
	if _tithe_pegboard != null and is_instance_valid(_tithe_pegboard) and _tithe_pegboard.has_method("refresh"):
		_tithe_pegboard.refresh()


func _ensure_tithe_mantel() -> void:
	if _tithe_mantel != null and is_instance_valid(_tithe_mantel):
		_refresh_tithe_mantel()
		return
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var mantel = preload("res://scripts/cabin/tithe_mantel.gd").new()
	mantel.setup(self)
	main_room.add_child(mantel)
	_tithe_mantel = mantel
	if mantel.has_signal("mantel_activated") and not mantel.mantel_activated.is_connected(_on_tithe_mantel_activated):
		mantel.mantel_activated.connect(_on_tithe_mantel_activated)
	_refresh_tithe_mantel()


func _on_tithe_mantel_activated() -> void:
	## Mantel click already toggled lit/dim. Refresh the room and save the loadout.
	_refresh_tithe_mantel()
	_refresh_tithe_pegboard()
	if _campaign_shell != null and _campaign_shell.has_method("write"):
		_campaign_shell.write()


func _refresh_tithe_mantel() -> void:
	if _tithe_mantel != null and is_instance_valid(_tithe_mantel) and _tithe_mantel.has_method("refresh"):
		_tithe_mantel.refresh()


func _tithe_mantel_hit() -> Control:
	_ensure_tithe_mantel()
	if _tithe_mantel != null and is_instance_valid(_tithe_mantel) and _tithe_mantel.has_method("lantern_hit"):
		return _tithe_mantel.lantern_hit()
	return _tithe_mantel


func _show_tithe_ceremony_splash() -> void:
	var host: Control = self
	if _tithe_ceremony_splash == null or not is_instance_valid(_tithe_ceremony_splash):
		_tithe_ceremony_splash = TextureRect.new()
		_tithe_ceremony_splash.name = "TitheCeremonySplash"
		_tithe_ceremony_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tithe_ceremony_splash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tithe_ceremony_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tithe_ceremony_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_tithe_ceremony_splash.z_index = 40
		host.add_child(_tithe_ceremony_splash)
	var tex: Texture2D = null
	if ResourceLoader.exists(TITHE_CEREMONY_SPLASH):
		tex = load(TITHE_CEREMONY_SPLASH) as Texture2D
	elif ResourceLoader.exists(TITHE_CEREMONY_SPLASH_FALLBACK):
		tex = load(TITHE_CEREMONY_SPLASH_FALLBACK) as Texture2D
	_tithe_ceremony_splash.texture = tex
	_tithe_ceremony_splash.visible = tex != null
	if tex != null:
		## Full-bleed cutscene plate when lantern_quest_nib is present; small icon otherwise.
		var is_plate: bool = tex.get_width() >= 640
		if is_plate:
			_tithe_ceremony_splash.size = Vector2(1680, 1040)
			_tithe_ceremony_splash.position = Vector2.ZERO
			_tithe_ceremony_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		else:
			_tithe_ceremony_splash.size = Vector2(192, 192)
			_tithe_ceremony_splash.position = Vector2(744, 80)
			_tithe_ceremony_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func _hide_tithe_ceremony_splash() -> void:
	if _tithe_ceremony_splash != null and is_instance_valid(_tithe_ceremony_splash):
		_tithe_ceremony_splash.visible = false


func _will_on() -> bool:
	return preload("res://scripts/will_rules.gd").is_on(_biome_rules())


func _queue_tithe_ceremony_from_cabin() -> void:
	if _campaign_shell == null:
		return
	var rules: Dictionary = _campaign_rules if not _campaign_rules.is_empty() else _campaign_shell.rules
	CampaignShell.queue_tithe_ceremony_if_needed(rules, _campaign_shell.state)
	if _campaign_shell.has_method("write"):
		_campaign_shell.write()


## Nib's lantern speech: the story in six short lines, all said with the arrow on the mantel.
const TITHE_MISSION_KEYS := [
	"nib.cabin.tithe.2",
	"nib.cabin.tithe.2b",
	"nib.cabin.tithe.2c",
	"nib.cabin.tithe.2d",
	"nib.cabin.tithe.2e",
	"nib.cabin.tithe.2f",
]


## Slice 9 / SPI-14 PR2: one-time Nib letter when Abyss becomes startable (Cinder 5/5).
## Pan to entryway, point at mantel lantern, skippable click-through.
func _maybe_play_tithe_ceremony() -> void:
	if _tithe_ceremony_busy:
		return
	if _busy() or _arriving or _bank_from_push_block:
		return
	if _campaign_shell == null or _dialog == null:
		return
	_queue_tithe_ceremony_from_cabin()
	if not CampaignShell.tithe_ceremony_pending(_campaign_shell.state):
		_refresh_tithe_pegboard()
		_refresh_tithe_mantel()
		return
	_tithe_ceremony_busy = true
	var session: int = _cabin_session
	## Pan back to the cabin starting area (mantel lives in main).
	if _current_room != "main" and is_room_unlocked("main"):
		await pan_to("main")
		if not _owns_cabin_session(session):
			_hide_tithe_ceremony_splash()
			_tithe_ceremony_busy = false
			return
	elif _current_room != "main":
		_snap_to("main")
	## Grant ownership before the talk so the mantel lantern is already lit/visible.
	CampaignShell.complete_tithe_ceremony(_campaign_shell.state)
	if _campaign_shell.has_method("write"):
		_campaign_shell.write()
	_ensure_tithe_pegboard()
	_ensure_tithe_mantel()
	_refresh_tithe_pegboard()
	_refresh_tithe_mantel()
	_show_tithe_ceremony_splash()
	var fallbacks := {
		"nib.cabin.tithe.1": "Hey, I found something for you.",
		"nib.cabin.tithe.2": "Your grandpa said this lantern was the source of his luck.",
		"nib.cabin.tithe.3": "I've already lit the lantern here for you.",
		"nib.cabin.tithe.4": "It waits on the mantel. Start from Verdant Hollow — keep it lit the whole way down.",
	}
	## Line 1: find something (no arrow yet).
	_dialog.say(["nib.cabin.tithe.1"], [], {}, fallbacks)
	await _dialog.finished
	if not _owns_cabin_session(session):
		_hide_tithe_ceremony_splash()
		_tithe_ceremony_busy = false
		return
	## Line 2: spotlight the mantel lantern while Nib explains the mission, in six short lines.
	var mantel_hit := _tithe_mantel_hit()
	var main_room = _rooms.get("main")
	if main_room != null and main_room.get("nib") != null and main_room.nib.sprite_frames \
			and main_room.nib.sprite_frames.has_animation("point"):
		main_room.nib.play("point")
	_dialog.say(TITHE_MISSION_KEYS, [], {}, fallbacks)
	await get_tree().process_frame
	await get_tree().process_frame
	if mantel_hit != null and is_instance_valid(mantel_hit):
		show_nib_pointer_at(mantel_hit)
	else:
		clear_nib_pointer()
	await _dialog.finished
	if not _owns_cabin_session(session):
		_hide_tithe_ceremony_splash()
		_tithe_ceremony_busy = false
		return
	clear_nib_pointer()
	## Line 3: already lit / equipped — start from the beginning.
	_dialog.say(["nib.cabin.tithe.3"], [], {}, fallbacks)
	await _dialog.finished
	if not _owns_cabin_session(session):
		_hide_tithe_ceremony_splash()
		_tithe_ceremony_busy = false
		return
	## Spare line 4: mantel toggle + Verdant start, now that the lantern can dim.
	_dialog.say(["nib.cabin.tithe.4"], [], {}, fallbacks)
	await _dialog.finished
	if not _owns_cabin_session(session):
		_hide_tithe_ceremony_splash()
		_tithe_ceremony_busy = false
		return
	clear_nib_pointer()
	_hide_tithe_ceremony_splash()
	if main_room != null and main_room.get("nib") != null and main_room.nib.sprite_frames \
			and main_room.nib.sprite_frames.has_animation("idle"):
		main_room.nib.play("idle")
	_refresh_tithe_pegboard()
	_refresh_tithe_mantel()
	_tithe_ceremony_busy = false


func _refresh_gauge() -> void:
	if _gauge == null:
		return
	var p: Vector2i = cabinet_progress()
	_gauge.max_value = maxi(p.y, 1)
	_gauge.value = p.x


func _tidy_blocking() -> void:
	if _cutscene and _cutscene.is_playing() and _beat == "idle":
		_cutscene.abort()
	if _dialog and _dialog.has_method("is_open") and _dialog.is_open() and not _dialog.visible:
		if _dialog.has_method("dismiss"):
			_dialog.dismiss()
	if _overlay_name == "radio" and (_radio == null or not _radio.visible):
		_overlay_name = ""
	elif _overlay_name == "journal" and (_journal == null or not _journal.visible):
		_overlay_name = ""
	elif _overlay_name == "will" and (_will == null or not _will.visible):
		_overlay_name = ""
	elif _overlay_name == "drawer" and (_drawer == null or not _drawer.visible):
		_overlay_name = ""
	elif _overlay_name == "codesigner" and not _dw_busy and (_codesigner == null or not _codesigner.visible):
		_overlay_name = ""
	elif _overlay_name == "designed_with" and (_card == null or not _card.visible) \
			and (_codesigner == null or not _codesigner.visible):
		_overlay_name = ""
	elif _overlay_name == "gazette" and (_gazette == null or not _gazette.is_open()):
		## Never leave the corner What's new / Feedback tags stuck off after Close.
		_overlay_name = ""


## Clears only in-flight interaction locks. Does not touch key_ring_seen,
## rooms_unlocked, hauls, bank ledger, bank_pending, or dialog content.
func _abort_cabin_interaction() -> void:
	_room_busy = false
	_pan_busy = false
	_door_busy = false
	_arriving = false
	## Invalidate ceremony gen so cancelled give-home/FX awaits cannot ack or clear a newer run.
	## bank_pending / swiped / banked ledgers are preserved.
	_invalidate_bank_ceremony()
	if _beat == "keyring" or _beat == "arrive" or _beat == "pan" or _beat == "to_chair" or _beat == "sit":
		_beat = "idle"


func _busy() -> bool:
	_tidy_blocking()
	## Visible overlays count even when opened without `_open_*` (shot harness / show_beat),
	## so What's new and the Will strip stay forced off for the whole Journal / Will modal.
	if _cabin_overlay_visible():
		return true
	return _pan_busy or _room_busy or _arriving or _bank_busy or _homecoming_bank_staging or _dw_busy \
		or _tithe_ceremony_busy or Time.get_ticks_msec() < _nav_beat_until_ms \
		or (_dialog and _dialog.is_open()) or _overlay_name != "" \
		or (_cutscene and _cutscene.is_playing()) or (_road_frame != null and _road_frame.is_open())


## True while Journal, Will scroll, Melodeon, drawer, parchment, or Co-Designer room is on screen.
func _cabin_overlay_visible() -> bool:
	if _journal != null and _journal.visible:
		return true
	if _will != null and _will.visible:
		return true
	if _radio != null and _radio.visible:
		return true
	if _drawer != null and _drawer.visible:
		return true
	if _card != null and _card.visible:
		return true
	if _gazette != null and _gazette.is_open():
		return true
	if _codesigner != null and _codesigner.visible:
		return true
	return false


func _on_hotspot(node_name: String, room: String = "main") -> void:
	if _arriving and _int_root.visible:
		if node_name == "Hero":
			_arrive_skip = maxi(_arrive_skip, 2)
			_kill_arrive_motion()
			return
		if node_name in ["SideDoor", "LeftDoor", "BackDoor"]:
			_arrive_pending_name = node_name
			_arrive_pending_room = room
			_arrive_skip = maxi(_arrive_skip, 2)
			_kill_arrive_motion()
			return
	if _dialog and _dialog.is_open() and not _dialog.has_choices():
		_dialog.advance()
		return
	if _busy() and node_name != "Nib":
		return
	match node_name:
		"SideDoor":
			_on_side_door(room)
		"LeftDoor":
			_on_left_door(room)
		"BackDoor":
			_on_back_door(room)
		"Map":
			_on_map()
		"Radio", "RadioFirefly":
			_open_radio()
		"Nib":
			_on_nib()
		"Fire":
			if _dialog:
				_dialog.say(["nib.fire"])
		"Rug":
			_on_rug()
		"Hero":
			_on_chair()
		"PortraitSmall":
			if _dialog:
				_dialog.say(["nib.portrait"])
		"LuckyGeode":
			_on_geode()
		"Keepsake_b1", "Keepsake_b2", "Keepsake_b3", "Keepsake_b4", "Keepsake_b5":
			_on_keepsake(node_name)
		"Gear_helm", "Gear_cap", "Gear_goggles", "Gear_rope":
			var piece: String = node_name.trim_prefix("Gear_")
			var slot: String = str(extra.get("gear_slots", {}).get(piece, ""))
			if slot != "" and str(gear_worn.get(slot, "")) == piece:
				_hang(piece)
			else:
				_wear(piece)
		"ShelfPrev":
			_on_nav(-1)
		"ShelfNext":
			_on_nav(1)
		"PortraitBig", "Will":
			_open_will()
		"Journal":
			_open_journal()
		"MountainModel":
			_open_cheat_code_modal()
		"Drawer":
			_on_drawer()
		"Dummy":
			_on_dummy()
		"BragOMeter":
			_open_brag()
		"Patents":
			_open_patents()
		"DesignedWith", "CodesignerDoor":
			_open_designed_with()
		"MatchupTable":
			## Same busy / cutscene gate as other hotspots (_busy above). Mid-tutorial
			## and scripted beats already return early, so Matchup stays unavailable then.
			matchup_wanted.emit()
		"Gazette":
			_open_gazette()
		"FeedbackBox":
			## Same busy gate as Matchup / Gazette. Opens general F2 Feedback (no card).
			hide_hover_tag()
			feedback_wanted.emit()
		"Ladder":
			_on_room_door(room, "Ladder")
		"Bed":
			_on_bed()
		"Telescope":
			var tk: String = "cabin.telescope.none" if deepest_belly <= 0 else "cabin.telescope.line"
			var tvars: Dictionary = {} if deepest_belly <= 0 else {"n": deepest_belly}
			if _dialog:
				_dialog.z_index = 40
				var line: String = KIT.fill_text(tk, tvars)
				if line.strip_edges() == "":
					_dialog.say([tk], [], tvars, {tk: "Not yet."})
				else:
					_dialog.say([tk], [], tvars)
			KIT.cue(sfx, &"cabin.telescope")
		"Trunk":
			_on_trunk()
		"Cat":
			_on_cat()
		"Hatch":
			_on_room_door(room, "Hatch")


func _on_spot_hover(n: String, key: String, hit: Control) -> void:
	## Cabin slice 3: a door's label stays off that door's own sign and name plaque.
	var avoid: Array = []
	var p: Node = hit
	while p != null and not (p is CabinRoom):
		p = p.get_parent()
	if p != null:
		avoid = (p as CabinRoom).signs_for(n)
	## Will on: shelf hotspots say Will shelves, not "The Cabinet".
	var tag_key: String = key
	if key == "cabin.hot.cabinet" and _will_on():
		tag_key = COPY.unlock_key("cabin.hot.cabinet", true)
	if avoid.is_empty():
		show_hover_tag(tag_key, hit, {}, str(KEEPSAKE_NAMES.get(n, "")))
	else:
		show_hover_tag_clear(tag_key, hit, avoid, {}, str(KEEPSAKE_NAMES.get(n, "")))


func _on_spot_unhover(_n: String) -> void:
	hide_hover_tag()


func _on_map() -> void:
	## Opening the map ends the continue-mission / first-speech pointer beat.
	## Do NOT relocate Nib here — starting Run 2 after the key ring used to fire
	## nib.board.move.* over the combat wheel. Relocation waits for hall entry.
	clear_nib_pointer()
	_ask_held_map()


func _ask_held_map() -> void:
	held_map_wanted.emit()


func _campaign_ref():
	var host = get_parent()
	if host != null and host.get("_campaign") != null:
		return host._campaign
	return null


func _picker_open() -> bool:
	var host: Node = get_parent()
	if host == null:
		return false
	var picker = host.get("campaign_map")
	return picker != null and picker.has_method("is_picker_open") and bool(picker.is_picker_open())


func _authoring_desk_open() -> bool:
	if not is_inside_tree():
		return false
	for n in get_tree().get_nodes_in_group("authoring_overlay"):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


func _space_key(event: InputEvent) -> bool:
	if not event is InputEventKey:
		return false
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return false
	return key.keycode == KEY_SPACE or key.physical_keycode == KEY_SPACE


func _dismiss_locked_bubble() -> void:
	## Locked/psst tips ride CanvasLayer 230 — hide them before any modal paints under them.
	if _dialog != null and _dialog.has_method("hide_bubble"):
		_dialog.hide_bubble()


func _open_radio() -> void:
	_dismiss_locked_bubble()
	_overlay_name = "radio"
	_overlays.z_index = 40
	_radio.open_radio()


## Hide Trophy Wall progress chrome while Melodeon is open (Dec 24 audit screen 11).
func _set_melodeon_room_hud(on: bool) -> void:
	if _trophy_board != null and is_instance_valid(_trophy_board):
		_trophy_board.visible = on
		if on == false and _trophy_board.has_method("hide_item_tag"):
			_trophy_board.hide_item_tag()
	hide_hover_tag()


func _open_journal() -> void:
	_dismiss_locked_bubble()
	_overlay_name = "journal"
	_sync_playtest_fab()
	var tab := "bestiary" if met_monsters.size() > 0 else "items"
	_journal.open_journal(tab)


## Trophy Wall → Grandpa's Journal: open the matching Items/Bestiary entry in place.
func _open_journal_for_card(card_id: String) -> void:
	if _journal == null or card_id.strip_edges() == "":
		return
	_dismiss_locked_bubble()
	hide_hover_tag()
	if _trophy_board != null and _trophy_board.has_method("hide_item_tag"):
		_trophy_board.hide_item_tag()
	_overlay_name = "journal"
	_sync_playtest_fab()
	var is_monster: bool = false
	var mons: Variant = catalog.get("monsters", []) if typeof(catalog) == TYPE_DICTIONARY else []
	if typeof(mons) == TYPE_ARRAY:
		for raw in mons:
			if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == card_id:
				is_monster = true
				break
	var tab := "bestiary" if is_monster else "items"
	if _journal.has_method("open_entry"):
		_journal.open_entry(tab, card_id)
	else:
		_journal.open_journal(tab)


func _open_will() -> void:
	_dismiss_locked_bubble()
	_overlay_name = "will"
	_sync_playtest_fab()
	_will.open_will()
	## Opening the Will is reading the news: the Front Room ledger stops glowing.
	_ledger_mark_seen()


## --- Cabin slice 2: the standing Will ledger in the Front Room (scripts/cabin/will_ledger.gd). ---

## How long the ledger keeps glowing with nobody opening it, counted only while the
## Front Room is on screen and nothing else is going on.
const LEDGER_NEWS_S := 14.0
var _ledger_news: bool = false
var _ledger_news_left: float = 0.0


## The Will at a glance, for the ledger's page. {} while the Will is switched off.
func will_ledger_facts() -> Dictionary:
	if _will == null or not _will.has_method("ledger_facts"):
		return {}
	var f: Dictionary = _will.ledger_facts()
	if not f.is_empty():
		## Points earned since the player last looked here (0 on the very first look).
		f["gain"] = maxi(0, int(f.get("points", 0)) - will_ledger_seen) if will_ledger_seen >= 0 else 0
	return f


## The ledger asks this about twice a second (`dt` seconds since it last asked). True
## while there is Will progress the player has not seen at the ledger yet: more points
## than the last time they opened it or let its glow run out.
func will_ledger_news(dt: float = 0.0) -> bool:
	var f: Dictionary = will_ledger_facts()
	if f.is_empty():
		_ledger_news = false
		return false
	var points: int = int(f.get("points", 0))
	## First look ever, or the save started over: nothing to compare with, so no news.
	if will_ledger_seen < 0 or points < will_ledger_seen:
		will_ledger_seen = points
		_ledger_news = false
		return false
	if points > will_ledger_seen and not _ledger_news:
		_ledger_news = true
		_ledger_news_left = LEDGER_NEWS_S
	if _ledger_news:
		var watching: bool = visible and _int_root != null and _int_root.visible \
			and _current_room == "main" and not _busy()
		if watching:
			_ledger_news_left -= dt
			if _ledger_news_left <= 0.0:
				_ledger_mark_seen()
	return _ledger_news


## The news has been read (the Will was opened) or has had its time.
func _ledger_mark_seen() -> void:
	var f: Dictionary = will_ledger_facts()
	var was: bool = _ledger_news
	_ledger_news = false
	_ledger_news_left = 0.0
	if f.is_empty():
		return
	var points: int = int(f.get("points", 0))
	if points != will_ledger_seen or was:
		will_ledger_seen = points
		_save()
	var main_room = _rooms.get("main")
	if main_room != null and main_room.get("will_ledger") != null:
		main_room.will_ledger.set_news(false)


## True while the standing ledger is the Will's home on screen: the Front Room, with the
## Will switched on. The corner scroll stays put away there (see main.gd `_will_cabin_sync`).
func will_ledger_showing() -> bool:
	if not visible or _int_root == null or not _int_root.visible or _current_room != "main":
		return false
	var main_room = _rooms.get("main")
	return main_room != null and main_room.get("will_ledger") != null \
		and (main_room.will_ledger as CanvasItem).visible


func _on_nib() -> void:
	## Road overlay owns the first-run tutorial ask. Dummy still offers tip replay.
	## After Package E relocation, the hall hotspot also lands here.
	## "Psst. Over here." while a lesson was cut short: clicking Nib offers it again.
	if intro_seen and _gate_on() and _dialog != null:
		_lesson_offer_asked = false
		if _lesson_cut_short():
			await _offer_lesson_again()
			return
	var keys := ["nib.idle.1", "nib.idle.2", "nib.idle.3", "nib.idle.4", "nib.idle.5", "nib.idle.6"]
	var k: String = str(keys[nib_idle_index % keys.size()])
	nib_idle_index = (nib_idle_index + 1) % keys.size()
	_save()
	nib_talk(true)
	if _dialog:
		_dialog.say([k])
		await _dialog.finished
	nib_talk(false)
	if nib_idle_index in [1, 4, 0]:
		KIT.cue(sfx, &"speech.nib_chuckle")


func _on_locked_door() -> void:
	## Rattle any locked hotspot under the cursor if still hovering.
	_rattle_locked_hotspots()
	if _dialog == null:
		return
	_dialog.say(["cabin.locked.first"], ["cabin.locked.try", "cabin.locked.wait"])
	var ch: int = await _dialog.finished
	if ch == 0:
		_ask_held_map()


func _rattle_locked_hotspots() -> void:
	for room_id in _rooms.keys():
		var room = _rooms[room_id]
		if room == null or not ("spots" in room):
			continue
		var spots = room.spots
		if typeof(spots) != TYPE_DICTIONARY:
			continue
		for k in spots.keys():
			var hs = spots[k]
			if hs is CabinHotspot and (hs as CabinHotspot).locked and (hs as CabinHotspot).is_hot_hovering():
				## SFX already played by the clicked hotspot; visual only.
				(hs as CabinHotspot).play_rattle(false)
				return


func _on_cat() -> void:
	say_bubble("cabin.cat.line")
	KIT.cue(sfx, &"cabin.cat")
	if sfx and sfx.has_method("loop_start"):
		sfx.loop_start(&"amb.cat_purr", 0.0)
	_spawn_cat_heart_motes()
	var loft = _rooms.get("loft")
	if loft and loft.has_method("play_rub") and loft.play_rub():
		await loft.cat_sleep.animation_finished
	elif loft and loft.cat_sleep:
		var cat: AnimatedSprite2D = loft.cat_sleep
		if reduce_motion or JuiceUi.reduce_motion_enabled(self):
			return
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		## Squash 1.1/0.92 → 1.0 with 0.18 BACK.
		tw.tween_property(cat, "scale", Vector2(1.1, 0.92), 0.08)
		tw.tween_property(cat, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _cat != null and not (reduce_motion or JuiceUi.reduce_motion_enabled(self)):
		_cat.pivot_offset = Vector2(_cat.size.x * 0.5, _cat.size.y)
		var tw2 := create_tween()
		tw2.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw2.tween_property(_cat, "scale", Vector2(1.1, 0.92), 0.08)
		tw2.tween_property(_cat, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_side_door(room: String) -> void:
	await _on_room_door(room, "SideDoor")


func _on_left_door(room: String) -> void:
	await _on_room_door(room, "LeftDoor")


func _on_back_door(room: String) -> void:
	await _on_room_door(room, "BackDoor")


## Every door, the ladder and the hatch: a short beat on the thing clicked, then the pan.
## Doors swing open, the ladder gets two rung grips, the hatch just goes down.
func _on_room_door(room: String, node_name: String) -> void:
	var dest: String = str((DOOR_DEST.get(room, {}) as Dictionary).get(node_name, ""))
	if dest == "" or dest == room:
		return
	_sync_progress_doors()
	if not is_room_unlocked(dest):
		## pan_to says "locked" and leaves the view still.
		pan_to(dest)
		return
	var session: int = _cabin_session
	_nav_beat_until_ms = Time.get_ticks_msec() + 600
	if node_name == "Ladder":
		await _ladder_climb_beat(room)
	elif node_name != "Hatch":
		await _door_open_beat(room, node_name)
	_nav_beat_until_ms = 0
	## Anything that took the cabin over during the beat wins; never pan under it.
	if not visible or session != _cabin_session or not _int_root.visible or _current_room != room or _busy():
		return
	pan_to(dest)


## One frame-accurate timer (the stepped _wait rounds a short beat up by a third).
func _beat_wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _door_spot(room: String, node_name: String) -> CabinHotspot:
	var r = _rooms.get(room)
	if r == null or not ("spots" in r):
		return null
	var hs = r.spots.get(node_name, null)
	if hs is CabinHotspot and not (hs as CabinHotspot).locked:
		return hs as CabinHotspot
	return null


## The door opens before the view moves: the open-door art swings on its hinge with a
## warm spill of light, and stays open while the view walks through. A painted doorway
## (no door art) gets the spill only. Reduce motion: the art swap, no swing, no wait.
func _door_open_beat(room: String, node_name: String = "SideDoor") -> void:
	var hs: CabinHotspot = _door_spot(room, node_name)
	if hs == null:
		return
	KIT.cue(sfx, &"cabin.door_creak")
	var rm: bool = _cabin_rm()
	var old: Variant = hs.get_meta("door_beat_tw") if hs.has_meta("door_beat_tw") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).custom_step(10.0)
	## The hotspot's own click bounce also drives scale; the swing owns it from here.
	hs._kill_juice()
	hs.scale = Vector2.ONE
	var closed: Texture2D = hs.idle_tex
	var open_tex: Texture2D = KIT.load_tex("doors/side_door_open.png") if closed != null else null
	if open_tex != null:
		hs.texture = open_tex
		hs.position = hs.origin_native * PX
		hs.size = open_tex.get_size()
	var tw := hs.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hs.set_meta("door_beat_tw", tw)
	if rm:
		tw.tween_interval(0.5)
	else:
		_door_light_spill(hs)
		if open_tex != null:
			## Hinge on the wall side; the door narrows as it swings away from the viewer.
			var hinge_x: float = hs.size.x if hs.flip_h else 0.0
			hs.pivot_offset = Vector2(hinge_x, hs.size.y * 0.5)
			hs.scale = Vector2.ONE
			tw.tween_property(hs, "scale:x", 0.78, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(hs, "scale:x", 0.84, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		## Stay open until the view has left the room, then close out of sight.
		tw.tween_interval(PAN_SIDE_S + 0.1)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(hs):
			return
		hs.scale = Vector2.ONE
		hs.modulate = Color.WHITE
		if closed != null:
			hs.set_idle_tex(closed)
	)
	if not rm:
		await _beat_wait(DOOR_BEAT_S)


## Warm light through the opening door: a soft cream wash over the door, in and out.
func _door_light_spill(hs: CabinHotspot) -> void:
	var hit: Control = hs.get_node_or_null("Hit") as Control
	if hit == null:
		return
	var spill: ColorRect = hs.get_node_or_null("DoorSpill") as ColorRect
	if spill == null:
		spill = ColorRect.new()
		spill.name = "DoorSpill"
		spill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spill.z_index = 1
		hs.add_child(spill)
	## Door art: wash the door itself. Painted doorway: wash the clickable opening.
	if hs.texture != null:
		spill.position = Vector2.ZERO
		spill.size = hs.size
	else:
		spill.position = hit.position
		spill.size = hit.size
	spill.color = Color(1.0, 0.86, 0.55, 0.0)
	var tw := spill.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(spill, "color:a", 0.22, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spill, "color:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Workshop ladder: two quick rung grips (the ladder dips and springs back twice) with the
## climb sound, then the view goes up. Reduce motion: sound only, no wait.
func _ladder_climb_beat(room: String) -> void:
	var hs: CabinHotspot = _door_spot(room, "Ladder")
	_cue_ladder_climb()
	if hs == null or _cabin_rm():
		return
	var old: Variant = hs.get_meta("door_beat_tw") if hs.has_meta("door_beat_tw") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).custom_step(10.0)
	var base_y: float = hs.position.y
	var grip: float = LADDER_BEAT_S * 0.25
	var tw := hs.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hs.set_meta("door_beat_tw", tw)
	hs.modulate = Color(1.18, 1.1, 0.92, 1.0)
	for n in 2:
		tw.tween_property(hs, "position:y", base_y + 6.0, grip).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(hs, "position:y", base_y, grip).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(hs):
			hs.position.y = base_y
			hs.modulate = Color.WHITE
	)
	await _beat_wait(LADDER_BEAT_S)


func _on_chair() -> void:
	var any: bool = str(gear_worn.get("head", "")) != "" or str(gear_worn.get("eyes", "")) != "" or str(gear_worn.get("belt", "")) != ""
	if any and ROOM_MAIN.WEARABLES_ON:
		_hang(_gear_last if _gear_last != "" else "helm")
		return
	if _dialog:
		_dialog.say(["nib.chair"])


func _on_rug() -> void:
	if rug_secret_found:
		if _dialog:
			_dialog.say(["nib.rug.again"], [], {}, RUG_COPY)
		return
	await _play_rug_secret()


func _play_rug_secret() -> void:
	_room_busy = true
	var room = _rooms.get("main")
	var flask := TextureRect.new()
	flask.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flask.stretch_mode = TextureRect.STRETCH_KEEP
	flask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flask.z_index = 8
	var tex: Texture2D = tex_by_item.get(RUG_SECRET_ID, null)
	if tex == null:
		tex = load("res://assets/dungeon/items/poison_flask.png") as Texture2D
	flask.texture = tex
	flask.size = Vector2(16, 16) * PX * 2.0
	flask.pivot_offset = flask.size * 0.5
	flask.position = Vector2(48, 214) * PX
	flask.scale = Vector2(0.2, 0.2)
	flask.modulate = Color(0.55, 0.55, 0.55, 1.0)
	if room:
		room.add_child(flask)
	else:
		add_child(flask)
	KIT.cue(sfx, &"cabin.item_pop")
	var pop := create_tween()
	pop.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	pop.set_trans(Tween.TRANS_BACK)
	pop.set_ease(Tween.EASE_OUT)
	pop.tween_property(flask, "scale", Vector2.ONE, 0.35)
	pop.parallel().tween_property(flask, "modulate", Color.WHITE, 0.35)
	pop.parallel().tween_property(flask, "position:y", flask.position.y - 18.0 * PX, 0.35)
	await pop.finished
	if _dialog:
		_dialog.say(["nib.rug.1", "nib.rug.2"], [], {}, RUG_COPY)
		await _dialog.finished
	await _wait(0.55, true)
	KIT.cue(sfx, &"cabin.item_whoosh")
	var toss := create_tween()
	toss.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	toss.set_trans(Tween.TRANS_QUAD)
	toss.set_ease(Tween.EASE_IN)
	toss.tween_property(flask, "position", Vector2(520, 150) * PX, 0.7)
	toss.parallel().tween_property(flask, "rotation", TAU * 2.2, 0.7)
	toss.parallel().tween_property(flask, "scale", Vector2(0.7, 0.7), 0.7)
	await toss.finished
	if sfx and sfx.has_method("play"):
		sfx.play("error_big", -4.0)
	if is_instance_valid(flask):
		flask.queue_free()
	await _wait(0.4, true)
	if _dialog:
		_dialog.say(["nib.rug.3"], [], {}, RUG_COPY)
		await _dialog.finished
	rug_secret_found = true
	_save()
	await _show_system_banner(str(RUG_COPY["cabin.rug.unlock"]))
	_room_busy = false


func _show_system_banner(text: String) -> void:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	host.z_index = 9
	add_child(host)
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.color = Color("100e0c88")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(veil)
	var box: NinePatchRect = KIT.nine("ui/dialog_box_9.png", Vector2(KIT.DIALOG_PATCH_NATIVE, KIT.DIALOG_PATCH_NATIVE))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(box)
	var lab = KIT.raw_label(text, KIT.DIALOG_FONT, KIT.INK, true)
	box.add_child(lab)
	var sz: Vector2 = KIT.fit_bubble(box, lab, text, KIT.DIALOG_FONT)
	sz.x = maxf(sz.x, 220.0 * PX)
	box.size = sz
	lab.size = Vector2(sz.x - KIT.DIALOG_PATCH_NATIVE * PX * 2.0, sz.y - KIT.DIALOG_PATCH_NATIVE * PX * 2.0)
	lab.fit()
	box.position = Vector2((KIT.ROOM_W - box.size.x) * 0.5, KIT.ROOM_H * 0.42)
	KIT.cue(sfx, &"sting.unlock")
	host.set_meta("key_space", true)
	var done := false
	host.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			done = true
	)
	var t: float = 0.0
	while not done and t < 3.4:
		await get_tree().process_frame
		t += get_process_delta_time()
	if is_instance_valid(host):
		host.queue_free()


func _wear(piece: String) -> void:
	var slot: String = str(extra.get("gear_slots", {}).get(piece, ""))
	if slot == "":
		return
	var old: String = str(gear_worn.get(slot, ""))
	if old != "" and old != piece:
		gear_worn[slot] = ""
	gear_worn[slot] = piece
	_gear_last = piece
	KIT.cue(sfx, &"cabin.gear_take")
	_save()
	_refresh_rooms()
	if _rocking:
		_set_hero_frame("hero_rock", _rock_i)
	elif _hero and _hero.visible and _hero.texture:
		var path: String = String(_hero.texture.resource_path).get_file().get_basename()
		var fam: String = path.substr(0, path.rfind("_f")) if path.rfind("_f") >= 0 else ""
		var fi: int = int(path.get_slice("_f", 1)) if path.contains("_f") else 0
		if fam != "":
			_set_hero_frame(fam, fi)


func _hang(piece: String) -> void:
	var slot: String = str(extra.get("gear_slots", {}).get(piece, ""))
	if slot == "":
		return
	gear_worn[slot] = ""
	KIT.cue(sfx, &"cabin.gear_hang")
	_save()
	_refresh_rooms()
	if _rocking:
		_set_hero_frame("hero_rock", _rock_i)


## Keepsakes: one small thing on the front-room shelf for each trophy board filled to
## the last slot. Decoration and a Nib line only; never power.
const KEEPSAKE_NAMES := {
	"Keepsake_b1": "A sprout from Verdant Hollow",
	"Keepsake_b2": "A shard from Crystal Cavern",
	"Keepsake_b3": "An urn from Ashen Crypt",
	"Keepsake_b4": "A little anvil from Cinder Forge",
	"Keepsake_b5": "An orb from Shadow Abyss",
}
const KEEPSAKE_LINES := {
	"Keepsake_b1": "Every find from Verdant Hollow, home and dusted. The Hollow sent a sprout. Do not overwater it. Bartleby did.",
	"Keepsake_b2": "The whole Crystal Cavern board, filled. This shard hums at night. I have decided to find that charming.",
	"Keepsake_b3": "Ashen Crypt, complete. The urn is empty. I checked. Twice.",
	"Keepsake_b4": "Every last thing from Cinder Forge. The anvil is still warm. It will always be still warm.",
	"Keepsake_b5": "The Shadow Abyss, all of it, on our shelves. Do not stare into the orb. It stares back, and it is rude about it.",
}


## True once the trophy board for `which` ("b1".."b5") has been filled and its fanfare
## seen. "any" is true once any board has.
func board_keepsake_earned(which: String) -> bool:
	if _campaign_shell == null or typeof(_campaign_shell.state) != TYPE_DICTIONARY:
		return false
	var seen: Variant = _campaign_shell.state.get("board_complete_seen", [])
	if typeof(seen) != TYPE_ARRAY:
		return false
	if which == "any":
		return not (seen as Array).is_empty()
	return (seen as Array).has(which)


func _on_keepsake(node_name: String) -> void:
	var key: String = "cabin.keepsake." + node_name.trim_prefix("Keepsake_")
	if _dialog:
		_dialog.say([key], [], {}, {key: str(KEEPSAKE_LINES.get(node_name, ""))})
	KIT.cue(sfx, &"cabin.geode_chime")


func _on_geode() -> void:
	_geode_line = 1 - _geode_line
	var k: String = "cabin.geode.line.1" if _geode_line == 0 else "cabin.geode.line.2"
	if _dialog:
		_dialog.say([k])
	KIT.cue(sfx, &"cabin.geode_chime")


func _on_drawer() -> void:
	if not ending_seen:
		KIT.cue(sfx, &"cabin.drawer_stuck")
		await _play_drawer_rattle()
		drawer_stuck_index = (drawer_stuck_index + 1) % 3
		_save()
		if _dialog:
			_dialog.say(["drawer.stuck.%d" % (drawer_stuck_index if drawer_stuck_index > 0 else 3)])
		return
	KIT.cue(sfx, &"cabin.drawer_open")
	await _play_drawer_open()
	if not drawer_opened:
		drawer_opened = true
		_save()
		_refresh_rooms()
		if _dialog:
			_dialog.say(["drawer.open.nib"])
			await _dialog.finished
	_overlay_name = "drawer"
	_drawer.open_drawer()


func _drawer_hotspot() -> CabinHotspot:
	var study = _rooms.get("study")
	if study == null:
		return null
	var hs = study.spots.get("Drawer", null)
	if hs is CabinHotspot:
		return hs
	return null


func _play_drawer_rattle() -> void:
	var hs: CabinHotspot = _drawer_hotspot()
	if hs == null:
		return
	var rels := [
		"props/desk_drawer_rattle_f0.png",
		"props/desk_drawer_rattle_f1.png",
		"props/desk_drawer_rattle_f2.png",
		"props/desk_drawer_rattle_f0.png",
	]
	if KIT.load_tex(rels[0]) == null:
		return
	var rest: Texture2D = hs.idle_tex
	var origin := Vector2(200, 166)
	for rel in rels:
		var tex: Texture2D = KIT.load_tex(str(rel))
		if tex:
			hs.texture = tex
			hs.position = origin * PX
			hs.size = tex.get_size()
		await _wait(0.06)
	if rest:
		hs.set_idle_tex(rest)


func _play_drawer_open() -> void:
	var hs: CabinHotspot = _drawer_hotspot()
	if hs == null:
		return
	var rels := [
		"props/desk_drawer_open_f0.png",
		"props/desk_drawer_open_f1.png",
		"props/desk_drawer_open_f2.png",
		"props/desk_drawer_open_f3.png",
	]
	if KIT.load_tex(rels[0]) == null:
		return
	var origin := Vector2(198, 163)
	for i in rels.size():
		var tex: Texture2D = KIT.load_tex(str(rels[i]))
		if tex:
			hs.texture = tex
			hs.position = origin * PX
			hs.size = tex.get_size()
		await _wait(0.09)
	# Hold f3 while close-up is up; overlay open follows.


func _on_take_geode() -> void:
	geode_on_mantel = true
	_save()
	pan_to("main")
	_refresh_rooms()
	if _dialog:
		_dialog.say(["drawer.taken.nib"])


func _on_drawer_note() -> void:
	var note: Dictionary = lore.get("drawer_note", {})
	_overlay_name = "letter"
	_card.open_card("drawer.note", KIT.named(str(note.get("body", ""))), "cabin.trunk.close")
	KIT.cue(sfx, &"cabin.scroll")


func _on_dummy() -> void:
	KIT.cue(sfx, &"cabin.dummy")
	await _play_dummy_tilt()
	if _dialog:
		_dialog.say(["cabin.dummy.ask"], ["cabin.dummy.yes", "cabin.dummy.no"])
		var ch: int = await _dialog.finished
		if ch == 0:
			return_room = "workshop"
			tutorial_wanted.emit()


func _play_dummy_tilt() -> void:
	var shop = _rooms.get("workshop")
	if shop == null:
		return
	var hs = shop.spots.get("Dummy", null)
	if hs == null or not (hs is CabinHotspot):
		return
	var idle: Texture2D = hs.idle_tex if hs.idle_tex else KIT.load_tex("props/dummy.png")
	var tilt_l: Texture2D = KIT.load_tex("props/dummy_tilt_l.png")
	var tilt_r: Texture2D = KIT.load_tex("props/dummy_tilt_r.png")
	if tilt_l == null or tilt_r == null:
		return
	var seq: Array = [idle, tilt_l, tilt_r, tilt_l, idle]
	for tex in seq:
		if tex:
			hs.texture = tex
			hs.position = hs.origin_native * PX
			hs.size = tex.get_size()
		await _wait(0.07)
	if idle:
		hs.set_idle_tex(idle)


func _open_gazette() -> void:
	KIT.cue(sfx, &"cabin.scroll")
	hide_hover_tag()
	if _gazette == null:
		_gazette = GAZETTE.new()
		_gazette.setup()
		_gazette.closed.connect(func() -> void:
			_overlay_name = ""
			hide_hover_tag()
			var shop_g = _rooms.get("workshop", null)
			if shop_g != null and shop_g.has_method("refresh_gazette_ribbon"):
				shop_g.refresh_gazette_ribbon()
		)
		_gazette.issue_opened.connect(func(issue_id: String) -> void:
			mark_gazette_read(issue_id)
		)
		add_child(_gazette)
	_overlay_name = "gazette"
	_gazette.open_latest()


func _open_brag() -> void:
	KIT.cue(sfx, &"cabin.brag")
	var p: Vector2i = cabinet_progress()
	## A row shows once it has something in it (Nathan, 2026-12-20). The counting lives in
	## scripts/cabin/brag_meter.gd (#771), including Lantern carry. Hide-empty is there too.
	var lines: Array[String] = BRAG.rows({
		"delves": int(counters.get("delves", 0)),
		"hauls": int(counters.get("hauls", 0)),
		"deepest": deepest_belly,
		"home": p.x,
		"home_total": p.y,
		"met": met_monsters.size(),
		"met_total": BRAG.monster_pool(catalog.get("monsters", []), CAMPAIGN_SHELL.read_json("res://data/runtime.json").get("monsters", []), met_monsters),
		"lantern": lantern_best,
	})
	## Personal bests from #704 that fit on the dial. Fewest Spins fills a journal page.
	lines.append_array(RUN_BESTS.number_lines(bests, ["items", "clean", "streak", "endless"]))
	if not RUN_BESTS.spin_lines(bests).is_empty():
		lines.append(KIT.copy_text("cabin.brag.more"))
	_overlay_name = "brag"
	_card.open_card("cabin.brag.title", "\n".join(PackedStringArray(lines)), "cabin.brag.close")


## The areas' names in mountain order.
func _area_names() -> Array:
	var out: Array = []
	var rules: Dictionary = _biome_rules()
	for raw in CAMPAIGN_SHELL.biomes_of(rules):
		if typeof(raw) == TYPE_DICTIONARY:
			out.append(CAMPAIGN_SHELL.biome_name(rules, str((raw as Dictionary).get("id", ""))))
	return out


func _open_patents() -> void:
	KIT.cue(sfx, &"cabin.scroll")
	_overlay_name = "patents"
	_card.open_card("cabin.credits.title", KIT.copy_text("cabin.credits.body"), "cabin.credits.close")


## B04 / Visual Picker: workshop door + cabinet open the Co-Designer Credits room.
## Title-screen Credits and Patents Pending stay on their parchment cards.
func _open_designed_with() -> void:
	## A wooden plaque knock and a gentle chime (was the paper scroll sound).
	KIT.cue(sfx, &"cabin.designed_with_enter")
	_dismiss_locked_bubble()
	hide_hover_tag()
	if _codesigner == null:
		## Fallback if overlays built before the room script existed.
		_overlay_name = "designed_with"
		_card.open_card("cabin.designed_with.title", DESIGNED_WITH.cabinet_text(catalog), "cabin.credits.close")
		return
	## Already walking in, or already inside: nothing more to do.
	if _dw_busy or _codesigner.visible:
		return
	_overlay_name = "codesigner"
	## Cabin slice 2: from the Workshop the player walks in through the doorway. From
	## anywhere else (dev poses) there is no door on screen, so the hall just opens.
	if visible and is_inside_tree() and _int_root != null and _int_root.visible and _current_room == "workshop":
		_dw_walk_in()
		return
	_codesigner.open_room(catalog, art)


## --- Cabin slice 2: Designed with Friends is a room off the Workshop. Going in, the
## door opens, the view moves into the doorway and the warm dark of the door frame
## passes over it, and the hall comes up on the far side. Coming back is the same walk
## the other way. Reduce Motion: a short fade, no movement. ---

const DW_ZOOM := 1.34
const DW_IN_S := 0.44
const DW_VEIL_S := 0.22
const DW_OUT_S := 0.36
const DW_RM_S := 0.12
var _dw_busy: bool = false
var _dw_token: int = 0
var _dw_veil: ColorRect
var _dw_tw: Tween


## True while the walk in or out of Designed with Friends is playing.
func _dw_walking() -> bool:
	return _dw_busy


func _dw_veil_node() -> ColorRect:
	if _dw_veil == null or not is_instance_valid(_dw_veil):
		_dw_veil = ColorRect.new()
		_dw_veil.name = "DoorwayVeil"
		## The inside of a door frame by candlelight, not black.
		_dw_veil.color = Color("160d08")
		_dw_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_dw_veil.z_index = 80
		_dw_veil.visible = false
		_dw_veil.modulate.a = 0.0
		_dw_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_dw_veil)
	return _dw_veil


## The Workshop's Designed with Friends door, as a point on screen.
func _dw_door_point() -> Vector2:
	var hs: CabinHotspot = _door_spot("workshop", "CodesignerDoor")
	var room = _rooms.get("workshop")
	if hs == null or room == null:
		return Vector2(ROOM_W, ROOM_H) * 0.5
	return (room as Control).position + hs.origin_native * PX + hs.size * 0.5 + (_rooms_host.position as Vector2)


func _dw_tween() -> Tween:
	if _dw_tw != null and _dw_tw.is_valid():
		_dw_tw.kill()
	_dw_tw = create_tween()
	_dw_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_dw_tw.set_parallel(true)
	return _dw_tw


## Stops a walk in mid-step and puts the view back as it was. Safe to call any time.
func _dw_abort() -> void:
	_dw_token += 1
	if _dw_tw != null and _dw_tw.is_valid():
		_dw_tw.kill()
	_dw_tw = null
	if _rooms_clip != null:
		_rooms_clip.scale = Vector2.ONE
	if _codesigner != null:
		_codesigner.scale = Vector2.ONE
		_codesigner.modulate.a = 1.0
	if _dw_veil != null and is_instance_valid(_dw_veil):
		_dw_veil.visible = false
		_dw_veil.modulate.a = 0.0
		_dw_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _dw_busy:
		_dw_busy = false
		if _overlay_name == "codesigner" and (_codesigner == null or not _codesigner.visible):
			_overlay_name = ""


func _dw_stale(token: int, session: int) -> bool:
	return token != _dw_token or session != _cabin_session or not visible or not is_inside_tree()


func _dw_walk_in() -> void:
	_dw_abort()
	var token: int = _dw_token
	var session: int = _cabin_session
	_dw_busy = true
	var veil: ColorRect = _dw_veil_node()
	veil.modulate.a = 0.0
	veil.visible = true
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	if _cabin_rm():
		_dw_tween().tween_property(veil, "modulate:a", 1.0, DW_RM_S)
		await _beat_wait(DW_RM_S)
		if _dw_stale(token, session):
			return
		_codesigner.open_room(catalog, art)
		_overlay_name = "codesigner"
		_dw_tween().tween_property(veil, "modulate:a", 0.0, DW_RM_S)
		await _beat_wait(DW_RM_S)
		if _dw_stale(token, session):
			return
		_dw_abort()
		return
	## The door swings open (its own creak and spill of light), then the steps through.
	await _door_open_beat("workshop", "CodesignerDoor")
	if _dw_stale(token, session):
		return
	KIT.cue(sfx, &"cabin.pan")
	_rooms_clip.pivot_offset = _dw_door_point() - (_rooms_clip.position as Vector2)
	var tw: Tween = _dw_tween()
	tw.tween_property(_rooms_clip, "scale", Vector2.ONE * DW_ZOOM, DW_IN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(veil, "modulate:a", 1.0, DW_VEIL_S).set_delay(DW_IN_S - DW_VEIL_S)
	await _beat_wait(DW_IN_S)
	if _dw_stale(token, session):
		return
	_rooms_clip.scale = Vector2.ONE
	_codesigner.open_room(catalog, art)
	_overlay_name = "codesigner"
	## The hall arrives from its own doorway on the left wall.
	if _codesigner.has_method("return_door_rect"):
		_codesigner.pivot_offset = (_codesigner.return_door_rect() as Rect2).get_center()
	_codesigner.scale = Vector2.ONE * 1.07
	tw = _dw_tween()
	tw.tween_property(_codesigner, "scale", Vector2.ONE, DW_OUT_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(veil, "modulate:a", 0.0, DW_OUT_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _beat_wait(DW_OUT_S)
	if _dw_stale(token, session):
		return
	_dw_abort()


## Leaving the hall: back out through its doorway into the Workshop.
func _leave_designed_with() -> void:
	if _codesigner == null or not _codesigner.visible or _dw_busy:
		return
	hide_hover_tag()
	var to_workshop: bool = visible and is_inside_tree() and _int_root != null and _int_root.visible and _current_room == "workshop"
	if not to_workshop:
		_codesigner.close()
		return
	_dw_abort()
	var token: int = _dw_token
	var session: int = _cabin_session
	_dw_busy = true
	var veil: ColorRect = _dw_veil_node()
	veil.modulate.a = 0.0
	veil.visible = true
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	if _cabin_rm():
		_dw_tween().tween_property(veil, "modulate:a", 1.0, DW_RM_S)
		await _beat_wait(DW_RM_S)
		if _dw_stale(token, session):
			return
		_codesigner.close()
		_dw_tween().tween_property(veil, "modulate:a", 0.0, DW_RM_S)
		await _beat_wait(DW_RM_S)
		if _dw_stale(token, session):
			return
		_dw_abort()
		return
	KIT.cue(sfx, &"cabin.pan")
	if _codesigner.has_method("return_door_rect"):
		_codesigner.pivot_offset = (_codesigner.return_door_rect() as Rect2).get_center()
	var tw: Tween = _dw_tween()
	tw.tween_property(_codesigner, "scale", Vector2.ONE * 1.07, DW_VEIL_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(veil, "modulate:a", 1.0, DW_VEIL_S)
	await _beat_wait(DW_VEIL_S)
	if _dw_stale(token, session):
		return
	_codesigner.scale = Vector2.ONE
	_codesigner.close()
	## Back in the Workshop, close to the door, which stands open and then shuts behind.
	_rooms_clip.pivot_offset = _dw_door_point() - (_rooms_clip.position as Vector2)
	_rooms_clip.scale = Vector2.ONE * DW_ZOOM
	_door_open_beat("workshop", "CodesignerDoor")
	tw = _dw_tween()
	tw.tween_property(_rooms_clip, "scale", Vector2.ONE, DW_IN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(veil, "modulate:a", 0.0, DW_OUT_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _beat_wait(DW_IN_S)
	if _dw_stale(token, session):
		return
	_dw_abort()


## Public for selftests / harness — enter the Co-Designer room from workshop.
func open_codesigner_room() -> void:
	_open_designed_with()


func _on_bed() -> void:
	KIT.cue(sfx, &"cabin.bed")
	if _dialog == null:
		return
	if _dialog.is_open() and not _dialog.has_choices():
		_dialog.advance()
		return
	_dialog.z_index = 40
	if OS.has_feature("web"):
		_dialog.say(["cabin.bed.web"])
		await _dialog.finished
		return
	_dialog.say(["cabin.bed.ask"], ["cabin.bed.yes", "cabin.bed.no"])
	var ch: int = await _dialog.finished
	if ch == 0:
		quit_wanted.emit()


func _on_trunk() -> void:
	KIT.cue(sfx, &"cabin.trunk")
	trunk_open = true
	_refresh_rooms()
	var unlocked: Array = []
	var p: Vector2i = cabinet_progress()
	var pct: int = 0 if p.y <= 0 else int(round(100.0 * float(p.x) / float(p.y)))
	for letter in lore.get("letters", []):
		if typeof(letter) != TYPE_DICTIONARY:
			continue
		if pct >= int(letter.get("unlock_pct", 100)):
			unlocked.append(letter)
	if unlocked.is_empty():
		if _dialog:
			_dialog.say(["cabin.trunk.empty"])
		return
	var pick: Dictionary = unlocked[unlocked.size() - 1]
	var lid: String = str(pick.get("id", ""))
	if lid != "" and not letters_read.has(lid):
		letters_read.append(lid)
		_save()
	_overlay_name = "letter"
	_card.open_card("", KIT.named(str(pick.get("body", ""))), "cabin.trunk.close")
	_card._title.text = KIT.named(str(pick.get("title", "")))


func _close_top_overlay() -> bool:
	## Cabin slice 2: Escape during the walk into Designed with Friends turns back; once
	## inside, it walks out through the doorway like the door and the button do.
	if _dw_busy:
		_dw_abort()
		if _codesigner != null and _codesigner.visible:
			_codesigner.close()
		_overlay_name = ""
		return true
	if _codesigner != null and _codesigner.visible and visible and _int_root != null and _int_root.visible \
			and _current_room == "workshop" and is_inside_tree():
		_leave_designed_with()
		return true
	if _gazette != null and _gazette.is_open():
		_gazette.close_card()
		_overlay_name = ""
		return true
	for o in [_codesigner, _journal, _will, _drawer, _card, _radio]:
		if o and o.visible:
			if o.has_method("close"):
				o.close()
			elif o.has_method("close_card"):
				o.close()
			_overlay_name = ""
			return true
	return false


func _ensure_hero_layers() -> void:
	if _hero == null:
		return
	## Draw order (back → front): lap cat, rope, goggles, cap, helm.
	for piece in ["cat", "rope", "goggles", "cap", "helm"]:
		if _hero_layers.has(piece) and is_instance_valid(_hero_layers[piece]):
			continue
		var spr := Sprite2D.new()
		spr.name = "Gear_%s" % piece
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = false
		spr.offset = Vector2.ZERO
		spr.flip_h = _hero.flip_h
		spr.position = Vector2.ZERO
		_hero.add_child(spr)
		_hero_layers[piece] = spr


func _set_wide_offset(on: bool) -> void:
	_hero.offset = Vector2(-8, -8) * PX if on else Vector2.ZERO
	for piece in _hero_layers.keys():
		var layer: Sprite2D = _hero_layers[piece]
		if layer == null:
			continue
		## Rock wearables use their own local offset; only wide sack families share hero offset.
		if piece == "cat":
			continue
		layer.offset = _hero.offset


## Current Sprout walk/idle (anim/player). Exterior walk-in used the old 128²
## hero_walk_* sheets and read as the worse model in the void.
const SPROUT_RUN := "res://assets/dungeon/anim/player/sprout_run_f%d.png"
## Horizontal cabin return / exterior walk uses side-profile run (same as Rope Exit
## portal run-in). Front `sprout_run` faces the camera and reads wrong sideways.
const SPROUT_SIDE_RUN := "res://assets/dungeon/anim/player/sprout_side_run_f%d.png"
const SPROUT_IDLE := "res://assets/dungeon/anim/player/sprout_idle_f%d.png"
const SPROUT_SIDE_IDLE := "res://assets/dungeon/anim/player/sprout_side_idle_f%d.png"
## Old hero sheets were 128²; Wave 1.5 sprout_run/idle are uniform 64² → 2× to match.
const ROOM_MAIN := preload("res://scripts/cabin/room_main.gd")
const SPROUT_WALK_SCALE := 128.0 / 64.0
const SPROUT_IDLE_SCALE := 128.0 / 64.0
const SPROUT_SIDE_IDLE_FPS := 5.0
const SPROUT_SIDE_IDLE_S := 1.0 / SPROUT_SIDE_IDLE_FPS

## Rock wearables: measured on 128×128 `hero_rock_f1.png` (top-left origin).
## Deltas are relative to f1 for f0..f3.
const ROCK_WEAR_DELTA := {
	0: Vector2(-7, 0),
	1: Vector2(0, 0),
	2: Vector2(9, 3),
	3: Vector2(0, 0),
}
## piece → anchor in hero space, local point inside the cropped atlas, scale, crop region.
## helm/cap/cat local = bottom-center; goggles/rope local = center.
## Anchors measured on 128×128 `hero_rock_f1.png` (Wave 2 Priority 2).
const ROCK_WEAR_SPEC := {
	## Anchors from Priority 2 rock art. Lap cat sits low on the lap — never over Sprout's face.
	"helm": {"anchor": Vector2(58, 12), "local": Vector2(36, 19), "scale": 48.0 / 72.0, "region": Rect2(20, 0, 72, 20)},
	"cap": {"anchor": Vector2(58, 12), "local": Vector2(34, 19), "scale": 48.0 / 68.0, "region": Rect2(16, 0, 68, 20)},
	"goggles": {"anchor": Vector2(70, 32), "local": Vector2(23.5, 7.5), "scale": 34.0 / 48.0, "region": Rect2(28, 32, 48, 16)},
	"rope": {"anchor": Vector2(66, 66), "local": Vector2(18, 14), "scale": 1.0, "region": Rect2(60, 60, 36, 28)},
	## Cat top ≈ y 68 in 128 hero space (below face ~0–40); smaller so face + cat both read.
	"cat": {"anchor": Vector2(74, 102), "local": Vector2(20, 47), "scale": 0.72, "region": Rect2(12, 12, 40, 48)},
}


func _wear_crop(piece: String, cat_frame: int = 0) -> Texture2D:
	var key: String = piece if piece != "cat" else "cat_%d" % clampi(cat_frame, 0, 3)
	if _wear_atlas.has(key) and _wear_atlas[key] != null:
		return _wear_atlas[key]
	var spec: Dictionary = ROCK_WEAR_SPEC.get(piece, {})
	if spec.is_empty():
		return null
	var src: Texture2D = null
	if piece == "cat":
		src = _home("cat_idle_f%d" % clampi(cat_frame, 0, 3))
	else:
		src = KIT.load_tex("hero/gear/%s/hero_rock_f1.png" % piece)
	if src == null:
		_wear_atlas[key] = null
		return null
	var at := AtlasTexture.new()
	at.atlas = src
	at.region = spec["region"]
	_wear_atlas[key] = at
	return at


func _place_rock_wear(layer: Sprite2D, piece: String, frame_i: int) -> void:
	var spec: Dictionary = ROCK_WEAR_SPEC.get(piece, {})
	if spec.is_empty() or layer == null:
		return
	## Soft tail flick on the forward rock; otherwise sit still.
	var cat_frame: int = 2 if piece == "cat" and frame_i == 2 else 0
	var crop: Texture2D = _wear_crop(piece, cat_frame)
	if crop == null:
		layer.texture = null
		return
	var delta: Vector2 = ROCK_WEAR_DELTA.get(frame_i, Vector2.ZERO)
	var s: float = float(spec["scale"])
	var local: Vector2 = spec["local"]
	var anchor: Vector2 = spec["anchor"]
	layer.texture = crop
	layer.centered = false
	layer.offset = Vector2.ZERO
	layer.scale = Vector2(s, s)
	## Anchor is in 128×128 hero space; local is inside the cropped atlas before scale.
	layer.position = anchor + delta - local * s
	layer.flip_h = _hero.flip_h


func _set_hero_frame(family: String, i: int) -> void:
	_ensure_hero_layers()
	var tex: Texture2D = null
	var use_sprout := false
	var sprout_scale := 1.0
	if family.begins_with("hero_walk"):
		## Prefer side-run for left/right cabin walks; fall back to front run.
		var side_path: String = SPROUT_SIDE_RUN % clampi(i, 0, 3)
		if ResourceLoader.exists(side_path):
			tex = load(side_path) as Texture2D
			use_sprout = tex != null
			sprout_scale = SPROUT_WALK_SCALE
		if tex == null:
			var run_path: String = SPROUT_RUN % clampi(i, 0, 3)
			if ResourceLoader.exists(run_path):
				tex = load(run_path) as Texture2D
				use_sprout = tex != null
				sprout_scale = SPROUT_WALK_SCALE
	elif family == "hero_side_idle":
		var side_path: String = SPROUT_SIDE_IDLE % clampi(i, 0, 3)
		if ResourceLoader.exists(side_path):
			tex = load(side_path) as Texture2D
			use_sprout = tex != null
			sprout_scale = SPROUT_IDLE_SCALE
		if tex == null:
			var idle_fb: String = SPROUT_IDLE % clampi(i, 0, 3)
			if ResourceLoader.exists(idle_fb):
				tex = load(idle_fb) as Texture2D
				use_sprout = tex != null
				sprout_scale = SPROUT_IDLE_SCALE
	elif family == "hero_idle_blink" or family == "hero_idle_loot":
		var idle_path: String = SPROUT_IDLE % clampi(i, 0, 3)
		if ResourceLoader.exists(idle_path):
			tex = load(idle_path) as Texture2D
			use_sprout = tex != null
			sprout_scale = SPROUT_IDLE_SCALE
	if tex == null:
		var rel: String = "hero/%s_f%d.png" % [family, i]
		tex = _home(rel)
		if tex == null:
			tex = _home("%s_f%d" % [family, i])
	if tex:
		_hero.texture = tex
	if use_sprout:
		## Uniform scale from native texture aspect — never squash.
		_hero.scale = Vector2(sprout_scale, sprout_scale)
	elif family == "hero_rock":
		## Wave 2 Priority 1 (Nathan swap): ~140 px seated height beside 156 px Nib.
		## Preserve exact texture aspect with uniform Vector2(s, s).
		var rs: float = KIT.SCALE_SPROUT_ROCK
		if tex != null and tex.get_height() > 0:
			## Target content height 140 px from the live texture (handles non-128 sheets).
			rs = 140.0 / float(tex.get_height())
		_hero.scale = Vector2(rs, rs)
	else:
		_hero.scale = Vector2.ONE
	var head: String = str(gear_worn.get("head", ""))
	var rock_wear: bool = family == "hero_rock" and ROOM_MAIN.WEARABLES_ON and not use_sprout
	for piece in ["cat", "rope", "goggles", "cap", "helm"]:
		var layer: Sprite2D = _hero_layers.get(piece)
		if layer == null:
			continue
		layer.flip_h = _hero.flip_h
		## Walk/idle Sprout sheets have no gear. Hide everywhere wearables are off.
		if use_sprout or not ROOM_MAIN.WEARABLES_ON:
			layer.texture = null
			layer.position = Vector2.ZERO
			layer.scale = _hero.scale
			layer.offset = _hero.offset
			layer.centered = _hero.centered
			continue
		if piece == "cat":
			if rock_wear:
				_place_rock_wear(layer, "cat", clampi(i, 0, 3))
			else:
				layer.texture = null
				layer.position = Vector2.ZERO
			continue
		var slot: String = str(extra.get("gear_slots", {}).get(piece, ""))
		var worn: bool = str(gear_worn.get(slot, "")) == piece
		if piece == "cap" or piece == "helm":
			worn = worn and head == piece
		if not worn:
			layer.texture = null
			layer.position = Vector2.ZERO
			continue
		if rock_wear:
			_place_rock_wear(layer, piece, clampi(i, 0, 3))
			continue
		## Legacy families still use the pre-composited 128 overlays at (0,0).
		layer.centered = _hero.centered
		layer.offset = _hero.offset
		layer.position = Vector2.ZERO
		layer.scale = _hero.scale
		layer.texture = KIT.load_tex("hero/gear/%s/%s_f%d.png" % [piece, family, i])


func _walk_family(loot: bool) -> String:
	if _homecoming_kind == "loss":
		return "hero_walk_sad"
	return "hero_walk_loot" if loot else "hero_walk"


func _start_rock() -> void:
	_stop_rock()
	if _rock:
		_rock.stop()
		_rock.visible = false
	_show_empty_chair(false)
	_set_idle_hero_visible(false)
	var main_room = _rooms.get("main")
	_host_hero(main_room if main_room else _int_root)
	_hero.visible = true
	_hero.z_index = 4
	_hero.flip_h = false
	_set_wide_offset(false)
	## Wave 2 Priority 1: rock origin keeps feet/bottom near y=945 at SCALE_SPROUT_ROCK.
	_place_hero(KIT.MAIN_ROCK_ORIGIN_NATIVE)
	_rocking = true
	_rock_i = 1
	_set_hero_frame("hero_rock", _rock_i)
	_beat = "rock"
	_tick_rock()


func _tick_rock() -> void:
	if not _rocking or not visible:
		return
	var t := get_tree().create_timer(0.25, true, true, true)
	t.timeout.connect(func() -> void:
		if not _rocking or not visible:
			return
		_rock_i = (_rock_i + 1) % 4
		_set_hero_frame("hero_rock", _rock_i)
		if _rock_i == 0:
			KIT.cue(sfx, &"cabin.rock")
		_tick_rock()
	, CONNECT_ONE_SHOT)


func _tick_arrive_side_idle() -> void:
	if not _arrive_side_idle or not visible:
		return
	var t := get_tree().create_timer(SPROUT_SIDE_IDLE_S, true, true, true)
	t.timeout.connect(func() -> void:
		if not _arrive_side_idle or not visible:
			return
		_arrive_side_i = (_arrive_side_i + 1) % 4
		_set_hero_frame("hero_side_idle", _arrive_side_i)
		_tick_arrive_side_idle()
	, CONNECT_ONE_SHOT)


func _stop_rock() -> void:
	_rocking = false
	_arrive_side_idle = false
	if _rock:
		_rock.stop()
		_rock.visible = false


func debug_hero_family(family: String, i: int, flip: bool = false) -> void:
	_stop_rock()
	_set_idle_hero_visible(false)
	if _rock:
		_rock.visible = false
	var main_room = _rooms.get("main")
	if main_room:
		_host_hero(main_room)
	_hero.visible = true
	_hero.flip_h = flip
	var wide: bool = family == "hero_sack_dump" or family == "hero_sack_shake"
	var drop: bool = family == "hero_drop_sack"
	var seated: bool = family == "hero_sit" or family == "hero_rock"
	_set_wide_offset(wide)
	if seated:
		_show_empty_chair(false)
		if family == "hero_rock":
			_place_hero(KIT.MAIN_ROCK_ORIGIN_NATIVE)
		else:
			_place_hero(Vector2(10, 205))
	else:
		_show_empty_chair(true)
		_place_hero(Vector2(70, 205) if (wide or drop) else Vector2(80, 205))
	_set_hero_frame(family, i)


func debug_win_dump() -> void:
	debug_hero_family("hero_sack_dump", 2, false)
	_place_debug_loot(false)
	_spawn_hall_glow(false)


func debug_win_fly() -> void:
	debug_hero_family("hero_sack_dump", 2, false)
	_place_debug_loot(true)
	_spawn_hall_glow(false)


func debug_drop_sack(frame: int = 2) -> void:
	debug_hero_family("hero_drop_sack", clampi(frame, 0, 3), true)


func debug_run_door_open(_frame: int = 2) -> void:
	pass


func debug_side_door_open(room_id: String = "main") -> void:
	var r = _rooms.get(room_id)
	if r == null:
		return
	var hs = r.spots.get("SideDoor", null)
	if hs == null or not (hs is CabinHotspot):
		return
	var tex: Texture2D = KIT.load_tex("doors/side_door_open.png")
	if tex:
		hs.texture = tex
		hs.position = hs.origin_native * PX
		hs.size = tex.get_size()


func debug_drawer_rattle_frame(frame: int = 1) -> void:
	var hs: CabinHotspot = _drawer_hotspot()
	if hs == null:
		return
	var tex: Texture2D = KIT.load_tex("props/desk_drawer_rattle_f%d.png" % clampi(frame, 0, 2))
	if tex:
		hs.texture = tex
		hs.position = Vector2(200, 166) * PX
		hs.size = tex.get_size()


func debug_drawer_open_frame(frame: int = 3) -> void:
	var hs: CabinHotspot = _drawer_hotspot()
	if hs == null:
		return
	var tex: Texture2D = KIT.load_tex("props/desk_drawer_open_f%d.png" % clampi(frame, 0, 3))
	if tex:
		hs.texture = tex
		hs.position = Vector2(198, 163) * PX
		hs.size = tex.get_size()


func debug_dummy_tilt(side: String = "l") -> void:
	var shop = _rooms.get("workshop")
	if shop == null:
		return
	var hs = shop.spots.get("Dummy", null)
	if hs == null or not (hs is CabinHotspot):
		return
	var rel: String = "props/dummy_tilt_l.png" if side != "r" else "props/dummy_tilt_r.png"
	var tex: Texture2D = KIT.load_tex(rel)
	if tex:
		hs.texture = tex
		hs.position = hs.origin_native * PX
		hs.size = tex.get_size()


func debug_new_burst() -> void:
	pass


func _item_spr_scale(tex: Texture2D, mul: float = 1.0) -> Vector2:
	var w: float = float(tex.get_width()) if tex else 16.0
	var s: float = 64.0 / maxf(w, 1.0)
	return Vector2(s, s) * mul


func _place_debug_loot(flying: bool) -> void:
	if _new_ids.is_empty():
		_new_ids = ["net", "lantern", "caltrops"]
	if _held_ids.is_empty():
		_held_ids = ["throwing_knife", "shield", "net", "lantern", "caltrops"]
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var from: Vector2 = _pt(69, 231)
	var i: int = 0
	for id3 in _new_ids:
		var tex: Texture2D = tex_by_item.get(str(id3), null)
		if tex == null and art:
			tex = art.item_tex(str(id3))
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = true
		spr.z_index = 7
		spr.name = "DebugLoot%s" % i
		spr.add_to_group("debug_fx")
		spr.scale = _item_spr_scale(tex, 1.35)
		if flying:
			spr.position = from + Vector2(280.0 + float(i) * 110.0, -90.0 - float(i) * 36.0)
		else:
			spr.position = from + Vector2(float(i) * 36.0 - 12.0, -28.0 - float(i % 2) * 18.0)
		main_room.add_child(spr)
		if flying:
			_attach_fly_fx(spr)
		i += 1


func clear_debug_fx() -> void:
	var doomed: Array = []
	for n in get_tree().get_nodes_in_group("debug_fx"):
		doomed.append(n)
	for n2 in doomed:
		if is_instance_valid(n2):
			n2.free()


func _spawn_moth() -> void:
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var moth := AnimatedSprite2D.new()
	moth.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moth.centered = false
	moth.position = _pt(60, 198)
	moth.z_index = 8
	moth.sprite_frames = _frames("moth", ["fx/moth_f0.png", "fx/moth_f1.png"], 10.0, true)
	main_room.add_child(moth)
	if moth.sprite_frames:
		moth.play("moth")
	KIT.cue(sfx, &"cabin.moth")
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(moth, "position", moth.position + _pt(-18, -36), 1.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(moth, "modulate:a", 0.0, 1.2)
	tw.tween_callback(moth.queue_free)


func _spawn_limp_sack() -> void:
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	if _limp == null:
		_limp = Sprite2D.new()
		_limp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_limp.centered = false
		_limp.z_index = 4
		main_room.add_child(_limp)
	_limp.texture = _home("hero/hero_sack_empty_limp.png")
	_limp.position = _pt(70 + 14, 205 + 24)
	_limp.visible = true
	if _sack:
		_sack.visible = false


func _hide_limp_sack() -> void:
	if _limp:
		_limp.visible = false


func _spawn_sack_pops() -> void:
	var ids: Array = []
	for id in _new_ids:
		ids.append(id)
	var extras: int = 0
	for id2 in _held_ids:
		if _new_ids.has(id2):
			continue
		if extras >= 12:
			break
		ids.append(id2)
		extras += 1
	if ids.is_empty():
		return
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	_spawn_spin_coin(main_room, _pt(69, 220))
	var i: int = 0
	for id3 in ids:
		var tex: Texture2D = tex_by_item.get(str(id3), null)
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = true
		spr.position = _pt(69, 231)
		spr.z_index = 7
		spr.scale = _item_spr_scale(tex, 0.4)
		main_room.add_child(spr)
		_attach_fly_fx(spr)
		KIT.cue(sfx, &"cabin.item_pop")
		var from: Vector2 = spr.position
		var dest: Vector2 = Vector2(ROOM_W + 80.0, from.y - 40.0 - float(i % 5) * 18.0)
		var peak: Vector2 = Vector2((from.x + dest.x) * 0.45, from.y - _px(40))
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(spr, "scale", _item_spr_scale(tex, 1.35), 0.18)
		tw.tween_method(func(t: float) -> void:
			spr.position = _quad_bez(from, peak, dest, t)
		, 0.0, 1.0, 0.55)
		tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.55)
		tw.tween_callback(func() -> void:
			if is_instance_valid(spr):
				spr.queue_free()
		)
		i += 1
		await _wait(0.10)
	_spawn_hall_glow()


func _spawn_spin_coin(host: Node, at_px: Vector2) -> void:
	var rels := ["fx/coin_f0.png", "fx/coin_f1.png", "fx/coin_f2.png", "fx/coin_f3.png"]
	if KIT.load_tex(rels[0]) == null:
		return
	var coin: AnimatedSprite2D = KIT.anim_sprite(rels, "coin", 1000.0 / 80.0, true, Vector2.ZERO)
	coin.centered = true
	coin.position = at_px
	coin.z_index = 8
	host.add_child(coin)
	if coin.sprite_frames:
		coin.play("coin")
	var peak: Vector2 = at_px + Vector2(24, -48) * PX
	var land: Vector2 = at_px + Vector2(40, 8) * PX
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(t: float) -> void:
		coin.position = _quad_bez(at_px, peak, land, t)
	, 0.0, 1.0, 0.55)
	tw.tween_property(coin, "modulate:a", 0.0, 0.2)
	tw.tween_callback(coin.queue_free)


func _attach_fly_fx(spr: Sprite2D) -> void:
	var spark_rels := ["fx/fly_spark_f0.png", "fx/fly_spark_f1.png", "fx/fly_spark_f2.png"]
	if KIT.load_tex(spark_rels[0]):
		var spark: AnimatedSprite2D = KIT.anim_sprite(spark_rels, "spark", 1000.0 / 80.0, true, Vector2.ZERO)
		spark.centered = true
		spark.z_index = 1
		spr.add_child(spark)
		if spark.sprite_frames:
			spark.play("spark")
	var trail_tex: Texture2D = KIT.load_tex("fx/fly_trail.png")
	if trail_tex:
		var parts := CPUParticles2D.new()
		parts.texture = trail_tex
		parts.amount = 12
		parts.lifetime = 0.35
		parts.emitting = true
		parts.direction = Vector2(-1, 0)
		parts.spread = 18.0
		parts.gravity = Vector2.ZERO
		parts.initial_velocity_min = 20.0
		parts.initial_velocity_max = 60.0
		parts.scale_amount_min = 0.6
		parts.scale_amount_max = 1.2
		parts.z_index = 0
		spr.add_child(parts)


func _spawn_hall_glow(fade: bool = true) -> void:
	var main_room = _rooms.get("main")
	if main_room == null:
		return
	var glow := ColorRect.new()
	glow.name = "HallGlow"
	glow.add_to_group("debug_fx")
	glow.color = Color("fff3d6aa")
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 8
	glow.size = Vector2(320, KIT.ROOM_H)
	glow.position = Vector2(ROOM_W - 320.0, 0)
	main_room.add_child(glow)
	if not fade:
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(glow, "modulate:a", 0.0, 1.1)
	tw.tween_callback(glow.queue_free)


func _quad_bez(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return a * (u * u) + b * (2.0 * u * t) + c * (t * t)
