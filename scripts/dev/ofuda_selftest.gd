extends SceneTree
## Ofuda: bleed → Attack 2 both living Neighbors → used up; Defeat → Heal 2 once.
## Covers disabled gate, bleed ignores Block, lethal bleed stops before Attack,
## used up, Heal 2 once even if two die, Bodyguard redirect still Heals.
## Run: godot --headless --path . --script res://scripts/dev/ofuda_selftest.gd
## Expect OFUDA_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

const ABILITY := "Lose 1 HP, then Attack 2 to both Neighbors. Heal 2 if you Defeat a Monster."

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("OFUDA_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _disabled_no_living_neighbors())
	code = maxi(code, await _one_living_neighbor_playable())
	code = maxi(code, await _bleed_ignores_block())
	code = maxi(code, await _lethal_bleed_stops_before_heal())
	code = maxi(code, await _used_up())
	code = maxi(code, await _defeat_heals_once())
	code = maxi(code, await _two_defeats_heal_once())
	code = maxi(code, await _bodyguard_redirect())
	if code != 0:
		print("OFUDA_FAIL")
		quit(code)
		return
	print("OFUDA_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check(
		"item_ops_ofuda",
		src.find('"ofuda": {"kind": "atk_both_neighbors"') >= 0
		or src.find("\"ofuda\": {\"kind\": \"atk_both_neighbors\"") >= 0
	)
	failed += _check("helper_living", src.find("func _ofuda_living_neighbors(") >= 0)
	failed += _check("helper_use", src.find("func _use_ofuda(") >= 0)
	failed += _check("match_arm", src.find('"atk_both_neighbors"') >= 0)
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	failed += _check("fx_ofuda_fan_snap", juice.find("static func ofuda_fan_snap(") >= 0)
	failed += _check("fx_seal_hit_helper", juice.find("static func _ofuda_play_seal_hit(") >= 0)
	failed += _check("card_png", FileAccess.file_exists("res://assets/dungeon/items/ofuda.png"))
	failed += _check("fan_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/ofuda/ofuda_fan_f0.png"))
	failed += _check("seal_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/ofuda/ofuda_seal_f0.png"))
	failed += _check("sfx_use_ogg", FileAccess.file_exists("res://assets/audio/item_use_ofuda.ogg"))
	failed += _check("sfx_hit_ogg", FileAccess.file_exists("res://assets/audio/ofuda_seal_hit.ogg"))
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check("item_png_wired", art_src.find('"ofuda": "res://assets/dungeon/items/ofuda.png"') >= 0)
	failed += _check("projectile_stem", art_src.find('"ofuda": "ofuda_fan"') >= 0)
	failed += _check("fx_dir", art_src.find("res://assets/dungeon/fx/items/ofuda") >= 0)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var ops: Dictionary = _catalog_ops(cat, "ofuda")
	failed += _check("catalog_ops_kind", str(ops.get("kind", "")) == "atk_both_neighbors")
	failed += _check("catalog_ops_n2", int(ops.get("n", -1)) == 2)
	failed += _check("catalog_ops_bleed1", int(ops.get("bleed", -1)) == 1)
	failed += _check("catalog_ops_heal2", int(ops.get("heal", -1)) == 2)
	failed += _check("catalog_pool4", int(_catalog_field(cat, "ofuda", "pool")) == 4)
	failed += _check("catalog_tier2", int(_catalog_field(cat, "ofuda", "tier")) == 2)
	failed += _check("catalog_count1", int(_catalog_field(cat, "ofuda", "count")) == 1)
	failed += _check("catalog_atk_color", str(_catalog_field(cat, "ofuda", "card_color")) == "atk")
	failed += _check("catalog_ability", str(_catalog_field(cat, "ofuda", "ability")) == ABILITY)
	failed += _check("catalog_no_atk_token", str(_catalog_field(cat, "ofuda", "ability")).find("ATK") < 0)
	failed += _check("catalog_no_keep", str(_catalog_field(cat, "ofuda", "ability")).find("Keep") < 0)
	var flags: Dictionary = {}
	var flags_v: Variant = _catalog_field(cat, "ofuda", "flags")
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags = flags_v
	failed += _check("catalog_art_true", bool(flags.get("art", false)))
	var run: Dictionary = _load_json("res://data/runtime.json")
	failed += _check("runtime_live", (run.get("items", []) as Array).has("ofuda"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("ofuda", {})
	failed += _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.ofuda")
	failed += _check("sfx_lookup_hit", str(lookup.get("hit", "")) == "item.hit.ofuda")
	failed += _check("sfx_cue_use", sfx.get("cues", {}).has("item.use.ofuda"))
	failed += _check("sfx_cue_hit", sfx.get("cues", {}).has("item.hit.ofuda"))
	var use_files: Array = sfx.get("cues", {}).get("item.use.ofuda", {}).get("files", [])
	failed += _check("sfx_use_file", use_files.has("item_use_ofuda"))
	var hit_files: Array = sfx.get("cues", {}).get("item.hit.ofuda", {}).get("files", [])
	failed += _check("sfx_hit_file", hit_files.has("ofuda_seal_hit"))
	if failed == 0:
		print("  ok  contracts")
	return failed


func _lock_hp(main: Node, index: int, hp_n: int) -> void:
	if index < 0 or index >= main.wheel.size():
		return
	main.wheel[index]["hp"] = hp_n
	main.wheel[index]["hp_max"] = maxi(hp_n, int(main.wheel[index].get("hp_max", hp_n)))
	main.wheel[index]["hp_locked"] = true
	main.wheel[index]["spin_locked"] = true


func _lock_living_neighbors(main: Node, hp_n: int) -> void:
	for i in main._ofuda_living_neighbors():
		_lock_hp(main, int(i), hp_n)


func _seat(main: Node, card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _hp_of(main: Node, card_id: String) -> int:
	var i: int = _seat(main, card_id)
	if i < 0:
		return -1
	return int(main.wheel[i].get("hp", 0))


func _disabled_no_living_neighbors() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("grey: stage")
	var main: Node = lib.main
	for i in main._neighbor_indices():
		_lock_hp(main, i, 0)
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not main._ofuda_living_neighbors().is_empty():
		return _fail("grey: living list should be empty, got %s" % str(main._ofuda_living_neighbors()))
	var view: Dictionary = main._item_view(_find(main, "ofuda"))
	if bool(view.get("can_use", true)):
		return _fail("grey: can_use must be false with 0 living Neighbors")
	print("  ok  disabled_no_living_neighbors")
	return 0


func _one_living_neighbor_playable() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("one: stage")
	var main: Node = lib.main
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() < 2:
		return _fail("one: need two Neighbor seats")
	_lock_hp(main, int(nbs[0]), 0)
	_lock_hp(main, int(nbs[1]), 8)
	main.hp = 6
	main.blk = 0
	main._refresh()
	if main._ofuda_living_neighbors().size() != 1:
		return _fail("one: want 1 living Neighbor, got %s" % str(main._ofuda_living_neighbors()))
	var view: Dictionary = main._item_view(_find(main, "ofuda"))
	if not bool(view.get("can_use", false)):
		return _fail("one: can_use must be true with 1 living Neighbor")
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	var live_id: String = str(main.wheel[int(nbs[1])].get("card_id", ""))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("one: use stuck")
	if _hp_of(main, live_id) != 6:
		return _fail("one: living Neighbor should take Attack 2 (8→6), got %d" % _hp_of(main, live_id))
	print("  ok  one_living_neighbor_playable")
	return 0


func _bleed_ignores_block() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("bleed: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 4
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.is_empty():
		return _fail("bleed: need living Neighbors")
	_lock_living_neighbors(main, 8)
	main._refresh()
	var before: Dictionary = {}
	for i in main._ofuda_living_neighbors():
		before[str(main.wheel[i].get("card_id", ""))] = int(main.wheel[i].get("hp", 0))
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("bleed: use stuck")
	if int(main.hp) != 5:
		return _fail("bleed: HP should be 5 after Lose 1 (no Defeat Heal), got %d" % int(main.hp))
	if int(main.blk) != 4:
		return _fail("bleed: Block must stay 4, got %d" % int(main.blk))
	for cid in before.keys():
		if _hp_of(main, str(cid)) != int(before[cid]) - 2:
			return _fail("bleed: %s should take Attack 2, got %d" % [cid, _hp_of(main, str(cid))])
	print("  ok  bleed_ignores_block")
	return 0


func _lethal_bleed_stops_before_heal() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("lethal: stage")
	var main: Node = lib.main
	main.hp = 1
	main.blk = 0
	var kept: Array = []
	for raw in main.hotbar:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if str(raw.get("card_id", "")) == "healing_potion":
			continue
		kept.append(raw)
	main.hotbar = kept
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.is_empty():
		return _fail("lethal: need living Neighbors")
	_lock_living_neighbors(main, 8)
	main._refresh()
	var before: Dictionary = {}
	for i in nbs:
		before[int(i)] = int(main.wheel[i].get("hp", 0))
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("lethal: use stuck")
	if int(main.hp) > 0:
		return _fail("lethal: player should be down after bleed at 1 HP, got %d" % int(main.hp))
	for i in before.keys():
		var idx: int = int(i)
		if idx < main.wheel.size() and int(main.wheel[idx].get("hp", 0)) != int(before[idx]):
			return _fail("lethal: Neighbor HP must be unchanged when bleed kills first")
	print("  ok  lethal_bleed_stops_before_heal")
	return 0


func _used_up() -> int:
	if not lib.stage(["ogre", "bandit", "golem", "wizard", "skeleton", "bandit"], "ogre", ["ofuda"]):
		return _fail("spent: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	_lock_living_neighbors(main, 8)
	main._refresh()
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("spent: use stuck")
	if not _find(main, "ofuda").is_empty():
		return _fail("spent: card should leave the hand (not Keep)")
	print("  ok  used_up")
	return 0


func _defeat_heals_once() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("heal: stage")
	var main: Node = lib.main
	main.hp = 4
	main.blk = 0
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() < 2:
		return _fail("heal: need two Neighbors")
	_lock_hp(main, int(nbs[0]), 2)
	_lock_hp(main, int(nbs[1]), 8)
	main._refresh()
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("heal: use stuck")
	## Bleed 1 → HP 3, Defeat Heal 2 → 5.
	if int(main.hp) != 5:
		return _fail("heal: want HP 5 after bleed+Defeat Heal 2, got %d" % int(main.hp))
	print("  ok  defeat_heals_once")
	return 0


func _two_defeats_heal_once() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("twice: stage")
	var main: Node = lib.main
	main.hp = 3
	main.blk = 0
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() < 2:
		return _fail("twice: need two Neighbors")
	_lock_living_neighbors(main, 2)
	main._refresh()
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("twice: use stuck")
	## Bleed 1 → 2. Two Defeats still Heal 2 once → 4. Heal 4 would be 6.
	if int(main.hp) != 4:
		return _fail("twice: want HP 4 (Heal 2 once), got %d" % int(main.hp))
	print("  ok  two_defeats_heal_once")
	return 0


func _bodyguard_redirect() -> int:
	## Face ogre; Neighbors bandit + wizard. Bodyguard sits beside bandit.
	if not lib.stage(["ogre", "bandit", "bodyguard", "golem", "skeleton", "wizard"], "ogre", ["ofuda"]):
		return _fail("bg: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	var bandit: int = _seat(main, "bandit")
	var bg: int = _seat(main, "bodyguard")
	var wiz: int = _seat(main, "wizard")
	if bandit < 0 or bg < 0:
		return _fail("bg: missing bandit/bodyguard")
	if not main._ofuda_living_neighbors().has(bandit):
		return _fail("bg: bandit must be a living Neighbor of facing (nbs=%s face=%s)" % [str(main._ofuda_living_neighbors()), main.facing_index])
	_lock_hp(main, bandit, 5)
	_lock_hp(main, bg, 5)
	var wiz_was_nb: bool = wiz >= 0 and main._ofuda_living_neighbors().has(wiz)
	if wiz_was_nb:
		_lock_hp(main, wiz, 8)
	main._refresh()
	var plan: Dictionary = main._plan_redirect(bandit, 2)
	if int(plan.get("final", -1)) != bg:
		return _fail("bg: plan should redirect bandit→bodyguard, got %s" % str(plan))
	var uid: int = int(_find(main, "ofuda").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("bg: use stuck")
	if _hp_of(main, "bandit") != 5:
		return _fail("bg: bandit HP should stay 5 after redirect, got %d" % _hp_of(main, "bandit"))
	if _hp_of(main, "bodyguard") != 3:
		return _fail("bg: Bodyguard should take Attack 2 (5→3), got %d" % _hp_of(main, "bodyguard"))
	if wiz_was_nb and _hp_of(main, "wizard") != 6:
		return _fail("bg: wizard Neighbor should take Attack 2 (8→6), got %d" % _hp_of(main, "wizard"))
	print("  ok  bodyguard_redirect")
	return 0


func _find(main: Node, card_id: String) -> Dictionary:
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("card_id", "")) == card_id:
			return raw
	return {}


func _check(label: String, ok: bool) -> int:
	if ok:
		return 0
	print("  FAIL  %s" % label)
	return 1


func _fail(msg: String) -> int:
	print("  FAIL  %s" % msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) == TYPE_DICTIONARY:
		return data
	return {}


func _catalog_field(cat: Dictionary, card_id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("id", "")) == card_id:
			return raw.get(field)
	return null


func _catalog_ops(cat: Dictionary, card_id: String) -> Dictionary:
	var ops_v: Variant = _catalog_field(cat, "ofuda", "ops") if card_id == "ofuda" else _catalog_field(cat, card_id, "ops")
	if typeof(ops_v) == TYPE_DICTIONARY:
		return ops_v
	return {}
