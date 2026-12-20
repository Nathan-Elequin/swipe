extends SceneTree
## Capture Direction A intro / road / arrive / welcome title shots at 1680×1040.
## Run: godot --headless --path . --script res://scripts/dev/intro_art_a_shots.gd

const OUT := "res://playtest/repot/outbox/REQ-20261220-intro-art-A/shots"
const VIEW := Vector2i(1680, 1040)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEW)
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_ps == null:
		push_error("main.tscn missing")
		quit(1)
		return
	var main = main_ps.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	## Dismiss playtest hub / intro chrome so cabin shots are clean.
	if main.get("playtest_hub") != null and main.playtest_hub:
		main.playtest_hub.visible = false
	if main.get("playtest_intro") != null and main.playtest_intro:
		main.playtest_intro.visible = false
	var cabin = main.get("home_cabin")
	if cabin == null:
		push_error("home_cabin missing")
		quit(1)
		return
	cabin.visible = true
	cabin.intro_seen = false
	cabin.nib_first_done = true
	get_root().get_tree().paused = false

	## --- Intro p1 / p2 ---
	cabin.play_intro(false)
	var started: bool = false
	for _i in 90:
		await process_frame
		if cabin._cutscene != null and cabin._cutscene.is_playing():
			started = true
			break
	if not started:
		push_error("intro did not start")
		quit(1)
		return
	await _wait(0.35)
	_finish_line(cabin._cutscene)
	cabin._cutscene.set_held(true)
	await _wait(0.15)
	await _shot("01-intro-p1.png")
	cabin._cutscene.set_held(false)
	cabin._cutscene._show_panel(1, true)
	cabin._cutscene._start_line()
	_finish_line(cabin._cutscene)
	## Advance to Nib line on p2 when present.
	if cabin._cutscene._panels.size() > 1:
		var lines: Array = cabin._cutscene._panels[1].get("lines", [])
		if lines.size() > 1:
			cabin._cutscene._line_i = 1
			cabin._cutscene._start_line()
			_finish_line(cabin._cutscene)
	cabin._cutscene.set_held(true)
	await _wait(0.15)
	await _shot("02-intro-p2.png")
	cabin._cutscene.abort()
	if cabin.has_method("stop_story"):
		cabin.stop_story()
	await process_frame

	## --- Road approach / ambush / choice ---
	if cabin._road_frame == null:
		push_error("road_frame missing")
		quit(1)
		return
	var rf = cabin._road_frame
	cabin.visible = true
	rf.visible = true
	rf.mouse_filter = Control.MOUSE_FILTER_STOP
	if rf._black:
		rf._black.modulate.a = 1.0
	if rf._frame:
		rf._frame.visible = true
	if rf._panel:
		rf._panel.visible = true
	if rf._bar:
		rf._bar.visible = true
	rf._set_overlay_ui(false)
	rf._show_approach()
	rf._set_caption("road.caption.A1.1")
	await _wait(0.2)
	await _shot("03-road-approach.png")
	rf._panel.texture = preload("res://scripts/cabin/cabin_kit.gd").load_tex("cutscenes/intro_ambush.png")
	rf._set_sprite_overlay("")
	rf._set_caption("road.caption.A2.1")
	await _wait(0.2)
	await _shot("04-road-ambush.png")
	## Match live _ask_overlay: hide caption bar while Yes/Skip is up.
	rf._set_caption("")
	if rf._bar:
		rf._bar.visible = false
	rf._title.text = preload("res://scripts/player_copy.gd").text("road.overlay.title", "Go through the tutorial with Nib?")
	rf._yes.text = preload("res://scripts/player_copy.gd").text("road.overlay.yes", "Yes")
	rf._no.text = preload("res://scripts/player_copy.gd").text("road.overlay.no", "Skip")
	rf._set_overlay_ui(true)
	rf._layout()
	if rf._bar:
		rf._bar.visible = false
	await _wait(0.25)
	await _shot("05-road-choice.png")
	if rf.has_method("abort"):
		rf.abort()
	await process_frame

	## --- Arrive splash ---
	cabin.play_arrive_splash()
	for _j in 120:
		await process_frame
		if cabin._cutscene != null and cabin._cutscene.is_playing():
			break
	await _wait(0.35)
	if cabin._cutscene:
		_finish_line(cabin._cutscene)
		cabin._cutscene.set_held(true)
	await _wait(0.15)
	await _shot("06-arrive.png")
	if cabin._cutscene and cabin._cutscene.is_playing():
		cabin._cutscene.abort()
	cabin.set_arrive_splash_exterior(false)
	await process_frame

	## --- Welcome title preview ---
	if main.playtest_intro == null:
		push_error("playtest_intro missing")
		quit(1)
		return
	var intro = main.playtest_intro
	intro.open_intro()
	while intro.step < 3 and intro.visible:
		intro.call("_advance")
		await process_frame
	await process_frame
	await process_frame
	await _wait(0.25)
	await _shot("07-welcome-title.png")
	intro.close_intro()

	print("INTRO_ART_A_SHOTS_OK")
	quit(0)


func _finish_line(cut) -> void:
	if cut == null:
		return
	cut._shown = str(cut._full).length()
	cut._typing = false
	if cut._caption:
		cut._caption.visible_characters = -1
		cut._caption.text = cut._full
	if cut._next:
		cut._next.visible = true
	if cut.has_method("_layout_dialog"):
		cut._layout_dialog()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % name)
		return
	if img.get_size() != VIEW:
		## Soft note — stretch mode may letterbox; still save.
		print("WARN %s size %s" % [name, str(img.get_size())])
	var path := "%s/%s" % [OUT, name]
	var err := img.save_png(path)
	print("SHOT %s err=%s" % [path, err])
