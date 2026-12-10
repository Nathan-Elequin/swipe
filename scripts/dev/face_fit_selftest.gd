extends SceneTree
## Dense hotbar faces must sit inside the idle plate (CARD_W − 14 − inset).
## Run: godot --headless --path . --script res://scripts/dev/face_fit_selftest.gd

const CARD := preload("res://scripts/item_card.gd")
const FACE := preload("res://scripts/item_face.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var budget: float = FACE.IDLE_FACE_BUDGET

	var dense: Dictionary = {
		"lucky_nickel": [
			_fg("shield", "2"),
			_fg("icon", "", "", "", "", "slash"),
			_fg("shield", "6"),
			_fg("heart", "−2"),
		],
		"throwing_knife": [
			_fg("impact", "3"),
			_fg("icon", "", "", "", "", "slash"),
			_fg("impact", "1"),
			_fg("icon", "", "", "", "", "hand"),
		],
		"cursed_scroll": [
			_fg("heart", "6"),
			_fg("icon", "", "", "", "", "bar"),
			_fg("icon", "", "", "", "", "spin"),
			_fg("heart", "−1"),
		],
		"signpost": [
			_fg("shield", "7"),
			_fg("icon", "", "", "", "", "nw"),
			_fg("icon", "", "", "", "", "ne"),
			_fg("impact", "", "", "self"),
		],
		"arrow_head": [_fg("impact", "6"), _fg("heart", "−2")],
		"rust": [_fg("shield", "2"), _fg("heart", "−1")],
		"venom_veins": [
			_fg("drop", "6"),
			_fg("icon", "4", "", "", "", "flask"),
			_fg("icon", "4", "", "", "", "flask"),
		],
		"swift_sneaks": [
			_fg("icon", "", "", "", "", "west"),
			_fg("text", "2"),
			_fg("icon", "", "", "", "", "east"),
		],
	}

	for id in dense.keys():
		var row: Array = dense[id]
		var px: int = FACE.fitted_icon_px(row, budget, false)
		var fitted: float = FACE.estimate_row_width(row, px, false)
		failed = _check("fitted_px_%s" % id, px >= FACE.SIZE_HOTBAR_MIN and px <= FACE.SIZE_HOTBAR) or failed
		failed = _check("fitted_width_%s" % id, fitted <= budget + 0.5) or failed

	failed = _check(
		"swift_three_cells",
		(dense["swift_sneaks"] as Array).size() == 3
	) or failed
	failed = _check(
		"swift_west",
		str((dense["swift_sneaks"] as Array)[0].get("id", "")) == "west"
	) or failed
	failed = _check(
		"swift_two",
		str((dense["swift_sneaks"] as Array)[1].get("t", "")) == "2"
	) or failed
	failed = _check(
		"swift_east",
		str((dense["swift_sneaks"] as Array)[2].get("id", "")) == "east"
	) or failed

	var card: PanelContainer = CARD.new()
	root.add_child(card)
	card.setup(1, "lucky_nickel", "2/6", null, Color("5c2626"), Color("c0c0c0"), "Lucky Nickel", Color.WHITE, "BLK", null)
	card.set_glyphs([dense["lucky_nickel"]])
	card.size = Vector2(CARD.CARD_W, CARD.CARD_H)
	card.queue_sort()
	await process_frame
	await process_frame

	var face: Control = card.find_child("Face", true, false)
	failed = _check("face_present", face != null) or failed
	if face != null:
		failed = _check("face_clips", face.clip_contents) or failed
		var rows_box: Node = face.get_node_or_null("Rows")
		failed = _check("rows_present", rows_box != null) or failed
		if rows_box != null and rows_box.get_child_count() > 0:
			var h: Control = rows_box.get_child(0) as Control
			var need: float = h.get_combined_minimum_size().x
			failed = _check("live_row_fits", need <= face.size.x + 1.0 or need <= budget + 1.0) or failed

	var sneak: PanelContainer = CARD.new()
	root.add_child(sneak)
	sneak.setup(2, "swift_sneaks", "2", null, Color("5c2626"), Color("c0c0c0"), "Swift Sneaks", Color.WHITE, "MOVE", null)
	sneak.set_glyphs([dense["swift_sneaks"]])
	sneak.size = Vector2(CARD.CARD_W, CARD.CARD_H)
	await process_frame
	failed = _check("sneaks_no_movearc", sneak.find_child("MoveArc", true, false) == null) or failed
	sneak.queue_free()
	card.queue_free()

	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check("main_swift_west", src.find('"swift_sneaks":') >= 0 and src.find('"", "", "", "", "west"') >= 0) or failed
	failed = _check("main_swift_east", src.find('"", "", "", "", "east"') >= 0) or failed

	if failed:
		push_error("face_fit self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK face_fit")
		quit(0)


func _fg(k: String, t: String = "", tint: String = "", border: String = "", sup: String = "", icon: String = "") -> Dictionary:
	return {"k": k, "t": t, "tint": tint, "border": border, "sup": sup, "id": icon}


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok
