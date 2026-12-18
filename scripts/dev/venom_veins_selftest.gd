extends SceneTree
## Venom Veins: unplayable Keep. Poison one random living monster on real HP lost, and stay.
## Run: godot --headless --path . --script res://scripts/dev/venom_veins_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("VENOM_VEINS_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, await _spray_one_random())
	code = maxi(code, await _fires_again())
	code = maxi(code, await _overkill_uses_hearts())
	code = maxi(code, await _wait_if_no_living())
	code = maxi(code, await _both_copies())
	code = maxi(code, _soup_keep_one_pip())
	if code != 0:
		print("VENOM_VEINS_FAIL")
		quit(code)
		return
	print("VENOM_VEINS_OK")
	quit(0)


func _poison_total(main: Node) -> int:
	var n := 0
	for i in main.wheel.size():
		n += _poison(main, i)
	return n


func _poisoned_seats(main: Node) -> int:
	var n := 0
	for i in main.wheel.size():
		if _poison(main, i) > 0:
			n += 1
	return n


func _spray_one_random() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("spray: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(2)):
		return _fail("spray: bleed stuck")
	if _poison_total(main) != 2:
		return _fail("spray: total Poison should be 2, got %d" % _poison_total(main))
	if _poisoned_seats(main) != 1:
		return _fail("spray: exactly one monster should be poisoned, got %d" % _poisoned_seats(main))
	if not _has(main, "venom_veins"):
		return _fail("spray: Venom Veins should stay")
	print("  ok  spray_one_random")
	return 0


func _fires_again() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("again: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(1)):
		return _fail("again: first bleed stuck")
	if not await lib.run(func() -> void: await main._bleed(1)):
		return _fail("again: second bleed stuck")
	if _poison_total(main) != 2:
		return _fail("again: two hits should Poison 2 total, got %d" % _poison_total(main))
	if not _has(main, "venom_veins"):
		return _fail("again: should still be in hand")
	print("  ok  fires_again")
	return 0


func _overkill_uses_hearts() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("overkill: could not stage")
	var main: Node = lib.main
	main.hp = 2
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(5, 2)):
		return _fail("overkill: hook stuck")
	if _poison_total(main) != 2:
		return _fail("overkill: Poison should be hearts removed (2), got %d" % _poison_total(main))
	if not _has(main, "venom_veins"):
		return _fail("overkill: should stay")
	print("  ok  overkill_uses_hearts")
	return 0


func _wait_if_no_living() -> int:
	if not lib.stage(["golem"], "golem", ["venom_veins"]):
		return _fail("wait: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main.wheel[main.facing_index]["hp"] = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("wait: hook stuck")
	if not _has(main, "venom_veins"):
		return _fail("wait: should stay when no living monster")
	if _poison_total(main) != 0:
		return _fail("wait: nobody should gain Poison")
	print("  ok  wait_if_no_living")
	return 0


func _both_copies() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins", "venom_veins"]):
		return _fail("copies: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(3)):
		return _fail("copies: bleed stuck")
	if _poison_total(main) != 6:
		return _fail("copies: both should fire, total Poison 6, got %d" % _poison_total(main))
	if _count(main, "venom_veins") != 2:
		return _fail("copies: both cards should stay, got %d" % _count(main, "venom_veins"))
	print("  ok  both_copies")
	return 0


func _soup_keep_one_pip() -> int:
	var main: Node = lib.main
	var it: Dictionary = main._make_item("venom_veins")
	if not bool(main._item_has_keep(it)):
		return _fail("soup: Venom Veins should count as Keep for soup")
	it["keeps"] = true
	it["pack_tier"] = 2
	it["junk"] = false
	if SoupRules.pays(it) != 1:
		return _fail("soup: want 1 pip, got %d" % SoupRules.pays(it))
	print("  ok  soup_keep_one_pip")
	return 0


func _poison(main: Node, seat: int) -> int:
	if seat < 0 or seat >= main.wheel.size():
		return -1
	return int(main.wheel[seat].get("poison", 0))


func _has(main: Node, id: String) -> bool:
	return _count(main, id) > 0


func _count(main: Node, id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			n += 1
	return n


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1
