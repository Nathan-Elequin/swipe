extends SceneTree
## Lollipop: Heal equal to the lowest living non-shrouded Monster HP (cap 6).
## Run: godot --headless --path . --script res://scripts/dev/lollipop_selftest.gd
## Expect LOLLIPOP_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("LOLLIPOP_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _catalog_strings())
	code = maxi(code, _echo_tracks())
	code = maxi(code, await _heal_case())
	code = maxi(code, await _heal_keeps_block())
	code = maxi(code, await _cap_at_six())
	code = maxi(code, await _full_hp_still_spent())
	code = maxi(code, await _grey_no_living())
	code = maxi(code, await _shrouded_excluded())
	code = maxi(code, await _echo_freeze())
	code = maxi(code, await _hotbar_digit_updates())
	if code != 0:
		print("LOLLIPOP_FAIL")
		quit(code)
		return
	print("LOLLIPOP_OK")
	quit(0)


func _catalog_strings() -> int:
	var main: Node = lib.main
	var row: Dictionary = main.items_by_id.get("lollipop", {})
	if row.is_empty():
		return _fail("catalog: missing lollipop")
	## B1-37: drop the redundant HP-cap sentence from player-facing Ability; cap stays in code.
	if str(row.get("ability", "")) != "Heal equal to the HP of the lowest-HP Monster.":
		return _fail("catalog: ability mismatch")
	if int(row.get("tier", -1)) != 1 or int(row.get("pool", -1)) != 1:
		return _fail("catalog: want Common tier 1 Pool 1")
	if str(row.get("ops", {}).get("kind", "")) != "lollipop":
		return _fail("catalog: ops.kind must be lollipop")
	print("  ok  catalog_strings")
	return 0


func _echo_tracks() -> int:
	var main: Node = lib.main
	if not main._echo_number_tracks("lollipop"):
		return _fail("echo: lollipop must be in _echo_number_tracks")
	print("  ok  echo_tracks")
	return 0


func _heal_case() -> int:
	## Wheel min is wizard 2 HP. Start at 1 → Heal 2 → 3.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("heal: could not stage")
	var main: Node = lib.main
	main.hp = 1
	main.blk = 0
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "lollipop"))
	if int(view.get("n", 0)) != 2 or not bool(view.get("can_use", false)):
		return _fail("heal: hotbar should show 2 and be usable, got %s" % str(view))
	var uid: int = lib.uid_of("lollipop")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("heal: use stuck")
	if int(main.hp) != 3:
		return _fail("heal: HP should be 3, got %d" % int(main.hp))
	if _has(main, "lollipop"):
		return _fail("heal: card should be spent")
	print("  ok  heal_case")
	return 0


func _heal_keeps_block() -> int:
	## HP 1 + Block 4, min 2 → Heal 2 → HP 3, Block stays 4.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("block: could not stage")
	var main: Node = lib.main
	main.hp = 1
	main.blk = 4
	main._refresh()
	var uid: int = lib.uid_of("lollipop")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("block: use stuck")
	if int(main.hp) != 3:
		return _fail("block: HP should be 3, got %d" % int(main.hp))
	if int(main.blk) != 4:
		return _fail("block: Block must stay 4, got %d" % int(main.blk))
	print("  ok  heal_keeps_block")
	return 0


func _cap_at_six() -> int:
	## Only golems at 9 HP → Heal 9 from 1 → cap 6.
	if not lib.stage(["golem", "golem", "golem", "golem", "golem", "golem"], "golem", ["lollipop"]):
		return _fail("cap: could not stage")
	var main: Node = lib.main
	for i in main.wheel.size():
		main.wheel[i]["hp"] = 9
	main.hp = 1
	main.blk = 0
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "lollipop"))
	if int(view.get("n", 0)) < 7:
		return _fail("cap: hotbar should show live min >= 7, got %s" % str(view.get("n")))
	var uid: int = lib.uid_of("lollipop")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("cap: use stuck")
	if int(main.hp) != 6:
		return _fail("cap: HP must land at 6, got %d" % int(main.hp))
	print("  ok  cap_at_six")
	return 0


