extends SceneTree
## P0: lever portal must end in the cabin trophy hall — never a run/wheel/picker/tutorial soft-lock.
## Covers save states Nathan can hit (fresh, cheat 000/111/222/333/999, tutorial flags).
## Run: godot --headless --path . --script res://scripts/dev/lever_portal_cabin_land_selftest.gd

const OK_MARK := "LEVER_PORTAL_CABIN_LAND_OK"
const FAIL_MARK := "LEVER_PORTAL_CABIN_LAND_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const SEQ := preload("res://scripts/cabin/board_sequences.gd")
const COPY := preload("res://scripts/player_copy.gd")
const CHEATS := preload("res://scripts/cabin/cheat_codes.gd")


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = await _portal_ends_cabin_not_run() or failed
	failed = await _portal_save_states_land_hall() or failed
	failed = await _stuck_reveal_cannot_softlock() or failed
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
	var br := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "land.helper", seq.find("func _land_portal_home") >= 0) or failed
	failed = _check(
		failed,
		"wipe.skips.cabin_root",
		seq.find('str(cr.name) == "CabinRoot"') >= 0
	) or failed
	failed = _check(failed, "close.maps", seq.find("func _close_portal_maps") >= 0) or failed
	failed = _check(failed, "restore.ui", seq.find("_restore_main_ui_after_unlock") >= 0) or failed
	failed = _check(failed, "cabin_only.flag", seq.find("last_landed_cabin_only") >= 0) or failed
	failed = _check(failed, "close.commitment", seq.find("_close_commitment_goal_picker") >= 0) or failed
	failed = _check(failed, "force.close.reveal", seq.find("_force_close_bucket_reveal") >= 0) or failed
	failed = _check(
		failed,
		"land.no.open_picker_call",
		_portal_fn(seq).find("_open_start_picker(") < 0
	) or failed
	failed = _check(
		failed,
		"land.no.nib_after_reveal_race",
		_portal_fn(seq).find("_nib_after_reveal_start") < 0
		and seq.find("call_deferred(\"_nib_after_reveal_start\"") < 0
	) or failed
	failed = _check(
		failed,
		"land.calls_home",
		_portal_fn(seq).find("_land_portal_home") >= 0
	) or failed
	failed = _check(failed, "main.restore_ui", main.find("func restore_ui_after_cabin_unlock") >= 0) or failed
	failed = _check(
		failed,
		"main.return_cabin",
		main.find("func return_to_cabin_after_portal") >= 0
	) or failed
	failed = _check(failed, "main.portal_busy", main.find("_cabin_portal_busy") >= 0) or failed
	failed = _check(
		failed,
		"held.no.launch.readonly",
		FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd").find("if _going or _read_only") >= 0
	) or failed
	failed = _check(
		failed,
		"map.hide.keeps.readonly",
		FileAccess.get_file_as_string("res://scripts/campaign_map.gd").find("Keep _read_only until the next show_map") >= 0
	) or failed
	failed = _check(
		failed,
		"main.escape_overlays",
		main.find("func escape_overlays_after_cabin_portal") >= 0
	) or failed
	failed = _check(failed, "br.force_close", br.find("func force_close") >= 0) or failed
	failed = _check(failed, "br.space_escape", br.find("ui_accept") >= 0 or br.find("KEY_SPACE") >= 0) or failed
	failed = _check(failed, "cabin.hall.after", cabin.find('_snap_to("hall")') >= 0) or failed
	failed = _check(
		failed,
		"cabin.post.escape",
		cabin.find("escape_overlays_after_cabin_portal") >= 0
	) or failed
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
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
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
	cabin.tutorial_done = true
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
	failed = _assert_cabin_land(failed, seq, cabin, main, cmap, "base") or failed
	failed = _check(failed, "base.focus.remembered", seq.last_focus_pool == "b2") or failed
	failed = _check(failed, "base.crystal.startable", SHELL.is_biome_startable(rules, state, 1)) or failed
	Engine.time_scale = 1.0
	host.queue_free()
	await process_frame
	return failed


