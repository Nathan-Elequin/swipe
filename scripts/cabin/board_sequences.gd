class_name BoardSequences
extends Node
## Portal (lever) and 100% board timelines. Package D.
## Slice 3: 100% ceremony no longer grants start floors / shortcut splash.
## Host under home_cabin. Uses TrophyBoard API from Package B.


signal portal_finished(face_index: int)
signal shortcut_finished(face_index: int)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const SPLASH := preload("res://scripts/ui/biome_splash.gd")
const PATH_LINE := preload("res://scripts/cabin/map_path_line.gd")
const COPY := preload("res://scripts/player_copy.gd")
const PORTAL_VIS := preload("res://scripts/cabin/portal_visuals.gd")
const COMFORT := preload("res://scripts/comfort.gd")

const SCREEN_FADE := preload("res://scripts/fx/screen_fade.gd")
const RUMBLE_S := 1.4
const START_BANNER_BOTTOM := Vector2(945, 217)

var cabin = null
var board = null
var sfx = null
var held_map = null
var campaign_map = null
var main_ref = null
var reduce_motion := false

## Test spies (board_gates_selftest / biome_unlock_all_selftest / portal_end_reveal).
var last_reveal_bucket: int = -1
var last_reveal_entries: Array = []
var last_reveal_ctx: Dictionary = {}
var last_map_opts: Dictionary = {}
var last_picker_opts: Dictionary = {}
var last_splash_art: String = ""
var last_splash_music: String = ""
var last_nib_keys: Array = []
var last_splash_nib_keys: Array = []
var last_landed_hall: bool = false
## True only if an interactive start picker was left open (retired end-state).
## Nathan 2026-12-01: lever portal must land in the trophy hall, not the picker/run.
var last_landed_picker: bool = false
var last_focus_pool: String = ""
## True when portal finished with cabin hall control and no run/picker handoff.
var last_landed_cabin_only: bool = false
## Package E selftest: true only when a rumble shake tween/loop actually runs.
var last_shake_created: bool = false
## Slice 7: splash tint / Crystal-frame fallback / skip-to-reveal.
var last_splash_tint: Color = Color.WHITE
var last_splash_used_fallback: bool = false
var last_splash_skipped: bool = false
var last_portal_skipped_to_reveal: bool = false
var _busy := false


func setup(p_cabin, p_board, p_sfx = null, p_held_map = null, p_main = null) -> void:
	cabin = p_cabin
	board = p_board
	sfx = p_sfx
	held_map = p_held_map
	main_ref = p_main
	name = "BoardSequences"


func set_campaign_map(m) -> void:
	campaign_map = m


