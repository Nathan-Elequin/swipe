extends SceneTree
## Stage 1 Matchup shots: start pop-up, mid-run tracker, resume pop-up, menu progress.
## Writes only to /opt/cursor/artifacts/ — do not commit PNGs.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_stage1_shots.gd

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

	## Clear any leftover full-run saves for a clean start pop-up.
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
		data._cfg = {"url": "http://127.0.0.1:9/matchup-stage1", "token": "test"}
		data._enabled = true
		data._player = "shots"
		data._anon = "shots"
		data._drop_pending()
		data._matchup_api = 1

	## --- (a) Start pop-up ---
	## Expected: wooden panel centered; title; progress 0/N; Continue; cards dimmed underneath; Esc hint visible.
	print("EXPECT start-popup: centered wood panel, progress 0/N, Continue button, Esc: Save & quit hint, no clipped title")
	mode._show_menu_kind("item")
	await process_frame
	mode._start_run("item", "full", 1, false)
	for _k in 16:
		await process_frame
	## Keep pop-up open for the shot (cancel headless auto-continue by reopening).
	mode._show_explainer_popup()
	mode._popup_open = true
	if mode._layer_popup != null:
		mode._layer_popup.visible = true
	for _k2 in 8:
		await process_frame
	await _capture("matchup-stage1-a-start-popup")

	## --- (b) Mid-run tracker ---
	## Expected: tracker at top with bar + "N / T, X to go"; two cards + VS; Esc: Save & quit; no popup.
	print("EXPECT mid-run: top tracker bar+count, Esc: Save & quit, two cards, no explainer popup")
	mode.test_dismiss_popup()
	await process_frame
	for _p in 6:
		if mode._pair.is_empty():
			break
		mode.test_resolve_left()
		await process_frame
		await process_frame
	for _m in 10:
		await process_frame
	await _capture("matchup-stage1-b-mid-tracker")

	## Persist mid-run and leave so we can resume.
	mode._persist_run_save()
	mode._leave()
	await process_frame

	## --- (d) Menu with saved progress ---
	## Expected: Items menu lists "Full — Common: N/T, Continue" and a Start over line; Quick 10 still there.
	print("EXPECT menu-progress: Continue label with N/T, Start over line, Quick 10 present, no overlap")
	main._open_matchup_mode()
	for _n in 12:
		await process_frame
	mode = main.matchup_mode
	mode._show_menu_kind("item")
	for _n2 in 10:
		await process_frame
	await _capture("matchup-stage1-d-menu-progress")

	## --- (c) Resume pop-up ---
	## Expected: same wood panel; "Welcome back"; progress mid-run; Continue; ranking language.
	print("EXPECT resume-popup: Welcome back, mid progress bar, Continue, ranking copy, no jargon")
	mode._start_run("item", "full", 1, true)
	for _r in 12:
		await process_frame
	mode._show_explainer_popup()
	mode._popup_open = true
	if mode._layer_popup != null:
		mode._layer_popup.visible = true
	for _r2 in 8:
		await process_frame
	await _capture("matchup-stage1-c-resume-popup")

	if _failed:
		print("MATCHUP_STAGE1_SHOTS_FAIL")
		OS.kill(OS.get_process_id())
		quit(1)
	else:
		print("MATCHUP_STAGE1_SHOTS_OK")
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
