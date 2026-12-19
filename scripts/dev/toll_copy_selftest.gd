extends SceneTree
## Toll from Death Bell: Discard grants one copy at the same countdown.
## Transform snaps that seat back to Toll (no leftover new item).
## Run: godot --headless --path . --script res://scripts/dev/toll_copy_selftest.gd
## Expect TOLL_COPY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var failed := 0


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("TOLL_COPY_FAIL")
		quit(1)
		return
	failed += await _discard_keeps_one()
	failed += await _transform_reverts_seat()
	failed += await _upgrade_reverts_seat()
	if failed != 0:
		print("TOLL_COPY_FAIL")
		quit(1)
		return
	print("TOLL_COPY_OK")
	quit(0)


func _discard_keeps_one() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("discard: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 4
	main.hotbar.append(toll)
	main._refresh()
	var uid: int = int(toll.get("uid", -1))
	await main._discard_from_hand(uid)
	if _count(main, "toll") != 1:
		return _fail("discard: want 1 Toll after toss, have %d" % _count(main, "toll"))
	var left: Dictionary = _find(main, "toll")
	if int(left.get("toll_n", -1)) != 4:
		return _fail("discard: copy should keep countdown 4, have %s" % str(left.get("toll_n", -1)))
	if int(left.get("uid", uid)) == uid:
		return _fail("discard: copy should be a new card")
	print("  ok  discard_keeps_one")
	return 0


func _transform_reverts_seat() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("transform: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 3
	main.hotbar.append(toll)
	main._refresh()
	var uid: int = int(toll.get("uid", -1))
	var before: Dictionary = toll.duplicate(true)
	var fresh: Dictionary = main._make_item("longbow")
	toll.clear()
	for k in fresh.keys():
		toll[k] = fresh[k]
	toll["uid"] = uid
	main._toll_note_transformed(before, toll)
	if _count(main, "toll") != 1:
		return _fail("transform: want 1 Toll, have %d" % _count(main, "toll"))
	if _count(main, "longbow") != 0:
		return _fail("transform: Longbow should not stay")
	var left: Dictionary = _find(main, "toll")
	if int(left.get("uid", -1)) != uid:
		return _fail("transform: same seat uid")
	if int(left.get("toll_n", -1)) != 3:
		return _fail("transform: countdown should stay 3")
	print("  ok  transform_reverts_seat")
	return 0


func _upgrade_reverts_seat() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("upgrade: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 2
	main.hotbar.append(toll)
	main._refresh()
	var uid: int = int(toll.get("uid", -1))
	var before: Dictionary = toll.duplicate(true)
	var fresh: Dictionary = main._make_item("longbow")
	for i in main.hotbar.size():
		if int(main.hotbar[i].get("uid", -1)) == uid:
			main.hotbar[i] = fresh
			break
	main._toll_note_transformed(before, fresh)
	if _count(main, "toll") != 1:
		return _fail("upgrade: want 1 Toll, have %d" % _count(main, "toll"))
	if _count(main, "longbow") != 0:
		return _fail("upgrade: Longbow should snap back to Toll")
	var left: Dictionary = _find(main, "toll")
	if int(left.get("toll_n", -1)) != 2:
		return _fail("upgrade: countdown should stay 2")
	print("  ok  upgrade_reverts_seat")
	return 0


func _count(main: Node, id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			n += 1
	return n


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _fail(why: String) -> int:
	print("  FAIL %s" % why)
	return 1