## Player pulled a READY lever on face_index.
## Same structure for every face: clunk → rumble → splash → hall → wake → map peek →
## (bucket reveal when the next biome has a pool) → trophy hall (cabin).
## Endless skips bucket reveal. Never starts a run; never leaves the interactive start picker open.
func portal(face_index: int) -> void:
	if _busy:
		return
	_busy = true
	last_landed_hall = false
	last_landed_picker = false
	last_landed_cabin_only = false
	last_focus_pool = ""
	last_reveal_ctx = {}
	last_picker_opts = {}
	last_splash_art = ""
	last_splash_music = ""
	last_nib_keys = []
	last_reveal_bucket = -1
	last_map_opts = {}
	last_splash_tint = Color.WHITE
	last_splash_used_fallback = false
	last_splash_skipped = false
	last_portal_skipped_to_reveal = false
	_hide_dev_and_tutorial_chrome()
	_set_main_portal_busy(true)
	var land_face := maxi(0, face_index)
	var land_next := ""
	var land_endless := false
	var rules: Dictionary = _rules()
	var state: Dictionary = _state()
	var faces: Array = MODEL.faces(rules, _items())
	if face_index < 0 or face_index >= faces.size():
		## Always land home — never leave the player on a dead screen.
		_land_portal_home(land_face, "", false, true)
		_set_main_portal_busy(false)
		return
	var face: Dictionary = faces[face_index]
	var pool_id := str(face.get("pool_id", ""))
	## Commit save first (SCREEN §7.1).
	var nxt: Dictionary = SHELL.open_portal(rules, state, pool_id)
	_write()
	if board != null and board.has_method("refresh"):
		board.refresh()
	KIT.cue(sfx, &"board.lever_clunk")
	await _wait(0.45)
	await _play_rumble()
	await _fade(0.3, true)
	var next_id := str(nxt.get("id", MODEL.next_biome_id(rules, face)))
	var is_endless: bool = bool(nxt.get("endless", false)) or next_id == "endless"
	if is_endless:
		next_id = "endless"
	land_next = next_id
	land_endless = is_endless
	var next_name := str(nxt.get("name", SHELL.biome_name(rules, next_id)))
	var prev_name := str(face.get("name", ""))
	var vars := _token_vars(face, next_name, prev_name)
	var slug := _portal_slug(next_id)
	## Slice 7: resolve splash frame + tint from PORTAL_VIS table (Crystal tint fallback).
	var visual: Dictionary = PORTAL_VIS.resolve(slug)
	var art := str(visual.get("path", "res://assets/ui/trophy_board/splash/portal_%s.png" % slug))
	var tint: Color = visual.get("tint", Color.WHITE) as Color
	last_splash_tint = tint
	last_splash_used_fallback = bool(visual.get("used_fallback", false))
	_start_splash_music(next_id)
	await _play_splash(
		next_id,
		art,
		_portal_keys(slug, ["1", "2"], ["nib.portal.1", "nib.portal.2"]),
		vars,
		&"sting.portal_open",
		tint,
		true
	)
	## Nathan lock: splash gone → trophy hall (not dungeon / not title).
	await _land_hall_after_splash(face_index, next_id)
	## Slice 7: click-to-skip on splash jumps straight to reveal (then house).
	var skip_to_reveal: bool = last_splash_skipped
	last_portal_skipped_to_reveal = skip_to_reveal
	if not skip_to_reveal:
		## Writer condition (1): endless rumble_wake only if a new pool activates — it does not.
		var wake_keys: Array = _portal_keys(slug, ["rumble_wake"], ["nib.portal.rumble_wake"])
		if is_endless:
			wake_keys = ["nib.portal.rumble_wake"]
		await _nib(wake_keys, vars)
		await _fade(0.3, true)
		## Map beat: fog clears / endless stamp unlocks (lever already made next startable).
		await _present_map(
			{"reveal": next_id, "read_only": true},
			_portal_keys(slug, ["map"], ["nib.portal.map"]),
			vars
		)
	## Writer condition (2): endless has no item-pool reveal beat.
	## Reveal Nib lines play in the hall AFTER Onward — never under/over the unlock plate
	## (that race soft-locked the shared tutorial unlock UI on itch).
	var reveal_nib_keys: Array = []
	if not is_endless:
		await _fade(0.3, true)
		var bucket_n: int = _bucket_for_next_biome(next_id, face_index)
		var reveal_ctx: Dictionary = _build_portal_reveal_ctx(rules, state, next_id, next_name, vars)
		reveal_nib_keys = _portal_keys(
			slug,
			["reveal.1", "reveal.cabinet"],
			["nib.portal.reveal.1", "nib.portal.reveal.cabinet"]
		)
		await _play_bucket_reveal(bucket_n, [], vars, reveal_ctx)
	await _fade(0.3, false)
	## Nathan 2026-12-01: end in the trophy hall with cabin control — lever only unlocks
	## startable. Do not open the start picker, commitment goal picker, or begin a run/wheel.
	_land_portal_home(face_index, land_next, land_endless, false)
	if not reveal_nib_keys.is_empty():
		await _nib(reveal_nib_keys, vars)
	_set_main_portal_busy(false)
	_busy = false
	portal_finished.emit(face_index)


## Face first reaches 100% (gild / chime; b5 → ending drawer).
## Slice 3: no start-floor grant, no shortcut splash / nib.shortcut.* copy.
func shortcut(face_index: int) -> void:
	if _busy:
		return
	_busy = true
	_hide_dev_and_tutorial_chrome()
	var rules: Dictionary = _rules()
	var state: Dictionary = _state()
	var faces: Array = MODEL.faces(rules, _items())
	if face_index < 0 or face_index >= faces.size():
		_busy = false
		return
	var face: Dictionary = faces[face_index]
	var pool_id := str(face.get("pool_id", ""))
	if _board_complete_seen(pool_id):
		_busy = false
		return
	if board != null and board.has_method("play_gild"):
		board.play_gild(face_index, reduce_motion)
	KIT.cue(sfx, &"board.complete_chime")
	if cabin != null and cabin.has_method("nib_react"):
		cabin.nib_react()
	await _wait(0.8 if not reduce_motion else 0.3)
	var vars := _token_vars(face, "", str(face.get("name", "")))
	## Shadow Abyss 100%: ending drawer.
	if face_index >= 4 or pool_id == SHELL.last_tip_biome_id(rules):
		await _nib(["nib.board.complete_final"], vars)
		SHELL.mark_board_complete_seen(state, pool_id)
		var end: Dictionary = SHELL.complete_abyss_board(rules, state, _items())
		_write()
		if bool(end.get("show_drawer", false)) and campaign_map != null and campaign_map.has_method("show_drawer"):
			campaign_map.show_drawer()
			if campaign_map.has_signal("continued"):
				await campaign_map.continued
			SHELL.mark_drawer_seen(state)
			_write()
			if campaign_map.has_method("hide_map"):
				campaign_map.hide_map()
		_restore_hall_control(face_index)
		_busy = false
		shortcut_finished.emit(face_index)
		return
	## Intermediate boards: celebrate only — startability is lever/portal (Slice 2).
	SHELL.mark_board_complete_seen(state, pool_id)
	_write()
	_restore_hall_control(face_index)
	_busy = false
	shortcut_finished.emit(face_index)


# --- beats ------------------------------------------------------------------


