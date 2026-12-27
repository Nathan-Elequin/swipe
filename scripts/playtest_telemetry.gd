extends Node
## Quiet playtest events → the same Cloudflare Worker as F2 / tier lists.
## Itch and F5 only. F5 Sends are marked test. Never opens a GitHub Issue.
## The player can turn this off under Settings ("Play data"). Off means nothing quiet is
## sent at all; notes the player types and sends go through playtest_inbox.gd as before.

const CFG_PATH := "res://data/playtest-inbox.json"
const ANON_PATH := "user://playtest_anon.json"
## The player's Play data switch. Missing file = on (the notice on the goal screen says so).
const PREF_PATH := "user://play_data.json"
const FLUSH_SEC := 12.0
const BATCH := 25
const PAYLOAD_CAP := 8000
const QUEUE_CAP := 500
const PENDING_PATH := "user://playtest_pending.json"
const WEB_PENDING_PREFIX := "swipe_pt_pending:"

var _http: HTTPRequest
var _cfg: Dictionary = {}
var _queue: Array = []
var _inflight: Array = []
var _event_seq: int = 0
var _retry_wait: bool = false
var _inflight_generation: int = 0
static var _generation: int = 0
var _busy: bool = false
var _flush_left: float = FLUSH_SEC
var _anon: String = ""
var _session: String = ""
var _enabled: bool = false

static var _pref_loaded: bool = false
static var _player_off: bool = false


## True unless the player turned Play data off in Settings.
static func sharing_on() -> bool:
	if not _pref_loaded:
		_pref_loaded = true
		_player_off = false
		if FileAccess.file_exists(PREF_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PREF_PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				_player_off = not bool((parsed as Dictionary).get("send_play_data", true))
	return not _player_off


static func set_sharing(on: bool) -> void:
	_pref_loaded = true
	_player_off = not on
	if not on:
		_generation += 1
		_clear_saved_pending()
	var f := FileAccess.open(PREF_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"send_play_data": on}))
		f.close()


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	_load_cfg()
	_enabled = (
		PlaytestFlag.on()
		and not automated()
		and bool(_cfg.get("telemetry", false))
		and str(_cfg.get("url", "")).strip_edges() != ""
	)
	if not _enabled:
		return
	_anon = _load_anon()
	_session = _new_id()
	_hook_web_beacon()
	if sharing_on():
		_restore_pending()
	else:
		_clear_saved_pending()
	capture("session_start", {
		"web": OS.has_feature("web"),
		"editor": OS.has_feature("editor"),
	})


func capture(name: String, props: Dictionary = {}) -> void:
	if not _enabled or not sharing_on():
		return
	_event_seq += 1
	var row := {
		"t": Time.get_ticks_msec(),
		"name": str(name),
		"props": _clip_props(props),
		"eid": "%s:%d" % [_session, _event_seq],
		"session": _session,
		"build": _build_text(),
	}
	_queue.append(row)
	_trim_queue()
	_save_pending()
	if _queue.size() >= BATCH and not _retry_wait:
		flush()


func _build_text() -> String:
	return "%s %s, build %s" % [OS.get_name(), Engine.get_architecture_name(), BuildStamp.cached_text()]


func _trim_queue() -> void:
	if _queue.size() > QUEUE_CAP:
		_queue = _queue.slice(_queue.size() - QUEUE_CAP)


func _drop_pending() -> void:
	_queue.clear()
	_inflight.clear()
	_clear_saved_pending()


func flush() -> void:
	if not sharing_on():
		## Switched off with events still waiting: drop them, send nothing.
		if not _queue.is_empty() or not _inflight.is_empty():
			_drop_pending()
		return
	if not _enabled or _busy or _queue.is_empty():
		return
	var batch: Array = _queue.slice(0, mini(BATCH, _queue.size()))
	_queue = _queue.slice(batch.size())
	_inflight = batch
	_inflight_generation = _generation
	_busy = true
	var payload := _envelope()
	payload["events"] = batch
	var body: String = JSON.stringify(payload)
	var url: String = str(_cfg.get("url", "")).strip_edges()
	var token: String = str(_cfg.get("token", "")).strip_edges()
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"X-Swipe-Playtest: %s" % token,
		"User-Agent: Mozilla/5.0 (SwipePlaytest)",
	])
	var err: Error = _http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		_busy = false
		_queue = batch + _queue
		_inflight = []
		_retry_wait = true
		_trim_queue()
		_save_pending()


func _envelope() -> Dictionary:
	return {
		"kind": "telemetry",
		"anon_id": _anon,
		"session_id": _session,
		"when": Time.get_datetime_string_from_system(true, true),
		"build": _build_text(),
		"source": "editor" if OS.has_feature("editor") else "export",
		"is_test": OS.has_feature("editor"),
	}


func _process(delta: float) -> void:
	if not _enabled:
		return
	if not sharing_on() and (not _queue.is_empty() or not _inflight.is_empty()):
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


## True when a script or a windowless process started the game, not a person. Each of those
## starts used to report a session, thousands of them, and they buried the real plays.
static func automated() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	## `godot --script x.gd` runs its own main loop, which carries that script.
	var loop := Engine.get_main_loop()
	return loop != null and loop.get_script() != null