## Save states from cheats / tutorial flags — every path must land hall with input.
func _portal_save_states_land_hall() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var cases: Array = [
		{"id": "fresh_tutorial_open", "cheat": "", "tutorial_done": false, "fill_b1": true},
		{"id": "fresh_tutorial_done", "cheat": "", "tutorial_done": true, "fill_b1": true},
		{"id": "cheat_000_then_111", "cheat": "000+111", "tutorial_done": false, "fill_b1": false},
		{"id": "cheat_111", "cheat": "verdant_clear", "tutorial_done": true, "fill_b1": false},
		{"id": "cheat_222", "cheat": "crystal_clear", "tutorial_done": true, "fill_b1": false, "face": 1},
		{"id": "cheat_333", "cheat": "abyss_clear_normal", "tutorial_done": true, "fill_b1": false, "face": 4},
		{"id": "cheat_999", "cheat": "everything", "tutorial_done": true, "fill_b1": false, "face": 0},
	]
	Engine.time_scale = 8.0
	for raw in cases:
		var case: Dictionary = raw
		var case_id := str(case.get("id", "?"))
		var host := Control.new()
		host.size = Vector2(1680, 1040)
		root.add_child(host)
		var state: Dictionary = SHELL.fresh_state()
		state["migrated_board_v1"] = true
		state["migrated_board_v2"] = true
		var entries: Array = []
		var cheat := str(case.get("cheat", ""))
		var ctx := {"rules": rules, "state": state, "entries": entries}
		if cheat == "000+111":
			## 000 wipes progress; 111 rebuilds Verdant cabinet / Crystal lever ready.
			## Cabin tutorial flags stay false (separate home_cabin.json) — gate soft-lock case.
			CHEATS.apply_id("fresh", ctx)
			state = ctx["state"]
			CHEATS.apply_id("verdant_clear", ctx)
			state = ctx["state"]
		elif cheat != "":
			CHEATS.apply_id(cheat, ctx)
			state = ctx["state"]
		if bool(case.get("fill_b1", false)):
			_fill(state, "b1", 5)
		SHELL.normalize_with_rules(rules, state)
		var cabin := _SpyCabin.new()
		host.add_child(cabin)
		cabin.bind(rules, state)
		cabin.tutorial_done = bool(case.get("tutorial_done", true))
		cabin.tutorial_declined = cabin.tutorial_done
		await process_frame
		var main := _SpyMain.new()
		host.add_child(main)
		## Simulate leftover goal picker / stuck unlock plate over cabin.
		main.commitment_picker_visible = true
		main.bucket_reveal_stuck = true
		var seq = SEQ.new()
		host.add_child(seq)
		seq.reduce_motion = true
		seq.setup(cabin, null, cabin.sfx, null, main)
		var cmap := _SpyCampaignMap.new()
		host.add_child(cmap)
		seq.set_campaign_map(cmap)
		var face := int(case.get("face", 0))
		## 222 leaves Ashen lever ready (face 1); others use Verdant/Crystal face 0 when ready.
		if cheat == "crystal_clear":
			face = 1
		elif cheat == "everything":
			## Portals already open — pull is spent; still exercise land helper via portal face 0 path
			## by forcing a portal call (open_portal is idempotent for land checks).
			face = 0
			_fill(state, "b1", 5)
		elif cheat == "abyss_clear_normal":
			## 333 fills Abyss and leaves the last lever READY (Endless). That pull
			## must land hall — never start an Endless / Verdant-looking run.
			face = 4
		await seq.portal(face)
		await process_frame
		failed = _assert_cabin_land(failed, seq, cabin, main, cmap, case_id) or failed
		failed = _check(
			failed,
			"%s.no.commitment" % case_id,
			not main.commitment_picker_visible
		) or failed
		failed = _check(
			failed,
			"%s.reveal.closed" % case_id,
			not main.bucket_reveal_stuck
		) or failed
		failed = _check(
			failed,
			"%s.input.enabled" % case_id,
			main.tree_unpaused and cabin.visible and str(cabin._current_room) == "hall"
		) or failed
		host.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	return failed


## Re-entering play while `_playing` must not leave the unlock plate up.
func _stuck_reveal_cannot_softlock() -> bool:
	var failed := false
	var BR := load("res://scripts/bucket_reveal.gd")
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	await process_frame
	br._playing = true
	br.visible = true
	br._go = false
	## force_close must clear a stuck plate (portal land / re-entry).
	if br.has_method("force_close"):
		br.force_close()
	failed = _check(failed, "stuck.force_close.visible", br.visible == false) or failed
	failed = _check(failed, "stuck.force_close.playing", br._playing == false) or failed
	failed = _check(failed, "stuck.is_blocking.clear", not br.is_blocking()) or failed
	## Source lock: stuck re-entry must force_close before starting a new play.
	var src := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	var play_i := src.find("func play(")
	var play_fn := ""
	if play_i >= 0:
		var next_fn := src.find("\nfunc ", play_i + 1)
		play_fn = src.substr(play_i, next_fn - play_i if next_fn > play_i else 1200)
	failed = _check(
		failed,
		"stuck.play.clears_prior",
		play_fn.find("force_close") >= 0
	) or failed
	host.queue_free()
	await process_frame
	return failed


