extends SceneTree
## Shrapnel Gun: Block hotbar converts → Shrapnel Crossbow/Longbow tokens at Block value, then Draw 1.
## Run: godot --headless --path . --script res://scripts/dev/shrapnel_gun_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SoupRules := preload("res://scripts/soup_rules.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("SHRAPNEL_GUN_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, await _shield_becomes_bow_4())
	code = maxi(code, await _nickel_becomes_6())
	code = maxi(code, await _zero_buckler_skipped())
	code = maxi(code, await _spent_shield_skipped())
	code = maxi(code, await _spiked_attack_face_skipped())
	code = maxi(code, await _mix_of_three_converts())
	code = maxi(code, await _zero_targets_still_draws())
	code = maxi(code, await _full_hand_draw_behavior())
	code = maxi(code, await _amalgam_fires_once())
	code = maxi(code, await _created_bows_are_tokens())
	if code != 0:
		print("SHRAPNEL_GUN_FAIL")
		quit(code)
		return
	print("SHRAPNEL_GUN_OK")
	quit(0)


func _shield_becomes_bow_4() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "shrapnel_gun"]):
		return _fail("shield4: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net"])
	_force_bow(main, "crossbow")
	if not await _use(main, "shrapnel_gun"):
		return _fail("shield4: use stuck")
	var bow: Dictionary = _first_bow(main)
	if bow.is_empty():
		return _fail("shield4: expected a Shrapnel Crossbow or Shrapnel Longbow")
	if int(_ops_n(bow)) != 4:
		return _fail("shield4: bow ops.n should be 4, got %d" % int(_ops_n(bow)))
	if _has(main, "shield") or _has(main, "shrapnel_gun"):
		return _fail("shield4: Shield and Gun should be gone")
	print("  ok  shield_becomes_bow_4")
	return 0


func _nickel_becomes_6() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["lucky_nickel", "shrapnel_gun"]):
		return _fail("nickel: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net"])
	_force_bow(main, "longbow")
	if not await _use(main, "shrapnel_gun"):
		return _fail("nickel: use stuck")
	var bow: Dictionary = _first_bow(main)
	if bow.is_empty():
		return _fail("nickel: expected a bow")
	if int(_ops_n(bow)) != 6:
		return _fail("nickel: bow ops.n should be 6, got %d" % int(_ops_n(bow)))
	print("  ok  nickel_becomes_6")
	return 0


func _zero_buckler_skipped() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["double_buckler", "shrapnel_gun"]):
		return _fail("buckler0: could not stage")
	var main: Node = lib.main
	main.last_atk_landed = 0
	main.last_atk_index = -1
	## No last attacker → Block value 0 / unusable.
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "double_buckler":
			it["ops"] = {"kind": "blk_last_atk"}
	main._refresh()
	_seed_pool(main, ["net"])
	if int(main._atk_blk_item_value(_find(main, "double_buckler"))) != 0:
		return _fail("buckler0: setup should leave Buckler value at 0")
	if not await _use(main, "shrapnel_gun"):
		return _fail("buckler0: use stuck")
	if not _has(main, "double_buckler"):
		return _fail("buckler0: 0-value Buckler should stay")
	if _count_bows(main) > 0:
		return _fail("buckler0: should not convert a 0-value Buckler")
	print("  ok  zero_buckler_skipped")
	return 0


func _spent_shield_skipped() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "shrapnel_gun"]):
		return _fail("spent: could not stage")
	var main: Node = lib.main
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "shield":
			it["spent"] = true
	_seed_pool(main, ["net"])
	if not await _use(main, "shrapnel_gun"):
		return _fail("spent: use stuck")
	if not _has(main, "shield"):
		return _fail("spent: spent Shield should stay")
	if not _first_bow(main).is_empty():
		return _fail("spent: should not convert a spent Shield")
	print("  ok  spent_shield_skipped")
	return 0


