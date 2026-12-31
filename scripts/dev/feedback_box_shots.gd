extends SceneTree
## Workshop Feedback Box screenshots at 1680×1040. Writes to /opt/cursor/artifacts/.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/feedback_box_shots.gd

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
	cabin._save_path_override = "user://feedback_box_shots_cabin.json"
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu("workshop")
	cabin._nav_beat_until_ms = 0
	main._whats_new_fresh = false
	var WN = preload("res://scripts/ui/whats_new_card.gd")
	cabin.coach_seen.erase(WN.seen_key(WN.latest_id()))
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
	for _w in 24:
		await process_frame
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await process_frame

	var shop = cabin._rooms.get("workshop", null)
	var box = shop.spots.get("FeedbackBox", null) if shop != null else null
	var fab = main.get("playtest_fab")
	var wn_btn = main.get("whats_new_btn")
	print("EXPECT 01-workshop: Feedback Box + plaque upper-right near lamp; What's new / Feedback corner tags visible")
	if fab != null:
		print("playtest_fab.visible=", fab.visible)
	if wn_btn != null:
		print("whats_new_btn.visible=", wn_btn.visible)
	await _capture("feedback-box-01-workshop")

	if box != null and box._hit != null:
		box._hit.mouse_entered.emit()
		for _h in 10:
			await process_frame
	print("EXPECT 02-hover: Feedback Box hover highlight; plaque still readable; corner tags still up")
	await _capture("feedback-box-02-hover")
	if box != null and box._hit != null:
		box._hit.mouse_exited.emit()
		for _x in 6:
			await process_frame

	cabin._on_hotspot("FeedbackBox", "workshop")
	for _o in 16:
		await process_frame
	print("EXPECT 03-sheet: F2 Feedback sheet open from the box; no card attached")
	await _capture("feedback-box-03-sheet")

	if main.playtest_feedback != null and main.playtest_feedback.visible:
		main.playtest_feedback.close_box()
		for _c in 12:
			await process_frame
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await process_frame
	print("EXPECT 04-closed: workshop again; box + plaque; corner tags restored")
	await _capture("feedback-box-04-closed")

	print("FEEDBACK_BOX_SHOTS_OK")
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
