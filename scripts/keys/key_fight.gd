extends RefCounted
## The fight's fixed keys. Reads `main.gd`'s state and answers "what can be pressed now".
## Nothing here changes the rules: every key ends in the same function a click ends in.

const BINDS := preload("res://scripts/keys/key_binds.gd")

const ROW := 5
const PHASES := ["ready", "fighting", "spinning", "slaying", "draft"]

var main


func _init(p_main) -> void:
	main = p_main


func on_board() -> bool:
	return main.phase in PHASES and not main._cabin_up() and not main._unlock_screen \
			and main.wheel_view != null and main.wheel_view.is_visible_in_tree()


## True when `top` (what a click on the board would reach) belongs to the fight itself,
## so no card, menu or map is lying over it.
func owns(top: Control) -> bool:
	if top == null or top == main:
		return true
	for n in [main.play_field, main.hotbar_wrap, main.hotbar_overflow, main.move_box, main.mode_choice_layer, main.delve_draft_ui, main.tut, main.btn_wrap, main.fly_tip]:
		if n != null and is_instance_valid(n) and (n == top or n.is_ancestor_of(top)):
			return true
	return false


## Names the question on screen. Keys pause for a moment whenever this changes.
func question() -> String:
	if _drafting():
		return "draft"
	if main._delve_loot_wait:
		return "toss"
	if main._mode_choice_open():
		return "mode"
	for k in ["pending_mark", "pending_feed", "pending_waste", "pending_homunculus", "pending_chaos", "pending_nebula", "pending_choice"]:
		if not main.get(k).is_empty():
			return k
	return ""


func _drafting() -> bool:
	return main.delve_draft_ui != null and main.delve_draft_ui.visible


func hand_open() -> bool:
	if _drafting():
		return false
	return main._hotbar_click_ok(true)


func _cards(box) -> Array:
	var out: Array = []
	if box != null:
		for c in box.get_children():
			if c is Control and not c.is_queued_for_deletion() and not c.has_meta("tossing"):
				out.append(c)
	return out


## Cards in hand, seat by seat. An empty seat is null.
func seats() -> Array:
	var out: Array = []
	for c in _cards(main.hotbar_box):
		out.append(c if main._control_uid(c) >= 0 else null)
	return out


## The tutorial lays every item in one line. Then the numbers just carry on past 5.
func one_row() -> bool:
	return main.hotbar_box.columns > ROW


func seat_key(i: int, one: bool) -> String:
	if i < ROW:
		return str(i + 1)
	return str(i + 1) if one else "S" + str(i % ROW + 1)


## Every key that works now: {key, node, act, live, tag}. `live` false shows a dimmed label.
func targets() -> Array:
	var out: Array = []
	var q := question()
	if q == "draft":
		var i := 0
		for c in main.delve_draft_ui.draft_cards():
			## The gold line between the two cards is not a choice.
			if c is Control and c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				i += 1
				out.append({"key": str(i), "node": c, "act": Callable(), "live": true, "tag": "pick"})
		var rr: Button = main.delve_draft_ui._reroll
		if rr != null and rr.is_visible_in_tree() and not rr.disabled:
			out.append({"key": "R", "node": rr, "act": Callable(), "live": true, "tag": "do"})
		return out
	if q == "mode":
		var panels: Array = main.mode_choice_layer._target_panels
		for i in panels.size():
			if is_instance_valid(panels[i]) and main.mode_choice_layer.visible:
				out.append({"key": str(i + 1), "node": panels[i], "act": main.mode_choice_layer._pick_index.bind(i), "live": true, "tag": "pick"})
		return out
	if q == "pending_mark":
		var k := 0
		for i in _mark_order():
			k += 1
			out.append({"key": str(k), "node": main.wheel_view, "seat": i, "act": main._on_slice_clicked.bind(i), "live": true, "tag": "pick"})
		return out
	var s := seats()
	var one := one_row()
	for i in mini(s.size(), ROW * 2):
		if s[i] == null:
			continue
		var uid: int = main._control_uid(s[i])
		out.append({"key": seat_key(i, one), "node": s[i], "act": main.key_use_item.bind(uid),
				"live": hand_open(), "tag": "item", "row": 0 if one else int(i / float(ROW))})
	var w: int = s.size() if one else ROW
	for c in _cards(main.hotbar_overflow):
		if main._control_uid(c) >= 0:
			w += 1
			out.append({"key": str(w), "node": c, "act": main.key_use_item.bind(main._control_uid(c)), "live": true, "tag": "item", "row": 0})
	## Space is the one "go on" key: it Spins, then takes the hit (Nathan, 2026-12-16).
	## Each of these keys can be changed in Settings (scripts/keys/key_binds.gd).
	var go = space_node()
	if go != null:
		_button(out, "spin", go, main._on_hub_spin_pressed if go == main.btn_spin else main._on_done)
	_button(out, "move_left", main.btn_move_left, main._on_move_left)
	_button(out, "move_right", main.btn_move_right, main._on_move_right)
	_button(out, "undo", main.btn_undo, main._on_undo)
	_button(out, "redo", main.btn_redo, main._on_redo)
	return out


