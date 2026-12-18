extends SceneTree
## Wastebasket multi-discard: remaining Keep cards stay; Rust thrown away in
## the same use does not spawn more Rust from that Block; Undo restores the
## pre-Wastebasket hand (Rust count included).
## Run: godot --headless --path . --script res://scripts/dev/wastebasket_rust_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "WASTEBASKET_RUST_OK"
const FAIL_MARK := "WASTEBASKET_RUST_FAIL"

var lib
var failed := 0


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL boot")
		print(FAIL_MARK)
		quit(1)
		return
	failed += _contracts()
	failed += await _case_pain_mail_two_rust_undo()
	failed += await _case_two_discards_keep_third()
	if failed != 0:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _contracts() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var n := 0
	n += _want("skip_uids", src.find("var _rust_skip_uids") >= 0)
	n += _want("finish_token", src.find("func _finish_waste") >= 0 and src.find("_undo_stale(token)") >= 0)
	n += _want("rebuild_after_discard", src.find("func _rebuild_hotbar_after_waste_discard") >= 0)
	n += _want("capture_rust_queue", src.find('"rust_spawn_queue": _rust_spawn_queue') >= 0)
	n += _want("restore_rust_queue", src.find("_rust_spawn_queue = int(snap.get(\"rust_spawn_queue\"") >= 0)
	return n


func _case_pain_mail_two_rust_undo() -> int:
	var main: Node = lib.main
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["rust", "pain_mail", "wastebasket", "shield"]):
		return _fail("rust: could not stage")
	main.hp = 6
	main.blk = 0
	main._refresh()
	var pain: int = _uid(main, "pain_mail")
	if pain < 0:
		return _fail("rust: missing Pain Mail")
	if not await lib.run(func() -> void: await main._use_item(pain)):
		return _fail("rust: Pain Mail use stuck")
	if _count_id(main, "rust") != 2:
		return _fail("rust: Pain Mail should spawn a second Rust, have %d" % _count_id(main, "rust"))
	var basket: int = _uid(main, "wastebasket")
	if basket < 0:
		return _fail("rust: missing Wastebasket")
	if not await lib.run(func() -> void: await main._use_item(basket)):
		return _fail("rust: Wastebasket open stuck")
	if main.pending_waste.is_empty():
		return _fail("rust: Wastebasket did not open pick mode")
	var rust_uids: Array = _uids_of(main, "rust")
	if rust_uids.size() < 2:
		return _fail("rust: need two Rust copies to pick")
	await main._waste_pick(int(rust_uids[0]))
	await main._waste_pick(int(rust_uids[1]))
	if not await lib.run(func() -> void: await main._finish_waste()):
		return _fail("rust: finish_waste stuck")
	if _count_id(main, "rust") != 0:
		return _fail("rust: both Rust copies should be gone, have %d" % _count_id(main, "rust"))
	if _count_id(main, "wastebasket") != 0:
		return _fail("rust: Wastebasket should discard itself")
	var mail: Dictionary = _find(main, "pain_mail")
	if mail.is_empty():
		return _fail("rust: Pain Mail should still be in hand")
	if not bool(mail.get("spent", false)):
		return _fail("rust: Pain Mail should still be spent")
	if _count_id(main, "shield") != 1:
		return _fail("rust: Shield should still be in hand")
	if int(main._rust_spawn_queue) != 0:
		return _fail("rust: spawn queue should be empty after resolve, have %d" % int(main._rust_spawn_queue))
	if not _hotbar_nodes_match(main):
		return _fail("rust: hotbar nodes do not match remaining items after discard")
	main._on_undo()
	await process_frame
	await process_frame
	await main._flush_rust_from_block()
	if _count_id(main, "rust") != 2:
		return _fail("undo: should restore two Rust, have %d" % _count_id(main, "rust"))
	if _count_id(main, "wastebasket") != 1:
		return _fail("undo: should restore Wastebasket")
	mail = _find(main, "pain_mail")
	if mail.is_empty() or not bool(mail.get("spent", false)):
		return _fail("undo: Pain Mail should still be spent in the restored hand")
	print("  ok  pain_mail_two_rust_undo")
	return 0


func _case_two_discards_keep_third() -> int:
	var main: Node = lib.main
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "longbow", "dagger", "wastebasket"]):
		return _fail("keep: could not stage")
	main.hp = 6
	main.blk = 0
	main._refresh()
	var basket: int = _uid(main, "wastebasket")
	if not await lib.run(func() -> void: await main._use_item(basket)):
		return _fail("keep: Wastebasket open stuck")
	var shield: int = _uid(main, "shield")
	var bow: int = _uid(main, "longbow")
	await main._waste_pick(shield)
	await main._waste_pick(bow)
	if not await lib.run(func() -> void: await main._finish_waste()):
		return _fail("keep: finish_waste stuck")
	if _count_id(main, "shield") != 0 or _count_id(main, "longbow") != 0:
		return _fail("keep: picked cards should be gone")
	if _count_id(main, "dagger") != 1:
		return _fail("keep: Dagger should remain")
	if _count_id(main, "wastebasket") != 0:
		return _fail("keep: Wastebasket should discard itself")
	if not _hotbar_nodes_match(main):
		return _fail("keep: hotbar nodes do not match remaining items")
	var leftover: Dictionary = _find(main, "dagger")
	if leftover.is_empty():
		return _fail("keep: missing leftover item")
	if bool(leftover.get("spent", false)):
		return _fail("keep: leftover item should still be unspent")
	print("  ok  two_discards_keep_third")
	return 0


func _hotbar_nodes_match(main: Node) -> bool:
	if main.hotbar_box == null:
		return true
	var live := 0
	for c in main.hotbar_box.get_children():
		if c.has_method("set_live"):
			live += 1
	return live == main.hotbar.size()


func _count_id(main: Node, card_id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			n += 1
	return n


func _uids_of(main: Node, card_id: String) -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			out.append(int(it.get("uid", -1)))
	return out


func _uid(main: Node, card_id: String) -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			return int(it.get("uid", -1))
	return -1


func _find(main: Node, card_id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			return it
	return {}


func _want(name: String, ok: bool) -> int:
	if ok:
		return 0
	print("FAIL contract ", name)
	return 1


func _fail(why: String) -> int:
	print("FAIL ", why)
	return 1
