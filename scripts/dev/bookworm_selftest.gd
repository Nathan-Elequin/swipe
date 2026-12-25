extends SceneTree
## Bookworm Paper Cut — Pool 3 Elite: Discard drops living Bookworm HP by 1
## (facing and off-facing), stacks per Discard, lethal to 0, Silence blocks, Undo restores.
## Run: godot --headless --path . --script res://scripts/dev/bookworm_selftest.gd
## Expect: BOOKWORM_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "I lose 1 HP each time you Discard an Item."
const OK_MARK := "BOOKWORM_OK"
const FAIL_MARK := "BOOKWORM_FAIL"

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
	failed = await _discard_facing_drops_hp() or failed
	failed = await _discard_off_facing_drops_hp() or failed
	failed = await _multiple_discards_stack() or failed
	failed = await _lethal_paper_cut() or failed
	failed = await _silence_blocks() or failed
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


func _face() -> Dictionary:
	var main: Node = lib.main
	return main.wheel[main.facing_index]


func _seat_of(id: String) -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _hand_uid(card_id: String) -> int:
	var main: Node = lib.main
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == card_id and not bool(it.get("spent", false)):
			return int(it.get("uid", -1))
	return -1


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "bookworm":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Bookworm") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Paper Cut") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp12", int(row.get("hp_base", 0)) == 12) or bad
	bad = _check("catalog_atk5", int(row.get("atk_base", 0)) == 5) or bad
	bad = _check("catalog_tier2", int(row.get("tier", 0)) == 2) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("bookworm")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "bookworm":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b3", b3.has("bookworm")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("bookworm", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"bookworm": {"id": "paper_cut"}') >= 0) or bad
	bad = _check("helper_on_discard", src.find("func _apply_bookworm_on_discard(") >= 0) or bad
	bad = _check("toss_hook", src.find("await _apply_bookworm_on_discard()") >= 0 or src.find("await _apply_bookworm_on_discard(1)") >= 0 or src.find("await _apply_bookworm_on_discard") >= 0) or bad
	bad = _check("no_runtime_dev_preload", src.find('preload("res://scripts/dev/') < 0) or bad
	var helper_i: int = src.find("func _apply_bookworm_on_discard(")
	var helper_end: int = src.find("\nfunc ", helper_i + 10)
	var helper_body: String = src.substr(helper_i, (helper_end - helper_i) if helper_end > helper_i else 2400)
	bad = _check("helper_no_ATK_string", helper_body.find('"ATK"') < 0 and helper_body.find(" ATK ") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"bookworm": "res://assets/dungeon/extra/bookworm.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_strike", fam.find('"bookworm": "strike"') >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/bookworm.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_base.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_base.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f0.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f1.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f2.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f3.png",
	]
	bad = _check("art_file_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("asset_%s" % p.get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("bookworm") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _discard_one(card_id: String = "shield") -> bool:
	var main: Node = lib.main
	var uid: int = _hand_uid(card_id)
	if uid < 0:
		return false
	await main._discard_from_hand(uid)
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	return true


func _discard_facing_drops_hp() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger"]
	):
		return _fail("facing", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	var before: int = int(_face().get("hp", 0))
	if before != 12:
		return _fail("facing", "precondition HP want 12 got %s" % before)
	if not await _discard_one("shield"):
		return _fail("facing", "no shield to discard")
	var after: int = int(_face().get("hp", 0))
	if after != 11:
		return _fail("facing", "facing Discard want HP 11 got %s" % after)
	return _pass("discard_facing_drops_1")


func _discard_off_facing_drops_hp() -> bool:
	if not lib.stage(
		["golem", "bookworm", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield", "dagger"]
	):
		return _fail("off", "could not stage")
	var main: Node = lib.main
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("off", "bookworm missing")
	main.wheel[seat]["hp"] = 12
	main.wheel[seat]["hp_max"] = 12
	main.wheel[seat]["atk"] = 5
	main._refresh()
	if not await _discard_one("shield"):
		return _fail("off", "no shield to discard")
	var after: int = int(main.wheel[seat].get("hp", 0))
	if after != 11:
		return _fail("off", "off-facing Discard want HP 11 got %s" % after)
	return _pass("discard_off_facing_drops_1")


func _multiple_discards_stack() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger", "net"]
	):
		return _fail("stack", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	if not await _discard_one("shield"):
		return _fail("stack", "discard 1 failed")
	if not await _discard_one("dagger"):
		return _fail("stack", "discard 2 failed")
	if not await _discard_one("net"):
		return _fail("stack", "discard 3 failed")
	var after: int = int(_face().get("hp", 0))
	if after != 9:
		return _fail("stack", "3 Discards want HP 9 got %s" % after)
	return _pass("multiple_discards_stack")


func _lethal_paper_cut() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("lethal", "could not stage")
	var main: Node = lib.main
	lib.set_face(1, 5)
	if not await _discard_one("shield"):
		return _fail("lethal", "no shield to discard")
	## Death sweep may remove the seat; HP 0 or seat gone both count as clean kill.
	var seat: int = _seat_of("bookworm")
	if seat >= 0:
		var hp_left: int = int(main.wheel[seat].get("hp", 0))
		if hp_left > 0:
			return _fail("lethal", "Bookworm still alive at HP %s" % hp_left)
	return _pass("lethal_paper_cut_kills")


func _silence_blocks() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	if not await _discard_one("shield"):
		return _fail("silence", "no shield to discard")
	var after: int = int(_face().get("hp", 0))
	if after != 12:
		return _fail("silence", "Silenced Bookworm must stay at 12, got %s" % after)
	return _pass("silence_blocks_paper_cut")


func _undo_restores() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	if not await _discard_one("shield"):
		return _fail("undo", "no shield to discard")
	if int(_face().get("hp", 0)) != 11:
		return _fail("undo", "precondition want HP 11 got %s" % _face().get("hp"))
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("undo", "Bookworm missing after Undo")
	if int(main.wheel[seat].get("hp", 0)) != 12:
		return _fail("undo", "Undo must restore HP 12, got %s" % main.wheel[seat].get("hp"))
	return _pass("undo_restores_hp")
