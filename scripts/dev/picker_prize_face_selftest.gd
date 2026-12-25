extends SceneTree
## The New Game goal cards print the designer's line on the face, and the Abyss
## card shows its prize. Checks the words are there, fit, and promise only what exists.
## Run through tools/qa/run_tip_smoke.sh (it keeps the real save safe).


const OK_MARK := "PICKER_PRIZE_FACE_OK"
const FAIL_MARK := "PICKER_PRIZE_FACE_FAIL"
const PICKER := preload("res://scripts/playtest_commitment_picker.gd")
const COPY := preload("res://scripts/player_copy.gd")
const FONT_REG := "res://assets/ui/fonts/Nunito-Regular.ttf"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_fit_rule(rows, failed) or failed
	failed = _check_words(rows, failed) or failed
	failed = await _check_cards(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String) -> bool:
	rows.append("%s %s%s" % ["PASS" if ok else "FAIL", name, (": " + detail) if (not ok and detail != "") else ""])
	return failed or not ok


func _check_fit_rule(rows: Array, failed: bool) -> bool:
	var font: Font = load(FONT_REG) as Font
	failed = _check(rows, failed, "fit.font_loads", font != null, "") or failed
	if font == null:
		return failed
	var sizes: Array[int] = PICKER.FACE_SIZES
	var biggest: int = sizes[0]
	var smallest: int = sizes[sizes.size() - 1]
	failed = _check(rows, failed, "fit.empty_is_biggest",
		PICKER.face_font_size(font, "", 380.0, 104.0) == biggest, "") or failed
	failed = _check(rows, failed, "fit.short_is_biggest",
		PICKER.face_font_size(font, "Three short words.", 380.0, 104.0) == biggest, "") or failed
	var long_text := "word ".repeat(200)
	failed = _check(rows, failed, "fit.long_is_smallest",
		PICKER.face_font_size(font, long_text, 380.0, 104.0) == smallest, "") or failed
	failed = _check(rows, failed, "fit.smallest_readable", smallest >= 14, str(smallest)) or failed
	return failed


func _check_words(rows: Array, failed: bool) -> bool:
	var big := COPY.text("playtest.tier.big.line", "")
	failed = _check(rows, failed, "words.big.code", big.find("victory code") >= 0, big) or failed
	failed = _check(rows, failed, "words.big.design", big.find("design a new monster or item") >= 0, big) or failed
	failed = _check(rows, failed, "words.big.no_discord", big.to_lower().find("discord") < 0, big) or failed
	## Nathan, 2026-12-20: clearing the Abyss earns the code, not just reaching it.
	failed = _check(rows, failed, "words.big.clear", big.begins_with("Clear the Shadow Abyss"), big) or failed
	failed = _check(rows, failed, "words.big.no_make_it", big.find("Make it to") < 0, big) or failed
	## The goal line above the prize must not repeat the prize line's opening.
	var big_goal := COPY.text("playtest.tier.big.goal", "")
	var goal_first: String = big_goal.split("\n")[0]
	failed = _check(rows, failed, "words.big.goal_not_doubled", goal_first != "" and big.find(goal_first.trim_suffix(".")) < 0, big_goal) or failed
	failed = _check(rows, failed, "words.big.goal_two_lines", big_goal.split("\n").size() == 2, big_goal) or failed
	return failed


