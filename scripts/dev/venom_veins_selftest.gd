extends SceneTree
## Venom Veins: unplayable Keep. On Spin, Poison a random living Enemy for missing HP, and stay.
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
	code = maxi(code, await _no_fire_on_hp_lost())
	code = maxi(code, await _full_hp_spin_skips())
	code = maxi(code, await _missing_hp_spin_poisons())
	code = maxi(code, await _both_copies_on_spin())
	code = maxi(code, _soup_keep_and_unplayable())
	code = maxi(code, _slash_hook_wired())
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


func _no_fire_on_hp_lost() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("hp_lost: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(2)):
		return _fail("hp_lost: bleed stuck")
	if _poison_total(main) != 0:
		return _fail("hp_lost: losing HP must not Poison, got %d" % _poison_total(main))
	if not _has(main, "venom_veins"):
		return _fail("hp_lost: Venom Veins should stay")
	print("  ok  no_fire_on_hp_lost")
	return 0


func _full_hp_spin_skips() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("full: could not stage")
	var main: Node = lib.main
	main.hp = main.HP_MAX
	main.blk = 0
	main.phase = "fighting"
	main._refresh()
	if not await lib.run(func() -> void: await main._apply_venom_veins_on_spin()):
		return _fail("full: on_spin stuck")
	if _poison_total(main) != 0:
		return _fail("full: full HP must not fire, got Poison %d" % _poison_total(main))
	if not _has(main, "venom_veins"):
		return _fail("full: should stay")
	print("  ok  full_hp_spin_skips")
	return 0


func _missing_hp_spin_poisons() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("missing: could not stage")
	var main: Node = lib.main
	main.hp = 3
	main.blk = 0
	main.phase = "fighting"
	main._refresh()
	if main._missing_hp() != 3:
		return _fail("missing: want missing 3, got %d" % main._missing_hp())
	if not await lib.run(func() -> void: await main._apply_venom_veins_on_spin()):
		return _fail("missing: on_spin stuck")
	if _poison_total(main) != 3:
		return _fail("missing: total Poison should be 3, got %d" % _poison_total(main))
	if _poisoned_seats(main) != 1:
		return _fail("missing: exactly one Enemy should be poisoned, got %d" % _poisoned_seats(main))
	if not _has(main, "venom_veins"):
		return _fail("missing: Venom Veins should stay")
	print("  ok  missing_hp_spin_poisons")
	return 0


func _both_copies_on_spin() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins", "venom_veins"]):
		return _fail("copies: could not stage")
	var main: Node = lib.main
	main.hp = 3
	main.blk = 0
	main.phase = "fighting"
	main._refresh()
	if not await lib.run(func() -> void: await main._apply_venom_veins_on_spin()):
		return _fail("copies: on_spin stuck")
	if _poison_total(main) != 6:
		return _fail("copies: both should fire, total Poison 6, got %d" % _poison_total(main))
	if _count(main, "venom_veins") != 2:
		return _fail("copies: both cards should stay, got %d" % _count(main, "venom_veins"))
	print("  ok  both_copies_on_spin")
	return 0


func _soup_keep_and_unplayable() -> int:
	var main: Node = lib.main
	var it: Dictionary = main._make_item("venom_veins")
	if not bool(main._item_has_keep(it)):
		return _fail("soup: Venom Veins should count as Keep for soup")
	it["keeps"] = true
	it["pack_tier"] = 2
	it["junk"] = false
	if SoupRules.pays(it) != 1:
		return _fail("soup: want 1 pip, got %d" % SoupRules.pays(it))
	var view: Dictionary = main._item_view(it)
	if bool(view.get("can_use", true)):
		return _fail("unplayable: can_use should be false")
	print("  ok  soup_keep_and_unplayable")
	return 0


func _slash_hook_wired() -> int:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var fn_i: int = src.find("func _apply_venom_veins_on_spin")
	if fn_i < 0:
		return _fail("slash: missing _apply_venom_veins_on_spin")
	var body: String = src.substr(fn_i, 1800)
	if body.find("_play_venom_veins_slash") < 0:
		return _fail("slash: on_spin should call _play_venom_veins_slash")
	var slash_i: int = src.find("func _play_venom_veins_slash")
	if slash_i < 0:
		return _fail("slash: missing _play_venom_veins_slash")
	var slash_body: String = src.substr(slash_i, 1200)
	if slash_body.find("ability_slash.play") < 0:
		return _fail("slash: ability_slash.play not wired")
	if slash_body.find("Poison +%d") < 0:
		return _fail("slash: missing Poison +N line")
	if src.find("_venom_veins_on_hp_lost") >= 0:
		return _fail("slash: retire _venom_veins_on_hp_lost")
	print("  ok  slash_hook_wired")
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
