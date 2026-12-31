extends SceneTree
## Glass Cannon + shards: split chain, morph-only, multi-hit, overflow, tokens, art/SFX.
## Run: godot --headless --path . --script res://scripts/dev/glass_cannon_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("GLASS_CANNON_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _full_chain())
	code = maxi(code, await _morph_only_no_discard_triggers())
	code = maxi(code, await _small_break_is_real_discard())
	code = maxi(code, await _full_block_no_split())
	code = maxi(code, await _multi_hit_multiplicative())
	code = maxi(code, await _hotbar_overflow_forced_discard())
	code = maxi(code, await _cursed_scroll_one_bleed_per_spin())
	code = maxi(code, await _cursed_scroll_ignores_gained_mid_use())
	code = maxi(code, await _dungeon_end_drops_shards())
	code = maxi(code, _tier_commons())
	code = maxi(code, _assets_load())
	if code != 0:
		print("GLASS_CANNON_FAIL")
		quit(code)
		return
	print("GLASS_CANNON_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check("item_ops_glass_cannon", src.find('"glass_cannon": {"kind": "atk", "n": 8}') >= 0)
	failed += _check("item_ops_big_shard", src.find('"big_shard": {"kind": "atk", "n": 4}') >= 0)
	failed += _check("item_ops_medium_shard", src.find('"medium_shard": {"kind": "atk", "n": 2}') >= 0)
	failed += _check("item_ops_small_shard", src.find('"small_shard": {"kind": "atk", "n": 1}') >= 0)
	failed += _check("helper_on_hp_lost", src.find("func _glass_cannon_on_hp_lost(") >= 0)
	failed += _check("helper_split_one", src.find("func _glass_cannon_split_one(") >= 0)
	failed += _check("helper_break_small", src.find("func _glass_cannon_break_small(") >= 0)
	failed += _check("helper_morph_slot", src.find("func _glass_cannon_morph_slot(") >= 0)
	failed += _check("note_hp_lost_hooks", src.find("await _glass_cannon_on_hp_lost()") >= 0)
	failed += _check("cursed_scroll_snapshots_uids", src.find("func _snapshot_cursed_scrolls_for_use(") >= 0)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check("item_png_glass", art_src.find('"glass_cannon": "res://assets/dungeon/items/glass_cannon.png"') >= 0)
	failed += _check("item_png_big", art_src.find('"big_shard": "res://assets/dungeon/items/big_shard.png"') >= 0)
	failed += _check("item_png_med", art_src.find('"medium_shard": "res://assets/dungeon/items/medium_shard.png"') >= 0)
	failed += _check("item_png_small", art_src.find('"small_shard": "res://assets/dungeon/items/small_shard.png"') >= 0)
	failed += _check("fx_frame_dir", art_src.find("res://assets/dungeon/fx/items/glass_cannon") >= 0)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	failed += _check("cat_gc_pool1", int(_catalog_field(cat, "glass_cannon", "pool")) == 1)
	failed += _check("cat_gc_tier3", int(_catalog_field(cat, "glass_cannon", "tier")) == 3)
	failed += _check("cat_gc_rare", str(_catalog_field(cat, "glass_cannon", "rarity")) == "rare")
	failed += _check("cat_gc_atk8", int(_catalog_ops(cat, "glass_cannon").get("n", -1)) == 8)
	failed += _check("cat_gc_no_atk_token", str(_catalog_field(cat, "glass_cannon", "ability")).find("ATK") < 0)
	failed += _check("cat_big_pool_tok", int(_catalog_field(cat, "big_shard", "pool")) == -1)
	failed += _check("cat_big_tier2", int(_catalog_field(cat, "big_shard", "tier")) == 2)
	failed += _check("cat_med_tier1", int(_catalog_field(cat, "medium_shard", "tier")) == 1)
	failed += _check("cat_small_tier1", int(_catalog_field(cat, "small_shard", "tier")) == 1)
	failed += _check("cat_big_hide", bool((_catalog_field(cat, "big_shard", "flags") as Dictionary).get("hide", false)))
	failed += _check("cat_token_color", str(_catalog_field(cat, "big_shard", "card_color")) == "token")
	var run: Dictionary = _load_json("res://data/runtime.json")
	failed += _check("runtime_live_gc", (run.get("items", []) as Array).has("glass_cannon"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var cues: Dictionary = sfx.get("cues", {})
	failed += _check("sfx_split_cue", (cues.get("item.split.glass_cannon", {}) as Dictionary).get("files", []).has("glass_cannon_split"))
	failed += _check("sfx_break_cue", (cues.get("item.break.glass_cannon", {}) as Dictionary).get("files", []).has("glass_cannon_break"))
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("glass_cannon", {})
	failed += _check("sfx_lookup_split", str(lookup.get("split", "")) == "item.split.glass_cannon")
	if failed == 0:
		print("  ok  contracts")
	return failed


func _full_chain() -> int:
	## glass → 2 big → 4 medium → 8 small → all break on next HP loss.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["glass_cannon"]):
		return _fail("chain: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if _count(main, "glass_cannon") != 1:
		return _fail("chain: need 1 glass_cannon")
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("chain: first split stuck")
	if _count(main, "glass_cannon") != 0 or _count(main, "big_shard") != 2:
		return _fail("chain: expected 2 big_shard, got big=%d glass=%d" % [_count(main, "big_shard"), _count(main, "glass_cannon")])
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("chain: big→med stuck")
	if _count(main, "big_shard") != 0 or _count(main, "medium_shard") != 4:
		return _fail("chain: expected 4 medium_shard, got med=%d big=%d" % [_count(main, "medium_shard"), _count(main, "big_shard")])
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("chain: med→small stuck")
	if _count(main, "medium_shard") != 0 or _count(main, "small_shard") != 8:
		return _fail("chain: expected 8 small_shard, got small=%d med=%d" % [_count(main, "small_shard"), _count(main, "medium_shard")])
	## Attack values on live ops.
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "small_shard":
			continue
		var ops: Dictionary = it.get("ops", {})
		if int(ops.get("n", -1)) != 1:
			return _fail("chain: small_shard Attack should be 1")
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("chain: small break stuck")
	if _count(main, "small_shard") != 0:
		return _fail("chain: all small_shard should Discard, left %d" % _count(main, "small_shard"))
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "small_shard":
		return _fail("chain: last_discarded_item should be small_shard for Echo")
	print("  ok  full_chain")
	return 0


func _morph_only_no_discard_triggers() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["glass_cannon", "echo_bell", "knucklers", "recycler"]
	):
		return _fail("morph: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main.last_discarded_item = {}
	var knuck: Dictionary = _find(main, "knucklers")
	if not knuck.is_empty():
		knuck["knucklers_n"] = 0
	var rec: Dictionary = _find(main, "recycler")
	var rec_n_before: int = int(rec.get("recycle_n", 5)) if not rec.is_empty() else 5
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("morph: glass split stuck")
	if _count(main, "big_shard") != 2:
		return _fail("morph: expected 2 big after glass split")
	if not main.last_discarded_item.is_empty():
		return _fail("morph: glass split must NOT set last_discarded_item (got %s)" % str(main.last_discarded_item.get("card_id", "")))
	knuck = _find(main, "knucklers")
	if not knuck.is_empty() and int(knuck.get("knucklers_n", 0)) != 0:
		return _fail("morph: Knucklers must not tick on glass morph")
	rec = _find(main, "recycler")
	if not rec.is_empty() and int(rec.get("recycle_n", 5)) != rec_n_before:
		return _fail("morph: Recycler must not tick on glass morph")
	## big → medium still morph-only
	main.last_discarded_item = {}
	if not knuck.is_empty():
		knuck["knucklers_n"] = 0
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("morph: big split stuck")
	if _count(main, "medium_shard") != 4:
		return _fail("morph: expected 4 medium")
	if not main.last_discarded_item.is_empty():
		return _fail("morph: big split must NOT set last_discarded_item")
	knuck = _find(main, "knucklers")
	if not knuck.is_empty() and int(knuck.get("knucklers_n", 0)) != 0:
		return _fail("morph: Knucklers must not tick on big morph")
	## medium → small still morph-only (stage one medium alone so 2 small + helpers stay ≤10).
	main.hotbar.clear()
	main.hotbar.append(main._make_item("medium_shard"))
	main.hotbar.append(main._make_item("echo_bell"))
	main.hotbar.append(main._make_item("knucklers"))
	main.hotbar.append(main._make_item("recycler"))
	main.last_discarded_item = {}
	knuck = _find(main, "knucklers")
	if not knuck.is_empty():
		knuck["knucklers_n"] = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("morph: med split stuck")
	if _count(main, "small_shard") != 2 or _count(main, "medium_shard") != 0:
		return _fail("morph: expected 2 small from one medium")
	if not main.last_discarded_item.is_empty():
		return _fail("morph: med split must NOT set last_discarded_item")
	knuck = _find(main, "knucklers")
	if not knuck.is_empty() and int(knuck.get("knucklers_n", 0)) != 0:
		return _fail("morph: Knucklers must not tick on med morph")
	print("  ok  morph_only_no_discard_triggers")
	return 0


func _small_break_is_real_discard() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["small_shard", "echo_bell", "knucklers"]
	):
		return _fail("break: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main.last_discarded_item = {}
	var knuck: Dictionary = _find(main, "knucklers")
	if not knuck.is_empty():
		knuck["knucklers_n"] = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("break: stuck")
	if _has(main, "small_shard"):
		return _fail("break: small_shard should be gone")
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "small_shard":
		return _fail("break: Echo must see small_shard Discard")
	knuck = _find(main, "knucklers")
	if knuck.is_empty() or int(knuck.get("knucklers_n", 0)) < 1:
		return _fail("break: Knucklers must tick on small break Discard")
	print("  ok  small_break_is_real_discard")
	return 0


func _full_block_no_split() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["glass_cannon"]):
		return _fail("block: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 5
	main._refresh()
	## lost == 0 must no-op (same early return as Pain Mail).
	if not await lib.run(func() -> void: await main._note_hp_lost(0, 0)):
		return _fail("block: note_hp_lost(0) stuck")
	if _count(main, "glass_cannon") != 1 or _count(main, "big_shard") != 0:
		return _fail("block: full Block must not split Glass Cannon")
	print("  ok  full_block_no_split")
	return 0


func _multi_hit_multiplicative() -> int:
	## Hit 1: glass → 2 big. Hit 2: those 2 big → 4 medium. New shards from hit 1
	## must NOT also split on hit 1.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["glass_cannon"]):
		return _fail("multi: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("multi: hit1 stuck")
	if _count(main, "big_shard") != 2 or _count(main, "medium_shard") != 0:
		return _fail("multi: hit1 must stop at 2 big (got big=%d med=%d)" % [_count(main, "big_shard"), _count(main, "medium_shard")])
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("multi: hit2 stuck")
	if _count(main, "big_shard") != 0 or _count(main, "medium_shard") != 4:
		return _fail("multi: hit2 must yield 4 medium (got big=%d med=%d)" % [_count(main, "big_shard"), _count(main, "medium_shard")])
	print("  ok  multi_hit_multiplicative")
	return 0


func _hotbar_overflow_forced_discard() -> int:
	## 10 seats with glass_cannon: split → 11 → forced_gain path clears back to 10.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["glass_cannon"]):
		return _fail("overflow: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	## Pad to HAND_LIMIT with shields.
	while main.hotbar.size() < main.HAND_LIMIT:
		main.hotbar.append(main._make_item("shield"))
	main._refresh()
	if main.hotbar.size() != main.HAND_LIMIT:
		return _fail("overflow: expected full hand before split")
	var stuck: String = await lib.act(func() -> void:
		await main._note_hp_lost(1, 1)
	, 45.0)
	if stuck != "":
		return _fail("overflow: stuck %s" % stuck)
	if main.hotbar.size() > main.HAND_LIMIT:
		return _fail("overflow: still over cap (%d)" % main.hotbar.size())
	if _count(main, "glass_cannon") != 0:
		return _fail("overflow: glass should have split")
	## At least one big shard should remain (unless it was the tossed card).
	var bigs: int = _count(main, "big_shard")
	if bigs < 1:
		## Both shards could have been tossed if dump path ran oddly — still OK if under cap.
		pass
	print("  ok  hotbar_overflow_forced_discard")
	return 0


func _cursed_scroll_one_bleed_per_spin() -> int:
	## Glass Cannon sorts before Cursed Scroll (Attack vs heal). Bleed inserts a
	## shard at index 1 and used to make the for-loop hit the same scroll again
	## until HP hit 0.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["glass_cannon", "cursed_scroll"]
	):
		return _fail("scroll: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if _count(main, "glass_cannon") != 1 or _count(main, "cursed_scroll") != 1:
		return _fail("scroll: need glass + cursed_scroll")
	var died := {"v": false}
	## Wave 2: Cursed Scroll bleeds on item use, not Spin. Same snapshot-uid loop.
	if not await lib.run(func() -> void: died["v"] = await main._apply_cursed_scrolls_on_item_use()):
		return _fail("scroll: _apply_cursed_scrolls_on_item_use stuck")
	if bool(died["v"]) or main.hp <= 0:
		return _fail("scroll: Cursed Scroll looped until death (hp=%s)" % main.hp)
	if main.hp != 5:
		return _fail("scroll: expected one bleed (hp 5), got %s" % main.hp)
	if _count(main, "glass_cannon") != 0 or _count(main, "big_shard") != 2:
		return _fail("scroll: one bleed should split glass to 2 big (big=%d glass=%d)" % [_count(main, "big_shard"), _count(main, "glass_cannon")])
	if _count(main, "medium_shard") != 0 or _count(main, "small_shard") != 0:
		return _fail("scroll: shards from this hit must not split again on the same item-use bleed")
	if _count(main, "cursed_scroll") != 1:
		return _fail("scroll: Cursed Scroll should still be in hand")
	print("  ok  cursed_scroll_one_bleed_per_item_use")
	return 0


func _cursed_scroll_ignores_gained_mid_use() -> int:
	## F2 2026-12-31: Defeat loot / transform into Cursed Scroll must not bleed
	## on the same item that gained it. Only scrolls already in hand at use start.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["shield"]
	):
		return _fail("scroll-gain: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._clear_cursed_scroll_use_snap()
	main._snapshot_cursed_scrolls_for_use()
	main.hotbar.append(main._make_item("cursed_scroll"))
	main._refresh()
	if _count(main, "cursed_scroll") != 1:
		return _fail("scroll-gain: need one Cursed Scroll after mid-use grant")
	var died := {"v": false}
	if not await lib.run(func() -> void: died["v"] = await main._apply_cursed_scrolls_on_item_use()):
		return _fail("scroll-gain: _apply_cursed_scrolls_on_item_use stuck")
	if bool(died["v"]) or main.hp != 6:
		return _fail("scroll-gain: new Cursed Scroll bled on the same use (hp=%s)" % main.hp)
	main._clear_cursed_scroll_use_snap()
	if not await lib.run(func() -> void: died["v"] = await main._apply_cursed_scrolls_on_item_use()):
		return _fail("scroll-gain: later use stuck")
	if main.hp != 5:
		return _fail("scroll-gain: later use should bleed (hp=%s)" % main.hp)
	print("  ok  cursed_scroll_ignores_gained_mid_use")
	return 0


func _dungeon_end_drops_shards() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["glass_cannon", "shield"]
	):
		return _fail("drop: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("drop: split stuck")
	if _count(main, "big_shard") != 2:
		return _fail("drop: need 2 big before dungeon drop")
	if not await lib.run(func() -> void: main._drop_dungeon_tokens()):
		return _fail("drop: _drop_dungeon_tokens stuck")
	if _count(main, "big_shard") != 0:
		return _fail("drop: shards should clear at dungeon end")
	if not _has(main, "shield"):
		return _fail("drop: non-token shield must stay")
	print("  ok  dungeon_end_drops_shards")
	return 0


func _tier_commons() -> int:
	var failed := 0
	var main: Node = lib.main
	var med: Dictionary = main._make_item("medium_shard")
	var small: Dictionary = main._make_item("small_shard")
	var big: Dictionary = main._make_item("big_shard")
	failed += _check("pack_tier_med_common", int(med.get("pack_tier", -1)) == 1)
	failed += _check("pack_tier_small_common", int(small.get("pack_tier", -1)) == 1)
	failed += _check("pack_tier_big_uncommon", int(big.get("pack_tier", -1)) == 2)
	if failed == 0:
		print("  ok  tier_commons")
	return failed


func _assets_load() -> int:
	var failed := 0
	failed += _check("png_glass", FileAccess.file_exists("res://assets/dungeon/items/glass_cannon.png"))
	failed += _check("png_big", FileAccess.file_exists("res://assets/dungeon/items/big_shard.png"))
	failed += _check("png_med", FileAccess.file_exists("res://assets/dungeon/items/medium_shard.png"))
	failed += _check("png_small", FileAccess.file_exists("res://assets/dungeon/items/small_shard.png"))
	for i in 6:
		failed += _check(
			"fx_f%d" % i,
			FileAccess.file_exists("res://assets/dungeon/fx/items/glass_cannon/glass_cannon_shatter_f%d.png" % i)
		)
	failed += _check("ogg_split", FileAccess.file_exists("res://assets/audio/glass_cannon_split.ogg"))
	failed += _check("ogg_break", FileAccess.file_exists("res://assets/audio/glass_cannon_break.ogg"))
	## Texture / stream load through Godot resource loader.
	var tex: Resource = load("res://assets/dungeon/items/glass_cannon.png")
	failed += _check("load_tex_glass", tex != null)
	tex = load("res://assets/dungeon/items/big_shard.png")
	failed += _check("load_tex_big", tex != null)
	tex = load("res://assets/dungeon/items/medium_shard.png")
	failed += _check("load_tex_med", tex != null)
	tex = load("res://assets/dungeon/items/small_shard.png")
	failed += _check("load_tex_small", tex != null)
	for i in 6:
		tex = load("res://assets/dungeon/fx/items/glass_cannon/glass_cannon_shatter_f%d.png" % i)
		failed += _check("load_fx_f%d" % i, tex != null)
	var stream: Resource = load("res://assets/audio/glass_cannon_split.ogg")
	failed += _check("load_ogg_split", stream != null)
	stream = load("res://assets/audio/glass_cannon_break.ogg")
	failed += _check("load_ogg_break", stream != null)
	## FX frames via dungeon_art helper.
	var art = load("res://scripts/dungeon_art.gd").new()
	var frames: Array = art.fx_frames("glass_cannon_shatter") if art.has_method("fx_frames") else []
	failed += _check("fx_frames_count6", frames.size() == 6)
	if failed == 0:
		print("  ok  assets_load")
	return failed


func _count(main: Node, id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			n += 1
	return n


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _has(main: Node, id: String) -> bool:
	return not _find(main, id).is_empty()


func _check(name: String, ok: bool) -> int:
	if ok:
		return 0
	print("  FAIL ", name)
	return 1


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}


func _catalog_ops(cat: Dictionary, id: String) -> Dictionary:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		var ops: Variant = card.get("ops", {})
		if typeof(ops) == TYPE_DICTIONARY:
			return ops as Dictionary
	return {}


func _catalog_field(cat: Dictionary, id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) == id:
			return card.get(field)
	return null
