extends SceneTree
## Portal end-beat — reveal cabinet ctx + land in trophy hall (not start picker / run).
## Run: godot --headless --path . --script res://scripts/dev/portal_end_reveal_selftest.gd
## Expect: PORTAL_END_REVEAL_OK


const SHELL := preload("res://scripts/campaign_shell.gd")
const SEQ := preload("res://scripts/cabin/board_sequences.gd")
const COPY := preload("res://scripts/player_copy.gd")
const BR := preload("res://scripts/bucket_reveal.gd")


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = _reveal_ui_ctx() or failed
	failed = await _portal_lands_home() or failed
	failed = await _complete_board_skips_shortcut() or failed
	if failed:
		print("PORTAL_END_REVEAL_FAIL")
		quit(1)
		return
	print("PORTAL_END_REVEAL_OK")
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var seq_src := FileAccess.get_file_as_string("res://scripts/cabin/board_sequences.gd")
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var br_src := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	failed = _check(failed, "seq.has_land_home", seq_src.find("func _land_portal_home") >= 0) or failed
	failed = _check(failed, "seq.has_close_maps", seq_src.find("func _close_portal_maps") >= 0) or failed
	failed = _check(failed, "seq.has_reveal_ctx", seq_src.find("func _build_portal_reveal_ctx") >= 0) or failed
	## Softlock path: portal must not await shortcut after the reveal.
	var portal_i := seq_src.find("func portal(")
	failed = _check(failed, "seq.portal_exists", portal_i >= 0) or failed
	if portal_i >= 0:
		var next_fn := seq_src.find("\nfunc ", portal_i + 1)
		var portal_fn := seq_src.substr(portal_i, next_fn - portal_i if next_fn > portal_i else 4000)
		failed = _check(
			failed,
			"seq.portal_no_shortcut_handoff",
			portal_fn.find("await shortcut(") < 0 and portal_fn.find("await shortcut (") < 0
		) or failed
		failed = _check(failed, "seq.portal_calls_land", portal_fn.find("_land_portal_home") >= 0) or failed
		failed = _check(
			failed,
			"seq.portal_no_open_picker",
			portal_fn.find("_open_start_picker(") < 0
		) or failed
	var lever_i := cabin_src.find("func _on_trophy_lever_pulled")
	failed = _check(failed, "cabin.lever_fn", lever_i >= 0) or failed
	if lever_i >= 0:
		var lever_next := cabin_src.find("\nfunc ", lever_i + 1)
		var lever_fn := cabin_src.substr(
			lever_i, lever_next - lever_i if lever_next > lever_i else 1200
		)
		failed = _check(
			failed,
			"cabin.no_board_complete_after_portal",
			lever_fn.find("await _board_sequences.portal(face_index)") >= 0
			and lever_fn.find("await _maybe_run_board_complete_sequences") < 0
		) or failed
	failed = _check(
		failed,
		"cabin.hall_after_portal",
		cabin_src.find('_snap_to("hall")') >= 0
	) or failed
	failed = _check(failed, "cabin.consume_focus", cabin_src.find("func consume_map_focus_pool") >= 0) or failed
	failed = _check(failed, "br.portal_ctx_arg", br_src.find("portal_ctx: Dictionary") >= 0) or failed
	failed = _check(failed, "br.cabinet_progress", br_src.find("_cabinet_progress") >= 0) or failed
	failed = _check(
		failed,
		"copy.shadow.cabinet",
		COPY.text("nib.portal.shadow.reveal.cabinet", "").to_lower().find("shadow abyss") >= 0
	) or failed
	failed = _check(
		failed,
		"copy.generic.cabinet",
		COPY.text("nib.portal.reveal.cabinet", "").find("{cabinet}") >= 0
		or COPY.text("nib.portal.reveal.cabinet", "").find("five") >= 0
	) or failed
	return failed


func _reveal_ui_ctx() -> bool:
	var failed := false
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	## Build UI without awaiting full play loop — call _apply_portal_ctx directly.
	if br.has_method("_apply_portal_ctx"):
		br.call(
			"_apply_portal_ctx",
			{
				"biome_name": "Crystal Cavern",
				"progress": "0/5",
				"reminder": "Find five unique things for Crystal Cavern. That opens the way to Ashen Crypt.",
			}
		)
		failed = _check(failed, "ui.title_biome", str(br._title.text) == "Crystal Cavern") or failed
		failed = _check(failed, "ui.progress_visible", br._cabinet_progress.visible) or failed
		failed = _check(
			failed,
			"ui.progress_text",
			str(br._cabinet_progress.text) == "0/5" or str(br._cabinet_progress.get("_plain")) == "0/5"
		) or failed
		failed = _check(
			failed,
			"ui.reminder",
			str(br._sub.text).find("five unique") >= 0
		) or failed
	else:
		failed = _check(failed, "ui.apply_portal_ctx", false) or failed
	host.queue_free()
	return failed