func _spiked_attack_face_skipped() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["spiked_shield", "shrapnel_gun"]):
		return _fail("spike_atk: could not stage")
	var main: Node = lib.main
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "spiked_shield":
			it["shield_face"] = "atk"
	main._refresh()
	_seed_pool(main, ["net"])
	if not await _use(main, "shrapnel_gun"):
		return _fail("spike_atk: use stuck")
	if not _has(main, "spiked_shield"):
		return _fail("spike_atk: Attack-face Spiked Shield should stay")
	if not _first_bow(main).is_empty():
		return _fail("spike_atk: should not convert Attack-face Spiked Shield")
	print("  ok  spiked_attack_face_skipped")
	return 0


func _mix_of_three_converts() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "stone_wall", "breastplate", "shrapnel_gun"]):
		return _fail("mix3: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net"])
	_force_bow(main, "crossbow")
	if not await _use(main, "shrapnel_gun"):
		return _fail("mix3: use stuck")
	if _count_bows(main) < 3:
		return _fail("mix3: expected 3 bows, got %d" % _count_bows(main))
	if _has(main, "shield") or _has(main, "stone_wall") or _has(main, "breastplate"):
		return _fail("mix3: Block items should all convert")
	print("  ok  mix_of_three_converts")
	return 0


func _zero_targets_still_draws() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["arrow_head", "shrapnel_gun"]):
		return _fail("zero: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net"])
	var before: int = main.hotbar.size()
	if not await _use(main, "shrapnel_gun"):
		return _fail("zero: use stuck")
	## Gun spent+tossed, Draw adds Net → same size as before (2) with arrow_head + net.
	if not _has(main, "arrow_head"):
		return _fail("zero: Attack item should stay")
	if not _has(main, "net"):
		return _fail("zero: should Draw 1 even with 0 Block targets")
	if _has(main, "shrapnel_gun"):
		return _fail("zero: Gun should leave")
	if main.hotbar.size() != before:
		## before 2; after gun gone + net in → 2
		if main.hotbar.size() != 2:
			return _fail("zero: hand size odd (%d, was %d)" % [main.hotbar.size(), before])
	print("  ok  zero_targets_still_draws")
	return 0


func _full_hand_draw_behavior() -> int:
	## 9 fillers + gun = 10. After converts + toss, hand may still be full of bows;
	## Draw follows normal full-hand path (_abort_full_hand_gain / replace).
	var hand: Array = []
	for i in 9:
		hand.append("shield")
	hand.append("shrapnel_gun")
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", hand):
		return _fail("full: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net", "net", "net"])
	_force_bow(main, "crossbow")
	var before: int = main.hotbar.size()
	if before != 10:
		return _fail("full: expected hand of 10, got %d" % before)
	if not await _use(main, "shrapnel_gun"):
		return _fail("full: use stuck")
	## Gun gone; 9 bows remain. Draw with a full hand of 9 is admitted (under limit),
	## so Net should arrive → 10. If the game treated 9 as full-replace, still no crash.
	if _has(main, "shrapnel_gun"):
		return _fail("full: Gun should leave")
	if _count_bows(main) < 9:
		return _fail("full: expected 9 converted bows, got %d" % _count_bows(main))
	## Normal admit under HAND_LIMIT: Net joins.
	if main.hotbar.size() > 10:
		return _fail("full: hand exceeded limit (%d)" % main.hotbar.size())
	print("  ok  full_hand_draw_behavior")
	return 0


func _amalgam_fires_once() -> int:
	if not lib.stage(["amalgam", "wizard", "golem", "wizard", "golem", "wizard"], "amalgam", ["shrapnel_gun"]):
		return _fail("amalgam: could not stage")
	var main: Node = lib.main
	main.wheel[main.facing_index]["hp"] = 6
	main.wheel[main.facing_index]["hp_max"] = 6
	main.wheel[main.facing_index]["atk"] = 5
	main.wheel[main.facing_index]["atk_innate"] = 5
	main.wheel[main.facing_index]["spin_locked"] = true
	main._refresh()
	_seed_pool(main, ["net"])
	if not await _use(main, "shrapnel_gun"):
		return _fail("amalgam: use stuck")
	var face: Dictionary = main.wheel[main.facing_index]
	if int(face.get("hp", 0)) != 12 or int(face.get("atk", 0)) != 10:
		return _fail("amalgam: expected one double to 12/10, got %d/%d" % [int(face.get("hp", 0)), int(face.get("atk", 0))])
	print("  ok  amalgam_fires_once")
	return 0


