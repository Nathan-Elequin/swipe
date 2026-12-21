extends SceneTree
## Toll from Death Bell goes back to how it worked before 2026-12-18:
## Discarding it gets rid of it (no copy comes back), and a Transform leaves the
## new item in its place (it does not snap back to Toll).
## The count shows large: no glyph row, the big live number carries it.
## Run: godot --headless --path . --script res://scripts/dev/toll_no_copy_selftest.gd
## Expect TOLL_NO_COPY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var failed := 0


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("TOLL_NO_COPY_FAIL")
		quit(1)
		return
	failed += await _discard_is_gone()
	failed += await _transform_stays_new()
	failed += await _count_is_big_number()
	if failed != 0:
		print("TOLL_NO_COPY_FAIL")
		quit(1)
		return
	print("TOLL_NO_COPY_OK")
	quit(0)


func _discard_is_gone() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("discard: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 4
	main.hotbar.append(toll)
	main._refresh()
	var uid: int = int(toll.get("uid", -1))
	await main._discard_from_hand(uid)
	if _count(main, "toll") != 0:
		return _fail("discard: want 0 Toll after toss, have %d" % _count(main, "toll"))
	print("  ok  discard_is_gone")
	return 0


func _transform_stays_new() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("transform: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 3
	main.hotbar.append(toll)
	main._refresh()
	var uid: int = int(toll.get("uid", -1))
	## Magicat's morph is a real in-place Transform (same seat, new item).
	main._magicat_morph(toll)
	main._refresh()
	if _count(main, "toll") != 0:
		return _fail("transform: want 0 Toll, have %d" % _count(main, "toll"))
	if _count(main, "marble") != 1:
		return _fail("transform: the new item (Marble) should stay")
	if int(_find(main, "marble").get("uid", -1)) != uid:
		return _fail("transform: same seat uid")
	print("  ok  transform_stays_new")
	return 0


func _count_is_big_number() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		return _fail("count: could not stage")
	var main: Node = lib.main
	var toll: Dictionary = main._make_item("toll")
	toll["toll_n"] = 5
	var view: Dictionary = main._item_view(toll)
	if str(view.get("number", "")) != "5":
		return _fail("count: live number should be 5, have %s" % str(view.get("number", "")))
	if not main._face_rows(toll, view).is_empty():
		return _fail("count: Toll should have no glyph row (big number instead)")
	print("  ok  count_is_big_number")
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
