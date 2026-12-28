extends Control
## Monster cut-in (full-screen diagonal band) + item gutter banner. Queued: play → _drain → _show.
## Batch 5 Option B: dramatic rank-color slash strips (Minion / Elite / Boss). Pure rank
## identity — no ability-family band tint and no side glyph icon.

const AwaitUtil := preload("res://scripts/await_util.gd")
const FX_RAYS := preload("res://scripts/fx_rays.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const SLASH_SHADER := preload("res://shaders/slash_lines.gdshader")
const CIRCLE_TEX := preload("res://assets/dungeon/vfx/circle.png")
const FX_BUDGET := preload("res://scripts/combat_fx_budget.gd")
const FRAME_METRICS := preload("res://scripts/frame_metrics.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const COMBAT_PACE := preload("res://scripts/combat_pace.gd")
## One table for each ability family's colour, wheel icon, movement and sound (audit C05).
const FAMILIES := preload("res://scripts/fx/ability_families.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const UX := preload("res://scripts/ux_style.gd")

const VIEW_W := 1680.0
const VIEW_H := 1040.0
const SNAP_MS := 120.0
const FRAME_MS := 70.0
const HOLD_MS := 120.0
## Damsel 9-frame slash: after the gasp→mouth-cover sequence, hold the final
## shock-clutch settle so `_damsel_resolve` neighbor link lines still read.
const DAMSEL_HOLD_MS := 220.0
## Redesigned monsters with a 6-frame slash: 60 ms on f0-f4, 160 ms hold on f5.
const SIX_FRAME_SLASH_IDS: Array[String] = [
	"martyr", "fairy", "prism", "barkeep", "merchant", "kobold_trapper",
	"admirer", "wraith", "ohhhhhgr",
	"poison_frog", "fungal_colony", "rust_bucket",
	"scaredcrow", "goblin", "phoenix_egg", "bushido",
]
## A monster's own cut-in sound, when it has one (see snap_cue).
const SLASH_CUE_PREFIX := "mon.slash."
## Dropped during combat (Feel pass A). Kept as 0 so first-cutin no longer pads.
const FIRST_HOLD_BONUS_MS := 0.0
const OUT_MS := 160.0
const PORTRAIT_TRAIL_MS := 40.0
## Family movement on the portrait: runs through the hold and into the slash-out.
const FAMILY_MOTION_MS := 260.0
## Item gutter banner (seconds). Shorter than the old 0.12/0.38/0.16 chain so
## use→resolve does not sit on a padded hold before numbers change.
## Wave 1: held a touch longer (0.22 -> 0.28, fast 0.14 -> 0.17) and the portrait jiggles
## as it lands, so the item that was used can be seen.
const ITEM_IN_S := 0.09
const ITEM_HOLD_S := 0.28
const ITEM_OUT_S := 0.11
const ITEM_FAST_IN_S := 0.05
const ITEM_FAST_HOLD_S := 0.17
## Portrait jiggle after the snap-in: a few quick, shrinking turns and hops.
const ITEM_JIGGLE_S := 0.32
const ITEM_JIGGLE_TURN := 0.12
const ITEM_JIGGLE_HOP := 5.0
var _jiggle_t: float = -1.0
const ITEM_FAST_OUT_S := 0.07
const ITEM_CANT_FLEE_HOLD_S := 0.45
## Compact queue (2+ tickets waiting): shorter hold / smaller band.
const COMPACT_HOLD_MS := 70.0
const COMPACT_ITEM_HOLD_S := 0.10
const COMPACT_ITEM_IN_S := 0.05
const COMPACT_ITEM_OUT_S := 0.06
const COMPACT_BAND_SCALE := 0.82
## Extra cut-in line (Plague Doctor freeze tell): white on black, 1s dissolve.
const LINE_DISSOLVE_MS := 1000.0

## Reading floor. However fast the fight runs (Shift speeds it up), an ability's name
## stays up at least this long in real seconds; a repeat of the same ability may be
## quicker but never under the repeat floor. Speeds of 4x and up are test and bench runs
## and are left alone.
const READ_FLOOR_S := 0.30
const READ_FLOOR_REPEAT_S := 0.18
const READ_FLOOR_OFF_AT_SCALE := 4.0
## Native canvases are 32/48/64/80. Show at 4x unless that exceeds 64px@4x (band fit).
const PORTRAIT_SCALE := 4.0
const PORTRAIT_MAX_DISPLAY := 256.0
## Batch 5 Option B — pure rank-color identity (matches combat log capsules).
const RANK_MINION := Color("c08050") ## warm copper-brown
const RANK_ELITE := Color("6b8fad") ## sapphire steel-blue
const RANK_BOSS := Color("e05050") ## pulsing blood crimson
## Dark band fills (angled cut-in silhouette).
const RANK_FILL := {
	1: Color(0.20, 0.11, 0.07, 0.94),
	2: Color(0.07, 0.11, 0.20, 0.94),
	3: Color(0.20, 0.04, 0.05, 0.94),
}
## Edge / speed-line accents.
const RANK_EDGE := {
	1: RANK_MINION,
	2: RANK_ELITE,
	3: RANK_BOSS,
}
## Halo / flash disc behind the portrait (legacy TIER_FLASH keys kept for callers).
const TIER_FLASH := {
	1: Color("8B6914"), ## Minion copper flash
	2: Color("3A6EA5"), ## Elite steel flash
	3: Color("C41E1E"), ## Boss crimson glow
}
const RANK_FLASH := TIER_FLASH
const BOSS_EMBER_COUNT := 10

var art
var cascade_ticker
## Optional AudioFx from Main — ability activate SFX at cut-in snap-in.
var sfx
## Optional per-dungeon familiarity tracker from Main (Slice 2 combat_pace.gd).
var combat_pace = null
signal ticket_finished(ticket: Dictionary)
## Fired when hold/slash-out is done and the queue is empty (after release_early).
signal drain_finished

var _q: Array = []
var _draining: bool = false
var _aborted: bool = false
## Ticket currently in `_show`. Marked done on early release while hold/fade continues.
var _active_ticket: Dictionary = {}
var _tw: Tween
var _motion_tw: Tween
var _life: float = 0.0:
	set(v):
		if is_equal_approx(_life, v):
			return
		_life = v
		# Item gutter: mark dirty; paced `_process` redraws (avoid every-tween
		# + every-process double churn during attack_x5 slash banners).
		_slash_dirty = true
var _clock: float = 0.0
var _tex: Texture2D
var _title: String = ""
var _call: String = ""
var _line: String = ""
var _is_item: bool = false
var log_glow: bool = false
var card_id: String = ""
var _slash_seen: Dictionary = {}
## Per-ticket monster rank 1/2/3 (Minion / Elite / Boss). Set in _show from payload.
var _flash_tier: int = 1
## When a follow-up anim would repeat more than JuiceCombat.SLASH_FULL_REPEAT_MAX
## times, skip later monster cut-ins of the same card_id for this resolution.
var _long_repeat_expected: int = 0
var _long_repeat_slash_played: Dictionary = {}
var _gutter_size: Vector2 = Vector2(252, 200)
var _gutter_pos: Vector2 = Vector2.ZERO
var _cutin_active: bool = false
var _frame_texs: Array = []
var _frame_i: int = 0
var _shake: Vector2 = Vector2.ZERO
var _ff_holds: bool = false
var _slash_dirty: bool = false
var _slash_wait: float = 0.0
## Crabwalk plays its cue after the portrait, not at snap-in.
var _mute_snap_sfx: bool = false
## This banner announces a swing that plays the family's sound itself, right after.
var _mute_family_sfx: bool = false
## Set when a spent item's banner must leave before the hold/fade finishes.
var _drop_item_show: bool = false

var _dim: ColorRect
var _band_host: Node2D
var _half_a: Polygon2D
var _half_b: Polygon2D
var _edge_top: Line2D
var _edge_bot: Line2D
var _flash: Sprite2D
var _portrait: Sprite2D
var _name_lbl: Label
## Kept for item gutter text path; cut-in uses Option B `_call_chip` instead.
var _call_lbl: Label
var _call_chip: PanelContainer
var _rank_badge: PanelContainer
var _ember_host: Node2D
var _boss_pulse_tw: Tween
var _line_host: Control
var _line_bg: ColorRect
var _line_lbl: Label
var _cut: Line2D
var _band_mat: ShaderMaterial
## Portrait+band cluster used to sit at (750, 610). Shift so that point lands on the wheel.
var wheel_center: Vector2 = Vector2(750, 480)


func setup(p_art) -> void:
	art = p_art
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Parent is SlashLayer (CanvasLayer 128 on Main). Do not set top_level —
	# that jumps the Control onto the default canvas, under callout HP/Attack
	# and the move / Take controls.
	z_index = 0
	top_level = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(252, 200)
	size = Vector2(252, 200)
	set_process(true)
	_build_cutin_nodes()
	_set_cutin_visible(false)


## Off-screen cutin draw so WebGL compiles `slash_lines` before the first Take.
## No ticket queue, no SFX, no CombatFxBudget heavy. Awaits two process frames
## so the GPU sees a draw, then restores prior visibility.
func warm_shader_compile() -> void:
	if _band_mat == null or _band_host == null:
		return
	var was_visible: bool = visible
	var was_cutin: bool = _cutin_active
	var was_size: Vector2 = size
	var was_pos: Vector2 = position
	var was_mod: Color = modulate
	# Park far off-canvas (not alpha-0) so the shader still draws for compile.
	visible = true
	modulate = Color(1, 1, 1, 1)
	size = Vector2(VIEW_W, VIEW_H)
	position = Vector2(-8000, -8000)
	_cutin_active = true
	_set_cutin_visible(true)
	_prepare_band()
	_band_mat.set_shader_parameter("split", 0.0)
	_band_mat.set_shader_parameter("alpha", 1.0)
	_band_mat.set_shader_parameter("speed", 2.2)
	if _dim:
		_dim.modulate.a = 0.0
	if _flash:
		_flash.modulate.a = 0.0
	if _portrait:
		_portrait.modulate.a = 0.0
	if _name_lbl:
		_name_lbl.modulate.a = 0.0
	if _call_lbl:
		_call_lbl.modulate.a = 0.0
	if _call_chip:
		_call_chip.modulate.a = 0.0
	if _rank_badge:
		_rank_badge.modulate.a = 0.0
	if _line_host:
		_line_host.modulate.a = 0.0
	queue_redraw()
	if get_tree() != null:
		await get_tree().process_frame
		await get_tree().process_frame
	_set_cutin_visible(false)
	_cutin_active = was_cutin
	visible = was_visible
	size = was_size
	position = was_pos
	modulate = was_mod


func reset_slash_seen() -> void:
	_slash_seen.clear()
	end_long_repeat()
	## Main also calls combat_pace.reset() at run/dungeon start.


func begin_long_repeat(expected: int) -> void:
	_long_repeat_expected = maxi(0, expected)
	_long_repeat_slash_played.clear()


func end_long_repeat() -> void:
	_long_repeat_expected = 0
	_long_repeat_slash_played.clear()


## First monster cut-in of a long repeat plays; later ones of the same card skip.
## Item banners are never skipped. Chains of 3 or fewer still play every slash.
func should_skip_monster_slash(id: String, is_item: bool = false) -> bool:
	if is_item:
		return false
	if not JUICE.slash_once_when_long_repeat(_long_repeat_expected):
		return false
	var key := str(id).strip_edges()
	if key == "":
		return false
	if bool(_long_repeat_slash_played.get(key, false)):
		return true
	_long_repeat_slash_played[key] = true
	return false


func mark_slash_seen(id: String) -> void:
	var key := str(id).strip_edges()
	if key == "":
		return
	_slash_seen[key] = true
	if combat_pace != null and combat_pace.has_method("note_ability"):
		combat_pace.note_ability(key)


## True when this monster's slash portrait already played once in the current biome.
func has_slash_seen(id: String) -> bool:
	var key := str(id).strip_edges()
	if key == "":
		return false
	if combat_pace != null and combat_pace.has_method("is_ability_familiar"):
		return bool(combat_pace.is_ability_familiar(key))
	return bool(_slash_seen.get(key, false))


## Duration scale for follow-up anims after a slash has been seen (first clear, then fast).
func followup_dur_scale(id: String, base: float = 1.0) -> float:
	var ds: float = 1.0 if base <= 0.0 else base
	if combat_pace != null and combat_pace.has_method("ability_dur_scale"):
		return float(combat_pace.ability_dur_scale(id, ds))
	if has_slash_seen(id):
		return ds * COMBAT_PACE.REPEAT_DUR_SCALE
	return ds


func is_busy() -> bool:
	## True until every ticket has released (done). Hold/fade may still be playing.
	if not _active_ticket.is_empty() and not bool(_active_ticket.get("done", false)):
		return true
	for t in _q:
		if typeof(t) == TYPE_DICTIONARY and not bool(t.get("done", false)):
			return true
	return false


## True while `_drain` still owns hold/slash-out (even after release_early).
## Used by Main to coalesce full `_refresh` under reaction combos.
func is_draining() -> bool:
	return _draining or not _q.is_empty()


## Wait until queued tickets have released (done), without waiting for banner fade.
## Cap on process frames so a ticket that never emits ticket_finished cannot
## freeze the next Spin (Bag of Holding dump → auto-spin).
func await_released() -> void:
	var guard := 0
	while is_busy() and not _aborted and guard < 90:
		if get_tree():
			await get_tree().process_frame
		else:
			break
		guard += 1


func park_gutter(sz: Vector2, pos: Vector2) -> void:
	_gutter_size = sz
	_gutter_pos = pos


func set_log_glow(on: bool) -> void:
	log_glow = on
	_slash_dirty = true


func set_fast_holds(on: bool) -> void:
	## Holds stay on Engine.time_scale; flag is for callers that want a shorter hold
	## without stacking another /3 on top of time_scale=3.
	_ff_holds = on


func _blank_banner() -> void:
	visible = false
	_life = 0.0
	_tex = null
	_title = ""
	_call = ""
	_line = ""
	_is_item = false
	card_id = ""
	_cutin_active = false
	_stop_boss_pulse()
	_clear_embers()
	_set_cutin_visible(false)
	_frame_texs.clear()
	queue_redraw()


func abort_all() -> void:
	end_long_repeat()
	_aborted = true
	_drop_item_show = false
	_q.clear()
	_draining = false
	_active_ticket = {}
	if _tw != null and is_instance_valid(_tw):
		_tw.kill()
	_tw = null
	_stop_family_motion()
	_blank_banner()


## Drop a spent item's banner. A monster cut-in that is already playing stays.
func cancel_item_vfx() -> void:
	var kept: Array = []
	for t in _q:
		var payload: Variant = t.get("payload", {})
		if typeof(payload) == TYPE_DICTIONARY and bool((payload as Dictionary).get("is_item", false)):
			t["done"] = true
			continue
		kept.append(t)
	_q = kept
	if not _is_item:
		return
	_drop_item_show = true
	if _tw != null and is_instance_valid(_tw) and _tw.is_valid():
		_tw.kill()
	_blank_banner()


func play(payload: Dictionary) -> void:
	_aborted = false
	if should_skip_monster_slash(str(payload.get("card_id", "")), bool(payload.get("is_item", false))):
		return
	# Combat (and seating cut-ins): always allow early release so resolve can click through.
	if not bool(payload.get("release_early", false)):
		payload = payload.duplicate()
		payload["release_early"] = true
	var ticket := {"payload": payload, "done": false}
	_q.append(ticket)
	# Always wait on this ticket. Item banners may mark done after snap-in
	# (release_early) so resolve can overlap hold/fade. Monster cut-ins may
	# also release_early after the portrait tell (punch/frames) so passive
	# damage overlaps hold/slash-out.
	_kick_drain()
	if bool(ticket.get("done", false)) or _aborted:
		return
	# Wait on frames, not only ticket_finished: if drain raced empty and
	# dropped `_draining` while this ticket sat in `_q`, the signal never
	# fires and Spin stays locked (Oligarch Wealth Tax after Ball & Chain).
	var guard := 0
	while is_instance_valid(self) and not bool(ticket.get("done", false)) and not _aborted:
		_kick_drain()
		if get_tree():
			await get_tree().process_frame
		else:
			break
		guard += 1
		if guard >= 180:
			ticket["done"] = true
			break


func _kick_drain() -> void:
	if _draining or _aborted or _q.is_empty():
		return
	_drain()


func _drain() -> void:
	if _draining:
		return
	_draining = true
	FX_BUDGET.begin_heavy()
	while not _q.is_empty() and not _aborted:
		# Compact when 2+ tickets are queued (this one + at least one waiting).
		var compact: bool = _q.size() >= 2
		var t: Dictionary = _q.pop_front()
		var payload: Dictionary = t.get("payload", {})
		if typeof(payload) == TYPE_DICTIONARY:
			payload = (payload as Dictionary).duplicate()
			if compact or bool(payload.get("compact", false)):
				payload["compact"] = true
			t["payload"] = payload
		_active_ticket = t
		await _show(t.get("payload", {}), t)
		t["done"] = true
		_active_ticket = {}
		ticket_finished.emit(t)
	FX_BUDGET.end_heavy()
	_draining = false
	_active_ticket = {}
	if _aborted:
		_q.clear()
	elif not _q.is_empty():
		_kick_drain()
		return
	drain_finished.emit()


## A hold in game seconds, lifted so it lasts at least the reading floor in real time
## at the given time scale.
static func read_hold(game_s: float, repeat: bool, time_scale: float) -> float:
	if time_scale <= 0.0 or time_scale >= READ_FLOOR_OFF_AT_SCALE:
		return game_s
	var floor_real: float = READ_FLOOR_REPEAT_S if repeat else READ_FLOOR_S
	return maxf(game_s, floor_real * time_scale)


func _dur(ms: float, fast: bool, dur_scale: float = 1.0) -> float:
	var sec: float = ms / 1000.0
	if fast:
		sec = sec / 3.0
	## Clamp so each phase still paints at least one frame at normal play speed.
	return maxf(0.025, sec * maxf(0.0, dur_scale))


## Per-frame slash portrait dwell (ms). Default is FRAME_MS; Damsel's 9-frame
## gasp-to-mouth-cover sequence (right hand clenching over chest, left hand
## covering mouth in shock — no pointing) runs f0–f7 smooth, then f8 settles.
func _slash_frame_ms(frame_i: int) -> float:
	## Damsel 9-frame gasp→mouth-cover: smooth 50 ms, then f8 settle hold.
	if card_id == "damsel_in_distress":
		match frame_i:
			0, 1, 2, 3, 4, 5, 6, 7:
				return 50.0
			8:
				return 160.0
			_:
				return FRAME_MS
	## 6-frame redesigns: smooth 60 ms on f0–f4, then hold the peak pose on f5.
	## Batch 2: Martyr / Fairy / Prism / Barkeep. Batch 3: Merchant / Trapper.
	## Wave A: Admirer / Wraith / Ohhhhhgr. Wave B: Poison Frog / Fungal Colony / Rust Bucket.
	## Wave C: Scaredcrow / Goblin / Phoenix Egg / Bushido.
	if card_id in SIX_FRAME_SLASH_IDS:
		match frame_i:
			0, 1, 2, 3, 4:
				return 60.0
			5:
				return 160.0
			_:
				return FRAME_MS
	return FRAME_MS


## The sound a monster's cut-in makes as it snaps in. A monster with its own cut-in
## sound (cue `mon.slash.<id>`) uses it; if that cue is missing or its file did not
## load, the monster's usual ability sound plays instead, as it always has.
static func snap_cue(id: String, audio) -> StringName:
	var own := StringName("%s%s" % [SLASH_CUE_PREFIX, id])
	if audio != null and audio.has_method("has_cue_streams") and audio.has_cue_streams(own):
		return own
	return StringName("mon.ability.%s" % id)


func _show(payload: Dictionary, ticket: Dictionary = {}) -> void:
	if OS.has_feature("editor"):
		print("[resolve] slash.show ", payload.get("card_id", ""), " tex=", payload.get("tex", null) != null)
	_tex = payload.get("tex", null)
	_title = str(payload.get("title", "")).strip_edges()
	_call = str(payload.get("call", "")).strip_edges()
	_line = str(payload.get("line", "")).strip_edges()
	_is_item = bool(payload.get("is_item", false))
	card_id = str(payload.get("card_id", ""))
	_flash_tier = clampi(int(payload.get("tier", payload.get("pack_tier", 1))), 1, 3)
	var ticket_i: int = int(payload.get("ticket", -1))
	if card_id == "triclops" and _call == "":
		_call = "Cut And Run"
	if _title == "" and _call == "" and _tex == null:
		_ticker_stamp(ticket_i)
		return
	if ticket_i >= 0 and cascade_ticker != null and cascade_ticker.has_method("light"):
		cascade_ticker.light(ticket_i)
	if _tw != null and is_instance_valid(_tw):
		_tw.kill()
	visible = true
	_life = 0.0
	_slash_dirty = true
	_slash_wait = 0.0
	_clock = 0.0
	log_glow = false
	_shake = Vector2.ZERO
	# time_scale already speeds the cascade; do not also divide holds by 3 while FF.
	var fast: bool = bool(payload.get("fast", false)) and not _ff_holds
	var release_early: bool = bool(payload.get("release_early", false))
	var compact: bool = bool(payload.get("compact", false))
	var dur_scale: float = float(payload.get("dur_scale", 1.0))
	if dur_scale <= 0.0:
		dur_scale = 1.0
	## Slice 2 / Wave 2: after a monster's slash is seen once in this dungeon, later
	## slash portraits + follow-up anims for that id play on the fast path.
	if not _is_item and card_id != "":
		if combat_pace != null and combat_pace.has_method("is_ability_familiar") and bool(combat_pace.is_ability_familiar(card_id)):
			dur_scale *= COMBAT_PACE.REPEAT_DUR_SCALE
		elif bool(_slash_seen.get(card_id, false)):
			dur_scale *= COMBAT_PACE.REPEAT_DUR_SCALE
	_mute_snap_sfx = bool(payload.get("mute_snap_sfx", false))
	_mute_family_sfx = bool(payload.get("mute_family_sfx", false))
	if _is_item:
		await _show_item(fast, release_early, ticket, compact, dur_scale)
	else:
		await _show_cutin(fast, release_early, ticket, compact, dur_scale)
	visible = false
	_cutin_active = false
	_set_cutin_visible(false)
	_ticker_stamp(ticket_i)
	card_id = ""
	_tex = null
	_title = ""
	_call = ""
	_line = ""
	_frame_texs.clear()
	_slash_dirty = false
	_slash_wait = 0.0
	queue_redraw()


func _ticker_stamp(ticket_i: int) -> void:
	if ticket_i < 0 or cascade_ticker == null:
		return
	if cascade_ticker.has_method("stamp"):
		cascade_ticker.stamp(ticket_i)


func _await_bound_tween(tw: Tween) -> void:
	## Also bail when abort_all flipped `_aborted` (kill alone is covered by AwaitUtil).
	if _aborted:
		if tw != null and is_instance_valid(tw) and tw.is_valid():
			tw.kill()
		return
	await AwaitUtil.bound_tween(self, tw)
	if _aborted and tw != null and is_instance_valid(tw) and tw.is_valid():
		tw.kill()


func _show_item(fast: bool, release_early: bool = false, ticket: Dictionary = {}, compact: bool = false, dur_scale: float = 1.0) -> void:
	_cutin_active = false
	_set_cutin_visible(false)
	size = _gutter_size if _gutter_size.x >= 32.0 else Vector2(252, 200)
	if compact:
		size = size * Vector2(COMPACT_BAND_SCALE, COMPACT_BAND_SCALE)
	global_position = _gutter_pos
	if size.x < 32.0 or size.y < 32.0:
		size = Vector2(252, 200)
	_jiggle_t = 0.0
	var scale_m: float = maxf(0.0, dur_scale)
	var snap: float = maxf(0.025, (COMPACT_ITEM_IN_S if compact else (ITEM_FAST_IN_S if fast else ITEM_IN_S)) * scale_m)
	var hold: float = maxf(0.025, (ITEM_CANT_FLEE_HOLD_S if _call == "Can't Flee" else (COMPACT_ITEM_HOLD_S if compact else (ITEM_FAST_HOLD_S if fast else ITEM_HOLD_S))) * scale_m)
	var fade: float = maxf(0.025, (COMPACT_ITEM_OUT_S if compact else (ITEM_FAST_OUT_S if fast else ITEM_OUT_S)) * scale_m)
	# Snap in first so callers with release_early can apply the item effect
	# while the banner still holds/fades (use→resolve wall-clock).
	_tw = create_tween()
	_tw.tween_property(self, "_life", 1.0, snap).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _tw.is_running():
		await _await_bound_tween(_tw)
	if _aborted or _drop_item_show:
		_drop_item_show = false
		return
	if release_early and not ticket.is_empty():
		ticket["done"] = true
		ticket_finished.emit(ticket)
	_tw = create_tween()
	_tw.tween_interval(read_hold(hold, compact or fast, Engine.time_scale))
	_tw.tween_property(self, "_life", 0.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _tw.is_running():
		await _await_bound_tween(_tw)
	if _drop_item_show:
		_drop_item_show = false
		return


func _show_cutin(fast: bool, release_early: bool = false, ticket: Dictionary = {}, compact: bool = false, dur_scale: float = 1.0) -> void:
	_cutin_active = true
	size = Vector2(VIEW_W, VIEW_H)
	global_position = Vector2.ZERO
	_stop_family_motion()
	_set_cutin_visible(true)
	_life = 1.0
	_prepare_band()
	_prepare_flash()
	_prepare_labels()
	_prepare_portrait()
	var first: bool = card_id != "" and not has_slash_seen(card_id)
	if card_id != "":
		mark_slash_seen(card_id)
	var axis: Vector2 = Vector2(1760.0, -370.0).normalized()
	var start_off: Vector2 = -axis * 1900.0
	_band_host.position = start_off
	_band_host.modulate = Color(1, 1, 1, 1)
	_band_host.scale = Vector2(COMPACT_BAND_SCALE, COMPACT_BAND_SCALE) if compact else Vector2.ONE
	_half_a.position = Vector2.ZERO
	_half_b.position = Vector2.ZERO
	_half_a.modulate.a = 1.0
	_half_b.modulate.a = 1.0
	_half_b.visible = false
	_edge_top.visible = true
	_edge_bot.visible = true
	_cut.visible = false
	_cut.modulate.a = 0.0
	_dim.modulate.a = 0.0
	_flash.modulate.a = 0.0
	_portrait.modulate.a = 0.0
	_portrait.position = _portrait_center() + start_off
	_name_lbl.modulate.a = 0.0
	_call_lbl.modulate.a = 0.0
	if _call_chip:
		_call_chip.modulate.a = 0.0
	if _rank_badge:
		_rank_badge.modulate.a = 0.0
	if _line_host:
		_line_host.modulate.a = 0.0
	_clear_embers()
	_stop_boss_pulse()
	if _band_mat != null:
		_band_mat.set_shader_parameter("split", 0.0)
		_band_mat.set_shader_parameter("alpha", 1.0)
		_band_mat.set_shader_parameter("speed", 2.2 if not fast else 4.5)
	var use_frames: bool = not _frame_texs.is_empty()
	var target_scale: float = _portrait_scale_for(_portrait.texture)
	if use_frames:
		_portrait.scale = _portrait_scale_vec(target_scale)
	else:
		var punch_start: float = target_scale * (3.6 / PORTRAIT_SCALE)
		_portrait.scale = _portrait_scale_vec(punch_start)
	# Ability activate oneshot at snap-in (keyed by card_id). HOLD: leech_league.
	if card_id != "" and card_id != "leech_league" and not _mute_snap_sfx:
		if sfx != null and sfx.has_method("play_event"):
			sfx.play_event(snap_cue(card_id, sfx))
		elif OS.is_debug_build() or Engine.is_editor_hint():
			print("[sfx] miss mon.ability.%s (no_sfx_on_slash)" % card_id)
	_tw = create_tween()
	_tw.set_parallel(true)
	_tw.tween_property(_dim, "modulate:a", 0.47, _dur(SNAP_MS, fast, dur_scale))
	_tw.tween_property(_band_host, "position", Vector2.ZERO, _dur(SNAP_MS, fast, dur_scale)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var flash_peak: float = 0.72 if _flash_tier >= 3 else 0.55
	_tw.tween_property(_flash, "modulate:a", flash_peak, _dur(SNAP_MS, fast, dur_scale))
	_tw.tween_property(_name_lbl, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale))
	if _call_chip != null and _call_chip.visible:
		_tw.tween_property(_call_chip, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale))
	elif _call_lbl != null and _call_lbl.visible:
		_tw.tween_property(_call_lbl, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale))
	if _rank_badge != null and _rank_badge.visible:
		_tw.tween_property(_rank_badge, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale))
	if _line != "" and _line_host:
		_tw.tween_property(_line_host, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale))
	# Portrait trails the band by 40ms; action frames still start at SNAP_MS.
	_tw.tween_property(_portrait, "position", _portrait_center(), _dur(SNAP_MS, fast, dur_scale)).set_delay(_dur(PORTRAIT_TRAIL_MS, fast, dur_scale)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_portrait, "modulate:a", 1.0, _dur(SNAP_MS, fast, dur_scale)).set_delay(_dur(PORTRAIT_TRAIL_MS, fast, dur_scale))
	if not use_frames:
		_tw.tween_property(_portrait, "scale", _portrait_scale_vec(target_scale), _dur(SNAP_MS + 80.0, fast, dur_scale)).set_delay(_dur(PORTRAIT_TRAIL_MS, fast, dur_scale)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _flash_tier >= 3:
		_spawn_boss_embers(fast, dur_scale)
		_start_boss_pulse(fast, dur_scale)
	await get_tree().create_timer(_dur(SNAP_MS, fast, dur_scale), false).timeout
	# Action: snap overlay (Bear Trap), slash frames, or still shake.
	# Copy the list first. Awaits yield, and a later slash / script reload
	# can shrink `_frame_texs` while this loop still has the old count.
	var snap_texs: Array = []
	if art != null and art.has_method("monster_snap_frames") and card_id != "":
		snap_texs = art.monster_snap_frames(card_id)
	if not snap_texs.is_empty():
		await _play_snap_overlay(snap_texs, fast, dur_scale)
	elif use_frames:
		var frames: Array = _frame_texs.duplicate()
		if _portrait:
			_portrait.hframes = 1
			_portrait.vframes = 1
			_portrait.frame = 0
		for i in range(frames.size()):
			if i < 0 or i >= frames.size():
				break
			var tex: Variant = frames[i]
			if not (tex is Texture2D) or tex == null:
				continue
			_frame_i = i
			_portrait.texture = tex
			await get_tree().create_timer(_dur(_slash_frame_ms(i), fast, dur_scale), false).timeout
	else:
		await _punch_shake(fast, dur_scale)
	# Portrait tell is up — let passives apply damage during hold/slash-out
	# (same wall-clock idea as item gutter release_early after snap-in).
	if release_early and not ticket.is_empty():
		ticket["done"] = true
		ticket_finished.emit(ticket)
	_start_family_motion(fast, dur_scale)
	var hold_ms: float = (COMPACT_HOLD_MS if compact else HOLD_MS) + (FIRST_HOLD_BONUS_MS if first else 0.0)
	if card_id == "damsel_in_distress" and not compact:
		hold_ms = maxf(hold_ms, DAMSEL_HOLD_MS)
	if _line != "" and _line_host:
		hold_ms = maxf(hold_ms, LINE_DISSOLVE_MS)
		var line_tw := create_tween()
		line_tw.tween_property(_line_host, "modulate:a", 0.0, _dur(LINE_DISSOLVE_MS, fast, dur_scale)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(read_hold(_dur(hold_ms, fast, dur_scale), compact or fast, Engine.time_scale), false).timeout
	# Slash out.
	_prepare_cut_line()
	_cut.visible = true
	_cut.modulate.a = 0.8
	# PR-A #21: 1-frame full-colour impact hold, then halves split.
	if _flash != null:
		var impact: Color = _flash_color(card_id)
		impact.a = 1.0
		_flash.modulate = impact
	_play_family_sound()
	await get_tree().process_frame
	_split_band_halves()
	var perp: Vector2 = Vector2(-axis.y, axis.x) * 60.0
	if _tw != null and is_instance_valid(_tw):
		_tw.kill()
	_tw = create_tween()
	_tw.set_parallel(true)
	_tw.tween_property(_half_a, "position", -perp, _dur(OUT_MS, fast, dur_scale)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_half_b, "position", perp, _dur(OUT_MS, fast, dur_scale)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_half_a, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_half_b, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_edge_top, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_edge_bot, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_dim, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_flash, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_portrait, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_name_lbl, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	if _call_chip != null:
		_tw.tween_property(_call_chip, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	if _call_lbl != null:
		_tw.tween_property(_call_lbl, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	if _rank_badge != null:
		_tw.tween_property(_rank_badge, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	if _line_host:
		_tw.tween_property(_line_host, "modulate:a", 0.0, _dur(OUT_MS, fast, dur_scale))
	_tw.tween_property(_cut, "modulate:a", 0.0, _dur(OUT_MS * 0.6, fast, dur_scale))
	if _band_mat != null:
		_tw.tween_method(func(v: float) -> void: _band_mat.set_shader_parameter("split", v), 0.0, 1.0, _dur(OUT_MS, fast, dur_scale))
	while _tw != null and _tw.is_valid() and _tw.is_running() and not _aborted:
		await get_tree().process_frame
	_stop_boss_pulse()
	_clear_embers()


## One-shot snap over the callout portrait (~12 fps). Uses FxOneShot pool (SPI-4).
func _play_snap_overlay(texs: Array, fast: bool, dur_scale: float = 1.0) -> void:
	var clean: Array = []
	for t in texs:
		if t is Texture2D and t != null:
			clean.append(t)
	if clean.is_empty():
		return
	var first: Texture2D = clean[0] as Texture2D
	var s: float = _portrait_scale_for(first)
	var local_pos: Vector2 = Vector2(750.0, 610.0) + _cutin_shift()
	## Control has no Node2D.to_global; map via canvas transform.
	var gpos: Vector2 = get_global_transform() * local_pos
	var fps: float = (36.0 if fast else 12.0) / maxf(0.125, dur_scale)
	if _portrait != null:
		_portrait.modulate.a = 0.0
	var spr: AnimatedSprite2D = FX_ONESHOT.play(self, clean, gpos, absf(s), fps, false, 3, true)
	if spr != null and is_instance_valid(spr):
		## Match portrait facing (FxOneShot defaults flip_h false).
		if _portrait_faces_left():
			spr.scale = Vector2(-absf(spr.scale.x), spr.scale.y)
		spr.name = "SnapFx"
		if spr.is_playing():
			var snap_guard := 0
			while is_instance_valid(spr) and spr.is_playing() and snap_guard < 90:
				await get_tree().process_frame
				snap_guard += 1
		else:
			await get_tree().create_timer(_dur(FRAME_MS * 4.0, fast, dur_scale), false).timeout
		## Pool release is on animation_finished; stop early if aborted.
		if _aborted and is_instance_valid(spr):
			FX_ONESHOT.release(spr)
	else:
		await get_tree().create_timer(_dur(FRAME_MS * 4.0, fast, dur_scale), false).timeout
	if _portrait != null and not _aborted:
		_portrait.modulate.a = 1.0


func _punch_shake(fast: bool, dur_scale: float = 1.0) -> void:
	# PR-A #20: damped shake 8→0 over 8 steps, portrait scale punch 1.12→1.0,
	# 2 speed-line sweeps on band entry.
	if _portrait == null:
		return
	_spawn_speed_lines(fast, dur_scale)
	var base_scale: Vector2 = _portrait.scale
	var punch := create_tween()
	punch.tween_property(_portrait, "scale", base_scale * 1.12, _dur(FRAME_MS, fast, dur_scale) * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	punch.tween_property(_portrait, "scale", base_scale, _dur(FRAME_MS, fast, dur_scale) * 1.2)
	var n: int = 8
	var step: float = _dur(FRAME_MS, fast, dur_scale)
	for i in n:
		var t: float = 1.0 - float(i) / float(n)
		var amp: float = 8.0 * t
		_shake = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		_portrait.position = _portrait_center() + _shake
		await get_tree().create_timer(step, false).timeout
		if _aborted or _portrait == null:
			return
	_shake = Vector2.ZERO
	_portrait.position = _portrait_center()


func _spawn_speed_lines(fast: bool, dur_scale: float = 1.0) -> void:
	if _band_host == null or JUICE.reduce_motion_on(self):
		return
	var accent: Color = rank_edge(_flash_tier)
	## Elite/Boss get crisper streaks; Minion stays subtle.
	var count: int = 4 if _flash_tier >= 2 else 2
	for i in count:
		var line := Line2D.new()
		line.name = "SpeedLine%s" % i
		line.width = (3.2 if _flash_tier >= 2 else 3.0) - float(i) * 0.35
		var a: float = (0.55 if _flash_tier >= 2 else 0.42) - float(i) * 0.08
		line.default_color = Color(accent.r, accent.g, accent.b, clampf(a, 0.12, 0.7))
		line.antialiased = true
		var s: Vector2 = _cutin_shift()
		var y0: float = 460.0 + float(i) * 28.0
		line.points = PackedVector2Array([
			Vector2(-80, y0) + s,
			Vector2(420, y0 - 28.0 - float(i) * 4.0) + s,
		])
		_band_host.add_child(line)
		var tw := line.create_tween()
		tw.tween_property(line, "modulate:a", 0.0, _dur(FRAME_MS * 3.0, fast, dur_scale))
		tw.parallel().tween_property(line, "position", Vector2(220, -20), _dur(FRAME_MS * 3.0, fast, dur_scale))
		tw.tween_callback(line.queue_free)


func _portrait_faces_left() -> bool:
	return art != null and card_id != "" and art.has_method("monster_flip_h") and art.monster_flip_h(card_id, "L")


func _portrait_scale_vec(mag: float) -> Vector2:
	var x: float = -mag if _portrait_faces_left() else mag
	return Vector2(x, mag)


func _portrait_scale_for(tex: Texture2D) -> float:
	if tex == null:
		return PORTRAIT_SCALE
	var native_max: float = maxf(float(tex.get_width()), float(tex.get_height()))
	if native_max <= 0.0:
		return PORTRAIT_SCALE
	var at4: float = native_max * PORTRAIT_SCALE
	if at4 <= PORTRAIT_MAX_DISPLAY:
		return PORTRAIT_SCALE
	return PORTRAIT_MAX_DISPLAY / native_max


func _cutin_shift() -> Vector2:
	return wheel_center - Vector2(750.0, 610.0)


func _portrait_center() -> Vector2:
	var tex: Texture2D = _portrait.texture
	var native: Vector2 = Vector2(48, 48)
	if tex != null:
		native = Vector2(tex.get_width(), tex.get_height())
	var s: float = _portrait_scale_for(tex)
	var origin := Vector2(750.0, 610.0) + _cutin_shift() - native * (s * 0.5)
	if _portrait_faces_left():
		origin.x += native.x * s
	return origin


func _build_cutin_nodes() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0, 0, 0, 1)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.modulate.a = 0.0
	add_child(_dim)
	_band_host = Node2D.new()
	_band_host.name = "BandHost"
	add_child(_band_host)
	_band_mat = ShaderMaterial.new()
	_band_mat.shader = SLASH_SHADER
	_half_a = Polygon2D.new()
	_half_a.name = "Band"
	_half_a.color = Color(1, 1, 1, 1)
	_half_a.material = _band_mat
	_band_host.add_child(_half_a)
	_half_b = Polygon2D.new()
	_half_b.name = "BandB"
	_half_b.color = Color(1, 1, 1, 1)
	_half_b.material = _band_mat
	_half_b.visible = false
	_band_host.add_child(_half_b)
	_edge_top = Line2D.new()
	_edge_top.name = "EdgeTop"
	_edge_top.width = 6.0
	_edge_top.default_color = Color("e8c36a")
	_edge_top.antialiased = true
	_band_host.add_child(_edge_top)
	_edge_bot = Line2D.new()
	_edge_bot.name = "EdgeBot"
	_edge_bot.width = 4.0
	_edge_bot.default_color = Color("e8c36a")
	_edge_bot.antialiased = true
	_band_host.add_child(_edge_bot)
	_flash = Sprite2D.new()
	_flash.name = "Flash"
	_flash.texture = CIRCLE_TEX
	_flash.centered = true
	_flash.texture_filter = TEXTURE_FILTER_NEAREST
	_flash.z_index = 1
	add_child(_flash)
	## Batch 5 Option B: no ability-family side glyph on the flash disc.
	_ember_host = Node2D.new()
	_ember_host.name = "BossEmbers"
	_ember_host.z_index = 2
	add_child(_ember_host)
	_portrait = Sprite2D.new()
	_portrait.name = "Portrait"
	_portrait.centered = false
	_portrait.texture_filter = TEXTURE_FILTER_NEAREST
	_portrait.z_index = 2
	add_child(_portrait)
	_name_lbl = Label.new()
	_name_lbl.name = "Name"
	## Crimson Pro Bold for the monster title (card titles only).
	GAME_FONTS.dress_card_title(_name_lbl, 36)
	_name_lbl.add_theme_color_override("font_color", Color("f0e6d8"))
	_name_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 1))
	_name_lbl.add_theme_constant_override("outline_size", 3)
	_name_lbl.position = Vector2(1000, 548)
	_name_lbl.z_index = 3
	add_child(_name_lbl)
	## Legacy gold Call label kept hidden for cut-in; Option B uses `_call_chip`.
	_call_lbl = Label.new()
	_call_lbl.name = "Call"
	_call_lbl.visible = false
	_call_lbl.add_theme_font_size_override("font_size", 44)
	_call_lbl.add_theme_color_override("font_color", Color("e8c36a"))
	_call_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 1))
	_call_lbl.add_theme_constant_override("outline_size", 3)
	_call_lbl.position = Vector2(1000, 598)
	_call_lbl.z_index = 3
	add_child(_call_lbl)
	_call_chip = PanelContainer.new()
	_call_chip.name = "CallChip"
	_call_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call_chip.z_index = 3
	_call_chip.visible = false
	add_child(_call_chip)
	_rank_badge = PanelContainer.new()
	_rank_badge.name = "RankBadge"
	_rank_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_badge.z_index = 3
	_rank_badge.visible = false
	add_child(_rank_badge)
	_line_host = Control.new()
	_line_host.name = "Line"
	_line_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_host.z_index = 3
	_line_host.visible = false
	add_child(_line_host)
	_line_bg = ColorRect.new()
	_line_bg.name = "LineBg"
	_line_bg.color = Color(0, 0, 0, 1)
	_line_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line_host.add_child(_line_bg)
	_line_lbl = Label.new()
	_line_lbl.name = "LineText"
	_line_lbl.add_theme_font_size_override("font_size", 22)
	_line_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_line_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line_lbl.offset_left = 10.0
	_line_lbl.offset_top = 6.0
	_line_lbl.offset_right = -10.0
	_line_lbl.offset_bottom = -6.0
	_line_host.add_child(_line_lbl)
	_cut = Line2D.new()
	_cut.name = "Cut"
	_cut.width = 8.0
	_cut.default_color = Color(1, 1, 1, 0.8)
	_cut.antialiased = true
	_cut.z_index = 4
	_cut.visible = false
	add_child(_cut)


func _set_cutin_visible(on: bool) -> void:
	if _dim:
		_dim.visible = on
	if _band_host:
		_band_host.visible = on
	if _flash:
		_flash.visible = on
	if _portrait:
		_portrait.visible = on
	if _name_lbl:
		_name_lbl.visible = on and _title != ""
	if _call_lbl:
		_call_lbl.visible = false
	if _call_chip:
		_call_chip.visible = on and _call != ""
	if _rank_badge:
		_rank_badge.visible = on and not _is_item
	if _ember_host:
		_ember_host.visible = on
	if _line_host:
		_line_host.visible = on and _line != ""
	if _cut and not on:
		_cut.visible = false
	if not on:
		_clear_embers()
		_stop_boss_pulse()


func _band_points() -> PackedVector2Array:
	var s: Vector2 = _cutin_shift()
	return PackedVector2Array([
		Vector2(-40, 620) + s,
		Vector2(1720, 250) + s,
		Vector2(1720, 600) + s,
		Vector2(-40, 970) + s,
	])


func _prepare_band() -> void:
	var pts: PackedVector2Array = _band_points()
	_half_a.polygon = pts
	_half_a.uv = PackedVector2Array([
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
	])
	_half_a.visible = true
	_half_b.visible = false
	_half_a.position = Vector2.ZERO
	_half_b.position = Vector2.ZERO
	_half_a.modulate = Color(1, 1, 1, 1)
	_half_b.modulate = Color(1, 1, 1, 1)
	var edge: Color = rank_edge(_flash_tier)
	_edge_top.points = PackedVector2Array([pts[0], pts[1]])
	_edge_bot.points = PackedVector2Array([pts[3], pts[2]])
	_edge_top.default_color = edge
	_edge_bot.default_color = edge
	_edge_top.modulate = Color(1, 1, 1, 1)
	_edge_bot.modulate = Color(1, 1, 1, 1)
	if _band_mat != null:
		## Pure rank fill / streaks — never ability-family hue.
		_band_mat.set_shader_parameter("fill_color", rank_fill(_flash_tier))
		_band_mat.set_shader_parameter("line_color", Color(edge.r, edge.g, edge.b, 0.62))


func _split_band_halves() -> void:
	var pts: PackedVector2Array = _band_points()
	var mid_top: Vector2 = (pts[0] + pts[1]) * 0.5
	var mid_bot: Vector2 = (pts[3] + pts[2]) * 0.5
	_half_a.polygon = PackedVector2Array([pts[0], mid_top, mid_bot, pts[3]])
	_half_a.uv = PackedVector2Array([
		Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1),
	])
	_half_b.polygon = PackedVector2Array([mid_top, pts[1], pts[2], mid_bot])
	_half_b.uv = PackedVector2Array([
		Vector2(0.5, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.5, 1),
	])
	_half_b.visible = true
	_edge_top.points = PackedVector2Array([pts[0], pts[1]])
	_edge_bot.points = PackedVector2Array([pts[3], pts[2]])


func _prepare_cut_line() -> void:
	var pts: PackedVector2Array = _band_points()
	var mid_top: Vector2 = (pts[0] + pts[1]) * 0.5
	var mid_bot: Vector2 = (pts[3] + pts[2]) * 0.5
	var dir: Vector2 = (mid_bot - mid_top).normalized()
	_cut.points = PackedVector2Array([
		mid_top - dir * 40.0,
		mid_bot + dir * 40.0,
	])


func _prepare_flash() -> void:
	_flash.texture = CIRCLE_TEX
	_flash.position = Vector2(750, 610) + _cutin_shift()
	var native: float = 64.0
	if CIRCLE_TEX != null:
		native = float(CIRCLE_TEX.get_width())
	## Boss gets a larger glowing halo aura.
	var target: float = 340.0 if _flash_tier >= 3 else 280.0
	var s: float = target / maxf(native, 1.0)
	_flash.scale = Vector2(s, s)
	_flash.modulate = _flash_color(card_id)
	## No ability-family side glyph on the flash disc — rank tint alone.


func _flash_color(_id: String) -> Color:
	## Batch 5 Option B: Minion copper / Elite steel / Boss crimson — not ability-family hue.
	return rank_flash(_flash_tier)


func _flash_family(id: String) -> String:
	## Family still drives motion + sound; never band / flash tint.
	return FAMILIES.family_of(id)


## Public rank palette helpers (selftests + callers).
static func rank_fill(tier: int) -> Color:
	return RANK_FILL.get(clampi(tier, 1, 3), RANK_FILL[1]) as Color


static func rank_edge(tier: int) -> Color:
	return RANK_EDGE.get(clampi(tier, 1, 3), RANK_EDGE[1]) as Color


static func rank_flash(tier: int) -> Color:
	return TIER_FLASH.get(clampi(tier, 1, 3), TIER_FLASH[1]) as Color


static func rank_badge_text(tier: int) -> String:
	## Player-facing Minion / Elite / Boss from Jam copy — never the word "Tier".
	return PLAYER_COPY.monster_rank_name(clampi(tier, 1, 3))


## Test / preview: apply rank look without playing the full tween sequence.
func apply_rank_look(tier: int, title: String = "", call: String = "", is_item: bool = false) -> void:
	_flash_tier = clampi(tier, 1, 3)
	_title = title
	_call = call
	_is_item = is_item
	_prepare_band()
	_prepare_flash()
	_prepare_labels()
	_set_cutin_visible(true)


## The family sound lands with the coloured flash, under the card's own sound
## (which played at snap-in). Skipped where the card's own cue is held back.
func _play_family_sound() -> void:
	if card_id == "" or _aborted or _mute_snap_sfx or card_id == "leech_league":
		return
	## The swing that follows this banner makes the family's sound itself (Harpy's
	## Impatient: one lunge whoosh, not one here and a second on the lunge).
	if _mute_family_sfx:
		return
	if sfx == null or not sfx.has_method("play_event"):
		return
	var cue: String = FAMILIES.sound_of(card_id)
	if cue == "":
		return
	sfx.play_event(StringName(cue), {"db_offset": FAMILIES.SOUND_DB_OFFSET})


## The family movement on the cut-in portrait (lunge, swell, rise, wobble...). Poses
## are relative to where the portrait rests and keep its middle in place.
func _start_family_motion(fast: bool, dur_scale: float) -> void:
	_stop_family_motion()
	if _portrait == null or card_id == "" or _aborted:
		return
	var motion: String = FAMILIES.motion_of(card_id)
	if motion == "none" or JUICE.reduce_motion_on(self):
		return
	var tex: Texture2D = _portrait.texture
	if tex == null:
		return
	var base_pos: Vector2 = _portrait.position
	var base_scale: Vector2 = _portrait.scale
	var half: Vector2 = Vector2(tex.get_width(), tex.get_height()) * 0.5
	var centre: Vector2 = base_pos + base_scale * half
	var facing: float = -1.0 if _portrait_faces_left() else 1.0
	_motion_tw = create_tween()
	_motion_tw.tween_method(_apply_family_pose.bind(motion, centre, base_scale, half, facing), 0.0, 1.0, _dur(FAMILY_MOTION_MS, fast, dur_scale))


func _apply_family_pose(t: float, motion: String, centre: Vector2, base_scale: Vector2, half: Vector2, facing: float) -> void:
	if _portrait == null or not is_instance_valid(_portrait):
		return
	var pose: Dictionary = FAMILIES.motion_pose(motion, t, facing)
	var k: float = float(pose.get("scale", 1.0))
	var sc := Vector2(base_scale.x * k * float(pose.get("squash_x", 1.0)), base_scale.y * k)
	var rot: float = float(pose.get("rot", 0.0))
	var off: Vector2 = pose.get("offset", Vector2.ZERO)
	_portrait.scale = sc
	_portrait.rotation = rot
	_portrait.position = centre - (sc * half).rotated(rot) + off


func _stop_family_motion() -> void:
	if _motion_tw != null and is_instance_valid(_motion_tw):
		_motion_tw.kill()
	_motion_tw = null
	if _portrait != null and is_instance_valid(_portrait):
		_portrait.rotation = 0.0


func _prepare_labels() -> void:
	var s: Vector2 = _cutin_shift()
	_name_lbl.text = _title
	_name_lbl.visible = _title != ""
	GAME_FONTS.dress_card_title(_name_lbl, 36)
	_name_lbl.add_theme_color_override("font_color", Color("f0e6d8"))
	_name_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 1))
	_name_lbl.add_theme_constant_override("outline_size", 3)
	_name_lbl.position = Vector2(1000, 548) + s
	## Legacy Call label stays off for cut-in; Option B ability chip below the title.
	_call_lbl.visible = false
	_call_lbl.text = _call
	_rebuild_call_chip(s)
	_rebuild_rank_badge(s)
	if _line_host == null or _line_lbl == null:
		return
	_line_lbl.text = _line
	_line_host.visible = _line != ""
	if _line == "":
		return
	var font: Font = _line_lbl.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var text_sz: Vector2 = font.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	_line_host.size = Vector2(ceili(text_sz.x) + 20.0, ceili(text_sz.y) + 12.0)
	_line_host.position = Vector2(1000, 668) + s


