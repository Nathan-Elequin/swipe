extends SceneTree
## Crossbow (or any click-then-pick Attack) at Prism: neighbors take the share,
## a Defeat shrinks the wheel, and the Crossbow log must not read the old seat.
## Repro: 6-seat wheel, Prism at index 5, one neighbor dies, wheel size 5.
## Run: godot --headless --path . --script res://scripts/dev/prism_crossbow_selftest.gd
## Expect PRISM_CROSSBOW_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _seat(id: String) -> int:
	return lib.seat_of(id)


func _alive(id: String) -> bool:
	var i: int = _seat(id)
	if i < 0:
		return false
	return int(main.wheel[i].get("hp", 0)) > 0


func _initialize() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var apply_i: int = src.find("func _apply_mark_inner")
	var nxt: int = src.find("\nfunc ", apply_i + 10) if apply_i >= 0 else -1
	var body: String = src.substr(apply_i, nxt - apply_i if nxt > apply_i else 2500)
	if apply_i < 0 or body.find("aim_uid") < 0 or body.find("index = _index_of_seat(aim_uid)") < 0:
		_fail("source: _apply_mark_inner must re-find the aimed seat after _deal_atk_at")
	else:
		_ok("source_rebind")

	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("PRISM_CROSSBOW_FAIL")
		quit(1)
		return
	main = lib.main
	await _case_prism_at_last_seat()

	if fails.is_empty():
		print("PRISM_CROSSBOW_OK")
		quit(0)
	else:
		print("PRISM_CROSSBOW_FAIL (%d)" % fails.size())
		quit(1)


func _case_prism_at_last_seat() -> void:
	## Face Bandit at 0. Prism at 5 (left Neighbor). Prism's other Neighbor is Wizard at 4.
	## Twins live under catalog id `hollow` (name "Twins"); `twins` is not a card id.
	if not lib.stage(["bandit", "anvil", "goblin", "hollow", "wizard", "prism"], "bandit", ["crossbow"]):
		_fail("stage")
		return
	var prism_i: int = _seat("prism")
	var wiz_i: int = _seat("wizard")
	if prism_i != 5:
		_fail("prism should sit at index 5 on a 6-seat wheel, got %d" % prism_i)
		return
	if wiz_i != 4:
		_fail("wizard should sit at index 4, got %d" % wiz_i)
		return
	main.wheel[wiz_i]["hp"] = 2
	main.wheel[wiz_i]["hp_max"] = 2
	main.wheel[wiz_i]["spin_locked"] = true
	main.wheel[prism_i]["hp"] = 8
	main.wheel[prism_i]["hp_max"] = 8
	main.wheel[prism_i]["spin_locked"] = true
	var band_i: int = _seat("bandit")
	main.wheel[band_i]["hp"] = 9
	main.wheel[band_i]["hp_max"] = 9
	main.wheel[band_i]["spin_locked"] = true
	main.hp = 6
	main.blk = 0
	main._refresh()
	var uid: int = lib.uid_of("crossbow")
	if uid < 0:
		_fail("crossbow missing from hand")
		return
	var stuck: String = await lib.act(func() -> void:
		await main._use_item(uid)
		var aim: int = _seat("prism")
		if not main.pending_mark.is_empty() and aim >= 0:
			await main._apply_mark(aim)
	, 60.0)
	if stuck != "":
		_fail("stuck %s" % stuck)
		return
	if _alive("wizard"):
		_fail("wizard Neighbor should die from the shared 4")
		return
	if not _alive("prism"):
		_fail("Prism itself takes 0")
		return
	if main.wheel.size() != 5:
		_fail("wheel should shrink to 5 after the Defeat, got %d" % main.wheel.size())
		return
	if str(main.phase) != "fighting":
		_fail("still fighting Bandit, phase %s" % str(main.phase))
		return
	_ok("prism_last_seat")