func _play_rumble() -> void:
	## Duck comes from sfx-map board.rumble.duck_music (−12) via play_event — do not duck again here.
	KIT.cue(sfx, &"board.rumble")
	## Package E: Nib gasps during the rumble. Music duck is on board.rumble in sfx-map (#503).
	if cabin != null and cabin.has_method("nib_gasp"):
		cabin.nib_gasp()
	var root: Node = cabin if cabin != null else self
	var shake_target: Node2D = null
	## Selftests spy this: when reduce_motion, never create a shake tween.
	last_shake_created = false
	if cabin != null and cabin.get("_int_root") is Node2D:
		shake_target = cabin.get("_int_root")
	elif cabin != null and cabin is Node2D:
		shake_target = cabin
	## Screen shake off works like Reduce motion here: the room dims instead of shaking.
	if reduce_motion or not COMFORT.screen_shake_on(cabin if cabin is Node else self):
		## Dim pulse instead of shake / dust.
		var tween_host: Node = self
		if cabin is Node and (cabin as Node).is_inside_tree():
			tween_host = cabin
		if root is CanvasItem and tween_host.is_inside_tree():
			var ci := root as CanvasItem
			var base := ci.modulate
			var tw := tween_host.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(ci, "modulate", base.darkened(0.25), 0.2 / maxf(0.001, Engine.time_scale))
			tw.tween_property(ci, "modulate", base, 0.2 / maxf(0.001, Engine.time_scale))
			await tw.finished
		else:
			await _wait(0.4)
	else:
		last_shake_created = true
		await _shake_and_dust(shake_target, RUMBLE_S)


func _shake_and_dust(target: Node2D, seconds: float) -> void:
	var host: Node = cabin if cabin != null else self
	var dust_parent: Node = host
	if cabin != null and cabin.get("_int_root") != null:
		dust_parent = cabin.get("_int_root")
	for i in 10:
		var mote := TextureRect.new()
		mote.texture = KIT.ui_tex("trophy_board/dust_fall_f0.png")
		mote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mote.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mote.stretch_mode = TextureRect.STRETCH_KEEP
		mote.size = Vector2(16, 16)
		mote.position = Vector2(randf() * 1680.0, -16.0 - randf() * 40.0)
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.z_index = 80
		dust_parent.add_child(mote)
		var fall_t: float = 0.6 + randf() * 0.5
		var delay: float = randf() * 0.8
		var twm := create_tween()
		twm.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		twm.tween_interval(delay / maxf(0.001, Engine.time_scale))
		twm.tween_property(mote, "position:y", 900.0 + randf() * 120.0, fall_t / maxf(0.001, Engine.time_scale))
		twm.tween_callback(mote.queue_free)
	if target == null:
		await _wait(seconds)
		return
	var origin := target.position
	var elapsed := 0.0
	var step := 1.0 / 30.0
	while elapsed < seconds:
		var amp: float = 10.0 * (1.0 - elapsed / seconds)
		target.position = origin + Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		await _wait(step)
		elapsed += step
	target.position = origin


func _play_splash(
	biome_id: String,
	art_path: String,
	nib_keys: Array,
	vars: Dictionary,
	sting: StringName,
	art_modulate: Color = Color.WHITE,
	portal_cutscene_skip: bool = false
) -> void:
	last_splash_art = art_path
	last_nib_keys = nib_keys.duplicate()
	last_splash_nib_keys = nib_keys.duplicate()
	last_splash_skipped = false
	_hide_dev_and_tutorial_chrome()
	KIT.cue(sfx, sting)
	var splash = SPLASH.new()
	var layer_parent: Node = cabin if cabin != null else self
	layer_parent.add_child(splash)
	var ctx := {
		"biome_name": SHELL.biome_name(_rules(), biome_id) if biome_id != "endless" else "Endless",
		"art_override": art_path,
		"art_modulate": art_modulate,
		"nib_lines": nib_keys,
		"nib_vars": vars,
		"dungeon": 0,
		## Slice 7: first click dismisses the whole splash (jump toward reveal).
		"portal_cutscene_skip": portal_cutscene_skip,
	}
	await splash.play_in(biome_id if biome_id != "endless" else "b5", ctx)
	## Headless / fast selftests cannot click — auto-dismiss (not a player skip-to-reveal).
	if reduce_motion or Engine.time_scale >= 4.0:
		if splash.has_method("_dismiss_from_input"):
			splash._dismiss_from_input()
		elif splash.has_signal("dismissed"):
			splash.dismissed.emit()
		last_splash_skipped = false
	else:
		await splash.wait_dismissed()
		last_splash_skipped = splash.was_skipped() if splash.has_method("was_skipped") else false
	await splash.play_out()
	_hide_biome_splash()


## After splash dismiss: fade wipe out, hide BiomeSplash, restore trophy hall + cabin music.
func _land_hall_after_splash(face_index: int, _biome_id: String) -> void:
	_hide_biome_splash()
	_restore_cabin_music()
	_hide_dev_and_tutorial_chrome()
	## Ensure hall / board are the live surface before the wipe clears.
	if cabin != null:
		## Cabin must stay up — never flash Main title / Developer Test under a wipe.
		if cabin is CanvasItem:
			(cabin as CanvasItem).visible = true
		if cabin.has_method("show_menu"):
			cabin.show_menu("hall")
		elif cabin.has_method("pan_to"):
			cabin.pan_to("hall")
		if cabin.has_method("_release_cabin_tree_pause"):
			cabin._release_cabin_tree_pause()
	if board != null and board.has_method("slide_to"):
		board.slide_to(face_index, true)
	if board != null and board.has_method("refresh"):
		board.refresh()
	await _fade(0.3, false)
	_hide_biome_splash()
	## Belt-and-suspenders: never leave an opaque full-screen wipe on the cabin.
	_clear_opaque_wipes()
	last_landed_hall = true


