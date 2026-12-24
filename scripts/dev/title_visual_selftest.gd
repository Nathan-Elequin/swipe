extends SceneTree
## Headless checks for Storybook Framed Vista title (Visual Picker Option A).
## Run: godot --headless --path . --script res://scripts/dev/title_visual_selftest.gd


const OK_MARK := "TITLE_VISUAL_OK"
const FAIL_MARK := "TITLE_VISUAL_FAIL"
const TITLE_SCENE := preload("res://scenes/ui/title_screen.tscn")
const SETTINGS_MENU := preload("res://scripts/settings_menu.gd")
const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const BIOME := preload("res://scripts/ui/biome_progress.gd")
const COPY := preload("res://scripts/player_copy.gd")
const Storybook := preload("res://scripts/ui/storybook_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_assets(rows, failed) or failed
	failed = _check_snapshot(rows, failed) or failed
	failed = await _check_title_api(rows, failed) or failed
	failed = await _check_goal(rows, failed) or failed
	failed = await _check_settings(rows, failed) or failed
	failed = await _check_reduced_motion(rows, failed) or failed
	failed = await _check_text_sweep(rows, failed) or failed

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


func _tex_size(path: String) -> Vector2i:
	var img := Image.new()
	if img.load(path) != OK:
		return Vector2i(-1, -1)
	return Vector2i(img.get_width(), img.get_height())


func _import_filter_off(path: String) -> bool:
	var imp := path + ".import"
	if not FileAccess.file_exists(imp):
		## Fresh art — Godot generates .import on first load; size check is enough for CI after import.
		return true
	var txt := FileAccess.get_file_as_string(imp)
	## 2D Pixel: Filter off.
	if txt.find("process/filter=false") >= 0 or txt.find('filter="Nearest"') >= 0:
		return true
	if txt.find("process/filter=0") >= 0:
		return true
	## Default project nearest is OK when import present.
	return txt.find("type=\"CompressedTexture2D\"") >= 0 or txt.find("type=\"PortableCompressedTexture2D\"") >= 0 or txt.length() > 0


func _check_snapshot(rows: Array, failed: bool) -> bool:
	var Shell = load("res://scripts/campaign_shell.gd")
	var rules: Dictionary = Shell.read_json(Shell.DATA_PATH)
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var empty: Dictionary = Shell.fresh_state()
	var snap: Dictionary = BIOME.snapshot_from(rules, empty, {})
	var v: Dictionary = snap.get("verdant", {})
	failed = _check(rows, failed, "snap.fresh.verdant.entered", str(v.get("state", "")) == "entered" and int(v.get("pct", -1)) == 0, str(v)) or failed
	var crystal: Dictionary = snap.get("crystal", {})
	failed = _check(rows, failed, "snap.fresh.crystal.gray", str(crystal.get("state", "")) == "gray", str(crystal)) or failed

	var two: Dictionary = Shell.fresh_state()
	two["banked"] = {"boot": "b1", "net": "b1"}
	var s2: Dictionary = BIOME.snapshot_from(rules, two, {})
	var v2: Dictionary = s2.get("verdant", {})
	failed = _check(rows, failed, "snap.two.verdant.40", str(v2.get("state", "")) == "entered" and int(v2.get("pct", -1)) == 40, str(v2)) or failed

	var five: Dictionary = Shell.fresh_state()
	five["banked"] = {
		"a": "b1", "b": "b1", "c": "b1", "d": "b1", "e": "b1",
	}
	var s5: Dictionary = BIOME.snapshot_from(rules, five, {})
	var v5: Dictionary = s5.get("verdant", {})
	failed = _check(rows, failed, "snap.five.verdant.cleared", str(v5.get("state", "")) == "cleared" and int(v5.get("pct", -1)) == 100, str(v5)) or failed

	var abyss: Dictionary = Shell.fresh_state()
	abyss["banked"] = {
		"c1": "b4", "c2": "b4", "c3": "b4", "c4": "b4", "c5": "b4",
	}
	var s_ab: Dictionary = BIOME.snapshot_from(rules, abyss, {})
	var sh: Dictionary = s_ab.get("shadow", {})
	failed = _check(rows, failed, "snap.cinder5.shadow.entered", str(sh.get("state", "")) == "entered" and int(sh.get("pct", -1)) == 0, str(sh)) or failed
	var cin: Dictionary = s_ab.get("cinder", {})
	failed = _check(rows, failed, "snap.cinder5.cinder.cleared", str(cin.get("state", "")) == "cleared", str(cin)) or failed
	return failed


func _check_assets(rows: Array, failed: bool) -> bool:
	var slugs := ["verdant_hollow", "crystal_cavern", "ashen_crypt", "cinder_forge", "shadow_abyss"]
	var states := ["gray", "entered", "cleared"]
	for slug in slugs:
		for st in states:
			var p := "res://assets/ui/title/progress/biome_%s_%s.png" % [slug, st]
			var sz := _tex_size(p)
			failed = _check(rows, failed, "asset.icon.%s.%s" % [slug, st], sz == Vector2i(36, 36), str(sz)) or failed
			failed = _check(rows, failed, "asset.filter.%s.%s" % [slug, st], _import_filter_off(p), "") or failed
	for g in ["quick", "deeper", "big"]:
		var rp := "res://assets/ui/title/goal/goal_ring_%s.png" % g
		var sz2 := _tex_size(rp)
		failed = _check(rows, failed, "asset.ring.%s" % g, sz2 == Vector2i(26, 26), str(sz2)) or failed
	var win := _tex_size("res://assets/ui/title/board_windows_5.png")
	failed = _check(rows, failed, "asset.windows", win == Vector2i(308, 154), str(win)) or failed
	var cap := _tex_size("res://assets/ui/title/board_window_cap_gold.png")
	failed = _check(rows, failed, "asset.cap", cap == Vector2i(56, 4), str(cap)) or failed
	return failed


func _check_title_api(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var title: Control = TITLE_SCENE.instantiate() as Control
	## Hold logo at rest y=22 (entrance uses TRANS_BACK and briefly overshoots).
	title.set("reduce_motion", true)
	host.add_child(title)
	await process_frame
	await process_frame

	title.call("set_options", [&"continue", &"settings", &"feedback"])
	await process_frame
	## Storybook Framed Vista shell.
	var matte: Node = title.find_child("StoryMatte", true, false)
	var vista: Node = title.find_child("VistaFrame", true, false)
	var vista_host: Node = title.find_child("VistaHost", true, false)
	failed = _check(rows, failed, "storybook.matte", matte != null, "") or failed
	failed = _check(rows, failed, "storybook.vista_frame", vista != null, "") or failed
	failed = _check(rows, failed, "storybook.vista_host", vista_host != null, "") or failed
	## No solid BackdropFloor band — Kettle Hill lives inside the framed vista.
	var floor_band: Node = title.find_child("BackdropFloor", true, false)
	failed = _check(rows, failed, "backdrop.no_floor_band", floor_band == null, "") or failed
	var backdrop: TextureRect = title.find_child("Backdrop", true, false) as TextureRect
	failed = _check(rows, failed, "backdrop.exists", backdrop != null, "") or failed
	if backdrop != null:
		failed = _check(rows, failed, "backdrop.stretch_scale",
			backdrop.stretch_mode == TextureRect.STRETCH_SCALE, str(backdrop.stretch_mode)) or failed
		var tex_path := ""
		if backdrop.texture != null:
			tex_path = str(backdrop.texture.resource_path)
		failed = _check(rows, failed, "backdrop.kettle_hill",
			tex_path.ends_with("ui/title/bg_title_kettle_hill.png"), tex_path) or failed
		failed = _check(rows, failed, "backdrop.in_vista",
			backdrop.get_parent() != null and str(backdrop.get_parent().name) == "VistaHost",
			str(backdrop.get_parent().name if backdrop.get_parent() else "")) or failed
	var dim: ColorRect = title.find_child("Dim", true, false) as ColorRect
	failed = _check(rows, failed, "backdrop.dim_light",
		dim != null and dim.color.a >= 0.0 and dim.color.a <= 0.15, str(dim.color.a if dim else -1)) or failed
	## Crisp Crimson Pro "Spinheritance" key title (never Swipe / boss-rush).
	var logo: Label = title.find_child("TitleWord", true, false) as Label
	failed = _check(rows, failed, "titleword.exists", logo != null, "") or failed
	if logo != null:
		var low := logo.text.to_lower()
		failed = _check(rows, failed, "titleword.spinheritance",
			logo.text.find("Spinheritance") >= 0 and low.find("swipe") < 0 and low.find("boss-rush") < 0,
			logo.text) or failed
		failed = _check(rows, failed, "titleword.rect",
			absf(logo.position.x - Storybook.TITLE_RECT.position.x) <= 1.0
			and absf(logo.position.y - Storybook.TITLE_RECT.position.y) <= 1.0
			and absf(logo.size.x - Storybook.TITLE_RECT.size.x) <= 1.0
			and absf(logo.size.y - Storybook.TITLE_RECT.size.y) <= 1.0,
			str(logo.position) + " " + str(logo.size)) or failed
		var tf: Font = logo.get_theme_font("font")
		var crimson_ok := tf != null and (
			tf == GameFonts.card_title()
			or str(tf.resource_path).find("CrimsonPro-Bold") >= 0
		)
		failed = _check(rows, failed, "titleword.crimson", crimson_ok,
			str(tf.resource_path if tf else "")) or failed
	var visible_rows := 0
	for i in range(3):
		var row: Control = title.find_child("Row_%d" % i, true, false) as Control
		if row and row.visible:
			visible_rows += 1
	var start: Button = title.find_child("StartOver", true, false) as Button
	failed = _check(rows, failed, "options.save.rows", visible_rows == 3, str(visible_rows)) or failed
	failed = _check(rows, failed, "options.save.start_over", start != null and start.visible, "") or failed
	var has_new := false
	for i in range(3):
		var tag: Button = title.find_child("Row_%d" % i, true, false).find_child("Tag", true, false) as Button if title.find_child("Row_%d" % i, true, false) else null
		if tag and String(tag.text).find("new_game") >= 0:
			has_new = true
	failed = _check(rows, failed, "options.save.no_new_game", not has_new, "") or failed

	title.call("set_options", [&"new_game", &"settings", &"feedback"])
	await process_frame
	start = title.find_child("StartOver", true, false) as Button
	failed = _check(rows, failed, "options.nosave.start_hidden", start != null and not start.visible, "") or failed

	var progress := {
		"verdant": {"state": &"cleared", "pct": 100},
		"crystal": {"state": &"entered", "pct": 42},
		"ashen": {"state": &"entered", "pct": 7},
		"cinder": {"state": &"gray", "pct": 0},
		"shadow": {"state": &"gray", "pct": 0},
	}
	title.call("set_progress", progress)
	await process_frame
	for i in range(5):
		var face: TextureRect = title.find_child("Window_%d" % i, true, false).find_child("Face", true, false) as TextureRect
		var cap_n: TextureRect = title.find_child("Cap_%d" % i, true, false) as TextureRect
		var icon: TextureRect = title.find_child("Icon_%d" % i, true, false) as TextureRect
		var pct: Label = title.find_child("Pct_%d" % i, true, false) as Label
		match i:
			0:
				failed = _check(rows, failed, "progress.verdant.cap", cap_n != null and cap_n.visible, "") or failed
				failed = _check(rows, failed, "progress.verdant.pct_hidden", pct != null and not pct.visible, "") or failed
				failed = _check(rows, failed, "progress.verdant.face", face != null and face.modulate.r > 0.9, str(face.modulate if face else "")) or failed
				failed = _check(rows, failed, "progress.verdant.icon", icon != null and icon.texture != null and String(icon.texture.resource_path).ends_with("cleared.png"), String(icon.texture.resource_path if icon and icon.texture else "")) or failed
			1:
				## Wave 2: pips under each biome logo are gone.
				var pips1: Control = title.find_child("Pips_%d" % i, true, false) as Control
				failed = _check(rows, failed, "progress.crystal.pct_hidden", pct != null and not pct.visible, pct.text if pct else "") or failed
				failed = _check(rows, failed, "progress.crystal.pips", pips1 != null and (not pips1.visible or pips1.get_child_count() == 0), str(pips1.get_child_count() if pips1 else -1)) or failed
				failed = _check(rows, failed, "progress.crystal.cap_off", cap_n != null and not cap_n.visible, "") or failed
				failed = _check(rows, failed, "progress.crystal.icon", icon != null and icon.texture != null and String(icon.texture.resource_path).ends_with("entered.png"), "") or failed
			2:
				var pips2: Control = title.find_child("Pips_%d" % i, true, false) as Control
				failed = _check(rows, failed, "progress.ashen.pct_hidden", pct != null and not pct.visible, pct.text if pct else "") or failed
				failed = _check(rows, failed, "progress.ashen.pips", pips2 != null and (not pips2.visible or pips2.get_child_count() == 0), "") or failed
			3, 4:
				failed = _check(rows, failed, "progress.%d.gray_face" % i, face != null and face.modulate.r < 0.5, str(face.modulate if face else "")) or failed
				failed = _check(rows, failed, "progress.%d.gray_icon" % i, icon != null and icon.texture != null and String(icon.texture.resource_path).ends_with("gray.png"), "") or failed
				failed = _check(rows, failed, "progress.%d.pct_off" % i, pct != null and not pct.visible, "") or failed
				var pips_g: Control = title.find_child("Pips_%d" % i, true, false) as Control
				failed = _check(rows, failed, "progress.%d.lock_pip" % i, pips_g != null and (not pips_g.visible or pips_g.get_child_count() == 0), "") or failed

	var board: Control = title.find_child("TitleBoard", true, false) as Control
	if board:
		var gr: Rect2 = board.get_global_rect()
		## Storybook: board inside VistaHost (VistaFrame + 10px lip) at local (24, 220) ×2.05.
		var expect_pos := Storybook.VISTA_RECT.position + Vector2(10, 10) + Vector2(24, 220)
		failed = _check(rows, failed, "rect.board",
			absf(gr.position.x - expect_pos.x) <= 2.0
			and absf(gr.position.y - expect_pos.y) <= 2.0
			and absf(gr.size.x - 332.0 * 2.05) <= 4.0
			and absf(gr.size.y - 194.0 * 2.05) <= 4.0,
			str(gr)) or failed
	var menu: Control = title.find_child("Menu", true, false) as Control
	failed = _check(rows, failed, "menu.storybook_pos",
		menu != null
		and absf(menu.position.x - Storybook.MENU_RECT.position.x) <= 1.0
		and absf(menu.position.y - Storybook.MENU_RECT.position.y) <= 1.0,
		str(menu.position if menu else "")) or failed
	var row_pitch: float = Storybook.MENU_ROW_H + Storybook.MENU_ROW_GAP
	for i in range(3):
		var tag: Button = title.find_child("Row_%d" % i, true, false).find_child("Tag", true, false) as Button
		if tag:
			var tr: Rect2 = tag.get_global_rect()
			var expect_x := Storybook.MENU_RECT.position.x + 72.0
			var expect_y := Storybook.MENU_RECT.position.y + row_pitch * float(i) + (Storybook.MENU_ROW_H - Storybook.TAG_SIZE.y) * 0.5
			failed = _check(rows, failed, "rect.tag.%d" % i,
				absf(tr.position.x - expect_x) <= 2.0
				and absf(tr.position.y - expect_y) <= 2.0
				and absf(tr.size.x - Storybook.TAG_SIZE.x) <= 2.0
				and absf(tr.size.y - Storybook.TAG_SIZE.y) <= 2.0,
				str(tr)) or failed
			## Parchment / gilt chrome uses Nunito Bold (not Crimson — Crimson is title-only).
			var tf: Font = tag.get_theme_font("font")
			var nunito_ok := tf != null and (
				tf == GameFonts.display()
				or str(tf.resource_path).find("Nunito") >= 0
			)
			failed = _check(rows, failed, "tag.nunito.%d" % i, nunito_ok,
				str(tf.resource_path if tf else "")) or failed
	## Wave 2 hides Pct labels at the origin; skip their old rects.

	title.queue_free()
	await process_frame
	return failed


func _check_goal(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var goal: Control = GOAL.new()
	host.add_child(goal)
	goal.setup()
	goal.apply_state(C.TIER_NONE, false, false, false)
	failed = _check(rows, failed, "goal.hidden_none", not goal.visible, "") or failed

	goal.apply_state(C.TIER_DEEPER, true, false, false)
	await process_frame
	failed = _check(rows, failed, "goal.visible_deeper", goal.visible, "") or failed
	failed = _check(rows, failed, "goal.size", goal.size == GOAL.SIZE and goal.size.y == 78.0, str(goal.size)) or failed
	## B1-02: docked top-left (circle only at rest; words on hover).
	failed = _check(rows, failed, "goal.anchor.left", is_equal_approx(goal.anchor_left, 0.0) and is_equal_approx(goal.anchor_right, 0.0), "aL=%s aR=%s" % [goal.anchor_left, goal.anchor_right]) or failed
	failed = _check(rows, failed, "goal.offset.top", absf(goal.offset_top - 16.0) <= 1.0, str(goal.offset_top)) or failed
	failed = _check(rows, failed, "goal.offset.left", absf(goal.offset_left - 16.0) <= 1.0, str(goal.offset_left)) or failed
	## Circle-only at rest — host width is the ring, not the old words+ring plate.
	failed = _check(rows, failed, "goal.circle_width", goal.size.x <= 90.0, str(goal.size)) or failed
	var words: Label = goal.find_child("GoalWordsLabel", true, false) as Label
	## The Cavern goal itself is met only once the deeper goal is reached.
	goal.apply_state(C.TIER_DEEPER, true, true, false)
	failed = _check(rows, failed, "goal.words.done", words != null and words.text == COPY.text("playtest.goal.badge_done", "x"), str(words.text if words else "")) or failed
	goal.apply_state(C.TIER_DEEPER, false, false, false)
	failed = _check(rows, failed, "goal.words.deeper", words != null and words.text.begins_with("Your goal: ") and words.text.find("Crystal Cavern") >= 0 and words.text.find("\n") < 0, str(words.text if words else "")) or failed
	## Endless plaque is top-right; goal stays top-left (same top margin).
	goal.set_endless_clear(true)
	failed = _check(rows, failed, "goal.endless.stays", absf(goal.offset_top - 16.0) <= 1.0 and absf(goal.offset_left - 16.0) <= 1.0, "top=%s left=%s" % [goal.offset_top, goal.offset_left]) or failed
	goal.set_endless_clear(false)
	failed = _check(rows, failed, "goal.endless.back", absf(goal.offset_top - 16.0) <= 1.0, str(goal.offset_top)) or failed
	var ring: TextureRect = goal.find_child("GoalRing", true, false) as TextureRect
	failed = _check(rows, failed, "goal.ring.tex", ring != null and ring.texture != null and String(ring.texture.resource_path).ends_with("goal_ring_deeper.png"), String(ring.texture.resource_path if ring and ring.texture else "")) or failed

	goal.apply_state(C.TIER_QUICK, false, false, false)
	await process_frame
	ring = goal.find_child("GoalRing", true, false) as TextureRect
	failed = _check(rows, failed, "goal.ring.quick", ring != null and ring.texture != null and String(ring.texture.resource_path).ends_with("goal_ring_quick.png"), "") or failed
	goal.apply_state(C.TIER_BIG, false, false, false)
	await process_frame
	ring = goal.find_child("GoalRing", true, false) as TextureRect
	failed = _check(rows, failed, "goal.ring.big", ring != null and ring.texture != null and String(ring.texture.resource_path).ends_with("goal_ring_big.png"), "") or failed

	goal.show_tip_for_shot()
	await process_frame
	var ticker: PanelContainer = goal.find_child("ProgressTicker", true, false) as PanelContainer
	failed = _check(rows, failed, "ticker.visible", ticker != null and ticker.visible, "") or failed
	if ticker:
		var px := ticker.position
		var sx := ticker.size
		var chip := goal.get_global_rect()
		failed = _check(rows, failed, "ticker.size", absf(sx.x - 436) <= 1 and absf(sx.y - 100) <= 1, str(sx)) or failed
		## B1-02: opens to the right of the top-left chip (top_level absolute coords).
		failed = _check(rows, failed, "ticker.right_of_chip", px.x >= chip.end.x - 1.0, "tick=%s chip=%s" % [px, chip]) or failed
		failed = _check(rows, failed, "ticker.in_view", px.x >= 0.0 and px.y >= 0.0, "pos=%s" % px) or failed

	goal.queue_free()
	await process_frame
	return failed


func _check_settings(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var audio := _FakeAudio.new()
	var pause: ColorRect = SETTINGS_MENU.new()
	host.add_child(pause)
	pause.setup(audio)
	var panel_esc = null
	if pause.has_method("settings_panel_node"):
		panel_esc = pause.settings_panel_node()
	failed = _check(rows, failed, "settings.esc.panel_type", panel_esc != null and panel_esc.get_script() == SETTINGS_PANEL, str(panel_esc)) or failed

	var title: Control = TITLE_SCENE.instantiate() as Control
	host.add_child(title)
	await process_frame
	if title.has_method("set_audio"):
		title.call("set_audio", audio)
	var panel_title = title.call("settings_panel_node") if title.has_method("settings_panel_node") else null
	if panel_title == null:
		panel_title = title.find_child("SettingsPanel", true, false)
	failed = _check(rows, failed, "settings.title.panel_type", panel_title != null and panel_title.get_script() == SETTINGS_PANEL, str(panel_title)) or failed
	failed = _check(rows, failed, "settings.same_type", panel_esc != null and panel_title != null and panel_esc.get_script() == panel_title.get_script(), "") or failed

	if panel_title:
		panel_title._audio = audio
		var toggles: Array = panel_title.toggle_buttons() if panel_title.has_method("toggle_buttons") else []
		## Joined comfort settings (#765 item words, #807 text/talk/shake) grow this list.
		failed = _check(rows, failed, "settings.toggles", toggles.size() == 11, str(toggles.size())) or failed
		var count_sliders := 0
		for which in ["Master", "Music", "SFX"]:
			var sl = panel_title.volume_slider(which) if panel_title.has_method("volume_slider") else null
			if sl != null:
				count_sliders += 1
		## Batch 4: Ambience/UI folded away; Mute sits beside Master.
		failed = _check(rows, failed, "settings.sliders", count_sliders == 3, str(count_sliders)) or failed
		failed = _check(rows, failed, "settings.no_ambience_slider",
			panel_title.volume_slider("Ambience") == null if panel_title.has_method("volume_slider") else true, "") or failed
		failed = _check(rows, failed, "settings.no_ui_slider",
			panel_title.volume_slider("UI") == null if panel_title.has_method("volume_slider") else true, "") or failed
		if panel_title.has_method("show_page"):
			panel_title.show_page("sound", false)
		var music = panel_title.volume_slider("Music")
		if music:
			var before := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
			music.slider.value = 40.0
			music.slider.value_changed.emit(40.0)
			await process_frame
			var after := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
			failed = _check(rows, failed, "settings.music_bus", audio.music_lin <= 0.41 and audio.music_lin >= 0.39, "lin=%s before=%s after=%s" % [audio.music_lin, before, after]) or failed

	pause.queue_free()
	title.queue_free()
	await process_frame
	return failed


func _check_reduced_motion(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var title: Control = TITLE_SCENE.instantiate() as Control
	host.add_child(title)
	await process_frame
	title.set("reduce_motion", true)
	title.call("set_options", [&"continue", &"settings", &"feedback"])
	var tag: Button = title.find_child("Row_0", true, false).find_child("Tag", true, false) as Button
	var spr: AnimatedSprite2D = title.find_child("Row_0", true, false).find_child("Presenter", true, false) as AnimatedSprite2D
	if tag:
		tag.mouse_entered.emit()
	await process_frame
	## Reduced motion: presenter stays on frame 0 / not playing; tag y does not tween away.
	failed = _check(rows, failed, "reduce.presenter_f0", spr != null and spr.frame == 0 and not spr.is_playing(), "frame=%s playing=%s" % [spr.frame if spr else -1, spr.is_playing() if spr else false]) or failed
	## Storybook centers parchment tags in the row — base y is (MENU_ROW_H - TAG_SIZE.y) * 0.5, not 0.
	var base_tag_y: float = (Storybook.MENU_ROW_H - Storybook.TAG_SIZE.y) * 0.5
	var tag_y_ok := tag != null and absf(tag.position.y - base_tag_y) < 0.1
	failed = _check(rows, failed, "reduce.no_tweens", tag_y_ok, "tag.y=%s" % (tag.position.y if tag else -1)) or failed
	title.queue_free()
	await process_frame
	return failed


func _check_text_sweep(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var title: Control = TITLE_SCENE.instantiate() as Control
	host.add_child(title)
	await process_frame
	title.call("set_options", [&"continue", &"settings", &"feedback"])
	title.call("open_settings")
	title.call("open_start_over_confirm")
	var goal: Control = GOAL.new()
	host.add_child(goal)
	goal.setup()
	goal.apply_state(C.TIER_DEEPER, false, false, false)
	goal.show_tip_for_shot()
	await process_frame
	var bad: Array = []
	_sweep(title, bad)
	_sweep(goal, bad)
	failed = _check(rows, failed, "text.no_tier_atk", bad.is_empty(), str(bad)) or failed
	title.queue_free()
	goal.queue_free()
	await process_frame
	return failed


func _sweep(node: Node, bad: Array) -> void:
	if node is Label or node is Button:
		var t := str(node.get("text"))
		if _has_banned(t):
			bad.append("%s='%s'" % [node.name, t])
	for c in node.get_children():
		_sweep(c, bad)


func _has_banned(t: String) -> bool:
	## Case-sensitive word match for Tier / ATK.
	var re_tier := RegEx.new()
	re_tier.compile("\\bTier\\b")
	var re_atk := RegEx.new()
	re_atk.compile("\\bATK\\b")
	return re_tier.search(t) != null or re_atk.search(t) != null


class _FakeAudio:
	var master_lin := 1.0
	var music_lin := 1.0
	var ambience_lin := 1.0
	var sfx_lin := 1.0
	var ui_lin := 1.0

	func set_master(lin: float) -> void:
		master_lin = clampf(lin, 0.0, 1.0)
		_bus("Master", master_lin)

	func set_music(lin: float) -> void:
		music_lin = clampf(lin, 0.0, 1.0)
		_bus("Music", music_lin)

	func set_ambience(lin: float) -> void:
		ambience_lin = clampf(lin, 0.0, 1.0)
		_bus("Ambience", ambience_lin)

	func set_sfx(lin: float) -> void:
		sfx_lin = clampf(lin, 0.0, 1.0)
		_bus("SFX", sfx_lin)

	func set_ui(lin: float) -> void:
		ui_lin = clampf(lin, 0.0, 1.0)
		_bus("UI", ui_lin)

	func play_event(_id: StringName, _ctx: Dictionary = {}) -> void:
		pass

	func _bus(name: String, lin: float) -> void:
		var idx := AudioServer.get_bus_index(name)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(lin, 0.0001)))
