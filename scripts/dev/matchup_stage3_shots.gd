extends SceneTree
## Stage 3 Matchup shots: Pick 2 parity, menus, explainer, close-win badge, Shift hover.
## Writes only to /opt/cursor/artifacts/ — do not commit PNGs.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_stage3_shots.gd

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

	## --- (a) Reference Pick 2 screen ---
	print("EXPECT a-pick2-ref: real Pick 2 draft with two relic slabs, names+ability readable, wooden cabin behind")
	await _shot_pick2_reference()

	## --- Matchup mode ---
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
		data._cfg = {"url": "http://127.0.0.1:9/matchup-stage3", "token": "test"}
		data._enabled = true
		data._player = "shots"
		data._anon = "shots"
		data._drop_pending()
		data._matchup_api = 1

	print("EXPECT e-top-menu: two big Items/Monsters tiles with sprites, Matchup title, Close")
	await _capture("matchup-stage3-e-top-menu")

	print("EXPECT f-item-groups: three Common/Uncommon/Rare panels with mascot sprites + counts; one saved Continue")
	## Seed a Common save so Continue + progress bar show.
	await _seed_item_common_save(mode)
	mode._show_menu_kind("item")
	for _f in 10:
		await process_frame
	await _capture("matchup-stage3-f-item-groups")

	print("EXPECT g-monster-groups: three Minion/Elite/Boss panels, Monster not Enemy, sprites")
	mode._show_menu_kind("monster")
	for _g in 10:
		await process_frame
	await _capture("matchup-stage3-g-monster-groups")

	print("EXPECT b-item-matchup: same Pick-2 style item cards, VS, prompt plate, force note readable")
	mode._start_run("item", "quick", 0, false)
	for _b in 16:
		await process_frame
	mode.test_dismiss_popup()
	for _b2 in 12:
		await process_frame
	## Prefer a known pair when possible.
	await _force_pair_if_possible(mode, "item", "shield", "net")
	await _capture("matchup-stage3-b-item-matchup")

	print("EXPECT c-long-text: longest live item ability still fits, no clip through rim")
	await _force_longest_item_pair(mode)
	await _capture("matchup-stage3-c-long-text")
	mode._leave()
	await process_frame

	print("EXPECT d-monster-matchup: richer monster plates, HP/Attack readable, Monster chrome")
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
	await _capture("matchup-stage3-d-monster-matchup")
	mode._leave()
	await process_frame

	print("EXPECT h-explainer: icon points, real matchup count, S-F motif, forced-choice playful, Continue")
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
	for _e3 in 10:
		await process_frame
	await _capture("matchup-stage3-h-explainer")
	mode.test_dismiss_popup()
	for _e4 in 8:
		await process_frame

	print("EXPECT i-shift-hover: Close win badge clear of name, teal on backdrop/outline only, crisp card art, hint 18px+")
	mode.test_set_shift_held(true)
	mode.test_set_hover(true, true)
	for _i2 in 8:
		await process_frame
	await _capture("matchup-stage3-i-shift-hover")

	if _failed:
		print("MATCHUP_STAGE3_SHOTS_FAIL")
		OS.kill(OS.get_process_id())
		quit(1)
	else:
		print("MATCHUP_STAGE3_SHOTS_OK")
		OS.kill(OS.get_process_id())
		quit(0)


func _shot_pick2_reference() -> void:
	## Drive a real Pick 2 present with two known items when possible.
	var shield: Dictionary = main.items_by_id.get("shield", {})
	var net: Dictionary = main.items_by_id.get("net", {})
	if shield.is_empty() or net.is_empty():
		## Fallback: any two live items.
		var ids: Array = main.items_by_id.keys()
		ids.sort()
		if ids.size() < 2:
			push_error("not enough items for Pick 2 reference")
			_failed = true
			return
		shield = main.items_by_id[ids[0]]
		net = main.items_by_id[ids[1]]
	var a: Dictionary = shield.duplicate(true)
	var b: Dictionary = net.duplicate(true)
	a["card_id"] = str(a.get("card_id", a.get("id", "shield")))
	b["card_id"] = str(b.get("card_id", b.get("id", "net")))
	if int(a.get("uid", 0)) == 0:
		a["uid"] = 910001
	if int(b.get("uid", 0)) == 0:
		b["uid"] = 910002
	if main.delve_draft_ui == null:
		push_error("delve_draft_ui missing")
		_failed = true
		return
	var ca: Control = main._delve_draft_card(a)
	var cb: Control = main._delve_draft_card(b)
	main.delve_draft_ui.present("Pick 2", "Matchup stage 3 reference", ca, cb, a, b)
	main.delve_draft_ui.visible = true
	main.delve_draft_ui.move_to_front()
	for _p in 16:
		await process_frame
	await _capture("matchup-stage3-a-pick2-ref")
	if main.delve_draft_ui.has_method("hide_draft"):
		main.delve_draft_ui.hide_draft()
	else:
		main.delve_draft_ui.visible = false


func _seed_item_common_save(mode) -> void:
	if _Save == null:
		return
	var ids: Array = mode._ids_for("item", 1)
	if ids.size() < 2:
		return
	var budget: int = mode._full_budget(ids.size())
	var blob: Dictionary = _Save.make_blob(
		"item",
		1,
		"shots-stage3",
		42,
		budget,
		ids,
		[{"winner": str(ids[0]), "loser": str(ids[1]), "kind": "item", "group": 1, "mode": "full", "round": 1, "ms": 10, "session": "shots-stage3"}],
		{"left": str(ids[0]), "right": str(ids[1]), "group": 1, "round": 2, "total": budget}
	)
	_Save.write_save(blob)


func _force_pair_if_possible(mode, kind: String, left_id: String, right_id: String) -> void:
	var left_c: Dictionary = mode._card(kind, left_id)
	var right_c: Dictionary = mode._card(kind, right_id)
	if left_c.is_empty() or right_c.is_empty():
		return
	mode._pair = {"left": left_id, "right": right_id, "group": 1, "round": 1, "total": 10}
	mode._kind = kind
	mode._paint_pair()
	for _x in 10:
		await process_frame


func _force_longest_item_pair(mode) -> void:
	var best_id := ""
	var best_len := -1
	for g in [1, 2, 3]:
		for c in mode._cards("item", g):
			if typeof(c) != TYPE_DICTIONARY:
				continue
			var t: String = str(c.get("text", ""))
			if t.length() > best_len:
				best_len = t.length()
				best_id = str(c.get("id", ""))
	if best_id == "":
		return
	var other := "shield"
	if best_id == other:
		other = "net"
	if mode._card("item", other).is_empty():
		var ids: Array = mode._ids_for("item", 1)
		for id in ids:
			if str(id) != best_id:
				other = str(id)
				break
	await _force_pair_if_possible(mode, "item", best_id, other)


func _capture(stem: String) -> void:
	for _f in range(6):
		await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("capture failed: %s" % stem)
		_failed = true
		return
	var path: String = "%s/%s.png" % [ARTIFACTS, stem]
	var err: Error = img.save_png(path)
	if err != OK:
		push_error("save failed %s (%s)" % [path, err])
		_failed = true
	else:
		print("WROTE ", path)


func _transport(method: String, _url: String, _headers: PackedStringArray, _body: String) -> Dictionary:
	return {"ok": true, "code": 200, "body": "{}"}
