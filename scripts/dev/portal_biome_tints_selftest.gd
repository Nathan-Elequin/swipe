extends SceneTree
## Slice 7: per-biome portal visuals (tint table + Crystal fallback + 20–30s beats).
## Run: godot --headless --path . --script res://scripts/dev/portal_biome_tints_selftest.gd
## Expect: PORTAL_BIOME_TINTS_OK


const PORTAL_VIS := preload("res://scripts/cabin/portal_visuals.gd")
const SPLASH := preload("res://scripts/ui/biome_splash.gd")
const SEQ := preload("res://scripts/cabin/board_sequences.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const COPY := preload("res://scripts/player_copy.gd")


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _table_and_resolve() or failed
	failed = _duration_window() or failed
	failed = _source_locks() or failed
	failed = await _splash_skip_and_tint() or failed
	failed = await _skip_lands_home() or failed
	if failed:
		print("PORTAL_BIOME_TINTS_FAIL")
		quit(1)
		return
	print("PORTAL_BIOME_TINTS_OK")
	quit(0)


func _table_and_resolve() -> bool:
	var failed := false
	for slug in PORTAL_VIS.LEVER_SLUGS:
		var row: Dictionary = PORTAL_VIS.row_of(slug)
		failed = _check(failed, "row.%s" % slug, not row.is_empty()) or failed
		var tint: Color = PORTAL_VIS.tint_of(slug)
		failed = _check(failed, "tint.%s.a" % slug, tint.a > 0.99) or failed
		var resolved: Dictionary = PORTAL_VIS.resolve(slug)
		var path := str(resolved.get("path", ""))
		failed = _check(failed, "resolve.%s.path" % slug, path.strip_edges() != "") or failed
		failed = _check(
			failed,
			"resolve.%s.exists" % slug,
			ResourceLoader.exists(path)
		) or failed
		var used_fb := bool(resolved.get("used_fallback", false))
		if slug == "crystal":
			failed = _check(failed, "crystal.no_force_tint", not bool(row.get("use_crystal_tint", true))) or failed
			failed = _check(failed, "crystal.path", path.ends_with("portal_crystal.png")) or failed
			failed = _check(failed, "crystal.white", tint.is_equal_approx(Color.WHITE)) or failed
			failed = _check(failed, "crystal.not_fallback", not used_fb) or failed
		elif slug == "ashen":
			failed = _check(failed, "ashen.no_force_tint", not bool(row.get("use_crystal_tint", true))) or failed
			failed = _check(failed, "ashen.own_art", not used_fb) or failed
			failed = _check(failed, "ashen.path", path.ends_with("portal_ashen.png")) or failed
			failed = _check(failed, "ashen.white", tint.is_equal_approx(Color.WHITE)) or failed
		elif slug == "cinder":
			failed = _check(failed, "cinder.no_force_tint", not bool(row.get("use_crystal_tint", true))) or failed
			failed = _check(failed, "cinder.own_art", not used_fb) or failed
			failed = _check(failed, "cinder.path", path.ends_with("portal_cinder.png")) or failed
			failed = _check(failed, "cinder.white", tint.is_equal_approx(Color.WHITE)) or failed
	failed = _check(
		failed,
		"own_art_fmt",
		PORTAL_VIS.own_art_path("ashen").ends_with("portal_ashen.png")
	) or failed
	return failed


func _duration_window() -> bool:
	var failed := false
	for slug in PORTAL_VIS.LEVER_SLUGS:
		var total: float = PORTAL_VIS.total_duration(slug)
		failed = _check(
			failed,
			"duration.%s.in_20_30" % slug,
			PORTAL_VIS.duration_in_range(slug, 20.0, 30.0)
		) or failed
		failed = _check(failed, "duration.%s.gt0" % slug, total > 0.0) or failed
		var beats: Dictionary = PORTAL_VIS.beat_durations(slug)
		for need in ["splash", "wake", "map", "reveal"]:
			failed = _check(
				failed,
				"beat.%s.%s" % [slug, need],
				beats.has(need) and float(beats[need]) > 0.0
			) or failed
	return failed


func _source_locks() -> bool:
	var failed := false
	var seq_src := FileAccess.get_file_as_string("res://scripts/cabin/board_sequences.gd")
	var splash_src := FileAccess.get_file_as_string("res://scripts/ui/biome_splash.gd")
	var vis_src := FileAccess.get_file_as_string("res://scripts/cabin/portal_visuals.gd")
	failed = _check(failed, "vis.exists", vis_src.find("const BY_SLUG") >= 0) or failed
	failed = _check(failed, "vis.resolve", vis_src.find("static func resolve") >= 0) or failed
	failed = _check(failed, "seq.preloads_vis", seq_src.find("portal_visuals.gd") >= 0) or failed
	failed = _check(failed, "seq.resolve_call", seq_src.find("PORTAL_VIS.resolve") >= 0) or failed
	failed = _check(failed, "seq.skip_flag", seq_src.find("last_portal_skipped_to_reveal") >= 0) or failed
	failed = _check(failed, "seq.art_modulate_arg", seq_src.find("art_modulate") >= 0) or failed
	failed = _check(
		failed,
		"seq.skip_gates_wake",
		seq_src.find("if not skip_to_reveal:") >= 0
	) or failed
	failed = _check(failed, "seq.land_home", seq_src.find("_land_portal_home") >= 0) or failed
	failed = _check(
		failed,
		"splash.portal_skip",
		splash_src.find("portal_cutscene_skip") >= 0
	) or failed
	failed = _check(
		failed,
		"splash.art_modulate",
		splash_src.find("_art_modulate") >= 0
	) or failed
	## Visual Picker enter-splash: seeded monsters + Sprout left shift.
	failed = _check(failed, "splash.monster_vista", splash_src.find("MonsterVista") >= 0) or failed
	failed = _check(failed, "splash.sprout_left", splash_src.find("SPROUT_POS") >= 0) or failed
	failed = _check(failed, "splash.face_left", splash_src.find('monster_flip_h(monster_id, "L")') >= 0) or failed
	var gate_src := FileAccess.get_file_as_string("res://scripts/cabin/gate_portal.gd")
	failed = _check(failed, "gate.storybook_rim", gate_src.find("StorybookRim") >= 0) or failed
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(
		failed,
		"tip_smoke.wired",
		smoke.find("portal_biome_tints_selftest.gd") >= 0
	) or failed
	return failed


func _splash_skip_and_tint() -> bool:
	var failed := false
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var splash = SPLASH.new()
	host.add_child(splash)
	var tint := PORTAL_VIS.tint_of("ashen")
	var path := str(PORTAL_VIS.resolve("ashen").get("path", ""))
	await splash.play_in(
		"b3",
		{
			"biome_name": "Ashen Crypt",
			"art_override": path,
			"art_modulate": tint,
			"portal_cutscene_skip": true,
			"nib_lines": [],
			"dungeon": 0,
		}
	)
	var art: TextureRect = splash.get_node_or_null("Root/Art")
	failed = _check(failed, "splash.art_node", art != null) or failed
	if art != null:
		failed = _check(
			failed,
			"splash.art_tint",
			art.modulate.is_equal_approx(tint)
		) or failed
	if splash.has_method("_request_skip"):
		splash._request_skip()
	await process_frame
	failed = _check(failed, "splash.skipped", splash.was_skipped()) or failed
	if splash.has_method("play_out"):
		await splash.play_out()
	host.queue_free()
	await process_frame
	return failed


func _skip_lands_home() -> bool:
	## Player-click skip on splash → reveal → house (always-home).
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
	## Keep time_scale under 4 so BoardSequences does not auto-dismiss the splash
	## (auto-dismiss clears last_splash_skipped — we need a real click skip).
	seq.reduce_motion = false
	Engine.time_scale = 3.0
	seq.setup(cabin, null, cabin.sfx, null, cabin)
	var cmap = _SpyCampaignMap.new()
	host.add_child(cmap)
	seq.set_campaign_map(cmap)

	seq.portal(0)
	## Wait for BiomeSplash, then one skip click (portal_cutscene_skip dismisses fully).
	var skipped := false
	for _i in 400:
		await process_frame
		var splash_n: Node = cabin.get_node_or_null("BiomeSplash")
		if splash_n == null:
			for c in cabin.get_children():
				if str(c.name) == "BiomeSplash" or c.get_script() == SPLASH:
					splash_n = c
					break
		if splash_n != null and splash_n.has_method("_request_skip") and not skipped:
			splash_n._request_skip()
			skipped = true
		if not seq.is_busy():
			break
		## Advance bucket reveal if present (time_scale < 4 so it waits on force_continue).
		if cabin._bucket_reveal != null and cabin._bucket_reveal.has_method("force_continue"):
			cabin._bucket_reveal.force_continue()

	failed = _check(failed, "skip.clicked", skipped) or failed
	failed = _check(
		failed,
		"skip.latched",
		seq.last_portal_skipped_to_reveal or seq.last_splash_skipped
	) or failed
	failed = _check(failed, "skip.no_picker", not seq.last_landed_picker) or failed
	failed = _check(failed, "skip.cabin_only", seq.last_landed_cabin_only) or failed
	failed = _check(failed, "skip.focus_crystal", seq.last_focus_pool == "b2") or failed
	failed = _check(failed, "skip.busy_clear", seq.is_busy() == false) or failed
	failed = _check(
		failed,
		"skip.reveal_ran",
		seq.last_reveal_bucket >= 0
		or str(seq.last_reveal_ctx.get("progress", "")) != ""
	) or failed
	failed = _check(
		failed,
		"skip.art_crystal",
		seq.last_splash_art.ends_with("portal_crystal.png")
	) or failed
	failed = _check(failed, "skip.tint_white_crystal", seq.last_splash_tint.is_equal_approx(Color.WHITE)) or failed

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
	func music_biome_dungeon(_biome_id: String, _fade_s: float = -1.0) -> void:
		pass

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
	var last_bucket: int = -1
	var last_ctx: Dictionary = {}

	func _ready() -> void:
		visible = false
		process_mode = Node.PROCESS_MODE_ALWAYS

	func force_continue() -> void:
		_go = true

	func play(bucket_n: int, _entries: Array, portal_ctx: Dictionary = {}) -> void:
		last_bucket = bucket_n
		last_ctx = portal_ctx.duplicate(true)
		visible = true
		_go = false
		if Engine.time_scale >= 4.0:
			_go = true
		while not _go:
			await get_tree().process_frame
		visible = false
		finished.emit()


class _SpyCampaignMap extends Control:
	signal closed
	signal peek_closed
	signal continued

	func _ready() -> void:
		visible = false
		process_mode = Node.PROCESS_MODE_ALWAYS

	func show_map(_rules: Dictionary, _state: Dictionary, _m: Dictionary = {}, _opts: Dictionary = {}) -> void:
		visible = true

	func hide_map() -> void:
		visible = false

	func present(_rules: Dictionary, _state: Dictionary, _m: Dictionary = {}, _opts: Dictionary = {}) -> void:
		show_map(_rules, _state, _m, _opts)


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
	var overlay: Control = null
	var overlay_tools_row: Control = null
	var overlay_dev: Control = null
	var tut: Control = null
	var _map_focus_pool: String = ""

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
		pass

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
