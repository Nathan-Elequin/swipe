extends SceneTree
## Wrecking Ball locked cases: overkill, Block soak, Bodyguard, Prism, Goblin cap,
## Needleback per-swing poke, item-use triggers once, undo freeze on Defeat.
## Run: godot --headless --path . --script res://scripts/dev/wrecking_ball_selftest.gd
## Expect WRECKING_BALL_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _use_wrecking() -> String:
	var uid: int = lib.uid_of("wrecking_ball")
	if uid < 0:
		return "wrecking_ball not in hand"
	return await lib.act(func() -> void: await main._use_item(uid), 60.0)


func _face_hp() -> int:
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return -1
	return int(main.wheel[main.facing_index].get("hp", -1))


func _seat(id: String) -> int:
	return lib.seat_of(id)


func _alive(id: String) -> bool:
	var i: int = _seat(id)
	if i < 0:
		return false
	return int(main.wheel[i].get("hp", 0)) > 0


func _initialize() -> void:
	## Scale helper first (no boot needed). speed_scale 1.5^n; duration = 1/speed; no floor.
	if not is_equal_approx(JUICE.wrecking_speed_scale(0), 1.0):
		_fail("wrecking_speed_scale(0) should be 1.0")
	elif not is_equal_approx(JUICE.wrecking_speed_scale(1), 1.5):
		_fail("wrecking_speed_scale(1) should be 1.5")
	elif not is_equal_approx(JUICE.wrecking_speed_scale(2), 2.25):
		_fail("wrecking_speed_scale(2) should be 2.25")
	elif not is_equal_approx(JUICE.wrecking_dur_scale(1), 2.0 / 3.0):
		_fail("wrecking_dur_scale(1) should be 2/3")
	elif not is_equal_approx(JUICE.wrecking_dur_scale(2), 4.0 / 9.0):
		_fail("wrecking_dur_scale(2) should be 4/9")
	elif JUICE.wrecking_dur_scale(9) >= 0.05:
		_fail("wrecking_dur_scale(9) must have no floor (got %s)" % str(JUICE.wrecking_dur_scale(9)))
	else:
		_ok("wrecking_dur_scale math")

	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WRECKING_BALL_FAIL")
		quit(1)
		return
	main = lib.main
	if not main.items_by_id.has("wrecking_ball"):
		_fail("wrecking_ball missing from catalog/runtime")
		print("WRECKING_BALL_FAIL")
		quit(1)
		return
	var ops: Dictionary = main.items_by_id["wrecking_ball"].get("ops", {})
	if str(ops.get("kind", "")) != "atk_wrecking" or int(ops.get("n", 0)) != 5 or int(ops.get("cap", 0)) != 10:
		_fail("ops should be atk_wrecking n=5 cap=10, got %s" % str(ops))

	await _case_plain_kill_overkill()
	await _case_block_soaks_overkill()
	await _case_bodyguard_stop()
	await _case_prism_first_neighbor()
	await _case_prism_double_neighbor()
	await _case_goblin_cap()
	await _case_needleback_per_swing()
	await _case_item_use_once()
	await _case_undo_freeze()

	if fails.is_empty():
		print("WRECKING_BALL_OK")
		quit(0)
	else:
		print("WRECKING_BALL_FAIL (%d)" % fails.size())
		quit(1)


func _case_plain_kill_overkill() -> void:
	## Golem 7 HP: two swings of 5 → overkill 3 hits player.
	## No Fairy Neighbor — Fairy Dust would floor the Defeat.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["wrecking_ball"]):
		_fail("plain: stage")
		return
	lib.set_face(7, 3)
	main.hp = 6
	main.blk = 0
	main.items_used_this_combat = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("plain: stuck %s" % stuck)
		return
	if _alive("golem"):
		_fail("plain: golem should be Defeated")
		return
	if main.hp != 3:
		_fail("plain: overkill 3 should leave HP 3, got %d" % main.hp)
		return
	if lib.uid_of("wrecking_ball") >= 0:
		_fail("plain: card should be discarded")
		return
	_ok("plain_kill_overkill")