## What Space would press right now, or null.
func space_node():
	for b in [main.btn_spin, main.take_arc]:
		if b != null and b.is_visible_in_tree() and not b.disabled and b.modulate.a > 0.08:
			return b
	return null


func _button(out: Array, action: String, b, act: Callable) -> void:
	if b != null and b.is_visible_in_tree() and not b.disabled and b.modulate.a > 0.08:
		out.append({"key": BINDS.key(action), "bind": action, "node": b, "act": act, "live": true, "tag": "do"})


## Legal seats, left to right over the top of the wheel, so with two neighbours 1 is the left.
func _mark_order() -> Array:
	var out: Array = []
	for i in main.wheel.size():
		if main._can_mark(i, str(main.pending_mark.get("kind", ""))):
			out.append(i)
	var mid: Vector2 = main.wheel_view.hub_center_global()
	out.sort_custom(func(a: int, b: int) -> bool:
		return _turn(a, mid) < _turn(b, mid))
	return out


func _turn(i: int, mid: Vector2) -> float:
	return fposmod((main.wheel_view.slice_portrait_global(i) - mid).angle() - PI * 0.5, TAU)


## The cards of a loot or item-option choice, for Tab to step through.
func picks() -> Array:
	var out: Array = []
	for t in targets():
		var p := {"node": t.node, "group": 0, "act": t.act}
		## A mark choice is a seat on the wheel: keep which one, so the cursor can find it.
		if t.has("seat"):
			p["seat"] = t.seat
		out.append(p)
	return out


## What the wheel has to read, going round from the monster you face, then the top of the deck.
func monsters() -> Array:
	var out: Array = []
	var n: int = main.wheel.size()
	for k in n:
		var i: int = (maxi(main.facing_index, 0) + k) % n
		if str(main.wheel[i].get("kind", "")) == "monster":
			out.append({"node": main.wheel_view, "seat": i, "group": 1, "act": Callable(self, "_nothing")})
	var d = main.dungeon_deck_ui
	if d != null and d.is_visible_in_tree() and int(d.count) > 0:
		out.append({"node": d, "deck": true, "group": 2, "act": Callable(self, "_nothing")})
	return out


## What the hand has to read: the same keys that would use each item.
func hand() -> Array:
	var out: Array = []
	var s := seats()
	var one := one_row()
	for i in mini(s.size(), ROW * 2):
		if s[i] != null:
			out.append({"node": s[i], "group": 0, "key": seat_key(i, one), "act": Callable(self, "_nothing")})
	var w: int = s.size() if one else ROW
	for c in _cards(main.hotbar_overflow):
		if main._control_uid(c) >= 0:
			w += 1
			out.append({"node": c, "group": 0, "key": str(w), "act": Callable(self, "_nothing")})
	return out


func _nothing() -> void:
	pass


## Where a target is on screen right now.
func point(t: Dictionary) -> Vector2:
	if t.has("seat"):
		return main.wheel_view.slice_portrait_global(int(t.seat))
	if t.has("deck"):
		return main.dungeon_deck_ui.face_global_rect().get_center()
	if t.node == main.btn_move_left or t.node == main.btn_move_right:
		return t.node.get_global_transform_with_canvas() * t.node._head_tip(t.node._arc_pts())
	if t.node == main.take_arc:
		return main._hover_tele_take_pos()
	if t.node == main.btn_spin:
		return t.node.get_global_transform_with_canvas() * Vector2(t.node.size.x * 0.5, t.node.size.y - 4.0)
	var c: Control = t.node
	return c.get_global_transform_with_canvas() * (c.size * 0.5)
