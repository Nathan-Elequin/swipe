extends Node
## Matchup Mode data client: queue picks, send boards, fetch community tallies.
## Same Worker URL / auth header / source+build+is_test conventions as ranks + telemetry.
## Never blocks gameplay. Opt-out via Play data (playtest_telemetry.sharing_on).
## Editor / headless-test runs mark is_test. Persist unsent work and retry.

signal community_ready(kind: String, group: int, community: Dictionary)
signal sent(ok: bool)

const CFG_PATH := "res://data/playtest-inbox.json"
const ANON_PATH := "user://playtest_anon.json"
const PENDING_PATH := "user://matchup_pending.json"
const WEB_PENDING_PREFIX := "swipe_mu_pending:"
const FLUSH_SEC := 12.0
## Must stay ≤ tools/playtest-inbox/matchups.js PICK_BATCH_MAX (40).
const BATCH := 40
const QUEUE_CAP := 500

## Injected by selftests. When set, every HTTP call goes through this instead of the network.
## Signature: (method:String, url:String, headers:PackedStringArray, body:String) -> Dictionary
## Return { "code": int, "body": String }. Must not hit the live Worker.
var test_transport: Callable = Callable()

var _http: HTTPRequest
var _cfg: Dictionary = {}
var _enabled: bool = false
var _anon: String = ""
var _player: String = ""
var _pick_queue: Array = []
var _inflight_picks: Array = []
var _board_queue: Array = []
var _inflight_board: Dictionary = {}
var _community_jobs: Array = []
var _inflight_community: Dictionary = {}
var _cache: Dictionary = {}
var _busy: bool = false
var _retry_wait: bool = false
var _flush_left: float = FLUSH_SEC
var _job: String = "" ## "picks" | "board" | "community" | "probe"
## -1 unknown, 0 deployed Worker lacks matchups, 1 confirmed (matchup_api marker).
## Never POST / beacon matchups until this is 1 — older Workers treat unknown kinds as feedback.
var _matchup_api: int = -1
var _inflight_generation: int = 0
static var _generation: int = 0

const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")


func _ready() -> void:
	setup()


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 12.0
		add_child(_http)
		_http.request_completed.connect(_on_done)
	_load_cfg()
	_enabled = (
		str(_cfg.get("url", "")).strip_edges() != ""
		and not TELEMETRY.automated()
	) or not test_transport.is_null()
	_anon = _load_anon()
	_player = _anon
	if TELEMETRY.sharing_on():
		_restore_pending()
	else:
		_clear_saved_pending()
	_hook_web_beacon()


func queue_pick(pick: Dictionary) -> void:
	if not _sharing():
		return
	if pick.is_empty():
		return
	_pick_queue.append(pick.duplicate(true))
	_trim_picks()
	_save_pending()
	if _pick_queue.size() >= BATCH and not _retry_wait:
		flush()


func flush() -> void:
	if not _sharing():
		_drop_pending()
		return
	if not _can_send() or _busy:
		return
	## Keep the local queue; never POST until the deployed Worker advertises matchups.
	if not _pick_queue.is_empty() or not _board_queue.is_empty():
		if not _matchup_api_ready():
			_start_capability_probe()
			return
	if not _pick_queue.is_empty():
		_start_picks_flush()
		return
	if not _board_queue.is_empty():
		_start_board_send()


func send_board(kind: String, group: int, session: String, seeded: Dictionary, final: Dictionary) -> void:
	if not _sharing():
		sent.emit(false)
		return
	var row := {
		"kind": "matchup_board",
		"card_kind": str(kind),
		"card_tier": int(group),
		"session": str(session),
		"seeded": seeded.duplicate(true) if typeof(seeded) == TYPE_DICTIONARY else {},
		"rows": final.duplicate(true) if typeof(final) == TYPE_DICTIONARY else {},
	}
	_board_queue.append(row)
	_save_pending()
	if not _busy and not _retry_wait:
		flush()


func fetch_community(kind: String, group: int) -> void:
	var k := str(kind)
	var g := int(group)
	_community_jobs.append({"kind": k, "group": g})
	if _busy:
		return
	_start_community_fetch()


func cached_community(kind: String, group: int) -> Dictionary:
	var key := _cache_key(str(kind), int(group))
	var hit: Variant = _cache.get(key, {})
	if typeof(hit) == TYPE_DICTIONARY:
		return (hit as Dictionary).duplicate(true)
	return {}


func _sharing() -> bool:
	return TELEMETRY.sharing_on()


