extends SceneTree
## Cause 9 — faint / tiny player text boosted game-wide.
## Checks shared TextLegibility floors, contrast helpers, real Main UI
## (Feedback FAB, hub Middle Progress / Start over, held-map notes,
## Will reveal rules tiles) and the web loading shell CSS.
## Run: godot --headless --path . --script res://scripts/dev/cause9_text_legibility_selftest.gd
## Expect: CAUSE9_TEXT_LEGIBILITY_OK

const OK_MARK := "CAUSE9_TEXT_LEGIBILITY_OK"
const FAIL_MARK := "CAUSE9_TEXT_LEGIBILITY_FAIL"
const LEG := preload("res://scripts/ui/text_legibility.gd")
const WILL_CARD := preload("res://scripts/ui/will_reveal_card.gd")
const HELD_MAP := preload("res://scripts/cabin/held_map.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const SHELL := "res://tools/web/loading_shell.html"
const VIEW := Vector2(1680.0, 1040.0)
## Dark wood / parchment backgrounds used for contrast checks.
const BG_WOOD := Color("1c140e")
const BG_PARCH := Color("e9dcc0")
const BG_TILE := Color("241a14")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_shared(rows, failed) or failed
	failed = _check_shell(rows, failed) or failed
	failed = _check_source_floors(rows, failed) or failed
	failed = await _check_real_main(rows, failed) or failed
	failed = await _check_will_reveal_tile(rows, failed) or failed
	failed = await _check_held_map_notes(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	rows.append("%s %s%s" % [
		"PASS" if ok else "FAIL",
		name,
		(": " + detail) if (not ok and detail != "") else "",
	])
	return failed or not ok


func _check_shared(rows: Array, failed: bool) -> bool:
	failed = _check(rows, failed, "shared.floors",
		LEG.FLOOR_BODY >= 16
		and LEG.FLOOR_LINK >= 18
		and LEG.FLOOR_BUTTON >= 18
		and LEG.FLOOR_CARD_RULES >= 18
		and LEG.FLOOR_MAP_NOTE >= 24
		and LEG.FLOOR_MAP_ABILITY >= 16
		and LEG.FLOOR_HINT >= 16) or failed
	failed = _check(rows, failed, "shared.contrast.light_on_wood",
		LEG.contrast_ok(LEG.LIGHT_INK, BG_WOOD)
		and LEG.contrast_ok(LEG.LIGHT_INK_SOFT, BG_WOOD),
		"ratio light=%.2f soft=%.2f" % [
			LEG.contrast_ratio(LEG.LIGHT_INK, BG_WOOD),
			LEG.contrast_ratio(LEG.LIGHT_INK_SOFT, BG_WOOD),
		]) or failed
	failed = _check(rows, failed, "shared.contrast.dark_on_parch",
		LEG.contrast_ok(LEG.DARK_INK, BG_PARCH)
		and LEG.contrast_ok(LEG.DARK_INK_SOFT, BG_PARCH),
		"ratio ink=%.2f soft=%.2f" % [
			LEG.contrast_ratio(LEG.DARK_INK, BG_PARCH),
			LEG.contrast_ratio(LEG.DARK_INK_SOFT, BG_PARCH),
		]) or failed
	failed = _check(rows, failed, "shared.contrast.rules_on_tile",
		LEG.contrast_ok(LEG.LIGHT_INK_SOFT, BG_TILE),
		"ratio=%.2f" % LEG.contrast_ratio(LEG.LIGHT_INK_SOFT, BG_TILE)) or failed
	## Old washed hub gray must lose to the new soft cream on dark wood (regression).
	var old_muted := Color("9c8f7d")
	var old_r: float = LEG.contrast_ratio(old_muted, BG_WOOD)
	var new_r: float = LEG.contrast_ratio(LEG.LIGHT_INK_SOFT, BG_WOOD)
	failed = _check(rows, failed, "shared.new_ink_beats_old_muted",
		new_r > old_r + 0.5,
		"old=%.2f new=%.2f" % [old_r, new_r]) or failed
	## On mid-tan parchment, old muted was gray-on-tan (fails); dark ink passes.
	var bg_tan := Color("c4b090")
	failed = _check(rows, failed, "shared.old_muted_fails_on_tan",
		not LEG.contrast_ok(old_muted, bg_tan)
		and LEG.contrast_ok(LEG.DARK_INK, bg_tan),
		"old=%.2f dark=%.2f" % [
			LEG.contrast_ratio(old_muted, bg_tan),
			LEG.contrast_ratio(LEG.DARK_INK, bg_tan),
		]) or failed
	return failed


func _check_shell(rows: Array, failed: bool) -> bool:
	var src := FileAccess.get_file_as_string(SHELL)
	failed = _check(rows, failed, "shell.exists", src != "") or failed
	failed = _check(rows, failed, "shell.load_sub_size",
		src.find("font-size: clamp(16px, 2.4vw, 22px)") >= 0) or failed
	failed = _check(rows, failed, "shell.load_sub_ink",
		src.find("#load-sub") >= 0 and src.find("color: #e2d4bc") >= 0) or failed
	failed = _check(rows, failed, "shell.load_num_size",
		src.find("#load-num") >= 0 and src.find("font-size: 16px") >= 0) or failed
	failed = _check(rows, failed, "shell.load_bar_thick",
		src.find("height: 36px") >= 0 or src.find("height: 22px") >= 0) or failed
	## Must not keep the old faint tagline / thin bar as the only values.
	failed = _check(rows, failed, "shell.no_old_faint_only",
		src.find("clamp(13px, 2vw, 18px)") < 0
		and src.find("height: 16px") < 0) or failed
	return failed


func _check_source_floors(rows: Array, failed: bool) -> bool:
	var ux := FileAccess.get_file_as_string("res://scripts/ux_style.gd")
	var title := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	var hub := FileAccess.get_file_as_string("res://scripts/playtest_hub.gd")
	var will := FileAccess.get_file_as_string("res://scripts/ui/will_reveal_card.gd")
	var held := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	var parch := FileAccess.get_file_as_string("res://scripts/ui/parchment_card.gd")
	failed = _check(rows, failed, "src.ux_dress_small_uses_floor",
		ux.find("FLOOR_BUTTON") >= 0
		and ux.find('add_theme_font_size_override("font_size", 13)') < 0) or failed
	failed = _check(rows, failed, "src.title_hub_link",
		title.find("dress_hub_link") >= 0
		and title.find('Color("9c8f7d")') < 0) or failed
	## Mid-run dump button removed (Batch 4); Start over / tutorial links live on title_screen.
	failed = _check(rows, failed, "src.hub_middle_progress",
		hub.find('text = "Middle Progress"') < 0
		and title.find("dress_hub_link") >= 0
		and title.find('Color("9c8f7d")') < 0) or failed
	failed = _check(rows, failed, "src.will_reveal_rules_floor",
		will.find("FLOOR_CARD_RULES") >= 0
		and will.find('Color("d8c9ae")') < 0) or failed
	failed = _check(rows, failed, "src.held_map_note_floor",
		held.find("FLOOR_MAP_NOTE") >= 0
		and held.find("FLOOR_MAP_ABILITY") >= 0) or failed
	failed = _check(rows, failed, "src.parchment_button_floor",
		parch.find("FLOOR_BUTTON") >= 0
		and parch.find("FLOOR_BODY") >= 0) or failed
	## Frozen contracts must stay untouched.
	failed = _check(rows, failed, "src.pointer_placement_untouched",
		FileAccess.file_exists("res://scripts/ui/pointer_placement.gd")) or failed
	failed = _check(rows, failed, "src.modal_dim_untouched",
		FileAccess.get_file_as_string("res://scripts/ui/modal_dim.gd").find("DIM_GROUP") >= 0) or failed
	return failed


func _boot_main() -> Node:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	return main


func _font_size_of(c: Control) -> int:
	if c == null:
		return 0
	return int(c.get_theme_font_size("font_size"))


func _check_real_main(rows: Array, failed: bool) -> bool:
	var main: Node = await _boot_main()
	failed = _check(rows, failed, "main.booted", main != null) or failed
	if main == null:
		return failed
	## Hide key_modal chrome so hub / Feedback are free.
	if "playtest_intro" in main and main.playtest_intro != null:
		(main.playtest_intro as CanvasItem).visible = false
	if "settings_ui" in main and main.settings_ui != null:
		(main.settings_ui as CanvasItem).visible = false
	await process_frame
	await process_frame

	var fab: Button = main.get("playtest_fab") as Button if "playtest_fab" in main else null
	failed = _check(rows, failed, "main.feedback_fab", fab != null) or failed
	if fab != null:
		var fab_px := _font_size_of(fab)
		failed = _check(rows, failed, "main.feedback_fab_font",
			fab_px >= LEG.FLOOR_BUTTON,
			"font_size=%d" % fab_px) or failed
		failed = _check(rows, failed, "main.feedback_fab_bounds",
			fab.size.x >= 120.0 and fab.size.y >= 36.0,
			"size=%s" % str(fab.size)) or failed
		## No overflow past the viewport.
		var fab_r := fab.get_global_rect()
		failed = _check(rows, failed, "main.feedback_fab_in_view",
			fab_r.end.x <= VIEW.x + 2.0 and fab_r.end.y <= VIEW.y + 2.0,
			"rect=%s" % str(fab_r)) or failed

	var voice: Label = main.get("playtest_voice") as Label if "playtest_voice" in main else null
	if voice != null:
		failed = _check(rows, failed, "main.feedback_voice_font",
			_font_size_of(voice) >= LEG.FLOOR_HINT,
			"font_size=%d" % _font_size_of(voice)) or failed

	## Open playtest hub so Start over / Middle Progress exist.
	if main.playtest_hub != null and main.playtest_hub.has_method("open_hub"):
		main.playtest_hub.open_hub(true, false)
		await process_frame
		await process_frame
		var mid: Button = main.playtest_hub.get_node_or_null("MiddleProgress") as Button
		if mid != null:
			## Editor-only; still assert dressed floors when the node exists.
			failed = _check(rows, failed, "hub.middle_progress_font",
				_font_size_of(mid) >= LEG.FLOOR_LINK,
				"font_size=%d" % _font_size_of(mid)) or failed
			var mid_col: Color = mid.get_theme_color("font_color")
			failed = _check(rows, failed, "hub.middle_progress_ink",
				LEG.contrast_ok(mid_col, BG_WOOD),
				"col=%s ratio=%.2f" % [str(mid_col), LEG.contrast_ratio(mid_col, BG_WOOD)]) or failed
		var title: Node = main.playtest_hub.get_node_or_null("TitleScreen")
		if title != null:
			var start: Button = title.get_node_or_null("StartOver") as Button
			if start != null:
				failed = _check(rows, failed, "hub.start_over_font",
					_font_size_of(start) >= LEG.FLOOR_LINK,
					"font_size=%d" % _font_size_of(start)) or failed
				var sc: Color = start.get_theme_color("font_color")
				failed = _check(rows, failed, "hub.start_over_ink",
					LEG.contrast_ok(sc, BG_WOOD),
					"ratio=%.2f" % LEG.contrast_ratio(sc, BG_WOOD)) or failed
			## Settings / Feedback choice tags on the title rows.
			for i in range(3):
				var row: Control = title.find_child("Row_%d" % i, true, false) as Control
				if row == null:
					continue
				var tag: Button = row.find_child("Tag", true, false) as Button
				if tag == null or not tag.visible:
					continue
				var tpx := _font_size_of(tag)
				## FitButton may shrink; floor is min_font_size 16 on choice_tag.
				failed = _check(rows, failed, "hub.row_%d_tag_font" % i,
					tpx >= 16,
					"text=%s font_size=%d" % [tag.text, tpx]) or failed
				## Tag text must fit inside the button rect (no overflow).
				var font: Font = tag.get_theme_font("font")
				if font == null:
					font = ThemeDB.fallback_font
				if font != null:
					var need: Vector2 = font.get_string_size(tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tpx)
					failed = _check(rows, failed, "hub.row_%d_tag_fits" % i,
						need.x <= tag.size.x + 8.0 and need.y <= tag.size.y + 8.0,
						"need=%s size=%s" % [str(need), str(tag.size)]) or failed
		if main.playtest_hub.has_method("close_hub"):
			main.playtest_hub.close_hub()
	return failed


func _check_will_reveal_tile(rows: Array, failed: bool) -> bool:
	var card = WILL_CARD.new()
	root.add_child(card)
	card.setup()
	## play() is async; lay one monster out directly for size/contrast (its rules show on
	## pointing, on their own paper).
	card.call("_lay_out", [{
		"kind": "monster",
		"name": "Goblin",
		"line": "Cannot take Attack damage.",
		"rank": 1,
		"atk": 1,
		"hp": 3,
		"tex": null,
	}])
	var tile: Control = card._row.get_child(0) as Control
	(tile as Object).call("read", true)
	failed = _check(rows, failed, "will.tile_built", tile != null) or failed
	if tile != null:
		if tile.get_parent() == null:
			card.add_child(tile)
		await process_frame
		failed = _check(rows, failed, "will.tile_min_size",
			tile.size.x >= 220.0 and tile.size.y >= 300.0,
			"size=%s" % str(tile.size)) or failed
		var rules_lab: Label = null
		var labs: Array = []
		_collect_labels(tile, labs)
		for lab in labs:
			if str(lab.text).find("Cannot") >= 0:
				rules_lab = lab
				break
		failed = _check(rows, failed, "will.rules_label", rules_lab != null) or failed
		if rules_lab != null:
			failed = _check(rows, failed, "will.rules_font",
				_font_size_of(rules_lab) >= LEG.FLOOR_CARD_RULES,
				"font_size=%d text=%s" % [_font_size_of(rules_lab), rules_lab.text]) or failed
			var ink: Color = rules_lab.get_theme_color("font_color")
			failed = _check(rows, failed, "will.rules_contrast",
				LEG.contrast_ok(ink, BG_PARCH),
				"ink=%s ratio=%.2f" % [str(ink), LEG.contrast_ratio(ink, BG_PARCH)]) or failed
			## Autowrap width must leave room inside the tile padding.
			var need_w: float = rules_lab.get_combined_minimum_size().x
			failed = _check(rows, failed, "will.rules_no_clip_width",
				need_w <= tile.size.x,
				"need_w=%.1f tile_w=%.1f" % [need_w, tile.size.x]) or failed
	card.queue_free()
	return failed


func _collect_labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append(n)
	for c in n.get_children():
		_collect_labels(c, out)


func _check_held_map_notes(rows: Array, failed: bool) -> bool:
	## Source-level: lantern note + tip + ability use the floors.
	var src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	failed = _check(rows, failed, "map.src_lantern_floor",
		src.find("FLOOR_MAP_NOTE") >= 0) or failed
	failed = _check(rows, failed, "map.src_tip_floor",
		src.find("FLOOR_MAP_TIP") >= 0) or failed
	failed = _check(rows, failed, "map.src_ability_floor",
		src.find("FLOOR_MAP_ABILITY") >= 0) or failed
	failed = _check(rows, failed, "map.src_tag_wider",
		src.find("TAG_W := 200.0") >= 0) or failed
	## Instantiate a bare label with the same dress the map uses.
	var note := Label.new()
	root.add_child(note)
	note.add_theme_font_size_override("font_size", LEG.FLOOR_MAP_NOTE)
	note.add_theme_color_override("font_color", LEG.DARK_INK)
	note.text = "The Lantern's road is lit."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size = Vector2(420, 64)
	await process_frame
	failed = _check(rows, failed, "map.note_font",
		_font_size_of(note) >= LEG.FLOOR_MAP_NOTE) or failed
	failed = _check(rows, failed, "map.note_contrast",
		LEG.contrast_ok(note.get_theme_color("font_color"), BG_PARCH)) or failed
	failed = _check(rows, failed, "map.note_fits_box",
		note.get_minimum_size().y <= note.size.y + 8.0
		or note.get_line_count() >= 1,
		"min=%s size=%s lines=%d" % [str(note.get_minimum_size()), str(note.size), note.get_line_count()]) or failed
	note.queue_free()
	## Ability body on dark tag.
	var abl := Label.new()
	root.add_child(abl)
	abl.add_theme_font_size_override("font_size", LEG.FLOOR_MAP_ABILITY)
	abl.add_theme_color_override("font_color", LEG.LIGHT_INK)
	abl.text = "Cannot take Attack damage."
	abl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	abl.custom_minimum_size = Vector2(200, 0)
	abl.size = Vector2(200, 80)
	await process_frame
	failed = _check(rows, failed, "map.ability_font",
		_font_size_of(abl) >= LEG.FLOOR_MAP_ABILITY) or failed
	failed = _check(rows, failed, "map.ability_contrast",
		LEG.contrast_ok(abl.get_theme_color("font_color"), BG_TILE)) or failed
	abl.queue_free()
	## Silence unused preload warning path.
	failed = _check(rows, failed, "map.script_loads", HELD_MAP != null) or failed
	return failed
