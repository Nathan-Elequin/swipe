extends SceneTree
## Admirer Devoted — Pool 3 Minion: Spin heals player to full then Gains that Attack,
## quiet +0 at full HP, Move no-op, Silence freeze, Undo, art load.
## Run: godot --headless --path . --script res://scripts/dev/admirer_selftest.gd
## Expect: ADMIRER_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "When you Spin me, I Heal you to full and then Gain that much Attack."
const OK_MARK := "ADMIRER_OK"
const FAIL_MARK := "ADMIRER_FAIL"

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
	failed = await _spin_heals_and_gains() or failed
	failed = await _full_hp_quiet() or failed
	failed = await _second_spin_stacks() or failed
	failed = await _move_does_not_trigger() or failed
	failed = await _silence_blocks_keeps_atk() or failed
	failed = await _undo_rolls_back() or failed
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
	return main.wheel[main.facing_index]


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "admirer":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Admirer") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Devoted") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp5", int(row.get("hp_base", 0)) == 5) or bad
	bad = _check("catalog_atk2", int(row.get("atk_base", 0)) == 2) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("admirer")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "admirer":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b3", b3.has("admirer")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("admirer", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"admirer": {"id": "devoted"}') >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_admirer_on_spin(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_admirer_on_spin()") >= 0) or bad
	bad = _check("sticky_bonus", src.find('s.get("admirer_bonus", 0)') >= 0) or bad
	bad = _check("seat_init", src.find('"admirer_bonus": 0') >= 0) or bad
	## Move / shift must never call Devoted (only the Spin facing-gate does).
	var try_i: int = src.find("func _try_move(")
	var try_end: int = src.find("\nfunc ", try_i + 10)
	var try_body: String = src.substr(try_i, (try_end - try_i) if try_end > try_i else 900)
	bad = _check("try_move_clean", try_body.find("_apply_admirer_on_spin") < 0) or bad
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	bad = _check("shift_facing_clean", shift_body.find("_apply_admirer_on_spin") < 0) or bad
	## Player-facing ATK ban in the new helper block.
	var spin_i: int = src.find("func _apply_admirer_on_spin(")
	var spin_end: int = src.find("\nfunc ", spin_i + 10)
	var spin_body: String = src.substr(spin_i, (spin_end - spin_i) if spin_end > spin_i else 1600)
	bad = _check("helper_no_ATK_string", spin_body.find('"ATK"') < 0 and spin_body.find(" ATK ") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"admirer": "res://assets/dungeon/extra/admirer.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_heal", fam.find('"admirer": "heal"') >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/admirer.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_base.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/admirer_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/admirer_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/admirer_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/admirer_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/admirer_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/admirer_slash_base.png",
		"res://assets/dungeon/anim/slash/admirer_slash_f0.png",
		"res://assets/dungeon/anim/slash/admirer_slash_f1.png",
		"res://assets/dungeon/anim/slash/admirer_slash_f2.png",
		"res://assets/dungeon/anim/slash/admirer_slash_f3.png",
	]
	bad = _check("art_file_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("asset_%s" % p.get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("admirer") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _spin_heals_and_gains() -> bool:
	## Player at 3/6 HP spins Admirer -> heal to 6/6, Attack 2 -> 5.
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"admirer",
		["shield"]
	):
		return _fail("spin1", "could not stage")
	var main: Node = lib.main
	lib.set_face(5, 2)
	main.hp = 3
	main._refresh()
	if main._missing_hp() != 3:
		return _fail("spin1", "precondition missing want 3 got %s" % main._missing_hp())
	await main._apply_admirer_on_spin()
	if main.hp != 6:
		return _fail("spin1", "player HP want 6 got %s" % main.hp)
	var face: Dictionary = _face()
	if int(face.get("atk", 0)) != 5:
		return _fail("spin1", "Admirer Attack want 5 got %s" % face.get("atk"))
	if int(face.get("admirer_bonus", 0)) != 3:
		return _fail("spin1", "admirer_bonus want 3 got %s" % face.get("admirer_bonus"))
	return _pass("spin_heals_3_gains_3")


func _full_hp_quiet() -> bool:
	## Player at full HP (6/6) spins Admirer -> quiet +0, Attack stays 5.
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"admirer",
		["shield"]
	):
		return _fail("quiet", "could not stage")
	var main: Node = lib.main
	lib.set_face(5, 2)
	## Seed a prior Devoted gain so Attack is already 5.
	main.wheel[main.facing_index]["admirer_bonus"] = 3
	main.wheel[main.facing_index]["atk"] = 5
	main.wheel[main.facing_index]["atk_innate"] = 5
	main.hp = 6
	main._refresh()
	await main._apply_admirer_on_spin()
	if main.hp != 6:
		return _fail("quiet", "full HP must stay 6, got %s" % main.hp)
	if int(_face().get("atk", 0)) != 5:
		return _fail("quiet", "Attack must stay 5, got %s" % _face().get("atk"))
	if int(_face().get("admirer_bonus", 0)) != 3:
		return _fail("quiet", "bonus must stay 3 on quiet +0")
	return _pass("full_hp_quiet_plus_zero")


