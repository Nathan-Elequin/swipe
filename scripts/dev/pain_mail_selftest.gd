extends SceneTree
## Pain Mail: Block 4→3→2→1 Keep, auto-Discard at 0, HP-loss Discard, dungeon reset.
## Run: godot --headless --path . --script res://scripts/dev/pain_mail_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("PAIN_MAIL_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _use_decay_and_keep())
	code = maxi(code, await _auto_discard_at_zero())
	code = maxi(code, await _full_block_soak_keeps())
	code = maxi(code, await _hp_loss_discards_while_spent())
	code = maxi(code, await _poison_discards())
	code = maxi(code, await _bleed_discards())
	code = maxi(code, await _dungeon_reset())
	code = maxi(code, await _both_copies_on_hp_loss())
	if code != 0:
		print("PAIN_MAIL_FAIL")
		quit(code)
		return
	print("PAIN_MAIL_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check(
		"item_ops_blk_pain_mail",
		src.find('"pain_mail": {"kind": "blk_pain_mail"') >= 0
		or src.find("\"pain_mail\": {\"kind\": \"blk_pain_mail\"") >= 0
	)
	failed += _check("helper_pain_mail_n", src.find("func _pain_mail_n(") >= 0)
	failed += _check("helper_pain_mail_set_n", src.find("func _pain_mail_set_n(") >= 0)
	failed += _check("helper_pain_mail_discard_all", src.find("func _pain_mail_discard_all(") >= 0)
	failed += _check("helper_pain_mail_wear_fx", src.find("func _play_pain_mail_wear_fx(") >= 0)
	failed += _check("helper_pain_mail_shed_fx", src.find("func _play_pain_mail_shed_fx(") >= 0)
	failed += _check("note_hp_lost_hooks_pain_mail", src.find("await _pain_mail_discard_all()") >= 0)
	failed += _check("prep_next_dungeon_resets", src.find('_pain_mail_set_n(it, 4)') >= 0)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check(
		"item_png_pain_mail",
		art_src.find('"pain_mail": "res://assets/dungeon/items/pain_mail.png"') >= 0
	)
	failed += _check(
		"fx_frame_dir_pain_mail",
		art_src.find("res://assets/dungeon/fx/items/pain_mail") >= 0
	)
	failed += _check("asset_icon_png", FileAccess.file_exists("res://assets/dungeon/items/pain_mail.png"))
	failed += _check("asset_wear_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/pain_mail/pain_mail_wear_f0.png"))
	failed += _check("asset_wear_f5", FileAccess.file_exists("res://assets/dungeon/fx/items/pain_mail/pain_mail_wear_f5.png"))
	failed += _check("asset_shed_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/pain_mail/pain_mail_shed_f0.png"))
	failed += _check("asset_shed_f5", FileAccess.file_exists("res://assets/dungeon/fx/items/pain_mail/pain_mail_shed_f5.png"))
	failed += _check("asset_sfx_use", FileAccess.file_exists("res://assets/audio/pain_mail_use.ogg"))
	failed += _check("asset_sfx_discard", FileAccess.file_exists("res://assets/audio/pain_mail_discard.ogg"))
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var ops: Dictionary = _catalog_ops(cat, "pain_mail")
	failed += _check("catalog_ops_kind", str(ops.get("kind", "")) == "blk_pain_mail")
	failed += _check("catalog_ops_n4", int(ops.get("n", -1)) == 4)
	failed += _check("catalog_pool2", int(_catalog_field(cat, "pain_mail", "pool")) == 2)
	failed += _check("catalog_tier2", int(_catalog_field(cat, "pain_mail", "tier")) == 2)
	failed += _check("catalog_rarity_uncommon", str(_catalog_field(cat, "pain_mail", "rarity")) == "uncommon")
	failed += _check("catalog_color_blk", str(_catalog_field(cat, "pain_mail", "card_color")) == "blk")
	var flags: Dictionary = {}
	var flags_v: Variant = _catalog_field(cat, "pain_mail", "flags")
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags = flags_v
	failed += _check("catalog_art_true", bool(flags.get("art", false)))
	var ability: String = str(_catalog_field(cat, "pain_mail", "ability"))
	failed += _check("catalog_ability_block4", ability.find("Block 4") >= 0)
	failed += _check("catalog_ability_keep", ability.find("Keep") >= 0)
	failed += _check("catalog_ability_discard_on_hp", ability.find("lose HP") >= 0 or ability.find("Discard") >= 0)
	failed += _check("catalog_no_atk_token", ability.find("ATK") < 0)
	var run: Dictionary = _load_json("res://data/runtime.json")
	var live: Array = run.get("items", [])
	failed += _check("runtime_live", live.has("pain_mail"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var cues: Dictionary = sfx.get("cues", {})
	var use_cue: Dictionary = cues.get("item.use.pain_mail", {})
	var discard_cue: Dictionary = cues.get("item.discard.pain_mail", {})
	var use_files: Array = use_cue.get("files", [])
	var discard_files: Array = discard_cue.get("files", [])
	failed += _check("sfx_use_file", use_files.has("pain_mail_use"))
	failed += _check("sfx_discard_file", discard_files.has("pain_mail_discard"))
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("pain_mail", {})
	failed += _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.pain_mail")
	failed += _check("sfx_lookup_discard", str(lookup.get("discard", "")) == "item.discard.pain_mail")
	if failed == 0:
		print("  ok  contracts")
	return failed


func _use_decay_and_keep() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("decay: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var uid: int = _uid(main, "pain_mail")
	if uid < 0:
		return _fail("decay: missing Pain Mail")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("decay: use stuck")
	var it: Dictionary = _find(main, "pain_mail")
	if it.is_empty():
		return _fail("decay: should Keep after first use")
	if int(it.get("pain_n", -1)) != 3:
		return _fail("decay: after Block 4 use, pain_n should be 3, got %d" % int(it.get("pain_n", -1)))
	if not bool(it.get("spent", false)):
		return _fail("decay: should be spent after use")
	if main.blk < 4:
		return _fail("decay: should have gained at least 4 Block, got %d" % main.blk)
	## Clear spent so we can use again without ending the fight.
	it["spent"] = false
	it["keep_after"] = false
	main.blk = 0
	uid = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("decay: second use stuck")
	it = _find(main, "pain_mail")
	if it.is_empty() or int(it.get("pain_n", -1)) != 2:
		return _fail("decay: after second use pain_n should be 2")
	if main.blk < 3:
		return _fail("decay: second use should grant 3 Block, got %d" % main.blk)
	it["spent"] = false
	it["keep_after"] = false
	main.blk = 0
	uid = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("decay: third use stuck")
	it = _find(main, "pain_mail")
	if it.is_empty() or int(it.get("pain_n", -1)) != 1:
		return _fail("decay: after third use pain_n should be 1")
	if main.blk < 2:
		return _fail("decay: third use should grant 2 Block, got %d" % main.blk)
	## Fourth use (Block 1 → 0) is covered by _auto_discard_at_zero.
	print("  ok  use_decay_and_keep")
	return 0


func _auto_discard_at_zero() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("zero: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	var it: Dictionary = _find(main, "pain_mail")
	if it.is_empty():
		return _fail("zero: missing Pain Mail")
	main._pain_mail_set_n(it, 1)
	it["spent"] = false
	main._refresh()
	var uid: int = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("zero: use stuck")
	if _has(main, "pain_mail"):
		return _fail("zero: Pain Mail should auto-Discard at 0")
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "pain_mail":
		return _fail("zero: last_discarded_item should be Pain Mail for Echo")
	if main.blk < 1:
		return _fail("zero: should still have granted 1 Block before Discard")
	print("  ok  auto_discard_at_zero")
	return 0


func _full_block_soak_keeps() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("soak: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 5
	main._refresh()
	## Simulate a swing that Block fully soaks: lost == 0 → no _note_hp_lost.
	var before_hp: int = main.hp
	var lost: int = main._apply_hp_damage(0)
	if lost != 0 or main.hp != before_hp:
		return _fail("soak: zero damage should not change HP")
	## Explicit: calling _note_hp_lost(0) must no-op and keep the card.
	if not await lib.run(func() -> void: await main._note_hp_lost(0, 0)):
		return _fail("soak: note_hp_lost(0) stuck")
	if not _has(main, "pain_mail"):
		return _fail("soak: full Block soak must keep Pain Mail")
	print("  ok  full_block_soak_keeps")
	return 0


func _hp_loss_discards_while_spent() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("spent: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var uid: int = _uid(main, "pain_mail")
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("spent: use stuck")
	var it: Dictionary = _find(main, "pain_mail")
	if it.is_empty() or not bool(it.get("spent", false)):
		return _fail("spent: should still be in hand spent after Keep")
	## Real leftover HP loss while spent.
	if not await lib.run(func() -> void: await main._note_hp_lost(2, 2)):
		return _fail("spent: note_hp_lost stuck")
	if _has(main, "pain_mail"):
		return _fail("spent: HP loss should Discard even while spent/Kept")
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "pain_mail":
		return _fail("spent: Discard must update last_discarded_item")
	print("  ok  hp_loss_discards_while_spent")
	return 0


func _poison_discards() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("poison: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main.player_poison = 2
	main._refresh()
	if not await lib.run(func() -> void: await main._tick_player_poison()):
		return _fail("poison: tick stuck")
	if _has(main, "pain_mail"):
		return _fail("poison: player Poison tick should Discard Pain Mail")
	print("  ok  poison_discards")
	return 0


func _bleed_discards() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("bleed: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	if not await lib.run(func() -> void: await main._bleed(1)):
		return _fail("bleed: stuck")
	if _has(main, "pain_mail"):
		return _fail("bleed: _bleed self-cost should Discard Pain Mail")
	print("  ok  bleed_discards")
	return 0


func _dungeon_reset() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail"]):
		return _fail("reset: could not stage")
	var main: Node = lib.main
	var it: Dictionary = _find(main, "pain_mail")
	if it.is_empty():
		return _fail("reset: missing Pain Mail")
	main._pain_mail_set_n(it, 1)
	it["spent"] = true
	it["keep_after"] = true
	if not await lib.run(func() -> void: main._prep_next_dungeon(false)):
		return _fail("reset: prep stuck")
	it = _find(main, "pain_mail")
	if it.is_empty():
		return _fail("reset: should still own Pain Mail after dungeon prep")
	if int(it.get("pain_n", -1)) != 4:
		return _fail("reset: pain_n should reset to 4, got %d" % int(it.get("pain_n", -1)))
	if bool(it.get("spent", false)):
		return _fail("reset: spent should clear on dungeon prep")
	print("  ok  dungeon_reset")
	return 0


func _both_copies_on_hp_loss() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["pain_mail", "pain_mail"]):
		return _fail("copies: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	## Petrify one copy — still must discard.
	var first: bool = true
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "pain_mail":
			continue
		if first:
			it["petrified"] = true
			first = false
		else:
			it["spent"] = true
			it["keep_after"] = true
	main._refresh()
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("copies: note_hp_lost stuck")
	if _has(main, "pain_mail"):
		return _fail("copies: both copies (petrified + spent) should Discard")
	print("  ok  both_copies_on_hp_loss")
	return 0


func _uid(main: Node, id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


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
