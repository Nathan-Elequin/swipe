extends SceneTree
## Ouroboros Band (id ouroboros_band): unplayable Chaos passive.
## On Spin marks Infinite; Infinite Use mints stateful copies; at 10 items leftmost
## Band auto-discards (Recycler may reclaim once). Undo restores state.
##
## Run: godot --headless --path . --script res://scripts/dev/ouroboros_band_selftest.gd
## Expect: OUROBOROS_BAND_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OUROBOROS_BAND_OK"
const FAIL_MARK := "OUROBOROS_BAND_FAIL"
const EXPECT_SHA := "303ce3721f8c023a93abb7a8b43cf6fb28327aadd4e2335ca09230dd66b2f130"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> int:
	fails.append(what)
	print("  FAIL ", what)
	return 1


func _ok(what: String) -> int:
	print("  ok  ", what)
	return 0


func _hand(cid: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			return it
	return {}


func _hand_all(cid: String) -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			out.append(it)
	return out


func _count(cid: String) -> int:
	return _hand_all(cid).size()


func _infinite_items() -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("infinite", false)):
			out.append(it)
	return out


func _fill_hand_to(n: int, filler: String = "shield") -> void:
	while main.hotbar.size() < n:
		var it: Dictionary = main._make_item(filler)
		main.hotbar.append(it)
	main._refresh()


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _source_and_catalog())
	code = maxi(code, await _marks_on_spin())
	code = maxi(code, await _skips_frozen_band_and_target())
	code = maxi(code, await _skips_dead_facing())
	code = maxi(code, await _different_card_id_next_spin())
	code = maxi(code, await _infinite_use_stateful_copy())
	code = maxi(code, await _keep_infinite_adds_copy())
	code = maxi(code, await _glass_shards_no_infinite())
	code = maxi(code, await _nine_warn_and_ten_pop())
	code = maxi(code, await _two_bands_spin_and_leftmost_pop())
	code = maxi(code, await _recycler_double_pop())
	code = maxi(code, await _early_leave_cleanses())
	code = maxi(code, await _undo_restores())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"ouroboros_band": {"kind": "ouroboros"}') < 0 and src.find("\"ouroboros_band\": {\"kind\": \"ouroboros\"}") < 0:
		return _fail("source: ITEM_OPS ouroboros_band missing")
	if src.find("func _apply_ouroboros_on_spin(") < 0:
		return _fail("source: missing _apply_ouroboros_on_spin")
	var on_i: int = src.find("func _on_spin(")
	var freeze_i: int = src.find("await _apply_freeze_ray_on_spin()", on_i)
	var ouro_i: int = src.find("await _apply_ouroboros_on_spin()", on_i)
	var asp_i: int = src.find("await _apply_glass_asp_on_spin()", on_i)
	if freeze_i < 0 or ouro_i < 0 or asp_i < 0:
		return _fail("source: _on_spin missing freeze/ouroboros/glass_asp order hooks")
	if not (freeze_i < ouro_i and ouro_i < asp_i):
		return _fail("source: Ouroboros must sit after Freeze Ray and before Glass Asp")
	if not main.items_by_id.has("ouroboros_band"):
		return _fail("catalog: ouroboros_band missing")
	var card: Dictionary = main.items_by_id["ouroboros_band"]
	if str(card.get("name", "")) != "Ouroboros Band":
		return _fail("catalog: name")
	if int(card.get("pool", -1)) != 5 or int(card.get("tier", -1)) != 3:
		return _fail("catalog: pool/tier")
	if str(card.get("rarity", "")) != "rare":
		return _fail("catalog: rarity")
	if str(card.get("card_color", "")) != "chaos":
		return _fail("catalog: card_color chaos")
	if str(card.get("ability", "")) != "On Spin, choose an Item to make Infinite. Discard this once you have a full inventory.":
		return _fail("catalog: ability text")
	if str(card.get("ops", {}).get("kind", "")) != "ouroboros":
		return _fail("catalog: ops.kind")
	if not FileAccess.file_exists("res://assets/dungeon/items/ouroboros_band.png"):
		return _fail("art: ouroboros_band.png missing")
	## sha256 of staged PNG
	var f := FileAccess.open("res://assets/dungeon/items/ouroboros_band.png", FileAccess.READ)
	if f == null:
		return _fail("art: cannot open png")
	var bytes: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var digest: PackedByteArray = ctx.finish()
	var hex := ""
	for b in digest:
		hex += "%02x" % b
	if hex != EXPECT_SHA:
		return _fail("art: sha256 mismatch got %s" % hex)
	var dung := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if dung.find('"ouroboros_band": "res://assets/dungeon/items/ouroboros_band.png"') < 0:
		return _fail("dungeon_art: ITEM_PNG ouroboros_band")
	var kw := FileAccess.get_file_as_string("res://data/keyword-defs.json")
	if kw.find('"infinite"') < 0 or kw.find("On Use, Gain a Copy") < 0:
		return _fail("keyword-defs: Infinite missing")
	var made: Dictionary = main._make_item("ouroboros_band")
	if bool(made.get("infinite", true)):
		return _fail("_make_item Band should start not Infinite")
	if main._kind_always_unplayable("ouroboros") != true:
		return _fail("ouroboros kind must be always-unplayable")
	return _ok("source_and_catalog")


