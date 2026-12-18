extends SceneTree
## Ofuda hotbar glyphs must fit inside the ItemCard padded inner width (no overflow).
## Asserts AFTER the card is in the tree and layout/process frames have settled.
## Run: godot --headless --path . --script res://scripts/dev/ofuda_face_layout_selftest.gd
## Expect: OFUDA_FACE_LAYOUT_OK

const CARD := preload("res://scripts/item_card.gd")
const FACE := preload("res://scripts/item_face.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var _failed := 0


func _initialize() -> void:
	lib = LIB.new()
	call_deferred("_run")


func _run() -> void:
	## Source contract: Ofuda face is two rows (neighbors / heal), not one dense row.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var rows_i: int = src.find("func _face_rows")
	var arm_i: int = src.find('"ofuda":', rows_i) if rows_i >= 0 else -1
	_check("ofuda face arm present", arm_i >= 0)
	if arm_i >= 0:
		var slice: String = src.substr(arm_i, 700)
		_check("ofuda mentions nw+ne", slice.find('"nw"') >= 0 and slice.find('"ne"') >= 0)
		_check("ofuda two-row comment or return", slice.find("Two compact rows") >= 0 or slice.find("return [") >= 0)

	## Boot main so _face_rows matches live recipes.
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("OFUDA_FACE_LAYOUT_FAIL")
		quit(1)
		return
	var main = lib.main
	if not lib.stage(["ogre", "wizard", "golem", "bandit", "skeleton", "wizard"], "ogre", ["ofuda"]):
		print("FAIL stage")
		print("OFUDA_FACE_LAYOUT_FAIL")
		quit(1)
		return

	var it: Dictionary = {}
	for row in main.hotbar:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("card_id", "")) == "ofuda":
			it = row
			break
	_check("ofuda in hotbar", not it.is_empty())
	var rows: Array = main._face_rows(it, main._item_view(it))
	_check("ofuda has 2 glyph rows", rows.size() == 2)
	if rows.size() >= 1:
		_check("row1 has 3 cells", (rows[0] as Array).size() == 3)
	if rows.size() >= 2:
		_check("row2 has 3 cells", (rows[1] as Array).size() == 3)

	## Live ItemCard layout — wait for process frames so fitted_icon_px / HBoxes settle.
	var card: PanelContainer = CARD.new()
	root.add_child(card)
	card.setup(
		int(it.get("uid", 1)),
		"ofuda",
		"2",
		null,
		Color("5c2626"),
		Color("c0c0c0"),
		"Ofuda",
		Color.WHITE,
		"ATK",
		null
	)
	card.set_glyphs(rows)
	card.size = Vector2(CARD.CARD_W, CARD.CARD_H)
	card.custom_minimum_size = Vector2(CARD.CARD_W, CARD.CARD_H)
	card.queue_sort()
	for _i in 6:
		await process_frame

	var face: Control = card.find_child("Face", true, false) as Control
	_check("face present", face != null)
	if face != null:
		## Budget estimate (same guard as face_fit_selftest).
		var budget: float = FACE.IDLE_FACE_BUDGET
		for ri in rows.size():
			var row: Array = rows[ri]
			var px: int = FACE.fitted_icon_px(row, budget, false)
			var w: float = FACE.estimate_row_width(row, px, false)
			_check("row%d fitted width" % ri, w <= budget + 0.5)

		## Live HBox minimum widths must fit the face content width.
		var rows_box: Node = face.get_node_or_null("Rows")
		_check("rows present", rows_box != null)
		var face_w: float = face.size.x if face.size.x > 8.0 else (CARD.CARD_W - 14.0)
		if rows_box != null:
			for i in rows_box.get_child_count():
				var h: Control = rows_box.get_child(i) as Control
				if h == null:
					continue
				var need: float = h.get_combined_minimum_size().x
				_check("live_row_%d_min_fits" % i, need <= face_w + 1.0 or need <= budget + 1.0)
				## Each visible glyph leaf must sit inside the face (not past card edges).
				var overflow := _leaf_overflow(h, face)
				_check("live_row_%d_leaves_inside_face" % i, not overflow)

	card.queue_free()
	if _failed > 0:
		print("OFUDA_FACE_LAYOUT_FAIL")
		quit(1)
		return
	print("OFUDA_FACE_LAYOUT_OK")
	quit(0)


## True when a leaf Control (TextureRect / Label) sticks past the face on X.
func _leaf_overflow(node: Node, face: Control) -> bool:
	if node == null or face == null:
		return false
	var face_r := Rect2(face.global_position, face.size)
	if face_r.size.x < 8.0:
		face_r.size.x = CARD.CARD_W - 14.0
	## Small slop for outline / nearest filter.
	face_r = face_r.grow(0.5)
	if node.get_child_count() == 0 and node is Control:
		var ctrl := node as Control
		if not ctrl.visible:
			return false
		if not (ctrl is TextureRect or ctrl is Label or ctrl is RichTextLabel):
			return false
		var r := Rect2(ctrl.global_position, ctrl.size)
		if r.size.x < 0.5:
			r.size = ctrl.get_combined_minimum_size()
		if r.size.x < 0.5:
			return false
		if r.position.x < face_r.position.x - 0.5 or r.position.x + r.size.x > face_r.position.x + face_r.size.x + 0.5:
			print("OVERFLOW leaf=%s left=%.1f right=%.1f face=[%.1f,%.1f]" % [
				ctrl.name, r.position.x, r.position.x + r.size.x,
				face_r.position.x, face_r.position.x + face_r.size.x
			])
			return true
		return false
	for c in node.get_children():
		if _leaf_overflow(c, face):
			return true
	return false


func _check(label: String, ok: bool) -> void:
	print("CASE %s ok=%s" % [label, ok])
	if not ok:
		_failed += 1
		push_error("CASE failed: %s" % label)