func _can_send() -> bool:
	if not test_transport.is_null():
		return true
	return _enabled and str(_cfg.get("url", "")).strip_edges() != ""


func _matchup_api_ready() -> bool:
	return _matchup_api == 1


func _probe_url() -> String:
	var base: String = str(_cfg.get("url", "")).strip_edges()
	if base == "":
		return ""
	var sep := "&" if base.find("?") >= 0 else "?"
	## Dashboard GET (no card filters) — old Workers answer {error:"view"} / 400.
	return "%s%sview=matchups" % [base, sep]


func _start_capability_probe() -> void:
	if _busy or _matchup_api_ready():
		return
	if not _can_send():
		return
	var url := _probe_url()
	if url == "" and test_transport.is_null():
		_matchup_api = 0
		_sync_web_api_flag()
		return
	_busy = true
	_job = "probe"
	_dispatch_get(url)


func _note_matchup_api(payload: Dictionary) -> void:
	if bool(payload.get("matchup_api", false)):
		_matchup_api = 1
		_sync_web_api_flag()


func _sync_web_api_flag() -> void:
	if not _web():
		return
	var flag := "true" if _matchup_api_ready() else "false"
	JavaScriptBridge.eval("(function(){window._swipeMuApi=%s;})();" % flag, true)


func _envelope() -> Dictionary:
	return {
		"source": "editor" if OS.has_feature("editor") else "export",
		"build": _build_text(),
		"player": _player,
		"is_test": OS.has_feature("editor") or TELEMETRY.automated() or not test_transport.is_null(),
		"when": Time.get_datetime_string_from_system(true, true),
	}


func _build_text() -> String:
	return "%s %s, build %s" % [OS.get_name(), Engine.get_architecture_name(), BuildStamp.cached_text()]


func _cache_key(kind: String, group: int) -> String:
	return "%s|%d" % [kind, group]


func _trim_picks() -> void:
	if _pick_queue.size() > QUEUE_CAP:
		_pick_queue = _pick_queue.slice(_pick_queue.size() - QUEUE_CAP)


func _drop_pending() -> void:
	_pick_queue.clear()
	_inflight_picks.clear()
	_board_queue.clear()
	_inflight_board = {}
	_inflight_community = {}
	## Drop cancels local work; any in-flight HTTP is ignored via generation / sharing checks.
	_busy = false
	_job = ""
	_clear_saved_pending()


func _start_picks_flush() -> void:
	if _pick_queue.is_empty() or _busy or not _matchup_api_ready():
		return
	var batch: Array = _pick_queue.slice(0, mini(BATCH, _pick_queue.size()))
	_pick_queue = _pick_queue.slice(batch.size())
	_inflight_picks = batch
	_inflight_generation = _generation
	_busy = true
	_job = "picks"
	var payload := _envelope()
	payload["kind"] = "matchups"
	payload["picks"] = batch
	_dispatch_post(JSON.stringify(payload))


func _start_board_send() -> void:
	if _board_queue.is_empty() or _busy or not _matchup_api_ready():
		return
	var row: Dictionary = _board_queue.pop_front()
	_inflight_board = row
	_inflight_generation = _generation
	_busy = true
	_job = "board"
	var payload := _envelope()
	for k in row.keys():
		payload[k] = row[k]
	_dispatch_post(JSON.stringify(payload))


func _start_community_fetch() -> void:
	if _community_jobs.is_empty() or _busy:
		return
	## Prefer draining picks/boards first so community never starves sends.
	if not _pick_queue.is_empty() or not _board_queue.is_empty():
		if not _matchup_api_ready():
			## Unknown only — failed probes retry on the flush timer, not in a GET loop.
			if _matchup_api < 0:
				_start_capability_probe()
			return
		if not _pick_queue.is_empty():
			_start_picks_flush()
			return
		if not _board_queue.is_empty():
			_start_board_send()
			return
	var job: Dictionary = _community_jobs.pop_front()
	_inflight_community = job
	_busy = true
	_job = "community"
	var url := _community_url(str(job.get("kind", "")), int(job.get("group", 0)))
	_dispatch_get(url)


func _community_url(kind: String, group: int) -> String:
	var base: String = str(_cfg.get("url", "")).strip_edges()
	if base == "":
		return ""
	var sep := "&" if base.find("?") >= 0 else "?"
	return "%s%sview=matchups&card_kind=%s&card_tier=%d" % [
		base,
		sep,
		kind.uri_encode(),
		group,
	]


func _headers() -> PackedStringArray:
	var token: String = str(_cfg.get("token", "")).strip_edges()
	return PackedStringArray([
		"Content-Type: application/json",
		"X-Swipe-Playtest: %s" % token,
		"User-Agent: Mozilla/5.0 (SwipePlaytest)",
	])


func _live_blocked() -> bool:
	## Headless / scripted runs never talk to the real Worker unless a local fake is injected.
	return TELEMETRY.automated() and test_transport.is_null()


func _dispatch_post(body: String) -> void:
	var url: String = str(_cfg.get("url", "")).strip_edges()
	if not test_transport.is_null():
		call_deferred("_fake_done", "POST", url, _headers(), body)
		return
	if url == "" or _live_blocked():
		_fail_inflight()
		return
	var err: Error = _http.request(url, _headers(), HTTPClient.METHOD_POST, body)
	if err != OK:
		_fail_inflight()


func _dispatch_get(url: String) -> void:
	if not test_transport.is_null():
		call_deferred("_fake_done", "GET", url, _headers(), "")
		return
	if url == "" or _live_blocked():
		if _job == "probe":
			_finish_probe(false)
		else:
			_finish_community({})
		return
	var err: Error = _http.request(url, _headers(), HTTPClient.METHOD_GET)
	if err != OK:
		if _job == "probe":
			_finish_probe(false)
		else:
			_finish_community({})


func _fake_done(method: String, url: String, headers: PackedStringArray, body: String) -> void:
	var result: Variant = test_transport.call(method, url, headers, body)
	var code := 500
	var raw := PackedByteArray()
	if typeof(result) == TYPE_DICTIONARY:
		code = int((result as Dictionary).get("code", 500))
		raw = str((result as Dictionary).get("body", "")).to_utf8_buffer()
	_on_done(HTTPRequest.RESULT_SUCCESS, code, PackedStringArray(), raw)


func _fail_inflight() -> void:
	_busy = false
	if _job == "picks":
		_requeue_picks()
		_retry_wait = true
		_save_pending()
		sent.emit(false)
	elif _job == "board":
		if not _inflight_board.is_empty():
			_board_queue.push_front(_inflight_board)
		_inflight_board = {}
		_retry_wait = true
		_save_pending()
		sent.emit(false)
	elif _job == "community":
		_finish_community({})
		return
	elif _job == "probe":
		_matchup_api = 0
		_sync_web_api_flag()
		_job = ""
		_kick()
		return
	_job = ""
	_kick()


func _requeue_picks() -> void:
	_pick_queue = _inflight_picks + _pick_queue
	_inflight_picks = []
	_trim_picks()


func _finish_community(community: Dictionary) -> void:
	var kind := str(_inflight_community.get("kind", ""))
	var group := int(_inflight_community.get("group", 0))
	_inflight_community = {}
	_busy = false
	_job = ""
	if not community.is_empty():
		_note_matchup_api(community)
		_cache[_cache_key(kind, group)] = community.duplicate(true)
	community_ready.emit(kind, group, community.duplicate(true))
	_kick()


func _finish_probe(ok: bool) -> void:
	_busy = false
	_job = ""
	_matchup_api = 1 if ok else 0
	_sync_web_api_flag()
	_kick()


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var job := _job
	_busy = false
	_job = ""
	var success: bool = result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	if job == "probe":
		var ok := false
		if success:
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			## {} without matchup_api is ambiguous — treat as unsupported.
			if typeof(parsed) == TYPE_DICTIONARY and bool((parsed as Dictionary).get("matchup_api", false)):
				ok = true
		_finish_probe(ok)
		return
	if job == "community":
		var community := {}
		if success:
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY:
				community = parsed
		## Contract: emit {} on failure (do not invent community data).
		if not success:
			community = {}
		_finish_community(community)
		return

	if not _sharing() or _inflight_generation != _generation:
		if not _sharing():
			_drop_pending()
		else:
			_save_pending()
		sent.emit(false)
		_clear_job_state(job)
		return

	if not success:
		## 400 / 413 = permanent reject (bad pick, oversize batch, unknown kind).
		## Drop the inflight work — do not retry forever or open GitHub Issues by spamming.
		if code != 400 and code != 413:
			if job == "picks":
				_requeue_picks()
			elif job == "board" and not _inflight_board.is_empty():
				_board_queue.push_front(_inflight_board)
			_retry_wait = true
		_inflight_picks = []
		_inflight_board = {}
		_save_pending()
		sent.emit(false)
		_kick()
		return

	## Live Worker may still be an older build that treats matchups as feedback and
	## returns a GitHub issue payload ({ok, number, html_url}). That is not success —
	## drop without retry so play keeps going and we do not open more Issues.
	if not _accept_matchup_response(job, body):
		_inflight_picks = []
		_inflight_board = {}
		_save_pending()
		sent.emit(false)
		_kick()
		return

	_retry_wait = false
	_inflight_picks = []
	_inflight_board = {}
	_save_pending()
	sent.emit(true)
	_kick()