func _load_cfg() -> void:
	_cfg = {}
	if not FileAccess.file_exists(CFG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_cfg = parsed


func _load_anon() -> String:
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


func _clip_props(props: Dictionary) -> Dictionary:
	var raw: String = JSON.stringify(props)
	if raw.length() <= PAYLOAD_CAP:
		return props.duplicate(true)
	return {"truncated": true, "n": raw.length()}


static func _web() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


static func _clear_saved_pending() -> void:
	if _web():
		JavaScriptBridge.eval(
			"(function(){window._swipePtData=null;try{var a=[];for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('swipe_pt_pending:')===0)a.push(k);}for(var j=0;j<a.length;j++)localStorage.removeItem(a[j]);}catch(e){}})();",
			true
		)
	elif FileAccess.file_exists(PENDING_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING_PATH))


func _save_pending() -> void:
	if not _enabled or _session == "":
		return
	if not sharing_on():
		_clear_saved_pending()
		return
	var pending: Array = _inflight + _queue
	var data := _envelope()
	data["events"] = pending
	var body := JSON.stringify(data)
	if _web():
		var key := WEB_PENDING_PREFIX + _session
		if pending.is_empty():
			JavaScriptBridge.eval("(function(){window._swipePtData=null;try{localStorage.removeItem(%s);}catch(e){}})();" % JSON.stringify(key), true)
		else:
			JavaScriptBridge.eval("(function(){window._swipePtData=%s;try{localStorage.setItem(%s,window._swipePtData);}catch(e){}})();" % [JSON.stringify(body), JSON.stringify(key)], true)
	elif pending.is_empty():
		if FileAccess.file_exists(PENDING_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING_PATH))
	else:
		var f := FileAccess.open(PENDING_PATH, FileAccess.WRITE)
		if f:
			f.store_string(body)
			f.close()


func _restore_pending() -> void:
	var saved: Array = []
	if _web():
		var raw: Variant = JavaScriptBridge.eval(
			"(function(){try{var a=[];for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('swipe_pt_pending:')===0){try{a.push(JSON.parse(localStorage.getItem(k)));}catch(e){}}}return JSON.stringify(a);}catch(e){return '[]';}})()",
			true
		)
		var parsed: Variant = JSON.parse_string(str(raw))
		if typeof(parsed) == TYPE_ARRAY:
			saved = parsed
	elif FileAccess.file_exists(PENDING_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PENDING_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			saved = [parsed]
	var seen := {}
	for data in saved:
		if typeof(data) != TYPE_DICTIONARY or typeof(data.get("events")) != TYPE_ARRAY:
			continue
		for ev in data["events"]:
			if typeof(ev) != TYPE_DICTIONARY:
				continue
			var id := str(ev.get("eid", ""))
			if id == "" or seen.has(id):
				continue
			seen[id] = true
			_queue.append(ev)
	_trim_queue()
	if not _queue.is_empty():
		## Save under this session before removing the previous sessions' copies.
		_save_pending()
		if _web():
			JavaScriptBridge.eval(
				"(function(){try{var keep=%s;var a=[];for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('swipe_pt_pending:')===0&&k!==keep)a.push(k);}if(localStorage.getItem(keep)!==null){for(var j=0;j<a.length;j++)localStorage.removeItem(a[j]);}}catch(e){}})();" % JSON.stringify(WEB_PENDING_PREFIX + _session),
				true
			)


func _hook_web_beacon() -> void:
	if not _web():
		return
	var url: String = str(_cfg.get("url", "")).strip_edges()
	var token: String = str(_cfg.get("token", "")).strip_edges()
	var js := """(function(){
window._swipePtUrl=%s;window._swipePtK=%s;window._swipePtKey=%s;
window._swipePtFlush=function(){try{
 var u=window._swipePtUrl||'',k=window._swipePtK||'';
 if(!u||!navigator.sendBeacon)return;
 var raw=window._swipePtData||null;if(!raw)return;
 var d=JSON.parse(raw),events=d.events||[],chunk=[],size=0;
 var url=u+(u.indexOf('?')>=0?'&':'?')+'k='+encodeURIComponent(k);
 function send(){if(!chunk.length)return;var p=Object.assign({},d,{events:chunk});
   navigator.sendBeacon(url,new Blob([JSON.stringify(p)],{type:'text/plain'}));chunk=[];size=0;}
 for(var i=0;i<events.length;i++){var n=JSON.stringify(events[i]).length*3;
   if(chunk.length>=25||(chunk.length&&size+n>50000))send();
   chunk.push(events[i]);size+=n;}
 send();
}catch(e){}};
if(!window._swipePtHooked){window._swipePtHooked=true;
 window.addEventListener('pagehide',function(){window._swipePtFlush();});
 document.addEventListener('visibilitychange',function(){if(document.visibilityState==='hidden')window._swipePtFlush();});
}
})();""" % [JSON.stringify(url), JSON.stringify(token), JSON.stringify(WEB_PENDING_PREFIX + _session)]
	JavaScriptBridge.eval(js, true)


func _beacon_flush() -> void:
	if not _enabled or not sharing_on() or not _web():
		return
	if _queue.is_empty() and _inflight.is_empty():
		return
	## Keep the saved events until the server confirms them. The server ignores
	## duplicates, so a beacon and a later retry cannot count the same event twice.
	_save_pending()
	JavaScriptBridge.eval("(function(){if(window._swipePtFlush)window._swipePtFlush();})();", true)


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	var batch: Array = _inflight
	_inflight = []
	if not sharing_on() or _inflight_generation != _generation:
		if not sharing_on():
			_drop_pending()
		else:
			_save_pending()
		return
	var success: bool = result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	if not success:
		## A malformed or oversized batch cannot succeed unchanged. Keep everything else.
		if code != 400 and code != 413:
			_queue = batch + _queue
			_retry_wait = true
			_trim_queue()
		_save_pending()
		return
	_retry_wait = false
	_save_pending()
	if _queue.size() >= BATCH:
		flush()