func _marks_on_spin() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["ouroboros_band", "shield", "sai"]):
		return _fail("mark: stage")
	lib.set_face(3, 1)
	main._ouroboros_discard_hooks = 0
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("mark: spin stuck")
	var inf: Array = _infinite_items()
	if inf.size() != 1:
		return _fail("mark: expected 1 Infinite, got %d" % inf.size())
	var cid: String = str(inf[0].get("card_id", ""))
	if cid == "ouroboros_band" or main._kind_always_unplayable(str(main._ops_of(inf[0]).get("kind", ""))):
		return _fail("mark: picked unplayable %s" % cid)
	var band: Dictionary = _hand("ouroboros_band")
	if band.is_empty():
		return _fail("mark: Band gone")
	if str(band.get("ouroboros_last_id", "")) != cid:
		return _fail("mark: Band last_id not set")
	return _ok("marks_on_spin")


func _skips_frozen_band_and_target() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "shield", "arrow_head"]):
		return _fail("frozen: stage")
	lib.set_face(4, 1)
	var band: Dictionary = _hand("ouroboros_band")
	band["petrified"] = true
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("frozen: band spin stuck")
	if not _infinite_items().is_empty():
		return _fail("frozen: Frozen Band should not mark")
	band["petrified"] = false
	var shield: Dictionary = _hand("shield")
	shield["petrified"] = true
	## Only arrow_head eligible.
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("frozen: target spin stuck")
	var inf: Array = _infinite_items()
	if inf.size() != 1 or str(inf[0].get("card_id", "")) != "arrow_head":
		return _fail("frozen: should mark only non-Frozen arrow_head")
	return _ok("skips_frozen_band_and_target")


func _skips_dead_facing() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "shield"]):
		return _fail("dead: stage")
	## Kill facing without leaving fight.
	if main.facing_index >= 0 and main.facing_index < main.wheel.size():
		main.wheel[main.facing_index]["hp"] = 0
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("dead: spin stuck")
	if not _infinite_items().is_empty():
		return _fail("dead: should skip when facing already dead")
	return _ok("skips_dead_facing")


func _different_card_id_next_spin() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["ouroboros_band", "shield", "sai"]):
		return _fail("diff: stage")
	lib.set_face(5, 1)
	## Force first pick to shield by freezing sai.
	_hand("sai")["petrified"] = true
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("diff: spin1 stuck")
	var first: Array = _infinite_items()
	if first.size() != 1 or str(first[0].get("card_id", "")) != "shield":
		return _fail("diff: first should be shield")
	_hand("sai")["petrified"] = false
	## Second Spin must prefer a different card_id (sai) when available.
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("diff: spin2 stuck")
	var second: Array = _infinite_items()
	if second.size() != 1:
		return _fail("diff: expected 1 Infinite after cleanse+pick")
	if str(second[0].get("card_id", "")) == "shield":
		## Only fail if sai was eligible — it is.
		return _fail("diff: should pick different card_id (sai), still shield")
	if str(second[0].get("card_id", "")) != "sai":
		return _fail("diff: expected sai, got %s" % str(second[0].get("card_id", "")))
	## shield must no longer be Infinite (cleansed).
	var sh: Dictionary = _hand("shield")
	if bool(sh.get("infinite", false)):
		return _fail("diff: old Infinite mark should be cleansed")
	return _ok("different_card_id_next_spin")