func _accept_matchup_response(job: String, body: PackedByteArray) -> bool:
	if job != "picks" and job != "board":
		return true
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if not bool(d.get("ok", false)):
		return false
	## GitHub issue mirror shape — never treat as a matchup store ack.
	if d.has("number") or d.has("html_url"):
		return false
	if job == "picks" and not d.has("stored"):
		return false
	return true


func _clear_job_state(job: String) -> void:
	if job == "picks":
		_inflight_picks = []
	elif job == "board":
		_inflight_board = {}
	elif job == "community":
		_inflight_community = {}


func _kick() -> void:
	if _busy or _retry_wait:
		return
	if not _sharing():
		return
	if (not _pick_queue.is_empty() or not _board_queue.is_empty()) and _can_send():
		if not _matchup_api_ready():
			## Probe only while unknown. After a failed probe, wait for flush() to retry.
			if _matchup_api < 0:
				_start_capability_probe()
			return
		if not _pick_queue.is_empty():
			_start_picks_flush()
			return
		if not _board_queue.is_empty():
			_start_board_send()
			return
	if not _community_jobs.is_empty():
		_start_community_fetch()


func _process(delta: float) -> void:
	if not _sharing() and (not _pick_queue.is_empty() or not _board_queue.is_empty() or not _inflight_picks.is_empty()):
		_drop_pending()
	_flush_left -= delta
	if _flush_left <= 0.0:
		_flush_left = FLUSH_SEC
		_retry_wait = false
		flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()
		_beacon_flush()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		flush()


func _load_cfg() -> void:
	_cfg = {}
	if not FileAccess.file_exists(CFG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_cfg = parsed


func _load_anon() -> String:
	## Same identity file as playtest_telemetry so ranks / matchups share a player.
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var from_js: String = str(JavaScriptBridge.eval(
			"(function(){try{var k='swipe_pt_anon';var v=localStorage.getItem(k);if(!v){v=crypto.randomUUID();localStorage.setItem(k,v);}return v;}catch(e){return '';}})()",
			true
		)).strip_edges()
		if from_js != "":
			return from_js
	if FileAccess.file_exists(ANON_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ANON_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			var old: String = str(parsed.get("anon_id", "")).strip_edges()
			if old != "":
				return old
	var fresh: String = _new_id()
	var f := FileAccess.open(ANON_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"anon_id": fresh}))
		f.close()
	return fresh


func _new_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%08x-%04x-%04x-%04x-%04x%08x" % [
		rng.randi(),
		rng.randi() & 0xffff,
		(rng.randi() & 0x0fff) | 0x4000,
		(rng.randi() & 0x3fff) | 0x8000,
		rng.randi() & 0xffff,
		rng.randi(),
	]


static func _web() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


static func _clear_saved_pending() -> void:
	if _web():
		JavaScriptBridge.eval(
			"(function(){window._swipeMuData=null;try{var a=[];for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('swipe_mu_pending:')===0)a.push(k);}for(var j=0;j<a.length;j++)localStorage.removeItem(a[j]);}catch(e){}})();",
			true
		)
	elif FileAccess.file_exists(PENDING_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING_PATH))


func _pending_blob() -> Dictionary:
	return {
		"picks": _inflight_picks + _pick_queue,
		"boards": ([_inflight_board] if not _inflight_board.is_empty() else []) + _board_queue,
	}


func _save_pending() -> void:
	if not _sharing():
		_clear_saved_pending()
		return
	var data := _pending_blob()
	var empty: bool = (data["picks"] as Array).is_empty() and (data["boards"] as Array).is_empty()
	var body := JSON.stringify(data)
	if _web():
		var key := WEB_PENDING_PREFIX + (_player if _player != "" else "anon")
		if empty:
			JavaScriptBridge.eval("(function(){window._swipeMuData=null;try{localStorage.removeItem(%s);}catch(e){}})();" % JSON.stringify(key), true)
		else:
			JavaScriptBridge.eval("(function(){window._swipeMuData=%s;try{localStorage.setItem(%s,window._swipeMuData);}catch(e){}})();" % [JSON.stringify(body), JSON.stringify(key)], true)
	elif empty:
		if FileAccess.file_exists(PENDING_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING_PATH))
	else:
		var f := FileAccess.open(PENDING_PATH, FileAccess.WRITE)
		if f:
			f.store_string(body)
			f.close()


