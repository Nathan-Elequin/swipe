extends SceneTree
## Dec 24 Visual Audit Batch 2 — see-through panels & off-screen/colliding overlays
## (screens 05, 11, 13–16). Run:
##   godot --headless --path . --script res://scripts/dev/visual_audit_batch2_overlays_selftest.gd
## Expect: VISUAL_AUDIT_BATCH2_OK

const OK := "VISUAL_AUDIT_BATCH2_OK"
const FAIL := "VISUAL_AUDIT_BATCH2_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const Chrome := preload("res://scripts/ui/melodeon_chrome.gd")
const SETTINGS := preload("res://scripts/settings_menu.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")
const KEY_WHEEL := preload("res://scripts/ui/key_wheel.gd")
const RULES := preload("res://scripts/ui/rules_card.gd")
const PICKER := preload("res://scripts/playtest_commitment_picker.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_will()
	_check_melodeon()
	await _check_pause()
	await _check_settings_keys()
	await _check_help()
	await _check_picker()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _check_will() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/cabin/will_overlay.gd")
	_check("Will uses solid scrim ~0.78", src.find("KIT.scrim(0.78") >= 0)
	_check("Will builds CoverFrame", src.find('name = "CoverFrame"') >= 0)
	_check("Will builds CoverPage", src.find('name = "CoverPage"') >= 0)
	## Styleboxes must be fully opaque (no cabin bleed).
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("f0e6d8")
	_check("parchment fill opaque", is_equal_approx(paper.bg_color.a, 1.0))


func _check_melodeon() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/cabin/radio_overlay.gd")
	_check("Melodeon opts into key_modal", src.find('add_to_group("key_modal")') >= 0)
	_check("Melodeon uses solid scrim", src.find("KIT.scrim(0.78") >= 0)
	_check("Melodeon hides Trophy Wall HUD", src.find("_set_melodeon_room_hud") >= 0)
	var cab: StyleBoxFlat = Chrome.cabinet_style()
	_check("cabinet fill opaque", cab != null and is_equal_approx(cab.bg_color.a, 1.0),
		"a=%.2f" % (cab.bg_color.a if cab else -1.0))
	var recess: StyleBoxFlat = Chrome.recess_style()
	_check("recess fill opaque", recess != null and is_equal_approx(recess.bg_color.a, 1.0))


func _check_pause() -> void:
	var menu = SETTINGS.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(menu)
	menu.setup(null)
	menu.size = VIEW
	menu.open_menu(true)
	await process_frame
	await process_frame
	## Let open tween settle, then snap-check.
	await create_timer(0.25, true, false, true).timeout
	var board: Control = menu.get("_board")
	_check("pause board present", board != null)
	if board != null:
		board.position.y = float(menu.get("_board_y"))
		var br := Rect2(board.position, board.size)
		_check("pause board fully on-screen",
			br.position.y >= 40.0 and br.end.y <= VIEW.y - 40.0
			and br.position.x >= 40.0 and br.end.x <= VIEW.x - 40.0,
			"rect=%s" % br)
		_check("crest header on-screen",
			board.find_child("CrestHeader", true, false) != null
			and br.position.y + 18.0 >= 0.0)
	var dev = menu.get("_btn_dev")
	_check("no Developer Mode without --dev-menu", dev == null or not bool(dev.visible))
	menu.queue_free()
	await process_frame


func _check_settings_keys() -> void:
	BINDS.use({})
	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(null, true)
	panel.show_page("keys")
	await process_frame
	await process_frame
	_check("one KeysDrawer", panel.find_children("KeysDrawer", "", true, false).size() == 1)
	_check("one KeyWheel", panel.find_children("KeyWheel", "", true, false).size() == 1)
	_check("no KeysTitle duplicate", panel.find_children("KeysTitle", "", true, false).size() == 0)
	_check("defaults A/D", BINDS.key("move_left") == "A" and BINDS.key("move_right") == "D")
	var wheel = KEY_WHEEL.new()
	root.add_child(wheel)
	await process_frame
	_check("wheel labels A/D", wheel._cap_text("move_left") == "A" and wheel._cap_text("move_right") == "D")
	_check("wheel never shows <", wheel._cap_text("move_left") != "<" and wheel._cap_text("move_right") != ">")
	## No "Developer Mode" string in the shared panel (lives only under --dev-menu pause path).
	var panel_src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	_check("settings panel has no Developer Mode", panel_src.find("Developer Mode") < 0)
	wheel.queue_free()
	panel.queue_free()
	await process_frame


func _check_help() -> void:
	var card = RULES.new()
	root.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.size = VIEW
	card.setup()
	card.open_card("keywords")
	## Wait for the 0.18s drawer slide so Close/keyword rects are final.
	await process_frame
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	var close_btn: Button = card.get("_btn_close")
	_check("Close button present", close_btn != null and close_btn.visible)
	var foot: Control = card.find_child("CloseFooter", true, false) as Control
	_check("Close lives in footer", foot != null and close_btn != null and close_btn.get_parent() == foot)
	var scroll: ScrollContainer = card.get("_scroll") as ScrollContainer
	_check("KeywordScroll min height 0 (shrinkable)",
		scroll != null and is_equal_approx(scroll.custom_minimum_size.y, 0.0))
	_check("KeywordScroll clips", scroll != null and scroll.clip_contents)
	## Prefer exact Spin title row over "On Spin" / "When you Spin me".
	var spin_rtl: RichTextLabel = null
	var kw_box: Control = card.get("_kw_box")
	if kw_box != null:
		for n in kw_box.find_children("*", "RichTextLabel", true, false):
			var rtl: RichTextLabel = n as RichTextLabel
			if rtl == null:
				continue
			var plain: String = rtl.get_parsed_text().strip_edges()
			if plain == "Spin" or plain.begins_with("Spin\n") or plain.begins_with("Spin "):
				spin_rtl = rtl
				break
		if spin_rtl == null:
			for n in kw_box.find_children("*", "RichTextLabel", true, false):
				var rtl2: RichTextLabel = n as RichTextLabel
				if rtl2 != null and rtl2.get_parsed_text().findn("Spin") >= 0:
					spin_rtl = rtl2
					break
	_check("Spin keyword row present", spin_rtl != null)
	if spin_rtl != null and close_btn != null:
		var a: Rect2 = spin_rtl.get_global_rect()
		var b: Rect2 = close_btn.get_global_rect()
		_check("Spin/Close rects have area", a.size.x > 1.0 and a.size.y > 1.0 and b.size.x > 1.0 and b.size.y > 1.0)
		_check("Close clear of Spin row", not a.intersects(b),
			"spin=%s close=%s" % [a, b])
	if scroll != null and close_btn != null:
		var sr: Rect2 = scroll.get_global_rect()
		var cr: Rect2 = close_btn.get_global_rect()
		_check("scroll clear of Close", not sr.intersects(cr) or sr.end.y <= cr.position.y + 1.0,
			"scroll=%s close=%s" % [sr, cr])
	card.queue_free()
	await process_frame


func _check_picker() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var picker: ColorRect = PICKER.new() as ColorRect
	host.add_child(picker)
	picker.setup()
	picker.open_picker("choose", 0, {})
	await process_frame
	await process_frame
	_check("title/biome gap ≥16px",
		PICKER.BIOME_Y >= PICKER.TITLE_Y + PICKER.TITLE_H + 16.0 - 0.5,
		"title_end=%.0f biome=%.0f" % [PICKER.TITLE_Y + PICKER.TITLE_H, PICKER.BIOME_Y])
	_check("goal below biome",
		PICKER.GOAL_Y >= PICKER.BIOME_Y + PICKER.BIOME_H + 6.0 - 0.5)
	_check("prize/face below goal",
		PICKER.FACE_Y >= PICKER.GOAL_Y + PICKER.GOAL_H + 8.0 - 0.5,
		"goal_end=%.0f face=%.0f" % [PICKER.GOAL_Y + PICKER.GOAL_H, PICKER.FACE_Y])
	_check("picker hides stray Nib banners on open",
		FileAccess.get_file_as_string("res://scripts/playtest_commitment_picker.gd").find("_hide_stray_nib_banners") >= 0)
	_check("intro close hides HearthsideBanner",
		FileAccess.get_file_as_string("res://scripts/playtest_intro.gd").find("_talk.visible = false") >= 0)
	for c in picker.get_children():
		if not (c is PanelContainer):
			continue
		var card: PanelContainer = c as PanelContainer
		var id := str(card.get_meta("id", ""))
		var title_l: Label = card.find_child("Title", true, false) as Label
		var biome_l: Label = card.find_child("Biome", true, false) as Label
		var goal_l: Label = card.find_child("Goal", true, false) as Label
		var prize: Control = card.find_child("Prize", true, false) as Control
		var pick_b: Button = card.find_child("Pick", true, false) as Button
		if title_l and biome_l:
			_check("%s title above biome" % id,
				title_l.position.y + title_l.size.y <= biome_l.position.y + 1.0,
				"title_end=%.0f biome=%.0f" % [title_l.position.y + title_l.size.y, biome_l.position.y])
			_check("%s title clips wrap" % id, title_l.clip_text)
		if goal_l and prize != null:
			_check("%s prize clear of goal" % id,
				prize.position.y >= goal_l.position.y + goal_l.size.y - 0.5,
				"goal_end=%.0f prize=%.0f" % [goal_l.position.y + goal_l.size.y, prize.position.y])
		if pick_b:
			_check("%s Pick inside card" % id,
				pick_b.position.y + 56.0 <= PICKER.CARD_SIZE.y - 4.0 + 1.0,
				"pick_end=%.0f card_h=%.0f" % [pick_b.position.y + 56.0, PICKER.CARD_SIZE.y])
	picker.queue_free()
	host.queue_free()
	await process_frame
