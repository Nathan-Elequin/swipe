extends SceneTree
## Workbench Gazette screenshots at 1680×1040. Writes to /opt/cursor/artifacts/.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/gazette_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)

var lib
var main


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	for _i in 40:
		await process_frame

	for key in ["playtest_intro", "playtest_feedback", "playtest_tier", "playtest_hub"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false

	var cabin = main.home_cabin
	if cabin == null:
		push_error("no cabin")
		quit(1)
		return
	cabin._save_path_override = "user://gazette_shots_cabin.json"
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.gazette_last_read = ""
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu("workshop")
	cabin._nav_beat_until_ms = 0
	for _w in 24:
		await process_frame

	var shop = cabin._rooms.get("workshop", null)
	var paper = shop.spots.get("Gazette", null) if shop != null else null
	print("EXPECT 01-unread: folded newspaper on left of workbench between Designed with Friends door and Brag-o-Meter; red unread ribbon visible; Matchup table separate on the floor")
	await _capture("gazette-01-workshop-unread")

	if paper != null and paper._hit != null:
		paper._hit.mouse_entered.emit()
		for _h in 10:
			await process_frame
	print("EXPECT 02-hover: newspaper slightly scaled / highlighted like other workshop hotspots; ribbon still visible")
	await _capture("gazette-02-hover")
	if paper != null and paper._hit != null:
		paper._hit.mouse_exited.emit()
		for _x in 6:
			await process_frame

	cabin._open_gazette()
	for _o in 20:
		await process_frame
	print("EXPECT 03-newest: parchment Gazette panel; masthead The Workbench Gazette; issue/date; Nib intro; bullet list; Prev/Next/Close")
	await _capture("gazette-03-panel-newest")

	if cabin._gazette != null:
		cabin._gazette._on_prev()
		for _p in 12:
			await process_frame
	print("EXPECT 04-prev: older issue loaded; text fits without clipping; Next enabled")
	await _capture("gazette-04-prev")

	if cabin._gazette != null and cabin._gazette.is_open():
		cabin._gazette.close_card()
		for _c in 16:
			await process_frame
	if shop != null and shop.has_method("refresh_gazette_ribbon"):
		shop.refresh_gazette_ribbon()
	for _r in 8:
		await process_frame
	print("EXPECT 05-closed: back in workshop; unread ribbon gone; newspaper still on the bench")
	await _capture("gazette-05-workshop-read")

	print("GAZETTE_SHOTS_OK")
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
