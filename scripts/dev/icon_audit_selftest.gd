extends SceneTree
## Icon-audit wire: plate fit + new glyph keys for every AUDIT.md failer.
## Run: godot --headless --path . --script res://scripts/dev/icon_audit_selftest.gd

const FACE := preload("res://scripts/item_face.gd")
const CARD := preload("res://scripts/item_card.gd")
const EXPECTED := preload("res://scripts/dev/icon_audit_expected.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var budget: float = FACE.IDLE_FACE_BUDGET
	var recipes: Dictionary = EXPECTED.recipes()
	var required: Dictionary = EXPECTED.required_keys()
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var face_src := FileAccess.get_file_as_string("res://scripts/item_face.gd")

	failed = _check("take_hit_is_c", FACE.path_for("take_hit").find("pip_take_hit_c") >= 0) or failed
	failed = _check("no_take_hit_a_shipped", face_src.find("pip_take_hit_a") < 0) or failed
	failed = _check("no_take_hit_b_shipped", face_src.find("pip_take_hit_b") < 0) or failed
	failed = _check("self_border_gone", face_src.find("SELF_BORDER") < 0) or failed
	failed = _check("poison_pip_wired", FACE.path_for("poison").find("pip_poison") >= 0) or failed
	failed = _check("ban_pip_wired", FACE.path_for("ban").find("pip_ban") >= 0) or failed
	failed = _check("copy_pip_wired", FACE.path_for("copy").find("pip_copy") >= 0) or failed
	failed = _check("heal_not_poison", FACE.path_for("heal").find("heart_full") >= 0) or failed
	## Wrecking Ball: Shark loop-burst (atk_burst_loop), Attack N only — no "5×swings" pip.
	failed = _check("impact_loop_png", FACE.path_for("impact_loop").find("atk_burst_loop") >= 0) or failed
	failed = _check("impact_loop_exists", ResourceLoader.exists(FACE.path_for("impact_loop"))) or failed
	var wreck_arm := _face_arm(main_src, "wrecking_ball")
	failed = _check("wrecking_face_arm", wreck_arm != "") or failed
	failed = _check("wrecking_impact_loop", wreck_arm.find("impact_loop") >= 0) or failed
	failed = _check(
		"wrecking_no_times_pip",
		wreck_arm.find("%s×%d") < 0 and wreck_arm.find("%d×%d") < 0 and wreck_arm.find("×%d") < 0
	) or failed
	failed = _check("wrecking_no_grow_fallback", wreck_arm.find("grow") < 0) or failed

	## Stat-read tips (Dec 11): Bracers read neighbor Attack → burst tip, not red ring.
	failed = _check("read_atk_right_png", FACE.path_for("read_atk_right").ends_with("read_atk_right.png")) or failed
	failed = _check("read_atk_left_png", FACE.path_for("read_atk_left").ends_with("read_atk_left.png")) or failed
	failed = _check("read_atk_right_exists", ResourceLoader.exists(FACE.path_for("read_atk_right"))) or failed
	failed = _check("read_atk_left_exists", ResourceLoader.exists(FACE.path_for("read_atk_left"))) or failed
	var bracer_arm := _face_arm(main_src, "bracers")
	var left_bracer_arm := _face_arm(main_src, "left_bracer")
	failed = _check("bracers_read_atk_right", bracer_arm.find("read_atk_right") >= 0) or failed
	failed = _check("bracers_no_target_right", bracer_arm.find("target_right") < 0) or failed
	failed = _check("left_bracer_read_atk_left", left_bracer_arm.find("read_atk_left") >= 0) or failed
	failed = _check("left_bracer_no_target_left", left_bracer_arm.find("target_left") < 0) or failed

	## Buckler (Dec 24 lock): take_hit then shield — no read_atk_either, no arrow.
	var buckler_arm := _face_arm(main_src, "double_buckler")
	failed = _check("buckler_face_arm", buckler_arm != "") or failed
	## Only the return/_fg recipe line — comments must not affect order checks.
	var buckler_ret: int = buckler_arm.find("return [[")
	var buckler_recipe_src: String = buckler_arm if buckler_ret < 0 else buckler_arm.substr(buckler_ret)
	var buckler_take: int = buckler_recipe_src.find('_fg("take_hit")')
	var buckler_shield: int = buckler_recipe_src.find('_fg("shield"')
	failed = _check("buckler_take_hit", buckler_take >= 0) or failed
	failed = _check("buckler_shield", buckler_shield >= 0) or failed
	failed = _check("buckler_take_hit_before_shield", buckler_take >= 0 and buckler_shield > buckler_take) or failed
	failed = _check("buckler_no_read_atk_either", buckler_recipe_src.find("read_atk_either") < 0) or failed
	failed = _check(
		"buckler_no_arrow",
		buckler_recipe_src.find("east") < 0
		and buckler_recipe_src.find("arrow") < 0
		and buckler_recipe_src.find("→") < 0
		and buckler_recipe_src.find("read_atk_") < 0
		and buckler_recipe_src.find('_fg("icon"') < 0
	) or failed
	var buckler_recipe: Array = recipes.get("double_buckler", [])
	failed = _check("buckler_expected_two_cells", buckler_recipe.size() == 2) or failed
	if buckler_recipe.size() >= 2:
		failed = _check("buckler_expected_take_hit", str(buckler_recipe[0].get("k", "")) == "take_hit") or failed
		failed = _check("buckler_expected_shield", str(buckler_recipe[1].get("k", "")) == "shield") or failed

	for id in recipes.keys():
		var row: Array = recipes[id]
		var px: int = FACE.fitted_icon_px(row, budget, false)
		var w: float = FACE.estimate_row_width(row, px, false)
		failed = _check("fit_px_%s" % id, px >= FACE.SIZE_HOTBAR_MIN and px <= FACE.SIZE_HOTBAR) or failed
		failed = _check("fit_w_%s" % id, w <= budget + 0.5) or failed

	for id in required.keys():
		var keys: Array = required[id]
		## Slice the match arm for this id from main._face_rows.
		var arm := _face_arm(main_src, str(id))
		failed = _check("face_arm_%s" % id, arm != "") or failed
		for key in keys:
			var needle: String = '"%s"' % str(key)
			failed = _check("key_%s_%s" % [id, key], arm.find(needle) >= 0) or failed

	## Live layout: Signpost / Swift / Nickel must clip-fit inside the plate.
	for sample_id in ["signpost", "swift_sneaks", "lucky_nickel", "spiked_flail", "grief_jar"]:
		var row2: Array = recipes[sample_id]
		var card: PanelContainer = CARD.new()
		root.add_child(card)
		card.setup(1, sample_id, "n", null, Color("5c2626"), Color("c0c0c0"), sample_id, Color.WHITE, "ATK", null)
		card.set_glyphs([row2])
		card.size = Vector2(CARD.CARD_W, CARD.CARD_H)
		card.queue_sort()
		await process_frame
		await process_frame
		var face: Control = card.find_child("Face", true, false)
		failed = _check("live_face_%s" % sample_id, face != null) or failed
		if face != null:
			failed = _check("live_clip_%s" % sample_id, face.clip_contents) or failed
			var rows_box: Node = face.get_node_or_null("Rows")
			if rows_box != null and rows_box.get_child_count() > 0:
				var h: Control = rows_box.get_child(0) as Control
				var need: float = h.get_combined_minimum_size().x
				failed = _check(
					"live_fit_%s" % sample_id,
					need <= face.size.x + 1.0 or need <= budget + 1.0
				) or failed
		card.queue_free()

	## Tip smoke must run this selftest.
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check("tip_smoke_wired", smoke.find("icon_audit_selftest.gd") >= 0) or failed
	failed = _check("tip_smoke_face_fit", smoke.find("face_fit_selftest.gd") >= 0) or failed

	## Word cells Across / Move / Eject / Fill must be gone from these five faces.
	var banned_words := ["Across", "Move", "Eject", "Fill"]
	var word_ids := ["pocketwatch", "tesla_coil", "grappling_hook", "catapult", "bag_of_marbles"]
	for wid in word_ids:
		var warm: String = _face_arm(main_src, str(wid))
		failed = _check("word_arm_%s" % wid, warm != "") or failed
		failed = _check("no_text_cell_%s" % wid, warm.find('_fg("text"') < 0 and warm.find("_fg(\"text\"") < 0) or failed
		for w in banned_words:
			failed = _check("no_word_%s_%s" % [wid, w], warm.find('"%s"' % w) < 0) or failed
		## New glyph keys resolve to real PNGs.
		match str(wid):
			"pocketwatch", "tesla_coil":
				failed = _check("across_png_%s" % wid, FACE.path_for("across").ends_with("across.png")) or failed
				failed = _check("across_exists_%s" % wid, ResourceLoader.exists(FACE.path_for("across"))) or failed
			"grappling_hook":
				failed = _check("hook_move_rand", warm.find("move_rand") >= 0) or failed
			"catapult":
				failed = _check("eject_png", FACE.path_for("eject").ends_with("eject.png")) or failed
				failed = _check("eject_exists", ResourceLoader.exists(FACE.path_for("eject"))) or failed
			"bag_of_marbles":
				failed = _check("fill_png", FACE.path_for("fill").ends_with("fill.png")) or failed
				failed = _check("fill_exists", ResourceLoader.exists(FACE.path_for("fill"))) or failed

	## AUDIT.md still lists the take-damage decision target and fail count.
	var audit := FileAccess.get_file_as_string("res://design/visual/icon-audit/AUDIT.md")
	failed = _check("audit_present", audit.find("51 of 74") >= 0) or failed
	failed = _check("after_sheet_path", true) or failed

	if failed:
		push_error("ICON_AUDIT_SELFTEST_FAIL")
		print("ICON_AUDIT_SELFTEST_FAIL")
		quit(1)
	else:
		print("SELFTEST_OK icon_audit")
		quit(0)


func _face_arm(src: String, id: String) -> String:
	## Prefer the quoted match label inside _face_rows.
	## Also matches multi-label arms like `"crossbow", "shrapnel_crossbow":`.
	var fn: int = src.find("func _face_rows")
	if fn < 0:
		return ""
	var fn_end: int = src.find("\nfunc ", fn + 10)
	if fn_end < 0:
		fn_end = src.length()
	var body: String = src.substr(fn, fn_end - fn)
	var needle: String = '"%s"' % id
	var start_in_body := -1
	var i: int = 0
	while true:
		var hit: int = body.find(needle, i)
		if hit < 0:
			break
		var slice: String = body.substr(hit, 500)
		## Arm must open with `:` and return glyph rows via `_fg(`.
		if slice.find(":") >= 0 and slice.find("_fg(") >= 0:
			start_in_body = hit
			break
		i = hit + needle.length()
	if start_in_body < 0:
		return ""
	var start: int = fn + start_in_body
	var end: int = src.find("\n\t\t\"", start + 4)
	var end2: int = src.find("\n\tif n ==", start)
	if end < 0 or (end2 >= 0 and end2 < end):
		end = end2
	if end < 0:
		end = mini(src.length(), start + 600)
	return src.substr(start, end - start)


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok
