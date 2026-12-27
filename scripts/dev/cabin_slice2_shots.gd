extends SceneTree
## Pictures of cabin slice 2. Needs a window (not --headless).
## godot --path . --script res://scripts/dev/cabin_slice2_shots.gd -- <folder>
## The Front Room with the standing Will ledger (at rest, hovered, and lit up with new
## progress), the Will Hall, the Workshop's way into Designed with Friends, the walk-in
## half way, and the hall itself (at rest and with the way back hovered).

var cabin
var main: Node
var dir := ""


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	change_scene_to_file("res://scenes/main.tscn")
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("home_cabin" in m) and m.home_cabin != null:
			main = m
			break
	if main == null:
		print("CABIN_SLICE2_SHOTS_FAIL main did not boot")
		quit(1)
		return
	await _frames(30)
	paused = false
	cabin = main.home_cabin
	cabin._save_path_override = "user://cabin_slice2_shots.json"
	for key in ["playtest_hub", "playtest_intro", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	cabin.reduce_motion = false
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.nib_in_hall = false
	cabin.bank_pending = []
	cabin.counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()
	_set_will(14, 1)
	cabin.will_ledger_seen = 14

	await _open("main")
	await _shot("01_front_room_standing_ledger")
	var ledger = cabin._rooms["main"].will_ledger
	ledger._on_enter()
	await _secs(0.3)
	await _shot("01b_front_room_ledger_hover")
	ledger._on_exit()
	cabin.hide_hover_tag()
	## Home from an outing with more Will points than the ledger has shown.
	_set_will(22, 1)
	await _secs(1.2)
	await _shot("02_front_room_ledger_new_progress")
	cabin.reduce_motion = true
	await _secs(0.5)
	await _shot("02b_front_room_ledger_new_progress_reduce_motion")
	cabin.reduce_motion = false
	cabin._ledger_mark_seen()

	cabin.nib_in_hall = true
	NibHost.apply_visibility(cabin)
	cabin._refresh_rooms()
	await _open("hall")
	await _shot("03_will_hall")
	if cabin._trophy_board != null:
		for i in 6:
			var face = cabin._trophy_board.face_node_at(i)
			if face != null and bool(face.face.get("by_rank", false)):
				cabin._trophy_board.slide_to(i, true)
				break
		await _secs(0.5)
		await _shot("03b_will_hall_collection")

	await _open("workshop")
	await _shot("04_workshop_designed_with_friends_entry")
	var door = cabin._rooms["workshop"].spots.get("CodesignerDoor", null)
	if door != null:
		door._on_enter()
		await _secs(0.35)
		await _shot("04b_workshop_entry_hover")
		door._on_exit()
		cabin.hide_hover_tag()
	if cabin.has_method("_dw_walking"):
		cabin._on_hotspot("CodesignerDoor", "workshop")
		await _secs(0.42)
		await _shot("06_walk_in_half_way")
		for i in 600:
			await process_frame
			if not cabin._dw_walking():
				break
	else:
		cabin._open_designed_with()
	await _secs(0.8)
	await _shot("05_designed_with_friends_hall")
	var hall = cabin._codesigner
	if hall != null and hall.has_method("return_door") and hall.return_door() != null:
		hall.return_door().mouse_entered.emit()
		await _secs(0.3)
		await _shot("05b_hall_way_back_hover")
		hall.return_door().mouse_exited.emit()
		hall.show_hover_for("fungal_colony")
		await _secs(0.3)
		await _shot("05c_hall_card_hover")
		hall._hide_inspect()
		if cabin.has_method("_leave_designed_with"):
			cabin._leave_designed_with()
			await _secs(0.5)
			await _shot("07_walk_out_half_way")
			await _secs(1.2)
			await _shot("08_back_in_workshop")
	print("CABIN_SLICE2_SHOTS_OK ", dir)
	quit(0)


## Give the save some Will points and opened unlocks, the way an outing would.
func _set_will(points: int, shown: int) -> void:
	var shell = cabin.get("_campaign_shell")
	if shell == null:
		return
	var will: Dictionary = shell.state.get("will", {})
	will["points"] = points
	will["notches"] = shown
	will["shown"] = shown
	shell.state["will"] = will
	## Keep the corner scroll's own count-up out of the pictures.
	main._will_seen = points


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _secs(s: float) -> void:
	var end: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _open(room: String) -> void:
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu(room)
	await _secs(0.9)


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")
