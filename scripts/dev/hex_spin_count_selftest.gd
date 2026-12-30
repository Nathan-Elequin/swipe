extends SceneTree
## Hex is Common. Spin counters (Hex / Marble / Spinning Top) still tick if
## Poison already Defeated the landing. Hex fires only after Poison, and is
## not discarded on a Poison corpse.
##
## Run: godot --headless --path . --script res://scripts/dev/hex_spin_count_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "HEX_SPIN_COUNT_OK"
const FAIL_MARK := "HEX_SPIN_COUNT_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _source_and_catalog())
	code = maxi(code, await _poison_kill_ticks_does_not_toss())
	code = maxi(code, await _poison_kill_vacates_after_stack_close())
	code = maxi(code, await _hex_at_zero_fires_only_if_alive())
	code = maxi(code, await _two_hexes_at_zero_one_per_landing())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _tick_spin_count_items(") < 0:
		return _fail("source: missing _tick_spin_count_items")
	if src.find("func _tick_hex_countdowns(") < 0:
		return _fail("source: missing _tick_hex_countdowns")
	var pay_i: int = src.find("func _pay_facing_poison_then_count_spin(")
	if pay_i < 0:
		return _fail("source: missing _pay_facing_poison_then_count_spin")
	var pay_next: int = src.find("\nfunc ", pay_i + 1)
	var pay_body: String = src.substr(pay_i, pay_next - pay_i if pay_next >= 0 else 800)
	if pay_body.find("_tick_spin_count_items()") < 0:
		return _fail("source: poison path must tick spin counters")
	if pay_body.find("_step_hexs()") >= 0:
		return _fail("source: poison path must not fire Hex")
	var spin_i: int = src.find("var facing_poison_ended")
	if spin_i < 0:
		return _fail("source: missing facing_poison_ended")
	var living_i: int = src.find("if _living_monster_count()", spin_i)
	var spin_body: String = src.substr(spin_i, living_i - spin_i if living_i > spin_i else 900)
	var end_i: int = spin_body.find("_end_on_spin_stack()")
	var clr_i: int = spin_body.find("_force_clear_dead_facing()")
	if end_i < 0 or clr_i < 0 or end_i > clr_i:
		return _fail("source: facing poison death must close On Spin stack before vacating")
	var hex_i: int = src.find("func _step_hexs(")
	var hex_next: int = src.find("\nfunc ", hex_i + 1)
	var hex_body: String = src.substr(hex_i, hex_next - hex_i if hex_next >= 0 else 400)
	if hex_body.find("hex_n\", 6)) - 1") >= 0 or hex_body.find("hex_n', 6)) - 1") >= 0:
		return _fail("source: _step_hexs must not count down")
	if hex_body.find("break") < 0:
		return _fail("source: _step_hexs must stop after the first ready Hex")
	if not lib.main.items_by_id.has("hex"):
		return _fail("catalog: hex missing")
	var card: Dictionary = lib.main.items_by_id["hex"]
	if int(card.get("tier", -1)) != 1:
		return _fail("catalog: Hex should be Common (tier 1), got %s" % str(card.get("tier")))
	if int(card.get("pool", -1)) != 2:
		return _fail("catalog: Hex stays in pool 2, got %s" % str(card.get("pool")))
	print("  ok  source_and_catalog")
	return 0


func _poison_kill_ticks_does_not_toss() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["hex"]):
		return _fail("poison: could not stage")
	var main: Node = lib.main
	var hex: Dictionary = _hand(main, "hex")
	if hex.is_empty():
		return _fail("poison: missing Hex")
	hex["hex_n"] = 1
	var marble: Dictionary = main._make_item("marble")
	marble["marble_n"] = 2
	main.hotbar.append(marble)
	var top: Dictionary = main._make_item("spinning_top")
	main.hotbar.append(top)
	lib.set_face(1, 1)
	main._add_monster_poison(main.facing_index, 5, true)
	if not await lib.run(func() -> void: await main._tick_facing_monster_poison(false)):
		return _fail("poison: tick stuck")
	main._tick_spin_count_items()
	hex = _hand(main, "hex")
	if hex.is_empty():
		return _fail("poison: Hex was discarded on a Poison kill")
	if bool(hex.get("spent", false)):
		return _fail("poison: Hex marked spent on a Poison kill")
	if int(hex.get("hex_n", -1)) != 0:
		return _fail("poison: Hex should count to 0, got %s" % str(hex.get("hex_n")))
	marble = _hand(main, "marble")
	if marble.is_empty() or int(marble.get("marble_n", 0)) != 3:
		return _fail("poison: Marble should grow to 3")
	top = _hand(main, "spinning_top")
	if top.is_empty() or int(top.get("spinning_top_n", 0)) != 1:
		return _fail("poison: Spinning Top should count this Spin")
	if int(main.wheel[main.facing_index].get("hp", 1)) > 0:
		return _fail("poison: facing should be at 0 HP")
	if await main._step_hexs():
		return _fail("poison: Hex must not fire on a Poison corpse")
	if _hand(main, "hex").is_empty():
		return _fail("poison: Hex tossed while firing was skipped")
	print("  ok  poison_kill_ticks_does_not_toss")
	return 0


