extends SceneTree
## Ohhhhhgr — Pool 5 Boss. God of Empathy: mirror other monsters' actual HP loss,
## recursive multi-Ohhhhhgr bounce with accelerating slash, Silence, Undo.
## Run: godot --headless --path . --script res://scripts/dev/ohhhhhgr_selftest.gd
## Expect: OHHHHHGR_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const ABILITY := "When any other Monster loses HP, I lose equal HP."
const OK_MARK := "OHHHHHGR_OK"
const FAIL_MARK := "OHHHHHGR_FAIL"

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
	failed = _no_runtime_dev_preload() or failed
	failed = await _basic_mirror_3() or failed
	failed = await _overkill_only_actual() or failed
	failed = await _blocked_zero_no_trigger() or failed
	failed = await _defeat_no_hp_loss_no_trigger() or failed
	failed = await _recursive_two_ohhhhhgrs() or failed
	failed = await _silence_disables() or failed
	failed = await _undo_restores() or failed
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


func _seat(id: String) -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _seats(id: String) -> Array[int]:
	var out: Array[int] = []
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			out.append(i)
	return out


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "ohhhhhgr":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Ohhhhhgr") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "God of Empathy") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp22", int(row.get("hp_base", 0)) == 22) or bad
	bad = _check("catalog_atk9", int(row.get("atk_base", 0)) == 9) or bad
	bad = _check("catalog_tier3", int(row.get("tier", 0)) == 3) or bad
	bad = _check("catalog_pool5", int(row.get("pool", 0)) == 5) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("ohhhhhgr")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "ohhhhhgr":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b5: Array = ((wo.get("sets", {}) as Dictionary).get("b5", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b5", b5.has("ohhhhhgr")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("ohhhhhgr", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"ohhhhhgr": {"id": "god_of_empathy"}') >= 0) or bad
	bad = _check("helper_on_hp_lost", src.find("func _ohhhhhgr_on_hp_lost(") >= 0) or bad
	bad = _check("helper_drain", src.find("func _ohhhhhgr_drain_queue(") >= 0) or bad
	bad = _check("helper_apply", src.find("func _ohhhhhgr_apply_empathy(") >= 0) or bad
	bad = _check("helper_reset", src.find("func _ohhhhhgr_reset_chain(") >= 0) or bad
	bad = _check("chip_hooks", src.find("await _ohhhhhgr_on_hp_lost(") >= 0) or bad
	bad = _check("chain_cap", src.find("OHHHHHGR_CHAIN_CAP") >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"ohhhhhgr": "res://assets/dungeon/extra/ohhhhhgr.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_grow", fam.find('"ohhhhhgr": "grow"') >= 0) or bad
	## No runtime preload of scripts/dev/*
	bad = _check("no_dev_preload_main", src.find('preload("res://scripts/dev/') < 0) or bad
	return bad


func _assets_exist() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/ohhhhhgr.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_base.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/ohhhhhgr_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/ohhhhhgr_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/ohhhhhgr_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/ohhhhhgr_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/ohhhhhgr_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/ohhhhhgr_slash_base.png",
		"res://assets/dungeon/anim/slash/ohhhhhgr_slash_f0.png",
		"res://assets/dungeon/anim/slash/ohhhhhgr_slash_f1.png",
		"res://assets/dungeon/anim/slash/ohhhhhgr_slash_f2.png",
		"res://assets/dungeon/anim/slash/ohhhhhgr_slash_f3.png",
		"res://assets/dungeon/anim/hit/ohhhhhgr_hit_f0.png",
		"res://assets/dungeon/anim/hit/ohhhhhgr_hit_f1.png",
	]
	bad = _check("art_count_19", paths.size() == 19) or bad
	for p in paths:
		bad = _check("exists " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		var tex: Resource = load(p)
		bad = _check("load " + p.get_file(), tex != null) or bad
	var art = lib.main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("ohhhhhgr") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_facing_ATK() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) != "ohhhhhgr":
			continue
		for key in ["ability", "explainer", "reminder", "log_hint", "call_name", "name"]:
			var t: String = str(m.get(key, ""))
			bad = _check("no_ATK_%s" % key, t.find("ATK") < 0) or bad
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var i0: int = src.find("func _ohhhhhgr_on_hp_lost(")
	var i1: int = src.find("func _slay_ohhhhhgr_at(")
	if i0 >= 0 and i1 > i0:
		var chunk: String = src.substr(i0, i1 - i0)
		bad = _check("helpers_no_ATK_string", chunk.find('"ATK"') < 0 and chunk.find("'ATK'") < 0) or bad
	return bad


func _no_runtime_dev_preload() -> bool:
	var bad := false
	## Ohhhhhgr helpers must not preload/load scripts/dev (web export drops that folder).
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var i0: int = src.find("func _ohhhhhgr_on_hp_lost(")
	var i1: int = src.find("func _flash_banner(")
	var chunk: String = ""
	if i0 >= 0 and i1 > i0:
		chunk = src.substr(i0, i1 - i0)
	var has_dev_load: bool = chunk.find('preload("res://scripts/dev/') >= 0 \
		or chunk.find('load("res://scripts/dev/') >= 0
	bad = _check("ohhhhhgr_helpers_no_dev_load", not has_dev_load) or bad
	return bad


func _basic_mirror_3() -> bool:
	if not lib.stage(
		["ohhhhhgr", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("mirror3", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	var go: int = main.facing_index
	if oh < 0 or go < 0:
		return _fail("mirror3", "missing seats")
	## Golem 5 HP → deal 3 → 2 HP; Ohhhhhgr 22 → 19.
	main.wheel[go]["hp"] = 5
	main.wheel[go]["hp_max"] = 5
	main.wheel[oh]["hp"] = 22
	main.wheel[oh]["hp_max"] = 22
	if not await lib.run(func() -> void: await main._deal_atk_at(go, 3)):
		return _fail("mirror3", "deal timed out")
	if int(main.wheel[go].get("hp", -1)) != 2:
		return _fail("mirror3", "golem want 2 HP got %s" % main.wheel[go].get("hp"))
	if int(main.wheel[oh].get("hp", -1)) != 19:
		return _fail("mirror3", "Ohhhhhgr want 19 HP got %s" % main.wheel[oh].get("hp"))
	return _pass("mirror_3_damage")


func _overkill_only_actual() -> bool:
	if not lib.stage(
		["ohhhhhgr", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("overkill", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	var go: int = main.facing_index
	main.wheel[go]["hp"] = 2
	main.wheel[go]["hp_max"] = 2
	main.wheel[oh]["hp"] = 22
	main.wheel[oh]["hp_max"] = 22
	if not await lib.run(func() -> void: await main._deal_atk_at(go, 10)):
		return _fail("overkill", "deal timed out")
	if int(main.wheel[go].get("hp", -1)) != 0:
		return _fail("overkill", "golem want 0 got %s" % main.wheel[go].get("hp"))
	## actual_lost = 2, not 10
	if int(main.wheel[oh].get("hp", -1)) != 20:
		return _fail("overkill", "Ohhhhhgr want 20 (lost 2) got %s" % main.wheel[oh].get("hp"))
	return _pass("overkill_actual_only")


func _blocked_zero_no_trigger() -> bool:
	if not lib.stage(
		["ohhhhhgr", "goblin", "wizard", "golem", "wizard", "golem"],
		"goblin",
		["shield"]
	):
		return _fail("blocked", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	var gb: int = main.facing_index
	main.wheel[oh]["hp"] = 22
	main.wheel[oh]["hp_max"] = 22
	var before: int = int(main.wheel[oh].get("hp", 0))
	## Goblin is immune to Attack — 0 actual HP loss.
	if not await lib.run(func() -> void: await main._deal_atk_at(gb, 5)):
		return _fail("blocked", "deal timed out")
	if int(main.wheel[oh].get("hp", -1)) != before:
		return _fail("blocked", "Ohhhhhgr must stay %s, got %s" % [before, main.wheel[oh].get("hp")])
	return _pass("blocked_zero_no_trigger")


func _defeat_no_hp_loss_no_trigger() -> bool:
	if not lib.stage(
		["ohhhhhgr", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["da_boot"]
	):
		return _fail("defeat", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	main.hp = 10
	## Face golem under player HP so Boot can Defeat.
	lib.set_face(4, 3)
	main.wheel[oh]["hp"] = 22
	main.wheel[oh]["hp_max"] = 22
	var before: int = int(main.wheel[oh].get("hp", 0))
	var uid: int = lib.uid_of("da_boot")
	if uid < 0:
		return _fail("defeat", "Boot missing from hand")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("defeat", "Boot use timed out")
	## Re-find Ohhhhhgr — wheel may have collapsed.
	oh = _seat("ohhhhhgr")
	if oh < 0:
		return _fail("defeat", "Ohhhhhgr missing after Boot")
	if int(main.wheel[oh].get("hp", -1)) != before:
		return _fail(
			"defeat",
			"Defeat without HP loss must not hurt Ohhhhhgr; want %s got %s" % [before, main.wheel[oh].get("hp")]
		)
	return _pass("defeat_no_hp_loss_no_trigger")


func _recursive_two_ohhhhhgrs() -> bool:
	if not lib.stage(
		["ohhhhhgr", "ohhhhhgr", "golem", "wizard", "golem", "wizard"],
		"golem",
		["shield"]
	):
		return _fail("recurse", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var ohs: Array[int] = _seats("ohhhhhgr")
	if ohs.size() != 2:
		return _fail("recurse", "want 2 Ohhhhhgrs got %s" % ohs.size())
	var go: int = main.facing_index
	main.wheel[go]["hp"] = 3
	main.wheel[go]["hp_max"] = 3
	for i in ohs:
		main.wheel[i]["hp"] = 5
		main.wheel[i]["hp_max"] = 5
	if not await lib.run(func() -> void: await main._deal_atk_at(go, 3), 60.0):
		return _fail("recurse", "deal timed out")
	## Both Ohhhhhgrs should be dead from the bounce (5+5 mirrored until gone).
	var living_oh := 0
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) != "ohhhhhgr":
			continue
		if int(main.wheel[i].get("hp", 0)) > 0:
			living_oh += 1
	if living_oh != 0:
		return _fail("recurse", "both Ohhhhhgrs should be dead, living=%s" % living_oh)
	## Depth / dur_scale probe: manual queue drain with two living Ohhhhhgrs.
	if not lib.stage(
		["ohhhhhgr", "ohhhhhgr", "golem", "wizard", "golem", "wizard"],
		"golem",
		["shield"]
	):
		return _fail("recurse_probe", "could not restage")
	main = lib.main
	main._sync_wheel_stats()
	ohs = _seats("ohhhhhgr")
	for i in ohs:
		main.wheel[i]["hp"] = 3
		main.wheel[i]["hp_max"] = 3
	main._ohhhhhgr_reset_chain()
	main._ohhhhhgr_queue.append({"src": main.facing_index, "lost": 1})
	main._ohhhhhgr_draining = true
	main._ohhhhhgr_chain_depth = 0
	var depths: Array[int] = []
	var guard := 0
	while not main._ohhhhhgr_queue.is_empty() and guard < 64:
		guard += 1
		var ev: Dictionary = main._ohhhhhgr_queue.pop_front()
		await main._ohhhhhgr_apply_empathy(int(ev.get("src", -1)), int(ev.get("lost", 0)))
		depths.append(int(main._ohhhhhgr_chain_depth))
	main._ohhhhhgr_reset_chain()
	if depths.is_empty() or depths[depths.size() - 1] < 2:
		return _fail("recurse_probe", "depth must accelerate past 1, got %s" % str(depths))
	var d2: float = JUICE.repeat_dur_scale(1)
	var d3: float = JUICE.repeat_dur_scale(2)
	if not is_equal_approx(d2, 0.5) or not (d3 < d2):
		return _fail("recurse_probe", "dur_scale must accelerate (d2=%s d3=%s)" % [d2, d3])
	return _pass("recursive_two_ohhhhhgrs_accelerate")


func _silence_disables() -> bool:
	if not lib.stage(
		["ohhhhhgr", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	var go: int = main.facing_index
	main.wheel[go]["hp"] = 5
	main.wheel[oh]["hp"] = 22
	main._mark_silenced(main.wheel[oh], true)
	main._sync_wheel_stats()
	if not main._is_silenced(main.wheel[oh]):
		return _fail("silence", "precondition: Ohhhhhgr not silenced after mark")
	if not await lib.run(func() -> void: await main._deal_atk_at(go, 3)):
		return _fail("silence", "deal timed out")
	oh = _seat("ohhhhhgr")
	if int(main.wheel[oh].get("hp", -1)) != 22:
		return _fail("silence", "Silenced Ohhhhhgr must stay 22, got %s" % main.wheel[oh].get("hp"))
	return _pass("silence_disables")


func _undo_restores() -> bool:
	if not lib.stage(
		["ohhhhhgr", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	main._sync_wheel_stats()
	var oh: int = _seat("ohhhhhgr")
	var go: int = main.facing_index
	main.wheel[go]["hp"] = 5
	main.wheel[oh]["hp"] = 22
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	var snap_oh: int = int(main.wheel[oh].get("hp", 0))
	var snap_go: int = int(main.wheel[go].get("hp", 0))
	if not await lib.run(func() -> void: await main._deal_atk_at(go, 3)):
		return _fail("undo", "deal timed out")
	if int(main.wheel[oh].get("hp", 0)) == snap_oh:
		return _fail("undo", "precondition: Ohhhhhgr HP should have dropped")
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	oh = _seat("ohhhhhgr")
	go = lib.seat_of("golem")
	if oh < 0 or go < 0:
		return _fail("undo", "seats missing after Undo")
	if int(main.wheel[oh].get("hp", -1)) != snap_oh:
		return _fail("undo", "Ohhhhhgr want %s got %s" % [snap_oh, main.wheel[oh].get("hp")])
	if int(main.wheel[go].get("hp", -1)) != snap_go:
		return _fail("undo", "golem want %s got %s" % [snap_go, main.wheel[go].get("hp")])
	return _pass("undo_restores_exact")
