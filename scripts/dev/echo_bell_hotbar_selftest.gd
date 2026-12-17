extends SceneTree
## Echo Bell idle hotbar shows the last discarded item's sprite, not its effect glyphs.
## Run: godot --headless --path . --script res://scripts/dev/echo_bell_hotbar_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("ECHO_BELL_HOTBAR_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, await _copied_sprite_not_glyphs())
	code = maxi(code, await _shift_explainer_is_copied_effect())
	if code != 0:
		print("ECHO_BELL_HOTBAR_FAIL")
		quit(code)
		return
	print("ECHO_BELL_HOTBAR_OK")
	quit(0)


func _copied_sprite_not_glyphs() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["echo_bell"]):
		return _fail("stage: could not seat Echo Bell")
	var main: Node = lib.main
	var arrow: Dictionary = main._make_item("arrow_head")
	main._remember_discard(arrow)
	main._refresh()
	var bell: Dictionary = _find(main, "echo_bell")
	if bell.is_empty():
		return _fail("seat: Echo Bell missing")
	var face: Dictionary = main._echo_copied_item(bell)
	if str(face.get("card_id", "")) != "arrow_head":
		return _fail("face: want Arrowhead, got %s" % str(face.get("card_id", "")))
	var rows: Array = main._face_rows(bell, main._item_view(bell))
	if not rows.is_empty():
		return _fail("glyphs: idle Echo Bell must not show Arrowhead's 6 / −2, got %s" % str(rows))
	var view: Dictionary = main._item_view(bell)
	if str(view.get("number", "x")) != "":
		return _fail("number: idle Echo Bell must not show a live digit, got %s" % str(view.get("number", "")))
	print("  ok  copied_sprite_not_glyphs")
	return 0


func _shift_explainer_is_copied_effect() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["echo_bell"]):
		return _fail("inspect: could not stage")
	var main: Node = lib.main
	main._remember_discard(main._make_item("arrow_head"))
	main._refresh()
	var bell: Dictionary = _find(main, "echo_bell")
	var rule: Dictionary = main._item_rule(bell)
	if str(rule.get("title", "")).find("Arrow") < 0:
		return _fail("title: hover should name Arrowhead, got %s" % str(rule.get("title", "")))
	var body: String = str(rule.get("body", ""))
	if body.find("6") >= 0 and body.to_lower().find("copy") < 0:
		return _fail("body: hover must not be Arrowhead's 6 damage line, got %s" % body)
	var eq: String = str(rule.get("equation", "")).to_lower()
	if eq.find("attack") < 0 or (eq.find("6") < 0 and eq.find("lose") < 0):
		return _fail("shift: equation should be Arrowhead's effect, got %s" % str(rule.get("equation", "")))
	print("  ok  shift_explainer_is_copied_effect")
	return 0


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1