func _check_cards(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var picker: ColorRect = PICKER.new() as ColorRect
	host.add_child(picker)
	picker.setup()
	picker.open_picker("choose", 0, {})
	await process_frame
	await process_frame

	var face_sizes: Array[int] = PICKER.FACE_SIZES
	var biggest: int = face_sizes[0]
	for id in ["quick", "deeper", "big"]:
		var card: Control = null
		for c in picker.get_children():
			if c is PanelContainer and str(c.get_meta("id", "")) == id:
				card = c
				break
		failed = _check(rows, failed, "card.%s.exists" % id, card != null, "") or failed
		if card == null:
			continue
		var line_l: Label = card.find_child("Line", true, false) as Label
		var goal_l: Label = card.find_child("Goal", true, false) as Label
		var pick_b: Button = card.find_child("Pick", true, false) as Button
		failed = _check(rows, failed, "card.%s.parts" % id,
			line_l != null and goal_l != null and pick_b != null, "") or failed
		if line_l == null or goal_l == null or pick_b == null:
			continue
		var want := COPY.text("playtest.tier.%s.line%s" % [id, ".will" if id == "deeper" else ""], "")
		failed = _check(rows, failed, "card.%s.line_on_face" % id,
			line_l.is_visible_in_tree() and want != "" and line_l.text == want, line_l.text) or failed
		failed = _check(rows, failed, "card.%s.no_hover_only" % id, card.tooltip_text == "", card.tooltip_text) or failed
		## The line fits its band: wrapped height no taller than the band.
		var need_h: float = line_l.get_minimum_size().y
		failed = _check(rows, failed, "card.%s.line_fits" % id,
			need_h <= PICKER.FACE_H + 0.5, "%s > %s" % [need_h, PICKER.FACE_H]) or failed
		failed = _check(rows, failed, "card.%s.line_under_goal" % id,
			line_l.position.y >= goal_l.position.y + PICKER.GOAL_H - 0.5, str(line_l.position.y)) or failed
		failed = _check(rows, failed, "card.%s.line_over_pick" % id,
			line_l.position.y + maxf(need_h, PICKER.FACE_H) <= pick_b.position.y + 1.0, str(pick_b.position.y)) or failed
		failed = _check(rows, failed, "card.%s.line_inside_width" % id,
			line_l.position.x >= 20.0 and line_l.position.x + line_l.size.x <= 420.0,
			"%s + %s" % [line_l.position.x, line_l.size.x]) or failed
		failed = _check(rows, failed, "card.%s.pick_inside" % id,
			pick_b.position.y + pick_b.size.y <= PICKER.CARD_SIZE.y - 4.0,
			str(pick_b.position.y + pick_b.size.y)) or failed
		var r: Rect2 = card.get_global_rect()
		failed = _check(rows, failed, "card.%s.on_screen" % id,
			r.position.x >= 0.0 and r.position.y - 8.0 >= 118.0 and r.end.x <= 1680.0 and r.end.y <= 1040.0,
			str(r)) or failed
		## Each card sizes its designer line independently (Lich/Abyss may step down).
		var px: int = line_l.get_theme_font_size("font_size")
		failed = _check(rows, failed, "card.%s.face_size_allowed" % id,
			face_sizes.has(px), "%d not in %s" % [px, str(face_sizes)]) or failed
		if id == "quick" or id == "deeper":
			failed = _check(rows, failed, "card.%s.face_size_biggest" % id,
				px == biggest, "%d vs %d" % [px, biggest]) or failed
		## Only the Abyss card holds the prize box and its mystery card.
		var prize: Control = card.find_child("Prize", true, false) as Control
		var mark: Label = card.find_child("Mark", true, false) as Label
		if id == "big":
			failed = _check(rows, failed, "card.big.prize_box", prize != null and mark != null and mark.text == "?", "") or failed
			if prize != null:
				failed = _check(rows, failed, "card.big.text_beside_card",
					line_l.position.x >= prize.position.x + 18.0 + 54.0 + 8.0
					and line_l.position.x + line_l.size.x <= prize.position.x + prize.size.x - 8.0, "") or failed
				failed = _check(rows, failed, "card.big.text_inside_box",
					prize.position.y <= line_l.position.y
					and line_l.position.y + need_h <= prize.position.y + prize.size.y, "") or failed
		else:
			failed = _check(rows, failed, "card.%s.no_prize_box" % id, prize == null, "") or failed
	picker.queue_free()
	return failed
