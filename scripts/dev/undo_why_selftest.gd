extends SceneTree
## Why Undo is grey: the right short reason, or none while it can still take something back.
## Run: godot --headless --path . --script res://scripts/dev/undo_why_selftest.gd
## Expect UNDO_WHY_OK.

const W := preload("res://scripts/undo_why.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	_check("a step to undo: no reason", W.why({"stack": 1}) == "")
	_check("an item part-way: no reason", W.why({"inflight": true}) == "")
	_check("fresh after a Spin", W.why({"stack": 0, "used": 0}) == "undo.why.spin")
	_check("before the first Spin", W.why({"stack": 0, "used": 0, "spun": false}) == "undo.why.none")
	_check("used items but the stack was cleared", W.why({"stack": 0, "used": 2}) == "undo.why.locked")
	_check("a hidden enemy was seen", W.why({"stack": 3, "shroud": true}) == "undo.why.shroud")
	_check("area rule wins", W.why({"stack": 3, "area_lock": true}) == "undo.why.area")
	for key in ["undo.why.none", "undo.why.area", "undo.why.locked", "undo.why.shroud", "undo.why.spin"]:
		_check("copy %s" % key, COPY.has_key(key) and COPY.text(key) != "")
	if failed:
		print("UNDO_WHY_FAIL")
		quit(1)
		return
	print("UNDO_WHY_OK")
	quit(0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL %s" % label)
