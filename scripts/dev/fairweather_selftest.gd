extends SceneTree
## Fairweather — Pool 2 Minion: On Spin Heal you 1, then +2 HP/+2 Attack if Heal landed.
## Full HP: no grow. Silence freezes it. Undo restores HP/max/alive/Attack. Art load; no player-facing ATK.
## Run: godot --headless --path . --script res://scripts/dev/fairweather_selftest.gd
## Expect: FAIRWEATHER_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "On Spin, I Heal you for 1. If I do, I Gain +2 HP and Attack."
const OK_MARK := "FAIRWEATHER_OK"
const FAIL_MARK := "FAIRWEATHER_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	Engine.time_scale = 8.0
	failed = _catalog_contracts() or failed
	failed = _source_wired() or failed
	failed = _assets_load() or failed
	failed = _no_player_atk_strings() or failed
	failed = await _spin_heals_then_grows() or failed
	failed = await _heal_at_full_no_grow() or failed
	failed = await _blocked_zero_no_trigger() or failed
	failed = await _silence_blocks_both() or failed
	failed = await _undo_restores_all() or failed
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


func _fw_seat() -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "fairweather":
			return i
	return -1


func _fw() -> Dictionary:
	var i: int = _fw_seat()
	if i < 0:
		return {}
	return lib.main.wheel[i]


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "fairweather":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Fairweather") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Fairweather") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_no_shrink", str(row.get("ability", "")).find("-3") < 0) or bad
	bad = _check("catalog_explainer_no_shrink", str(row.get("explainer", "")).to_lower().find("lose hp") < 0 or str(row.get("explainer", "")).find("no shrink") >= 0) or bad
	bad = _check("catalog_hp2", int(row.get("hp_base", 0)) == 2) or bad
	bad = _check("catalog_atk1", int(row.get("atk_base", 0)) == 1) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool2", int(row.get("pool", 0)) == 2) or bad
	bad = _check("catalog_status", str(row.get("status", "")) in ["live", "todo"]) or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("fairweather")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "fairweather":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	bad = _check("will_order", preload("res://scripts/will_rules.gd").line_has("fairweather")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("fairweather", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	bad = _check("live_atk1", int(main._card_base_atk("fairweather")) == 1) or bad
	bad = _check("live_hp2", int(main._card_base_hp("fairweather")) == 2) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"fairweather": {"id": "fairweather"}') >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_fairweather_on_spin(") >= 0) or bad
	bad = _check("helper_on_hp_lost", src.find("func _fairweather_on_hp_lost(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_fairweather_on_spin()") >= 0) or bad
	bad = _check("on_hp_lost_call", src.find("await _fairweather_on_hp_lost()") >= 0) or bad
	## Shrink half must stay retired (early return before the old -3 body).
	var lost_i: int = src.find("func _fairweather_on_hp_lost(")
	var lost_body: String = src.substr(lost_i, 500) if lost_i >= 0 else ""
	bad = _check("shrink_retired", lost_body.find("return") >= 0) or bad
	bad = _check("sticky_atk", src.find("fairweather_bonus") >= 0) or bad
	bad = _check("sticky_hp", src.find("fairweather_hp_bonus") >= 0) or bad
	bad = _check("heal_then_grow", src.find("_present_monster_heal(1") >= 0) or bad
	bad = _check("no_dev_preload", src.find('preload("res://scripts/dev/') < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"art_png",
		art.find('"fairweather": "res://assets/dungeon/extra/fairweather.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_grow", fam.find('"fairweather": "grow"') >= 0) or bad
	## Move paths must never call Fairweather On Spin.
	var try_i: int = src.find("func _try_move(")
	var try_end: int = src.find("\nfunc ", try_i + 10)
	var try_body: String = src.substr(try_i, (try_end - try_i) if try_end > try_i else 900)
	bad = _check("move_no_fairweather", try_body.find("_apply_fairweather_on_spin") < 0) or bad
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	bad = _check("shift_no_fairweather", shift_body.find("_apply_fairweather_on_spin") < 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array = [
		"res://assets/dungeon/extra/fairweather.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_base.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/fairweather_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/fairweather_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/fairweather_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/fairweather_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/fairweather_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/fairweather_slash_base.png",
		"res://assets/dungeon/anim/slash/fairweather_slash_f0.png",
		"res://assets/dungeon/anim/slash/fairweather_slash_f1.png",
		"res://assets/dungeon/anim/slash/fairweather_slash_f2.png",
		"res://assets/dungeon/anim/slash/fairweather_slash_f3.png",
	]
	bad = _check("art_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("exists_%s" % String(p).get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("fairweather") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_atk_strings() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) != "fairweather":
			continue
		for k in ["ability", "explainer", "reminder", "call_name", "log_hint", "flow", "notes"]:
			var t: String = str(m.get(k, ""))
			if t.find("ATK") >= 0:
				bad = _fail("no_ATK_%s" % k, t) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) != "fairweather":
			continue
		for k2 in ["ability", "explainer", "reminder", "call_name", "log_hint", "flow", "notes"]:
			var t2: String = str(m2.get(k2, ""))
			if t2.find("ATK") >= 0:
				bad = _fail("board_no_ATK_%s" % k2, t2) or bad
	## Runtime scripts must not preload scripts/dev/* (web export drops that folder).
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if main_src.find('preload("res://scripts/dev/') >= 0 or main_src.find("preload('res://scripts/dev/") >= 0:
		bad = _fail("runtime_dev_preload", "main.gd must not preload scripts/dev/") or bad
	if not bad:
		_pass("no_player_facing_ATK")
	return bad


func _spin_heals_then_grows() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("spin", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	if seat < 0:
		return _fail("spin", "fairweather missing")
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	main.wheel[seat]["atk_innate"] = 1
	main.wheel[seat]["spin_locked"] = false
	main.wheel[seat]["hp_locked"] = false
	main.hp = 4
	main._sync_wheel_stats()
	if int(_fw().get("hp", 0)) != 2 or int(_fw().get("atk", 0)) != 1:
		return _fail("spin", "precondition want 2/1 got %s/%s" % [_fw().get("hp"), _fw().get("atk")])
	await main._apply_fairweather_on_spin()
	if int(main.hp) != 5:
		return _fail("spin", "player should Heal to 5, got %s" % main.hp)
	if int(_fw().get("hp", 0)) != 4:
		return _fail("spin", "after Heal want HP 4 got %s" % _fw().get("hp"))
	if int(_fw().get("hp_max", 0)) != 4:
		return _fail("spin", "after Heal want hp_max 4 got %s" % _fw().get("hp_max"))
	if int(_fw().get("atk", 0)) != 3:
		return _fail("spin", "after Spin want Attack 3 got %s" % _fw().get("atk"))
	if main.hp != 5:
		return _fail("spin", "player Heal 1 want 5 got %s" % main.hp)
	return _pass("spin_gains_hp_and_atk")


func _heal_at_full_no_grow() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("full", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	main.hp = 6
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	await main._apply_fairweather_on_spin()
	if int(_fw().get("hp", 0)) != 2 or int(_fw().get("atk", 0)) != 1:
		return _fail("full", "no Heal means no grow, got %s/%s" % [_fw().get("hp"), _fw().get("atk")])
	return _pass("heal_at_full_no_grow")


func _lose_hp_no_shrink() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("lose", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	## Grown once: 6 HP / 5 Attack, then player Lose HP → 3 / 2.
	main.wheel[seat]["fairweather_bonus"] = 2
	main.wheel[seat]["fairweather_hp_bonus"] = 2
	main.wheel[seat]["hp"] = 6
	main.wheel[seat]["hp_max"] = 6
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["atk_innate"] = 5
	main.wheel[seat]["spin_locked"] = true
	main.wheel[seat]["hp_locked"] = false
	main._sync_wheel_stats()
	await main._fairweather_on_hp_lost()
	if int(_fw().get("hp", 0)) != 3:
		return _fail("lose", "want HP 3 got %s" % _fw().get("hp"))
	if int(_fw().get("hp_max", 0)) != 3:
		return _fail("lose", "want hp_max 3 got %s" % _fw().get("hp_max"))
	if int(_fw().get("atk", 0)) != 2:
		return _fail("lose", "want Attack 2 got %s" % _fw().get("atk"))
	_pass("lose_hp_shrinks")
	## Floor: printed 3 Attack with no stacks → -3 floors at 0; HP 4 → 1 (still alive).
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("floor", "could not stage")
	seat = _fw_seat()
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 4
	main.wheel[seat]["hp_max"] = 4
	main.wheel[seat]["atk"] = 3
	main.wheel[seat]["atk_innate"] = 3
	main.wheel[seat]["spin_locked"] = true
	main._sync_wheel_stats()
	await main._fairweather_on_hp_lost()
	if int(_fw().get("atk", 0)) != 0:
		return _fail("floor", "Attack must floor at 0, got %s" % _fw().get("atk"))
	if int(_fw().get("hp", 0)) != 1:
		return _fail("floor", "want HP 1 got %s" % _fw().get("hp"))
	return _pass("lose_hp_floors_atk")


func _blocked_zero_no_trigger() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("blocked", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	main.wheel[seat]["atk_innate"] = 1
	main.wheel[seat]["hp_locked"] = false
	main._sync_wheel_stats()
	## Fully Blocked hit: _note_hp_lost(0) returns before Fairweather fires.
	await main._note_hp_lost(0, 0)
	if int(_fw().get("hp", 0)) != 2 or int(_fw().get("atk", 0)) != 1:
		return _fail("blocked", "0 HP loss must not shrink Fairweather")
	return _pass("blocked_zero_no_trigger")


func _lethal_kills() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"fairweather",
		[]
	):
		return _fail("lethal", "could not stage")
	var main: Node = lib.main
	var seat: int = main.facing_index
	## Damaged to 2 HP so -3 is lethal. spin_locked so sync keeps the chip.
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 4
	main.wheel[seat]["atk"] = 3
	main.wheel[seat]["atk_innate"] = 3
	main.wheel[seat]["spin_locked"] = true
	main.wheel[seat]["hp_locked"] = false
	await main._fairweather_on_hp_lost()
	seat = _fw_seat()
	## Seat may be vacated (empty) after death sweep, or still present at 0 HP.
	if seat >= 0:
		if int(main.wheel[seat].get("hp", 0)) > 0:
			return _fail("lethal", "Fairweather should be dead, hp=%s" % main.wheel[seat].get("hp"))
	else:
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "fairweather" and int(main.wheel[i].get("hp", 0)) > 0:
				return _fail("lethal", "living Fairweather still on wheel")
	return _pass("lethal_kills_fairweather")


func _silence_blocks_both() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	main.wheel[seat]["hp_locked"] = false
	main.hp = 4
	main._mark_silenced(main.wheel[seat], true)
	main._sync_wheel_stats()
	await main._apply_fairweather_on_spin()
	if int(main.hp) != 4:
		return _fail("silence", "Silenced must not Heal, player hp=%s" % main.hp)
	if int(main.wheel[seat].get("hp", 0)) != 2 or int(main.wheel[seat].get("atk", 0)) != 1:
		return _fail("silence", "Silenced On Spin must not grow")
	await main._fairweather_on_hp_lost()
	if int(main.wheel[seat].get("hp", 0)) != 2 or int(main.wheel[seat].get("atk", 0)) != 1:
		return _fail("silence", "Lose HP must not shrink Fairweather")
	return _pass("silence_blocks_both")


func _undo_restores_all() -> bool:
	if not lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		[]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	var seat: int = _fw_seat()
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	main.wheel[seat]["atk_innate"] = 1
	main.wheel[seat]["hp_locked"] = false
	main.hp = 4
	main._sync_wheel_stats()
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._apply_fairweather_on_spin()
	if int(main.hp) != 5:
		return _fail("undo", "precondition Heal want player 5 got %s" % main.hp)
	if int(main.wheel[seat].get("hp", 0)) != 4 or int(main.wheel[seat].get("atk", 0)) != 3:
		return _fail("undo", "precondition grow want 4/3 got %s/%s" % [
			main.wheel[seat].get("hp"), main.wheel[seat].get("atk")
		])
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	seat = _fw_seat()
	if seat < 0:
		return _fail("undo", "fairweather missing after Undo")
	if int(main.hp) != 4:
		return _fail("undo", "Undo must restore player HP 4, got %s" % main.hp)
	if int(main.wheel[seat].get("hp", 0)) != 2:
		return _fail("undo", "Undo must restore HP 2, got %s" % main.wheel[seat].get("hp"))
	if int(main.wheel[seat].get("hp_max", 0)) != 2:
		return _fail("undo", "Undo must restore hp_max 2, got %s" % main.wheel[seat].get("hp_max"))
	if int(main.wheel[seat].get("atk", 0)) != 1:
		return _fail("undo", "Undo must restore Attack 1, got %s" % main.wheel[seat].get("atk"))
	if int(main.wheel[seat].get("fairweather_bonus", 0)) != 0:
		return _fail("undo", "Undo must clear fairweather_bonus")
	if int(main.wheel[seat].get("fairweather_hp_bonus", 0)) != 0:
		return _fail("undo", "Undo must clear fairweather_hp_bonus")
	return _pass("undo_restores_all")
