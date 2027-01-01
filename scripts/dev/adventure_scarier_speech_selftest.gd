extends SceneTree
## Adventure dungeon-2 seating must show adventure.scarier after the clockwise slam.
## Regression: heavy-wood hold (#1083) skipped the bubble during _upgrade_two_openers
## and never restored it, so players never saw "The dungeon gets more dangerous...".
##
## Run:
##   godot --headless --path . --script res://scripts/dev/adventure_scarier_speech_selftest.gd
## Optional shot (windowed / xvfb):
##   godot --path . --script res://scripts/dev/adventure_scarier_speech_selftest.gd -- --shot=/path/out.png
## Expect ADVENTURE_SCARIER_SPEECH_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const WANT := "The dungeon gets more dangerous..."
const VIEW := Vector2i(1680, 1040)

var main: Node
var _failed := false
var _shot := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--shot="):
			_shot = str(a).trim_prefix("--shot=")
	if _shot != "":
		DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		_fail("boot")
		_done()
		return
	for i in 40:
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	## Hide playtest / cabin chrome so the seated wheel + bubble are alone.
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.campaign_map != null and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	main._playtest_boot = false
	main.in_tutorial = false
	main._campaign_on = false
	main.in_delve = true
	main.dungeon_index = 2
	main.dungeons_cleared = 1
	main._buckets_revealed = 5
	main.phase = "draft"
	main.draft_action = "busy"
	main.overlay.visible = false if main.overlay != null else false
	## Seeded normal dungeon: enough Weak openers so upgrade_two_openers always picks.
	main.rng.seed = 0x203ff450
	main._prep_next_dungeon(false)
	main._fill_delve_pools()
	var seed_ids: Array = [
		"goblin", "slime", "mouse", "bandit", "fairy", "skeleton",
		"ogre", "wizard", "harpy", "golem",
	]
	main.monster_pool.clear()
	for id in seed_ids:
		if main.monsters_by_id.has(id):
			main.monster_pool.append(id)
	_check("pool ready for seating", main.monster_pool.size() >= 6)
	if _failed:
		_done()
		return
	await main._delve_seat_dungeon(true)
	## Layout + process frames (speech must survive _place_speech) and finish the appear tween.
	main._layout_play_field()
	for i in 10:
		await process_frame
	## Appear tween is ~0.16s; wait just past it without eating the linger window.
	await create_timer(0.18, true, false, true).timeout
	for i in 4:
		await process_frame
	if main.speech_box != null:
		main.speech_box.modulate.a = 1.0
		main.speech_box.scale = Vector2.ONE
	var want: String = PLAYER_COPY.text("adventure.scarier", "The dungeon is getting more dangerous.")
	if want.strip_edges() == "":
		want = WANT
	_check("upgraded seats recorded", (main._upgraded_slices as Array).size() >= 1)
	_check("scarier line armed", str(main.get("_scarier_line")) == want)
	_check("speech box visible", main.speech_box != null and main.speech_box.visible)
	_check(
		"speech box opaque enough to read",
		main.speech_box != null and float(main.speech_box.modulate.a) >= 0.85
	)
	var shown: String = ""
	if main.speech_box != null:
		shown = str(main.speech_box.get("_text"))
	_check("speech shows locked adventure.scarier", shown == want)
	_check(
		"anchored to an upgraded monster seat",
		int(main.get("_scarier_talk_si")) >= 0
		and (main._upgraded_slices as Array).has(int(main.get("_scarier_talk_si")))
	)
	## Source contracts: hold still skips early present; purple flash stays suppressed.
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	_check(
		"early present still gated on not _phantom_hold_enter",
		src.find("if speech_box and wheel_view and not picks.is_empty() and not _phantom_hold_enter:") >= 0
	)
	var open_hold_i: int = src.find("Opening hold: no full-screen purple flash")
	var flash_i: int = src.find("_flash_screen(Color(\"3a1460\"), 0.42)", open_hold_i) if open_hold_i >= 0 else -1
	var hold_guard_i: int = src.find("if not _phantom_hold_enter:", open_hold_i) if open_hold_i >= 0 else -1
	_check(
		"purple flash still suppressed on hold",
		open_hold_i >= 0 and flash_i >= 0 and hold_guard_i >= 0 and hold_guard_i < flash_i and flash_i - hold_guard_i < 80
	)
	_check("after-seat present helper exists", src.find("func _present_scarier_after_seat()") >= 0)
	if _shot != "" and not _failed:
		await _capture(_shot)
	_done()


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = root.get_viewport().get_texture()
	if tex == null:
		_fail("shot texture")
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 64:
		_fail("shot image")
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = img.save_png(path)
	_check("wrote speech shot %s (%dx%d)" % [path, img.get_width(), img.get_height()], err == OK)


func _check(name: String, ok: bool) -> void:
	if ok:
		print("PASS %s" % name)
	else:
		_fail(name)


func _fail(name: String) -> void:
	_failed = true
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)


func _done() -> void:
	if _failed:
		print("ADVENTURE_SCARIER_SPEECH_FAIL")
		quit(1)
	else:
		print("ADVENTURE_SCARIER_SPEECH_OK")
		quit(0)
