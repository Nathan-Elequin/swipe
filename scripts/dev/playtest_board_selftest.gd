extends SceneTree
## Headless checks for the public board of playtesters: the line one player sends.
## Pure: no main.gd, writes no save.
##
## Run: godot --headless --path . --script res://scripts/dev/playtest_board_selftest.gd

const OK_MARK := "PLAYTEST_BOARD_OK"
const FAIL_MARK := "PLAYTEST_BOARD_FAIL"
const BOARD := preload("res://scripts/playtest_board.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	var rules := {
		"cabinet_quota": 5,
		"biomes": [
			{"id": "b1", "name": "Verdant Hollow"},
			{"id": "b2", "name": "Crystal Cavern"},
			{"id": "b3", "name": "Ashen Crypt"},
		],
	}

	## A brand-new save: the first area is open, every cabinet empty, no code.
	var fresh := BOARD.progress(rules, {}, "Pip", false)
	failed = _check(rows, failed, "fresh.name", str(fresh.get("nickname")) == "Pip", str(fresh)) or failed
	failed = _check(rows, failed, "fresh.areas", fresh.get("areas") == ["Verdant Hollow"], str(fresh.get("areas"))) or failed
	failed = _check(rows, failed, "fresh.cabinets", (fresh.get("cabinets") as Array).size() == 3, str(fresh.get("cabinets"))) or failed
	failed = _check(rows, failed, "fresh.empty", int((fresh.get("cabinets") as Array)[0].get("have")) == 0, "") or failed
	failed = _check(rows, failed, "fresh.no_code", fresh.get("has_code") == false, "") or failed

	## Later: Verdant full (and an extra find), Crystal opened with one find, a code held.
	var banked := {}
	for i in 6:
		banked["v%d" % i] = "b1"
	banked["c0"] = "b2"
	var later := BOARD.progress(rules, {"banked": banked, "map_pieces": ["b2"]}, "  Pip  ", true)
	var cabs: Array = later.get("cabinets")
	failed = _check(rows, failed, "later.name_clean", str(later.get("nickname")) == "Pip", str(later.get("nickname"))) or failed
	failed = _check(rows, failed, "later.areas", later.get("areas") == ["Verdant Hollow", "Crystal Cavern"], str(later.get("areas"))) or failed
	failed = _check(rows, failed, "later.capped", int(cabs[0].get("have")) == 5 and int(cabs[0].get("of")) == 5, str(cabs[0])) or failed
	failed = _check(rows, failed, "later.crystal", int(cabs[1].get("have")) == 1, str(cabs[1])) or failed
	failed = _check(rows, failed, "later.code", later.get("has_code") == true, "") or failed

	## Only nickname and progress go out.
	var keys := later.keys()
	keys.sort()
	failed = _check(rows, failed, "only_fields", keys == ["areas", "cabinets", "has_code", "nickname"], str(keys)) or failed

	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("playtest_board_selftest: %d/%d passed" % [passed, rows.size()])
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String) -> bool:
	rows.append({"name": name, "ok": ok, "detail": detail})
	if not ok:
		print("FAIL %s %s" % [name, detail])
	return (not ok) or failed