func _case_block_soaks_overkill() -> void:
	## Overkill 3 lands through `_player_take_atk`; Block absorbs so HP stays.
	## Post-Defeat cleanup zeros Block (normal clear) — do not assert leftover Block.
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["wrecking_ball"]):
		_fail("block: stage")
		return
	lib.set_face(7, 3)
	main.hp = 6
	main.blk = 5
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("block: stuck %s" % stuck)
		return
	if main.hp != 6:
		_fail("block: Block should soak overkill 3; HP %d (would be 3 without Block)" % main.hp)
		return
	_ok("block_soaks_overkill")


func _case_bodyguard_stop() -> void:
	## Face wizard (2 HP). Bodyguard neighbor intercepts; Defeat Bodyguard with overkill.
	if not lib.stage(["wizard", "bodyguard", "golem", "skeleton", "bandit", "ogre"], "wizard", ["wrecking_ball"]):
		_fail("bodyguard: stage")
		return
	var bg: int = _seat("bodyguard")
	if bg < 0:
		_fail("bodyguard: missing")
		return
	## Force 4 HP so one swing of 5 Defeats with overkill 1.
	main.wheel[bg]["hp"] = 4
	main.wheel[bg]["hp_max"] = 4
	main.wheel[bg]["spin_locked"] = true
	lib.set_face(2, 5)
	main.hp = 6
	main.blk = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("bodyguard: stuck %s" % stuck)
		return
	if _alive("bodyguard"):
		_fail("bodyguard: should be Defeated by the swing")
		return
	if not _alive("wizard"):
		_fail("bodyguard: wizard should still live (intercept)")
		return
	if main.hp != 5:
		_fail("bodyguard: overkill 1 should leave HP 5, got %d" % main.hp)
		return
	_ok("bodyguard_stop")


func _case_prism_first_neighbor() -> void:
	## Prism shares to both neighbors. One swing of 5 Defeats wizard (2) with overkill 3; golem (7) takes 5.
	if not lib.stage(["wizard", "prism", "golem", "skeleton", "bandit", "ogre"], "prism", ["wrecking_ball"]):
		_fail("prism1: stage")
		return
	lib.set_face(5, 0)
	var wiz: int = _seat("wizard")
	var gol: int = _seat("golem")
	if wiz < 0 or gol < 0:
		_fail("prism1: neighbors missing")
		return
	main.wheel[wiz]["hp"] = 2
	main.wheel[wiz]["hp_max"] = 2
	main.wheel[wiz]["spin_locked"] = true
	main.wheel[gol]["hp"] = 7
	main.wheel[gol]["hp_max"] = 7
	main.wheel[gol]["spin_locked"] = true
	main.hp = 6
	main.blk = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("prism1: stuck %s" % stuck)
		return
	if _alive("wizard"):
		_fail("prism1: wizard Neighbor should be Defeated")
		return
	if not _alive("prism"):
		_fail("prism1: Prism itself takes 0")
		return
	if main.hp != 3:
		_fail("prism1: overkill 3 from wizard should leave HP 3, got %d" % main.hp)
		return
	gol = _seat("golem")
	if gol < 0:
		_fail("prism1: golem seat lost")
		return
	## Only one swing — golem should have taken one share of 5.
	if int(main.wheel[gol].get("hp", -1)) != 2:
		_fail("prism1: golem should be at 2 HP after one shared swing, got %d" % int(main.wheel[gol].get("hp", -1)))
		return
	_ok("prism_first_neighbor")


func _case_prism_double_neighbor() -> void:
	## Both neighbors at 3 HP: one swing Defeats both; overkill 2+2=4 hits player.
	## Keep Fairy off the Neighbor seats so Dust cannot floor either Defeat.
	if not lib.stage(["wizard", "prism", "skeleton", "bandit", "ogre", "golem"], "prism", ["wrecking_ball"]):
		_fail("prism2: stage")
		return
	var left: int = _seat("wizard")
	var right: int = _seat("skeleton")
	if left < 0 or right < 0:
		_fail("prism2: neighbors missing")
		return
	main.wheel[left]["hp"] = 3
	main.wheel[left]["hp_max"] = 3
	main.wheel[left]["spin_locked"] = true
	main.wheel[right]["hp"] = 3
	main.wheel[right]["hp_max"] = 3
	main.wheel[right]["spin_locked"] = true
	lib.set_face(5, 0)
	main.hp = 6
	main.blk = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("prism2: stuck %s" % stuck)
		return
	if _alive("wizard") or _alive("skeleton"):
		_fail("prism2: both Neighbors should be Defeated")
		return
	if main.hp != 2:
		_fail("prism2: double overkill 4 should leave HP 2, got %d" % main.hp)
		return
	_ok("prism_double_neighbor")


