extends SceneTree
## Your record against each monster: counted on the outing, added up in the save,
## seeded for old saves from the journal's outings, and read out on the journal page.
## Run: godot --headless --path . --script res://scripts/dev/monster_record_selftest.gd
## Expect MONSTER_RECORD_OK.

const R := preload("res://scripts/monster_record.gd")

var failed := false


func _init() -> void:
	var outing: Dictionary = {}
	R.bump(outing, "goblin", "met")
	R.bump(outing, "goblin", "beaten")
	R.bump(outing, "troll", "met")
	R.bump(outing, "troll", "lost")
	R.bump(outing, "", "met")
	R.bump(outing, "goblin", "nonsense")
	var rec: Dictionary = R.merge({}, outing)
	_check("an outing adds up", int(rec.goblin.met) == 1 and int(rec.goblin.beaten) == 1 and int(rec.troll.lost) == 1)
	_check("blank ids and unknown kinds are ignored", not rec.has("") and not rec.goblin.has("nonsense"))
	rec = R.merge(rec, outing)
	_check("a second outing adds on", int(rec.goblin.met) == 2 and int(rec.troll.lost) == 2)
	_check("merge never changes the outing", int(outing.mon.goblin.met) == 1)
	_check("an outing with nothing in it changes nothing", R.merge(rec, {}) == rec)

	var dirty := {"a": {"met": "3", "beaten": -2, "x": 9}, "b": {"met": 0}, "c": 5}
	var c: Dictionary = R.clean(dirty)
	_check("clean keeps whole numbers and drops junk", c.size() == 1 and int(c.a.met) == 3 and int(c.a.beaten) == 0 and not c.a.has("x"))
	_check("clean of a missing save is empty", R.clean(null).is_empty())

	var cat := [{"id": "goblin_queen", "name": "Goblin Queen"}, {"id": "troll", "name": "Troll"}]
	var hist := [
		{"outcome": "lost", "face": "troll", "face_kind": "monster", "bosses": ["Goblin Queen"]},
		{"outcome": "home", "face": "goblin_queen", "face_kind": "monster", "bosses": ["goblin queen", "Nobody"]},
		{"outcome": "lost", "face": "sword", "face_kind": "item", "bosses": []},
	]
	var seeded: Dictionary = R.seed_from_history(hist, cat)
	_check("old saves: who beat you", int(seeded.troll.lost) == 1 and int(seeded.troll.met) == 1)
	_check("old saves: Bosses beaten, by name", int(seeded.goblin_queen.beaten) == 2 and int(seeded.goblin_queen.met) == 2)
	_check("old saves: an item picture is not a monster", not seeded.has("sword"))

	var line: String = R.line(rec, "goblin")
	_check("the journal line has the numbers (%s)" % line, line.contains("2") and not line.contains("{"))
	_check("a monster with no record reads 0", R.line({}, "nobody").contains("0"))

	print("MONSTER_RECORD_FAIL" if failed else "MONSTER_RECORD_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
