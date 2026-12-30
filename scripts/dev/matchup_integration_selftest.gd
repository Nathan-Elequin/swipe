extends SceneTree
## End-to-end Matchup Mode with real catalog/engine/data/results/board.
## Never hits the live Worker (fake transport). FX may still be the shell fallback.
## Run: godot --headless --path . --script res://scripts/dev/matchup_integration_selftest.gd
## Expect MATCHUP_INTEGRATION_OK.

const MODE_PATH := "res://scripts/matchup/matchup_mode.gd"
const CATALOG_JSON := "res://data/catalog.json"
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")

var failed := false
var mode
var _posts: Array = []
var _gets: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not ResourceLoader.exists(MODE_PATH):
		_fail("missing matchup_mode.gd")
		_done()
		return

	TELEMETRY.set_sharing(true)
	var items: Dictionary = {}
	var monsters: Dictionary = {}
	_load_catalog(items, monsters)
	_check("catalog has items", items.size() >= 6)
	_check("catalog has monsters", monsters.size() >= 6)

	var scr: Script = load(MODE_PATH) as Script
	mode = scr.new()
	root.add_child(mode)
	await process_frame

	mode.open_mode(items, monsters, null)
	await process_frame

	var report: Dictionary = mode.modules_report()
	_check("real catalog", bool(report.get("catalog", false)))
	_check("real engine", bool(report.get("engine", false)))
	_check("real data", bool(report.get("data", false)))
	_check("real results", bool(report.get("results", false)))
	_check("real board", bool(report.get("board", false)))
	## Real FX from cursor/matchup-fx-ce61 (Pixel art rules).
	_check("real fx", bool(report.get("fx", false)) and mode._fx != null)
	_check("fx has card_view", mode._fx.has_method("card_view"))
	_check("fx has resolve", mode._fx.has_method("resolve"))

	## Wire local-only transport before any flush.
	var data = mode._data
	_check("data BATCH is 40", data != null and int(data.BATCH) == 40)
	data.test_transport = Callable(self, "_transport")
	data._cfg = {"url": "http://127.0.0.1:9/matchup-integration", "token": "test-token"}
	data._enabled = true
	data._player = "integration-test"
	data._anon = "integration-test"
	data._drop_pending()

	## --- Quick 10 through results ---
	_posts.clear()
	mode._start_run("item", "quick", 0)
	await process_frame
	_check("quick play layer", mode._layer_play.visible)
	var guard := 0
	while mode._layer_play.visible and guard < 40:
		if mode._pair.is_empty():
			break
		mode.test_resolve_left()
		await process_frame
		guard += 1
	_check("quick finished rounds", guard >= 10 or mode._engine_picks().size() >= 10)
	## Allow finish → results.
	for _i in 8:
		await process_frame
	_check("quick opens results", mode._results != null and mode._results.visible)
	_check("quick picks queued or flushed", data._pick_queue.size() + _posts.size() >= 1)
	data.flush()
	await process_frame
	await process_frame
	_check("quick POST kind=matchups", _posts.size() >= 1 and str(_posts[0]["body"].get("kind", "")) == "matchups")
	if _posts.size() >= 1:
		var picks: Array = _posts[0]["body"].get("picks", [])
		_check("quick batch ≤ 40", picks.size() <= 40)
		_check("quick batch has picks", picks.size() >= 1)
		if picks.size() >= 1:
			var p0: Dictionary = picks[0]
			_check("pick has winner/loser/kind/group/mode/session",
				p0.has("winner") and p0.has("loser") and p0.has("kind") and p0.has("group") \
				and p0.has("mode") and p0.has("session") and p0.has("round"))

	## --- Full run through board ---
	_posts.clear()
	data._drop_pending()
	mode._hide_overlays()
	var group1_ids: Array = mode._ids_for("item", 1)
	_check("group 1 has enough cards", group1_ids.size() >= 2)
	mode._start_run("item", "full", 1)
	await process_frame
	mode.test_dismiss_popup()
	await process_frame
	var budget: int = mode._full_budget(group1_ids.size())
	_check("full budget > 0", budget > 0)
	guard = 0
	while mode._layer_play.visible and guard < budget + 20:
		if mode._pair.is_empty() and mode._engine_done():
			break
		if mode._popup_open:
			mode.test_dismiss_popup()
		if not mode._pair.is_empty():
			mode.test_resolve_left()
		await process_frame
		guard += 1
	for _j in 10:
		await process_frame
	_check("full opens board", mode._board != null and mode._board.visible)
	var rows: Dictionary = mode._board.current_rows()
	_check("board has S..F", rows.has("S") and rows.has("F"))
	## Finish → send_board (debounced + finish).
	mode._on_board_finished(rows)
	await process_frame
	await process_frame
	data.flush()
	await process_frame
	await process_frame
	var board_posts := 0
	for post in _posts:
		if str(post["body"].get("kind", "")) == "matchup_board":
			board_posts += 1
			_check("board card_kind", str(post["body"].get("card_kind", "")) == "item")
			_check("board card_tier", int(post["body"].get("card_tier", 0)) == 1)
			_check("board has seeded+rows", post["body"].has("seeded") and post["body"].has("rows"))
	_check("board POST happened", board_posts >= 1)

	## Esc leave is safe.
	mode._leave()
	_check("closed hidden", mode.visible == false)

	data._drop_pending()
	TELEMETRY.set_sharing(true)
	_done()


func _transport(method: String, url: String, headers: PackedStringArray, body: String) -> Dictionary:
	if url.find("workers.dev") >= 0 or url.find("vaelequin") >= 0:
		_fail("refused live URL: " + url)
		return {"code": 599, "body": "{\"error\":\"live-blocked\"}"}
	if method == "GET":
		_gets.append({"url": url})
		## Capability probe (dashboard) and community GETs both need the marker.
		if url.find("card_kind=") < 0:
			return {"code": 200, "body": "{\"matchup_api\":true,\"total_picks\":0,\"cohorts\":[],\"boards\":[]}"}
		return {"code": 200, "body": "{\"matchup_api\":true}"}
	var parsed: Variant = JSON.parse_string(body) if body != "" else {}
	var d: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	_posts.append({"url": url, "headers": headers, "body": d})
	if str(d.get("kind", "")) == "matchups":
		var n: int = 0
		if typeof(d.get("picks")) == TYPE_ARRAY:
			n = (d["picks"] as Array).size()
		return {"code": 201, "body": "{\"ok\":true,\"stored\":%d,\"is_test\":true}" % n}
	if str(d.get("kind", "")) == "matchup_board":
		return {"code": 201, "body": "{\"ok\":true}"}
	## Unknown kinds: mimic reserved rejection (no GitHub).
	return {"code": 400, "body": "{\"error\":\"kind\"}"}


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


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL "), what)
	if not ok:
		failed = true


func _fail(what: String) -> void:
	print("FAIL ", what)
	failed = true


func _done() -> void:
	if failed:
		print("MATCHUP_INTEGRATION_FAIL")
		quit(1)
	else:
		print("MATCHUP_INTEGRATION_OK")
		quit(0)
