extends SceneTree
## Loner — Pool 3 Elite. Living-count HP / Attack, silence freeze, clamp-on-drop, Undo.
## Run: godot --headless --path . --script res://scripts/dev/loner_selftest.gd
## Expect: LONER_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "I have +1 HP and -2 Attack for each Monster on the wheel."
const OK_MARK := "LONER_OK"
const FAIL_MARK := "LONER_FAIL"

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
	failed = _assets_exist() or failed
	failed = _no_player_facing_ATK() or failed
	failed = await _six_wheel_starts_8hp_4atk() or failed
	failed = await _deaths_raise_atk_drop_max() or failed
	failed = await _damaged_clamps_never_killed_by_ally_death() or failed
	failed = await _silence_freezes_through_death() or failed
	failed = await _undo_restores_exact_stats() or failed
	failed = await _atk_mod_stacks_with_net() or failed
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


func _face() -> Dictionary:
	var main: Node = lib.main
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return {}
	return main.wheel[main.facing_index]


func _loner_seat() -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "loner":
			return i
	return -1


func _kill_non_loners_to(living_target: int) -> void:
	## Drop other living monsters until living count == living_target (Loner stays up).
	## spin_locked so a later formula refresh cannot restore catalog HP onto that seat.
	var main: Node = lib.main
	var guard: int = 0
	while main._living_monster_count() > living_target and guard < 12:
		guard += 1
		var killed := false
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "loner":
				continue
			if str(main.wheel[i].get("kind", "")) != "monster":
				continue
			if int(main.wheel[i].get("hp", 0)) <= 0:
				continue
			main.wheel[i]["hp"] = 0
			main.wheel[i]["spin_locked"] = true
			killed = true
			break
		if not killed:
			break
		main._sync_wheel_stats()


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "loner":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Loner") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Loner") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp2", int(row.get("hp_base", 0)) == 2) or bad
	bad = _check("catalog_atk16", int(row.get("atk_base", 0)) == 16) or bad
	bad = _check("catalog_tier2", int(row.get("tier", 0)) == 2) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("loner")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "loner":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b3", b3.has("loner")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("loner", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"loner": {"id": "loner"}') >= 0) or bad
	bad = _check("helper_innate", src.find("func _loner_innate_atk(") >= 0) or bad
	bad = _check("helper_paint_wheel", src.find("func _paint_loner_wheel(") >= 0) or bad
	bad = _check("helper_paint_seat", src.find("func _paint_loner_seat(") >= 0) or bad
	bad = _check("sync_calls_paint", src.find("_paint_loner_wheel()") >= 0) or bad
	bad = _check("silence_exception", src.find('id != "vampire" and id != "living_armor" and id != "loner"') >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"loner": "res://assets/dungeon/extra/loner.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_grow", fam.find('"loner": "grow"') >= 0) or bad
	return bad


func _assets_exist() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/loner.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_base.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/loner_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/loner_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/loner_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/loner_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/loner_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/loner_slash_base.png",
		"res://assets/dungeon/anim/slash/loner_slash_f0.png",
		"res://assets/dungeon/anim/slash/loner_slash_f1.png",
		"res://assets/dungeon/anim/slash/loner_slash_f2.png",
		"res://assets/dungeon/anim/slash/loner_slash_f3.png",
	]
	bad = _check("art_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("exists " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		var tex: Resource = load(p)
		bad = _check("load " + p.get_file(), tex != null) or bad
	var art = lib.main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("loner") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_facing_ATK() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) != "loner":
			continue
		for key in ["ability", "explainer", "reminder", "log_hint", "call_name", "name"]:
			var t: String = str(m.get(key, ""))
			if t.find("ATK") >= 0:
				bad = _check("no_ATK_%s" % key, false) or bad
			else:
				bad = _check("no_ATK_%s" % key, true) or bad
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	## New loner helpers must not introduce player-facing ATK labels in strings we own.
	var paint_i: int = src.find("func _paint_loner_wheel(")
	var seat_i: int = src.find("func _paint_loner_seat(")
	var chunk: String = ""
	if paint_i >= 0 and seat_i >= 0:
		chunk = src.substr(paint_i, mini(2500, src.length() - paint_i))
	bad = _check("helpers_no_ATK_string", chunk.find('"ATK"') < 0 and chunk.find("'ATK'") < 0) or bad
	return bad


