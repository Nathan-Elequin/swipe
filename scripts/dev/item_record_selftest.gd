extends SceneTree
## Your history with each item: counted on the outing, added up in the save, seeded for
## old saves from the journal's outings, and read out under the item in the journal.
## Run: godot --headless --path . --script res://scripts/dev/item_record_selftest.gd
## Expect ITEM_RECORD_OK.

const R := preload("res://scripts/item_record.gd")

var failed := false


func _init() -> void:
	var outing: Dictionary = {}
	R.bump(outing, "sword", "used")
	R.bump(outing, "sword", "used")
	R.bump(outing, "sword", "home")
	R.bump(outing, "shield", "home")
	R.bump(outing, "", "used")
	R.bump(outing, "sword", "nonsense")
	var rec: Dictionary = R.merge({}, outing)
	_check("an outing adds up", int(rec.sword.used) == 2 and int(rec.sword.home) == 1 and int(rec.shield.home) == 1 and int(rec.shield.used) == 0)
	_check("blank ids and unknown kinds are ignored", not rec.has("") and not rec.sword.has("nonsense"))
	rec = R.merge(rec, outing)
	_check("a second outing adds on", int(rec.sword.used) == 4 and int(rec.sword.home) == 2)
	_check("merge never changes the outing", int(outing.item_log.sword.used) == 2)
	_check("an outing with nothing in it changes nothing", R.merge(rec, {}) == rec)
	_check("clean drops junk and all-zero rows", R.clean({"a": {"used": "2", "x": 1}, "b": {"home": 0}, "c": 3}).size() == 1)

	var cat := [{"id": "sword", "name": "Sword"}, {"id": "sai", "name": "Sai"}]
	var hist := [
		{"outcome": "home", "items": ["Sword", "Sai", "Mystery"]},
		{"outcome": "home", "items": ["sword"]},
		{"outcome": "lost", "items": ["Sai"]},
	]
	var seeded: Dictionary = R.seed_from_history(hist, cat)
	_check("old saves: items brought home, by name", int(seeded.sword.home) == 2 and int(seeded.sai.home) == 1)
	_check("old saves: items left behind do not count", int(seeded.sai.home) == 1)
	_check("old saves: uses start at 0", int(seeded.sword.used) == 0)

	var line: String = R.line(rec, "sword")
	_check("the journal line has the numbers (%s)" % line, line.contains("4") and line.contains("2") and not line.contains("{"))
	_check("an item with no history reads 0", R.line({}, "nobody").contains("0"))

	print("ITEM_RECORD_FAIL" if failed else "ITEM_RECORD_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
