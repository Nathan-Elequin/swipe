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
	_clear_matchup_saves()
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

	## 3) Matchup menu from title
	main._open_matchup_mode()
	for _m in 20:
		await process_frame
	print("EXPECT matchup-from-title: Matchup Mode covers the title; Items/Monsters menu readable; purple moon badge not on top")
	await _capture("matchup-entry-03-open-from-title")

	## 3b) Actual pair from title (cards visible)
	await _open_full_pair_for_shot()
	print("EXPECT matchup-pair-from-title: two item cards on the table with VS between; progress bar; Esc Save & quit; no purple moon over cards")
	await _capture("matchup-entry-03b-pair-from-title")
	if main.matchup_mode != null:
		main.matchup_mode._leave()
		for _c in 10:
			await process_frame

	## 4) Feedback menu with Matchup entry
	if main.playtest_hub != null and main.playtest_hub.visible:
		pass
	main._open_playtest_comment("", "")
	for _f in 15:
		await process_frame
	print("EXPECT feedback-matchup: Feedback paper shows Matchup plank above the note field; Send/Close still present")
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

	## 5b) Mid-delve F2 → Matchup with cards
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
		for _h in 12:
			await process_frame
	paused = false
	await lib.stage(["golem", "wizard"], "golem", ["da_boot", "healing_potion"])
	main.in_delve = true
	for _d in 10:
		await process_frame
	main._open_playtest_comment("", "")
	for _df in 12:
		await process_frame
	main._open_matchup_mode()
	for _dm in 15:
		await process_frame
	await _open_full_pair_for_shot()
	print("EXPECT matchup-pair-mid-delve: same Matchup pair chrome opened mid-fight via Feedback; delve still underneath; no moon badge over cards")
	await _capture("matchup-entry-05b-pair-mid-delve")
	if main.matchup_mode != null:
		main.matchup_mode._leave()
		for _dl in 10:
			await process_frame
	if main.playtest_feedback != null:
		main.playtest_feedback.force_close()
	main.in_delve = false

	## 6) Workshop Matchup table
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
		for _h2 in 15:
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
		print("EXPECT cabin-matchup-table: sturdy wooden card table on the floor between workbench and Dummy; two face-up cards with real item sprites; Matchup plaque; clear of crate/dummy overlap")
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

	## 7) Close-win polish
	_clear_matchup_saves()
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
		if mode.has_method("test_set_hover"):
			mode.test_set_hover(false, true)
		for _s in 10:
			await process_frame
		print("EXPECT close-win-polish: soft teal Shift veil over the table; Close win badge on the hovered card sits above the rarity ribbon, not covering it")
		await _capture("matchup-entry-08-close-win-polish")
		mode._leave()

	print("MATCHUP_ENTRY_SHOTS_OK")
	quit(0)


func _open_full_pair_for_shot() -> void:
	var mode = main.matchup_mode
	if mode == null:
		return
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	_clear_matchup_saves()
	mode._show_menu_kind("item")
	for _a in 8:
		await process_frame
	mode._start_run("item", "full", 1, false)
	for _b in 20:
		await process_frame
	if mode.has_method("test_dismiss_popup"):
		mode.test_dismiss_popup()
	for _c in 25:
		await process_frame
		if not mode._busy and not mode._pair.is_empty() and not mode._popup_open:
			break


func _clear_matchup_saves() -> void:
	var SaveScr = load("res://scripts/matchup/matchup_save.gd")
	if SaveScr == null:
		return
	for kind in ["item", "monster"]:
		for g in [1, 2, 3]:
			if SaveScr.has_method("clear"):
				SaveScr.clear(kind, g)


func _capture(stem: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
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