func _rebuild_call_chip(shift: Vector2) -> void:
	if _call_chip == null:
		return
	for c in _call_chip.get_children():
		c.queue_free()
	if _call == "":
		_call_chip.visible = false
		return
	var ink: Color = UX.call_color(card_id) if card_id != "" else UX.CALL_ATK
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ink.r, ink.g, ink.b, 0.30)
	sb.border_color = ink
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.shadow_color = Color(ink.r, ink.g, ink.b, 0.32)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2.ZERO
	_call_chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call_chip.add_child(row)
	var kid: String = UX.def_id_of(_call)
	if kid != "":
		var ip: String = UX.keyword_icon_path(kid)
		if ResourceLoader.exists(ip):
			var tex: Texture2D = load(ip) as Texture2D
			if tex != null:
				var pic := TextureRect.new()
				pic.texture = tex
				pic.custom_minimum_size = Vector2(18, 18)
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(pic)
	var lab := Label.new()
	lab.text = _call
	GAME_FONTS.dress_body(lab, 18, true)
	lab.add_theme_color_override("font_color", ink)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lab)
	_call_chip.visible = true
	_call_chip.position = Vector2(1000, 598) + shift
	## Size after one frame when needed; use a reasonable min now.
	_call_chip.reset_size()


func _rebuild_rank_badge(shift: Vector2) -> void:
	if _rank_badge == null:
		return
	for c in _rank_badge.get_children():
		c.queue_free()
	if _is_item:
		_rank_badge.visible = false
		return
	var edge: Color = rank_edge(_flash_tier)
	var word: String = rank_badge_text(_flash_tier)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(edge.r * 0.22, edge.g * 0.18, edge.b * 0.14, 0.94)
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	if _flash_tier >= 3:
		sb.shadow_color = Color(edge.r, edge.g, edge.b, 0.45)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2.ZERO
	_rank_badge.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	## Badge chrome: uppercase styling of Jam's Minion / Elite / Boss words.
	lab.text = word.to_upper()
	GAME_FONTS.dress_body(lab, 14, true)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_badge.add_child(lab)
	_rank_badge.visible = true
	_rank_badge.reset_size()
	## Park cleanly above the title cluster on the strip.
	_rank_badge.position = Vector2(1000, 510) + shift