func _restore_pending() -> void:
	var picks: Array = []
	var boards: Array = []
	if _web():
		var raw: Variant = JavaScriptBridge.eval(
			"(function(){try{var a=[];for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('swipe_mu_pending:')===0){try{a.push(JSON.parse(localStorage.getItem(k)));}catch(e){}}}return JSON.stringify(a);}catch(e){return '[]';}})()",
			true
		)
		var parsed: Variant = JSON.parse_string(str(raw))
		if typeof(parsed) == TYPE_ARRAY:
			for data in parsed:
				if typeof(data) != TYPE_DICTIONARY:
					continue
				if typeof(data.get("picks")) == TYPE_ARRAY:
					picks.append_array(data["picks"])
				if typeof(data.get("boards")) == TYPE_ARRAY:
					boards.append_array(data["boards"])
	elif FileAccess.file_exists(PENDING_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PENDING_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			if typeof(parsed.get("picks")) == TYPE_ARRAY:
				picks = parsed["picks"]
			if typeof(parsed.get("boards")) == TYPE_ARRAY:
				boards = parsed["boards"]
	for p in picks:
		if typeof(p) == TYPE_DICTIONARY:
			_pick_queue.append(p)
	for b in boards:
		if typeof(b) == TYPE_DICTIONARY and not (b as Dictionary).is_empty():
			_board_queue.append(b)
	_trim_picks()
	_save_pending()


func _hook_web_beacon() -> void:
	if not _web():
		return
	var url: String = str(_cfg.get("url", "")).strip_edges()
	var token: String = str(_cfg.get("token", "")).strip_edges()
	## _swipeMuApi stays false until a GET ?view=matchups confirms matchup_api.
	## Beacon must not POST unknown kinds to an older Worker (those become feedback Issues).
	var js := """(function(){
window._swipeMuUrl=%s;window._swipeMuK=%s;window._swipeMuKey=%s;
if(typeof window._swipeMuApi!=='boolean')window._swipeMuApi=false;
window._swipeMuFlush=function(){try{
 if(!window._swipeMuApi)return;
 var u=window._swipeMuUrl||'',k=window._swipeMuK||'';
 if(!u||!navigator.sendBeacon)return;
 var raw=window._swipeMuData||null;if(!raw)return;
 var d=JSON.parse(raw),picks=d.picks||[],boards=d.boards||[];
 var url=u+(u.indexOf('?')>=0?'&':'?')+'k='+encodeURIComponent(k);
 function sendPicks(chunk){if(!chunk.length)return;
  var p={kind:'matchups',source:d.source||'export',build:d.build||'',player:d.player||'',is_test:!!d.is_test,picks:chunk};
  navigator.sendBeacon(url,new Blob([JSON.stringify(p)],{type:'text/plain'}));}
 var chunk=[],size=0;
 for(var i=0;i<picks.length;i++){var n=JSON.stringify(picks[i]).length*3;
  if(chunk.length>=25||(chunk.length&&size+n>50000)){sendPicks(chunk);chunk=[];size=0;}
  chunk.push(picks[i]);size+=n;}
 sendPicks(chunk);
 for(var j=0;j<boards.length;j++){
  var b=Object.assign({},boards[j],{source:d.source||'export',build:d.build||'',player:d.player||'',is_test:!!d.is_test});
  navigator.sendBeacon(url,new Blob([JSON.stringify(b)],{type:'text/plain'}));}
}catch(e){}};
if(!window._swipeMuHooked){window._swipeMuHooked=true;
 window.addEventListener('pagehide',function(){window._swipeMuFlush();});
 document.addEventListener('visibilitychange',function(){if(document.visibilityState==='hidden')window._swipeMuFlush();});
}
})();""" % [JSON.stringify(url), JSON.stringify(token), JSON.stringify(WEB_PENDING_PREFIX + (_player if _player != "" else "anon"))]
	JavaScriptBridge.eval(js, true)
	_sync_web_api_flag()


func _beacon_flush() -> void:
	if not _sharing() or not _web():
		return
	## Never beacon until the capability probe passed.
	if not _matchup_api_ready():
		_save_pending()
		return
	if _pick_queue.is_empty() and _board_queue.is_empty() and _inflight_picks.is_empty() and _inflight_board.is_empty():
		return
	_save_pending()
	JavaScriptBridge.eval("(function(){if(window._swipeMuFlush)window._swipeMuFlush();})();", true)
