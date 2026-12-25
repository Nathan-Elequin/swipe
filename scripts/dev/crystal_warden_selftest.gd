extends SceneTree
## Crystal Warden Rock of Ages — Pool 4 Elite, On-Spin Freeze, Frozen→Medium Shard click,
## Silence/death gate, Undo, art load, no player-facing ATK / Petrify.
## Run: godot --headless --path . --script res://scripts/dev/crystal_warden_selftest.gd
## Expect: CRYSTAL_WARDEN_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "On Spin, Freeze a random Item. While I'm alive, you may click Frozen Items to permanently turn them into Medium Shards."
const OK_MARK := "CRYSTAL_WARDEN_OK"
const FAIL_MARK := "CRYSTAL_WARDEN_FAIL"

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
	failed = _no_player_atk_or_petrify() or failed
	failed = await _spin_freezes_skips_already_frozen() or failed
	failed = await _click_frozen_normal_to_shard() or failed
	failed = await _click_frozen_curse_to_shard() or failed
	failed = await _silence_blocks_freeze_and_claim() or failed
	failed = await _dead_blocks_claim() or failed
	failed = await _undo_restores_item_and_frozen() or failed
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
		if str(m.get("id", "")) == "crystal_warden":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Crystal Warden") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Rock of Ages") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_hp8", int(row.get("hp_base", 0)) == 8) or bad
	bad = _check("catalog_atk5", int(row.get("atk_base", 0)) == 5) or bad
	bad = _check("catalog_tier2", int(row.get("tier", 0)) == 2) or bad
	bad = _check("catalog_pool4", int(row.get("pool", 0)) == 4) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("crystal_warden")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "crystal_warden":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b4: Array = ((wo.get("sets", {}) as Dictionary).get("b4", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b4", b4.has("crystal_warden")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("crystal_warden", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	bad = _check("live_atk5", int(main._card_base_atk("crystal_warden")) == 5) or bad
	bad = _check("live_hp8", int(main._card_base_hp("crystal_warden")) == 8) or bad
	bad = _check("medium_shard_exists", main.items_by_id.has("medium_shard")) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"crystal_warden": {"id": "rock_of_ages"}') >= 0) or bad
	bad = _check("helper_aura", src.find("func _crystal_warden_aura_active(") >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_crystal_warden_on_spin(") >= 0) or bad
	bad = _check("helper_claim", src.find("func _crystal_warden_claim_frozen(") >= 0) or bad
	bad = _check("on_spin_call", src.find("await _apply_crystal_warden_on_spin()") >= 0) or bad
	## Crystal Warden helpers must not pull scripts/dev (web export drops that folder).
	var cw_i: int = src.find("func _crystal_warden_aura_active(")
	var cw_end: int = src.find("\nfunc _apply_wallflower_on_spin(", cw_i)
	var cw_body: String = src.substr(cw_i, (cw_end - cw_i) if cw_end > cw_i else 4000)
	bad = _check("cw_helpers_no_dev_ref", cw_body.find("res://scripts/dev/") < 0) or bad
	bad = _check("cw_helpers_no_dev_preload", cw_body.find("preload(") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"monster_png",
		art.find('"crystal_warden": "res://assets/dungeon/extra/crystal_warden.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_stone", fam.find('"crystal_warden": "stone"') >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/crystal_warden.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_base.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/crystal_warden_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/crystal_warden_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/crystal_warden_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/crystal_warden_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/crystal_warden_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/crystal_warden_slash_base.png",
		"res://assets/dungeon/anim/slash/crystal_warden_slash_f0.png",
		"res://assets/dungeon/anim/slash/crystal_warden_slash_f1.png",
		"res://assets/dungeon/anim/slash/crystal_warden_slash_f2.png",
		"res://assets/dungeon/anim/slash/crystal_warden_slash_f3.png",
		"res://assets/dungeon/anim/hit/crystal_warden_hit_f0.png",
		"res://assets/dungeon/anim/hit/crystal_warden_hit_f1.png",
	]
	for p in paths:
		bad = _check("exists " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		var tex: Resource = load(p)
		bad = _check("load " + p.get_file(), tex != null) or bad
	var art = lib.main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("crystal_warden") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _no_player_atk_or_petrify() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "crystal_warden":
			row = m
			break
	for field in ["ability", "explainer", "reminder", "log_hint", "call_name", "name"]:
		var t: String = str(row.get(field, ""))
		bad = _check("%s_no_ATK" % field, t.find("ATK") < 0) or bad
		bad = _check("%s_no_Petrify" % field, t.to_lower().find("petrif") < 0) or bad
	bad = _check("ability_has_Freeze", str(row.get("ability", "")).find("Freeze") >= 0) or bad
	bad = _check("ability_has_Frozen", str(row.get("ability", "")).find("Frozen") >= 0) or bad
	return bad


func _cw_seat() -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "crystal_warden":
			return i
	return -1


func _count_frozen() -> int:
	var n: int = 0
	for it in lib.main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if lib.main._item_stoned(it):
			n += 1
	return n


func _first_frozen() -> Dictionary:
	for it in lib.main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if lib.main._item_stoned(it):
			return it
	return {}


func _spin_freezes_skips_already_frozen() -> bool:
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["shield", "longbow", "helmet"]
	):
		return _fail("spin_freeze", "could not stage")
	var main: Node = lib.main
	lib.set_face(8, 5)
	## Clear any leftover stone, then Freeze once.
	for it in main.hotbar:
		it["petrified"] = false
		it.erase("petrify_source")
	await main._apply_crystal_warden_on_spin()
	if _count_frozen() != 1:
		return _fail("spin_freeze", "after 1 Spin want 1 Frozen got %s" % _count_frozen())
	var first: Dictionary = _first_frozen()
	var first_uid: int = int(first.get("uid", -1))
	## Second Spin must skip the already-Frozen seat and Freeze a different Item.
	await main._apply_crystal_warden_on_spin()
	if _count_frozen() != 2:
		return _fail("spin_freeze", "after 2 Spins want 2 Frozen got %s" % _count_frozen())
	var still: Dictionary = main._find_item(first_uid)
	if still.is_empty() or not main._item_stoned(still):
		return _fail("spin_freeze", "first Frozen seat must stay Frozen")
	## Third Spin Freezes the last free seat.
	await main._apply_crystal_warden_on_spin()
	if _count_frozen() != 3:
		return _fail("spin_freeze", "after 3 Spins want 3 Frozen got %s" % _count_frozen())
	## Fourth Spin: all Frozen → no-op (still 3).
	await main._apply_crystal_warden_on_spin()
	if _count_frozen() != 3:
		return _fail("spin_freeze", "all-Frozen Spin must no-op, got %s" % _count_frozen())
	return _pass("spin_freezes_skips_already_frozen")


func _click_frozen_normal_to_shard() -> bool:
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["shield", "longbow"]
	):
		return _fail("claim_normal", "could not stage")
	var main: Node = lib.main
	lib.set_face(8, 5)
	for it in main.hotbar:
		it["petrified"] = false
		it.erase("petrify_source")
	## Freeze shield specifically.
	var shield: Dictionary = {}
	for it2 in main.hotbar:
		if str(it2.get("card_id", "")) == "shield":
			shield = it2
			break
	if shield.is_empty():
		return _fail("claim_normal", "shield missing")
	shield["petrified"] = true
	shield["petrify_source"] = "crystal_warden"
	var uid: int = int(shield.get("uid", -1))
	await main._crystal_warden_claim_frozen(uid)
	var after: Dictionary = main._find_item(uid)
	if after.is_empty() or str(after.get("card_id", "")) != "medium_shard":
		return _fail("claim_normal", "want medium_shard got %s" % after.get("card_id", "?"))
	if main._item_stoned(after):
		return _fail("claim_normal", "Medium Shard must not stay Frozen")
	return _pass("click_frozen_normal_to_shard")


func _click_frozen_curse_to_shard() -> bool:
	## Spider Egg is a Curse — Frozen Curse must convert and leave the run.
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["spider_egg", "longbow"]
	):
		return _fail("claim_curse", "could not stage spider_egg")
	var main: Node = lib.main
	lib.set_face(8, 5)
	var curse: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "spider_egg":
			curse = it
			break
	if curse.is_empty():
		return _fail("claim_curse", "spider_egg missing")
	if not main._item_is_curse(curse):
		return _fail("claim_curse", "spider_egg must count as Curse")
	curse["petrified"] = true
	curse["petrify_source"] = "crystal_warden"
	var uid: int = int(curse.get("uid", -1))
	await main._crystal_warden_claim_frozen(uid)
	var after: Dictionary = main._find_item(uid)
	if after.is_empty() or str(after.get("card_id", "")) != "medium_shard":
		return _fail("claim_curse", "spider_egg did not become medium_shard")
	for it2 in main.hotbar:
		if str(it2.get("card_id", "")) == "spider_egg":
			return _fail("claim_curse", "spider_egg still in hand")
	return _pass("click_frozen_curse_to_shard")


func _silence_blocks_freeze_and_claim() -> bool:
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["shield", "longbow"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(8, 5)
	for it in main.hotbar:
		it["petrified"] = false
		it.erase("petrify_source")
	main._mark_silenced(main.wheel[main.facing_index], true)
	await main._apply_crystal_warden_on_spin()
	if _count_frozen() != 0:
		return _fail("silence", "Silenced Spin must not Freeze, got %s" % _count_frozen())
	## Manually Freeze one seat, then claim must also fail while Silenced.
	var shield: Dictionary = {}
	for it2 in main.hotbar:
		if str(it2.get("card_id", "")) == "shield":
			shield = it2
			break
	shield["petrified"] = true
	shield["petrify_source"] = "crystal_warden"
	var uid: int = int(shield.get("uid", -1))
	await main._crystal_warden_claim_frozen(uid)
	var after: Dictionary = main._find_item(uid)
	if str(after.get("card_id", "")) != "shield":
		return _fail("silence", "Silenced claim must leave shield, got %s" % after.get("card_id"))
	if not main._item_stoned(after):
		return _fail("silence", "Silenced claim must leave Frozen state")
	return _pass("silence_blocks_freeze_and_claim")


func _dead_blocks_claim() -> bool:
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["shield", "longbow"]
	):
		return _fail("dead", "could not stage")
	var main: Node = lib.main
	lib.set_face(8, 5)
	var shield: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "shield":
			shield = it
			break
	shield["petrified"] = true
	shield["petrify_source"] = "crystal_warden"
	var uid: int = int(shield.get("uid", -1))
	## Kill Crystal Warden.
	main.wheel[main.facing_index]["hp"] = 0
	if main._crystal_warden_aura_active():
		return _fail("dead", "aura must be off when Crystal Warden is at 0 HP")
	await main._crystal_warden_claim_frozen(uid)
	var after: Dictionary = main._find_item(uid)
	if str(after.get("card_id", "")) != "shield":
		return _fail("dead", "dead claim must leave shield, got %s" % after.get("card_id"))
	return _pass("dead_blocks_claim")


func _undo_restores_item_and_frozen() -> bool:
	if not lib.stage(
		["crystal_warden", "golem", "wizard", "golem", "wizard", "golem"],
		"crystal_warden",
		["shield", "longbow"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(8, 5)
	var shield: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "shield":
			shield = it
			break
	shield["petrified"] = true
	shield["petrify_source"] = "crystal_warden"
	var uid: int = int(shield.get("uid", -1))
	## Arm Undo the same way a player click does (inflight live snapshot).
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	await main._crystal_warden_claim_frozen(uid)
	var mid: Dictionary = main._find_item(uid)
	if str(mid.get("card_id", "")) != "medium_shard":
		return _fail("undo", "pre-undo want medium_shard got %s" % mid.get("card_id"))
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var after: Dictionary = main._find_item(uid)
	if after.is_empty():
		for it2 in main.hotbar:
			if str(it2.get("card_id", "")) == "shield" and main._item_stoned(it2):
				return _pass("undo_restores_item_and_frozen")
		return _fail("undo", "shield not restored")
	if str(after.get("card_id", "")) != "shield":
		return _fail("undo", "want shield after undo got %s" % after.get("card_id"))
	if not main._item_stoned(after):
		return _fail("undo", "Frozen state must restore")
	return _pass("undo_restores_item_and_frozen")