func _start_boss_pulse(fast: bool, dur_scale: float) -> void:
	_stop_boss_pulse()
	if _flash == null or _flash_tier < 3 or JUICE.reduce_motion_on(self):
		return
	_boss_pulse_tw = create_tween()
	_boss_pulse_tw.set_loops()
	var peak: Color = rank_flash(3)
	peak.a = 0.85
	var low: Color = rank_flash(3)
	low.a = 0.42
	var beat: float = _dur(220.0, fast, dur_scale)
	_boss_pulse_tw.tween_property(_flash, "modulate", peak, beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_boss_pulse_tw.tween_property(_flash, "modulate", low, beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_boss_pulse() -> void:
	if _boss_pulse_tw != null and is_instance_valid(_boss_pulse_tw):
		_boss_pulse_tw.kill()
	_boss_pulse_tw = null


func _spawn_boss_embers(fast: bool, dur_scale: float) -> void:
	_clear_embers()
	if _ember_host == null or JUICE.reduce_motion_on(self):
		return
	var origin: Vector2 = Vector2(750, 610) + _cutin_shift()
	for i in BOSS_EMBER_COUNT:
		var spark := Polygon2D.new()
		spark.name = "Ember%s" % i
		var r: float = 2.0 + float(i % 3)
		spark.polygon = PackedVector2Array([
			Vector2(-r, 0), Vector2(0, -r), Vector2(r, 0), Vector2(0, r),
		])
		var c: Color = Color(1.0, 0.45 + float(i % 3) * 0.1, 0.18, 0.9)
		spark.color = c
		spark.position = origin + Vector2(randf_range(-40.0, 40.0), randf_range(-30.0, 30.0))
		_ember_host.add_child(spark)
		var tw := spark.create_tween()
		var rise: Vector2 = spark.position + Vector2(randf_range(-30.0, 30.0), randf_range(-90.0, -40.0))
		var life: float = _dur(FRAME_MS * (6.0 + float(i % 4)), fast, dur_scale)
		tw.tween_property(spark, "position", rise, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spark, "modulate:a", 0.0, life)
		tw.tween_callback(spark.queue_free)


func _clear_embers() -> void:
	if _ember_host == null:
		return
	for c in _ember_host.get_children():
		c.queue_free()


func _prepare_portrait() -> void:
	_frame_texs.clear()
	_frame_i = 0
	if art != null and art.has_method("monster_slash_frames") and card_id != "":
		var frames: Array = art.monster_slash_frames(card_id)
		for f in frames:
			if f is Texture2D and f != null:
				_frame_texs.append(f)
	var still: Texture2D = _tex
	if still == null and art != null and card_id != "" and art.has_method("monster_still"):
		still = art.monster_still(card_id)
	if _portrait:
		_portrait.hframes = 1
		_portrait.vframes = 1
		_portrait.frame = 0
	if not _frame_texs.is_empty() and _frame_texs[0] is Texture2D and _frame_texs[0] != null:
		_portrait.texture = _frame_texs[0]
	else:
		_portrait.texture = still
	var s: float = _portrait_scale_for(_portrait.texture)
	_portrait.scale = _portrait_scale_vec(s)
	_portrait.position = _portrait_center()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if _jiggle_t >= 0.0:
		_jiggle_t += delta
		if _jiggle_t < ITEM_JIGGLE_S:
			_slash_dirty = true
	# Cut-in uses Node2D/Tween children — no Control redraw path.
	if _cutin_active:
		return
	# Item gutter: life tween (banner in/out) paints immediately; hold bob /
	# rays / Can't-Flee flash share CombatFxBudget.decor_step (heavy→4fps)
	# so attack_x5 does not queue_redraw every process tick.
	var step: float = FX_BUDGET.decor_step()
	if _slash_dirty:
		_slash_dirty = false
		_slash_wait = step
		queue_redraw()
		FRAME_METRICS.note_slash()
		return
	if step > 0.0:
		_slash_wait -= delta
		if _slash_wait > 0.0:
			return
		_slash_wait = step
	queue_redraw()
	FRAME_METRICS.note_slash()


func _draw() -> void:
	if _cutin_active:
		return
	if _life <= 0.01 or size.x < 32.0 or size.y < 32.0:
		return
	var a: float = clampf(_life, 0.0, 1.0)
	var r := Rect2(Vector2.ZERO, size)
	_draw_slash(r, a)
	## Slightly bigger frame and picture than before (168x128 / 112 -> 184x136 / 120).
	var port := Rect2(Vector2((size.x - 184.0) * 0.5, 6.0), Vector2(184, 136))
	var slide: float = lerpf(-90.0, 0.0, a)
	port.position.x += slide
	var jig_turn: float = 0.0
	var jig_hop: float = 0.0
	if _is_item and _jiggle_t >= 0.0 and _jiggle_t < ITEM_JIGGLE_S:
		var k: float = 1.0 - _jiggle_t / ITEM_JIGGLE_S
		jig_turn = sin(_jiggle_t * 42.0) * ITEM_JIGGLE_TURN * k
		jig_hop = -absf(sin(_jiggle_t * 21.0)) * ITEM_JIGGLE_HOP * k
	var fill := Color(0.08, 0.06, 0.05, 0.92 * a)
	draw_rect(port, fill, true)
	var edge := Color("e8c36a")
	edge.a = a
	if log_glow:
		edge = Color("fff0c0")
	var rim: Rect2 = port.grow(-3.0)
	if rim.size.x > 1.0 and rim.size.y > 1.0:
		draw_rect(rim, edge, false, 3.0)
	if _tex != null and is_instance_valid(_tex):
		var bob: float = sin(_clock * 8.0) * 2.0 * a
		var dest := Rect2(port.position + Vector2(32.0, 8.0 + bob + jig_hop), Vector2(120, 120))
		var mod := Color(1, 1, 1, a)
		var flip := _portrait_faces_left()
		var mid: Vector2 = dest.get_center()
		## Turn about the picture's centre (the jiggle), mirrored when it faces left.
		draw_set_transform(mid, jig_turn, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect(_tex, Rect2(-dest.size * 0.5, dest.size), false, mod)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var ink := Color("f0e6d8")
	ink.a = a
	var gold := Color("e8c36a")
	gold.a = a
	var y: float = port.end.y + 22.0
	if _is_item:
		_draw_centered(font, _title, y, 18, ink)
		if _call != "":
			y += 26.0
			var flash_gold := gold
			if _call == "Can't Flee" and sin(_clock * 14.0) > 0.0:
				flash_gold = Color("fff0c0")
				flash_gold.a = a
			_draw_centered(font, _call, y, 26, flash_gold)
	else:
		if _title != "":
			_draw_centered(font, _title, y, 18, ink)
			y += 22.0
		if _call != "":
			_draw_centered(font, _call, y, 22, gold)


func _draw_slash(r: Rect2, a: float) -> void:
	if r.size.x < 40.0 or r.size.y < 40.0:
		return
	var band := PackedVector2Array([
		r.position + Vector2(-20.0, r.size.y * 0.12),
		r.position + Vector2(r.size.x + 24.0, r.size.y * 0.02),
		r.position + Vector2(r.size.x + 24.0, r.size.y * 0.78),
		r.position + Vector2(-20.0, r.size.y * 0.92),
	])
	var dark := Color(0.04, 0.03, 0.03, 0.72 * a)
	draw_colored_polygon(band, dark)
	var gold := Color("e8c36a", 0.85 * a)
	draw_line(band[0], band[1], gold, 3.2, true)
	draw_line(band[3], band[2], gold, 2.2, true)
	var origin: Vector2 = r.position + Vector2(-8.0, r.size.y * 0.5)
	var dest: Vector2 = r.position + Vector2(r.size.x + 8.0, r.size.y * 0.38)
	FX_RAYS.draw(self, origin, dest, Color("e8c36a", 0.7 * a), _clock, false)


func _draw_centered(font: Font, text: String, y: float, fs: int, col: Color) -> void:
	if text == "":
		return
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := Vector2((size.x - sz.x) * 0.5, y)
	var out := Color(0.06, 0.05, 0.04, col.a)
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			draw_string(font, p + Vector2(ox, oy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, out)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
