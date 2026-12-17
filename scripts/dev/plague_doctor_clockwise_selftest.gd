extends SceneTree
## Plague Doctor Outbreak hits living monsters clockwise from the seat after him.
## Run: godot --headless --path . --script res://scripts/dev/plague_doctor_clockwise_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "PLAGUE_DOCTOR_CLOCKWISE_OK"
const FAIL_MARK := "PLAGUE_DOCTOR_CLOCKWISE_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _source_wired())
	code = maxi(code, await _order_from_nonzero_seat())
	code = maxi(code, await _skips_dead_keeps_targets())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _plague_doctor_sweep_indices(") < 0:
		return _fail("source: missing _plague_doctor_sweep_indices")
	var apply_i: int = src.find("func _apply_plague_doctor_on_spin(")
	if apply_i < 0:
		return _fail("source: missing _apply_plague_doctor_on_spin")
	var apply_body: String = src.substr(apply_i, 1200)
	if apply_body.find("_plague_doctor_sweep_indices(pd)") < 0:
		return _fail("source: apply must walk _plague_doctor_sweep_indices")
	if apply_body.find("for i in wheel.size():") >= 0 and apply_body.find("_add_monster_poison") >= 0:
		## Old array-index sweep must not remain in the poison loop.
		var poison_i: int = apply_body.find("_add_monster_poison")
		var loop_i: int = apply_body.find("for i in wheel.size():")
		if loop_i >= 0 and loop_i < poison_i:
			return _fail("source: apply still poisons in 0..n-1 array order")
	if src.find("_order_clockwise(targets, (pd + 1) % n)") < 0:
		return _fail("source: sweep must use _order_clockwise from seat after pd")
	print("  ok  source_wired")
	return 0


func _order_from_nonzero_seat() -> int:
	## PD at seat 2 (non-zero). Clockwise next is 3, then around, PD last.
	if not lib.stage(
		["goblin", "skeleton", "plague_doctor", "bandit", "wizard", "cultist"],
		"goblin",
		[]
	):
		return _fail("order: could not stage")
	var main: Node = lib.main
	var pd: int = _find_id(main, "plague_doctor")
	if pd != 2:
		return _fail("order: expected plague_doctor at seat 2, got %d" % pd)
	var got: Array = main._plague_doctor_sweep_indices(pd)
	var want: Array = [3, 4, 5, 0, 1, 2]
	if not _same_ints(got, want):
		return _fail("order: expected %s, got %s" % [str(want), str(got)])
	print("  ok  order_from_nonzero_seat")
	return 0


func _skips_dead_keeps_targets() -> int:
	if not lib.stage(
		["goblin", "skeleton", "plague_doctor", "bandit", "wizard", "cultist"],
		"goblin",
		[]
	):
		return _fail("targets: could not stage")
	var main: Node = lib.main
	var pd: int = _find_id(main, "plague_doctor")
	if pd < 0:
		return _fail("targets: missing plague_doctor")
	## Kill the seat immediately clockwise of PD so the sweep starts later.
	## spin_locked so a later refresh cannot restore catalog HP onto that seat.
	var next_seat: int = (pd + 1) % main.wheel.size()
	main.wheel[next_seat]["hp"] = 0
	main.wheel[next_seat]["spin_locked"] = true
	var got: Array = main._plague_doctor_sweep_indices(pd)
	var want: Array = [4, 5, 0, 1, 2]
	if not _same_ints(got, want):
		return _fail("targets: expected %s after dead next seat, got %s" % [str(want), str(got)])
	## Same living set as a 0..n-1 scan would hit — order differs only.
	var scan: Array = []
	for i in main.wheel.size():
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		if int(main.wheel[i].get("hp", 0)) <= 0:
			continue
		scan.append(i)
	if got.size() != scan.size():
		return _fail("targets: sweep size %d != scan size %d" % [got.size(), scan.size()])
	for i in scan:
		if not got.has(i):
			return _fail("targets: sweep missing seat %d" % int(i))
	## Run the real on-spin path once: every living monster (and the player) still +1.
	main.player_poison = 0
	for i in main.wheel.size():
		if str(main.wheel[i].get("kind", "")) == "monster":
			main.wheel[i]["poison"] = 0
	if not await lib.run(func() -> void: await main._apply_plague_doctor_on_spin()):
		return _fail("targets: apply stuck")
	if int(main.player_poison) != 1:
		return _fail("targets: player poison should be 1, got %d" % int(main.player_poison))
	for i in got:
		var dose: int = int(main._poison_of(main.wheel[i]))
		if dose != 1:
			return _fail("targets: seat %d poison should be 1, got %d" % [int(i), dose])
	if int(main._poison_of(main.wheel[next_seat])) != 0:
		return _fail("targets: dead next seat should stay at 0 poison")
	print("  ok  skips_dead_keeps_targets")
	return 0


func _find_id(main: Node, id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _same_ints(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if int(a[i]) != int(b[i]):
			return false
	return true


func _fail(msg: String) -> int:
	print("FAIL ", msg)
	return 1
