extends SceneTree
## Boss rule banners: every Boss in play has a line, and each is due once, in seat order.
## Run: godot --headless --path . --script res://scripts/dev/boss_rules_selftest.gd
## Expect BOSS_RULES_OK.

const R := preload("res://scripts/boss_rules.gd")

var failed := false


func _init() -> void:
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var live: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	var in_play: Dictionary = {}
	if typeof(live) == TYPE_DICTIONARY:
		for id in live.get("monsters", []):
			in_play[str(id)] = true
	var bosses := 0
	if typeof(cat) == TYPE_DICTIONARY:
		for m in cat.get("monsters", []):
			if typeof(m) != TYPE_DICTIONARY or int(m.get("tier", 0)) != 3:
				continue
			var id: String = str(m.get("id", ""))
			if not in_play.has(id):
				continue
			bosses += 1
			_check("a rule line for %s" % id, R.line(id) != "")
			_check("%s line starts with its name" % id, R.line(id).begins_with(str(m.get("name", "")) + ":"))
	_check("found the Bosses", bosses > 0)
	_check("Dragon line", R.line("dragon") == "Dragon: Block does nothing.")
	_check("nothing on the wheel, nothing due", R.due([], {}) == "")
	_check("first Boss in seat order", R.due(["lich", "dragon"], {}) == "lich")
	_check("said once, never again", R.due(["lich", "dragon"], {"lich": true}) == "dragon")
	_check("all said", R.due(["lich", "dragon"], {"lich": true, "dragon": true}) == "")
	_check("a monster with no line is skipped", R.due(["golem", "dragon"], {}) == "dragon")
	print("BOSS_RULES_FAIL" if failed else "BOSS_RULES_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