func _created_bows_are_tokens() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "shrapnel_gun"]):
		return _fail("token: could not stage")
	var main: Node = lib.main
	_seed_pool(main, ["net"])
	_force_bow(main, "crossbow")
	if not await _use(main, "shrapnel_gun"):
		return _fail("token: use stuck")
	var bow: Dictionary = _first_bow(main)
	if bow.is_empty():
		return _fail("token: expected a Shrapnel Crossbow")
	if str(bow.get("card_id", "")) != "shrapnel_crossbow":
		return _fail("token: card_id should be shrapnel_crossbow, got %s" % str(bow.get("card_id", "")))
	var card: Dictionary = main.items_by_id.get("shrapnel_crossbow", {})
	if not BucketRules.is_token(card):
		return _fail("token: catalog row should be Token-pool")
	if bool(bow.get("curse", false)) or main._item_is_curse(bow):
		return _fail("token: should not be a Curse")
	var soup_row: Dictionary = bow.duplicate(true)
	soup_row["keeps"] = false
	soup_row["junk"] = main._item_is_token_or_curse_dud(bow)
	if not bool(soup_row["junk"]):
		return _fail("token: Shrapnel bow should be a Rest/soup dud")
	if SoupRules.pays(soup_row) != 0:
		return _fail("token: soup pips should be 0, got %d" % SoupRules.pays(soup_row))
	var mill: Dictionary = main._make_item("crossbow")
	mill["keeps"] = false
	mill["junk"] = false
	if SoupRules.pays(mill) < 2:
		return _fail("token: mill Crossbow should still pay soup pips")
	## Bows ride into the Rest Area; _drop_dungeon_tokens still clears them after Rest.
	var before: int = main.hotbar.size()
	var bows_before: int = _count_bows(main)
	if bows_before <= 0:
		return _fail("token: expected bows still in hand for Rest")
	main._drop_dungeon_tokens()
	if _count_bows(main) != 0:
		return _fail("token: created bows should clear via _drop_dungeon_tokens after Rest")
	if main.hotbar.size() >= before:
		return _fail("token: hand should shrink after token drop")
	print("  ok  created_bows_are_tokens")
	return 0


func _seed_pool(main: Node, ids: Array) -> void:
	main.item_pool.clear()
	for id in ids:
		main.item_pool.append(str(id))


func _force_bow(main: Node, bow_id: String) -> void:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "shrapnel_gun":
			it["_force_bow"] = bow_id


func _use(main: Node, id: String) -> bool:
	var uid: int = lib.uid_of(id)
	if uid < 0:
		return false
	return await lib.run(func() -> void: await main._use_item(uid), 40.0)


func _ops_n(it: Dictionary) -> int:
	var ops: Variant = it.get("ops", {})
	if typeof(ops) != TYPE_DICTIONARY:
		return -1
	return int((ops as Dictionary).get("n", -1))


func _first_bow(main: Node) -> Dictionary:
	for it in main.hotbar:
		var id: String = str(it.get("card_id", ""))
		if id == "shrapnel_crossbow" or id == "shrapnel_longbow":
			return it
	return {}


func _count_bows(main: Node) -> int:
	var n := 0
	for it in main.hotbar:
		var id: String = str(it.get("card_id", ""))
		if id == "shrapnel_crossbow" or id == "shrapnel_longbow":
			n += 1
	return n


func _has(main: Node, id: String) -> bool:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return true
	return false


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1
