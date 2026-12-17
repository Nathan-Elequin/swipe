extends SceneTree
## Anchor: Move Petrifies it, which grows +3 Block, once per Spin (a Move while it is
## already Petrified adds nothing); Petrified blocks Use; Spin clears;
## Use cashes stored Block and spends; 0 is greyed; dungeon reset; Spin/Flee do not grow.
## Run: godot --headless --path . --script res://scripts/dev/anchor_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("ANCHOR_SELFTEST_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, await _move_grows_and_petrifies())
	code = maxi(code, await _petrified_blocks_use())
	code = maxi(code, await _spin_clears_then_use_cashes())
	code = maxi(code, await _zero_is_unusable())
	code = maxi(code, await _dungeon_reset_clears_store())
	code = maxi(code, await _spin_and_flee_do_not_grow())
	code = maxi(code, await _monster_petrify_grows_once())
	code = maxi(code, _contracts())
	if code != 0:
		print("ANCHOR_SELFTEST_FAIL")
		quit(code)
		return
	print("ANCHOR_SELFTEST_OK")
	quit(0)


func _open_delve_moves(main: Node) -> void:
	## Arrow Moves only arm in a delve (same as Captain's Wheel every_card setup).
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append(LIB.PLAIN_A)
	main.delve_deck.append(LIB.PLAIN_B)
	main.moves_left = 3
	main._refresh()