func _full_hp_still_spent() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("full: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var uid: int = lib.uid_of("lollipop")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("full: use stuck")
	if int(main.hp) != 6:
		return _fail("full: HP should stay 6, got %d" % int(main.hp))
	if _has(main, "lollipop"):
		return _fail("full: card should still be spent")
	print("  ok  full_hp_still_spent")
	return 0


func _grey_no_living() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("grey: could not stage")
	var main: Node = lib.main
	for i in main.wheel.size():
		main.wheel[i]["hp"] = 0
	main.hp = 4
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "lollipop"))
	if bool(view.get("can_use", true)):
		return _fail("grey: can_use must be false with no living Monsters")
	if str(view.get("number", "x")) != "":
		return _fail("grey: number should be empty when unusable, got '%s'" % str(view.get("number")))
	print("  ok  grey_no_living")
	return 0


func _shrouded_excluded() -> int:
	if not lib.stage(["golem", "phantom", "wizard", "golem", "wizard", "golem"], "golem", ["lollipop"]):
		return _fail("shroud: could not stage")
	var main: Node = lib.main
	var phantom_uid: int = int(main.wheel[1].get("seat_uid", -1))
	main.wheel[0]["hp"] = 8
	main.wheel[0]["shroud_from"] = []
	main.wheel[0]["shroud_seen"] = true
	main.wheel[1]["hp"] = 6
	main.wheel[1]["shroud_from"] = []
	main.wheel[1]["shroud_seen"] = true
	for i in [2, 4]:
		main.wheel[i]["hp"] = 1
		main.wheel[i]["shroud_from"] = [phantom_uid]
		main.wheel[i]["shroud_seen"] = false
		main.wheel[i]["phantom_shroud"] = true
	for i in [3, 5]:
		main.wheel[i]["hp"] = 8
		main.wheel[i]["shroud_from"] = []
		main.wheel[i]["shroud_seen"] = true
	main.hp = 3
	main._refresh()
	if not main._monster_shrouded(main.wheel[2]):
		return _fail("shroud: wizard should be shrouded")
	var min_hp: int = main._miasma_min_hp()
	if min_hp != 6:
		return _fail("shroud: _miasma_min_hp should be 6 (skip shrouded 1s), got %d" % min_hp)
	var view: Dictionary = main._item_view(_find(main, "lollipop"))
	if int(view.get("n", 0)) != 6:
		return _fail("shroud: hotbar digit should be 6, got %s" % str(view.get("n")))
	print("  ok  shrouded_excluded")
	return 0


func _echo_freeze() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("echo: could not stage")
	var main: Node = lib.main
	main.hp = 2
	main.blk = 0
	var it: Dictionary = _find(main, "lollipop")
	it["echo_frozen_n"] = 4
	for i in main.wheel.size():
		main.wheel[i]["hp"] = 9
	main._refresh()
	var view: Dictionary = main._item_view(it)
	if int(view.get("n", 0)) != 4:
		return _fail("echo: view must show frozen 4, got %s" % str(view.get("n")))
	var uid: int = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("echo: use stuck")
	if int(main.hp) != 6:
		return _fail("echo: Heal frozen 4 from 2 should be 6, got HP %d" % int(main.hp))
	print("  ok  echo_freeze")
	return 0


func _hotbar_digit_updates() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lollipop"]):
		return _fail("digit: could not stage")
	var main: Node = lib.main
	main.hp = 4
	main._refresh()
	var before: int = int(main._item_view(_find(main, "lollipop")).get("n", 0))
	if before != 2:
		return _fail("digit: start min should be wizard 2, got %d" % before)
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "wizard":
			main.wheel[i]["hp"] = 0
	main._refresh()
	var after: int = int(main._item_view(_find(main, "lollipop")).get("n", 0))
	if after != 7:
		return _fail("digit: after wizard deaths min should be 7, got %d" % after)
	print("  ok  hotbar_digit_updates")
	return 0


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _has(main: Node, id: String) -> bool:
	return not _find(main, id).is_empty()


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1
