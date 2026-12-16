extends SceneTree
## Venom Veins: unplayable, spray living Neighbors on real HP lost, then discard.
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
	code = maxi(code, await _spray_hearts())
	code = maxi(code, await _overkill_uses_hearts())
	code = maxi(code, await _wait_if_no_neighbor())
	code = maxi(code, await _both_copies())
	if code != 0:
		print("VENOM_VEINS_FAIL")
		quit(code)
		return
	print("VENOM_VEINS_OK")
	quit(0)


func _spray_hearts() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("spray: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var left: int = _left_of(main)
	var right: int = _right_of(main)
	if left < 0 or right < 0:
		return _fail("spray: missing Neighbors")
	if not await lib.run(func() -> void: await main._bleed(2)):
		return _fail("spray: bleed stuck")
	if _poison(main, left) != 2 or _poison(main, right) != 2:
		return _fail("spray: Neighbors should each have Poison 2, got %d / %d" % [_poison(main, left), _poison(main, right)])
	if _poison(main, main.facing_index) != 0:
		return _fail("spray: facing enemy should not gain Poison")
	if _has(main, "venom_veins"):
		return _fail("spray: Venom Veins should have left")
	print("  ok  spray_hearts")
	return 0


func _overkill_uses_hearts() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins"]):
		return _fail("overkill: could not stage")
	var main: Node = lib.main
	main.hp = 2
	main.blk = 0
	main._refresh()
	var left: int = _left_of(main)
	var right: int = _right_of(main)
	## Event size 5, hearts actually removed 2 — do not drop HP to 0 in this case.
	if not await lib.run(func() -> void: await main._note_hp_lost(5, 2)):
		return _fail("overkill: hook stuck")
	if _poison(main, left) != 2 or _poison(main, right) != 2:
		return _fail("overkill: Poison should be hearts removed (2), got %d / %d" % [_poison(main, left), _poison(main, right)])
	print("  ok  overkill_uses_hearts")
	return 0


func _wait_if_no_neighbor() -> int:
	if not lib.stage(["golem"], "golem", ["venom_veins"]):
		return _fail("wait: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(1)):
		return _fail("wait: bleed stuck")
	if not _has(main, "venom_veins"):
		return _fail("wait: should stay when there is no Neighbor")
	if _poison(main, main.facing_index) != 0:
		return _fail("wait: facing should not gain Poison")
	print("  ok  wait_if_no_neighbor")
	return 0


func _both_copies() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["venom_veins", "venom_veins"]):
		return _fail("copies: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var left: int = _left_of(main)
	var right: int = _right_of(main)
	if not await lib.run(func() -> void: await main._bleed(3)):
		return _fail("copies: bleed stuck")
	if _poison(main, left) != 6 or _poison(main, right) != 6:
		return _fail("copies: both should spray, Poison 6, got %d / %d" % [_poison(main, left), _poison(main, right)])
	if _has(main, "venom_veins"):
		return _fail("copies: both cards should have left")
	print("  ok  both_copies")
	return 0


func _left_of(main: Node) -> int:
	var n: int = main.wheel.size()
	if n < 2:
		return -1
	return (int(main.facing_index) + n - 1) % n


func _right_of(main: Node) -> int:
	var n: int = main.wheel.size()
	if n < 2:
		return -1
	return (int(main.facing_index) + 1) % n


func _poison(main: Node, seat: int) -> int:
	if seat < 0 or seat >= main.wheel.size():
		return -1
	return int(main.wheel[seat].get("poison", 0))


func _has(main: Node, id: String) -> bool:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return true
	return false


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1
