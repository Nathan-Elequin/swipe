extends SceneTree
## Used items count: a new item earns its place on the trophy board by being played.
## Run: godot --headless --path . --script res://scripts/dev/shelf_rules_selftest.gd
## Expect SHELF_RULES_OK.

const R := preload("res://scripts/shelf_rules.gd")
const RUN_RECORD := preload("res://scripts/run_record.gd")

var failed := false


func _init() -> void:
	## --- Used, then the dungeon is cleared. ---
	var o := {}
	R.note_used(o, _row("sledgehammer"))
	_check("used alone earns nothing yet", R.earned(o).is_empty() and not R.is_earned(o, "sledgehammer"))
	var got: Array = R.dungeon_cleared(o)
	_check("used then cleared counts", got == ["sledgehammer"] and R.is_earned(o, "sledgehammer"))
	_check("a second clear does not earn it again", R.dungeon_cleared(o).is_empty() and R.earned(o).size() == 1)
	R.note_used(o, _row("sledgehammer"))
	_check("using an earned item again changes nothing", R.dungeon_cleared(o).is_empty() and R.earned(o).size() == 1)

	## --- Used, then died. ---
	o = {}
	R.note_used(o, _row("sai"))
	R.lost(o)
	_check("used then died does not count", R.earned(o).is_empty() and R.dungeon_cleared(o).is_empty())
	o = {}
	R.note_used(o, _row("sai"))
	R.dungeon_cleared(o)
	R.note_used(o, _row("net"))
	R.lost(o)
	_check("dying loses what was earned earlier in the outing too", R.earned(o).is_empty() and R.extra(o, []).is_empty())

	## --- The last hit on a Boss counts at once. ---
	o = {}
	R.note_used(o, _row("shield"))
	R.note_used(o, _row("crossbow"))
	_check("Boss last hit goes straight into the list", R.boss_beaten(o) == "crossbow" and R.earned(o) == ["crossbow"])
	_check("only the item that landed it", not R.is_earned(o, "shield"))
	_check("the same Boss kill is not counted twice", R.boss_beaten(o) == "")
	got = R.dungeon_cleared(o)
	_check("the clear then adds the rest, once each", got == ["shield"] and R.earned(o) == ["crossbow", "shield"])
	o = {}
	R.note_used(o, _row("crossbow"))
	R.note_used(o, _row("marble", true))
	_check("a Boss kill by a token credits nothing", R.boss_beaten(o) == "" and R.earned(o).is_empty())

	## --- What never counts. ---
	o = {}
	R.note_used(o, _row("marble", true))
	R.note_used(o, _row("tithe_lantern"))
	R.note_used(o, _row("fangs", false, true))
	R.note_used(o, _row(""))
	_check("tokens and curses never count", not R.counts(_row("marble", true)))
	_check("Grandpa's Lantern never counts", not R.counts(_row("tithe_lantern")))
	_check("an item already brought home is not earned again", not R.counts(_row("fangs", false, true)))
	_check("none of them reach the list", R.dungeon_cleared(o).is_empty() and R.earned(o).is_empty())

	## --- No double counting with an unused copy carried home. ---
	o = {}
	R.note_used(o, _row("sai"))
	R.note_used(o, _row("net"))
	R.dungeon_cleared(o)
	_check("an earned item also in the hand is not added again", R.extra(o, ["sai", "shield"]) == ["net"])
	_check("with an empty hand both come home", R.extra(o, []) == ["net", "sai"])
	var bank: Array = ["sai", "shield"]
	bank.append_array(R.extra(o, bank))
	var seen := {}
	var twice := false
	for id in bank:
		if seen.has(id):
			twice = true
		seen[id] = true
	_check("the ids banked hold each item once", not twice and bank.size() == 3)

	## --- Old saves and the tutorial: an outing with no list. ---
	var old := {"open": true, "used": {}}
	_check("reading an old outing gives nothing and adds nothing", R.earned(old).is_empty() and R.extra(old, ["sai"]).is_empty() and not old.has(R.KEY))
	R.note_used(old, _row("sai"))
	_check("an old outing starts its list on the first use", R.dungeon_cleared(old) == ["sai"])
	var broken := {"shelf": {"used": 3}}
	R.note_used(broken, _row("sai"))
	_check("a damaged list is repaired, not crashed on", R.dungeon_cleared(broken) == ["sai"])

	## --- The list survives the rest room save (a deep copy of the outing). ---
	o = {}
	R.note_used(o, _row("sai"))
	R.dungeon_cleared(o)
	R.note_used(o, _row("net"))
	var saved: Dictionary = bytes_to_var(var_to_bytes(o.duplicate(true)))
	_check("saved and loaded: earned kept", R.earned(saved) == ["sai"])
	_check("saved and loaded: the item in play still waits for its clear", R.dungeon_cleared(saved) == ["net"])

	## --- Words. ---
	_check("one item is named", R.toast(["Sledgehammer"]).find("Sledgehammer") >= 0)
	_check("several are counted", R.toast(["Sai", "Net", "Fangs"]).find("3") >= 0)
	_check("nothing earned says nothing", R.toast([]) == "")
	_check("no 'ATK' in the words", R.toast(["Sai"]).find("ATK") < 0 and R.used_name("Sai").find("ATK") < 0)

	## --- The postcard lists them under what came home, marked "(used)". ---
	var rec: Dictionary = RUN_RECORD.build({
		"outcome": "home", "area": "Verdant Hollow", "dungeons": 2,
		"items": ["Shield", "Sai", "Net"], "new": ["Sai", "Net"], "used": ["Net"],
	})
	var list: String = RUN_RECORD.item_list(rec)
	_check("used finds are marked on the postcard", list.find(R.used_name("Net")) >= 0)
	_check("carried new finds keep their own mark", list.find(R.used_name("Sai")) < 0 and list.find("Sai") >= 0)
	_check("a record with no used list still reads", RUN_RECORD.item_list(RUN_RECORD.build({"outcome": "home", "items": ["Shield"]})) == "Shield")
	var lost_rec: Dictionary = RUN_RECORD.build({"outcome": "lost", "items": ["Sai"], "new": ["Sai"], "used": ["Sai"]})
	_check("a lost outing never lists used finds", (lost_rec.get("used", []) as Array).is_empty())

	print("SHELF_RULES_FAIL" if failed else "SHELF_RULES_OK")
	quit(1 if failed else 0)


func _row(id: String, junk: bool = false, on_shelf: bool = false) -> Dictionary:
	return {"id": id, "junk": junk, "on_shelf": on_shelf}


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
