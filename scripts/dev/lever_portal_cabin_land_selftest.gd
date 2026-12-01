extends SceneTree
## P0: lever portal must end in the cabin trophy hall — never a run/wheel/picker launch.
## Run: godot --headless --path . --script res://scripts/dev/lever_portal_cabin_land_selftest.gd

const OK_MARK := "LEVER_PORTAL_CABIN_LAND_OK"
const FAIL_MARK := "LEVER_PORTAL_CABIN_LAND_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const SEQ := preload("res://scripts/cabin/board_sequences.gd")
const COPY := preload("res://scripts/player_copy.gd")


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = await _portal_ends_cabin_not_run() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var seq := FileAccess.get_file_as_string("res://scripts/cabin/board_sequences.gd")
	var cabin := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "land.helper", seq.find("func _land_portal_home") >= 0) or failed
	failed = _check(failed, "close.maps", seq.find("func _close_portal_maps") >= 0) or failed
	failed = _check(failed, "restore.ui", seq.find("_restore_main_ui_after_unlock") >= 0) or failed
	failed = _check(failed, "cabin_only.flag", seq.find("last_landed_cabin_only") >= 0) or failed
	failed = _check(
		failed,
		"land.no.open_picker_call",
		_portal_fn(seq).find("_open_start_picker(") < 0
	) or failed
	failed = _check(
		failed,
		"land.calls_home",
		_portal_fn(seq).find("_land_portal_home") >= 0
	) or failed
	failed = _check(failed, "main.restore_ui", main.find("func restore_ui_after_cabin_unlock") >= 0) or failed
	failed = _check(failed, "cabin.hall.after", cabin.find('_snap_to("hall")') >= 0) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("lever_portal_cabin_land_selftest.gd") >= 0) or failed
	## Must not const-preload scripts/dev from shipped scripts.
	failed = _check(
		failed,
		"no.dev.preload.in.seq",
		seq.find('preload("res://scripts/dev/') < 0
	) or failed
	return failed


func _portal_fn(seq_src: String) -> String:
	var portal_i := seq_src.find("func portal(")
	if portal_i < 0:
		return ""
	var next_fn := seq_src.find("\nfunc ", portal_i + 1)
	return seq_src.substr(portal_i, next_fn - portal_i if next_fn > portal_i else 5000)


func _portal_ends_cabin_not_run() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var state: Dictionary = SHELL.fresh_state()
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true
	_fill(state, "b1", 5)
	var cabin := _SpyCabin.new()
	host.add_child(cabin)
	cabin.bind(rules, state)
	await process_frame
	var main := _SpyMain.new()
	host.add_child(main)
	var seq = SEQ.new()
	host.add_child(seq)
	seq.reduce_motion = true
	Engine.time_scale = 8.0
	seq.setup(cabin, null, cabin.sfx, null, main)
	var cmap := _SpyCampaignMap.new()
	host.add_child(cmap)
	seq.set_campaign_map(cmap)
	await seq.portal(0)
	await process_frame
	failed = _check(failed, "busy.clear", seq.is_busy() == false) or failed
	failed = _check(failed, "hall", seq.last_landed_hall) or failed
	failed = _check(failed, "cabin_only", seq.last_landed_cabin_only) or failed
	failed = _check(failed, "no.picker.flag", not seq.last_landed_picker) or failed
	failed = _check(failed, "map.closed", not cmap.visible) or failed
	failed = _check(failed, "no.run.start", not main.begin_run_called) or failed
	failed = _check(failed, "ui.restored", main.ui_restored) or failed
	failed = _check(failed, "cabin.visible", cabin.visible) or failed
	failed = _check(failed, "room.hall", str(cabin._current_room) == "hall") or failed
	failed = _check(failed, "focus.remembered", seq.last_focus_pool == "b2") or failed
	failed = _check(failed, "crystal.startable", SHELL.is_biome_startable(rules, state, 1)) or failed
	Engine.time_scale = 1.0
	host.queue_free()
	await process_frame
	return failed


func _fill(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	var start: int = banked.size()
	for i in n:
		banked["%s_land_%d" % [pool, start + i]] = pool
	state["banked"] = banked


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok


class _SpyCabin extends Control:
	var rules: Dictionary = {}
	var state: Dictionary = {}
	var items_by_id: Dictionary = {}
	var sfx = null
	var _dialog = null
	var _campaign_shell = null
	var _current_room: String = "hall"
	var _map_focus: String = ""
	var _int_root: Control = null

	func _ready() -> void:
		_int_root = Control.new()
		_int_root.name = "RoomsClip"
		_int_root.visible = true
		add_child(_int_root)

	func bind(r: Dictionary, st: Dictionary) -> void:
		rules = r
		state = st
		visible = true
		_campaign_shell = load("res://scripts/campaign_shell.gd").new()
		_campaign_shell.rules = r
		_campaign_shell.state = st

	func set_map_focus_pool(p: String) -> void:
		_map_focus = p

	func pan_to(room: String) -> void:
		_current_room = room

	func show_menu(room: String = "hall") -> void:
		_current_room = room

	func hide_cabin_dev_strip() -> void:
		pass

	func _release_cabin_tree_pause() -> void:
		pass

	func _biome_rules() -> Dictionary:
		return rules

	func _campaign_shell_state() -> Dictionary:
		if _campaign_shell != null:
			return _campaign_shell.state
		return state

	func bucket_reveal_for(bucket_n: int) -> Array:
		return [{"id": "spy_%d" % bucket_n, "name": "Spy", "kind": "item"}]

	func _bucket_entries(bucket_n: int) -> Array:
		return bucket_reveal_for(bucket_n)


class _SpyMain extends Node:
	var _ui_root: Control
	var _unlock_screen: bool = false
	var begin_run_called: bool = false
	var ui_restored: bool = false
	var _bucket_reveal = null

	func _ready() -> void:
		_ui_root = Control.new()
		_ui_root.name = "UiRoot"
		_ui_root.visible = true
		add_child(_ui_root)

	func bucket_reveal_for(_n: int) -> Array:
		return []

	func _hide_board_for_unlock() -> void:
		if _unlock_screen and _ui_root:
			_ui_root.visible = false

	func restore_ui_after_cabin_unlock() -> void:
		_unlock_screen = false
		if _ui_root:
			_ui_root.visible = true
		ui_restored = true


class _SpyCampaignMap extends Control:
	func show_map(_r, _s, _m = {}, _o = {}) -> void:
		visible = true

	func hide_map() -> void:
		visible = false