func _poison_kill_vacates_after_stack_close() -> int:
	if not lib.stage(["wizard", "ogre"], "wizard", []):
		return _fail("vacate: could not stage")
	var main: Node = lib.main
	lib.set_face(1, 1)
	main._add_monster_poison(main.facing_index, 5, true)
	main.phase = "fighting"
	main._on_spin_stack_open = true
	main._spin_inflight = true
	var box := {"ended": false}
	if not await lib.run(func() -> void: box["ended"] = await main._pay_facing_poison_then_count_spin()):
		return _fail("vacate: pay stuck")
	if not box["ended"]:
		var hp_s := "?"
		var poi_s := "?"
		if main.facing_index >= 0 and main.facing_index < main.wheel.size():
			hp_s = str(main.wheel[main.facing_index].get("hp", "?"))
			poi_s = str(main.wheel[main.facing_index].get("poison", "?"))
		return _fail("vacate: poison should have ended the landing (facing=%s hp=%s poison=%s)" % [
			str(main.facing_index), hp_s, poi_s,
		])
	if int(main.wheel[main.facing_index].get("hp", 1)) > 0:
		return _fail("vacate: facing should be at 0 HP after poison")
	main._end_on_spin_stack()
	main._spin_inflight = false
	main._walker_busy = false
	if not await lib.run(func() -> void: await main._force_clear_dead_facing()):
		return _fail("vacate: force_clear stuck")
	var wiz: int = lib.seat_of("wizard")
	if wiz >= 0 and int(main.wheel[wiz].get("hp", 1)) <= 0:
		return _fail("vacate: Wizard corpse still on the wheel")
	if main.phase == "fighting" and str(main.wheel[main.facing_index].get("card_id", "")) == "wizard":
		return _fail("vacate: still fighting Wizard")
	print("  ok  poison_kill_vacates_after_stack_close")
	return 0


func _hex_at_zero_fires_only_if_alive() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["hex"]):
		return _fail("fire: could not stage")
	var main: Node = lib.main
	var hex: Dictionary = _hand(main, "hex")
	if hex.is_empty():
		return _fail("fire: missing Hex")
	hex["hex_n"] = 0
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._step_hexs()):
		return _fail("fire: _step_hexs stuck")
	if not _hand(main, "hex").is_empty() and not bool(_hand(main, "hex").get("spent", false)):
		## Toss may leave the dict until discard; spent is required.
		hex = _hand(main, "hex")
		if hex.is_empty():
			print("  ok  hex_at_zero_fires_only_if_alive")
			return 0
		if not bool(hex.get("spent", false)):
			return _fail("fire: Hex at 0 should spend when the landing is alive")
	print("  ok  hex_at_zero_fires_only_if_alive")
	return 0


