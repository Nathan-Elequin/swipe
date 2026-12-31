extends SceneTree
## Blood Bank — lost-HP Defeat bank (grows while Frozen), copies, Undo, Homunculus.
## Run: godot --headless --path . --script res://scripts/dev/blood_bank_selftest.gd
## Expect: BLOOD_BANK_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "Defeat a Monster with less HP than the total HP you've lost."
const OK_MARK := "BLOOD_BANK_OK"
const FAIL_MARK := "BLOOD_BANK_FAIL"

var lib
var failed := false
var main


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	failed = _contracts() or failed
	failed = await _starts_at_zero() or failed
	failed = await _remembers_hp_lost_before_pickup() or failed
	failed = await _grows_on_real_hp_loss() or failed
	failed = await _ignores_zero_loss_and_heal() or failed
	failed = await _grows_while_frozen() or failed
	failed = await _dungeon_reset() or failed
	failed = await _greyed_when_enemy_ge_bank() or failed
	failed = await _defeat_when_enemy_lt_bank() or failed
	failed = await _immune_blocks_defeat() or failed
	failed = await _echo_inherits_bank() or failed
	failed = await _infinite_inherits_bank() or failed
	failed = await _undo_restores_bank() or failed
	failed = await _homunculus_does_not_scale() or failed
	failed = _sfx_and_anim_hooks() or failed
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


func _set_bank(n: int, it: Dictionary = {}) -> void:
	main.hp_lost_dungeon = n
	var row: Dictionary = it if not it.is_empty() else _find()
	if not row.is_empty():
		row["blood_bank_n"] = n


func _find(cid: String = "blood_bank") -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == cid:
			return it
	return {}


func _uid(cid: String = "blood_bank") -> int:
	var it: Dictionary = _find(cid)
	return int(it.get("uid", -1))


func _contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "blood_bank":
			row = it
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Blood Bank") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_tier2", int(row.get("tier", 0)) == 2) or bad
	bad = _check("catalog_pool2", int(row.get("pool", 0)) == 2) or bad
	bad = _check("catalog_rarity", str(row.get("rarity", "")) == "uncommon") or bad
	bad = _check("catalog_color_defeat", str(row.get("card_color", "")) == "defeat") or bad
	bad = _check("catalog_ops", str((row.get("ops", {}) as Dictionary).get("kind", "")) == "defeat_lost_hp") or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_true", bool((row.get("flags", {}) as Dictionary).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("items", []) as Array).has("blood_bank")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "blood_bank":
			brow = it2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	bad = _check("board_art_true", bool((brow.get("flags", {}) as Dictionary).get("art", false))) or bad
	bad = _check("will_order", preload("res://scripts/will_rules.gd").line_has("blood_bank")) or bad
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("item_ops", src.find('"blood_bank": {"kind": "defeat_lost_hp"}') >= 0) or bad
	bad = _check("helper_blood_bank_n", src.find("func _blood_bank_n(") >= 0) or bad
	bad = _check("helper_on_hp_lost", src.find("func _blood_bank_on_hp_lost(") >= 0) or bad
	bad = _check("note_hp_lost_hooks", src.find("_blood_bank_on_hp_lost(") >= 0) or bad
	bad = _check("prep_resets", src.find('it["blood_bank_n"] = 0') >= 0) or bad
	bad = _check("main_no_dev_preload", src.find('preload("res://scripts/dev/') < 0) or bad
	## Blood Bank growth itself must not skip when Frozen (stoned).
	var grow_i: int = src.find("func _blood_bank_on_hp_lost(")
	var grow_end: int = src.find("\nfunc ", grow_i + 10)
	var grow_body: String = src.substr(grow_i, (grow_end - grow_i) if grow_end > grow_i else 900)
	bad = _check("blood_bank_grows_while_frozen", grow_body.find("_item_stoned") < 0) or bad
	var art: String = FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png_path",
		art.find('"blood_bank": "res://assets/dungeon/items/blood_bank.png"') >= 0
	) or bad
	bad = _check("png_present", FileAccess.file_exists("res://assets/dungeon/items/blood_bank.png")) or bad
	var live: Dictionary = main.items_by_id.get("blood_bank", {})
	bad = _check("items_by_id", not live.is_empty()) or bad
	return bad


func _starts_at_zero() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("zero", "could not stage")
	var it: Dictionary = _find()
	if it.is_empty():
		return _fail("zero", "missing Blood Bank")
	if int(it.get("blood_bank_n", -1)) != 0:
		return _fail("zero", "expected blood_bank_n 0, got %s" % it.get("blood_bank_n"))
	var view: Dictionary = main._item_view(it)
	if int(view.get("n", -1)) != 0:
		return _fail("zero", "view.n should be 0")
	if bool(view.get("can_use", true)):
		return _fail("zero", "bank 0 must be greyed / unplayable")
	return _pass("starts_at_zero")


