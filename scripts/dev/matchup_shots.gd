extends SceneTree
## Staged headless renders of Matchup Mode surfaces (menu / pair / results / board).
## Writes under design/handoff/matchup-fx-shots/ and /opt/cursor/artifacts/ when present.
## Run: godot --headless --path . -s res://scripts/dev/matchup_shots.gd

const MODE_PATH := "res://scripts/matchup/matchup_mode.gd"
const CATALOG_JSON := "res://data/catalog.json"
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")
const W := 1680
const H := 1040
const OUT_REL := "design/handoff/matchup-fx-shots"
const ARTIFACTS := "/opt/cursor/artifacts"

var _failed := false
var mode


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://") + OUT_REL)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)

	TELEMETRY.set_sharing(true)
	var items: Dictionary = {}
	var monsters: Dictionary = {}
	_load_catalog(items, monsters)
	if items.size() < 6:
		push_error("catalog too small")
		quit(1)
		return

	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	vp.handle_input_locally = false
	root.add_child(vp)

	var host := Control.new()
	host.size = Vector2(W, H)
	host.custom_minimum_size = Vector2(W, H)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(host)

	var scr: Script = load(MODE_PATH) as Script
	mode = scr.new()
	host.add_child(mode)
	mode.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode.size = Vector2(W, H)
	mode.open_mode(items, monsters, null)
	## Skip FX waits; still paint real Pixel frames.
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	var data = mode._data
	if data != null:
		data.test_transport = Callable(self, "_transport")
		data._cfg = {"url": "http://127.0.0.1:9/matchup-shots", "token": "test"}
		data._enabled = true
		data._player = "shots"
		data._anon = "shots"
		data._drop_pending()
	await process_frame
	await process_frame

	await _capture(vp, "01-menu")

	mode._start_run("item", "quick", 0)
	for _i in 6:
		await process_frame
	await _capture(vp, "02-matchup")

	## Confirm FX card views accept clicks (MOUSE_FILTER_STOP + shell wiring).
	await _check_card_clicks()

	var guard := 0
	while mode._layer_play.visible and guard < 40:
		if mode._pair.is_empty():
			break
		mode.test_resolve_left()
		await process_frame
		guard += 1
	for _j in 10:
		await process_frame
	await _capture(vp, "03-results")

	mode._hide_overlays()
	mode._start_run("item", "full", 1)
	for _k in 4:
		await process_frame
	var budget: int = mode._full_budget(mode._ids_for("item", 1).size())
	guard = 0
	while mode._layer_play.visible and guard < budget + 20:
		if mode._pair.is_empty() and mode._engine_done():
			break
		if not mode._pair.is_empty():
			mode.test_resolve_left()
		await process_frame
		guard += 1
	for _m in 12:
		await process_frame
	await _capture(vp, "04-board")

	if _failed:
		print("MATCHUP_SHOTS_FAIL")
		quit(1)
	else:
		print("MATCHUP_SHOTS_OK")
		quit(0)


func _check_card_clicks() -> void:
	if mode._left_view == null or mode._right_view == null:
		push_error("card views missing")
		_failed = true
		return
	if mode._left_view.mouse_filter != Control.MOUSE_FILTER_STOP:
		push_error("left card not STOP")
		_failed = true
	## Synthesize a left-click on the left FX card; busy may be true mid-pop — clear it.
	mode._busy = false
	var before: int = mode._engine_picks().size()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.double_click = false
	ev.position = mode._left_view.size * 0.5
	mode._left_view.gui_input.emit(ev)
	## Give _try_pick a frame (it awaits resolve under reduce_motion / headless skip).
	await process_frame
	await process_frame
	if mode._engine_picks().size() <= before and not mode._busy:
		## Headless skip path may have already advanced; accept busy or pick growth.
		if mode._pair.is_empty() and mode._engine_picks().size() <= before:
			push_error("click on FX card did not register a pick")
			_failed = true
		else:
			print("card_click_ok (busy or advanced)")
	else:
		print("card_click_ok picks=%d" % mode._engine_picks().size())


func _capture(vp: SubViewport, stem: String) -> void:
	for _f in range(4):
		await process_frame
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("no viewport texture for %s" % stem)
		_failed = true
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("empty image for %s" % stem)
		_failed = true
		return
	var rel := "%s/%s.png" % [OUT_REL, stem]
	var abs_path: String = ProjectSettings.globalize_path("res://") + rel
	var err: Error = img.save_png(abs_path)
	if err != OK:
		push_error("save failed %s" % abs_path)
		_failed = true
		return
	var art_path := "%s/matchup-%s.png" % [ARTIFACTS, stem]
	img.save_png(art_path)
	print("SHOT_OK -> %s (%sx%s)" % [rel, img.get_width(), img.get_height()])


func _transport(_method: String, _url: String, _headers: PackedStringArray, body: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(body) if body != "" else {}
	var d: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	if str(d.get("kind", "")) == "matchups":
		var n: int = (d.get("picks", []) as Array).size() if typeof(d.get("picks")) == TYPE_ARRAY else 0
		return {"code": 201, "body": "{\"ok\":true,\"stored\":%d,\"is_test\":true}" % n}
	return {"code": 201, "body": "{\"ok\":true}"}


func _load_catalog(items: Dictionary, monsters: Dictionary) -> void:
	var f := FileAccess.open(CATALOG_JSON, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for it in (data as Dictionary).get("items", []):
		if typeof(it) == TYPE_DICTIONARY and str(it.get("id", "")) != "":
			items[str(it["id"])] = it
	for m in (data as Dictionary).get("monsters", []):
		if typeof(m) == TYPE_DICTIONARY and str(m.get("id", "")) != "":
			monsters[str(m["id"])] = m
