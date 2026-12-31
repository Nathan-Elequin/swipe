extends SceneTree
## Stage 2 Matchup shots: Close-win hint, Shift hover tag, monster + Shift, explainer note.
## Writes only to /opt/cursor/artifacts/ — do not commit PNGs.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_stage2_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SAVE_PATH := "res://scripts/matchup/matchup_save.gd"
const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)

var lib
var main
var _failed := false
var _Save = null


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_Save = load(SAVE_PATH)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false

	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._playtest_boot = false

	for _i in 45:
		await process_frame

	if _Save != null:
		for g in [1, 2, 3]:
			_Save.clear("item", g)
			_Save.clear("monster", g)

	main._open_matchup_mode()
	for _j in 20:
		await process_frame
	var mode = main.matchup_mode
	if mode == null or not mode.visible:
		push_error("matchup mode did not open")
		quit(1)
		return
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	var data = mode._data
	if data != null:
		data.test_transport = Callable(self, "_transport")
		data._cfg = {"url": "http://127.0.0.1:9/matchup-stage2", "token": "test"}
		data._enabled = true
		data._player = "shots"
		data._anon = "shots"
		data._drop_pending()
		data._matchup_api = 1

	print("EXPECT a-normal-hint: two cards, Shift hint panel lit-idle, Esc button clear, force-note under prompt, no teal veil")
	mode._show_menu_kind("item")
	await process_frame
	mode._start_run("item", "quick", 0, false)
	for _k in 16:
		await process_frame
	mode.test_dismiss_popup()
	for _k2 in 12:
		await process_frame
	mode.test_set_shift_held(false)
	await process_frame
	await _capture("matchup-stage2-a-normal-hint")

	print("EXPECT b-shift-hover: teal veil, Close win tag on left card, hint lit, soft card tint")
	mode.test_set_shift_held(true)
	mode.test_set_hover(true, true)
	for _b in 8:
		await process_frame
	await _capture("matchup-stage2-b-shift-hover")
	mode.test_set_shift_held(false)
	mode.test_set_hover(true, false)
	mode._leave()
	await process_frame

	print("EXPECT c-monster-shift: monster cards, teal veil, lit hint, Monster not Enemy, force-note visible")
	main._open_matchup_mode()
	for _n in 12:
		await process_frame
	mode = main.matchup_mode
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	mode._show_menu_kind("monster")
	await process_frame
	mode._start_run("monster", "quick", 0, false)
	for _m in 16:
		await process_frame
	mode.test_dismiss_popup()
	for _m2 in 12:
		await process_frame
	mode.test_set_shift_held(true)
	mode.test_set_hover(false, true)
	for _m3 in 8:
		await process_frame
	await _capture("matchup-stage2-c-monster-shift")
	mode.test_set_shift_held(false)
	mode._leave()
	await process_frame

	print("EXPECT d-explainer: wood panel, forced-choice + Shift Close win copy, ranking word, Continue fits on screen")
	main._open_matchup_mode()
	for _e in 12:
		await process_frame
	mode = main.matchup_mode
	mode._show_menu_kind("item")
	await process_frame
	mode._start_run("item", "full", 1, false)
	for _e2 in 16:
		await process_frame
	mode._show_explainer_popup()
	mode._popup_open = true
	if mode._layer_popup != null:
		mode._layer_popup.visible = true
	for _e3 in 8:
		await process_frame
	await _capture("matchup-stage2-d-explainer")

	if _failed:
		print("MATCHUP_STAGE2_SHOTS_FAIL")
		OS.kill(OS.get_process_id())
		quit(1)
	else:
		print("MATCHUP_STAGE2_SHOTS_OK")
		OS.kill(OS.get_process_id())
		quit(0)


func _capture(stem: String) -> void:
	for _f in range(6):
		await process_frame
	var tex: ViewportTexture = root.get_viewport().get_texture()
	if tex == null:
		push_error("no viewport texture for %s" % stem)
		_failed = true
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("empty image for %s" % stem)
		_failed = true
		return
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	var err: Error = img.save_png(path)
	if err != OK:
		push_error("save failed %s" % path)
		_failed = true
		return
	print("SHOT_OK -> %s (%sx%s)" % [path, img.get_width(), img.get_height()])


func _transport(method: String, url: String, _headers: PackedStringArray, body: String) -> Dictionary:
	if method == "GET":
		if url.find("card_kind=") < 0:
			return {"code": 200, "body": "{\"matchup_api\":true,\"total_picks\":0,\"cohorts\":[],\"boards\":[]}"}
		return {"code": 200, "body": "{\"matchup_api\":true}"}
	var parsed: Variant = JSON.parse_string(body) if body != "" else {}
	var d: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	if str(d.get("kind", "")) == "matchups":
		var n: int = (d.get("picks", []) as Array).size() if typeof(d.get("picks")) == TYPE_ARRAY else 0
		return {"code": 201, "body": "{\"ok\":true,\"stored\":%d,\"is_test\":true}" % n}
	return {"code": 201, "body": "{\"ok\":true}"}
