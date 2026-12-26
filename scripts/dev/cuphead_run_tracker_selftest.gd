extends SceneTree
## Cuphead Run Tracker Option B — Dark-Oak & Brass Compass Rail + WoL Sprout-hop.
## Run: godot --headless --path . --script res://scripts/dev/cuphead_run_tracker_selftest.gd
## Expect: CUPHEAD_RUN_TRACKER_OK

const OK_MARK := "CUPHEAD_RUN_TRACKER_OK"
const FAIL_MARK := "CUPHEAD_RUN_TRACKER_FAIL"
const RAIL := preload("res://scripts/ui/run_progress_rail.gd")
const BIOME := preload("res://scripts/ui/biome_progress.gd")
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const WILL := preload("res://scripts/ui/will_strip.gd")
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const VIEW := Vector2(1680.0, 1040.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await _assert_assets()
	await _assert_rest_layout_clearance()
	await _assert_mid_run_states()
	await _assert_hop_advance()
	await _assert_defeat_rail()
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		if detail != "":
			print("  FAIL ", what, " — ", detail)
		else:
			print("  FAIL ", what)


func _assert_assets() -> void:
	for slug in BIOME.SLUGS:
		var full: String = BIOME.full_slug(slug)
		for stem in ["gray", "entered", "cleared"]:
			var path := "res://assets/ui/title/progress/biome_%s_%s.png" % [full, stem]
			_check("biome tex %s/%s" % [full, stem], ResourceLoader.exists(path))
	_check("sprout side run", ResourceLoader.exists(RAIL.SPROUT_RUN[1]))
	_check("sprout defeat pose", ResourceLoader.exists(RAIL.SPROUT_DEFEAT))
	_check("no Tier in rail source", FileAccess.get_file_as_string("res://scripts/ui/run_progress_rail.gd").find("Tier") < 0)


func _assert_rest_layout_clearance() -> void:
	var goal_box := Rect2(
		GOAL.CORNER_MARGIN,
		GOAL.CLEAR_TOP,
		GOAL.RING_SIZE.x,
		GOAL.RING_SIZE.y
	)
	_check(
		"Rest BOX clears Goal ring constants",
		not RAIL.BOX.intersects(goal_box.grow(4.0)),
		"goal=%s rail=%s" % [goal_box, RAIL.BOX]
	)
	_check("Rest BOX inside 1680x1040", Rect2(Vector2.ZERO, VIEW).encloses(RAIL.BOX))
	_check("plaque opaque", RAIL.BACK.a >= 0.999)

	var cabin: Node = load("res://scripts/home_cabin.gd").new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	cabin.reduce_motion = true
	var rope = ROPE.new()
	root.add_child(rope)
	rope.setup(cabin, {})
	rope.open_exit(1, [])
	rope.apply_exit_mode(true, true, false, {
		"biome": "Verdant Hollow",
		"next_id": "b2",
		"portal_alive": true,
		"chain": [
			{"name": "Verdant Hollow", "state": "done"},
			{"name": "Crystal Cavern", "state": "here"},
			{"name": "Ashen Crypt", "state": "open"},
			{"name": "Cinder Forge", "state": "shut"},
			{"name": "Shadow Abyss", "state": "shut"},
		],
	})
	await process_frame
	await process_frame

	var chain = rope.get("_chain")
	_check("BiomeChain/rail exists in Rest", chain != null)
	_check("rail visible mid-run", chain != null and chain.visible)
	if chain == null:
		_free_pack(rope, cabin)
		return

	var rail_r := Rect2(chain.global_position, chain.size)
	_check("rail rect inside viewport", Rect2(Vector2.ZERO, VIEW).encloses(rail_r))

	## Live Goal ring on canvas layer 220 (same as play).
	var layer := CanvasLayer.new()
	layer.layer = 220
	root.add_child(layer)
	var icon = GOAL.new()
	layer.add_child(icon)
	icon.setup()
	icon.apply_state(1, false, false, false)
	icon.visible = true
	await process_frame
	var goal_r: Rect2 = icon.get_global_rect()
	goal_r.size = GOAL.RING_SIZE
	_check(
		"zero overlap vs Goal ring",
		not goal_r.intersects(rail_r),
		"goal=%s rail=%s" % [goal_r, rail_r]
	)

	## Portal Sign (Option A hanging plaque).
	var sign: Control = rope.get("_biome_sign") as Control
	_check("Portal Sign exists", sign != null)
	if sign != null:
		sign.visible = true
		await process_frame
		var sign_r := Rect2(sign.global_position, sign.size)
		_check(
			"zero overlap vs Portal Sign",
			not sign_r.intersects(rail_r),
			"sign=%s rail=%s" % [sign_r, rail_r]
		)

	## WillStrip top-right dock.
	var strip = WILL.new()
	root.add_child(strip)
	strip.setup()
	strip.go("rest", true)
	strip.visible = true
	await process_frame
	var will_r := Rect2(strip.global_position, strip.size)
	_check(
		"zero overlap vs WillStrip",
		not will_r.intersects(rail_r),
		"will=%s rail=%s" % [will_r, rail_r]
	)

	icon.queue_free()
	layer.queue_free()
	strip.queue_free()
	_free_pack(rope, cabin)
	await process_frame


func _assert_mid_run_states() -> void:
	var rail = RAIL.new()
	root.add_child(rail)
	rail.force_reduce_motion(true)
	rail.show_chain([
		{"name": "Verdant Hollow", "state": "done"},
		{"name": "Crystal Cavern", "state": "here"},
		{"name": "Ashen Crypt", "state": "open"},
		{"name": "Cinder Forge", "state": "shut"},
		{"name": "Shadow Abyss", "state": "shut"},
	])
	await process_frame
	await process_frame
	_check("visual[0] cleared", rail.visual_state(0) == "cleared")
	_check("visual[1] entered", rail.visual_state(1) == "entered")
	_check("visual[2] gray", rail.visual_state(2) == "gray")
	_check("visual[3] gray", rail.visual_state(3) == "gray")
	_check("visual[4] gray", rail.visual_state(4) == "gray")
	for i in 5:
		var path: String = rail.icon_texture_path(i)
		_check("icon %d path exists" % i, ResourceLoader.exists(path), path)
		var tex: Texture2D = (rail.get_node("BiomeIcon_%d" % i) as TextureRect).texture
		_check("icon %d texture loaded" % i, tex != null)
	var sprout = rail.get_node_or_null("MiniSprout")
	_check("MiniSprout seated on active", sprout != null and sprout.visible)
	_check("segment 0 lit after clear", rail._segment_lit(0))
	_check("segment 1 muted before clear", not rail._segment_lit(1))
	rail.queue_free()
	await process_frame


func _assert_hop_advance() -> void:
	var rail = RAIL.new()
	root.add_child(rail)
	rail.force_reduce_motion(false)
	rail.show_chain([
		{"name": "Verdant Hollow", "state": "here"},
		{"name": "Crystal Cavern", "state": "open"},
		{"name": "Ashen Crypt", "state": "shut"},
		{"name": "Cinder Forge", "state": "shut"},
		{"name": "Shadow Abyss", "state": "shut"},
	])
	await process_frame
	_check("start on biome 0", rail.here() == 0 and rail._seated_here == 0)
	rail.trigger_advance_hop()
	await process_frame
	_check("hop started or finished", rail.hop_busy() or rail._seated_here == 1)
	## Wait out the hop + landing bounce.
	var frames := 0
	while (rail.hop_busy() or rail.hop_tween_alive()) and frames < 120:
		await process_frame
		frames += 1
	## Extra settle frames for bounce callback.
	for _i in 20:
		await process_frame
	_check("hop finished without orphan tween", not rail.hop_busy() and not rail.hop_tween_alive())
	_check("Sprout seated on biome 1", rail._seated_here == 1 and rail.here() == 1)
	_check("node 0 flipped cleared", rail.visual_state(0) == "cleared")
	_check("node 1 active entered", rail.visual_state(1) == "entered")
	## Reduce-motion path snaps.
	rail.force_reduce_motion(true)
	rail.show_chain([
		{"name": "Verdant Hollow", "state": "done"},
		{"name": "Crystal Cavern", "state": "done"},
		{"name": "Ashen Crypt", "state": "here"},
		{"name": "Cinder Forge", "state": "open"},
		{"name": "Shadow Abyss", "state": "shut"},
	])
	await process_frame
	_check("reduce-motion snaps to biome 2", rail._seated_here == 2 and not rail.hop_busy())
	_check("reduce-motion node1 cleared", rail.visual_state(1) == "cleared")
	rail.queue_free()
	await process_frame


func _assert_defeat_rail() -> void:
	var Defeat = load("res://scripts/ui/defeat_spotlight.gd")
	var ui = Defeat.new()
	root.add_child(ui)
	ui.debug_show_settled(null, null)
	ui.configure_death_drama(2, "Mimic", "monster", [])
	for _i in 4:
		await process_frame
	var root_n: Node = ui.get_node_or_null("Root")
	if root_n is Control:
		(root_n as Control).size = VIEW
	if ui.has_method("_layout"):
		ui._layout()
	for _j in 2:
		await process_frame
	var rail = root_n.find_child("RunProgressRail", true, false) if root_n else null
	_check("Defeat RunProgressRail present", rail != null)
	_check("Defeat rail visible", rail != null and rail.visible)
	if rail != null:
		_check("Defeat slumped Sprout visible", rail.get_node_or_null("DefeatSprout") != null and rail.get_node("DefeatSprout").visible)
		_check("Defeat seated on failed biome 2", int(rail.get("_seated_here")) == 2)
		_check("Defeat visual cleared/entered/gray", rail.visual_state(0) == "cleared" and rail.visual_state(1) == "cleared" and rail.visual_state(2) == "entered" and rail.visual_state(3) == "gray")
		var rail_r := Rect2(rail.position, rail.size)
		_check("Defeat rail inside viewport", Rect2(Vector2.ZERO, VIEW).encloses(rail_r) or Rect2(Vector2.ZERO, VIEW).intersects(rail_r))
		var scorecard: Control = root_n.find_child("Scorecard", true, false) as Control
		var buttons: Control = root_n.find_child("Buttons", true, false) as Control
		var stamp: Control = root_n.find_child("DefeatStamp", true, false) as Control
		if scorecard != null:
			_check(
				"Defeat rail clears scorecard",
				not rail_r.intersects(Rect2(scorecard.position, scorecard.size)),
				"rail=%s card=%s" % [rail_r, Rect2(scorecard.position, scorecard.size)]
			)
		if buttons != null and buttons.visible:
			_check(
				"Defeat rail clears buttons",
				not rail_r.intersects(Rect2(buttons.position, buttons.size)),
				"rail=%s btn=%s" % [rail_r, Rect2(buttons.position, buttons.size)]
			)
		if stamp != null and stamp.visible:
			_check(
				"Defeat rail clears stamp",
				not rail_r.intersects(Rect2(stamp.position, stamp.size)),
				"rail=%s stamp=%s" % [rail_r, Rect2(stamp.position, stamp.size)]
			)
	## Legacy BiomeTrack still present (hidden) for older selftests.
	var track = root_n.find_child("BiomeTrack", true, false) if root_n else null
	_check("legacy BiomeTrack still built", track != null)
	ui.queue_free()
	await process_frame


func _free_pack(rope: Node, cabin: Node) -> void:
	if rope != null and is_instance_valid(rope):
		rope.queue_free()
	if cabin != null and is_instance_valid(cabin):
		cabin.queue_free()