func _six_wheel_starts_8hp_4atk() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["shield"]
	):
		return _fail("start6", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var face: Dictionary = _face()
	if main._living_monster_count() != 6:
		return _fail("start6", "want 6 living got %s" % main._living_monster_count())
	if int(face.get("hp", 0)) != 8 or int(face.get("hp_max", 0)) != 8:
		return _fail("start6", "want 8/8 HP got %s/%s" % [face.get("hp"), face.get("hp_max")])
	if int(face.get("atk", 0)) != 4:
		return _fail("start6", "want Attack 4 got %s" % face.get("atk"))
	return _pass("six_wheel_8hp_4atk")


func _deaths_raise_atk_drop_max() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["shield"]
	):
		return _fail("deaths", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	## 6 → 5: Attack 4 → 6, max HP 8 → 7
	_kill_non_loners_to(5)
	var f5: Dictionary = _face()
	if int(f5.get("atk", 0)) != 6:
		return _fail("deaths", "N=5 want Attack 6 got %s" % f5.get("atk"))
	if int(f5.get("hp_max", 0)) != 7:
		return _fail("deaths", "N=5 want max HP 7 got %s" % f5.get("hp_max"))
	## 5 → 1: Attack → 14, max HP → 3
	_kill_non_loners_to(1)
	var f1: Dictionary = _face()
	if main._living_monster_count() != 1:
		return _fail("deaths", "want 1 living got %s" % main._living_monster_count())
	if int(f1.get("atk", 0)) != 14:
		return _fail("deaths", "N=1 want Attack 14 got %s" % f1.get("atk"))
	if int(f1.get("hp_max", 0)) != 3:
		return _fail("deaths", "N=1 want max HP 3 got %s" % f1.get("hp_max"))
	return _pass("deaths_raise_atk_drop_max")


func _damaged_clamps_never_killed_by_ally_death() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["shield"]
	):
		return _fail("clamp", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var seat: int = _loner_seat()
	main.wheel[seat]["hp"] = 2
	main._sync_wheel_stats()
	if int(main.wheel[seat].get("hp", 0)) != 2:
		return _fail("clamp", "precondition damaged 2 HP got %s" % main.wheel[seat].get("hp"))
	_kill_non_loners_to(5)
	if int(main.wheel[seat].get("hp", 0)) != 2:
		return _fail("clamp", "N=5 damaged must stay 2, got %s" % main.wheel[seat].get("hp"))
	if int(main.wheel[seat].get("hp_max", 0)) != 7:
		return _fail("clamp", "N=5 max want 7 got %s" % main.wheel[seat].get("hp_max"))
	_kill_non_loners_to(1)
	if int(main.wheel[seat].get("hp", 0)) != 2:
		return _fail("clamp", "N=1 damaged must stay 2 (not killed), got %s" % main.wheel[seat].get("hp"))
	if int(main.wheel[seat].get("hp_max", 0)) != 3:
		return _fail("clamp", "N=1 max want 3 got %s" % main.wheel[seat].get("hp_max"))
	if int(main.wheel[seat].get("atk", 0)) != 14:
		return _fail("clamp", "N=1 Attack want 14 got %s" % main.wheel[seat].get("atk"))
	return _pass("damaged_clamps_never_killed")


func _silence_freezes_through_death() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var seat: int = _loner_seat()
	var freeze_hp: int = int(main.wheel[seat].get("hp", 0))
	var freeze_max: int = int(main.wheel[seat].get("hp_max", 0))
	var freeze_atk: int = int(main.wheel[seat].get("atk", 0))
	if freeze_hp != 8 or freeze_max != 8 or freeze_atk != 4:
		return _fail("silence", "precondition 8/8/4 got %s/%s/%s" % [freeze_hp, freeze_max, freeze_atk])
	main._mark_silenced(main.wheel[seat], true)
	main._sync_wheel_stats()
	_kill_non_loners_to(1)
	var face: Dictionary = main.wheel[seat]
	if int(face.get("hp", 0)) != freeze_hp or int(face.get("hp_max", 0)) != freeze_max:
		return _fail(
			"silence",
			"Silence must freeze HP %s/%s, got %s/%s" % [freeze_hp, freeze_max, face.get("hp"), face.get("hp_max")]
		)
	if int(face.get("atk", 0)) != freeze_atk:
		return _fail("silence", "Silence must freeze Attack %s, got %s" % [freeze_atk, face.get("atk")])
	return _pass("silence_freezes_through_death")


func _undo_restores_exact_stats() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var seat: int = _loner_seat()
	main.wheel[seat]["hp"] = 2
	main._sync_wheel_stats()
	## Snapshot damaged 6-monster state, then kill down and Undo.
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	var snap_hp: int = int(main.wheel[seat].get("hp", 0))
	var snap_max: int = int(main.wheel[seat].get("hp_max", 0))
	var snap_atk: int = int(main.wheel[seat].get("atk", 0))
	_kill_non_loners_to(1)
	if int(main.wheel[seat].get("atk", 0)) == snap_atk:
		return _fail("undo", "precondition: Attack should have changed before Undo")
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	seat = _loner_seat()
	if seat < 0:
		return _fail("undo", "loner missing after Undo")
	var face: Dictionary = main.wheel[seat]
	if int(face.get("hp", 0)) != snap_hp or int(face.get("hp_max", 0)) != snap_max:
		return _fail(
			"undo",
			"Undo HP want %s/%s got %s/%s" % [snap_hp, snap_max, face.get("hp"), face.get("hp_max")]
		)
	if int(face.get("atk", 0)) != snap_atk:
		return _fail("undo", "Undo Attack want %s got %s" % [snap_atk, face.get("atk")])
	return _pass("undo_restores_exact_stats")


func _atk_mod_stacks_with_net() -> bool:
	if not lib.stage(
		["loner", "golem", "wizard", "golem", "wizard", "golem"],
		"loner",
		["net"]
	):
		return _fail("net", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var seat: int = _loner_seat()
	## Innate 4 on a 6-monster wheel; Net-style −2 via atk_mod → 2.
	main.wheel[seat]["atk_mod"] = int(main.wheel[seat].get("atk_mod", 0)) - 2
	main._sync_wheel_stats()
	if int(main.wheel[seat].get("atk", 0)) != 2:
		return _fail("net", "want Attack 2 after −2 mod on innate 4, got %s" % main.wheel[seat].get("atk"))
	## After a death, innate becomes 6; mod still −2 → 4.
	_kill_non_loners_to(5)
	if int(main.wheel[seat].get("atk", 0)) != 4:
		return _fail("net", "want Attack 4 (innate 6 − 2) after death, got %s" % main.wheel[seat].get("atk"))
	return _pass("atk_mod_stacks_with_net")
