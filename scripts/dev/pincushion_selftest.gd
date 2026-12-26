extends SceneTree
## Pincushion Stick Up — Pool 3 Minion, Spin HP grow, Attack-Item scoring, Move no-op,
## Silence freeze, Undo, art load.
## Run: godot --headless --path . --script res://scripts/dev/pincushion_selftest.gd
## Expect: PINCUSHION_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "When you Spin me, I gain HP equal to your strongest Attack Item."
const OK_MARK := "PINCUSHION_OK"
const FAIL_MARK := "PINCUSHION_FAIL"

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
	failed = await _spin_grows_and_stacks() or failed
	failed = await _scoring_rules() or failed
	failed = await _zero_attack_quiet() or failed
	failed = await _move_does_not_trigger() or failed
	failed = await _silence_blocks_keeps_hp() or failed
	failed = await _undo_rolls_back_spin_gain() or failed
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
		if str(m.get("id", "")) == "pincushion":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Pincushion") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Stick Up") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp4", int(row.get("hp_base", 0)) == 4) or bad
	## Editor Save 2026-12-26: atk_base 1 → 2 (pending applied).
	bad = _check("catalog_atk2", int(row.get("atk_base", 0)) == 2) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("pincushion")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "pincushion":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b3", b3.has("pincushion")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("pincushion", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"pincushion": {"id": "stick_up"}') >= 0) or bad
	bad = _check("helper_score", src.find("func _pincushion_item_atk_score(") >= 0) or bad
	bad = _check("helper_best", src.find("func _pincushion_best_attack_item(") >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_pincushion_on_spin(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_pincushion_on_spin()") >= 0) or bad
	## Bola must stay scoped to the Pincushion helper, not house _item_atk_score.
	var score_i: int = src.find("func _item_atk_score(")
	var pin_i: int = src.find("func _pincushion_item_atk_score(")
	bad = _check("helpers_order", score_i >= 0 and pin_i > score_i) or bad
	var house: String = src.substr(score_i, pin_i - score_i if pin_i > score_i else 800)
	bad = _check("house_score_no_bola", house.find('kind == "bola"') < 0) or bad
	var pin_end: int = src.find("\nfunc ", pin_i + 10)
	var pin_body: String = src.substr(pin_i, (pin_end - pin_i) if pin_end > pin_i else 900)
	bad = _check("pin_score_has_bola", pin_body.find('kind == "bola"') >= 0) or bad
	var spin_i: int = src.find("func _apply_pincushion_on_spin(")
	var spin_end: int = src.find("\nfunc ", spin_i + 10)
	var spin_body: String = src.substr(spin_i, (spin_end - spin_i) if spin_end > spin_i else 1200)
	bad = _check("silence_gate", spin_body.find("_is_silenced(m)") >= 0) or bad
	bad = _check("grow_max_heal", spin_body.find("_heal_monster(facing_index, best_atk, true") >= 0) or bad
	bad = _check("quiet_zero", spin_body.find("best_atk <= 0") >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"monster_png",
		art.find('"pincushion": "res://assets/dungeon/extra/pincushion.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_grow", fam.find('"pincushion": "grow"') >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/pincushion.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_base.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/pincushion_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/pincushion_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/pincushion_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/pincushion_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/pincushion_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/pincushion_slash_base.png",
		"res://assets/dungeon/anim/slash/pincushion_slash_f0.png",
		"res://assets/dungeon/anim/slash/pincushion_slash_f1.png",
		"res://assets/dungeon/anim/slash/pincushion_slash_f2.png",
		"res://assets/dungeon/anim/slash/pincushion_slash_f3.png",
	]
	for p in paths:
		bad = _check("exists " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		var tex: Resource = load(p)
		bad = _check("load " + p.get_file(), tex != null) or bad
	## Registry resolves slash / idle through dungeon_art helpers.
	var art = lib.main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("pincushion") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _face() -> Dictionary:
	var main: Node = lib.main
	return main.wheel[main.facing_index]


func _spin_grows_and_stacks() -> bool:
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["longbow"]
	):
		return _fail("grow", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 1)
	## Longbow is Attack 5.
	var best: int = main._pincushion_best_attack_item()
	if best != 5:
		return _fail("grow", "best Attack want 5 got %s" % best)
	await main._apply_pincushion_on_spin()
	var face: Dictionary = _face()
	if int(face.get("hp", 0)) != 9 or int(face.get("hp_max", 0)) != 9:
		return _fail("grow", "after 1 Spin want 9/9 got %s/%s" % [face.get("hp"), face.get("hp_max")])
	if not bool(face.get("hp_locked", false)):
		return _fail("grow", "hp_locked must be true after Stick Up")
	## Stack a second Spin in the same fight.
	await main._apply_pincushion_on_spin()
	face = _face()
	if int(face.get("hp", 0)) != 14 or int(face.get("hp_max", 0)) != 14:
		return _fail("grow", "after 2 Spins want 14/14 got %s/%s" % [face.get("hp"), face.get("hp_max")])
	return _pass("spin_grows_and_stacks")


func _scoring_rules() -> bool:
	var main: Node = lib.main
	## Helper that stages one item and returns Stick Up score.
	var score_one := func(item_id: String, tweak: Callable = Callable()) -> int:
		if not lib.stage(
			["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
			"pincushion",
			[item_id]
		):
			return -999
		if tweak.is_valid():
			tweak.call(main)
		return main._pincushion_best_attack_item()

	## Marbles excluded.
	var marbles: int = score_one.call("bag_of_marbles")
	if marbles < 0 and marbles != 0:
		return _fail("score_marbles", "could not stage")
	if marbles != 0:
		return _fail("score_marbles", "Bag of Marbles must score 0, got %s" % marbles)
	_pass("score_marbles_excluded")

	## The Boulder excluded.
	var boulder: int = score_one.call("big_boulder")
	if boulder != 0:
		return _fail("score_boulder", "The Boulder must score 0, got %s" % boulder)
	_pass("score_boulder_excluded")

	## Throwing Knife = 3 (best choose face).
	var knife: int = score_one.call("throwing_knife")
	if knife != 3:
		return _fail("score_knife", "Throwing Knife want 3 got %s" % knife)
	_pass("score_throwing_knife_3")

	## Bola = 3 (Pincushion-scoped; house scorer still excludes it).
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["bola"]
	):
		return _fail("score_bola", "could not stage")
	var bola_pin: int = main._pincushion_best_attack_item()
	var bola_house: int = main._item_atk_score(main.hotbar[0])
	if bola_pin != 3:
		return _fail("score_bola", "Bola Stick Up want 3 got %s" % bola_pin)
	if bola_house >= 0:
		return _fail("score_bola", "house _item_atk_score must still exclude Bola, got %s" % bola_house)
	_pass("score_bola_3_scoped")

	## Sai live face only (alt_n 2 vs 4).
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["sai"]
	):
		return _fail("score_sai", "could not stage")
	main.hotbar[0]["alt_n"] = 2
	if main._pincushion_best_attack_item() != 2:
		return _fail("score_sai", "Sai face 2 want 2 got %s" % main._pincushion_best_attack_item())
	main.hotbar[0]["alt_n"] = 4
	if main._pincushion_best_attack_item() != 4:
		return _fail("score_sai", "Sai face 4 want 4 got %s" % main._pincushion_best_attack_item())
	_pass("score_sai_live_face")

	## Spiked Shield live Attack face only.
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["spiked_shield"]
	):
		return _fail("score_shield", "could not stage")
	main._set_shield_face(main.hotbar[0], "atk")
	if main._pincushion_best_attack_item() != 3:
		return _fail("score_shield", "Spiked Shield Attack face want 3 got %s" % main._pincushion_best_attack_item())
	main._set_shield_face(main.hotbar[0], "blk")
	if main._pincushion_best_attack_item() != 0:
		return _fail("score_shield", "Spiked Shield Block face want 0 got %s" % main._pincushion_best_attack_item())
	_pass("score_spiked_shield_live_face")

	## Cleaver / Fan Knives use per-swing Attack (3 and 1).
	var cleaver: int = score_one.call("cleaver")
	if cleaver != 3:
		return _fail("score_cleaver", "Cleaver per-swing want 3 got %s" % cleaver)
	_pass("score_cleaver_per_swing")
	var fan: int = score_one.call("fan_knives")
	if fan != 1:
		return _fail("score_fan", "Fan Knives per-swing want 1 got %s" % fan)
	_pass("score_fan_knives_per_swing")

	## Double Axe (closest live multi-hit axe) per-swing 2.
	var axe: int = score_one.call("double_axe")
	if axe != 2:
		return _fail("score_axe", "Double Axe per-swing want 2 got %s" % axe)
	_pass("score_double_axe_per_swing")

	## Spent / petrified items do not count.
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["longbow"]
	):
		return _fail("score_spent", "could not stage")
	main.hotbar[0]["spent"] = true
	if main._pincushion_best_attack_item() != 0:
		return _fail("score_spent", "spent Longbow must score 0")
	_pass("score_spent_excluded")

	return false


