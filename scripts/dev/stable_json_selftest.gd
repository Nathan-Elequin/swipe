extends SceneTree
## Stable save format: whole numbers stay whole, and writing a data file twice gives the
## same bytes (so a Save with no change is an empty diff once a file has been saved once).
## Run: godot --headless --path . --script res://scripts/dev/stable_json_selftest.gd
## Expect STABLE_JSON_OK.

const STABLE := preload("res://scripts/stable_json.gd")
## recent-edits.json is a live editor ledger (timestamps / float ids churn) — not a
## frozen content fixture. Keep it out of the byte-stable round-trip check.
const FILES := [
	"res://data/catalog.json",
	"res://data/content-board.json",
	"res://data/runtime.json",
	"res://data/author-locks.json",
	"res://data/player-copy.json",
	"res://data/lore.json",
	"res://data/editor-pending.json",
]


func _init() -> void:
	var failed := false
	var s: String = STABLE.stringify({"a": 2.0, "b": [1.0, 2.5, -3.0], "c": {"d": 0.0, "e": "2.0", "f": true, "g": null}})
	failed = _check("whole floats lose .0", s.find("\"a\": 2,") >= 0 and s.find("2.0,") < 0) or failed
	failed = _check("fractions kept", s.find("2.5") >= 0) or failed
	failed = _check("negative whole", s.find("-3\n") >= 0 or s.find("-3,") >= 0) or failed
	failed = _check("strings untouched", s.find("\"e\": \"2.0\"") >= 0) or failed
	failed = _check("zero", s.find("\"d\": 0,") >= 0) or failed
	var src := {"n": 4.0, "list": [1.0]}
	STABLE.stringify(src)
	failed = _check("input not changed", typeof(src["n"]) == TYPE_FLOAT and typeof(src["list"][0]) == TYPE_FLOAT) or failed

	for path in FILES:
		if not FileAccess.file_exists(path):
			continue
		var first: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if first == null:
			failed = _check("parses " + path, false) or failed
			continue
		var once: String = STABLE.stringify(first)
		var again: Variant = JSON.parse_string(once)
		failed = _check("same data after a save: " + path, again == first) or failed
		failed = _check("second save is byte-identical: " + path, STABLE.stringify(again) == once) or failed
		failed = _check("no whole-number .0 left: " + path, not _has_dot_zero(once)) or failed

	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check("catalog saved through StableJson", main_src.find("f.store_string(STABLE_JSON.stringify(catalog))") >= 0) or failed
	var lock_src := FileAccess.get_file_as_string("res://scripts/author_lock.gd")
	failed = _check("shared editor writer uses StableJson", lock_src.find("STABLE_JSON.stringify(data)") >= 0) or failed
	var roster_src := FileAccess.get_file_as_string("res://scripts/roster_editor.gd")
	failed = _check("roster runtime saved through StableJson", roster_src.find("STABLE_JSON.stringify(_runtime)") >= 0) or failed

	print("STABLE_JSON_FAIL" if failed else "STABLE_JSON_OK")
	quit(1 if failed else 0)


func _has_dot_zero(text: String) -> bool:
	var re := RegEx.new()
	re.compile("(?m)^\\s*(\"[^\"]*\": )?-?\\d+\\.0,?$")
	return re.search(text) != null


func _check(label: String, ok: bool) -> bool:
	if not ok:
		print("FAIL ", label)
	return not ok
