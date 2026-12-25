extends SceneTree
## Snowball Slow Roller — Pool 2 Minion, Spin HP grow from lowest living HP,
## anywhere on the wheel, Move no-op, Silence freeze, Undo, art load.
## Run: godot --headless --path . --script res://scripts/dev/snowball_selftest.gd
## Expect: SNOWBALL_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "On Spin, I gain HP equal to that of the Lowest-HP Monster."
const OK_MARK := "SNOWBALL_OK"
const FAIL_MARK := "SNOWBALL_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	failed = _catalog_contracts() or failed
	failed = _source_wired() or failed
	failed = _assets_load() or failed
	failed = await _self_as_lowest_stacks() or failed
	failed = await _other_lowest_while_grown() or failed
	failed = await _fires_when_facing_neighbor() or failed
	failed = await _move_does_not_trigger() or failed
	failed = await _silence_blocks_keeps_hp() or failed
	failed = await _undo_rolls_back_spin_gain() or failed
	failed = _no_player_facing_ATK() or failed
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return false
	print("  FAIL ", name)
	failed = true
	return true


func _fail(label: String, why: String) -> bool:
	print("  FAIL %s — %s" % [label, why])
	failed = true
	return true


func _pass(label: String) -> bool:
	print("  ok  ", label)
	return false


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "snowball":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Snowball") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Slow Roller") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp1", int(row.get("hp_base", 0)) == 1) or bad
	bad = _check("catalog_atk2", int(row.get("atk_base", 0)) == 2) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool2", int(row.get("pool", 0)) == 2) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("snowball")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "snowball":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b2: Array = ((wo.get("sets", {}) as Dictionary).get("b2", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b2", b2.has("snowball")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("snowball", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"snowball": {"id": "slow_roller"}') >= 0) or bad
	bad = _check("helper_min_hp", src.find("func _snowball_min_living_hp(") >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_snowball_on_spin(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_snowball_on_spin()") >= 0) or bad
	var spin_i: int = src.find("func _apply_snowball_on_spin(")
	var spin_end: int = src.find("\nfunc ", spin_i + 10)
	var spin_body: String = src.substr(spin_i, (spin_end - spin_i) if spin_end > spin_i else 1600)
	bad = _check("silence_gate", spin_body.find("_is_silenced(") >= 0) or bad
	bad = _check("grow_max_heal", spin_body.find("_heal_monster(i, min_hp, true") >= 0) or bad
	bad = _check("anywhere_scan", spin_body.find('!= "snowball"') >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"monster_png",
		art.find('"snowball": "res://assets/dungeon/extra/snowball.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_grow", fam.find('"snowball": "grow"') >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/snowball.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_base.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/snowball_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/snowball_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/snowball_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/snowball_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/snowball_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/snowball_slash_base.png",
		"res://assets/dungeon/anim/slash/snowball_slash_f0.png",
		"res://assets/dungeon/anim/slash/snowball_slash_f1.png",
		"res://assets/dungeon/anim/slash/snowball_slash_f2.png",
		"res://assets/dungeon/anim/slash/snowball_slash_f3.png",
	]
	bad = _check("art_file_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("exists " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		var tex: Resource = load(p)
		bad = _check("load " + p.get_file(), tex != null) or bad
	var art = lib.main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("snowball") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_facing_ATK() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) != "snowball":
			continue
		for key in ["ability", "explainer", "reminder", "log_hint", "call_name", "name"]:
			bad = _check("no_ATK_" + key, str(m.get(key, "")).find("ATK") < 0) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) != "snowball":
			continue
		for key2 in ["ability", "explainer", "reminder", "log_hint"]:
			bad = _check("board_no_ATK_" + key2, str(m2.get(key2, "")).find("ATK") < 0) or bad
	return bad


func _snow_seat() -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "snowball":
			return i
	return -1


func _self_as_lowest_stacks() -> bool:
	## Snowball at 1 HP with higher-HP neighbors (5, 6): Spin 1→2, next Spin 2→4.
	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"snowball",
		["shield"]
	):
		return _fail("stack", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	if si < 0:
		return _fail("stack", "snowball missing")
	main.wheel[si]["hp"] = 1
	main.wheel[si]["hp_max"] = 1
	main.wheel[si]["hp_locked"] = false
	## Neighbor HP above Snowball.
	for i in main.wheel.size():
		if i == si:
			continue
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		main.wheel[i]["hp"] = 5 + (i % 2)
		main.wheel[i]["hp_max"] = int(main.wheel[i]["hp"])
	main.facing_index = si
	main.phase = "fighting"
	lib.set_face(1, 2)
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != 2 or int(main.wheel[si].get("hp_max", 0)) != 2:
		return _fail(
			"stack",
			"after 1 Spin want 2/2 got %s/%s" % [main.wheel[si].get("hp"), main.wheel[si].get("hp_max")]
		)
	if not bool(main.wheel[si].get("hp_locked", false)):
		return _fail("stack", "hp_locked must be true after Slow Roller")
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != 4 or int(main.wheel[si].get("hp_max", 0)) != 4:
		return _fail(
			"stack",
			"after 2 Spins want 4/4 got %s/%s" % [main.wheel[si].get("hp"), main.wheel[si].get("hp_max")]
		)
	return _pass("self_as_lowest_stacks")


func _other_lowest_while_grown() -> bool:
	## Snowball at 4 HP, another living monster at 1 HP → Spin raises Snowball 4→5.
	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"snowball",
		["shield"]
	):
		return _fail("other_low", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	if si < 0:
		return _fail("other_low", "snowball missing")
	main.wheel[si]["hp"] = 4
	main.wheel[si]["hp_max"] = 4
	main.wheel[si]["hp_locked"] = true
	var low_i: int = -1
	for i in main.wheel.size():
		if i == si:
			continue
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		if low_i < 0:
			low_i = i
			main.wheel[i]["hp"] = 1
			main.wheel[i]["hp_max"] = 1
		else:
			main.wheel[i]["hp"] = 6
			main.wheel[i]["hp_max"] = 6
	if low_i < 0:
		return _fail("other_low", "no neighbor")
	main.facing_index = si
	main.phase = "fighting"
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != 5 or int(main.wheel[si].get("hp_max", 0)) != 5:
		return _fail(
			"other_low",
			"want 5/5 got %s/%s" % [main.wheel[si].get("hp"), main.wheel[si].get("hp_max")]
		)
	return _pass("other_lowest_while_grown")


func _fires_when_facing_neighbor() -> bool:
	## Real Spin path helper fires even when facing a non-Snowball seat.
	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("anywhere", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	if si < 0:
		return _fail("anywhere", "snowball missing")
	main.wheel[si]["hp"] = 1
	main.wheel[si]["hp_max"] = 1
	main.wheel[si]["hp_locked"] = false
	for i in main.wheel.size():
		if i == si:
			continue
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		main.wheel[i]["hp"] = 5
		main.wheel[i]["hp_max"] = 5
	## Face a golem, not Snowball.
	if str(main.wheel[main.facing_index].get("card_id", "")) == "snowball":
		for i2 in main.wheel.size():
			if str(main.wheel[i2].get("card_id", "")) == "golem":
				main.facing_index = i2
				break
	main.phase = "fighting"
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != 2 or int(main.wheel[si].get("hp_max", 0)) != 2:
		return _fail(
			"anywhere",
			"facing neighbor must still grow Snowball 1→2, got %s/%s"
			% [main.wheel[si].get("hp"), main.wheel[si].get("hp_max")]
		)
	return _pass("fires_when_facing_neighbor")


func _move_does_not_trigger() -> bool:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var try_i: int = src.find("func _try_move(")
	var try_end: int = src.find("\nfunc ", try_i + 10)
	var try_body: String = src.substr(try_i, (try_end - try_i) if try_end > try_i else 900)
	if try_body.find("_apply_snowball_on_spin") >= 0:
		return _fail("move", "_try_move must not call Slow Roller")
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	if shift_body.find("_apply_snowball_on_spin") >= 0:
		return _fail("move", "_shift_facing must not call Slow Roller")

	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("move", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	if si < 0:
		return _fail("move", "snowball missing from wheel")
	main.wheel[si]["hp"] = 1
	main.wheel[si]["hp_max"] = 1
	main.wheel[si]["hp_locked"] = false
	main.moves_left = 4
	var dir: int = 0
	for d in [1, -1]:
		if main._live_neighbor_seat(main.facing_index, d) == si:
			dir = d
			break
	if dir == 0:
		var beside: int = (si + 1) % main.wheel.size()
		main.facing_index = beside
		main.wheel[beside]["spin_locked"] = true
		main.phase = "fighting"
		dir = -1 if main._live_neighbor_seat(beside, -1) == si else 1
	var before_hp: int = int(main.wheel[si].get("hp", 0))
	var before_max: int = int(main.wheel[si].get("hp_max", 0))
	await main._shift_facing(dir, true)
	if main.facing_index != si:
		return _fail("move", "expected to land on Snowball via Move, facing=%s" % main.facing_index)
	if int(main.wheel[si].get("hp", 0)) != before_hp:
		return _fail("move", "Move onto Snowball must not Slow Roller")
	if int(main.wheel[si].get("hp_max", 0)) != before_max:
		return _fail("move", "Move must not raise max HP")
	return _pass("move_does_not_trigger")


func _silence_blocks_keeps_hp() -> bool:
	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"snowball",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	main.wheel[si]["hp"] = 1
	main.wheel[si]["hp_max"] = 1
	main.wheel[si]["hp_locked"] = false
	for i in main.wheel.size():
		if i == si:
			continue
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		main.wheel[i]["hp"] = 5
		main.wheel[i]["hp_max"] = 5
	main.facing_index = si
	main.phase = "fighting"
	await main._apply_snowball_on_spin()
	var grown_hp: int = int(main.wheel[si].get("hp", 0))
	var grown_max: int = int(main.wheel[si].get("hp_max", 0))
	if grown_hp != 2:
		return _fail("silence", "precondition grow want 2 got %s" % grown_hp)
	main._mark_silenced(main.wheel[si], true)
	main._sync_wheel_stats()
	if int(main.wheel[si].get("hp", 0)) != grown_hp or int(main.wheel[si].get("hp_max", 0)) != grown_max:
		return _fail("silence", "Silence must not revert Slow Roller HP")
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != grown_hp:
		return _fail("silence", "Silenced Spin must not grow further")
	return _pass("silence_blocks_keeps_hp")


func _undo_rolls_back_spin_gain() -> bool:
	if not lib.stage(
		["snowball", "golem", "wizard", "golem", "wizard", "golem"],
		"snowball",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	var si: int = _snow_seat()
	main.wheel[si]["hp"] = 1
	main.wheel[si]["hp_max"] = 1
	main.wheel[si]["hp_locked"] = false
	for i in main.wheel.size():
		if i == si:
			continue
		if str(main.wheel[i].get("kind", "")) != "monster":
			continue
		main.wheel[i]["hp"] = 5
		main.wheel[i]["hp_max"] = 5
	main.facing_index = si
	main.phase = "fighting"
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._apply_snowball_on_spin()
	if int(main.wheel[si].get("hp", 0)) != 2:
		return _fail("undo", "precondition grow want 2")
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	si = _snow_seat()
	if si < 0:
		return _fail("undo", "snowball missing after undo")
	if int(main.wheel[si].get("hp", 0)) != 1 or int(main.wheel[si].get("hp_max", 0)) != 1:
		return _fail(
			"undo",
			"Undo must restore 1/1, got %s/%s" % [main.wheel[si].get("hp"), main.wheel[si].get("hp_max")]
		)
	return _pass("undo_rolls_back_spin_gain")
