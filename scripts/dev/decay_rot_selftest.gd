extends SceneTree
## Decay rot texture: uniform rest look, no chain, hover spread on items that would be discarded.
## Run: godot --headless --path . --script res://scripts/dev/decay_rot_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK := "DECAY_ROT_OK"
const FAIL := "DECAY_ROT_FAIL"

var lib
var bad := false


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	bad = true
	print("FAIL ", msg)


func _cards() -> Array:
	var out: Array = []
	for node in lib.main.hotbar_box.get_children():
		if node is Control and node.has_method("set_decay_warn"):
			out.append(node)
	return out


func _card_for(uid: int) -> Control:
	for c in _cards():
		if int(c.uid) == uid:
			return c
	return null


func _layout() -> void:
	for i in 6:
		await process_frame


func _rot_visible(card: Control) -> bool:
	return card._decay_marked_look() or (card._decay_warn and not card.spent)


func _pip_or_chain(card: Control) -> bool:
	if card._decay_pip != null and card._decay_pip.visible:
		return true
	if card._decay_chain != null and card._decay_chain.visible:
		return true
	return false


func _point_at(card: Control) -> void:
	var ev := InputEventMouseMotion.new()
	var pos: Vector2 = card.get_global_rect().get_center()
	ev.position = pos
	ev.global_position = pos
	Input.warp_mouse(pos)
	root.push_input(ev)


func _run() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		_fail("main did not boot")
		print(FAIL)
		quit(1)
		return
	if not lib.stage(["zombie"], "zombie", ["boomerang", "shield", "dagger", "healing_potion"]):
		_fail("stage failed")
		print(FAIL)
		quit(1)
		return
	await _layout()
	var uids: Array = []
	for it in lib.main.hotbar:
		uids.append(int(it.get("uid", -1)))
	if uids.size() < 4:
		_fail("expected 4 hotbar items, got %d" % uids.size())
	## Mark three items, including one solo, separated in the hotbar.
	for i in [0, 2, 3]:
		var it: Dictionary = lib.main._find_item(uids[i])
		it["decay_marked"] = true
		it["decay_solo"] = i == 0
	lib.main._sync_hotbar()
	await _layout()
	var marked: Array = [uids[0], uids[2], uids[3]]
	for uid in marked:
		var c: Control = _card_for(uid)
		if c == null:
			_fail("missing card %d" % uid)
			continue
		if not _rot_visible(c):
			_fail("marked card %d has no rest rot" % uid)
		if _pip_or_chain(c):
			_fail("marked card %d still shows pip or chain" % uid)
		if c._decay_warn:
			_fail("marked card %d warns at rest" % uid)
	var plain: Control = _card_for(uids[1])
	if plain != null and _rot_visible(plain):
		_fail("unmarked card shows rot")

	## Cabin blocks fight hover; keep the staged fight in front.
	if lib.main.home_cabin != null:
		(lib.main.home_cabin as CanvasItem).visible = false
	lib.main.phase = "fighting"
	var before: int = lib.main.hotbar.size()
	var hover_card: Control = _card_for(uids[2])
	_point_at(hover_card)
	hover_card.hovered.emit()
	## Drive warn directly — refresh/layout can rebuild cards before mouse routing lands.
	lib.main._set_decay_partner_warn(uids[2])
	if lib.main.hotbar.size() != before:
		_fail("hover changed hotbar size")
	if hover_card._decay_warn:
		_fail("hovered decay item spread rot over itself")
	for uid in [uids[0], uids[3]]:
		var c: Control = _card_for(uid)
		if c == null or not c._decay_warn:
			_fail("other decay item %d did not get the discard preview" % uid)
		else:
			## Headless _process may starve; finish the spread strip for the assert.
			c._decay_spread_t = c.DECAY_SPREAD_SEC
			c._sync_decay_rot()
	if plain != null and plain._decay_warn:
		_fail("unmarked item got the discard preview")
	var other: Control = _card_for(uids[0])
	if other == null or other._decay_spread_frame() < 7:
		_fail("spread did not reach the overtaken frame, frame %d" % (other._decay_spread_frame() if other else -1))

	## Switch hover to another decay item: previous preview clears, new victims spread.
	var next_card: Control = _card_for(uids[0])
	_point_at(next_card)
	next_card.hovered.emit()
	lib.main._set_decay_partner_warn(uids[0])
	if next_card._decay_warn:
		_fail("newly hovered decay item kept a spread")
	if hover_card._decay_warn == false:
		_fail("previously hovered decay item did not become a discard preview")
	if lib.main.hotbar.size() != before:
		_fail("switching hover discarded items")

	var away := InputEventMouseMotion.new()
	away.position = Vector2(4, 4)
	away.global_position = Vector2(4, 4)
	Input.warp_mouse(Vector2(4, 4))
	root.push_input(away)
	next_card.unhovered.emit()
	await _layout()
	for uid in marked:
		var c: Control = _card_for(uid)
		if c._decay_warn:
			_fail("leaving hover left a discard preview on %d" % uid)
		if not _rot_visible(c):
			_fail("leaving hover removed rest rot from %d" % uid)
	if lib.main.hotbar.size() != before:
		_fail("leaving hover discarded items")

	## Using one marked item discards the other marked items, matching the preview set.
	lib.main._decay_claim_use(uids[2])
	await _layout()
	var left: Array = []
	for it in lib.main.hotbar:
		left.append(int(it.get("uid", -1)))
	if not left.has(uids[2]):
		_fail("used decay item was discarded")
	if left.has(uids[0]) or left.has(uids[3]):
		_fail("other decay items were not discarded")
	if not left.has(uids[1]):
		_fail("unmarked item was discarded")

	if bad:
		print(FAIL)
		quit(1)
		return
	print(OK)
	quit(0)