func _clear_opaque_wipes() -> void:
	var wipe := _ensure_board_fade()
	wipe.modulate.a = 0.0
	wipe.visible = false
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var roots: Array = []
	if cabin != null:
		roots.append(cabin)
	roots.append(self)
	if main_ref != null:
		roots.append(main_ref)
	for parent in roots:
		if parent == null or not (parent is Node):
			continue
		_clear_opaque_under(parent as Node, wipe)


func _clear_opaque_under(parent: Node, wipe: ColorRect) -> void:
	for child in parent.get_children():
		if child == null or not is_instance_valid(child):
			continue
		if child is ColorRect and child != wipe:
			var cr := child as ColorRect
			## CabinRoot is a full-rect ColorRect on Main. Treating "full" as a wipe
			## hid/freed the trophy hall after splash and left the empty New wheel.
			if cr == cabin or str(cr.name) == "CabinRoot":
				continue
			if str(cr.name) == "CabinRoomFade":
				cr.modulate.a = 0.0
				cr.visible = false
				continue
			## Only named board wipes or anonymous high-z fades — never the cabin.
			var is_wipe: bool = str(cr.name) == "BoardFadeWipe" or (
				cr.z_index >= 100 and (str(cr.name).contains("Wipe") or str(cr.name).contains("Fade"))
			)
			if is_wipe and cr.modulate.a > 0.05:
				cr.modulate.a = 0.0
				cr.visible = false
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if str(cr.name) != "BoardFadeWipe":
					cr.queue_free()
		elif child is CanvasLayer:
			var layer := child as CanvasLayer
			## Orphan BiomeSplash / fade layers left at full opacity.
			if str(layer.name) == "BiomeSplash" or (layer.get_script() == SPLASH):
				layer.visible = false
				if layer.has_method("queue_free"):
					layer.queue_free()


func _hide_biome_splash() -> void:
	var roots: Array = []
	if cabin != null:
		roots.append(cabin)
	roots.append(self)
	if main_ref != null:
		roots.append(main_ref)
	for root in roots:
		if root == null or not (root is Node):
			continue
		_hide_splash_under(root as Node)


func _hide_splash_under(root: Node) -> void:
	for child in root.get_children():
		if child == null or not is_instance_valid(child):
			continue
		if str(child.name) == "BiomeSplash" or child.get_script() == SPLASH:
			child.visible = false
			if child is CanvasLayer:
				(child as CanvasLayer).visible = false
			if child.has_method("queue_free"):
				child.queue_free()


func _start_splash_music(biome_id: String) -> void:
	last_splash_music = str(biome_id)
	if sfx == null:
		return
	## Fade the newly opened biome bed in over ~1.5s while the splash holds.
	if sfx.has_method("music_biome_dungeon"):
		sfx.music_biome_dungeon(biome_id, 1.5)
	elif sfx.has_method("dungeon_bed_for_biome") and sfx.has_method("music_to"):
		var bed: StringName = sfx.dungeon_bed_for_biome(biome_id)
		if bed != &"":
			sfx.music_to(bed, 1.5)


func _restore_cabin_music() -> void:
	if sfx == null:
		return
	## Back in the hall: intentional cabin bed (clears biome delve lock).
	## Do not music_to(cabin) while locked — that path is refused after map/portal splash.
	if sfx.has_method("music_cabin"):
		sfx.music_cabin()
	elif sfx.has_method("music_to"):
		sfx.music_to(&"cabin", 1.0)


func _present_map(opts: Dictionary, nib_keys: Array, vars: Dictionary) -> void:
	var merged: Dictionary = opts.duplicate(true)
	merged["reduce_motion"] = reduce_motion
	last_map_opts = merged.duplicate(true)
	last_nib_keys = nib_keys.duplicate()
	_hide_dev_and_tutorial_chrome()
	## Clear the black wipe so the map is visible under the ceremony.
	_clear_opaque_wipes()
	var map = held_map
	if map == null and cabin != null and cabin.get("held_map") != null:
		map = cabin.held_map
	if map == null and campaign_map != null:
		if campaign_map.has_method("show_map"):
			campaign_map.show_map(_rules(), _state(), {}, merged)
		if campaign_map.has_method("held_map"):
			map = campaign_map.held_map()
		elif campaign_map.get("held") != null:
			map = campaign_map.get("held")
		else:
			map = campaign_map
	elif map != null and map.has_method("present"):
		map.present(_rules(), _state(), {}, merged)
	await _nib(nib_keys, vars)
	## Soft-lock fix: read_only Space emits peek_closed on campaign_map (not closed).
	## Prefer campaign_map for dismiss signals; held_map only has closed (X button).
	var dismiss_target = campaign_map if campaign_map != null else map
	await _await_map_dismiss(dismiss_target)
	if campaign_map != null and campaign_map.has_method("hide_map"):
		campaign_map.hide_map()
	elif map != null:
		map.visible = false
	_hide_dev_and_tutorial_chrome()
	_clear_opaque_wipes()


