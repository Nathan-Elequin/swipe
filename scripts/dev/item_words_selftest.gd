extends SceneTree
## Words under item pictures: built from card data, short, and on only while new.
## Run: godot --headless --path . --script res://scripts/dev/item_words_selftest.gd
## Expect ITEM_WORDS_OK.

const W := preload("res://scripts/item_words.gd")

var failed := false


func _init() -> void:
	_check("first outing shows", W.shown("auto", 1))
	_check("last new outing shows", W.shown("auto", W.FIRST_OUTINGS))
	_check("after that, off", not W.shown("auto", W.FIRST_OUTINGS + 1))
	_check("Settings on wins", W.shown("on", 40))
	_check("Settings off wins", not W.shown("off", 0))
	_check("modes cycle", W.next_mode("auto") == "on" and W.next_mode("on") == "off" and W.next_mode("off") == "auto")
	_check("unknown mode goes on", W.next_mode("x") == "on")

	var knife := {"name": "Throwing Knife", "log_hint": "3 damage, or nick 1", "ops": {"kind": "choose", "options": [
		{"atk": 3, "id": "throw", "keep": false}, {"atk": 1, "id": "nick", "keep": true}]}}
	_check("a choice reads like the card", W.line(knife) == "3 Attack, or 1 and Keep")
	_check("short log line used", W.line({"name": "Shield", "log_hint": "Gain 4 Block", "ops": {"kind": "blk", "n": 4}}) == "Gain 4 Block")
	_check("long log line falls back to the number", W.line({"name": "Rust", "log_hint": "Gain 2 Block, Lose 1 HP. Whenever you Gain Block, Gain 1 Rust.", "ops": {"kind": "blk", "n": 2}}) == "2 Block")
	_check("log line that is only the name is skipped", W.line({"name": "Shrapnel Gun", "log_hint": "Shrapnel Gun", "ops": {"kind": "shrapnel_gun"}}) == "")
	_check("heal number", W.line({"name": "X", "log_hint": "", "ops": {"kind": "heal", "n": 2}}) == "Heal 2")
	_check("nothing to say, says nothing", W.line({"name": "X", "log_hint": "", "ops": {"kind": "polymorph"}}) == "")
	_check("no shorthand", W.line({"name": "X", "log_hint": "BLK 4 then ATK 2", "ops": {}}) == "Block 4 then Attack 2")

	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(cat) == TYPE_DICTIONARY:
		for row in cat.get("items", []):
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var t: String = W.line(row)
			_check("%s fits" % str(row.get("id", "")), t.length() <= W.MAX_CHARS)
			_check("%s has no ATK" % str(row.get("id", "")), t.find("ATK") < 0 and t.find("BLK") < 0)
	print("ITEM_WORDS_FAIL" if failed else "ITEM_WORDS_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
