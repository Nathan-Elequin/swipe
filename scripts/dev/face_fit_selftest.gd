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
			_fg("icon", "", "", "", "", "random"),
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
			_fg("icon", "", "", "", "", "target_either"),
			_fg("take_hit"),
		],
		"arrow_head": [_fg("impact", "6"), _fg("heart", "−2")],
		"rust": [_fg("shield", "2"), _fg("heart", "−1")],
		"venom_veins": [
			_fg("icon", "", "", "", "", "when_hurt"),
			_fg("icon", "", "", "", "", "random"),
		],
		"swift_sneaks": [
			_fg("icon", "", "", "", "", "move_rand"),
			_fg("text", "2"),
		],
		"crossbow": [
			_fg("icon", "", "", "", "", "target_either"),
			_fg("impact", "4"),
		],
		"ball_and_chain": [
			_fg("icon", "", "", "", "", "target_either"),
			_fg("icon", "", "", "", "", "flee"),
			_fg("icon", "", "", "", "", "draw"),
		],
		"spiked_flail": [
			_fg("icon", "", "", "", "", "when_hurt"),
			_fg("impact", "0"),
		],
		"grief_jar": [
			_fg("icon", "", "", "", "", "when_hurt"),
			_fg("shield", "0"),
		],
		"pocketwatch": [
			_fg("icon", "", "", "", "", "across"),
		],
		"tesla_coil": [
			_fg("skull"),
			_fg("icon", "", "", "", "", "across"),
		],
		"grappling_hook": [
			_fg("icon", "", "", "", "", "move_rand"),
			_fg("icon", "", "", "", "", "draw"),
		],
		"catapult": [
			_fg("icon", "", "", "", "", "eject"),
			_fg("icon", "", "", "", "", "draw"),
		],
		"bag_of_marbles": [
			_fg("icon", "", "", "", "", "fill"),
		],
		## Ofuda: two rows (neighbors / bleed+heal) — each row must fit alone.
		"ofuda_r1": [
			_fg("icon", "", "", "", "", "nw"),
			_fg("icon", "", "", "", "", "ne"),
			_fg("impact", "2"),
		],
		"ofuda_r2": [
			_fg("heart", "−1"),
			_fg("skull"),
			_fg("heart", "2"),
		],
	}

	for id in dense.keys():
		var row: Array = dense[id]
		var px: int = FACE.fitted_icon_px(row, budget, false)
		var fitted: float = FACE.estimate_row_width(row, px, false)
		failed = _check("fitted_px_%s" % id, px >= FACE.SIZE_HOTBAR_MIN and px <= FACE.SIZE_HOTBAR) or failed
		failed = _check("fitted_width_%s" % id, fitted <= budget + 0.5) or failed

	failed = _check(
		"swift_two_cells",
		(dense["swift_sneaks"] as Array).size() == 2
	) or failed
	failed = _check(
		"swift_move_rand",
		str((dense["swift_sneaks"] as Array)[0].get("id", "")) == "move_rand"
	) or failed
	failed = _check(
		"swift_two",
		str((dense["swift_sneaks"] as Array)[1].get("t", "")) == "2"
	) or failed
	failed = _check(
		"signpost_three_cells",
		(dense["signpost"] as Array).size() == 3
	) or failed
	failed = _check(
		"take_hit_path_c",
		FACE.path_for("take_hit").find("pip_take_hit_c") >= 0
	) or failed
	failed = _check(
		"take_hit_not_a",
		FACE.path_for("take_hit").find("pip_take_hit_a") < 0
	) or failed
	failed = _check(
		"take_hit_not_b",
		FACE.path_for("take_hit").find("pip_take_hit_b") < 0
	) or failed
	failed = _check(
		"poison_pip",
		FACE.path_for("poison").find("pip_poison") >= 0
	) or failed
	failed = _check(
		"ban_pip",
		FACE.path_for("ban").find("pip_ban") >= 0
	) or failed
	failed = _check(
		"copy_pip",
		FACE.path_for("copy").find("pip_copy") >= 0
	) or failed

	var card: PanelContainer = CARD.new()
	root.add_child(card)
	card.setup(1, "lucky_nickel", "2/6", null, Color("5c2626"), Color("c0c0c0"), "{lucky} Nickel", Color.WHITE, "BLK", null)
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

	## Catalog name token must resolve on the hotbar title (FitLabelBox).
	var saw_lucky := false
	for n in card.find_children("*", "", true, false):
		if n is FitLabelBox:
			var tx: String = str((n as FitLabelBox).text)
			if tx.find("Lucky") >= 0 and tx.find("{") < 0:
				saw_lucky = true
				break
	if not saw_lucky:
		for n2 in card.find_children("*", "Label", true, false):
			var lab: Label = n2 as Label
			if lab != null and lab.text.find("Lucky") >= 0 and lab.text.find("{") < 0:
				saw_lucky = true
				break
	failed = _check("lucky_title_resolved", saw_lucky) or failed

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
	failed = _check("main_swift_move_rand", src.find('"swift_sneaks":') >= 0 and src.find('"move_rand"') >= 0) or failed
	failed = _check("main_no_take_hit_a", src.find("pip_take_hit_a") < 0) or failed
	failed = _check("main_no_take_hit_b", src.find("pip_take_hit_b") < 0) or failed
	failed = _check("main_take_hit_c_or_key", src.find('"take_hit"') >= 0) or failed
	failed = _check("main_no_self_border_fangs", src.find('_fg("impact", hit_s, "", "self")') < 0) or failed
	failed = _check("main_no_bleed_sup_flail", src.find('_fg("impact", n, "", "", "bleed")') < 0) or failed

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
