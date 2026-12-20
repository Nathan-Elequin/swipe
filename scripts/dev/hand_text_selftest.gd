extends SceneTree
## "Copy my hand": the words put on the clipboard for a fight.
## Run: godot --headless --path . --script res://scripts/dev/hand_text_selftest.gd
## Expect HAND_TEXT_OK.

const H := preload("res://scripts/hand_text.gd")

var failed := false


func _init() -> void:
	var text: String = H.compose({
		"hp": 4, "moves": 2,
		"monsters": [
			{"name": "Goblin", "hp": 3, "atk": 2, "facing": true},
			{"name": "Bat", "hp": 1, "atk": 1, "facing": false},
		],
		"items": [
			{"name": "Sai", "kind": "ATK", "n": "3"},
			{"name": "Shield", "kind": "BLK", "n": "2", "spent": true},
			{"name": "Rope", "kind": "FLEE", "n": ""},
			{"name": "Secret", "kind": "ATK", "n": "9", "hidden": true},
		],
	})
	_check("asks the question", text.find("What would you do here?") >= 0)
	_check("my HP and Moves", text.find("4 HP, 2 Moves") >= 0)
	_check("facing monster marked", text.find("Goblin: 3 HP, 2 Attack (facing me)") >= 0)
	_check("other monster plain", text.find("Bat: 1 HP, 1 Attack") >= 0 and text.find("Bat: 1 HP, 1 Attack (") < 0)
	_check("attack item", text.find("Sai (Attack 3)") >= 0)
	_check("used block item", text.find("Shield (Block 2), used") >= 0)
	_check("no number, name only", text.find("  Rope\n") >= 0 or text.ends_with("  Rope"))
	_check("shrouded item stays hidden", text.find("Secret") < 0 and text.find("Something hidden") >= 0)
	_check("where to play", text.find("spinheritance-playtest") >= 0)
	_check("never ATK", text.find("ATK") < 0)
	var empty: String = H.compose({"hp": 1, "moves": 0, "monsters": [], "items": []})
	_check("empty says Nothing", empty.count("Nothing") == 2)
	print("HAND_TEXT_FAIL" if failed else "HAND_TEXT_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
