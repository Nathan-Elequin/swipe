extends SceneTree
## Wastebasket discard UX: toggle picks (click + keyboard), live Block preview,
## Take confirm via `_on_done`, exact Block total, no leaked discard FX nodes.
## Run: godot --headless --path . --script res://scripts/dev/wastebasket_ux_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "WASTEBASKET_UX_OK"
const FAIL_MARK := "WASTEBASKET_UX_FAIL"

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
	failed += await _case_toggle_preview_and_confirm()
	failed += await _case_keyboard_toggle()
	failed += await _case_empty_confirm_errors()
	if failed != 0:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _contracts() -> int:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var card_src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	var arc_src := FileAccess.get_file_as_string("res://scripts/ui/take_arc.gd")
	var juice_src := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	var n := 0
	n += _want("waste_selected_api", card_src.find("func set_waste_selected") >= 0)
	n += _want("waste_preview_api", arc_src.find("func set_block_preview") >= 0)
	n += _want("waste_fly_fx", juice_src.find("func waste_discard_to_block") >= 0)
	n += _want("waste_preview_gain", main_src.find("func _waste_preview_gain") >= 0)
	n += _want("waste_hub_cue", main_src.find("click/key again to unselect") >= 0)
	n += _want("finish_captures_centers", main_src.find("fly_from") >= 0 and main_src.find("waste_discard_to_block") >= 0)
	return n


func _case_toggle_preview_and_confirm() -> int:
	var main: Node = lib.main
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "longbow", "dagger", "wastebasket"]):
		return _fail("toggle: could not stage")
	main.hp = 6
	main.blk = 0
	main._refresh()
	var basket: int = _uid(main, "wastebasket")
	var shield: int = _uid(main, "shield")
	var bow: int = _uid(main, "longbow")
	if basket < 0 or shield < 0 or bow < 0:
		return _fail("toggle: missing cards")
	if not await lib.run(func() -> void: await main._use_item(basket)):
		return _fail("toggle: Wastebasket open stuck")
	if main.pending_waste.is_empty():
		return _fail("toggle: pick mode did not open")
	## 0 picks → no ghost / preview / Take enabled.
	if main._waste_preview_gain() != 0 or main._ghost_blk >= 0:
		return _fail("toggle: 0 picks should clear preview")
	if main.take_arc != null and int(main.take_arc.block_preview_gain) != 0:
		return _fail("toggle: take_arc preview should be 0 at start")
	if main.take_arc != null and not main.take_arc.disabled:
		return _fail("toggle: Take should be disabled with 0 picks")
	## 0 → 1
	await main._waste_pick(shield)
	main._refresh()
	await process_frame
	if not _picked(main, shield):
		return _fail("toggle: shield should be selected")
	if not _card_waste_selected(main, shield):
		return _fail("toggle: shield card missing waste_selected chrome")
	var gain1: int = main._waste_preview_gain()
	if gain1 != 3 and gain1 != 6:
		return _fail("toggle: 1 pick preview expected 3 or 6 (Twins), got %d" % gain1)
	if main._ghost_blk != main.blk + gain1:
		return _fail("toggle: _ghost_blk mismatch after 1 pick")
	if main.take_arc != null and int(main.take_arc.block_preview_gain) != gain1:
		return _fail("toggle: take_arc preview mismatch after 1 pick")
	if main.take_arc != null and main.take_arc.disabled:
		return _fail("toggle: Take should enable with ≥1 pick")
	## 1 → 2
	await main._waste_pick(bow)
	main._refresh()
	await process_frame
	var gain2: int = main._waste_preview_gain()
	if gain2 != gain1 * 2:
		return _fail("toggle: 2 picks should double 1-pick gain (%d → %d)" % [gain1, gain2])
	if main.take_arc != null and int(main.take_arc.block_preview_gain) != gain2:
		return _fail("toggle: take_arc preview mismatch after 2 picks")
	## 2 → 1 (unselect)
	await main._waste_pick(bow)
	main._refresh()
	await process_frame
	if _picked(main, bow):
		return _fail("toggle: bow should unselect")
	if main._waste_preview_gain() != gain1:
		return _fail("toggle: after unselect preview should return to 1-pick gain")
	## 1 → 0
	await main._waste_pick(shield)
	main._refresh()
	await process_frame
	if main._waste_preview_gain() != 0 or main._ghost_blk >= 0:
		return _fail("toggle: 0 picks again should clear preview")
	if main.take_arc != null and not main.take_arc.disabled:
		return _fail("toggle: Take should disable again at 0 picks")
	## Re-select two and confirm via `_on_done` (Take).
	await main._waste_pick(shield)
	await main._waste_pick(bow)
	main._refresh()
	await process_frame
	var expect_blk: int = main.blk + main._waste_preview_gain()
	if not await lib.run(func() -> void: await main._on_done()):
		return _fail("toggle: _on_done / finish_waste stuck")
	if not main.pending_waste.is_empty():
		return _fail("toggle: pending_waste should clear after confirm")
	if main.blk != expect_blk:
		return _fail("toggle: Block should be %d after confirm, got %d" % [expect_blk, main.blk])
	if _count_id(main, "shield") != 0 or _count_id(main, "longbow") != 0:
		return _fail("toggle: picked items should be discarded")
	if _count_id(main, "dagger") != 1:
		return _fail("toggle: unpicked dagger should remain")
	if main.take_arc != null and int(main.take_arc.block_preview_gain) != 0:
		return _fail("toggle: preview should clear after confirm")
	if _waste_fx_leaked(main):
		return _fail("toggle: leftover WasteDiscardToBlockFx nodes")
	print("  ok  toggle_preview_and_confirm")
	return 0


