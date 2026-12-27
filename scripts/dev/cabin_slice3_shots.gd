extends SceneTree
## Pictures of cabin slice 3 and the F9 Review Reel bar. Needs a window (not --headless).
## godot --path . --resolution 1680x1040 --script res://scripts/dev/cabin_slice3_shots.gd -- <folder>
## Rooms are taken twice, a moment apart (_a and _b), so the motes, the glow and the sway
## show as a difference between the two. Then F9: stop 1, and stop 2 after a click on Next.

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
		print("CABIN_SLICE3_SHOTS_FAIL main did not boot")
		quit(1)
		return
	await _frames(30)
	paused = false
	cabin = main.home_cabin
	cabin._save_path_override = "user://cabin_slice3_shots.json"
	for key in ["playtest_hub", "playtest_intro", "playtest_tier"]:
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
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	NibHost.apply_visibility(cabin)
	cabin._refresh_rooms()
	var shell = cabin.get("_campaign_shell")
	if shell != null:
		var will: Dictionary = shell.state.get("will", {})
		will["points"] = 14
		will["notches"] = 1
		will["shown"] = 1
		shell.state["will"] = will
		main._will_seen = 14
	cabin.will_ledger_seen = 14

	## --- Front Room: hearth glow, dust, firefly, plaques, standing ledger ---
	await _open("main")
	await _pair("01_front_room")
	await _hover("main", "LeftDoor", "01c_front_room_study_door_hover")
	await _hover("main", "SideDoor", "01d_front_room_hall_door_hover")
	cabin.reduce_motion = true
	await _secs(0.4)
	await _shot("01e_front_room_reduce_motion")
	cabin.reduce_motion = false

	## --- Workshop: sign clear of the pegboard, lamp, sawdust, sparks ---
	await _open("workshop")
	var ws = cabin._rooms["workshop"]
	if ws.cozy.has("BenchSparks"):
		ws.cozy["BenchSparks"].burst_now()
	await _secs(0.25)
	await _shot("02_workshop_a")
	await _secs(1.1)
	if ws.cozy.has("BenchSparks"):
		ws.cozy["BenchSparks"].burst_now()
	await _secs(0.2)
	await _shot("02_workshop_b")
	await _hover("workshop", "CodesignerDoor", "02c_workshop_door_hover")
	await _hover("workshop", "Ladder", "02d_workshop_ladder_hover")

	## --- Loft: moonlight motes, cat, candle smoke, hatch ---
	await _open("loft")
	await _pair("03_loft", 1.7)
	await _hover("loft", "Hatch", "03c_loft_hatch_hover")

	## --- Study: candle smoke, plaques ---
	await _open("study")
	await _pair("06_study")
	await _hover("study", "SideDoor", "06c_study_workshop_door_hover")

	## --- Will Hall ---
	await _open("hall")
	await _shot("05_will_hall")
	await _hover("hall", "BackDoor", "05b_will_hall_doorway_hover")

	## --- Designed with Friends hall (walk in from the Workshop) ---
	await _open("workshop")
	cabin._on_hotspot("CodesignerDoor", "workshop")
	for i in 600:
		await process_frame
		if not cabin._dw_walking():
			break
	await _secs(0.8)
	await _shot("04_designed_with_friends_hall")
	var hall = cabin._codesigner
	if hall != null and hall.return_door() != null:
		hall.return_door().mouse_entered.emit()
		await _secs(0.3)
		await _shot("04b_designed_with_friends_doorway_hover")
		hall.return_door().mouse_exited.emit()
		hall.close()
	await _secs(0.3)

	## --- F9 Review Reel: stop 1, then Next by a real click on the bar ---
	var reel: Node = root.get_node_or_null("ReviewReel")
	if reel == null:
		print("CABIN_SLICE3_SHOTS_FAIL no reel")
		quit(1)
		return
	await _key(KEY_F9)
	await _settle(reel, 0)
	await _secs(0.6)
	await _shot("07_review_reel_stop_1")
	await _click(reel.bar_button("next"))
	await _settle(reel, 1)
	await _secs(0.6)
	await _shot("08_review_reel_stop_2_after_next_click")
	for i in range(12, reel.stops.size()):
		reel.goto_stop(i)
		await _settle(reel, i)
		await _secs(1.0)
		await _shot("09_review_reel_stop_%d_%s" % [i + 1, str(reel.stops[i].get("id", ""))])
		reel.replay()
		await _secs(0.6)
		await _shot("09_review_reel_stop_%d_%s_replay" % [i + 1, str(reel.stops[i].get("id", ""))])
	reel.move_bar()
	await _secs(0.2)
	await _shot("10_review_reel_bar_on_top")
	reel.move_bar()
	await _key(KEY_ESCAPE)
	await _secs(1.5)
	print("CABIN_SLICE3_SHOTS_OK ", dir)
	quit(0)


func _pair(id: String, gap: float = 0.9) -> void:
	await _shot(id + "_a")
	await _secs(gap)
	await _shot(id + "_b")


func _hover(room: String, spot: String, id: String) -> void:
	var s = cabin._rooms[room].spots.get(spot, null)
	if s == null or not s.has_method("_on_enter"):
		return
	s._on_enter()
	await _secs(0.35)
	await _shot(id)
	s._on_exit()
	cabin.hide_hover_tag()


func _settle(reel: Node, i: int) -> void:
	var end: int = Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end:
		await process_frame
		if int(reel.index) == i and not bool(reel._running):
			return


func _key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame
		await process_frame


func _click(c: Control) -> void:
	if c == null:
		return
	var at: Vector2 = c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		root.push_input(e)
		await process_frame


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