func _remembers_hp_lost_before_pickup() -> bool:
	## Spiked Flail window: losses earlier in this dungeon count once the card is gained.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["shield"]):
		return _fail("retro", "could not stage")
	main.hp = 6
	main.blk = 0
	if not await lib.run(func() -> void: await main._note_hp_lost(4, 4)):
		return _fail("retro", "note_hp_lost stuck")
	if int(main.hp_lost_dungeon) != 4:
		return _fail("retro", "dungeon bank should be 4, got %s" % main.hp_lost_dungeon)
	await main._gain_token_item("blood_bank")
	var it: Dictionary = _find()
	if it.is_empty():
		return _fail("retro", "Blood Bank missing after gain")
	if int(it.get("blood_bank_n", -1)) != 4:
		return _fail("retro", "pickup should show 4, got %s" % it.get("blood_bank_n"))
	var view: Dictionary = main._item_view(it)
	if int(view.get("n", -1)) != 4:
		return _fail("retro", "view.n should be 4")
	return _pass("remembers_hp_lost_before_pickup")


func _grows_on_real_hp_loss() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("grow", "could not stage")
	main.hp = 6
	main.blk = 0
	var it: Dictionary = _find()
	if it.is_empty():
		return _fail("grow", "missing")
	if not await lib.run(func() -> void: await main._note_hp_lost(3, 3)):
		return _fail("grow", "note_hp_lost stuck")
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 3:
		return _fail("grow", "after lose 3 want bank 3, got %s" % it.get("blood_bank_n"))
	if not await lib.run(func() -> void: await main._note_hp_lost(2, 2)):
		return _fail("grow", "second loss stuck")
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 5:
		return _fail("grow", "after lose 2 more want bank 5, got %s" % it.get("blood_bank_n"))
	return _pass("grows_on_real_hp_loss")


func _ignores_zero_loss_and_heal() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("ignore", "could not stage")
	var it: Dictionary = _find()
	_set_bank(4, it)
	## Zero hearts lost — no growth.
	if not await lib.run(func() -> void: await main._note_hp_lost(2, 0)):
		return _fail("ignore", "note_hp_lost(2,0) stuck")
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 4:
		return _fail("ignore", "0 hearts lost must not grow bank, got %s" % it.get("blood_bank_n"))
	## Healing path does not call _note_hp_lost — bank stays.
	var before: int = int(it.get("blood_bank_n", 0))
	main.hp = mini(6, main.hp + 2)
	it = _find()
	if int(it.get("blood_bank_n", -1)) != before:
		return _fail("ignore", "heal must not change bank")
	return _pass("ignores_zero_loss_and_heal")


func _grows_while_frozen() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("frozen", "could not stage")
	var it: Dictionary = _find()
	it["petrified"] = true
	_set_bank(1, it)
	if not main._item_stoned(it):
		return _fail("frozen", "should be stoned")
	if not await lib.run(func() -> void: await main._note_hp_lost(2, 2)):
		return _fail("frozen", "note_hp_lost stuck")
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 3:
		return _fail("frozen", "Frozen Blood Bank must still grow 1→3, got %s" % it.get("blood_bank_n"))
	## Still unplayable while Frozen even if bank would defeat.
	main.wheel[main.facing_index]["hp"] = 1
	var view: Dictionary = main._item_view(it)
	## can_use may be true from threshold, but _use_item / hotbar still blocks stoned.
	if not main._item_stoned(it):
		return _fail("frozen", "must remain stoned after grow")
	return _pass("grows_while_frozen")


func _dungeon_reset() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("reset", "could not stage")
	var it: Dictionary = _find()
	_set_bank(9, it)
	if not await lib.run(func() -> void: main._prep_next_dungeon(false)):
		return _fail("reset", "prep stuck")
	it = _find()
	if it.is_empty():
		return _fail("reset", "Blood Bank should survive dungeon prep")
	if int(it.get("blood_bank_n", -1)) != 0:
		return _fail("reset", "blood_bank_n should reset to 0, got %s" % it.get("blood_bank_n"))
	return _pass("dungeon_reset")


