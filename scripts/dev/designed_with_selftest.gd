extends SceneTree
## B04 "Designed with": the card field, the journal line and the workshop cabinet's list.
## Run: godot --headless --path . --script res://scripts/dev/designed_with_selftest.gd
## Expect DESIGNED_WITH_OK.

const DW := preload("res://scripts/designed_with.gd")

var failed := false


func _init() -> void:
	_check("plain card has no line", DW.of({"id": "sai"}) == "" and DW.journal_line({"id": "sai"}) == "")
	_check("blank field is a plain card", DW.journal_line({"designed_with": "   "}) == "")
	_check("nickname is cleaned", DW.of({"designed_with": "  Moss \n  Biscuit "}) == "Moss Biscuit")
	_check("nickname is kept short", DW.of({"designed_with": "x".repeat(60)}).length() == DW.MAX_LEN)
	_check("journal line", DW.journal_line({"designed_with": "Moss"}) == "Designed with Moss.")
	var cat := {
		"items": [
			{"id": "b", "name": "Zither", "status": "live", "designed_with": "Ann"},
			{"id": "a", "name": "Anvil", "status": "live", "designed_with": "Bo"},
			{"id": "c", "name": "Cup", "status": "live"},
			{"id": "d", "name": "Secret", "status": "todo", "designed_with": "Cy"},
		],
		"monsters": [
			{"id": "m", "name": "Mole", "call_name": "Mr Mole", "status": "live", "designed_with": "Di"},
		],
	}
	var list: Array = DW.cards(cat)
	_check("only live designed cards", list.size() == 3)
	_check("items first, by name", list.size() == 3 and list[0]["name"] == "Anvil" and list[1]["name"] == "Zither" and list[2]["kind"] == "monster")
	_check("monster uses its shown name", list.size() == 3 and list[2]["name"] == "Mr Mole")
	var text: String = DW.cabinet_text(cat)
	_check("cabinet lists cards", text.find("Anvil, designed with Bo") >= 0 and text.find("Secret") < 0)
	_check("empty cabinet says so", DW.cabinet_text({}).find("Nothing on these shelves yet.") >= 0)
	## The real catalog loads and nothing in it breaks the list.
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	_check("real catalog reads", typeof(real) == TYPE_DICTIONARY and typeof(DW.cards(real)) == TYPE_ARRAY)
	print("DESIGNED_WITH_FAIL" if failed else "DESIGNED_WITH_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
