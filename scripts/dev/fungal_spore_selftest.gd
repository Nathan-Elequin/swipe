extends SceneTree
## Fungal Colony sprays 1 Poison to Neighbors on Spin, with a slash portrait.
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
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var spin_fn: String = src.substr(src.find("func _apply_fungal_spore_on_spin"), 1600)
	if spin_fn.find("await _announce_slice") < 0:
		_fail("spin spray should play slash portrait")
	else:
		_ok("spin_slash")
	if spin_fn.find("_add_monster_poison(dest, 1)") < 0 and spin_fn.find("_add_monster_poison(j, 1)") < 0:
		_fail("spin spray should add 1 Poison")
	else:
		_ok("spin_dose_1")
	var inherit_fn: String = src.substr(src.find("func _fungal_inherit_poison"), 700)
	if inherit_fn.find("await _announce_slice") < 0:
		_fail("poison-death inherit should play slash portrait")
	else:
		_ok("inherit_slash")
	var row: Dictionary = main.monsters_by_id.get("fungal_colony", {})
	if str(row.get("call_name", "")) != "Spore Outbreak":
		_fail("call_name %s" % row.get("call_name", ""))
	if not str(row.get("ability", "")).contains("1 Poison"):
		_fail("ability should say 1 Poison, got %s" % row.get("ability", ""))
	if not lib.stage(["golem", "fungal_colony", "wizard", "skeleton", "bandit", "ogre"], "golem", ["net"]):
		_fail("stage")
		print("FUNGAL_SPORE_FAIL")
		quit(1)
		return
	main.hp = 6
	main.player_poison = 0
	await main._apply_fungal_spore_on_spin()
	if _poison("golem") != 1:
		_fail("golem neighbor should have 1 Poison, got %d" % _poison("golem"))
	elif _poison("wizard") != 1:
		_fail("wizard neighbor should have 1 Poison, got %d" % _poison("wizard"))
	else:
		_ok("neighbors_poison_1")
	## Inherit: lethal poison tick while Fungal is alive.
	var face: int = lib.seat_of("golem")
	main.facing_index = face
	main.phase = "fighting"
	main.wheel[face]["hp"] = 1
	main.wheel[face]["hp_max"] = 1
	main.wheel[face]["spin_locked"] = true
	await main._tick_facing_monster_poison(false)
	if main.player_poison != 1:
		_fail("poison death should give you 1, got %d" % main.player_poison)
	else:
		_ok("inherit_on_poison_death")
	if fails.is_empty():
		print("FUNGAL_SPORE_OK")
		quit(0)
	else:
		print("FUNGAL_SPORE_FAIL (%d)" % fails.size())
		quit(1)