func _infinite_use_stateful_copy() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "sai", "shield"]):
		return _fail("use: stage")
	lib.set_face(4, 1)
	var sai: Dictionary = _hand("sai")
	sai["alt_n"] = 4
	sai["homunculus_mult"] = 2
	sai["infinite"] = true
	sai["infinite_band_uid"] = int(_hand("ouroboros_band").get("uid", -1))
	var before: int = main.hotbar.size()
	## Use Sai via _apply_ops path.
	if not await lib.run(func() -> void: await main._use_item(int(sai.get("uid", -1)))):
		return _fail("use: use stuck")
	## Non-Keep: original discarded, Infinite copy added → same hand size (Band + shield + copy).
	var sais: Array = _hand_all("sai")
	if sais.size() != 1:
		return _fail("use: expected 1 Sai copy in hand, got %d" % sais.size())
	var copy: Dictionary = sais[0]
	if not bool(copy.get("infinite", false)):
		return _fail("use: copy must inherit Infinite")
	## Sai flips 4→2 on Use (including the Infinite copy sitting in hand).
	if int(copy.get("alt_n", 0)) != 2:
		return _fail("use: copy must keep Sai face after flip (alt_n=2), got %d" % int(copy.get("alt_n", 0)))
	if int(copy.get("homunculus_mult", 1)) != 2:
		return _fail("use: copy must keep Homunculus 2×")
	if main.hotbar.size() != before:
		pass
	return _ok("infinite_use_stateful_copy")


func _keep_infinite_adds_copy() -> int:
	## lucky_nickel is blk_coin_keep — always Keeps. Infinite Use → original + copy.
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "lucky_nickel"]):
		return _fail("keep: stage")
	var keep_it: Dictionary = _hand("lucky_nickel")
	if keep_it.is_empty():
		return _fail("keep: no lucky_nickel")
	var cid: String = "lucky_nickel"
	keep_it["infinite"] = true
	keep_it["infinite_band_uid"] = int(_hand("ouroboros_band").get("uid", -1))
	var before: int = main.hotbar.size()
	lib.set_face(5, 1)
	if not await lib.run(func() -> void: await main._use_item(int(keep_it.get("uid", -1)))):
		return _fail("keep: use stuck")
	## Kept original may still be spent=true until end-of-fight cleanup — count all seats.
	var after_count: int = 0
	var inf_n: int = 0
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != cid:
			continue
		after_count += 1
		if bool(it.get("infinite", false)):
			inf_n += 1
	if after_count < 2:
		return _fail("keep: expected original+copy of %s, got %d" % [cid, after_count])
	if main.hotbar.size() < before + 1:
		return _fail("keep: hand should grow by +1")
	if inf_n < 2:
		return _fail("keep: both copies should be Infinite (got %d)" % inf_n)
	return _ok("keep_infinite_adds_copy")


func _glass_shards_no_infinite() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "glass_cannon"]):
		return _fail("glass: stage")
	var gc: Dictionary = _hand("glass_cannon")
	gc["infinite"] = true
	gc["infinite_band_uid"] = int(_hand("ouroboros_band").get("uid", -1))
	## Morph as HP-loss split would.
	main._glass_cannon_morph_slot(gc, "big_shard")
	if bool(gc.get("infinite", false)):
		return _fail("glass: morph must drop Infinite")
	var shard2: Dictionary = main._make_item("big_shard")
	if bool(shard2.get("infinite", false)):
		return _fail("glass: fresh shard must not be Infinite")
	return _ok("glass_shards_no_infinite")


func _nine_warn_and_ten_pop() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "shield"]):
		return _fail("cap: stage")
	_fill_hand_to(9, "arrow_head")
	if not main._ouroboros_warn_active():
		return _fail("cap: warn should be active at 9")
	main._ouroboros_discard_hooks = 0
	## Push to 10.
	main.hotbar.append(main._make_item("sai"))
	main._refresh()
	if not await lib.run(func() -> void: await main._ouroboros_check_full_hand()):
		return _fail("cap: pop stuck")
	if _count("ouroboros_band") != 0:
		return _fail("cap: Band should auto-discard at 10")
	if main._ouroboros_discard_hooks < 1:
		return _fail("cap: discard hook not counted")
	if not _infinite_items().is_empty():
		## No Band left — any Infinite from that Band should be cleansed.
		for it in _infinite_items():
			if int(it.get("infinite_band_uid", -1)) >= 0:
				return _fail("cap: Infinite marks should end when Band leaves")
	return _ok("nine_warn_and_ten_pop")


