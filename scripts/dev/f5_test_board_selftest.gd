extends SceneTree
## F5 hub notes board. No game scene. Expect: F5_TEST_BOARD_OK
##   godot --headless --path . --script res://scripts/dev/f5_test_board_selftest.gd

const DATA := "res://scripts/dev/f5-test-board.json"
const BOARD := "res://scripts/dev/f5_test_board.gd"
const HUB := "res://scripts/playtest_hub.gd"
const KINDS := ["outstanding", "content", "change", "feel", "fix", "copy", "staged"]
const AGENTS := ["cursor", "spin", "pixel", "nathan"]


func _init() -> void:
	var failed := false
	failed = _json() or failed
	failed = _hub_hook() or failed
	failed = _board_script() or failed
	if failed:
		print("F5_TEST_BOARD_FAIL")
		quit(1)
	else:
		print("F5_TEST_BOARD_OK")
		quit(0)


func _json() -> bool:
	var failed := false
	failed = _ok(FileAccess.file_exists(DATA), "json exists") or failed
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	failed = _ok(typeof(parsed) == TYPE_DICTIONARY, "json object") or failed
	if typeof(parsed) != TYPE_DICTIONARY:
		return failed
	var d: Dictionary = parsed
	var entries: Variant = d.get("entries", [])
	failed = _ok(typeof(entries) == TYPE_ARRAY and (entries as Array).size() > 0, "entries") or failed
	if typeof(entries) != TYPE_ARRAY:
		return failed
	var ids: Dictionary = {}
	for raw in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			failed = _ok(false, "entry dict") or failed
			continue
		var e: Dictionary = raw
		var id: String = str(e.get("id", "")).strip_edges()
		failed = _ok(id != "", "id") or failed
		failed = _ok(not ids.has(id), "unique id %s" % id) or failed
		ids[id] = true
		var kind: String = str(e.get("kind", ""))
		failed = _ok(kind in KINDS, "kind %s" % kind) or failed
		var st: String = str(e.get("status", ""))
		failed = _ok(st == "in_f5" or st == "outstanding", "status %s" % st) or failed
		if st == "outstanding":
			failed = _ok(kind == "outstanding", "open uses kind outstanding") or failed
		var agent: String = str(e.get("agent", ""))
		failed = _ok(agent in AGENTS, "agent %s" % agent) or failed
		failed = _ok(str(e.get("title", "")).strip_edges() != "", "title") or failed
		var bullets: Variant = e.get("bullets", [])
		failed = _ok(typeof(bullets) == TYPE_ARRAY and (bullets as Array).size() > 0, "bullets %s" % id) or failed
		var blob: String = JSON.stringify(e)
		failed = _ok(blob.find(" ATK") < 0 and blob.find(" atk") < 0, "no atk %s" % id) or failed
		failed = _ok(blob.find("Tier") < 0, "no Tier %s" % id) or failed
	return failed


func _hub_hook() -> bool:
	var src := FileAccess.get_file_as_string(HUB)
	var failed := false
	failed = _ok(src.find("preload(\"res://scripts/dev/") < 0, "hub does not preload scripts/dev") or failed
	failed = _ok(src.find("func _show_f5_board()") >= 0, "show hook") or failed
	failed = _ok(
		src.find("res://scripts/dev/f5_test_board.gd") >= 0 and src.find("load(BOARD_PATH)") >= 0,
		"load by path"
	) or failed
	failed = _ok(src.find("OS.has_feature(\"editor\")") >= 0, "editor gate") or failed
	failed = _ok(src.find("OS.has_feature(\"web\")") >= 0, "web off") or failed
	return failed


func _board_script() -> bool:
	var src := FileAccess.get_file_as_string(BOARD)
	var failed := false
	failed = _ok(src.find("DATA_PATH") >= 0, "data path") or failed
	failed = _ok(src.find("review_reel_playlist.gd") >= 0, "reads F9 playlist") or failed
	failed = _ok(src.find("static func attach") >= 0, "attach") or failed
	var scr: Script = load(BOARD) as Script
	failed = _ok(scr != null, "board loads") or failed
	return failed


func _ok(cond: bool, name: String) -> bool:
	if cond:
		print("ok  ", name)
		return false
	print("FAIL  ", name)
	return true