func _case_keyboard_toggle() -> int:
	var main: Node = lib.main
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "healing_potion", "wastebasket"]):
		return _fail("keys: could not stage")
	main.hp = 6
	main.blk = 1
	main._refresh()
	var basket: int = _uid(main, "wastebasket")
	var shield: int = _uid(main, "shield")
	if not await lib.run(func() -> void: await main._use_item(basket)):
		return _fail("keys: Wastebasket open stuck")
	## Keyboard path is the same as a click: key_use_item → _use_item → _waste_pick.
	main.key_use_item(shield)
	await process_frame
	await process_frame
	if not _picked(main, shield):
		return _fail("keys: key_use_item should select shield")
	main.key_use_item(shield)
	await process_frame
	await process_frame
	if _picked(main, shield):
		return _fail("keys: key_use_item again should unselect")
	## Select then confirm with Take key path (`_on_done`).
	main.key_use_item(shield)
	await process_frame
	if not await lib.run(func() -> void: await main._on_done()):
		return _fail("keys: Take confirm stuck")
	if not main.pending_waste.is_empty():
		return _fail("keys: pending_waste should clear")
	if _count_id(main, "shield") != 0:
		return _fail("keys: shield should be discarded")
	if _waste_fx_leaked(main):
		return _fail("keys: leftover WasteDiscardToBlockFx nodes")
	print("  ok  keyboard_toggle")
	return 0


func _case_empty_confirm_errors() -> int:
	var main: Node = lib.main
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield", "wastebasket"]):
		return _fail("empty: could not stage")
	main.hp = 6
	main.blk = 0
	main._refresh()
	var basket: int = _uid(main, "wastebasket")
	if not await lib.run(func() -> void: await main._use_item(basket)):
		return _fail("empty: Wastebasket open stuck")
	var blk_before: int = main.blk
	if not await lib.run(func() -> void: await main._finish_waste()):
		return _fail("empty: finish with 0 picks stuck")
	if main.pending_waste.is_empty():
		return _fail("empty: 0-pick confirm should keep pick mode open")
	if main.blk != blk_before:
		return _fail("empty: 0-pick confirm must not grant Block")
	print("  ok  empty_confirm_errors")
	return 0


func _picked(main: Node, uid: int) -> bool:
	if main.pending_waste.is_empty():
		return false
	for p in main.pending_waste.get("picks", []):
		if int(p) == uid:
			return true
	return false


func _card_waste_selected(main: Node, uid: int) -> bool:
	var card: Control = main._hotbar_card_by_uid(uid)
	if card == null:
		return false
	if card.has_method("is_waste_selected"):
		return bool(card.is_waste_selected())
	return bool(card.get("_waste_selected"))


func _waste_fx_leaked(main: Node) -> bool:
	for child in main.get_children():
		if child != null and child.has_meta("waste_discard_fx"):
			return true
		if child != null and str(child.name).begins_with("WasteDiscardToBlockFx"):
			return true
	return false


func _count_id(main: Node, card_id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			n += 1
	return n


func _uid(main: Node, card_id: String) -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			return int(it.get("uid", -1))
	return -1


func _want(name: String, ok: bool) -> int:
	if ok:
		print("  ok  contract %s" % name)
		return 0
	print("FAIL contract %s" % name)
	return 1


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1