func _assert_cabin_land(
	failed: bool, seq, cabin, main, cmap, prefix: String
) -> bool:
	failed = _check(failed, "%s.busy.clear" % prefix, seq.is_busy() == false) or failed
	failed = _check(failed, "%s.hall" % prefix, seq.last_landed_hall) or failed
	failed = _check(failed, "%s.cabin_only" % prefix, seq.last_landed_cabin_only) or failed
	failed = _check(failed, "%s.no.picker.flag" % prefix, not seq.last_landed_picker) or failed
	failed = _check(failed, "%s.map.closed" % prefix, not cmap.visible) or failed
	failed = _check(failed, "%s.no.run.start" % prefix, not main.begin_run_called) or failed
	failed = _check(failed, "%s.ui.restored" % prefix, main.ui_restored) or failed
	failed = _check(failed, "%s.cabin.visible" % prefix, cabin.visible) or failed
	failed = _check(failed, "%s.room.hall" % prefix, str(cabin._current_room) == "hall") or failed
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
	var tutorial_done: bool = true
	var tutorial_declined: bool = true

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
	var commitment_picker_visible: bool = false
	var bucket_reveal_stuck: bool = false
	var tree_unpaused: bool = true
	var playtest_commitment_picker = null
	var tut = null
	var overlay = null
	var overlay_tools_row = null
	var overlay_dev = null
	var campaign_map = null
	var home_cabin = null

	func _ready() -> void:
		_ui_root = Control.new()
		_ui_root.name = "UiRoot"
		_ui_root.visible = true
		add_child(_ui_root)
		_bucket_reveal = _SpyReveal.new()
		add_child(_bucket_reveal)
		playtest_commitment_picker = _SpyCommitment.new()
		add_child(playtest_commitment_picker)

	func bucket_reveal_for(_n: int) -> Array:
		return [{"id": "spy", "name": "Spy", "kind": "Loot"}]

	func _hide_board_for_unlock() -> void:
		if _unlock_screen and _ui_root:
			_ui_root.visible = false

	func restore_ui_after_cabin_unlock() -> void:
		_unlock_screen = false
		if _ui_root:
			_ui_root.visible = true
		ui_restored = true

	func escape_overlays_after_cabin_portal() -> void:
		_unlock_screen = false
		if _bucket_reveal != null and _bucket_reveal.has_method("force_close"):
			_bucket_reveal.force_close()
		bucket_reveal_stuck = false
		if playtest_commitment_picker != null and playtest_commitment_picker.has_method("close_picker"):
			playtest_commitment_picker.close_picker()
		commitment_picker_visible = false
		if _ui_root:
			_ui_root.visible = true
		tree_unpaused = true
		ui_restored = true


class _SpyReveal extends Control:
	var _playing: bool = false
	var _go: bool = false
	var last_portal_ctx: Dictionary = {}

	func force_close() -> void:
		_playing = false
		_go = true
		visible = false

	func force_continue() -> void:
		_go = true

	func is_blocking() -> bool:
		return _playing or visible

	func play(bucket_n: int, entries: Array, portal_ctx: Dictionary = {}) -> void:
		if _playing or visible:
			force_close()
			await (Engine.get_main_loop() as SceneTree).process_frame
		_playing = true
		_go = false
		last_portal_ctx = portal_ctx.duplicate(true)
		visible = true
		if Engine.time_scale >= 4.0:
			_go = true
		while not _go:
			await (Engine.get_main_loop() as SceneTree).process_frame
		_playing = false
		visible = false


class _SpyCommitment extends Control:
	func close_picker() -> void:
		visible = false

	func open_picker(_m = "choose", _t = 0, _r = {}) -> void:
		visible = true


class _SpyCampaignMap extends Control:
	func show_map(_r, _s, _m = {}, _o = {}) -> void:
		visible = true

	func hide_map() -> void:
		visible = false
