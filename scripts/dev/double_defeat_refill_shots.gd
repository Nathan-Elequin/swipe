extends SceneTree
## Real-renderer proof of face+Ohhhhhgr double kill → one draft/place per defeat
## → 4-slice wheel before the next Spin.
##
## Run (must be real GL, not dummy):
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/double_defeat_refill_shots.gd

const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)
const MAIN_SCENE := "res://scenes/main.tscn"

var main: Node
var _draft_shots: int = 0
var _kill_done: bool = false


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	change_scene_to_file(MAIN_SCENE)
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		push_error("main boot failed")
		quit(1)
		return
	for _w in 30:
		await process_frame
	paused = false
	## Real paint path — slow enough for draft UI to settle on screen.
	Engine.time_scale = 1.5
	Engine.max_fps = 60

	var staged: String = str(main.qa_staging_fight(
		["hornet_swarm", "ohhhhhgr", "scorpion", "sandbag"],
		"scorpion",
		["throwing_knife", "shield"],
		false
	))
	if not str(staged).begins_with("ok"):
		push_error("staging failed: " + staged)
		quit(1)
		return

	main.in_tutorial = false
	main.in_delve = true
	main.delve_deck.clear()
	for id in ["goblin", "wizard", "golem", "bandit"]:
		main.delve_deck.append(id)
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._slay_busy = false
	main._on_spin_held_slay = false
	main._on_spin_held_slay_uid = -1
	main._auto_spin_lock = true
	main._auto_spin_again = false
	## Live draft UI (not Logic-QA skip).
	if main.logic_qa != null:
		main.logic_qa.busy = false
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)
		main.wheel_view.busy = false

	main._sync_wheel_stats()
	var face: int = main.facing_index
	var oh := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "ohhhhhgr":
			oh = i
			break
	if face < 0 or oh < 0:
		push_error("missing face or ohhhhhgr")
		quit(1)
		return
	main.wheel[face]["hp"] = 1
	main.wheel[face]["hp_max"] = 1
	main.wheel[face]["hp_locked"] = true
	main.wheel[face]["spin_locked"] = true
	main.wheel[oh]["hp"] = 1
	main.wheel[oh]["hp_max"] = 22
	main.wheel[oh]["hp_locked"] = true
	main.wheel[oh]["silenced"] = false
	for id2 in ["hornet_swarm", "sandbag"]:
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == id2:
				main.wheel[i]["hp"] = maxi(2, int(main.wheel[i].get("hp", 2)))
				main.wheel[i]["hp_locked"] = true
				main.wheel[i]["spin_locked"] = false
	main.last_mob_hp = 1
	main.mobs_defeated = 6
	_hide_playtest_chrome()
	main._refresh()
	for _f in 12:
		await process_frame

	print("EXPECT 01-before: 4 slices; Scorpion face HP1; Ohhhhhgr HP1")
	print("wheel=", _wheel_ids(), " size=", main.wheel.size())
	await _capture("double-defeat-01-before")

	_kill_done = false
	var kill := func() -> void:
		main._item_resolve_depth += 1
		main._arm_item_hold()
		await main._deal_atk_at(face, 3)
		main._sync_wheel_stats()
		await main._slay_dead_after_watch()
		await main._end_item_resolve()
		var knife: Dictionary = {}
		for it in main.hotbar:
			if str(it.get("card_id", "")) == "throwing_knife":
				knife = it
				break
		if not knife.is_empty():
			knife["spent"] = true
			knife["keep_after"] = true
			main._after_item_use_armed = true
			await main._after_item_resolved(knife)
		await main._unlock_if_fighting(true)
		_kill_done = true
	kill.call()

	## Watch for each loot draft, shoot it, then pick left card.
	var t0: float = Time.get_ticks_msec() / 1000.0
	var last_draft_visible := false
	while (Time.get_ticks_msec() / 1000.0) - t0 < 90.0:
		if paused:
			paused = false
		await process_frame
		var draft_up: bool = main.delve_draft_ui != null and main.delve_draft_ui.visible
		if draft_up and not last_draft_visible:
			## Let the pick-2 cards settle on the GL surface.
			for _s in 18:
				await process_frame
			_draft_shots += 1
			var stem := "double-defeat-0%d-draft-%d" % [1 + _draft_shots, _draft_shots]
			print("EXPECT ", stem, ": loot draft #", _draft_shots, " after a defeat (place pending)")
			print("wheel=", _wheel_ids(), " holes=", main._has_delve_holes(), " places_log_hint=", _place_count())
			await _capture(stem)
			_pick_left_draft()
			for _p in 10:
				await process_frame
		last_draft_visible = draft_up
		if _kill_done and not draft_up and not main._has_delve_holes() and _draft_shots >= 2:
			break
		## If drafts never opened (unexpected), still exit once kill finished + quiet.
		if _kill_done and not draft_up and not main._has_delve_holes() and _draft_shots == 0:
			for _q in 30:
				await process_frame
			break

	for _r in 20:
		await process_frame
	Engine.time_scale = 1.0
	_hide_playtest_chrome()
	main._refresh()
	for _f2 in 16:
		await process_frame

	print("EXPECT 04-after: 4 normal slices (2 survivors + 2 deck fills); no auto-Spin yet")
	print(
		"wheel=", _wheel_ids(),
		" size=", main.wheel.size(),
		" holes=", main._has_delve_holes(),
		" drafts=", _draft_shots,
		" phase=", main.phase,
		" auto_lock=", main._auto_spin_lock
	)
	await _capture("double-defeat-04-after-wheel")

	if _draft_shots < 2:
		push_error("expected 2 draft shots, got %d" % _draft_shots)
		print("DOUBLE_DEFEAT_REFILL_SHOTS_FAIL drafts=%d wheel=%d" % [_draft_shots, main.wheel.size()])
		quit(1)
		return
	if main.wheel.size() != 4 or main._has_delve_holes():
		push_error("wheel not refilled to 4 clean slices")
		print("DOUBLE_DEFEAT_REFILL_SHOTS_FAIL wheel=%d holes=%s" % [main.wheel.size(), str(main._has_delve_holes())])
		quit(1)
		return

	print("DOUBLE_DEFEAT_REFILL_SHOTS_OK drafts=", _draft_shots, " wheel=", main.wheel.size())
	quit(0)


func _pick_left_draft() -> void:
	if main.delve_draft_ui == null or not main.delve_draft_ui.visible:
		return
	var left: Dictionary = main.delve_draft_ui.left_it
	if left.is_empty():
		return
	main.delve_draft_ui.chosen.emit(int(left.get("uid", 0)))


func _wheel_ids() -> String:
	var parts: Array = []
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool(s.get("delve_hole", false)):
			parts.append("HOLE")
		else:
			parts.append(str(s.get("card_id", "?")))
	return ",".join(parts)


func _place_count() -> int:
	var n := 0
	if main.session_log == null or not main.session_log.has_method("dump"):
		return 0
	for ev in main.session_log.dump():
		if typeof(ev) == TYPE_DICTIONARY and str(ev.get("kind", "")) == "on_place":
			n += 1
	return n


func _hide_playtest_chrome() -> void:
	for key in ["playtest_intro", "playtest_feedback", "playtest_tier", "playtest_hub"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false


func _capture(stem: String) -> void:
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for " + stem)
		return
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	img.save_png(path)
	print("WROTE ", path)