func _await_map_dismiss(map) -> void:
	if map == null:
		await _wait(0.2)
		return
	## Auto-continue after a short beat in headless / reduce path.
	if Engine.is_editor_hint() or reduce_motion or Engine.time_scale >= 4.0:
		await _wait(0.2)
		if map.has_method("hide_map"):
			map.hide_map()
		else:
			map.visible = false
		if map.has_signal("closed"):
			map.closed.emit()
		return
	var done := {"v": false}
	var finish := func(_a = null) -> void:
		done["v"] = true
	if map.has_signal("closed"):
		map.closed.connect(finish, CONNECT_ONE_SHOT)
	if map.has_signal("peek_closed"):
		## Soft-lock root cause: read_only Space → peek_closed, never closed.
		map.peek_closed.connect(finish, CONNECT_ONE_SHOT)
	var held = null
	if map.has_method("held_map"):
		held = map.held_map()
	elif map.get("held") != null:
		held = map.get("held")
	if held != null and held.has_signal("closed") and held != map:
		held.closed.connect(finish, CONNECT_ONE_SHOT)
	while not done["v"]:
		if map.get("visible") == false:
			break
		await _wait(0.05)


func _play_bucket_reveal(
	bucket_n: int,
	nib_keys: Array,
	vars: Dictionary,
	portal_ctx: Dictionary = {}
) -> void:
	last_reveal_bucket = bucket_n
	last_reveal_ctx = portal_ctx.duplicate(true)
	last_nib_keys = nib_keys.duplicate()
	_hide_dev_and_tutorial_chrome()
	## Reveal paints its own dark plate — wipe must be clear or player sees black forever.
	_clear_opaque_wipes()
	var entries: Array = []
	if main_ref != null and main_ref.has_method("bucket_reveal_for"):
		entries = main_ref.bucket_reveal_for(bucket_n)
	elif main_ref != null and main_ref.has_method("_bucket_entries"):
		entries = main_ref._bucket_entries(bucket_n)
	last_reveal_entries = entries.duplicate()
	if main_ref != null and main_ref.get("_bucket_reveal") != null:
		var br = main_ref.get("_bucket_reveal")
		if br.has_method("play"):
			if main_ref.get("_unlock_screen") != null:
				main_ref.set("_unlock_screen", true)
			if main_ref.has_method("_hide_board_for_unlock"):
				main_ref._hide_board_for_unlock()
			## Do NOT open cabin Nib over this plate — full-rect dialog STOP raced Onward
			## and soft-locked the shared tutorial unlock UI. Callers speak after land.
			if reduce_motion or Engine.time_scale >= 4.0:
				call_deferred("_auto_finish_bucket_reveal", br)
			await br.play(bucket_n, entries, portal_ctx)
			_force_close_bucket_reveal()
			_restore_main_ui_after_unlock()
			_hide_dev_and_tutorial_chrome()
			_clear_opaque_wipes()
			return
	## Headless / missing reveal: optional nib only when caller still passes keys.
	if not nib_keys.is_empty():
		await _nib(nib_keys, vars)


## Slice 5 portal reveal plate: biome name, live cabinet 0/5, grandfather reminder.
func _build_portal_reveal_ctx(
	rules: Dictionary,
	state: Dictionary,
	next_id: String,
	next_name: String,
	vars: Dictionary
) -> Dictionary:
	var quota := SHELL.quota_of(rules)
	var count := SHELL.cabinet_count(state, next_id, _items(), rules)
	var slug := _portal_slug(next_id)
	var following: Dictionary = SHELL.next_after_pool(rules, next_id)
	var next_next_name := str(following.get("name", ""))
	var fill_vars := {
		"hero": str(vars.get("hero", "Sprout")),
		"biome": next_name,
		"cabinet": next_name,
		"prev": str(vars.get("prev", "")),
		"next": next_next_name if next_next_name != "" else "the next place",
		"quota": str(quota),
		"count": str(count),
	}
	## Abyss next: remind that Cinder's cabinet (not a lever) opens Abyss start.
	var last_tip := SHELL.last_tip_biome_id(rules)
	var reminder_key := "nib.portal.%s.reveal.cabinet" % slug
	if next_id == last_tip or next_id == "b5":
		fill_vars["cabinet"] = SHELL.biome_name(rules, "b4")
		fill_vars["biome"] = SHELL.biome_name(rules, "b4")
		fill_vars["next"] = next_name
		reminder_key = "nib.portal.shadow.reveal.cabinet"
	## Grandpa's Will on: remind with gold-seal wording, never "fill the cabinet / pull the lever".
	var will_on: bool = preload("res://scripts/will_rules.gd").is_on(rules)
	var base_reminder: String = reminder_key if COPY.has_key(reminder_key) else "nib.portal.reveal.cabinet"
	var reminder := COPY.unlock_fill(
		base_reminder,
		will_on,
		fill_vars,
		"Find {quota} unique things for {cabinet}. That opens the way to {next}."
	)
	## Stirring Next: upcoming unlock-track threats (global — not falsely biome-local).
	var stirring: Array = _stirring_forecast(rules, state, next_id)
	return {
		"biome_id": next_id,
		"biome_name": next_name,
		"biome_slug": slug,
		"slug": slug,
		"count": count,
		"quota": quota,
		"progress": "%d/%d" % [count, quota],
		"reminder": reminder,
		"reminder_key": reminder_key,
		"stirring": stirring,
	}