func _portal_lands_home() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var state: Dictionary = SHELL.fresh_state()
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true
	_fill_stored(state, "b1", 5)
	var cabin = _SpyCabin.new()
	host.add_child(cabin)
	cabin.bind(rules, state)
	await process_frame
	var seq = SEQ.new()
	host.add_child(seq)
	seq.reduce_motion = true
	Engine.time_scale = 8.0
	seq.setup(cabin, null, cabin.sfx, null, cabin)
	var cmap = _SpyCampaignMap.new()
	host.add_child(cmap)
	seq.set_campaign_map(cmap)
	await seq.portal(0)
	await process_frame
	failed = _check(failed, "land.busy_clear", seq.is_busy() == false) or failed
	failed = _check(failed, "land.hall", seq.last_landed_hall) or failed
	failed = _check(failed, "land.cabin_only", seq.last_landed_cabin_only) or failed
	failed = _check(failed, "land.no_picker", not seq.last_landed_picker) or failed
	failed = _check(failed, "land.focus_b2", seq.last_focus_pool == "b2") or failed
	failed = _check(failed, "land.map_closed", not cmap.visible) or failed
	failed = _check(failed, "land.progress_0_5", str(seq.last_reveal_ctx.get("progress", "")) == "0/5") or failed
	failed = _check(
		failed,
		"land.biome_name",
		str(seq.last_reveal_ctx.get("biome_name", "")).find("Crystal") >= 0
	) or failed
	failed = _check(
		failed,
		"land.reminder",
		str(seq.last_reveal_ctx.get("reminder", "")).strip_edges() != ""
	) or failed
	## Invalid face still lands home (hall, no picker), no crash.
	var seq2 = SEQ.new()
	host.add_child(seq2)
	seq2.reduce_motion = true
	seq2.setup(cabin, null, cabin.sfx, null, cabin)
	seq2.set_campaign_map(cmap)
	await seq2.portal(-1)
	failed = _check(failed, "invalid.busy_clear", seq2.is_busy() == false) or failed
	failed = _check(failed, "invalid.landed_hall", seq2.last_landed_hall) or failed
	failed = _check(failed, "invalid.no_picker", not seq2.last_landed_picker) or failed
	failed = _check(failed, "invalid.cabin_only", seq2.last_landed_cabin_only) or failed
	Engine.time_scale = 1.0
	host.queue_free()
	await process_frame
	return failed


## Full Verdant board + portal must NOT run shortcut handoff; lands cabin hall.
func _complete_board_skips_shortcut() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var state: Dictionary = SHELL.fresh_state()
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true
	## Fill enough that the face would look "complete" for ceremony — still no shortcut.
	_fill_stored(state, "b1", 20)
	var cabin = _SpyCabin.new()
	host.add_child(cabin)
	cabin.bind(rules, state)
	await process_frame
	var seq = SEQ.new()
	host.add_child(seq)
	seq.reduce_motion = true
	Engine.time_scale = 8.0
	seq.setup(cabin, null, cabin.sfx, null, cabin)
	var cmap = _SpyCampaignMap.new()
	host.add_child(cmap)
	seq.set_campaign_map(cmap)
	var shortcut_ran := {"v": false}
	if seq.has_signal("shortcut_finished"):
		seq.shortcut_finished.connect(func(_i): shortcut_ran["v"] = true)
	await seq.portal(0)
	await process_frame
	failed = _check(failed, "full.no_shortcut_signal", not bool(shortcut_ran["v"])) or failed
	failed = _check(failed, "full.no_picker", not seq.last_landed_picker) or failed
	failed = _check(failed, "full.cabin_only", seq.last_landed_cabin_only) or failed
	failed = _check(failed, "full.focus_b2", seq.last_focus_pool == "b2") or failed
	failed = _check(failed, "full.map_closed", not cmap.visible) or failed
	Engine.time_scale = 1.0
	host.queue_free()
	await process_frame
	return failed