func _second_spin_stacks() -> bool:
	## Player takes 2 damage (4/6) and spins again -> heal to 6/6, Attack 5 -> 7.
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"admirer",
		["shield"]
	):
		return _fail("stack", "could not stage")
	var main: Node = lib.main
	lib.set_face(5, 2)
	main.wheel[main.facing_index]["admirer_bonus"] = 3
	main.wheel[main.facing_index]["atk"] = 5
	main.wheel[main.facing_index]["atk_innate"] = 5
	main.hp = 4
	main._refresh()
	if main._missing_hp() != 2:
		return _fail("stack", "precondition missing want 2 got %s" % main._missing_hp())
	await main._apply_admirer_on_spin()
	if main.hp != 6:
		return _fail("stack", "player HP want 6 got %s" % main.hp)
	if int(_face().get("atk", 0)) != 7:
		return _fail("stack", "Admirer Attack want 7 got %s" % _face().get("atk"))
	if int(_face().get("admirer_bonus", 0)) != 5:
		return _fail("stack", "admirer_bonus want 5 got %s" % _face().get("admirer_bonus"))
	return _pass("second_spin_stacks_2")


func _move_does_not_trigger() -> bool:
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("move", "could not stage")
	var main: Node = lib.main
	var seat: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "admirer":
			seat = i
			break
	if seat < 0:
		return _fail("move", "admirer missing from wheel")
	main.wheel[seat]["hp"] = 5
	main.wheel[seat]["hp_max"] = 5
	main.wheel[seat]["atk"] = 2
	main.wheel[seat]["admirer_bonus"] = 0
	main.hp = 3
	main.moves_left = 4
	var dir: int = 0
	for d in [1, -1]:
		if main._live_neighbor_seat(main.facing_index, d) == seat:
			dir = d
			break
	if dir == 0:
		var beside: int = (seat + 1) % main.wheel.size()
		main.facing_index = beside
		main.wheel[beside]["spin_locked"] = true
		main.phase = "fighting"
		dir = -1 if main._live_neighbor_seat(beside, -1) == seat else 1
	var before_atk: int = int(main.wheel[seat].get("atk", 0))
	var before_hp: int = main.hp
	await main._shift_facing(dir, true)
	if main.facing_index != seat:
		return _fail("move", "expected to land on Admirer via Move, facing=%s" % main.facing_index)
	if main.hp != before_hp:
		return _fail("move", "Move onto Admirer must not Heal (hp %s → %s)" % [before_hp, main.hp])
	if int(main.wheel[seat].get("atk", 0)) != before_atk:
		return _fail("move", "Move must not raise Attack")
	return _pass("move_does_not_trigger")


func _silence_blocks_keeps_atk() -> bool:
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"admirer",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(5, 2)
	main.wheel[main.facing_index]["admirer_bonus"] = 5
	main.wheel[main.facing_index]["atk"] = 7
	main.wheel[main.facing_index]["atk_innate"] = 7
	main.hp = 3
	main._refresh()
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	## Already-gained Attack must stay (sticky / frozen).
	if int(_face().get("atk", 0)) != 7:
		return _fail("silence", "Silence must keep Attack 7, got %s" % _face().get("atk"))
	await main._apply_admirer_on_spin()
	if main.hp != 3:
		return _fail("silence", "Silenced Spin must not Heal (hp now %s)" % main.hp)
	if int(_face().get("atk", 0)) != 7:
		return _fail("silence", "Silenced Spin must not gain more Attack")
	return _pass("silence_blocks_keeps_atk")


func _undo_rolls_back() -> bool:
	if not lib.stage(
		["admirer", "golem", "wizard", "golem", "wizard", "golem"],
		"admirer",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(5, 2)
	main.hp = 3
	main._refresh()
	## Snapshot the pre-Devoted board the same way a Spin arms Undo.
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._apply_admirer_on_spin()
	if main.hp != 6 or int(_face().get("atk", 0)) != 5:
		return _fail("undo", "precondition want hp6 atk5 got hp%s atk%s" % [main.hp, _face().get("atk")])
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	if main.hp != 3:
		return _fail("undo", "Undo must restore player HP 3, got %s" % main.hp)
	var face: Dictionary = _face()
	if int(face.get("atk", 0)) != 2:
		return _fail("undo", "Undo must restore Attack 2, got %s" % face.get("atk"))
	if int(face.get("admirer_bonus", 0)) != 0:
		return _fail("undo", "Undo must clear admirer_bonus, got %s" % face.get("admirer_bonus"))
	return _pass("undo_rolls_back")