## Upcoming monsters from later pools / Will notches — honest global forecast.
func _stirring_forecast(rules: Dictionary, state: Dictionary, just_opened: String, limit: int = 6) -> Array:
	var out: Array = []
	if main_ref == null:
		return out
	## Prefer Grandpa's Will upcoming track when Will is on.
	if main_ref.has_method("_will_stirring_forecast") and main_ref.has_method("_will_on") and main_ref._will_on():
		var shown_i: int = int(main_ref._will_now().get("shown", 0)) - 1
		return main_ref._will_stirring_forecast(maxi(0, shown_i), limit)
	## Cabin cabinets (Will off): silhouettes from later biome pools, labeled as mountain-wide.
	var biomes: Array = SHELL.biomes_of(rules)
	var passed := false
	for biome in biomes:
		var bid := str(biome.get("id", ""))
		if bid == just_opened:
			passed = true
			continue
		if not passed:
			continue
		if main_ref.has_method("bucket_reveal_for"):
			var bucket_n: int = _bucket_for_next_biome(bid, -1)
			if bucket_n <= 0:
				continue
			for entry in main_ref.bucket_reveal_for(bucket_n):
				if str(entry.get("kind", "")) != "Foe":
					continue
				out.append({
					"id": str(entry.get("id", "")),
					"name": str(entry.get("name", "")),
					"tex": entry.get("tex", null),
					"rank": int(entry.get("tier", 1)),
					"tier": int(entry.get("tier", 1)),
				})
				if out.size() >= limit:
					return out
	return out


## Always land in the trophy hall. Remember focus_pool for a later manual map open.
## Does not open the interactive start picker / commitment goal picker and does not start a run.
func _land_portal_home(
	face_index: int,
	next_id: String,
	_is_endless: bool,
	emit_finished: bool
) -> void:
	## Strip every overlay that can soft-lock a cabin return (unlock plate, goal picker, map).
	_force_close_bucket_reveal()
	_close_commitment_goal_picker()
	_restore_main_ui_after_unlock()
	_restore_hall_control(face_index)
	last_focus_pool = str(next_id)
	if cabin != null and cabin.has_method("set_map_focus_pool"):
		cabin.set_map_focus_pool(next_id)
	## Close any map / picker left from the read-only map beat — stay in the hall.
	_close_portal_maps()
	last_picker_opts = {}
	last_landed_picker = false
	last_landed_cabin_only = true
	if main_ref != null and main_ref.has_method("return_to_cabin_after_portal"):
		main_ref.return_to_cabin_after_portal()
	if emit_finished:
		_busy = false
		_set_main_portal_busy(false)
		portal_finished.emit(face_index)


func _force_close_bucket_reveal() -> void:
	if main_ref == null:
		return
	var br = main_ref.get("_bucket_reveal")
	if br == null:
		return
	if br.has_method("force_close"):
		br.force_close()
	elif br.has_method("force_continue"):
		br.force_continue()
		if br is CanvasItem:
			(br as CanvasItem).visible = false
		if br.get("_playing") != null:
			br.set("_playing", false)
	elif br is CanvasItem:
		(br as CanvasItem).visible = false


func _close_commitment_goal_picker() -> void:
	## "How far do you want to go?" must never sit above the cabin after a lever.
	if main_ref == null:
		return
	if main_ref.has_method("escape_overlays_after_cabin_portal"):
		main_ref.escape_overlays_after_cabin_portal()
		return
	var picker = main_ref.get("playtest_commitment_picker")
	if picker != null and picker.has_method("close_picker"):
		picker.close_picker()
	elif picker is CanvasItem:
		(picker as CanvasItem).visible = false


## Kept for callers/tests that still name the helper; no longer opens a launch picker.
func _open_start_picker(focus_pool: String) -> void:
	last_focus_pool = str(focus_pool)
	if cabin != null and cabin.has_method("set_map_focus_pool"):
		cabin.set_map_focus_pool(focus_pool)
	last_picker_opts = {
		"focus_pool": focus_pool,
		"read_only": true,
		"reduce_motion": reduce_motion,
		"cabin_land": true,
	}
	_close_portal_maps()


func _close_portal_maps() -> void:
	if campaign_map != null:
		if campaign_map.has_method("hide_map"):
			campaign_map.hide_map()
		elif campaign_map is CanvasItem:
			(campaign_map as CanvasItem).visible = false
	var map = held_map
	if map == null and cabin != null and cabin.get("held_map") != null:
		map = cabin.held_map
	if map != null:
		if map.has_method("close"):
			map.close()
		elif map is CanvasItem:
			(map as CanvasItem).visible = false