func _zero_attack_quiet() -> bool:
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["shield"]
	):
		return _fail("quiet", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 1)
	var before_hp: int = int(_face().get("hp", 0))
	var before_max: int = int(_face().get("hp_max", 0))
	await main._apply_pincushion_on_spin()
	if int(_face().get("hp", 0)) != before_hp or int(_face().get("hp_max", 0)) != before_max:
		return _fail("quiet", "0 Attack Items must be a silent no-op")
	return _pass("zero_attack_quiet")


func _move_does_not_trigger() -> bool:
	## Source: Move must never call Stick Up (only the Spin facing-gate does).
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var try_i: int = src.find("func _try_move(")
	var try_end: int = src.find("\nfunc ", try_i + 10)
	var try_body: String = src.substr(try_i, (try_end - try_i) if try_end > try_i else 900)
	if try_body.find("_apply_pincushion_on_spin") >= 0:
		return _fail("move", "_try_move must not call Stick Up")
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	if shift_body.find("_apply_pincushion_on_spin") >= 0:
		return _fail("move", "_shift_facing must not call Stick Up")

	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["longbow"]
	):
		return _fail("move", "could not stage")
	var main: Node = lib.main
	var pin_seat: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "pincushion":
			pin_seat = i
			break
	if pin_seat < 0:
		return _fail("move", "pincushion missing from wheel")
	main.wheel[pin_seat]["hp"] = 4
	main.wheel[pin_seat]["hp_max"] = 4
	main.wheel[pin_seat]["hp_locked"] = false
	main.moves_left = 4
	## Face a living seat next to Pincushion, then Move onto him.
	var dir: int = 0
	for d in [1, -1]:
		if main._live_neighbor_seat(main.facing_index, d) == pin_seat:
			dir = d
			break
	if dir == 0:
		var beside: int = (pin_seat + 1) % main.wheel.size()
		main.facing_index = beside
		main.wheel[beside]["spin_locked"] = true
		main.phase = "fighting"
		dir = -1 if main._live_neighbor_seat(beside, -1) == pin_seat else 1
	var before_hp: int = int(main.wheel[pin_seat].get("hp", 0))
	var before_max: int = int(main.wheel[pin_seat].get("hp_max", 0))
	await main._shift_facing(dir, true)
	if main.facing_index != pin_seat:
		return _fail("move", "expected to land on Pincushion via Move, facing=%s" % main.facing_index)
	if int(main.wheel[pin_seat].get("hp", 0)) != before_hp:
		return _fail("move", "Move onto Pincushion must not Stick Up")
	if int(main.wheel[pin_seat].get("hp_max", 0)) != before_max:
		return _fail("move", "Move must not raise max HP")
	return _pass("move_does_not_trigger")