func _fill_stored(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
		state["banked"] = banked
	for i in n:
		banked["%s_fill_%d" % [pool, i]] = pool


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("OK ", label)
		return failed
	print("FAIL ", label)
	return true


class _SpySfx extends RefCounted:
	var last_biome: String = ""

	func music_biome_dungeon(biome_id: String, _fade_s: float = -1.0) -> void:
		last_biome = str(biome_id)

	func music_cabin() -> void:
		pass

	func music_to(_bed: StringName, _fade: float = 0.8) -> void:
		pass

	func play_event(_id: StringName) -> void:
		pass

	func play(_id: String, _db: float = 0.0, _pitch: float = 1.0) -> void:
		pass


class _SpyDialog extends Node:
	signal finished(choice: int)

	func say(_keys: Array, _choices: Array = [], _vars: Dictionary = {}, _fallbacks: Dictionary = {}) -> void:
		call_deferred("_emit_done")

	func _emit_done() -> void:
		finished.emit(-1)

	func _close(_c: int = -1) -> void:
		finished.emit(_c)


class _SpyBucketReveal extends Control:
	signal finished
	var _go: bool = false
	var _playing: bool = false
	var last_bucket: int = -1
	var last_ctx: Dictionary = {}

	func _ready() -> void:
		visible = false
		process_mode = Node.PROCESS_MODE_ALWAYS

	func force_continue() -> void:
		_go = true

	func play(bucket_n: int, _entries: Array, portal_ctx: Dictionary = {}) -> void:
		_playing = true
		last_bucket = bucket_n
		last_ctx = portal_ctx.duplicate(true)
		visible = true
		_go = false
		if Engine.time_scale >= 4.0:
			_go = true
		while not _go:
			await get_tree().process_frame
		_playing = false
		visible = false
		finished.emit()


class _SpyCampaignMap extends Control:
	signal closed
	signal peek_closed
	signal continued
	var _held: Control = null
	var last_opts: Dictionary = {}

	func _ready() -> void:
		visible = false
		process_mode = Node.PROCESS_MODE_ALWAYS
		_held = Control.new()
		_held.name = "Held"
		_held.visible = false
		add_child(_held)

	func held_map() -> Control:
		return _held

	func show_map(_rules: Dictionary, _state: Dictionary, _m: Dictionary = {}, opts: Dictionary = {}) -> void:
		last_opts = opts.duplicate(true)
		visible = true
		_held.visible = true

	func hide_map() -> void:
		visible = false
		_held.visible = false

	func present(_rules: Dictionary, _state: Dictionary, _m: Dictionary = {}, opts: Dictionary = {}) -> void:
		show_map(_rules, _state, _m, opts)


class _SpyCabin extends Control:
	var items_by_id: Dictionary = {}
	var _campaign_shell = null
	var _rules: Dictionary = {}
	var sfx = null
	var hero_name := "Sprout"
	var _current_room := "hall"
	var _int_root: Control = null
	var _dialog = null
	var _bucket_reveal = null
	var _unlock_screen: bool = false
	var _map_focus_pool: String = ""
	var overlay: Control = null
	var overlay_tools_row: Control = null
	var overlay_dev: Control = null
	var tut: Control = null
	var dev_strip_shown: bool = false
	var tutorial_shown: bool = false

	func _ready() -> void:
		_int_root = Control.new()
		_int_root.name = "RoomsClip"
		_int_root.visible = true
		add_child(_int_root)
		_ensure_fade()
		sfx = _SpySfx.new()
		_dialog = _SpyDialog.new()
		add_child(_dialog)
		_bucket_reveal = _SpyBucketReveal.new()
		add_child(_bucket_reveal)
		overlay = Control.new()
		overlay.visible = false
		add_child(overlay)
		overlay_tools_row = Control.new()
		overlay_tools_row.visible = false
		add_child(overlay_tools_row)
		overlay_dev = Control.new()
		overlay_dev.visible = false
		add_child(overlay_dev)
		tut = Control.new()
		tut.visible = false
		add_child(tut)

	func bind(rules: Dictionary, state: Dictionary) -> void:
		_rules = rules
		_campaign_shell = load("res://scripts/campaign_shell.gd").new()
		_campaign_shell.rules = rules
		_campaign_shell.state = state

	func set_map_focus_pool(pool: String) -> void:
		_map_focus_pool = str(pool)

	func consume_map_focus_pool() -> String:
		var p := _map_focus_pool
		_map_focus_pool = ""
		return p

	func _ensure_fade() -> ColorRect:
		var wipe = get_node_or_null("BoardFadeWipe")
		if wipe is ColorRect:
			return wipe as ColorRect
		wipe = ColorRect.new()
		wipe.name = "BoardFadeWipe"
		wipe.color = Color("0B0706")
		wipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wipe.size = Vector2(1680, 1040)
		wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wipe.z_index = 200
		wipe.visible = false
		wipe.modulate.a = 0.0
		add_child(wipe)
		return wipe as ColorRect

	func hide_cabin_dev_strip() -> void:
		dev_strip_shown = false

	func show_menu(room: String = "hall") -> void:
		_current_room = room
		visible = true

	func pan_to(room: String) -> void:
		_current_room = room
		visible = true

	func _release_cabin_tree_pause() -> void:
		if is_inside_tree():
			get_tree().paused = false

	func _biome_rules() -> Dictionary:
		return _rules

	func _campaign_shell_state() -> Dictionary:
		if _campaign_shell != null:
			return _campaign_shell.state
		return {}

	func bucket_reveal_for(bucket_n: int) -> Array:
		return [
			{"id": "spy_loot_%d" % bucket_n, "name": "Spy Loot", "kind": "Loot", "tier": 1},
			{"id": "spy_foe_%d" % bucket_n, "name": "Spy Foe", "kind": "Foe", "tier": 1},
		]

	func _bucket_entries(bucket_n: int) -> Array:
		return bucket_reveal_for(bucket_n)

	func _hide_board_for_unlock() -> void:
		pass

	func nib_talk(_on: bool = true) -> void:
		pass

	func nib_gasp() -> void:
		pass

	func nib_react() -> void:
		pass

	func clear_nib_pointer() -> void:
		pass
