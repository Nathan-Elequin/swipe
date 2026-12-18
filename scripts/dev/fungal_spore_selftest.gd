extends SceneTree
## Fungal Colony sprays 2 Poison to Neighbors on Spin.
## Run: godot --headless --path . --script res://scripts/dev/fungal_spore_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _poison(id: String) -> int:
	var i: int = lib.seat_of(id)
	if i < 0:
		return -1
	return int(main._poison_of(main.wheel[i]))


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("FUNGAL_SPORE_FAIL")
		quit(1)
		return
	main = lib.main
	var row: Dictionary = main.monsters_by_id.get("fungal_colony", {})
	if str(row.get("call_name", "")) != "Spore Outbreak":
		_fail("call_name %s" % row.get("call_name", ""))
	if not lib.stage(["golem", "fungal_colony", "wizard", "skeleton", "bandit", "ogre"], "golem", ["net"]):
		_fail("stage")
		print("FUNGAL_SPORE_FAIL")
		quit(1)
		return
	main.hp = 6
	main.player_poison = 0
	main._apply_fungal_spore_on_spin()
	if _poison("golem") != 2:
		_fail("golem neighbor should have 2 Poison, got %d" % _poison("golem"))
	elif _poison("wizard") != 2:
		_fail("wizard neighbor should have 2 Poison, got %d" % _poison("wizard"))
	else:
		_ok("neighbors_poison_2")
	## Inherit: lethal poison tick while Fungal is alive.
	var face: int = lib.seat_of("golem")
	main.facing_index = face
	main.phase = "fighting"
	main.wheel[face]["hp"] = 2
	main.wheel[face]["hp_max"] = 2
	main.wheel[face]["spin_locked"] = true
	await main._tick_facing_monster_poison(false)
	if main.player_poison != 2:
		_fail("poison death should give you 2, got %d" % main.player_poison)
	else:
		_ok("inherit_on_poison_death")
	if fails.is_empty():
		print("FUNGAL_SPORE_OK")
		quit(0)
	else:
		print("FUNGAL_SPORE_FAIL (%d)" % fails.size())
		quit(1)
