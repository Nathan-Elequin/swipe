extends SceneTree
## Superseded by junkie_rework_selftest.gd (Cheap Habit rework 2026-12-25).
## This file only asserts the old Keep/Petrify Hoarder path is gone so tip-smoke
## curated entries that still name junkie_hoarder_selftest stay green.
## Run: godot --headless --path . --script res://scripts/dev/junkie_hoarder_selftest.gd

const OK_MARK := "JUNKIE_HOARDER_OK"
const FAIL_MARK := "JUNKIE_HOARDER_FAIL"


func _initialize() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var bad := false
	if src.find('"junkie": {"id": "cheap_habit"}') < 0:
		print("  FAIL MONSTER_SPECIAL should be cheap_habit")
		bad = true
	else:
		print("  ok  MONSTER_SPECIAL cheap_habit")
	if src.find("func _junkie_copy_on_discard") < 0:
		print("  FAIL missing _junkie_copy_on_discard")
		bad = true
	else:
		print("  ok  _junkie_copy_on_discard")
	if src.find("## Junkie Hoarder aura: Commons read as Keep") >= 0:
		print("  FAIL old Keep aura comment still in _item_has_keep")
		bad = true
	else:
		print("  ok  Keep aura removed from _item_has_keep")
	if src.find("## Retired: Cheap Habit no longer Keeps Commons on Use.") < 0:
		print("  FAIL arm-keep not marked retired")
		bad = true
	else:
		print("  ok  Keep arm retired")
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var ability := ""
	for m in (cat_v as Dictionary).get("monsters", []):
		if str((m as Dictionary).get("id", "")) == "junkie":
			ability = str((m as Dictionary).get("ability", ""))
			break
	var want := "When you Discard a Common Item, Gain a copy of it. When you are forced to Discard Items, you may not choose Common Items."
	if ability != want:
		print("  FAIL catalog ability still old / mismatched")
		bad = true
	else:
		print("  ok  catalog Cheap Habit ability")
	if bad:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)