func _move_grows_and_petrifies() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("grow: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	main.blk = 0
	var it: Dictionary = _anchor(main)
	if it.is_empty():
		return _fail("grow: Anchor missing")
	if int(it.get("anchor_blk", -1)) != 0:
		return _fail("grow: should start at 0 Block")
	if bool(it.get("petrified", false)):
		return _fail("grow: should not start Petrified")
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("grow: Move Left stuck (%s)" % stuck)
	it = _anchor(main)
	if int(it.get("anchor_blk", 0)) != 3:
		return _fail("grow: Move Left should store 3, got %d" % int(it.get("anchor_blk", 0)))
	if not bool(it.get("petrified", false)):
		return _fail("grow: Move should Petrify")
	stuck = await lib.act(func() -> void: await main._try_move(-1))
	if stuck != "":
		return _fail("grow: Move Right stuck (%s)" % stuck)
	it = _anchor(main)
	if int(it.get("anchor_blk", 0)) != 3:
		return _fail("grow: second Move while Petrified should stay at 3, got %d" % int(it.get("anchor_blk", 0)))
	if not bool(it.get("petrified", false)):
		return _fail("grow: still Petrified after second Move")
	var view: Dictionary = main._item_view(it)
	if int(view.get("n", -1)) != 3:
		return _fail("grow: hotbar number should show 3")
	if not main._item_grants_block(it):
		return _fail("grow: should grant Block for helpers")
	if main._atk_blk_item_value(it) != 3:
		return _fail("grow: _atk_blk_item_value should read 3")
	print("  ok  move_grows_and_petrifies")
	return 0


func _petrified_blocks_use() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("petrify-use: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	main.blk = 0
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("petrify-use: Move stuck (%s)" % stuck)
	var uid: int = lib.uid_of("anchor")
	stuck = await lib.act(func() -> void: await main._use_item(uid))
	if stuck != "":
		return _fail("petrify-use: use stuck (%s)" % stuck)
	if int(main.blk) != 0:
		return _fail("petrify-use: Petrified Use must not grant Block")
	if not _has(main, "anchor"):
		return _fail("petrify-use: should still be in hand")
	var it: Dictionary = _anchor(main)
	if int(it.get("anchor_blk", 0)) != 3:
		return _fail("petrify-use: stored Block must remain")
	print("  ok  petrified_blocks_use")
	return 0


func _spin_clears_then_use_cashes() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("cash: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	main.blk = 1
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("cash: Move stuck (%s)" % stuck)
	## The store adds up across Spins: clear the stone, then Move again.
	stuck = await lib.act(func() -> void: await main._clear_petrify())
	if stuck != "":
		return _fail("cash: first clear stuck (%s)" % stuck)
	stuck = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("cash: second Move stuck (%s)" % stuck)
	var it: Dictionary = _anchor(main)
	if int(it.get("anchor_blk", 0)) != 6 or not bool(it.get("petrified", false)):
		return _fail("cash: setup should be 6 + Petrified")
	## Spin landing clears Petrify via existing _clear_petrify.
	stuck = await lib.act(func() -> void: await main._clear_petrify())
	if stuck != "":
		return _fail("cash: clear petrify stuck (%s)" % stuck)
	it = _anchor(main)
	if bool(it.get("petrified", false)):
		return _fail("cash: Spin clear should lift Petrify")
	if int(it.get("anchor_blk", 0)) != 6:
		return _fail("cash: clear must keep stored Block")
	var uid: int = lib.uid_of("anchor")
	stuck = await lib.act(func() -> void: await main._use_item(uid))
	if stuck != "":
		return _fail("cash: Use stuck (%s)" % stuck)
	if int(main.blk) != 7:
		return _fail("cash: Use should grant stored 6 (1+6=7), got %d" % int(main.blk))
	if _has(main, "anchor"):
		return _fail("cash: Use should spend / discard Anchor")
	print("  ok  spin_clears_then_use_cashes")
	return 0


func _zero_is_unusable() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("zero: could not stage")
	var main: Node = lib.main
	main.blk = 0
	main._refresh()
	var it: Dictionary = _anchor(main)
	var view: Dictionary = main._item_view(it)
	if bool(view.get("can_use", true)):
		return _fail("zero: can_use must be false at 0")
	if int(view.get("n", -1)) != 0:
		return _fail("zero: number should show 0")
	var uid: int = lib.uid_of("anchor")
	var stuck: String = await lib.act(func() -> void: await main._use_item(uid))
	if stuck != "":
		return _fail("zero: Use stuck (%s)" % stuck)
	if int(main.blk) != 0:
		return _fail("zero: Use at 0 must not grant Block")
	if not _has(main, "anchor"):
		return _fail("zero: should stay in hand")
	print("  ok  zero_is_unusable")
	return 0


func _dungeon_reset_clears_store() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("reset: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("reset: Move stuck (%s)" % stuck)
	stuck = await lib.act(func() -> void: await main._clear_petrify())
	if stuck != "":
		return _fail("reset: clear stuck (%s)" % stuck)
	var it: Dictionary = _anchor(main)
	if int(it.get("anchor_blk", 0)) != 3:
		return _fail("reset: setup store should be 3")
	main._prep_next_dungeon(false)
	it = _anchor(main)
	if it.is_empty():
		return _fail("reset: Anchor should remain in hand across dungeon prep")
	if int(it.get("anchor_blk", -1)) != 0:
		return _fail("reset: _prep_next_dungeon should zero anchor_blk")
	print("  ok  dungeon_reset_clears_store")
	return 0


func _spin_and_flee_do_not_grow() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor"]):
		return _fail("nonmove: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	## Direct Spin clear path (no _shift_facing) must not grow Anchor.
	var stuck: String = await lib.act(func() -> void: await main._clear_petrify())
	if stuck != "":
		return _fail("nonmove: clear stuck (%s)" % stuck)
	var it: Dictionary = _anchor(main)
	if int(it.get("anchor_blk", -1)) != 0:
		return _fail("nonmove: Spin/_clear_petrify must not grow Anchor")
	## Flee spin path also must not call _shift_facing / Anchor growth.
	var before: int = int(it.get("anchor_blk", 0))
	if main.has_method("_flee_spin"):
		## May fail to leave seats; growth still must not happen.
		await lib.act(func() -> void: await main._flee_spin(false))
		it = _anchor(main)
		if not it.is_empty() and int(it.get("anchor_blk", 0)) != before:
			return _fail("nonmove: Flee must not grow Anchor")
	print("  ok  spin_and_flee_do_not_grow")
	return 0


## A monster turning it to stone counts too: Basilisk Petrifies the other Gazed items.
func _monster_petrify_grows_once() -> int:
	for already in [false, true]:
		if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["anchor", "shield"]):
			return _fail("gaze: could not stage")
		var main: Node = lib.main
		_open_delve_moves(main)
		var stuck := ""
		if already:
			stuck = await lib.act(func() -> void: await main._try_move(1))
			if stuck != "":
				return _fail("gaze: Move stuck (%s)" % stuck)
		var used: Dictionary = {}
		for it in main.hotbar:
			it["gaze_ids"] = [77]
			if str(it.get("card_id", "")) == "shield":
				used = it
		stuck = await lib.act(func() -> void: await main._basilisk_on_gazed_use(used))
		if stuck != "":
			return _fail("gaze: Petrify stuck (%s)" % stuck)
		var a: Dictionary = _anchor(main)
		if not bool(a.get("petrified", false)):
			return _fail("gaze: Anchor should be Petrified")
		if int(a.get("anchor_blk", 0)) != 3:
			return _fail("gaze: should store 3 (already stone: %s), got %d" % [already, int(a.get("anchor_blk", 0))])
	print("  ok  monster_petrify_grows_once")
	return 0


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('func _anchor_on_move_step') < 0:
		print("  FAIL contract: missing _anchor_on_move_step")
		failed = 1
	if src.find("await _anchor_on_move_step()") < 0:
		print("  FAIL contract: _shift_facing must call _anchor_on_move_step")
		failed = 1
	if src.find('"anchor": {"kind": "anchor"}') < 0:
		print("  FAIL contract: ITEM_OPS anchor")
		failed = 1
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var found := false
	for row in cat.get("items", []):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == "anchor":
			found = true
			var ops: Dictionary = row.get("ops", {})
			if str(ops.get("kind", "")) != "anchor":
				print("  FAIL contract: catalog ops.kind")
				failed = 1
			if int(row.get("pool", -1)) != 3 or int(row.get("tier", -1)) != 2:
				print("  FAIL contract: pool/tier")
				failed = 1
			if str(row.get("ability", "")) != "When you Move, Petrify this. When this is Petrified, it Gains +3 Block.":
				print("  FAIL contract: ability text")
				failed = 1
			break
	if not found:
		print("  FAIL contract: catalog missing anchor")
		failed = 1
	if failed == 0:
		print("  ok  contracts")
	return failed


func _anchor(main: Node) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "anchor":
			return it
	return {}


func _has(main: Node, id: String) -> bool:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return true
	return false


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1