func _two_hexes_at_zero_one_per_landing() -> int:
	## Two Hexes primed at 0 against Lich: only the first chips this landing;
	## the second stays at 0 (unspent) and fires on the next call. Lich keeps
	## the fight open so dungeon-clear / auto-spin cannot eat the stalled Hex.
	if not lib.stage(["lich"], "lich", ["hex"]):
		return _fail("dual: could not stage")
	var main: Node = lib.main
	var first: Dictionary = _hand(main, "hex")
	if first.is_empty():
		return _fail("dual: missing first Hex")
	first["hex_n"] = 0
	var first_uid: int = int(first.get("uid", -1))
	var second: Dictionary = main._make_item("hex")
	second["hex_n"] = 0
	main.hotbar.append(second)
	var second_uid: int = int(second.get("uid", -1))
	if first_uid < 0 or second_uid < 0 or first_uid == second_uid:
		return _fail("dual: bad Hex uids")
	## Enough HP that one Hex chip leaves Lich alive.
	lib.set_face(3, 6)
	var fired: bool = false
	if not await lib.run(func() -> void: fired = await main._step_hexs()):
		return _fail("dual: first _step_hexs stuck")
	if fired:
		return _fail("dual: first Hex must not clear Lich at 3 HP")
	var kept: Dictionary = _hand_uid(main, first_uid)
	if kept.is_empty():
		return _fail("dual: first Hex should Keep on Lich")
	if not bool(kept.get("spent", false)):
		return _fail("dual: first Hex should spend on Lich")
	if int(kept.get("hex_n", -1)) != 4:
		return _fail("dual: first Hex should reset to 4 on Lich, got %s" % str(kept.get("hex_n")))
	var stalled: Dictionary = _hand_uid(main, second_uid)
	if stalled.is_empty():
		return _fail("dual: second Hex was tossed on the first landing")
	if bool(stalled.get("spent", false)):
		return _fail("dual: second Hex marked spent on the first landing")
	if int(stalled.get("hex_n", -1)) != 0:
		return _fail("dual: second Hex should stay at 0, got %s" % str(stalled.get("hex_n")))
	if int(main.wheel[main.facing_index].get("hp", 0)) != 2:
		return _fail("dual: Lich should be chipped once to 2 HP, got %s" % str(main.wheel[main.facing_index].get("hp")))
	## Next Spin leaves a Hex already at 0 untouched.
	main._tick_hex_countdowns()
	stalled = _hand_uid(main, second_uid)
	if stalled.is_empty() or int(stalled.get("hex_n", -1)) != 0:
		return _fail("dual: tick must leave stalled Hex at 0")
	## Same live landing still facing — second Hex fires alone.
	main.phase = "fighting"
	fired = false
	if not await lib.run(func() -> void: fired = await main._step_hexs()):
		return _fail("dual: second _step_hexs stuck")
	if fired:
		return _fail("dual: second Hex must not clear Lich at 2 HP")
	var after: Dictionary = _hand_uid(main, second_uid)
	if after.is_empty():
		return _fail("dual: second Hex should Keep on Lich")
	if not bool(after.get("spent", false)):
		return _fail("dual: second Hex should spend on the next fire")
	if int(after.get("hex_n", -1)) != 4:
		return _fail("dual: second Hex should reset to 4, got %s" % str(after.get("hex_n")))
	if int(main.wheel[main.facing_index].get("hp", 0)) != 1:
		return _fail("dual: Lich should be chipped twice to 1 HP, got %s" % str(main.wheel[main.facing_index].get("hp")))
	## First Hex must still be the only other spent copy — not re-fired.
	kept = _hand_uid(main, first_uid)
	if kept.is_empty() or not bool(kept.get("spent", false)):
		return _fail("dual: first Hex should remain spent after second fire")
	print("  ok  two_hexes_at_zero_one_per_landing")
	return 0


func _hand(main: Node, card_id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			return it
	return {}


func _hand_uid(main: Node, uid: int) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == uid:
			return it
	return {}


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1
