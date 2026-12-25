extends SceneTree
## Steel Drum: lose all Block → Attack that much to both living Neighbors (not facing).
## Covers grey gates, exact Block damage, 2-monster single hit, no Arrow Head inflate,
## Bodyguard redirect, Undo restores Block + Neighbor HP.
## Run: godot --headless --path . --script res://scripts/dev/steel_drum_selftest.gd
## Expect STEEL_DRUM_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

const ABILITY := "Lose all Block. Deal that much Attack to both Neighbors."
const EXPLAINER := "(Attack = your Block) both Neighbors. Not the one you face."

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("STEEL_DRUM_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _grey_zero_block())
	code = maxi(code, await _grey_solo_monster())
	code = maxi(code, await _both_neighbors_exact_block())
	code = maxi(code, await _two_monster_hits_once())
	code = maxi(code, await _no_arrow_head_inflate())
	code = maxi(code, await _bodyguard_redirect())
	code = maxi(code, await _undo_restores_block_and_hp())
	if code != 0:
		print("STEEL_DRUM_FAIL")
		quit(code)
		return
	print("STEEL_DRUM_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check(
		"item_ops_steel_drum",
		src.find('"steel_drum": {"kind": "steel_drum"}') >= 0
		or src.find("\"steel_drum\": {\"kind\": \"steel_drum\"}") >= 0
	)
	failed += _check("helper_use", src.find("func _use_steel_drum(") >= 0)
	failed += _check("match_arm", src.find('"steel_drum":') >= 0 and src.find("await _use_steel_drum(") >= 0)
	failed += _check(
		"head_done_flat",
		_func_body(src, "_use_steel_drum").find("_deal_atk_at(landed, amount, true, true, true)") >= 0
	)
	failed += _check(
		"uses_living_neighbors",
		_func_body(src, "_use_steel_drum").find("_ofuda_living_neighbors(") >= 0
	)
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	failed += _check("fx_mallet", juice.find("static func steel_drum_mallet_shatter(") >= 0)
	failed += _check("card_png", FileAccess.file_exists("res://assets/dungeon/items/steel_drum.png"))
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check("item_png_wired", art_src.find('"steel_drum": "res://assets/dungeon/items/steel_drum.png"') >= 0)
	var audio := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	failed += _check("sfx_synth", audio.find("steel_pan") >= 0 and audio.find("_make_steel_pan_ping") >= 0)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var ops: Dictionary = _catalog_ops(cat, "steel_drum")
	failed += _check("catalog_ops_kind", str(ops.get("kind", "")) == "steel_drum")
	failed += _check("catalog_pool3", int(_catalog_field(cat, "steel_drum", "pool")) == 3)
	failed += _check("catalog_tier2", int(_catalog_field(cat, "steel_drum", "tier")) == 2)
	failed += _check("catalog_count1", int(_catalog_field(cat, "steel_drum", "count")) == 1)
	failed += _check("catalog_atk_color", str(_catalog_field(cat, "steel_drum", "card_color")) == "atk")
	failed += _check("catalog_rarity", str(_catalog_field(cat, "steel_drum", "rarity")) == "uncommon")
	failed += _check("catalog_ability", str(_catalog_field(cat, "steel_drum", "ability")) == ABILITY)
	failed += _check("catalog_explainer", str(_catalog_field(cat, "steel_drum", "explainer")) == EXPLAINER)
	failed += _check("catalog_no_atk_token", str(_catalog_field(cat, "steel_drum", "ability")).find("ATK") < 0)
	failed += _check("catalog_explainer_no_atk", str(_catalog_field(cat, "steel_drum", "explainer")).find("ATK") < 0)
	var flags: Dictionary = {}
	var flags_v: Variant = _catalog_field(cat, "steel_drum", "flags")
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags = flags_v
	failed += _check("catalog_art_true", bool(flags.get("art", false)))
	var run: Dictionary = _load_json("res://data/runtime.json")
	failed += _check("runtime_live", (run.get("items", []) as Array).has("steel_drum"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("steel_drum", {})
	failed += _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.steel_drum")
	failed += _check("sfx_lookup_hit", str(lookup.get("hit", "")) == "item.hit.steel_drum")
	failed += _check("sfx_cue_use", sfx.get("cues", {}).has("item.use.steel_drum"))
	failed += _check("sfx_cue_hit", sfx.get("cues", {}).has("item.hit.steel_drum"))
	failed += _check("sfx_synth_use", str(sfx.get("cues", {}).get("item.use.steel_drum", {}).get("synth", "")) == "steel_pan")
	## Exact PNG sha256 from Pixel's approved pack.
	var png := FileAccess.get_file_as_bytes("res://assets/dungeon/items/steel_drum.png")
	failed += _check("png_sha256", png.get_string_from_utf8().length() >= 0 and _sha256_hex(png) == "c3ee6f4de3e1ebfe08cbbefabdb48cfa605826cc4679aa79032b7eac0a6ef010")
	if failed == 0:
		print("  ok  contracts")
	return failed


func _grey_zero_block() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["steel_drum"]):
		return _fail("grey0: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "steel_drum"))
	if bool(view.get("can_use", true)):
		return _fail("grey0: can_use must be false at 0 Block")
	print("  ok  grey_zero_block")
	return 0


func _grey_solo_monster() -> int:
	if not lib.stage(["ogre"], "ogre", ["steel_drum"]):
		return _fail("solo: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 4
	main._refresh()
	if not main._ofuda_living_neighbors().is_empty():
		return _fail("solo: living Neighbors should be empty on 1-monster wheel, got %s" % str(main._ofuda_living_neighbors()))
	var view: Dictionary = main._item_view(_find(main, "steel_drum"))
	if bool(view.get("can_use", true)):
		return _fail("solo: can_use must be false with 0 living Neighbors")
	print("  ok  grey_solo_monster")
	return 0


func _both_neighbors_exact_block() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["steel_drum"]):
		return _fail("both: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 3
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() < 2:
		return _fail("both: need two living Neighbors")
	_lock_living_neighbors(main, 10)
	var face_id: String = str(main.wheel[main.facing_index].get("card_id", ""))
	var face_hp: int = int(main.wheel[main.facing_index].get("hp", 0))
	var before: Dictionary = {}
	for i in nbs:
		before[str(main.wheel[i].get("card_id", ""))] = int(main.wheel[i].get("hp", 0))
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "steel_drum"))
	if not bool(view.get("can_use", false)):
		return _fail("both: can_use must be true with Block + Neighbors")
	var uid: int = int(_find(main, "steel_drum").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("both: use stuck")
	if int(main.blk) != 0:
		return _fail("both: Block should be 0 after use, got %d" % int(main.blk))
	if not _find(main, "steel_drum").is_empty():
		return _fail("both: card should leave the hand")
	for cid in before.keys():
		if _hp_of(main, str(cid)) != int(before[cid]) - 3:
			return _fail("both: %s should take Attack 3 (Block), got %d" % [cid, _hp_of(main, str(cid))])
	if _hp_of(main, face_id) != face_hp:
		return _fail("both: facing %s must not be hit, HP %d→%d" % [face_id, face_hp, _hp_of(main, face_id)])
	print("  ok  both_neighbors_exact_block")
	return 0


func _two_monster_hits_once() -> int:
	## 2-monster wheel: only one living Neighbor — hit once, never double.
	if not lib.stage(["ogre", "wizard"], "ogre", ["steel_drum"]):
		return _fail("two: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 4
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() != 1:
		return _fail("two: want exactly 1 living Neighbor, got %s" % str(nbs))
	var nb: int = int(nbs[0])
	_lock_hp(main, nb, 12)
	var nb_id: String = str(main.wheel[nb].get("card_id", ""))
	var face_id: String = str(main.wheel[main.facing_index].get("card_id", ""))
	var face_hp: int = int(main.wheel[main.facing_index].get("hp", 0))
	main._refresh()
	var uid: int = int(_find(main, "steel_drum").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("two: use stuck")
	if _hp_of(main, nb_id) != 8:
		return _fail("two: Neighbor should take Attack 4 once (12→8), got %d" % _hp_of(main, nb_id))
	if _hp_of(main, face_id) != face_hp:
		return _fail("two: facing must stay untouched")
	if int(main.blk) != 0:
		return _fail("two: Block should be 0")
	print("  ok  two_monster_hits_once")
	return 0


func _no_arrow_head_inflate() -> int:
	## Arrow Head in hand must NOT add to the Block→Attack amount (head_done path).
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["steel_drum", "arrow_head"]):
		return _fail("head: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 2
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.is_empty():
		return _fail("head: need living Neighbors")
	_lock_living_neighbors(main, 10)
	var before: Dictionary = {}
	for i in nbs:
		before[str(main.wheel[i].get("card_id", ""))] = int(main.wheel[i].get("hp", 0))
	main._refresh()
	var uid: int = int(_find(main, "steel_drum").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("head: use stuck")
	for cid in before.keys():
		if _hp_of(main, str(cid)) != int(before[cid]) - 2:
			return _fail("head: %s must take exact Block 2 (not Arrow Head inflate), got %d" % [cid, _hp_of(main, str(cid))])
	print("  ok  no_arrow_head_inflate")
	return 0


func _bodyguard_redirect() -> int:
	## Attack pipeline: Neighbor hit redirects onto Bodyguard.
	if not lib.stage(["ogre", "bandit", "bodyguard", "golem", "skeleton", "wizard"], "ogre", ["steel_drum"]):
		return _fail("bg: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 2
	var bandit: int = _seat(main, "bandit")
	var bg: int = _seat(main, "bodyguard")
	if bandit < 0 or bg < 0:
		return _fail("bg: missing bandit/bodyguard")
	if not main._ofuda_living_neighbors().has(bandit):
		return _fail("bg: bandit must be a living Neighbor")
	_lock_hp(main, bandit, 5)
	_lock_hp(main, bg, 5)
	var wiz: int = _seat(main, "wizard")
	var wiz_was_nb: bool = wiz >= 0 and main._ofuda_living_neighbors().has(wiz)
	if wiz_was_nb:
		_lock_hp(main, wiz, 8)
	main._refresh()
	var plan: Dictionary = main._plan_redirect(bandit, 2)
	if int(plan.get("final", -1)) != bg:
		return _fail("bg: plan should redirect bandit→bodyguard, got %s" % str(plan))
	var uid: int = int(_find(main, "steel_drum").get("uid", -1))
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


func _undo_restores_block_and_hp() -> int:
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["steel_drum"]):
		return _fail("undo: stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 5
	var nbs: Array = main._ofuda_living_neighbors()
	if nbs.size() < 2:
		return _fail("undo: need two Neighbors")
	_lock_living_neighbors(main, 9)
	var before_hp: Dictionary = {}
	for i in nbs:
		before_hp[str(main.wheel[i].get("card_id", ""))] = int(main.wheel[i].get("hp", 0))
	main._refresh()
	var snap: Dictionary = main._capture_run()
	var uid: int = int(_find(main, "steel_drum").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("undo: use stuck")
	if int(main.blk) != 0:
		return _fail("undo: Block should be 0 before restore")
	main._restore_run(snap)
	if int(main.blk) != 5:
		return _fail("undo: Block should restore to 5, got %d" % int(main.blk))
	for cid in before_hp.keys():
		if _hp_of(main, str(cid)) != int(before_hp[cid]):
			return _fail("undo: %s HP should restore to %d, got %d" % [cid, int(before_hp[cid]), _hp_of(main, str(cid))])
	if _find(main, "steel_drum").is_empty():
		return _fail("undo: Steel Drum should be back in hand")
	print("  ok  undo_restores_block_and_hp")
	return 0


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


func _find(main: Node, card_id: String) -> Dictionary:
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("card_id", "")) == card_id:
			return raw
	return {}


func _func_body(src: String, method: String) -> String:
	var start: int = src.find("func %s(" % method)
	if start < 0:
		return ""
	var next_func: int = src.find("\nfunc ", start + 1)
	return src.substr(start, next_func - start if next_func >= 0 else src.length() - start)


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
	var ops_v: Variant = _catalog_field(cat, card_id, "ops")
	if typeof(ops_v) == TYPE_DICTIONARY:
		return ops_v
	return {}


func _sha256_hex(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var dig: PackedByteArray = ctx.finish()
	var out := ""
	for b in dig:
		out += "%02x" % int(b)
	return out