func _silence_blocks_keeps_hp() -> bool:
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["longbow"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 1)
	await main._apply_pincushion_on_spin()
	var grown_hp: int = int(_face().get("hp", 0))
	var grown_max: int = int(_face().get("hp_max", 0))
	if grown_hp != 9:
		return _fail("silence", "precondition grow want 9 got %s" % grown_hp)
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	## Already-gained HP must stay (hp_locked Vampire precedent).
	if int(_face().get("hp", 0)) != grown_hp or int(_face().get("hp_max", 0)) != grown_max:
		return _fail("silence", "Silence must not revert Stick Up HP (%s/%s → %s/%s)" % [
			grown_hp, grown_max, _face().get("hp"), _face().get("hp_max")
		])
	## Future Spin triggers blocked.
	await main._apply_pincushion_on_spin()
	if int(_face().get("hp", 0)) != grown_hp:
		return _fail("silence", "Silenced Spin must not grow further")
	return _pass("silence_blocks_keeps_hp")


func _undo_rolls_back_spin_gain() -> bool:
	if not lib.stage(
		["pincushion", "golem", "wizard", "golem", "wizard", "golem"],
		"pincushion",
		["longbow"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(4, 1)
	## Snapshot the pre-Stick-Up board the same way a Spin arms Undo.
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._apply_pincushion_on_spin()
	if int(_face().get("hp", 0)) != 9:
		return _fail("undo", "precondition grow want 9")
	## Player Undo mid-resolve restores the armed snapshot.
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var face: Dictionary = _face()
	if int(face.get("hp", 0)) != 4 or int(face.get("hp_max", 0)) != 4:
		return _fail("undo", "Undo must restore 4/4, got %s/%s" % [face.get("hp"), face.get("hp_max")])
	return _pass("undo_rolls_back_spin_gain")
