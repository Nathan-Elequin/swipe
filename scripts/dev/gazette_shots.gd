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
	## Corner What's new tag (above Feedback) must stay as on base — force the unread
	## note due without rewriting What's New behaviour.
	main._whats_new_fresh = false
	var wn_id: String = ""
	if main.has_method("whats_new_due"):
		var WN = preload("res://scripts/ui/whats_new_card.gd")
		wn_id = str(WN.latest_id())
		var seen_key: String = WN.seen_key(wn_id)
		if cabin.coach_seen.has(seen_key):
			cabin.coach_seen.erase(seen_key)
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
	for _w in 24:
		await process_frame
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await process_frame

	var shop = cabin._rooms.get("workshop", null)
	var paper = shop.spots.get("Gazette", null) if shop != null else null
	var wn_btn = main.get("whats_new_btn")
	print("EXPECT 01-unread: larger newspaper on bench top between door and Brag; plaque BELOW paper on bench front; ribbon on paper; What's new tag visible above Feedback")
	if wn_btn != null:
		print("whats_new_btn.visible=", wn_btn.visible, " due=", main.whats_new_due() if main.has_method("whats_new_due") else "?")
	await _capture("gazette-01-workshop-unread")

	if paper != null and paper._hit != null:
		paper._hit.mouse_entered.emit()
		for _h in 10:
			await process_frame
	print("EXPECT 02-hover: newspaper hover only; door not glowing from this hover; ribbon still on the paper, not over plaque text")
	await _capture("gazette-02-hover")
	if paper != null and paper._hit != null:
		paper._hit.mouse_exited.emit()
		for _x in 6:
			await process_frame

	cabin._open_gazette()
	for _o in 20:
		await process_frame
	print("EXPECT 03-newest: Gazette newest issue; Next clearly disabled (faded), Prev enabled")
	await _capture("gazette-03-panel-newest")

	if cabin._gazette != null:
		cabin._gazette._on_prev()
		for _p in 12:
			await process_frame
	print("EXPECT 04-prev: older issue; both Prev and Next enabled (not at an end)")
	await _capture("gazette-04-prev")

	if cabin._gazette != null and cabin._gazette.is_open():
		cabin._gazette.close_card()
		for _c in 16:
			await process_frame
	if shop != null and shop.has_method("refresh_gazette_ribbon"):
		shop.refresh_gazette_ribbon()
	for _r in 8:
		await process_frame
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await process_frame
	print("EXPECT 05-closed: workshop; ribbon gone; What's new tag still visible above Feedback; newspaper clear of door/Brag dials")
	if wn_btn != null:
		print("whats_new_btn.visible=", wn_btn.visible)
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
