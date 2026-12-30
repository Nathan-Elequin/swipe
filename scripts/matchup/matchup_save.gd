extends RefCounted
## Local full-run progress for Matchup Mode (one save per kind+group).
## user:// on desktop; localStorage mirror on web. No class_name — load by path.
## Never preloads scripts/dev/*.

const VERSION := 1
const PATH_FMT := "user://matchup_run_%s_%d.json"
const WEB_KEY_FMT := "swipe_mu_run:%s:%d"


static func path_for(kind: String, group: int) -> String:
	return PATH_FMT % [_norm_kind(kind), clampi(group, 1, 3)]


static func web_key_for(kind: String, group: int) -> String:
	return WEB_KEY_FMT % [_norm_kind(kind), clampi(group, 1, 3)]


static func has_save(kind: String, group: int) -> bool:
	var data: Dictionary = load_save(kind, group)
	return not data.is_empty()


static func progress_of(kind: String, group: int) -> Dictionary:
	## {done:int, total:int} or {} if no valid save.
	var data: Dictionary = load_save(kind, group)
	if data.is_empty():
		return {}
	var picks: Array = data.get("picks", [])
	var budget: int = int(data.get("budget", 0))
	if budget <= 0:
		return {}
	return {"done": picks.size(), "total": budget}


static func load_save(kind: String, group: int) -> Dictionary:
	var raw := _read_raw(kind, group)
	if raw.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		clear(kind, group)
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != VERSION:
		clear(kind, group)
		return {}
	if str(data.get("kind", "")) != _norm_kind(kind):
		clear(kind, group)
		return {}
	if int(data.get("group", 0)) != clampi(group, 1, 3):
		clear(kind, group)
		return {}
	if typeof(data.get("picks")) != TYPE_ARRAY:
		clear(kind, group)
		return {}
	if typeof(data.get("ids")) != TYPE_ARRAY:
		clear(kind, group)
		return {}
	if int(data.get("budget", 0)) <= 0:
		clear(kind, group)
		return {}
	if str(data.get("session", "")).strip_edges() == "":
		clear(kind, group)
		return {}
	## pending may be {} when finished mid-write, but in-progress needs a pair.
	var pending: Variant = data.get("pending", {})
	if typeof(pending) != TYPE_DICTIONARY:
		clear(kind, group)
		return {}
	return data


static func write_save(blob: Dictionary) -> bool:
	if blob.is_empty():
		return false
	var kind: String = _norm_kind(str(blob.get("kind", "")))
	var group: int = clampi(int(blob.get("group", 0)), 1, 3)
	if kind == "" or group < 1:
		return false
	var body: Dictionary = blob.duplicate(true)
	body["version"] = VERSION
	body["kind"] = kind
	body["group"] = group
	body["saved_at"] = Time.get_datetime_string_from_system(true, true)
	var text := JSON.stringify(body)
	return _write_raw(kind, group, text)


static func clear(kind: String, group: int) -> void:
	_clear_raw(kind, group)


## True when the save's id list matches the live catalog group (order-insensitive).
static func ids_match(save: Dictionary, live_ids: Array) -> bool:
	if save.is_empty():
		return false
	var saved: Array = save.get("ids", [])
	if typeof(saved) != TYPE_ARRAY:
		return false
	var a: Array = []
	for raw in saved:
		var id: String = str(raw)
		if id != "":
			a.append(id)
	var b: Array = []
	for raw2 in live_ids:
		var id2: String = str(raw2)
		if id2 != "":
			b.append(id2)
	a.sort()
	b.sort()
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


static func make_blob(
	kind: String,
	group: int,
	session: String,
	seed: int,
	budget: int,
	ids: Array,
	picks: Array,
	pending: Dictionary
) -> Dictionary:
	var id_list: Array = []
	for raw in ids:
		var id: String = str(raw)
		if id != "":
			id_list.append(id)
	id_list.sort()
	var pick_list: Array = []
	for p in picks:
		if typeof(p) == TYPE_DICTIONARY:
			## Keep the whole Pick dictionary so later fields (e.g. close) survive.
			pick_list.append((p as Dictionary).duplicate(true))
	return {
		"version": VERSION,
		"kind": _norm_kind(kind),
		"group": clampi(group, 1, 3),
		"session": str(session),
		"seed": int(seed),
		"budget": int(budget),
		"ids": id_list,
		"picks": pick_list,
		"pending": pending.duplicate(true) if typeof(pending) == TYPE_DICTIONARY else {},
	}


static func _norm_kind(kind: String) -> String:
	var k: String = kind.strip_edges().to_lower()
	if k == "items" or k == "item":
		return "item"
	if k == "monsters" or k == "monster" or k == "enemy" or k == "enemies":
		return "monster"
	return k


static func _web() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


static func _read_raw(kind: String, group: int) -> String:
	if _web():
		var key := web_key_for(kind, group)
		var raw: Variant = JavaScriptBridge.eval(
			"(function(){try{var v=localStorage.getItem(%s);return v==null?'':String(v);}catch(e){return '';}})()" % JSON.stringify(key),
			true
		)
		return str(raw)
	var path := path_for(kind, group)
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


static func _write_raw(kind: String, group: int, text: String) -> bool:
	if _web():
		var key := web_key_for(kind, group)
		JavaScriptBridge.eval(
			"(function(){try{localStorage.setItem(%s,%s);return true;}catch(e){return false;}})()" % [
				JSON.stringify(key),
				JSON.stringify(text),
			],
			true
		)
		return true
	var path := path_for(kind, group)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


static func _clear_raw(kind: String, group: int) -> void:
	if _web():
		var key := web_key_for(kind, group)
		JavaScriptBridge.eval(
			"(function(){try{localStorage.removeItem(%s);}catch(e){}})()" % JSON.stringify(key),
			true
		)
		return
	var path := path_for(kind, group)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
