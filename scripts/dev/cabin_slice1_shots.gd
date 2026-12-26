extends SceneTree
## Pictures of the cabin's room changes (cabin slice 1). Needs a window (not --headless).
## godot --path . --script res://scripts/dev/cabin_slice1_shots.gd -- <folder>
## Workshop with the ladder, the ladder and each door hovered (direction hint), the climb
## half way, the Loft, the hatch, a door mid-swing and a sideways pan half way.

var cabin
var dir := ""


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("home_cabin" in m) and m.home_cabin != null:
			main = m
			break
	if main == null:
		print("CABIN_SLICE1_SHOTS_FAIL main did not boot")
		quit(1)
		return
	await _frames(30)
	paused = false
	cabin = main.home_cabin
	cabin._save_path_override = "user://cabin_slice1_shots.json"
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	cabin.reduce_motion = false
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.nib_in_hall = true
	cabin.bank_pending = []
	cabin.counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin._refresh_rooms()

	await _open("workshop")
	await _shot("01_workshop_ladder")
	await _hover("workshop", "Ladder", "02_workshop_ladder_hover_up")
	await _hover("workshop", "BackDoor", "03_workshop_door_hover_right")
	## The climb: the beat, then half way up.
	cabin._on_hotspot("Ladder", "workshop")
	await _secs(0.14)
	await _shot("04_ladder_climb_beat")
	await _until_cam_y(cabin.ROOM_H * 0.5)
	await _shot("05_ladder_pan_half_way")
	await _arrive("loft")
	await _shot("06_loft_after_climb")
	await _hover("loft", "Hatch", "07_loft_hatch_hover_down")
	cabin._on_hotspot("Hatch", "loft")
	await _until_cam_y(cabin.ROOM_H * 0.5, true)
	await _shot("08_hatch_pan_half_way")
	await _arrive("workshop")

	await _open("main")
	await _shot("09_front_room")
	await _hover("main", "SideDoor", "10_front_room_door_hover_right")
	await _hover("main", "LeftDoor", "11_front_room_door_hover_left")
	cabin._on_hotspot("LeftDoor", "main")
	await _secs(0.13)
	await _shot("12_door_open_beat")
	var mid_x: float = cabin.ROOM_W * 1.5
	for i in 600:
		await process_frame
		if -cabin._rooms_host.position.x <= mid_x:
			break
	await _shot("13_door_pan_half_way")
	await _arrive("study")
	await _shot("14_study")
	await _hover("study", "SideDoor", "15_study_door_hover_left")
	await _open("hall")
	await _hover("hall", "BackDoor", "16_will_hall_door_hover_left")
	print("CABIN_SLICE1_SHOTS_OK ", dir)
	quit(0)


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
	await _secs(0.8)


func _arrive(room: String) -> void:
	for i in 900:
		await process_frame
		if str(cabin._current_room) == room and not cabin._pan_busy:
			break
	await _secs(0.9)


func _until_cam_y(y: float, going_down: bool = false) -> void:
	for i in 900:
		await process_frame
		var cam_y: float = -cabin._rooms_host.position.y
		if (going_down and cam_y >= y) or (not going_down and cam_y <= y):
			return


func _hover(room: String, node_name: String, id: String) -> void:
	var hs = cabin._rooms[room].spots.get(node_name, null)
	if hs == null:
		print("CABIN_SLICE1_SHOTS no hotspot ", room, "/", node_name)
		return
	hs._on_enter()
	await _secs(0.35)
	await _shot(id)
	hs._on_exit()
	cabin.hide_hover_tag()
	await _secs(0.15)


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")
