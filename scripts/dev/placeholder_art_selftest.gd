extends SceneTree
## Stand-in art: a card with no picture of any kind still shows something (a loud "?"
## tile), and no finished card is wearing the stand-in by accident.
## Run: godot --headless --path . --script res://scripts/dev/placeholder_art_selftest.gd
## Expect PLACEHOLDER_ART_OK.

## Live cards known to have no picture yet. Shrink this list, never grow it quietly.
## lollipop: Common shipped with "?" stand-in; Pixel/Cursor art agent draws the PNG next.
const KNOWN_MISSING := ["fairy_in_a_bottle", "lollipop"]

var failed := false


func _init() -> void:
	_boot.call_deferred()


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main == null:
		_done()
		return
	for i in 10:
		await process_frame
	var art = main.art

	## --- Every finished card has real art. ---
	var wearing: Array = []
	for id in main.items_by_id.keys():
		if str(main.items_by_id[id].get("status", "live")) == "retired":
			continue
		var t = main.tex_by_item.get(id, null)
		if t == null:
			_check("item %s has no picture at all, not even the stand-in" % id, false)
		elif art.is_placeholder(t):
			wearing.append(str(id))
	for id in main.monsters_by_id.keys():
		if str(main.monsters_by_id[id].get("status", "live")) == "retired":
			continue
		var t2 = main.tex_by_monster.get(id, null)
		if t2 == null:
			t2 = art.monster_still(str(id))
		if t2 == null:
			_check("monster %s has no picture at all, not even the stand-in" % id, false)
		elif art.is_placeholder(t2):
			wearing.append(str(id))
	wearing.sort()
	var expected: Array = KNOWN_MISSING.duplicate()
	expected.sort()
	_check("only the known cards wear the stand-in (found %s)" % str(wearing), wearing == expected)

	## --- A card added today, with nothing drawn, is still playable. ---
	main.items_by_id["zz_new_item"] = {"id": "zz_new_item", "name": "Brand New Item", "tier": 1, "status": "todo", "ability": "Block 1."}
	main.monsters_by_id["zz_new_monster"] = {"id": "zz_new_monster", "name": "Brand New Monster", "tier": 1, "status": "todo", "hp": {"base": 3}, "atk": {"base": 1}, "ability": "---"}
	var filled: Array = main._fill_missing_card_art()
	_check("the new item is filled in", filled.has("zz_new_item") and art.is_placeholder(main.tex_by_item.get("zz_new_item")))
	_check("the new monster is filled in", filled.has("zz_new_monster") and art.is_placeholder(main.tex_by_monster.get("zz_new_monster")))
	_check("the wheel gets a picture for the new monster", art.monster_idle("zz_new_monster").size() == 1 and art.is_placeholder(art.monster_still("zz_new_monster")))
	_check("the hand gets a picture for the new item", art.is_placeholder(art.item_tex("zz_new_item")))
	_check("items and monsters get different tiles", art.placeholder("item") != art.placeholder("monster"))
	var img: Image = art.placeholder("item").get_image()
	_check("the tile is 32 by 32 and not blank", img.get_width() == 32 and img.get_height() == 32 and img.get_pixel(16, 6) != img.get_pixel(2, 2))
	_check("a second pass fills nothing new", main._fill_missing_card_art().is_empty())
	_check("a card with real art is never swapped", not art.is_placeholder(main.tex_by_item.get("shield")) and not art.is_placeholder(art.monster_still("goblin")))
	main.items_by_id.erase("zz_new_item")
	main.monsters_by_id.erase("zz_new_monster")
	_done()


func _done() -> void:
	print("PLACEHOLDER_ART_FAIL" if failed else "PLACEHOLDER_ART_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
