extends SceneTree
## Cleaver: Attack 3 once, then repeat while facing HP > yours. No overkill onto the player.
## Run: godot --headless --path . --script res://scripts/dev/cleaver_loop_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _use() -> String:
	var uid: int = lib.uid_of("cleaver")
	if uid < 0:
		return "cleaver not in hand"
	return await lib.act(func() -> void: await main._use_item(uid), 60.0)


func _face_hp() -> int:
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return -1
	return int(main.wheel[main.facing_index].get("hp", -1))


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("CLEAVER_LOOP_FAIL")
		quit(1)
		return
	main = lib.main
	var ops: Dictionary = main.items_by_id.get("cleaver", {}).get("ops", {})
	if str(ops.get("kind", "")) != "atk_cleave_until" or int(ops.get("n", 0)) != 3:
		_fail("ops should be atk_cleave_until n=3, got %s" % str(ops))
	var ability: String = str(main.items_by_id.get("cleaver", {}).get("ability", ""))
	if ability.find("Attack 3") < 0 or ability.find("Repeat if") < 0:
		_fail("ability should name Attack 3 + Repeat if: %s" % ability)
	await _case_equal_stop()
	await _case_two_hits_defeat()
	await _case_already_leq()
	await _case_leq_after_one()
	await _case_preview_leq()
	if fails.is_empty():
		print("CLEAVER_LOOP_OK")
		quit(0)
	else:
		print("CLEAVER_LOOP_FAIL (%d)" % fails.size())
		quit(1)


func _case_equal_stop() -> void:
	## Enemy 6, you 3: one hit of 3, leave 3. Player HP stays 3.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["cleaver"]):
		_fail("equal: stage")
		return
	lib.set_face(6, 3)
	main.hp = 3
	main.blk = 0
	main._refresh()
	await process_frame
	main.hp = 3
	var stuck: String = await _use()
	if stuck != "":
		_fail("equal: stuck %s" % stuck)
		return
	if _face_hp() != 3:
		_fail("equal: face HP should be 3, got %d (player %d)" % [_face_hp(), main.hp])
		return
	if main.hp != 3:
		_fail("equal: player HP should stay 3, got %d" % main.hp)
		return
	_ok("equal_stop")


func _case_two_hits_defeat() -> void:
	## Enemy 6, you 2: 6→3 then 3→0.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["cleaver"]):
		_fail("defeat: stage")
		return
	lib.set_face(6, 3)
	main.hp = 2
	main.blk = 0
	main._refresh()
	await process_frame
	main.hp = 2
	var stuck: String = await _use()
	if stuck != "":
		_fail("defeat: stuck %s" % stuck)
		return
	if lib.seat_of("golem") >= 0 and int(main.wheel[lib.seat_of("golem")].get("hp", 0)) > 0:
		_fail("defeat: golem should be Defeated, hp %d player %d" % [_face_hp(), main.hp])
		return
	if main.hp != 2:
		_fail("defeat: no overkill onto you; HP %d" % main.hp)
		return
	_ok("two_hits_defeat")


func _case_already_leq() -> void:
	## Enemy 3, you 6: still swings once and Defeats them. Player HP stays 6.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["cleaver"]):
		_fail("leq: stage")
		return
	lib.set_face(3, 3)
	main.hp = 6
	main.blk = 0
	main._refresh()
	await process_frame
	main.hp = 6
	var stuck: String = await _use()
	if stuck != "":
		_fail("leq: stuck %s" % stuck)
		return
	if lib.seat_of("golem") >= 0 and int(main.wheel[lib.seat_of("golem")].get("hp", 0)) > 0:
		_fail("leq: golem should be Defeated after one swing, face %d" % _face_hp())
		return
	if main.hp != 6:
		_fail("leq: player HP should stay 6, got %d" % main.hp)
		return
	if lib.uid_of("cleaver") >= 0:
		_fail("leq: card should be spent")
		return
	_ok("already_leq")


func _case_leq_after_one() -> void:
	## Enemy 5, you 6: one swing → 2 HP, stop (2 ≤ 6). Player HP stays 6.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["cleaver"]):
		_fail("leq1: stage")
		return
	lib.set_face(5, 3)
	main.hp = 6
	main.blk = 0
	main._refresh()
	await process_frame
	main.hp = 6
	var stuck: String = await _use()
	if stuck != "":
		_fail("leq1: stuck %s" % stuck)
		return
	if _face_hp() != 2:
		_fail("leq1: face HP should be 2 after one swing, got %d" % _face_hp())
		return
	if main.hp != 6:
		_fail("leq1: player HP should stay 6, got %d" % main.hp)
		return
	_ok("leq_after_one")


func _case_preview_leq() -> void:
	## Preview: when enemy HP ≤ yours, swings == 1 (always at least the first hit).
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["cleaver"]):
		_fail("preview: stage")
		return
	lib.set_face(5, 3)
	main.hp = 6
	main.blk = 0
	main._refresh()
	await process_frame
	main.hp = 6
	var prev: Dictionary = main._cleaver_preview(3, 10)
	if not bool(prev.get("ok", false)):
		_fail("preview: should be ok against a living monster")
		return
	if int(prev.get("swings", 0)) != 1:
		_fail("preview: swings should be 1 when eh <= hp, got %s" % str(prev))
		return
	_ok("preview_leq")
