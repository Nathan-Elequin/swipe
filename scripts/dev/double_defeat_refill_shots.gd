extends SceneTree
## After a face+Ohhhhhgr double kill with a stocked dungeon deck, capture the
## refilled 4-slice wheel. Writes to /opt/cursor/artifacts/.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/double_defeat_refill_shots.gd

const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)
const MAIN_SCENE := "res://scenes/main.tscn"

var main: Node


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		push_error("main boot failed")
		quit(1)
		return
	for i in 30:
		await process_frame
	paused = false
	Engine.time_scale = 8.0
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
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	main._sync_wheel_stats()
	var face: int = main.facing_index
	var oh := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "ohhhhhgr":
			oh = i
			break
	main.wheel[face]["hp"] = 1
	main.wheel[face]["hp_max"] = 1
	main.wheel[face]["hp_locked"] = true
	main.wheel[face]["spin_locked"] = true
	main.wheel[oh]["hp"] = 1
	main.wheel[oh]["hp_max"] = 22
	main.wheel[oh]["hp_locked"] = true
	main._refresh()
	main._item_resolve_depth += 1
	main._arm_item_hold()
	await main._deal_atk_at(face, 3)
	main._sync_wheel_stats()
	await main._slay_dead_after_watch()
	await main._end_item_resolve()
	await main._unlock_if_fighting(true)
	for _j in 120:
		await process_frame
	Engine.time_scale = 1.0
	## Hide playtest chrome that is not the wheel.
	for key in ["playtest_intro", "playtest_feedback", "playtest_tier", "playtest_hub"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	main._refresh()
	for _f in 20:
		await process_frame
	print("EXPECT after-double-kill: 4 wheel slices (2 survivors + 2 deck fills); no empty half-wheel")
	print("wheel_size=", main.wheel.size(), " holes=", main._has_delve_holes(), " phase=", main.phase)
	await _capture("double-defeat-refill-after")
	print("DOUBLE_DEFEAT_REFILL_SHOTS_OK")
	quit(0)


func _capture(stem: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for " + stem)
		return
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	img.save_png(path)
	print("WROTE ", path)