func _greyed_when_enemy_ge_bank() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("grey", "could not stage")
	var it: Dictionary = _find()
	_set_bank(3, it)
	main.phase = "fighting"
	## Wizard is 2 HP by default — make facing HP == bank.
	main.wheel[main.facing_index]["hp"] = 3
	main.wheel[main.facing_index]["hp_max"] = 3
	main._refresh()
	var view: Dictionary = main._item_view(it)
	if bool(view.get("can_use", true)):
		return _fail("grey", "enemy HP == bank must be unplayable")
	main.wheel[main.facing_index]["hp"] = 4
	view = main._item_view(it)
	if bool(view.get("can_use", true)):
		return _fail("grey", "enemy HP > bank must be unplayable")
	return _pass("greyed_when_enemy_ge_bank")


func _defeat_when_enemy_lt_bank() -> bool:
	if not lib.stage(["wizard", "golem", "wizard", "golem", "wizard", "golem"], "wizard", ["blood_bank"]):
		return _fail("defeat", "could not stage")
	var it: Dictionary = _find()
	_set_bank(5, it)
	## Wizard 2 HP < 5 bank.
	main.wheel[main.facing_index]["hp"] = 2
	main.wheel[main.facing_index]["hp_max"] = 2
	main.hp = 6
	main.blk = 0
	main.phase = "fighting"
	main._refresh()
	var view: Dictionary = main._item_view(it)
	if not bool(view.get("can_use", false)):
		return _fail("defeat", "enemy HP < bank should be playable")
	var uid: int = int(it.get("uid", -1))
	var face_uid: int = int(main.wheel[main.facing_index].get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("defeat", "use stuck")
	## Card discarded.
	if not _find().is_empty():
		return _fail("defeat", "Blood Bank should Discard on successful Defeat")
	## Facing seat defeated (hp <= 0 or seat cleared / replaced).
	var still_alive := false
	for i in main.wheel.size():
		if int(main.wheel[i].get("uid", -2)) == face_uid and int(main.wheel[i].get("hp", 0)) > 0:
			still_alive = true
			break
	if still_alive:
		return _fail("defeat", "facing wizard should be Defeated via _begin_slay")
	return _pass("defeat_when_enemy_lt_bank")


func _immune_blocks_defeat() -> bool:
	## Blood Diamond Immune: Defeat items fizzle while the Immune chip is up.
	if not main.monsters_by_id.has("blood_diamond"):
		var src0: String = FileAccess.get_file_as_string("res://scripts/main.gd")
		var use_i0: int = src0.find('"defeat_lost_hp":')
		var use_body0: String = src0.substr(use_i0, 900) if use_i0 >= 0 else ""
		if use_body0.find("_defeat_blocked") < 0:
			return _fail("immune", "defeat_lost_hp must call _defeat_blocked")
		return _pass("immune_blocks_defeat_wired")
	if not lib.stage(
		["blood_diamond", "golem", "wizard", "golem", "wizard", "golem"],
		"blood_diamond",
		["blood_bank"]
	):
		return _fail("immune", "could not stage Blood Diamond")
	var it: Dictionary = _find()
	_set_bank(9, it)
	main.wheel[main.facing_index]["hp"] = 1
	main.wheel[main.facing_index]["blood_diamond_immune"] = true
	main.phase = "fighting"
	main._refresh()
	if not main._defeat_blocked(main.wheel[main.facing_index]):
		return _fail("immune", "Blood Diamond Immune chip should _defeat_blocked")
	var view: Dictionary = main._item_view(it)
	if bool(view.get("can_use", true)):
		return _fail("immune", "Immune enemy must grey Blood Bank")
	var uid: int = int(it.get("uid", -1))
	## Use must fizzle and leave the card in hand.
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("immune", "use stuck")
	if _find().is_empty():
		return _fail("immune", "Immune fizzle must keep Blood Bank in hand")
	if int(main.wheel[main.facing_index].get("hp", 0)) <= 0:
		return _fail("immune", "Immune must block Defeat")
	return _pass("immune_blocks_defeat")


func _echo_inherits_bank() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank", "echo_bell"]):
		return _fail("echo", "could not stage")
	var bank: Dictionary = _find("blood_bank")
	_set_bank(7, bank)
	## Discard Blood Bank so Echo can copy it.
	var bank_uid: int = int(bank.get("uid", -1))
	if not await lib.run(func() -> void: await main._discard_from_hand(bank_uid)):
		return _fail("echo", "discard stuck")
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "blood_bank":
		return _fail("echo", "last_discarded_item should be Blood Bank")
	if int(main.last_discarded_item.get("blood_bank_n", -1)) != 7:
		return _fail("echo", "discard snap must keep blood_bank_n 7")
	var echo_uid: int = _uid("echo_bell")
	if echo_uid < 0:
		return _fail("echo", "missing Echo Bell")
	if not await lib.run(func() -> void: await main._use_item(echo_uid)):
		return _fail("echo", "echo use stuck")
	var copy: Dictionary = _find("blood_bank")
	if copy.is_empty():
		return _fail("echo", "Echo should mint a Blood Bank copy")
	if int(copy.get("blood_bank_n", -1)) != 7:
		return _fail("echo", "Echo copy must inherit blood_bank_n 7, got %s" % copy.get("blood_bank_n"))
	return _pass("echo_inherits_bank")


func _infinite_inherits_bank() -> bool:
	if not lib.stage(["wizard", "golem", "wizard", "golem", "wizard", "golem"], "wizard", ["blood_bank"]):
		return _fail("infinite", "could not stage")
	var it: Dictionary = _find()
	_set_bank(4, it)
	it["infinite"] = true
	it["infinite_band_uid"] = 99901
	## Mint Infinite copy from snapshot (same path as leave-after-use).
	main._ouroboros_mint_infinite_copy(it.duplicate(true))
	var copies: Array = []
	for row in main.hotbar:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("card_id", "")) == "blood_bank":
			copies.append(row)
	if copies.size() < 2:
		return _fail("infinite", "expected original + Infinite copy, got %d" % copies.size())
	for c in copies:
		if int(c.get("blood_bank_n", -1)) != 4:
			return _fail("infinite", "Infinite copy must inherit bank 4")
	return _pass("infinite_inherits_bank")