## Bucket reveal hides main._ui_root; always put it back so the wheel never shows through.
func _restore_main_ui_after_unlock() -> void:
	if main_ref == null:
		return
	if main_ref.get("_unlock_screen") != null:
		main_ref.set("_unlock_screen", false)
	if main_ref.has_method("restore_ui_after_cabin_unlock"):
		main_ref.restore_ui_after_cabin_unlock()
		return
	var ui = main_ref.get("_ui_root")
	if ui is CanvasItem:
		(ui as CanvasItem).visible = true


func _auto_finish_bucket_reveal(br) -> void:
	await _wait(0.15)
	if br == null or not is_instance_valid(br):
		return
	if br.has_method("force_close"):
		br.force_close()
	elif br.has_method("force_continue"):
		br.force_continue()
	else:
		br.set("_go", true)


func _nib(keys: Array, vars: Dictionary) -> void:
	if keys.is_empty():
		return
	last_nib_keys = keys.duplicate()
	## Resolve per-biome → generic so dialog always has text.
	var resolved: Array = []
	for raw in keys:
		resolved.append(_resolve_copy_key(str(raw)))
	if cabin != null and cabin.has_method("nib_talk"):
		## Prefer cabin dialog if present.
		var dialog = cabin.get("_dialog")
		if dialog != null and dialog.has_method("say"):
			dialog.say(resolved, [], vars)
			if dialog.has_signal("finished"):
				## Headless / fast: auto-advance Nib lines.
				if reduce_motion or Engine.time_scale >= 4.0:
					await _wait(0.05)
					if dialog.has_method("_close"):
						dialog._close(-1)
					elif dialog.has_signal("finished"):
						dialog.finished.emit(-1)
					return
				await dialog.finished
				return
	## Fallback: no-op wait so sequences stay timed in tests.
	await _wait(0.05)


func _portal_slug(biome_id: String) -> String:
	if biome_id == "endless":
		return "endless"
	return str(MODEL.SLUGS.get(biome_id, biome_id))


## Prefer per-biome keys; fall back to generic keys when a row is missing.
func _portal_keys(slug: String, parts: Array, generics: Array) -> Array:
	var out: Array = []
	for i in parts.size():
		var part := str(parts[i])
		var specific := "nib.portal.%s.%s" % [slug, part]
		var generic := str(generics[i]) if i < generics.size() else specific
		out.append(specific if COPY.has_key(specific) else generic)
	return out


func _resolve_copy_key(key: String) -> String:
	if COPY.has_key(key) and COPY.text(key, "").strip_edges() != "":
		return key
	## nib.portal.ashen.1 → nib.portal.1 ; nib.portal.endless.rumble_wake → nib.portal.rumble_wake
	if key.begins_with("nib.portal."):
		var rest := key.substr("nib.portal.".length())
		var dot := rest.find(".")
		if dot >= 0:
			var generic := "nib.portal.%s" % rest.substr(dot + 1)
			if COPY.has_key(generic):
				return generic
	if key.begins_with("nib.shortcut."):
		var rest2 := key.substr("nib.shortcut.".length())
		var dot2 := rest2.find(".")
		if dot2 >= 0:
			var generic2 := "nib.shortcut.%s" % rest2.substr(dot2 + 1)
			if COPY.has_key(generic2):
				return generic2
	return key


## face 0 (b1) opens b2 → bucket 2; face 1 opens b3 → bucket 3; …
func _bucket_for_next_biome(next_id: String, face_index: int) -> int:
	match next_id:
		"b2":
			return 2
		"b3":
			return 3
		"b4":
			return 4
		"b5":
			return 5
		_:
			return face_index + 2


func _hide_dev_and_tutorial_chrome() -> void:
	if cabin != null and cabin.has_method("hide_cabin_dev_strip"):
		cabin.hide_cabin_dev_strip()
	if main_ref == null:
		return
	## Title / Developer Test strip must never appear mid-portal.
	if main_ref.get("overlay") != null:
		main_ref.overlay.visible = false
	if main_ref.get("overlay_tools_row") != null:
		main_ref.overlay_tools_row.visible = false
	if main_ref.get("overlay_dev") != null:
		main_ref.overlay_dev.visible = false
	if main_ref.get("tut") != null:
		var tut = main_ref.tut
		if tut is CanvasItem:
			(tut as CanvasItem).visible = false
	## Tutorial guide / unlock screen leftovers.
	if main_ref.get("_unlock_screen") == true and main_ref.get("_bucket_reveal") != null:
		var br = main_ref.get("_bucket_reveal")
		if br != null and br.get("visible") == true and not br.get("_playing"):
			br.visible = false


func _restore_hall_control(face_index: int) -> void:
	_hide_dev_and_tutorial_chrome()
	_clear_opaque_wipes()
	_hide_biome_splash()
	if cabin != null:
		if cabin is CanvasItem:
			(cabin as CanvasItem).visible = true
		if cabin.has_method("_release_cabin_tree_pause"):
			cabin._release_cabin_tree_pause()
		var cur_room := str(cabin.get("_current_room")) if cabin.get("_current_room") != null else ""
		if cur_room != "hall" and cabin.has_method("pan_to"):
			cabin.pan_to("hall")
	if board != null and board.has_method("slide_to"):
		board.slide_to(face_index, true)
	if board != null and board.has_method("refresh"):
		board.refresh()
	last_landed_hall = true