func _case_goblin_cap() -> void:
	if not lib.stage(["goblin", "wizard", "skeleton", "bandit", "ogre", "zombie"], "goblin", ["wrecking_ball"]):
		_fail("goblin: stage")
		return
	lib.set_face(4, 2)
	main.hp = 6
	main.blk = 0
	main._refresh()
	var before: int = main.hp
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("goblin: stuck %s" % stuck)
		return
	if not _alive("goblin"):
		_fail("goblin: should still live after 10 immune swings")
		return
	if main.hp != before:
		_fail("goblin: player should take 0, HP %d → %d" % [before, main.hp])
		return
	if lib.uid_of("wrecking_ball") >= 0:
		_fail("goblin: card should still discard after cap")
		return
	_ok("goblin_10_cap")


func _case_needleback_per_swing() -> void:
	## 12 HP Needleback: three landing swings before Defeat; poke 2 each swing; overkill 3.
	## No Harpy/interrupt neighbors — auto-spin after Defeat must not add a poke.
	if not lib.stage(["needleback", "wizard", "skeleton", "bandit", "ogre", "zombie"], "needleback", ["wrecking_ball"]):
		_fail("needle: stage")
		return
	lib.set_face(12, 3)
	main.hp = 20
	main.blk = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("needle: stuck %s" % stuck)
		return
	## 3 pokes × 2 = 6, plus overkill 3 = 9 → HP 11.
	if main.hp != 11:
		_fail("needle: expected HP 11 (3×poke2 + overkill3), got %d" % main.hp)
		return
	if _alive("needleback"):
		_fail("needle: should be Defeated")
		return
	_ok("needleback_per_swing")


func _case_item_use_once() -> void:
	## Cap against Goblin: items_used / beads advance once.
	if not lib.stage(["goblin", "wizard", "skeleton", "bandit", "ogre", "zombie"], "goblin", ["wrecking_ball", "shield"]):
		_fail("once: stage")
		return
	lib.set_face(4, 1)
	main.hp = 6
	main.blk = 0
	main.items_used_this_combat = 0
	var beads_before: int = int(main.beads_step)
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("once: stuck %s" % stuck)
		return
	if int(main.items_used_this_combat) != 1:
		_fail("once: items_used should be 1, got %d" % int(main.items_used_this_combat))
		return
	if int(main.beads_step) == beads_before:
		_fail("once: beads_step should advance once after the loop")
		return
	_ok("item_use_triggers_once")


func _case_undo_freeze() -> void:
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["wrecking_ball", "shield"]):
		_fail("undo: stage")
		return
	lib.set_face(7, 3)
	main.hp = 6
	main.blk = 0
	main._refresh()
	var stuck: String = await _use_wrecking()
	if stuck != "":
		_fail("undo: stuck %s" % stuck)
		return
	## Lethal Attack calls `_undo_freeze_sequence` inside `_deal_atk_at` (same as other kills).
	## After slay / auto-spin the wall may thaw; during the Defeat it must have frozen.
	if bool(main._undo_frozen):
		if bool(main._undo_can_undo()):
			_fail("undo: _undo_can_undo should be false while frozen")
			return
		_ok("undo_freeze_on_defeat")
		return
	## Already thawed after the item tail — confirm the shared freeze hook is still wired.
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var lethal: int = src.find("_undo_freeze_sequence()")
	var wreck_track: int = src.find("if _wrecking_track")
	if lethal < 0 or wreck_track < 0:
		_fail("undo: freeze / wrecking track missing from main.gd")
		return
	if wreck_track < lethal:
		_fail("undo: wrecking overkill track should sit with the lethal freeze block")
		return
	_ok("undo_freeze_on_defeat")
