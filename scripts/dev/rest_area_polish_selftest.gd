extends SceneTree
## Post-Wave-1 Rest Area / Video polish: floor spill clears the portal, no duplicate
## floor Nib, Video Reset restores Fullscreen to its default.
## Run: godot --headless --path . --script res://scripts/dev/rest_area_polish_selftest.gd
## Expect: REST_AREA_POLISH_OK

const OK_MARK := "REST_AREA_POLISH_OK"
const FAIL_MARK := "REST_AREA_POLISH_FAIL"
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")
const VIEW := Vector2(1680.0, 1040.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await _floor_spill_vs_portal()
	await _no_floor_nib()
	await _video_reset_fullscreen()
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what)


func _make_rope() -> Dictionary:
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
	return {"cabin": cabin, "rope": rope}


func _free_rope(pack: Dictionary) -> void:
	var rope: Node = pack.get("rope")
	var cabin: Node = pack.get("cabin")
	if rope != null and is_instance_valid(rope):
		rope.queue_free()
	if cabin != null and is_instance_valid(cabin):
		cabin.queue_free()


func _floor_spill_vs_portal() -> void:
	var pack: Dictionary = _make_rope()
	var rope = pack["rope"]
	for n in [6, 7, 8, 10]:
		var loot: Array = []
		for i in n:
			loot.append({
				"id": "i%d" % i,
				"name": "Item %d" % i,
				"tex": null,
				"is_new": i == 0,
				"tier": 1,
				"uid": i,
			})
		rope.open_exit(1, loot)
		await process_frame
		var grid = rope.get("_loot_grid")
		_check("spill grid exists for n=%d" % n, grid != null)
		if grid == null:
			continue
		_check("spill cell count n=%d" % n, grid.get_child_count() == n)
		var portal: Rect2 = ROPE.GATE_PLATE
		var any_overlap := false
		var offscreen := false
		for c in grid.get_children():
			if not (c is Control):
				continue
			var cell: Control = c
			var bounds: Rect2 = rope.spill_cell_bounds(cell)
			if portal.intersects(bounds):
				any_overlap = true
				print("    overlap cell=", cell.name, " bounds=", bounds, " portal=", portal)
			if not Rect2(Vector2.ZERO, VIEW).encloses(Rect2(cell.position, cell.size)):
				offscreen = true
			_check(
				"spill cell n=%d %s is clickable" % [n, cell.name],
				cell.mouse_filter == Control.MOUSE_FILTER_STOP
			)
		_check("n=%d spill has zero portal overlap" % n, not any_overlap)
		_check("n=%d spill cells stay on screen" % n, not offscreen)
		## Icons stay readable (not tiny stubs).
		if grid.get_child_count() > 0:
			var icon: Control = grid.get_child(0).get_node_or_null("Icon") as Control
			_check(
				"n=%d spill icons stay readable" % n,
				icon != null and icon.size.x >= 40.0 and icon.size.y >= 40.0
			)
	_free_rope(pack)
	await process_frame


func _no_floor_nib() -> void:
	var pack: Dictionary = _make_rope()
	var rope = pack["rope"]
	var loot: Array = []
	for i in 3:
		loot.append({"id": "i%d" % i, "name": "Item", "tex": null, "is_new": false, "tier": 1, "uid": i})
	rope.open_exit(1, loot)
	rope.apply_exit_mode(true, true, false, {
		"biome": "Verdant Hollow",
		"next_id": "b2",
		"portal_alive": true,
		"chain": [
			{"name": "Verdant Hollow", "state": "here"},
			{"name": "Crystal Cavern", "state": "open"},
			{"name": "Ashen Crypt", "state": "shut"},
			{"name": "Cinder Forge", "state": "shut"},
			{"name": "Shadow Abyss", "state": "shut"},
		],
	})
	await process_frame
	## Visual Picker Option A: awake portal shows biome-tinted storybook rim.
	var portal = rope.get("_gate_portal")
	_check("gate portal exists", portal != null)
	if portal != null and portal.has_method("storybook_rim_visible"):
		_check("alive portal storybook rim on", bool(portal.storybook_rim_visible()))
	_check("RoomNib node is absent", rope.get_node_or_null("RoomNib") == null)
	## First-visit Rest Area beat still talks top-left with a bust.
	rope.say_lesson(["nib.lesson.soup_pot"])
	await process_frame
	_check("Nib dialog is open", rope._dialog != null and rope._dialog.visible)
	_check("Nib bust is present while speaking", rope._dialog._bust != null)
	_check("still no floor Nib while speaking", rope.get_node_or_null("RoomNib") == null)
	## Scan children for a leftover floor Nib sprite near the pot.
	var floor_dup := false
	for c in rope.get_children():
		if c is AnimatedSprite2D and str(c.name).to_lower().find("nib") >= 0 and c.visible:
			floor_dup = true
		if c is Sprite2D and str(c.name) == "RoomNib" and c.visible:
			floor_dup = true
	_check("no visible floor Nib duplicate while dialog speaks", not floor_dup)
	rope._dialog.dismiss()
	_free_rope(pack)
	await process_frame


func _video_reset_fullscreen() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	_check(
		"video reset applies WINDOW_MODE_WINDOWED",
		src.find("func _on_video_reset") >= 0
		and src.find("func _reset_fullscreen_to_default") >= 0
		and src.find("WINDOW_MODE_WINDOWED") >= 0
		and src.find("_reset_fullscreen_to_default()") >= 0
	)
	var p = PANEL.new()
	root.add_child(p)
	p.setup(null)
	p.show_page("video")
	await process_frame
	_check("Fullscreen control exists", p._btn_fullscreen != null)
	## Force the label to look "on", then Reset must restore the default "off" text.
	p._btn_fullscreen.text = "Fullscreen: on"
	## Call the same helper Reset uses so UI sync is covered even when headless cannot
	## change the window mode.
	p._reset_fullscreen_to_default()
	await process_frame
	_check(
		"Reset syncs Fullscreen UI to default off",
		str(p._btn_fullscreen.text).to_lower().find("off") >= 0
	)
	## Full path: other toggles + fullscreen default together.
	p.reduce_motion = true
	p.invert_scroll = true
	p._btn_fullscreen.text = "Fullscreen: on"
	p._on_video_reset()
	await process_frame
	_check("full video reset clears reduce/invert", not p.reduce_motion and not p.invert_scroll)
	_check(
		"full video reset leaves Fullscreen off in the UI",
		str(p._btn_fullscreen.text).to_lower().find("off") >= 0
	)
	p.queue_free()
	await process_frame
