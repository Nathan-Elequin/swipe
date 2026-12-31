extends SceneTree
## Matchup entry-point screenshots at 1680×1040. Writes only to /opt/cursor/artifacts/.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_entry_shots.gd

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

	## 1) Title with Matchup button (no Continue)
	for key in ["playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._show_playtest_hub(false)
	## Force new-game layout (no Continue).
	if main.playtest_hub != null:
		main.playtest_hub.open_hub(false, false)
	for _j in 25:
		await process_frame
	print("EXPECT title-matchup-new: parchment stack shows New Game, Settings, Matchup, Feedback; Matchup is a full title button; no Continue")
	await _capture("matchup-entry-01-title-new")

	## 2) Title with Continue + Matchup
	if main.playtest_hub != null:
		main.playtest_hub.open_hub(true, false)
	for _k in 15:
		await process_frame
	print("EXPECT title-matchup-continue: Continue, Settings, Matchup, Feedback; Start over link may show; Matchup still a full button")
	await _capture("matchup-entry-02-title-continue")

	## 3) Matchup opened from title
	main._open_matchup_mode()
	for _m in 20:
		await process_frame
	print("EXPECT matchup-from-title: Matchup Mode covers the title; Items/Monsters menu readable; no title buttons clickable underneath")
	await _capture("matchup-entry-03-open-from-title")
	if main.matchup_mode != null:
		main.matchup_mode._leave()
		for _c in 10:
			await process_frame

	## 4) Feedback menu with Matchup entry
	if main.playtest_hub != null and main.playtest_hub.visible:
		pass ## keep hub under feedback for realism
	main._open_playtest_comment("", "")
	for _f in 15:
		await process_frame
	print("EXPECT feedback-matchup: Feedback paper shows Matchup plank above the ranking maker; Send/Close still present")
	await _capture("matchup-entry-04-feedback")

	## 5) Matchup from Feedback
	main._open_matchup_mode()
	for _fm in 15:
		await process_frame
	print("EXPECT matchup-from-feedback: Matchup Mode on top; Feedback hidden; same Matchup chrome as title open")
	await _capture("matchup-entry-05-open-from-feedback")
	if main.matchup_mode != null:
		main.matchup_mode._leave()
		for _fc in 10:
			await process_frame
	if main.playtest_feedback != null:
		main.playtest_feedback.force_close()

	## 6) Workshop Matchup table
	if main.playtest_hub != null:
		main.playtest_hub.close_hub()
		for _h in 15:
			await process_frame
	paused = false
	var cabin = main.home_cabin
	if cabin != null:
		cabin._save_path_override = "user://matchup_entry_shots_cabin.json"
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
		for _w in 20:
			await process_frame
		print("EXPECT cabin-matchup-table: workshop bench shows a small pair of cards between Dummy and Brag; plaque/hover reads Matchup; clear of ladder/door/patents")
		await _capture("matchup-entry-06-cabin-table")

		cabin._on_hotspot("MatchupTable", "workshop")
		for _mo in 20:
			await process_frame
		print("EXPECT matchup-from-cabin: Matchup Mode over the workshop; cabin dimmed underneath; Esc would return to workshop")
		await _capture("matchup-entry-07-open-from-cabin")
		if main.matchup_mode != null:
			main.matchup_mode._leave()
			await process_frame
		cabin.stop_story()

	## 7) Close-win polish (veil softer, badge above ribbon)
	main._open_matchup_mode()
	for _p in 15:
		await process_frame
	var mode = main.matchup_mode
	if mode != null:
		if mode._fx != null and "reduce_motion" in mode._fx:
			mode._fx.reduce_motion = true
		mode._start_run("item", "quick", 0)
		for _q in 20:
			await process_frame
		if mode.has_method("test_set_shift_held"):
			mode.test_set_shift_held(true)
		elif mode.has_method("_set_shift_held"):
			mode._set_shift_held(true)
		## Badge only shows while Shift is held AND a card is hovered.
		if mode.has_method("test_set_hover"):
			mode.test_set_hover(false, true)
		for _s in 10:
			await process_frame
		print("EXPECT close-win-polish: soft teal Shift veil over the table; Close win badge on the hovered card sits above the Rare ribbon, not covering it")
		await _capture("matchup-entry-08-close-win-polish")
		mode._leave()

	print("MATCHUP_ENTRY_SHOTS_OK")
	quit(0)


func _capture(stem: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % stem)
		return
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	var err := img.save_png(path)
	if err != OK:
		push_error("save failed %s err=%s" % [path, err])
	else:
		print("wrote ", path)
