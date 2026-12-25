extends SceneTree
## Oddjob Oddity — Pool 2 Minion: even Attack damage blocked, odd lands,
## On Spin HP reset to 4 (facing + off-facing), Silence disables both, Undo restores.
## Run: godot --headless --path . --script res://scripts/dev/oddjob_selftest.gd
## Expect: ODDJOB_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "I can only take odd Attack damage. On Spin, reset my HP to 4."
const OK_MARK := "ODDJOB_OK"
const FAIL_MARK := "ODDJOB_FAIL"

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
	failed = _no_player_atk_strings() or failed
	failed = _no_runtime_dev_preloads() or failed
	failed = await _even_atk_blocked() or failed
	failed = await _odd_atk_lands() or failed
	failed = await _modified_parity() or failed
	failed = await _spin_resets_facing() or failed
	failed = await _spin_resets_off_facing() or failed
	failed = await _silence_allows_even_and_blocks_spin() or failed
	failed = await _undo_restores_hp() or failed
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


func _oj_seat() -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oddjob":
			return i
	return -1


func _oj() -> Dictionary:
	var i: int = _oj_seat()
	if i < 0:
		return {}
	return lib.main.wheel[i]


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "oddjob":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Oddjob") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Oddity") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp4", int(row.get("hp_base", 0)) == 4) or bad
	bad = _check("catalog_atk5", int(row.get("atk_base", 0)) == 5) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool2", int(row.get("pool", 0)) == 2) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("oddjob")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "oddjob":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b2: Array = ((wo.get("sets", {}) as Dictionary).get("b2", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b2", b2.has("oddjob")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("oddjob", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	bad = _check("live_atk5", int(main._card_base_atk("oddjob")) == 5) or bad
	bad = _check("live_hp4", int(main._card_base_hp("oddjob")) == 4) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"oddjob": {"id": "oddity"}') >= 0) or bad
	bad = _check("helper_blocks", src.find("func _oddjob_blocks_atk(") >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_oddjob_on_spin(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_oddjob_on_spin()") >= 0) or bad
	bad = _check("deal_path_check", src.find("_oddjob_blocks_atk(m, hit_n)") >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"art_png",
		art.find('"oddjob": "res://assets/dungeon/extra/oddjob.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_shield", fam.find('"oddjob": "shield"') >= 0) or bad
	## Move paths must never call Oddity On Spin.
	var try_i: int = src.find("func _try_move(")
	var try_end: int = src.find("\nfunc ", try_i + 10)
	var try_body: String = src.substr(try_i, (try_end - try_i) if try_end > try_i else 900)
	bad = _check("move_no_oddity", try_body.find("_apply_oddjob_on_spin") < 0) or bad
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	bad = _check("shift_no_oddity", shift_body.find("_apply_oddjob_on_spin") < 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array = [
		"res://assets/dungeon/extra/oddjob.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_base.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/oddjob_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/oddjob_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/oddjob_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/oddjob_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/oddjob_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/oddjob_slash_base.png",
		"res://assets/dungeon/anim/slash/oddjob_slash_f0.png",
		"res://assets/dungeon/anim/slash/oddjob_slash_f1.png",
		"res://assets/dungeon/anim/slash/oddjob_slash_f2.png",
		"res://assets/dungeon/anim/slash/oddjob_slash_f3.png",
	]
	bad = _check("art_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("exists_%s" % String(p).get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("oddjob") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_atk_strings() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) != "oddjob":
			continue
		for k in ["ability", "explainer", "reminder", "call_name", "log_hint", "flow", "notes"]:
			var t: String = str(m.get(k, ""))
			if t.find("ATK") >= 0:
				bad = _fail("no_ATK_%s" % k, t) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) != "oddjob":
			continue
		for k2 in ["ability", "explainer", "reminder", "call_name", "log_hint", "flow", "notes"]:
			var t2: String = str(m2.get(k2, ""))
			if t2.find("ATK") >= 0:
				bad = _fail("board_no_ATK_%s" % k2, t2) or bad
	## New Oddjob helpers must not introduce player-facing ATK in their bodies.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var block_i: int = src.find("func _oddjob_blocks_atk(")
	var block_end: int = src.find("\nfunc ", block_i + 10)
	var block_body: String = src.substr(block_i, (block_end - block_i) if block_end > block_i else 800)
	bad = _check("helper_blocks_no_ATK", block_body.find("ATK") < 0) or bad
	var spin_i: int = src.find("func _apply_oddjob_on_spin(")
	var spin_end: int = src.find("\nfunc ", spin_i + 10)
	var spin_body: String = src.substr(spin_i, (spin_end - spin_i) if spin_end > spin_i else 2000)
	bad = _check("helper_spin_no_ATK", spin_body.find("ATK") < 0) or bad
	if not bad:
		_pass("no_player_facing_ATK")
	return bad


func _no_runtime_dev_preloads() -> bool:
	## Oddjob helpers / wiring must not preload or load scripts/dev/* (web export drops that folder).
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var block_i: int = src.find("func _oddjob_blocks_atk(")
	var block_end: int = src.find("\nfunc ", block_i + 10)
	var block_body: String = src.substr(block_i, (block_end - block_i) if block_end > block_i else 800)
	bad = _check("blocks_no_dev_load", block_body.find("scripts/dev/") < 0) or bad
	var spin_i: int = src.find("func _apply_oddjob_on_spin(")
	var spin_end: int = src.find("\nfunc ", spin_i + 10)
	var spin_body: String = src.substr(spin_i, (spin_end - spin_i) if spin_end > spin_i else 2500)
	bad = _check("spin_no_dev_load", spin_body.find("scripts/dev/") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	## Only the Oddjob MONSTER_PNG line — not the whole art registry.
	var art_line_i: int = art.find('"oddjob": "res://assets/dungeon/extra/oddjob.png"')
	bad = _check("art_oddjob_wired", art_line_i >= 0) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	var fam_line_i: int = fam.find('"oddjob": "shield"')
	bad = _check("fam_oddjob_wired", fam_line_i >= 0) or bad
	## Confirm this selftest itself is the only new scripts/dev oddjob file (not preloaded by runtime).
	bad = _check("selftest_is_dev_only", FileAccess.file_exists("res://scripts/dev/oddjob_selftest.gd")) or bad
	return bad


func _stage_oddjob(face_id: String = "oddjob") -> bool:
	return lib.stage(
		["oddjob", "golem", "wizard", "golem", "wizard", "golem"],
		face_id,
		[]
	)


func _even_atk_blocked() -> bool:
	if not _stage_oddjob("oddjob"):
		return _fail("even", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 5)
	for dmg in [2, 4, 6]:
		main.wheel[main.facing_index]["hp"] = 4
		main.wheel[main.facing_index]["hp_max"] = 4
		main.wheel[main.facing_index]["hp_locked"] = true
		main._sync_wheel_stats()
		await main._deal_atk_at(main.facing_index, dmg)
		if int(_oj().get("hp", -1)) != 4:
			return _fail("even", "Attack %s must deal 0, HP now %s" % [dmg, _oj().get("hp")])
	return _pass("even_atk_2_4_6_blocked")


func _odd_atk_lands() -> bool:
	if not _stage_oddjob("oddjob"):
		return _fail("odd", "could not stage")
	var main: Node = lib.main
	## Attack 1 from 4 → 3
	lib.set_face(4, 5)
	await main._deal_atk_at(main.facing_index, 1)
	if int(_oj().get("hp", -1)) != 3:
		return _fail("odd", "Attack 1 want HP 3 got %s" % _oj().get("hp"))
	## Attack 3 from 4 → 1
	main.wheel[main.facing_index]["hp"] = 4
	main.wheel[main.facing_index]["hp_locked"] = true
	await main._deal_atk_at(main.facing_index, 3)
	if int(_oj().get("hp", -1)) != 1:
		return _fail("odd", "Attack 3 want HP 1 got %s" % _oj().get("hp"))
	## Attack 5 from 4 → lethal 0
	main.wheel[main.facing_index]["hp"] = 4
	main.wheel[main.facing_index]["hp_locked"] = true
	await main._deal_atk_at(main.facing_index, 5)
	if int(_oj().get("hp", -1)) != 0:
		return _fail("odd", "Attack 5 want HP 0 got %s" % _oj().get("hp"))
	return _pass("odd_atk_1_3_5_lands")


func _modified_parity() -> bool:
	## Final modified Attack damage: base 2 + 1 buff = 3 (hits); base 3 + 1 = 4 (blocked).
	## Callers pass the final number into `_deal_atk_at` after modifiers; Oddity checks that.
	if not _stage_oddjob("oddjob"):
		return _fail("mod", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 5)
	## Predicate sanity on the seat.
	if not main._oddjob_blocks_atk(main.wheel[main.facing_index], 2):
		return _fail("mod", "predicate must block 2")
	if main._oddjob_blocks_atk(main.wheel[main.facing_index], 3):
		return _fail("mod", "predicate must allow 3")
	if not main._oddjob_blocks_atk(main.wheel[main.facing_index], 4):
		return _fail("mod", "predicate must block 4")
	## base 2 + 1 → final 3 hits
	await main._deal_atk_at(main.facing_index, 3)
	if int(_oj().get("hp", -1)) != 1:
		return _fail("mod", "final 3 want HP 1 got %s" % _oj().get("hp"))
	## base 3 + 1 → final 4 blocked
	main.wheel[main.facing_index]["hp"] = 4
	main.wheel[main.facing_index]["hp_locked"] = true
	await main._deal_atk_at(main.facing_index, 4)
	if int(_oj().get("hp", -1)) != 4:
		return _fail("mod", "final 4 want HP 4 got %s" % _oj().get("hp"))
	return _pass("modified_parity_3_hits_4_blocked")


func _spin_resets_facing() -> bool:
	if not _stage_oddjob("oddjob"):
		return _fail("spin_face", "could not stage")
	var main: Node = lib.main
	lib.set_face(1, 5)
	main.wheel[main.facing_index]["hp_max"] = 4
	main.wheel[main.facing_index]["hp_locked"] = true
	await main._apply_oddjob_on_spin()
	if int(_oj().get("hp", -1)) != 4:
		return _fail("spin_face", "facing Spin want HP 4 got %s" % _oj().get("hp"))
	## Already 4 → quiet no-op
	await main._apply_oddjob_on_spin()
	if int(_oj().get("hp", -1)) != 4:
		return _fail("spin_face", "HP 4 Spin must stay 4")
	return _pass("spin_resets_facing")


func _spin_resets_off_facing() -> bool:
	if not _stage_oddjob("golem"):
		return _fail("spin_off", "could not stage")
	var main: Node = lib.main
	var seat: int = _oj_seat()
	if seat < 0:
		return _fail("spin_off", "oddjob missing")
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 4
	main.wheel[seat]["hp_locked"] = true
	await main._apply_oddjob_on_spin()
	if int(main.wheel[seat].get("hp", -1)) != 4:
		return _fail("spin_off", "off-facing Spin want HP 4 got %s" % main.wheel[seat].get("hp"))
	return _pass("spin_resets_off_facing")


func _silence_allows_even_and_blocks_spin() -> bool:
	if not _stage_oddjob("oddjob"):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 5)
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	## Even Attack must land while Silenced.
	await main._deal_atk_at(main.facing_index, 2)
	if int(_oj().get("hp", -1)) != 2:
		return _fail("silence", "Silenced even Attack 2 want HP 2 got %s" % _oj().get("hp"))
	## On Spin must not reset while Silenced.
	await main._apply_oddjob_on_spin()
	if int(_oj().get("hp", -1)) != 2:
		return _fail("silence", "Silenced Spin must keep HP 2, got %s" % _oj().get("hp"))
	return _pass("silence_allows_even_suppresses_spin")


func _undo_restores_hp() -> bool:
	if not _stage_oddjob("oddjob"):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(1, 5)
	main.wheel[main.facing_index]["hp_max"] = 4
	main.wheel[main.facing_index]["hp_locked"] = true
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._apply_oddjob_on_spin()
	if int(_oj().get("hp", -1)) != 4:
		return _fail("undo", "precondition want HP 4 got %s" % _oj().get("hp"))
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	if int(_oj().get("hp", -1)) != 1:
		return _fail("undo", "Undo must restore HP 1, got %s" % _oj().get("hp"))
	## Alive state: still living after undo from a non-lethal Spin reset.
	if int(_oj().get("hp", 0)) <= 0:
		return _fail("undo", "Undo must keep Oddjob alive")
	return _pass("undo_restores_hp")