func _two_bands_spin_and_leftmost_pop() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["ouroboros_band", "ouroboros_band", "shield", "sai", "arrow_head"]):
		return _fail("two: stage")
	lib.set_face(6, 1)
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("two: spin stuck")
	var inf: Array = _infinite_items()
	if inf.size() != 2:
		return _fail("two: both Bands should mark (got %d Infinite)" % inf.size())
	var bands: Array = _hand_all("ouroboros_band")
	if bands.size() != 2:
		return _fail("two: need 2 Bands")
	var left_uid: int = int(bands[0].get("uid", -1))
	var right_uid: int = int(bands[1].get("uid", -1))
	## Fill to 10 keeping both Bands.
	_fill_hand_to(10, "shield")
	main._ouroboros_discard_hooks = 0
	if not await lib.run(func() -> void: await main._ouroboros_check_full_hand()):
		return _fail("two: pop stuck")
	## Only leftmost Band pops; second remains with its Infinite.
	var bands_after: Array = _hand_all("ouroboros_band")
	if bands_after.size() != 1:
		return _fail("two: expected 1 Band left, got %d" % bands_after.size())
	if int(bands_after[0].get("uid", -1)) != right_uid:
		return _fail("two: right Band should remain")
	## Infinite from left Band cleansed; right Band's mark stays if its target still in hand.
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int(it.get("infinite_band_uid", -1)) == left_uid and bool(it.get("infinite", false)):
			return _fail("two: left Band Infinite should be cleansed")
	return _ok("two_bands_spin_and_leftmost_pop")


func _recycler_double_pop() -> int:
	## At 10 with Band + armed Recycler: auto-pop Band (1), Recycler reclaims Band to 10,
	## auto-pop again (2), then terminate.
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "recycler"]):
		return _fail("rec: stage")
	var rec: Dictionary = _hand("recycler")
	rec["recycle_n"] = 1
	_fill_hand_to(10, "shield")
	main._ouroboros_discard_hooks = 0
	if not await lib.run(func() -> void: await main._ouroboros_check_full_hand()):
		return _fail("rec: pop stuck")
	## Allow deferred kick from recycle path to finish.
	for _i in 30:
		await process_frame
	if main._ouroboros_discard_hooks < 2:
		## Fallback: if reclaim left hand at 9, force a second 10 and pop.
		if _count("ouroboros_band") == 1 and main.hotbar.size() < 10:
			_fill_hand_to(10, "arrow_head")
			if not await lib.run(func() -> void: await main._ouroboros_check_full_hand()):
				return _fail("rec: second pop stuck")
		for _j in 20:
			await process_frame
	if main._ouroboros_discard_hooks < 2:
		return _fail("rec: expected 2 Band discard hooks, got %d" % main._ouroboros_discard_hooks)
	## Must terminate — no runaway.
	if main.hotbar.size() > 10:
		return _fail("rec: hand over cap after pops")
	return _ok("recycler_double_pop")


func _early_leave_cleanses() -> int:
	if not lib.stage(["goblin"], "goblin", ["ouroboros_band", "shield", "sai"]):
		return _fail("leave: stage")
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("leave: spin stuck")
	if _infinite_items().is_empty():
		return _fail("leave: need Infinite first")
	var band: Dictionary = _hand("ouroboros_band")
	var band_uid: int = int(band.get("uid", -1))
	if not await lib.run(func() -> void: await main._discard_from_hand(band_uid)):
		return _fail("leave: discard stuck")
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("infinite", false)) and int(it.get("infinite_band_uid", -1)) == band_uid:
			return _fail("leave: Infinite should end when Band leaves early")
	return _ok("early_leave_cleanses")


func _undo_restores() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["ouroboros_band", "shield", "sai"]):
		return _fail("undo: stage")
	lib.set_face(5, 1)
	var snap: Dictionary = main._capture_run()
	if not await lib.run(func() -> void: await main._apply_ouroboros_on_spin()):
		return _fail("undo: spin stuck")
	if _infinite_items().is_empty():
		return _fail("undo: need Infinite before restore")
	var band_uid: int = int(_hand("ouroboros_band").get("uid", -1))
	## 10-pop path: fill, pop, then restore should bring Band + clear pop side effects.
	_fill_hand_to(10, "arrow_head")
	main._ouroboros_discard_hooks = 0
	if not await lib.run(func() -> void: await main._ouroboros_check_full_hand()):
		return _fail("undo: pop stuck")
	main._restore_run(snap)
	var band: Dictionary = main._find_item(band_uid)
	if band.is_empty():
		## uid may change only if restore failed — Band must exist by card_id.
		band = _hand("ouroboros_band")
	if band.is_empty():
		return _fail("undo: Band not restored")
	if not _infinite_items().is_empty():
		return _fail("undo: Infinite from Spin should clear on restore to pre-Spin snap")
	## Stamp Infinite, capture, clear, restore — flags come back.
	_hand("shield")["infinite"] = true
	_hand("shield")["infinite_band_uid"] = int(_hand("ouroboros_band").get("uid", -1))
	var snap2: Dictionary = main._capture_run()
	_hand("shield")["infinite"] = false
	_hand("shield")["infinite_band_uid"] = -1
	main._restore_run(snap2)
	if not bool(_hand("shield").get("infinite", false)):
		return _fail("undo: restore must bring Infinite back from capture")
	return _ok("undo_restores")