func _finish_portal(face_index: int, emit_finished: bool) -> void:
	_restore_hall_control(face_index)
	_busy = false
	if emit_finished:
		portal_finished.emit(face_index)


func is_busy() -> bool:
	return _busy


func _set_main_portal_busy(on: bool) -> void:
	if main_ref == null:
		return
	if main_ref.has_method("set_cabin_portal_busy"):
		main_ref.set_cabin_portal_busy(on)
	elif main_ref.get("_cabin_portal_busy") != null:
		main_ref.set("_cabin_portal_busy", on)


func _fade(seconds: float, to_black: bool) -> void:
	var wipe: ColorRect = _ensure_board_fade()
	## Camera wipe / fade: drop any line-bound Nib pointer so it cannot linger.
	if cabin != null and cabin.has_method("clear_nib_pointer"):
		cabin.clear_nib_pointer()
	## Instant final state for reduce-motion / fast selftests — never leave alpha stuck at 1.
	if reduce_motion or Engine.time_scale >= 4.0:
		wipe.visible = to_black
		wipe.modulate.a = 1.0 if to_black else 0.0
		if not to_black:
			wipe.visible = false
			wipe.modulate.a = 0.0
		await _wait(seconds)
		if not to_black:
			_clear_opaque_wipes()
		return
	wipe.visible = true
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe.modulate.a = 0.0 if to_black else 1.0
	## One fade for every screen change: the shared length and curve, not `seconds`.
	var tw: Tween = SCREEN_FADE.tween_wipe(self, wipe, to_black)
	## Guaranteed cleanup if the tween is killed mid-crossfade (music interrupt / skip).
	var finished_ok := false
	tw.finished.connect(func() -> void: finished_ok = true, CONNECT_ONE_SHOT)
	await tw.finished
	if not to_black or not finished_ok:
		wipe.modulate.a = 0.0 if not to_black else wipe.modulate.a
		if not to_black:
			wipe.visible = false
			wipe.modulate.a = 0.0
			_clear_opaque_wipes()


## One named, reused full-screen wipe. Never spawn anonymous ColorRects.
func _ensure_board_fade() -> ColorRect:
	if cabin != null and cabin.has_method("_ensure_fade"):
		var from_cabin = cabin._ensure_fade()
		if from_cabin is ColorRect:
			return from_cabin as ColorRect
	var parent: Node = cabin if cabin != null else self
	var existing = parent.get_node_or_null("BoardFadeWipe")
	if existing is ColorRect:
		return existing as ColorRect
	var wipe := ColorRect.new()
	wipe.name = "BoardFadeWipe"
	wipe.color = Color("0B0706")
	wipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe.z_index = 200
	wipe.visible = false
	wipe.modulate.a = 0.0
	parent.add_child(wipe)
	return wipe


func _wait(seconds: float) -> void:
	var t: float = seconds / maxf(0.001, Engine.time_scale)
	var tree: SceneTree = get_tree()
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	## Cabin leaves SceneTree.paused while open — ignore_pause so portal/splash never sticks black.
	await tree.create_timer(t, true, false, true).timeout


func _token_vars(face: Dictionary, next_name: String, biome_or_prev: String) -> Dictionary:
	var hero := "Sprout"
	if cabin != null and cabin.get("hero_name") != null:
		hero = str(cabin.hero_name)
	return {
		"hero": hero,
		"biome": str(face.get("name", biome_or_prev)),
		"prev": biome_or_prev,
		"next": next_name,
		"the_grumble": "Mount Grumblegut",
		"grandpa|poss": "Grandpa's",
	}


func _rules() -> Dictionary:
	if cabin != null and cabin.has_method("_biome_rules"):
		return cabin._biome_rules()
	if main_ref != null and main_ref.get("_campaign") != null:
		return main_ref._campaign.rules
	return SHELL.read_json(SHELL.DATA_PATH)


func _state() -> Dictionary:
	if cabin != null and cabin.get("_campaign_shell") != null:
		return cabin._campaign_shell.state
	if cabin != null and cabin.has_method("_campaign_shell_state"):
		return cabin._campaign_shell_state()
	if main_ref != null and main_ref.get("_campaign") != null:
		return main_ref._campaign.state
	return SHELL.fresh_state()


func _items() -> Dictionary:
	if cabin != null and typeof(cabin.get("items_by_id")) == TYPE_DICTIONARY:
		return cabin.items_by_id
	if main_ref != null and typeof(main_ref.get("items_by_id")) == TYPE_DICTIONARY:
		return main_ref.items_by_id
	return {}


func _write() -> void:
	if cabin != null and cabin.get("_campaign_shell") != null and cabin._campaign_shell.has_method("write"):
		cabin._campaign_shell.write()
	elif main_ref != null and main_ref.get("_campaign") != null and main_ref._campaign.has_method("write"):
		main_ref._campaign.write()


func _board_complete_seen(pool_id: String) -> bool:
	var seen: Variant = _state().get("board_complete_seen", [])
	if typeof(seen) != TYPE_ARRAY and typeof(seen) != TYPE_PACKED_STRING_ARRAY:
		return false
	return (seen as Array).has(pool_id)
