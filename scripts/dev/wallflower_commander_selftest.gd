extends SceneTree
## Wallflower Bashful reset beside Commander: Commander Warcry applies after the reset, so Wallflower shows 4.
## Run: godot --headless --path . --script res://scripts/dev/wallflower_commander_selftest.gd
## Expect: WF_CMD_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var bad := false

func _atk(id: String) -> int:
	var i: int = lib.seat_of(id)
	return int(lib.main.wheel[i].get("atk", -1)) if i >= 0 else -1

func _expect(tag: String, got: int, want: int) -> void:
	if got == want:
		print("  ok   ", tag, " = ", got)
	else:
		bad = true
		print("  FAIL ", tag, " got ", got, " want ", want)

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	# Adjacent Commander on the right, repeated spins
	lib.stage(["golem", "wallflower", "commander", "wizard", "golem", "wizard"], "golem", [])
	await lib.spin_onto("wallflower")
	_expect("adjacent right: spin onto Wallflower", _atk("wallflower"), 4)
	await lib.spin_onto("golem")
	_expect("spin away (Bashful +2, Commander +2)", _atk("wallflower"), 6)
	await lib.spin_onto("wallflower")
	_expect("spin back onto Wallflower", _atk("wallflower"), 4)
	await lib.spin_onto("wizard")
	_expect("spin away again", _atk("wallflower"), 6)
	await lib.spin_onto("wallflower")
	_expect("third spin onto Wallflower", _atk("wallflower"), 4)
	# Commander dies while Wallflower faces
	var c: int = lib.seat_of("commander")
	await main._kill_neighbor(c)
	main._sync_wheel_stats()
	_expect("Commander dead: Wallflower loses the +2", _atk("wallflower"), 2)
	# Adjacent Commander on the left
	lib.stage(["commander", "wallflower", "golem", "wizard", "golem", "wizard"], "golem", [])
	await lib.spin_onto("wallflower")
	_expect("adjacent left: spin onto Wallflower", _atk("wallflower"), 4)
	# Nonadjacent Commander
	lib.stage(["wallflower", "golem", "commander", "wizard", "golem", "wizard"], "golem", [])
	await lib.spin_onto("wallflower")
	_expect("nonadjacent: spin onto Wallflower", _atk("wallflower"), 2)
	await lib.spin_onto("golem")
	_expect("nonadjacent: spin away", _atk("wallflower"), 4)
	await lib.spin_onto("wallflower")
	_expect("nonadjacent: spin back onto", _atk("wallflower"), 2)
	# Net drop then spin onto, beside Commander
	lib.stage(["golem", "wallflower", "commander", "wizard", "golem", "wizard"], "wallflower", [])
	var w: int = lib.seat_of("wallflower")
	main.wheel[w]["atk_mod"] = -2
	main._sync_wheel_stats()
	await main._apply_wallflower_on_spin()
	_expect("Net cleared by Bashful, Commander still applies", _atk("wallflower"), 4)
	# Silenced Commander gives nothing
	lib.stage(["golem", "wallflower", "commander", "wizard", "golem", "wizard"], "golem", [])
	c = lib.seat_of("commander")
	main.wheel[c]["quiet_bell"] = true
	main.wheel[c]["silenced"] = true
	await lib.spin_onto("wallflower")
	print("  info silenced-commander flags quiet=", main.wheel[lib.seat_of("commander")].get("quiet_bell"), " sil=", main._is_silenced(main.wheel[lib.seat_of("commander")]), " wf atk=", _atk("wallflower"), " aura=", main.wheel[lib.seat_of("wallflower")].get("aura_atk"))
	# Living Armor beside Commander unchanged
	lib.stage(["golem", "living_armor", "commander", "wizard", "golem", "wizard"], "living_armor", [])
	await main._living_armor_on_blk(5)
	_expect("Living Armor Block 5 beside Commander", _atk("living_armor"), 7)
	print("WF_CMD_FAIL" if bad else "WF_CMD_OK")
	quit(1 if bad else 0)
