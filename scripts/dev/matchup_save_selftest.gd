extends SceneTree
## Full-run save/resume: persist, resume after recreate, no duplicate sends, corrupt discard, Esc.
## Run: godot --headless --path . --script res://scripts/dev/matchup_save_selftest.gd
## Expect MATCHUP_SAVE_OK.

const MODE_PATH := "res://scripts/matchup/matchup_mode.gd"
const SAVE_PATH := "res://scripts/matchup/matchup_save.gd"
const ENG_PATH := "res://scripts/matchup/matchup_engine.gd"
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")

var failed := false
var _posts: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	TELEMETRY.set_sharing(true)
	var Save = load(SAVE_PATH)
	var Eng = load(ENG_PATH)
	_check("save script loads", Save != null)
	_check("engine script loads", Eng != null)

	## Isolate saves under a temp user path when possible.
	Save.clear("item", 1)
	Save.clear("item", 2)

	## --- Corrupt save is discarded ---
	var bad_path: String = Save.path_for("item", 2)
	var bf := FileAccess.open(bad_path, FileAccess.WRITE)
	if bf:
		bf.store_string("{not-json")
		bf.close()
	var corrupt: Dictionary = Save.load_save("item", 2)
	_check("corrupt save discarded", corrupt.is_empty())
	_check("corrupt file cleared", not FileAccess.file_exists(bad_path))

	## --- Engine resume round-trip ---
	var ids: Array = []
	for i in range(8):
		ids.append("c%d" % i)
	var eng = Eng.new()
	eng.start_full("item", 1, ids, {}, 4242)
	var seed: int = int(eng.seed_value())
	var session: String = str(eng.session())
	var picks: Array = []
	for _i in 3:
		var pair: Dictionary = eng.next_pair()
		_check("pair while seeding", not pair.is_empty())
		var rec: Dictionary = eng.record(str(pair.get("left", "")), 11)
		rec["close"] = true ## future field must survive
		picks.append(rec)
		## Keep whole dict on the engine list for the save blob.
		eng._picks[eng._picks.size() - 1] = rec
	var pending: Dictionary = eng.next_pair()
	_check("pending after 3 picks", not pending.is_empty())
	var budget: int = int(eng.total())

	var blob: Dictionary = Save.make_blob("item", 1, session, seed, budget, ids, picks, pending)
	_check("write save", Save.write_save(blob))
	var loaded: Dictionary = Save.load_save("item", 1)
	_check("load save", not loaded.is_empty())
	_check("saved close flag", bool((loaded["picks"][0] as Dictionary).get("close", false)))

	var eng2 = Eng.new()
	var ok: bool = eng2.resume_full(
		"item", 1, ids, {}, seed, session, loaded["picks"], loaded["pending"]
	)
	_check("resume_full ok", ok)
	_check("resume same session", eng2.session() == session)
	_check("resume same completed", eng2.completed() == 3)
	var pend2: Dictionary = eng2.pending_pair()
	_check("resume same left", str(pend2.get("left", "")) == str(pending.get("left", "")))
	_check("resume same right", str(pend2.get("right", "")) == str(pending.get("right", "")))
	_check("close field kept on picks", bool((eng2.picks()[0] as Dictionary).get("close", false)))

	## Catalog change invalidates.
	var drifted: Array = ids.duplicate()
	drifted.append("extra")
	_check("ids_match false on drift", not Save.ids_match(loaded, drifted))

	## --- Mode shell: save, recreate, resume, no duplicate queue ---
	var ModeScr: Script = load(MODE_PATH) as Script
	var items := {
		"net": {"id": "net", "name": "Net", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"shield": {"id": "shield", "name": "Shield", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"boot": {"id": "boot", "name": "Boot", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"torch": {"id": "torch", "name": "Torch", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"rope": {"id": "rope", "name": "Rope", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"coin": {"id": "coin", "name": "Coin", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
	}
	var mons := {
		"goblin": {"id": "goblin", "name": "Goblin", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 2, "atk_base": 1},
		"bandit": {"id": "bandit", "name": "Bandit", "ability": "x", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 3, "atk_base": 2},
	}
	Save.clear("item", 1)

	var mode = ModeScr.new()
	root.add_child(mode)
	await process_frame
	mode.open_mode(items, mons, null)
	await process_frame
	var data = mode._data
	if data != null:
		data.test_transport = Callable(self, "_transport")
		data._cfg = {"url": "http://127.0.0.1:9/matchup-save", "token": "t"}
		data._enabled = true
		data._player = "save-test"
		data._anon = "save-test"
		data._drop_pending()
		data._matchup_api = 1

	mode._start_run("item", "full", 1, false)
	await process_frame
	await process_frame
	mode.test_dismiss_popup()
	await process_frame
	_check("full play up", mode._layer_play.visible)
	_check("pair offered", not mode._pair.is_empty())
	var first_left: String = str(mode._pair.get("left", ""))
	var first_right: String = str(mode._pair.get("right", ""))
	var session_a: String = mode._engine_session()

	mode.test_resolve_left()
	await process_frame
	mode.test_resolve_left()
	await process_frame
	var queued_n: int = 0
	if data != null:
		queued_n = data._pick_queue.size()
	_check("queued picks after two", queued_n >= 2)
	var mid_left: String = str(mode._pair.get("left", ""))
	var mid_right: String = str(mode._pair.get("right", ""))
	_check("save exists mid-run", Save.has_save("item", 1))

	## Esc saves and leaves.
	var left_flag := [false]
	mode.closed.connect(func() -> void: left_flag[0] = true)
	mode._handle_escape()
	await process_frame
	await process_frame
	_check("esc closed mode", left_flag[0] == true or mode.visible == false)
	_check("save still present after esc", Save.has_save("item", 1))

	## Recreate mode and resume — must not re-queue old picks.
	mode.queue_free()
	await process_frame
	var mode2 = ModeScr.new()
	root.add_child(mode2)
	await process_frame
	mode2.open_mode(items, mons, null)
	await process_frame
	var data2 = mode2._data
	if data2 != null:
		data2.test_transport = Callable(self, "_transport")
		data2._cfg = {"url": "http://127.0.0.1:9/matchup-save", "token": "t"}
		data2._enabled = true
		data2._player = "save-test"
		data2._anon = "save-test"
		data2._drop_pending()
		data2._matchup_api = 1
	var before_queue: int = 0
	mode2._start_run("item", "full", 1, true)
	await process_frame
	await process_frame
	mode2.test_dismiss_popup()
	await process_frame
	_check("resumed play layer", mode2._layer_play.visible)
	_check("resumed same session", mode2._engine_session() == session_a)
	_check("resumed same pair left", str(mode2._pair.get("left", "")) == mid_left)
	_check("resumed same pair right", str(mode2._pair.get("right", "")) == mid_right)
	_check("resume did not requeue old picks", data2 == null or data2._pick_queue.size() == before_queue)
	_check("engine completed is 2", mode2._engine != null and int(mode2._engine.completed()) == 2)

	## Menu shows continue label.
	mode2._leave()
	await process_frame
	mode2.open_mode(items, mons, null)
	await process_frame
	mode2._show_menu_kind("item")
	await process_frame
	var found_continue := false
	var stack: Array = mode2._menu_body.get_children()
	while not stack.is_empty():
		var n = stack.pop_back()
		if n is Button and str((n as Button).text).find("Continue") >= 0:
			found_continue = true
			break
		if n is Node:
			for ch in (n as Node).get_children():
				stack.append(ch)
	_check("menu shows Continue", found_continue)

	## Esc while board open must be consumed (no pause leak) — smoke via _input.
	Save.clear("item", 1)
	mode2._start_run("item", "full", 1, false)
	await process_frame
	mode2.test_dismiss_popup()
	var guard := 0
	while mode2._layer_play.visible and guard < 40:
		if mode2._pair.is_empty() and mode2._engine_done():
			break
		if not mode2._pair.is_empty():
			mode2.test_resolve_left()
		await process_frame
		guard += 1
	for _j in 10:
		await process_frame
	_check("board opened after full", mode2._board_open or (mode2._board != null and mode2._board.visible))
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	mode2._input(esc)
	await process_frame
	_check("esc from board leaves board", mode2._board_open == false)
	_check("tree not paused after board esc", paused == false)

	## Finished run clears save.
	Save.clear("item", 1)
	_check("clear works", not Save.has_save("item", 1))

	## No "tier" / "Enemy" in explainer.
	var copy: String = mode2._explainer_copy(false)
	_check("explainer has no tier", copy.to_lower().find("tier") < 0)
	_check("explainer has no Enemy", copy.find("Enemy") < 0)
	_check("explainer mentions ranking", copy.to_lower().find("ranking") >= 0)
	_check("explainer mentions Close win", copy.find("Close win") >= 0)
	_check("explainer mentions Shift", copy.find("Shift") >= 0)

	Save.clear("item", 1)
	Save.clear("item", 2)
	_done()


func _transport(method: String, url: String, _headers: PackedStringArray, body: String) -> Dictionary:
	if method == "GET":
		return {"code": 200, "body": JSON.stringify({"matchup_api": true, "cards": {}, "total_picks": 0})}
	var parsed: Variant = JSON.parse_string(body)
	_posts.append({"url": url, "body": parsed if typeof(parsed) == TYPE_DICTIONARY else {}})
	if typeof(parsed) == TYPE_DICTIONARY and str((parsed as Dictionary).get("kind", "")) == "matchups":
		return {"code": 200, "body": JSON.stringify({"ok": true, "stored": ((parsed as Dictionary).get("picks", []) as Array).size()})}
	return {"code": 200, "body": JSON.stringify({"ok": true})}


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL "), what)
	if not ok:
		failed = true


func _done() -> void:
	if failed:
		print("MATCHUP_SAVE_FAIL")
		quit(1)
	else:
		print("MATCHUP_SAVE_OK")
		quit(0)