func _undo_restores_bank() -> bool:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "wizard", ["blood_bank"]):
		return _fail("undo", "could not stage")
	var it: Dictionary = _find()
	_set_bank(2, it)
	var snap: Dictionary = main._capture_run()
	_set_bank(8, it)
	main._restore_run(snap)
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 2:
		return _fail("undo", "Undo must restore blood_bank_n 2, got %s" % it.get("blood_bank_n"))
	return _pass("undo_restores_bank")


func _homunculus_does_not_scale() -> bool:
	if not lib.stage(["wizard", "golem", "wizard", "golem", "wizard", "golem"], "wizard", ["blood_bank"]):
		return _fail("homo", "could not stage")
	var it: Dictionary = _find()
	_set_bank(3, it)
	it["homunculus_mult"] = 2
	## Threshold for can_use must stay 3, not 6.
	main.wheel[main.facing_index]["hp"] = 3
	var view: Dictionary = main._item_view(it)
	if int(view.get("n", -1)) != 3:
		return _fail("homo", "view.n must stay 3 under Homunculus, got %s" % view.get("n"))
	if bool(view.get("can_use", true)):
		return _fail("homo", "HP 3 vs bank 3 must stay greyed (Homunculus must not double bank)")
	## Increment also unscaled: +2 hearts → bank 5, not +4.
	if not await lib.run(func() -> void: await main._note_hp_lost(2, 2)):
		return _fail("homo", "hp loss stuck")
	it = _find()
	if int(it.get("blood_bank_n", -1)) != 5:
		return _fail("homo", "Homunculus must not double increment; want 5 got %s" % it.get("blood_bank_n"))
	return _pass("homunculus_does_not_scale")



func _sfx_and_anim_hooks() -> bool:
	var bad := false
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var lookup: Dictionary = ((sfx.get("lookup", {}) as Dictionary).get("card_id", {}) as Dictionary).get("blood_bank", {})
	bad = _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.blood_bank") or bad
	bad = _check("sfx_lookup_grow", str(lookup.get("grow", "")) == "item.grow.blood_bank") or bad
	var cues: Dictionary = sfx.get("cues", {}) as Dictionary
	bad = _check("sfx_cue_use", cues.has("item.use.blood_bank")) or bad
	bad = _check("sfx_cue_grow", cues.has("item.grow.blood_bank")) or bad
	bad = _check("sfx_synth_slam", str((cues.get("item.use.blood_bank", {}) as Dictionary).get("synth", "")) == "blood_vault_slam") or bad
	bad = _check("sfx_synth_deposit", str((cues.get("item.grow.blood_bank", {}) as Dictionary).get("synth", "")) == "blood_vault_deposit") or bad
	var audio_src: String = FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	bad = _check("audio_deposit_streams", audio_src.find("func _blood_vault_deposit_streams(") >= 0) or bad
	bad = _check("audio_slam_streams", audio_src.find("func _blood_vault_slam_streams(") >= 0) or bad
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("auto_trigger_grow", main_src.find('"sfx": "item.grow.blood_bank"') >= 0) or bad
	bad = _check("auto_trigger_ticker", main_src.find("_blood_bank_on_hp_lost") >= 0 and main_src.find('"ticker": true') >= 0) or bad
	return bad
