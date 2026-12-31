extends SceneTree
## Local-only checks for scripts/matchup/matchup_data.gd. Never hits the live Worker.
##   godot --headless --path . --script res://scripts/dev/matchup_data_selftest.gd

const DATA_PATH := "res://scripts/matchup/matchup_data.gd"
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")
const OK_MARK := "MATCHUP_DATA_OK"
const FAIL_MARK := "MATCHUP_DATA_FAIL"

var failures := 0
var _posts: Array = []
var _gets: Array = []
var _next_code: int = 201
var _next_body: String = "{\"ok\":true}"
var _get_code: int = 200
var _get_body: String = ""
var _sent_ok: Array = []
var _communities: Array = []


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", label)
	else:
		print("ok: ", label)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not ResourceLoader.exists(DATA_PATH):
		print(FAIL_MARK, " missing ", DATA_PATH)
		quit(1)
		return

	TELEMETRY.set_sharing(true)
	var ScriptRef: GDScript = load(DATA_PATH) as GDScript
	var data: Node = ScriptRef.new()
	data.test_transport = Callable(self, "_transport")
	data.sent.connect(func(ok: bool) -> void: _sent_ok.append(ok))
	data.community_ready.connect(func(kind: String, group: int, community: Dictionary) -> void:
		_communities.append({"kind": kind, "group": group, "community": community})
	)
	root.add_child(data)
	## setup() already ran from _ready; point at a fake URL so envelope builds look real.
	data._cfg = {"url": "http://127.0.0.1:9/matchup-test", "token": "test-token"}
	data._enabled = true
	data._player = "TEST-matchup-player"
	data._anon = "TEST-matchup-player"

	## Clear any leftover pending from a prior run.
	data._drop_pending()
	data._matchup_api = -1

	var pick_a := {
		"winner": "boot",
		"loser": "net",
		"kind": "item",
		"group": 1,
		"mode": "quick",
		"round": 1,
		"ms": 400,
		"session": "sess-1",
	}
	var pick_b := pick_a.duplicate(true)
	pick_b["round"] = 2
	pick_b["winner"] = "net"
	pick_b["loser"] = "boot"
	pick_b["close"] = true

	## --- Capability probe: never POST until GET ?view=matchups reports matchup_api ---
	_posts.clear()
	_gets.clear()
	_get_code = 200
	_get_body = "{}" ## Ambiguous empty — must NOT enable POSTs.
	data.queue_pick(pick_a)
	check(data._pick_queue.size() == 1, "picks queued")
	check(FileAccess.file_exists(data.PENDING_PATH), "unsent picks persisted")
	data.flush()
	await process_frame
	await process_frame
	check(_posts.size() == 0, "no POST when GET body lacks matchup_api")
	check(_gets.size() == 1, "capability probe GET issued")
	if _gets.size() > 0:
		var probe_url: String = str(_gets[0]["url"])
		check(probe_url.contains("view=matchups"), "probe uses view=matchups")
		check(not probe_url.contains("card_kind="), "probe is dashboard (no card filters)")
	check(int(data._matchup_api) == 0, "ambiguous {} marks Worker unsupported")
	check(data._pick_queue.size() == 1, "queue kept while unsupported")

	## Old Worker 400 {error:view} — still no POST, queue stays.
	_posts.clear()
	_gets.clear()
	data._matchup_api = -1
	_get_code = 400
	_get_body = "{\"error\":\"view\"}"
	data.flush()
	await process_frame
	await process_frame
	check(_posts.size() == 0, "no POST on old-worker view error")
	check(int(data._matchup_api) == 0, "view error marks unsupported")
	check(data._pick_queue.size() == 1, "queue kept after failed probe")

	## Confirmed capability → then POST is allowed.
	_posts.clear()
	_gets.clear()
	data._matchup_api = -1
	_get_code = 200
	_get_body = "{\"matchup_api\":true,\"total_picks\":0,\"cohorts\":[],\"boards\":[]}"
	_next_code = 500
	_next_body = "{\"error\":\"boom\"}"
	data.queue_pick(pick_b)
	check(data._pick_queue.size() == 2, "second pick queued")
	data.flush()
	await process_frame
	await process_frame
	## Probe then kick → POST (failure path requeues).
	check(_gets.size() >= 1, "probe GET before first POST")
	check(int(data._matchup_api) == 1, "matchup_api marker enables sends")
	check(_posts.size() == 1, "flush POSTed picks once after probe")
	if _posts.size() > 0:
		var body: Dictionary = _posts[0]["body"]
		check(str(body.get("kind", "")) == "matchups", "kind=matchups")
		check(str(body.get("source", "")) in ["editor", "export"], "source set")
		check(str(body.get("build", "")) != "", "build set")
		check(str(body.get("player", "")) == "TEST-matchup-player", "player set")
		check(bool(body.get("is_test", false)) == true, "editor/test marked is_test")
		var sent_picks: Array = body.get("picks", []) as Array
		check(sent_picks.size() == 2, "both picks in POST body")
		var found_close := false
		var found_plain := false
		for sp in sent_picks:
			if typeof(sp) != TYPE_DICTIONARY:
				continue
			if bool((sp as Dictionary).get("close", false)):
				found_close = true
			else:
				found_plain = true
		check(found_close, "close flag sent on pick")
		check(found_plain, "omitted close still accepted as normal pick")
		check(typeof(body.get("picks")) == TYPE_ARRAY and (body["picks"] as Array).size() == 2, "batch has both picks")
		var headers: PackedStringArray = _posts[0]["headers"]
		var auth_ok := false
		for h in headers:
			if str(h).begins_with("X-Swipe-Playtest:"):
				auth_ok = str(h).contains("test-token")
		check(auth_ok, "auth header reused")
	check(data._pick_queue.size() == 2, "failed batch requeued")
	check(FileAccess.file_exists(data.PENDING_PATH), "failed batch still persisted")
	check(_sent_ok.size() == 1 and _sent_ok[0] == false, "sent(false) on failure")

	## Restore across a new node (same pending file). setup() reloads pending once.
	var restored: Node = ScriptRef.new()
	restored.test_transport = Callable(self, "_transport")
	root.add_child(restored)
	restored._cfg = data._cfg
	restored._enabled = true
	restored._player = "TEST-matchup-player"
	check(restored._pick_queue.size() == 2, "pending picks restored")
	restored.queue_free()

	## Already capable — no re-probe needed for success path.
	_get_code = 200
	_get_body = "{\"matchup_api\":true}"
	_next_code = 201
	_next_body = "{\"ok\":true,\"stored\":2,\"is_test\":true}"
	_sent_ok.clear()
	_posts.clear()
	data._retry_wait = false
	data.flush()
	await process_frame
	await process_frame
	check(data._pick_queue.is_empty() and data._inflight_picks.is_empty(), "successful batch cleared")
	check(not FileAccess.file_exists(data.PENDING_PATH), "pending file cleared after success")
	check(_sent_ok.size() == 1 and _sent_ok[0] == true, "sent(true) on success")

	## Old-worker GitHub-shaped 201 must not clear the queue as success — and must not retry.
	data.queue_pick(pick_a)
	_next_code = 201
	_next_body = "{\"ok\":true,\"number\":99,\"html_url\":\"https://example.test/99\"}"
	_sent_ok.clear()
	_posts.clear()
	data.flush()
	await process_frame
	await process_frame
	check(_posts.size() == 1, "github-shaped ack was POSTed once")
	check(data._pick_queue.is_empty() and data._inflight_picks.is_empty(), "github-shaped ack drops without retry")
	check(_sent_ok.size() == 1 and _sent_ok[0] == false, "sent(false) on github-shaped ack")

	## Batch / queue caps.
	check(int(data.BATCH) == 40, "BATCH == 40")
	check(int(data.QUEUE_CAP) == 500, "QUEUE_CAP == 500")
	data._drop_pending()
	## Hold flush so auto-batch at BATCH does not drain while we fill past the cap.
	data._retry_wait = true
	for i in 520:
		var overflow := pick_a.duplicate(true)
		overflow["round"] = i
		data.queue_pick(overflow)
	check(data._pick_queue.size() == 500, "local queue bounded at QUEUE_CAP")
	data._retry_wait = false
	data._drop_pending()

	## Board send (capability already confirmed).
	_posts.clear()
	_sent_ok.clear()
	_next_code = 201
	_next_body = "{\"ok\":true}"
	var seeded := {"S": ["boot"], "A": [], "B": ["net"], "C": [], "D": [], "F": []}
	var final_rows := {"S": ["boot"], "A": ["net"], "B": [], "C": [], "D": [], "F": []}
	data.send_board("item", 1, "sess-board", seeded, final_rows)
	await process_frame
	await process_frame
	check(_posts.size() == 1, "board POSTed")
	check(_sent_ok.size() == 1 and _sent_ok[0] == true, "board sent(true)")
	if _posts.size() > 0:
		var b2: Dictionary = _posts[0]["body"]
		check(str(b2.get("kind", "")) == "matchup_board", "board kind")
		check(str(b2.get("card_kind", "")) == "item", "card_kind")
		check(int(b2.get("card_tier", 0)) == 1, "card_tier")
		check(str(b2.get("session", "")) == "sess-board", "session")
		check(typeof(b2.get("seeded")) == TYPE_DICTIONARY, "seeded rows")
		check(typeof(b2.get("rows")) == TYPE_DICTIONARY, "final rows")

	## Community fetch + cache + failure -> {}.
	_gets.clear()
	_communities.clear()
	_get_code = 200
	_get_body = JSON.stringify({
		"matchup_api": true,
		"kind": "item",
		"group": 1,
		"total_picks": 3,
		"cards": {"boot": {"rating": 1.2, "wins": 2, "games": 3}},
		"pairs": {"boot|net": [2, 1]},
	})
	data.fetch_community("item", 1)
	await process_frame
	await process_frame
	check(_gets.size() == 1, "community GET issued")
	if _gets.size() > 0:
		check(str(_gets[0]["url"]).contains("view=matchups"), "view=matchups")
		check(str(_gets[0]["url"]).contains("card_kind=item"), "card_kind query")
		check(str(_gets[0]["url"]).contains("card_tier=1"), "card_tier query")
	check(_communities.size() == 1, "community_ready fired")
	if _communities.size() > 0:
		check(int(_communities[0]["community"].get("total_picks", 0)) == 3, "community payload")
	var cached: Dictionary = data.cached_community("item", 1)
	check(int(cached.get("total_picks", 0)) == 3, "cached_community hit")

	_communities.clear()
	_get_code = 500
	_get_body = "nope"
	data.fetch_community("item", 1)
	await process_frame
	await process_frame
	check(_communities.size() == 1 and (_communities[0]["community"] as Dictionary).is_empty(), "failure emits {}")
	check(int(data.cached_community("item", 1).get("total_picks", 0)) == 3, "stale cache kept after failure")

	## Opt-out drops unsent work and refuses new queues.
	data.queue_pick(pick_a)
	check(data._pick_queue.size() == 1, "queued before opt-out")
	TELEMETRY.set_sharing(false)
	data.flush()
	check(data._pick_queue.is_empty(), "opt-out clears queue")
	check(not FileAccess.file_exists(data.PENDING_PATH), "opt-out clears pending file")
	var posts_before := _posts.size()
	data.queue_pick(pick_a)
	data.flush()
	await process_frame
	check(data._pick_queue.is_empty(), "opt-out ignores new picks")
	check(_posts.size() == posts_before, "opt-out sends nothing")

	## Live block: automated + no transport must not POST to cfg URL.
	TELEMETRY.set_sharing(true)
	var blocked: Node = ScriptRef.new()
	## Leave test_transport empty on purpose.
	root.add_child(blocked)
	blocked._cfg = {"url": "https://swipe-playtest-inbox.vaelequin.workers.dev", "token": "nope"}
	blocked._enabled = true
	blocked._player = "blocked"
	var live_posts := _posts.size()
	blocked.queue_pick(pick_a)
	blocked.flush()
	await process_frame
	await process_frame
	check(_posts.size() == live_posts, "automated run without fake does not hit live")
	blocked._drop_pending()
	blocked.queue_free()

	data._drop_pending()
	data.queue_free()
	TELEMETRY.set_sharing(true)
	print(OK_MARK if failures == 0 else FAIL_MARK)
	quit(0 if failures == 0 else 1)


func _transport(method: String, url: String, headers: PackedStringArray, body: String) -> Dictionary:
	## Refuse anything that looks like the real Worker.
	if url.find("workers.dev") >= 0 or url.find("vaelequin") >= 0:
		push_error("matchup_data_selftest refused live URL: " + url)
		failures += 1
		return {"code": 599, "body": "{\"error\":\"live-blocked\"}"}
	if method == "GET":
		_gets.append({"url": url, "headers": headers})
		return {"code": _get_code, "body": _get_body}
	var parsed: Variant = JSON.parse_string(body) if body != "" else {}
	_posts.append({"url": url, "headers": headers, "body": parsed if typeof(parsed) == TYPE_DICTIONARY else {}})
	return {"code": _next_code, "body": _next_body}
