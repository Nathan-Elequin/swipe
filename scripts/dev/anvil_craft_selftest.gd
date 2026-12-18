extends SceneTree
## Anvil Rare Craftsmanship: Always +2 Attack per Uncommon/Rare in hand.
## Run: godot --headless --path . --script res://scripts/dev/anvil_craft_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _anvil_atk() -> int:
	var i: int = lib.seat_of("anvil")
	if i < 0:
		return -1
	return int(main.wheel[i].get("atk", -1))


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("ANVIL_CRAFT_FAIL")
		quit(1)
		return
	main = lib.main
	var row: Dictionary = main.monsters_by_id.get("anvil", {})
	if str(row.get("call_name", "")) != "Rare Craftsmanship":
		_fail("call_name %s" % row.get("call_name", ""))
	if int(row.get("hp_base", 0)) != 6:
		_fail("hp_base should be 6, got %s" % str(row.get("hp_base", "")))
	if not lib.stage(["anvil", "wizard", "golem", "skeleton", "bandit", "ogre"], "anvil", ["cleaver", "net"]):
		_fail("stage")
		print("ANVIL_CRAFT_FAIL")
		quit(1)
		return
	main.hp = 6
	main._refresh()
	## One Uncommon (Cleaver) + one Common (Net) → Attack 2. Not a facing +4.
	if _anvil_atk() != 2:
		_fail("one uncommon should be Attack 2, got %d" % _anvil_atk())
	else:
		_ok("one_uncommon")
	if fails.is_empty():
		print("ANVIL_CRAFT_OK")
		quit(0)
	else:
		print("ANVIL_CRAFT_FAIL (%d)" % fails.size())
		quit(1)
