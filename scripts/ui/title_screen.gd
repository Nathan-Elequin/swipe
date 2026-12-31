extends Control
## Storybook Framed Vista title (Visual Picker Option A, locked Dec 24 2026).
## Ornate warm storybook matte + living vista + Crimson "Spinheritance" + parchment/gilt
## button stack. Visual API only — Spin owns flow / saves / cutscene triggers.

signal option_focused(id: StringName)
signal option_activated(id: StringName)

const COPY := preload("res://scripts/player_copy.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const BIOME := preload("res://scripts/ui/biome_progress.gd")
const PRESENTERS := preload("res://scripts/ui/title_presenters.gd")
const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const CREDITS_CARD := preload("res://scripts/ui/credits_card.gd")
const CODESIGNER_ROOM := preload("res://scripts/cabin/room_codesigner.gd")
const Storybook := preload("res://scripts/ui/storybook_chrome.gd")
const PRESENT_FRAME_COUNT := 6

const FONT_TITLE := "res://assets/ui/fonts/Nunito-Bold.ttf"
const FONT_SEMI := "res://assets/ui/fonts/Nunito-SemiBold.ttf"
const FONT_REG := "res://assets/ui/fonts/Nunito-Regular.ttf"
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

const SLUGS: Array[String] = ["verdant", "crystal", "ashen", "cinder", "shadow"]
const LEG := preload("res://scripts/ui/text_legibility.gd")
const CREAM := Color("f4ede3")
## Cause 9: was #8a7f70 (washed on dark wood) — soft cream still secondary, still crisp.
const MUTED := Color("e2d4bc")
const GOLD := Color("e8c36a")
const INK := Color("100e0c")

var preview_mode: bool = false
var reduce_motion: bool = false
var _audio = null

var _board: Control
var _windows: Array = [] ## Face TextureRects
var _caps: Array = []
var _icons: Array = []
var _pcts: Array = []
var _names: Array = []
var _twinkles: Array = [] ## per-window Array of Sprite2D
var _emblems: Array = [] ## per-window AnimatedSprite2D (or null)
var _title_word: Label ## Storybook: Crimson Pro "Spinheritance" key title
var _menu: Control
var _rows: Array = [] ## {id, row, tag, presenter, idle_frames, present_frames}
var _preview_bg: TextureRect
var _preview_bg_next: TextureRect
var _preview_tw: Tween
var _snippet_tw: Tween
var _active_biome: String = ""
var _pip_hosts: Array = [] ## Control hosts replacing obsolete % labels
var _start_over: Button
var _credits_link: Button
var _credits_card = null
var _codesigner_hall = null
var _start_underline: ColorRect
## Small link under Start over: plays Nib's tutorial again (only with a save).
var _replay_tut: Button
var _replay_underline: ColorRect
var _nib: TextureRect
var _nib_halo: CanvasItem
var _nib_base_y: float = 624.0
var _title_breath: Tween
var _nib_bob: Tween
var _nib_halo_tw: Tween
var _settings_host: Control
var _settings_panel
var _confirm_layer: Control
var _focus_id: StringName = &""
var _option_ids: Array[StringName] = []
var _built: bool = false
var _press: Label ## teaser compat (hidden by default)
var _title_entrance_done: bool = false
var _vista_host: Control ## Clipped living vista inside the storybook frame
var _vista_frame: Control
var _story_matte: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if not _built:
		_build()
	if preview_mode:
		_apply_preview_mode()
	## Stub defaults so the game boots usable without Spin wiring.
	if _option_ids.is_empty():
		set_options([&"new_game", &"settings", &"matchup", &"feedback"])
	set_progress(BIOME.snapshot())


func set_audio(audio) -> void:
	_audio = audio
	## The panel is built in _ready, before this is called: rebind it, or its volume
	## sliders and Fight speed row silently do nothing on the title screen.
	if _settings_panel and _settings_panel.has_method("set_audio"):
		_settings_panel.set_audio(audio)


func set_press_visible(on: bool) -> void:
	## Teaser / intro compat — Living trophy room has no PRESS START strip.
	if _press:
		_press.visible = on


func set_options(ids: Array) -> void:
	_option_ids.clear()
	for raw in ids:
		_option_ids.append(StringName(str(raw)))
	if not _built:
		return
	var show_start := false
	var show_tut := false
	## Up to 4 parchment rows from the first non-link ids (start_over / tutorial stay links).
	var row_ids: Array[StringName] = []
	for id in _option_ids:
		if id == &"start_over":
			show_start = true
			continue
		if id == &"tutorial":
			show_tut = true
			continue
		if id == &"continue" or id == &"descent":
			show_start = true
		if row_ids.size() < _rows.size():
			row_ids.append(id)
	for i in range(_rows.size()):
		if i < row_ids.size():
			_configure_row(i, row_ids[i])
			(_rows[i]["row"] as Control).visible = true
		else:
			(_rows[i]["row"] as Control).visible = false
	if _start_over:
		_start_over.visible = show_start and not preview_mode
		_start_underline.visible = false
	if _replay_tut:
		_replay_tut.visible = show_tut and not preview_mode
		_replay_underline.visible = false


func set_progress(p: Dictionary) -> void:
	if not _built:
		return
	for i in range(SLUGS.size()):
		var slug: String = SLUGS[i]
		var row: Dictionary = p.get(slug, {"state": &"gray", "pct": 0})
		if typeof(row) != TYPE_DICTIONARY:
			row = {"state": &"gray", "pct": 0}
		var state: StringName = StringName(str(row.get("state", "gray")))
		var pct: int = int(row.get("pct", 0))
		var filled: int = int(row.get("filled", int(round(float(pct) * 0.05))))
		var quota: int = int(row.get("quota", 5))
		_apply_window(i, slug, state, pct, filled, quota)


func open_settings() -> void:
	if _settings_host == null:
		return
	_settings_host.visible = true
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("main", false)
	_apply_settings_plaque()
	if _settings_panel and _settings_panel.has_method("sync_from_audio"):
		_settings_panel.sync_from_audio()
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")


func close_settings() -> void:
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("main", false)
	if _settings_host:
		_settings_host.visible = false


func open_start_over_confirm() -> void:
	if _confirm_layer == null or preview_mode:
		return
	_confirm_layer.visible = true
	_confirm_layer.modulate.a = 1.0
	if reduce_motion:
		pass
	else:
		var dim: ColorRect = _confirm_layer.get_node_or_null("Dim") as ColorRect
		var panel: Control = _confirm_layer.get_node_or_null("Panel") as Control
		if dim:
			dim.color.a = 0.0
		if panel:
			panel.modulate.a = 0.0
			panel.scale = Vector2(0.96, 0.96)
		var tw := create_tween().bind_node(self)
		if dim:
			tw.tween_property(dim, "color:a", 0.6, 0.14).set_trans(Tween.TRANS_LINEAR)
		if panel:
			tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.14)
			tw.parallel().tween_property(panel, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.confirm_open")
	var keep: Button = _confirm_layer.find_child("Keep", true, false) as Button
	if keep:
		keep.grab_focus()


func close_start_over_confirm() -> void:
	if _confirm_layer:
		_confirm_layer.visible = false


func settings_panel_node():
	return _settings_panel


func _apply_settings_plaque() -> void:
	if _settings_host == null:
		return
	var plaque: Label = _settings_host.get_node_or_null("Plaque") as Label
	if plaque == null:
		return
	var p := ""
	if _settings_panel != null and _settings_panel.has_method("page"):
		p = str(_settings_panel.page())
	match p:
		"sound":
			plaque.visible = true
			plaque.text = COPY.text("settings.sound", "Sound Settings")
		"video":
			plaque.visible = true
			plaque.text = COPY.text("settings.video", "Video Settings")
		"keys":
			## Single title for keys: plaque names the page; drawer has no second KeysTitle.
			plaque.visible = true
			plaque.text = COPY.text("settings.keys", "Key Bindings")
		_:
			plaque.visible = true
			## pause.settings is the Pause crest ("Paused"); Settings chrome uses this key.
			plaque.text = COPY.text("title.menu.settings", "Settings")


func _build() -> void:
	_built = true
	_add_storybook_shell()
	_add_backdrop()
	_add_board()
	_add_board_labels()
	_add_title_word()
	_add_menu()
	_add_start_over()
	_add_replay_tutorial()
	_add_credits_link()
	_add_nib()
	_add_settings_screen()
	_add_confirm()
	## Hidden teaser press label for API compat.
	_press = Label.new()
	_press.name = "PressStart"
	_press.visible = false
	_press.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_press)


## Option A shell: warm ground + storybook matte + gilt-framed vista port.
func _add_storybook_shell() -> void:
	var ground := ColorRect.new()
	ground.name = "StoryGround"
	ground.color = Storybook.GROUND
	ground.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)

	_story_matte = PanelContainer.new()
	_story_matte.name = "StoryMatte"
	_story_matte.add_theme_stylebox_override("panel", Storybook.matte_style())
	_story_matte.position = Vector2(Storybook.MATTE_INSET, Storybook.MATTE_INSET)
	_story_matte.size = Vector2(
		Storybook.DESIGN.x - Storybook.MATTE_INSET * 2.0,
		Storybook.DESIGN.y - Storybook.MATTE_INSET * 2.0
	)
	_story_matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_story_matte)

	_vista_frame = Control.new()
	_vista_frame.name = "VistaFrame"
	_vista_frame.position = Storybook.VISTA_RECT.position
	_vista_frame.size = Storybook.VISTA_RECT.size
	_vista_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vista_frame)

	var chrome := Panel.new()
	chrome.name = "VistaChrome"
	chrome.add_theme_stylebox_override("panel", Storybook.vista_frame_style())
	chrome.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista_frame.add_child(chrome)

	## Inset by the gilt lip so the living plate sits inside the ornate frame.
	const LIP := 10.0
	_vista_host = Control.new()
	_vista_host.name = "VistaHost"
	_vista_host.position = Vector2(LIP, LIP)
	_vista_host.size = Storybook.VISTA_RECT.size - Vector2(LIP * 2.0, LIP * 2.0)
	_vista_host.clip_contents = true
	_vista_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista_frame.add_child(_vista_host)


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path) as Font
	return ThemeDB.fallback_font


func _add_backdrop() -> void:
	## Living vista fills the storybook window (Kettle Hill plate). Settings keeps its own.
	var host: Control = _vista_host if _vista_host != null else self
	var bg := TextureRect.new()
	bg.name = "Backdrop"
	bg.texture = _tex("res://assets/ui/title/bg_title_kettle_hill.png")
	bg.texture_filter = TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	## Cover the vista window; nearest keep-aspect-covered would letterbox — scale fills.
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bg)
	## Biome preview layers sit under the dim so the strip click can cross-dissolve.
	_preview_bg = TextureRect.new()
	_preview_bg.name = "BiomePreviewA"
	_preview_bg.texture_filter = TEXTURE_FILTER_NEAREST
	_preview_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_preview_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_bg.modulate.a = 0.0
	host.add_child(_preview_bg)
	_preview_bg_next = TextureRect.new()
	_preview_bg_next.name = "BiomePreviewB"
	_preview_bg_next.texture_filter = TEXTURE_FILTER_NEAREST
	_preview_bg_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_bg_next.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_bg_next.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_preview_bg_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_bg_next.modulate.a = 0.0
	host.add_child(_preview_bg_next)
	var dim := ColorRect.new()
	dim.name = "Dim"
	## Light scrim only — night scene already reads dark; old ~52% muddied it.
	dim.color = Color(0.043, 0.035, 0.031, 0.08)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(dim)


func _add_board() -> void:
	_board = Control.new()
	_board.name = "TitleBoard"
	## Storybook: biome strip sits inside the living vista (lower-left), translucent so
	## the framed hill still reads. Scale tuned for the 1120×700 vista window.
	_board.position = Vector2(24, 220)
	_board.size = Vector2(332, 194)
	_board.scale = Vector2(2.05, 2.05)
	_board.modulate = Color(1, 1, 1, 0.86)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host: Control = _vista_host if _vista_host != null else self
	host.add_child(_board)

	for i in range(5):
		var win := Control.new()
		win.name = "Window_%d" % i
		win.position = Vector2(12 + 63 * i, 22)
		win.size = Vector2(56, 154)
		win.clip_contents = true
		## Wave 2: real-time hover (no click) — flash + swirl + cross-dissolve backdrop.
		win.mouse_filter = Control.MOUSE_FILTER_STOP
		win.mouse_default_cursor_shape = Control.CURSOR_ARROW
		win.mouse_entered.connect(_on_biome_hover.bind(i, true))
		win.mouse_exited.connect(_on_biome_hover.bind(i, false))
		_board.add_child(win)
		var face := TextureRect.new()
		face.name = "Face"
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP
		face.texture_filter = TEXTURE_FILTER_NEAREST
		## Batch-2 pane dioramas are native 56×154 (one per window). Fallback: crop face_bg_*.
		face.position = Vector2(0, 0)
		face.size = Vector2(56, 154)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.add_child(face)
		_windows.append(face)

		var cap := TextureRect.new()
		cap.name = "Cap_%d" % i
		cap.texture = _tex("res://assets/ui/title/board_window_cap_gold.png")
		cap.texture_filter = TEXTURE_FILTER_NEAREST
		cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cap.stretch_mode = TextureRect.STRETCH_KEEP
		cap.position = Vector2(12 + 63 * i, 22)
		cap.size = Vector2(56, 4)
		cap.visible = false
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(cap)
		_caps.append(cap)

	var windows := TextureRect.new()
	windows.name = "Windows"
	windows.texture = _tex("res://assets/ui/title/board_windows_5.png")
	windows.texture_filter = TEXTURE_FILTER_NEAREST
	windows.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	windows.stretch_mode = TextureRect.STRETCH_KEEP
	windows.position = Vector2(12, 22)
	windows.size = Vector2(308, 154)
	windows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(windows)

	var frame := TextureRect.new()
	frame.name = "Frame"
	frame.texture = _tex("res://assets/ui/trophy_board/board_frame.png")
	frame.texture_filter = TEXTURE_FILTER_NEAREST
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.position = Vector2.ZERO
	frame.size = Vector2(332, 194)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(frame)

	var trim := TextureRect.new()
	trim.name = "Trim"
	trim.texture = _tex("res://assets/ui/trophy_board/board_trim_gold.png")
	trim.texture_filter = TEXTURE_FILTER_NEAREST
	trim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trim.stretch_mode = TextureRect.STRETCH_SCALE
	trim.position = Vector2.ZERO
	trim.size = Vector2(332, 194)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(trim)

	for i in range(5):
		var icon := TextureRect.new()
		icon.name = "Icon_%d" % i
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.position = Vector2(22 + 63 * i, 130)
		icon.size = Vector2(36, 36)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(icon)
		_icons.append(icon)
		_twinkles.append([])
		_emblems.append(null)


func _add_board_labels() -> void:
	var labels := Control.new()
	labels.name = "BoardLabels"
	labels.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Labels stay in screen space (not scaled with TitleBoard) so Nunito stays crisp.
	add_child(labels)
	var font_semi := _font(FONT_SEMI)
	## Board lives inside VistaHost (VistaFrame + 10px lip) at local (24, 220) ×2.05.
	var board_screen := Storybook.VISTA_RECT.position + Vector2(10, 10) + Vector2(24, 220)
	var board_scale := 2.05
	for i in range(5):
		## Pct_* kept for selftests; Wave 2 hides pips under each biome logo.
		var pct := Label.new()
		pct.name = "Pct_%d" % i
		pct.visible = false
		pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		labels.add_child(pct)
		_pcts.append(pct)

		var pip_host := HBoxContainer.new()
		pip_host.name = "Pips_%d" % i
		pip_host.visible = false
		pip_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		labels.add_child(pip_host)
		_pip_hosts.append(pip_host)

		## Biome title near the bottom of each pane (screen-space, not inside scaled board).
		var nm := Label.new()
		nm.name = "Name_%d" % i
		var col_x: float = board_screen.x + (12.0 + 63.0 * float(i)) * board_scale
		var col_w: float = 56.0 * board_scale
		nm.position = Vector2(col_x - 8.0, board_screen.y + (22.0 + 118.0) * board_scale)
		nm.size = Vector2(col_w + 16.0, 28)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.add_theme_font_override("font", font_semi)
		nm.add_theme_font_size_override("font_size", LEG.FLOOR_BODY)
		nm.add_theme_color_override("font_color", MUTED)
		nm.add_theme_color_override("font_outline_color", INK)
		nm.add_theme_constant_override("outline_size", 3)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key := "biome.name.%s" % SLUGS[i]
		nm.text = COPY.text(key, "")
		labels.add_child(nm)
		_names.append(nm)


func _add_title_word() -> void:
	## Storybook key title: crisp Crimson Pro "Spinheritance" above the framed vista.
	## Never "Swipe" / "boss-rush". Copy key title.overlay resolves to {game_title}.
	_title_word = Label.new()
	_title_word.name = "TitleWord"
	_title_word.position = Storybook.TITLE_RECT.position
	_title_word.size = Storybook.TITLE_RECT.size
	_title_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_word.pivot_offset = _title_word.size * 0.5
	var title_txt := COPY.text("title.overlay", "Spinheritance")
	## Guard against leftover internal names in copy fallbacks.
	if title_txt.strip_edges() == "" or title_txt.to_lower().find("swipe") >= 0 or title_txt.to_lower().find("boss-rush") >= 0:
		title_txt = "Spinheritance"
	_title_word.text = title_txt
	Storybook.dress_game_title(_title_word, Storybook.TITLE_FONT_PX)
	## Lock the storybook title slot so font metrics cannot grow the Label past TITLE_RECT.
	_title_word.custom_minimum_size = Storybook.TITLE_RECT.size
	_title_word.size = Storybook.TITLE_RECT.size
	_title_word.clip_text = true
	_title_word.pivot_offset = _title_word.size * 0.5
	add_child(_title_word)
	call_deferred("_play_title_word_life")


func _add_menu() -> void:
	_menu = Control.new()
	_menu.name = "Menu"
	## Parchment / gilt stack on the right matte so the framed vista breathes.
	_menu.position = Storybook.MENU_RECT.position
	_menu.size = Storybook.MENU_RECT.size
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	## Title rows: goblin / gargoyle / lich / goblin again (b1 / b2 / b5 / b1).
	var presenters := [
		{"idle": PRESENTERS.for_biome("verdant"), "present": PRESENTERS.for_biome("verdant"), "native": 48},
		{"idle": PRESENTERS.for_biome("crystal"), "present": PRESENTERS.for_biome("crystal"), "native": 48},
		{"idle": PRESENTERS.for_biome("shadow"), "present": PRESENTERS.for_biome("shadow"), "native": 64},
		{"idle": PRESENTERS.for_biome("verdant"), "present": PRESENTERS.for_biome("verdant"), "native": 48},
	]
	var row_pitch: float = Storybook.MENU_ROW_H + Storybook.MENU_ROW_GAP
	for i in range(presenters.size()):
		var row := Control.new()
		row.name = "Row_%d" % i
		row.position = Vector2(0, row_pitch * float(i))
		row.size = Vector2(Storybook.MENU_RECT.size.x, Storybook.MENU_ROW_H)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_menu.add_child(row)

		var spr := AnimatedSprite2D.new()
		spr.name = "Presenter"
		spr.centered = true
		spr.position = Vector2(36, Storybook.MENU_ROW_H * 0.5)
		spr.scale = Vector2(1.75, 1.75)
		spr.texture_filter = TEXTURE_FILTER_NEAREST
		var frames := _make_presenter_frames(presenters[i])
		spr.sprite_frames = frames
		spr.animation = &"idle"
		spr.frame = 0
		spr.pause()
		row.add_child(spr)

		## Plain Button (not choice_tag wood) — parchment / gilt storybook chrome.
		var tag := Button.new()
		tag.name = "Tag"
		tag.text = COPY.text("title.menu.settings", "")
		tag.position = Vector2(72, (Storybook.MENU_ROW_H - Storybook.TAG_SIZE.y) * 0.5)
		tag.size = Storybook.TAG_SIZE
		tag.custom_minimum_size = Storybook.TAG_SIZE
		tag.focus_mode = Control.FOCUS_ALL
		tag.set_meta("keep_font_override", true)
		Storybook.dress_parchment_button(tag, 26)
		tag.pressed.connect(_on_tag_pressed.bind(i))
		tag.focus_entered.connect(_on_row_focus.bind(i, true))
		tag.mouse_entered.connect(_on_row_focus.bind(i, true))
		tag.mouse_exited.connect(_on_row_focus.bind(i, false))
		row.add_child(tag)

		_rows.append({
			"id": &"settings",
			"row": row,
			"tag": tag,
			"presenter": spr,
			"base_tag_y": tag.position.y,
			"base_pres_x": 36.0,
		})


func _make_presenter_frames(spec: Dictionary) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.add_animation(&"present")
	sf.set_animation_speed(&"idle", 4.0)
	sf.set_animation_loop(&"idle", true)
	sf.set_animation_speed(&"present", 10.0)
	sf.set_animation_loop(&"present", false)
	var idle_name: String = str(spec.get("idle", "goblin"))
	var present_name: String = str(spec.get("present", idle_name))
	var have_present := true
	for f in range(4):
		var idle_path := PRESENTERS.idle_path(idle_name, f)
		var tex := _tex(idle_path)
		if tex:
			sf.add_frame(&"idle", tex)
	for f in range(PRESENT_FRAME_COUNT):
		var present_path := PRESENTERS.present_path(present_name, f)
		var ptex := _tex(present_path)
		if ptex == null:
			have_present = false
			break
		sf.add_frame(&"present", ptex)
	if not have_present:
		## Fallback: present uses idle at 8 fps.
		sf.clear(&"present")
		sf.set_animation_speed(&"present", 8.0)
		for f in range(sf.get_frame_count(&"idle")):
			sf.add_frame(&"present", sf.get_frame_texture(&"idle", f))
	return sf


func _configure_row(i: int, id: StringName) -> void:
	if i < 0 or i >= _rows.size():
		return
	var info: Dictionary = _rows[i]
	info["id"] = id
	var tag: Button = info["tag"]
	## Pixel visual keys: title.menu.{continue,new_game,settings,matchup,feedback}
	var sid := String(id)
	var key := "title.menu.%s" % sid
	var fallback := "Matchup" if sid == "matchup" else ("Resume descent" if sid == "descent" else "")
	tag.text = COPY.text(key, fallback)
	tag.visible = true
	info["row"].visible = true


func _add_start_over() -> void:
	## Quiet links under the parchment stack on the right matte.
	var link_x := Storybook.MENU_RECT.position.x + 40.0
	var link_y := Storybook.MENU_RECT.position.y + Storybook.MENU_RECT.size.y + 12.0
	_start_over = Button.new()
	_start_over.name = "StartOver"
	_start_over.flat = true
	_start_over.focus_mode = Control.FOCUS_ALL
	_start_over.position = Vector2(link_x, link_y)
	_start_over.size = Vector2(280, 30)
	_start_over.add_theme_font_override("font", _font(FONT_REG))
	LEG.dress_hub_link(_start_over)
	_start_over.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_start_over.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_start_over.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_start_over.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_start_over.text = COPY.text("title.menu.start_over", "Start over")
	_start_over.visible = false
	_start_over.pressed.connect(func() -> void:
		option_activated.emit(&"start_over")
		open_start_over_confirm()
	)
	_start_over.mouse_entered.connect(func() -> void:
		_start_underline.visible = _start_over.visible
		option_focused.emit(&"start_over")
	)
	_start_over.mouse_exited.connect(func() -> void:
		_start_underline.visible = false
	)
	add_child(_start_over)
	_start_underline = ColorRect.new()
	_start_underline.name = "StartOverUnderline"
	_start_underline.color = CREAM
	_start_underline.position = Vector2(link_x, link_y + 26.0)
	_start_underline.size = Vector2(280, 2)
	_start_underline.visible = false
	_start_underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_start_underline)


## Same quiet link style as Start over, one line below it.
func _add_replay_tutorial() -> void:
	var link_x := Storybook.MENU_RECT.position.x + 40.0
	var link_y := Storybook.MENU_RECT.position.y + Storybook.MENU_RECT.size.y + 48.0
	_replay_tut = Button.new()
	_replay_tut.name = "ReplayTutorial"
	_replay_tut.flat = true
	_replay_tut.focus_mode = Control.FOCUS_ALL
	_replay_tut.position = Vector2(link_x, link_y)
	_replay_tut.size = Vector2(280, 30)
	_replay_tut.add_theme_font_override("font", _font(FONT_REG))
	LEG.dress_hub_link(_replay_tut)
	_replay_tut.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_replay_tut.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_replay_tut.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_replay_tut.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_replay_tut.text = COPY.text("title.menu.tutorial", "Replay tutorial")
	_replay_tut.visible = false
	_replay_tut.pressed.connect(func() -> void:
		if preview_mode:
			return
		if _audio and _audio.has_method("play_event"):
			_audio.play_event(&"ui.title_select")
		option_activated.emit(&"tutorial")
	)
	_replay_tut.mouse_entered.connect(func() -> void:
		_replay_underline.visible = _replay_tut.visible
		option_focused.emit(&"tutorial")
	)
	_replay_tut.mouse_exited.connect(func() -> void:
		_replay_underline.visible = false
	)
	add_child(_replay_tut)
	_replay_underline = ColorRect.new()
	_replay_underline.name = "ReplayTutorialUnderline"
	_replay_underline.color = CREAM
	_replay_underline.position = Vector2(link_x, link_y + 26.0)
	_replay_underline.size = Vector2(280, 1)
	_replay_underline.visible = false
	_replay_underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_replay_underline)


## Credits on the lower right matte under the button stack.
func _add_credits_link() -> void:
	_credits_link = Button.new()
	_credits_link.name = "CreditsLink"
	_credits_link.flat = true
	_credits_link.focus_mode = Control.FOCUS_ALL
	_credits_link.position = Vector2(Storybook.MENU_RECT.position.x + 40.0, 960)
	_credits_link.size = Vector2(280, 32)
	_credits_link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_credits_link.add_theme_font_override("font", _font(FONT_REG))
	LEG.dress_hub_link(_credits_link)
	for st in ["normal", "hover", "pressed", "focus"]:
		_credits_link.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_credits_link.text = COPY.text("title.menu.credits", "Credits")
	_credits_link.pressed.connect(open_credits)
	add_child(_credits_link)


func open_credits() -> void:
	if preview_mode:
		return
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.title_select")
	if _credits_card == null:
		_credits_card = CREDITS_CARD.new()
		add_child(_credits_card)
		_credits_card.setup()
		if not _credits_card.designed_with_requested.is_connected(open_codesigner_hall):
			_credits_card.designed_with_requested.connect(open_codesigner_hall)
	_credits_card.open_card()


## Title → Credits → Designed with Friends → Godhome Co-Designer hall.
func open_codesigner_hall() -> void:
	if preview_mode:
		return
	if _codesigner_hall == null:
		_codesigner_hall = CODESIGNER_ROOM.new()
		var cat: Dictionary = {}
		if FileAccess.file_exists("res://data/catalog.json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
			if typeof(parsed) == TYPE_DICTIONARY:
				cat = parsed
		var art_node = null
		if ResourceLoader.exists("res://scripts/dungeon_art.gd"):
			var ArtScript = load("res://scripts/dungeon_art.gd")
			if ArtScript != null:
				art_node = ArtScript.new()
				if art_node.has_method("setup"):
					art_node.setup()
		_codesigner_hall.setup(null, cat, art_node)
		_codesigner_hall.z_index = 320
		add_child(_codesigner_hall)
	_codesigner_hall.open_room()


func _add_nib() -> void:
	## Lantern Nib sits on the lower matte beside the framed vista (not over the hill).
	_nib_base_y = 780.0
	var halo := ColorRect.new()
	halo.name = "NibHalo"
	halo.color = Color(0.91, 0.76, 0.42, 0.22) ## e8c36a @ 0.22
	halo.position = Vector2(900, 840)
	halo.size = Vector2(140, 140)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.z_index = 0
	add_child(halo)
	_nib_halo = halo
	_nib = TextureRect.new()
	_nib.name = "Nib"
	_nib.texture = _tex("res://assets/ui/title/title_nib_lantern.png")
	_nib.texture_filter = TEXTURE_FILTER_NEAREST
	_nib.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_nib.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_nib.position = Vector2(860, _nib_base_y)
	_nib.size = Vector2(220, 220)
	_nib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nib.z_index = 1
	add_child(_nib)
	call_deferred("_play_nib_lantern_life")


func _add_settings_screen() -> void:
	_settings_host = Control.new()
	_settings_host.name = "SettingsScreen"
	_settings_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_settings_host.visible = false
	_settings_host.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_host.z_index = 40
	## Opt-in for key_scan.blocking_root() — title Settings screen is a real modal.
	_settings_host.add_to_group("key_modal")
	add_child(_settings_host)

	var bg := TextureRect.new()
	bg.name = "Backdrop"
	## Campfire replaces the Verdant splash as the title Settings backdrop.
	var backdrop_path := "res://assets/ui/biome_splash/bg_verdant.png"
	var camp := "res://assets/ui/mj_preview/pause/bg_pause_campfire.png"
	if ResourceLoader.exists(camp):
		backdrop_path = camp
	bg.texture = _tex(backdrop_path)
	bg.texture_filter = TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.043, 0.035, 0.031, 0.62)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(dim)

	var board := TextureRect.new()
	board.name = "Board"
	board.texture = KIT.load_tex("overlays/pause_board.png")
	board.texture_filter = TEXTURE_FILTER_NEAREST
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_KEEP
	board.position = Vector2(440, 60)
	board.size = Vector2(800, 720)
	## Look only — never steal clicks from the Video page (Reset sits near the board edge).
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(board)

	var plaque := Label.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(680, 62)
	plaque.size = Vector2(324, 54)
	plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plaque.add_theme_font_override("font", _font(FONT_TITLE))
	plaque.add_theme_font_size_override("font_size", 32)
	plaque.add_theme_color_override("font_color", Color("2a1c10"))
	plaque.text = COPY.text("title.menu.settings", "Settings")
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(plaque)

	_settings_panel = SETTINGS_PANEL.new()
	_settings_panel.setup(_audio, true)
	_settings_panel.position = Vector2(584, 148)
	_settings_panel.set_back_position(Vector2(664 - 584, 796 - 148))
	_settings_panel.back_pressed.connect(close_settings)
	_settings_panel.page_changed.connect(func(_p: String) -> void:
		_apply_settings_plaque()
	)
	_settings_panel.reduce_motion_toggled.connect(func(on: bool) -> void:
		reduce_motion = on
	)
	_settings_host.add_child(_settings_panel)

	var nib := TextureRect.new()
	nib.name = "SettingsNib"
	nib.texture = _tex("res://assets/ui/title/title_nib_lantern.png")
	nib.texture_filter = TEXTURE_FILTER_NEAREST
	nib.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nib.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	## Feet on the cabin porch (was floating over the fire at y=560).
	nib.position = Vector2(90, 720)
	nib.size = Vector2(274, 274)
	nib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(nib)


func _add_confirm() -> void:
	_confirm_layer = Control.new()
	_confirm_layer.name = "ConfirmLayer"
	_confirm_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_confirm_layer.visible = false
	_confirm_layer.z_index = 50
	_confirm_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_layer)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.043, 0.035, 0.031, 0.6)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_start_over_confirm()
	)
	_confirm_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(560, 220)
	panel.size = Vector2(560, 220)
	panel.position = Vector2(840 - 280, 520 - 110)
	panel.pivot_offset = Vector2(280, 110)
	## Polish: start-over confirm on the shared wood-framed parchment, ink text. Look only.
	var PARCHMENT := preload("res://scripts/ui/parchment_card.gd")
	var sb := PARCHMENT.paper_style()
	sb.content_margin_left = 56
	sb.content_margin_right = 56
	sb.content_margin_top = 44
	sb.content_margin_bottom = 44
	panel.add_theme_stylebox_override("panel", sb)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.custom_minimum_size = Vector2(620, 260)
	panel.size = Vector2(620, 260)
	panel.position = Vector2(840 - 310, 520 - 130)
	panel.pivot_offset = Vector2(310, 130)
	_confirm_layer.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var ask := Label.new()
	ask.name = "Ask"
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.add_theme_font_override("font", _font(FONT_TITLE))  # Wave 2 Priority 1: Nunito Bold
	ask.add_theme_font_size_override("font_size", 28)
	ask.add_theme_color_override("font_color", Color("6e4a12"))
	ask.text = COPY.text("title.start_over.ask", "Start over from scratch?")
	col.add_child(ask)

	var body := Label.new()
	body.name = "Body"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_override("font", _font(FONT_REG))
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_color_override("font_color", Color("3a2414"))
	body.text = COPY.text(
		"title.start_over.body",
		"This wipes your progress, your trophies, and your goal."
	)
	body.visible = body.text != ""
	col.add_child(body)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	col.add_child(buttons)

	var keep := KIT.choice_tag("title.start_over.no", Vector2(56, 16))
	keep.name = "Keep"
	keep.text = COPY.text("title.start_over.no", "Keep my save")
	keep.focus_mode = Control.FOCUS_ALL
	keep.pressed.connect(close_start_over_confirm)
	buttons.add_child(keep)

	var wipe := KIT.choice_tag("title.start_over.yes", Vector2(56, 16))
	wipe.name = "Wipe"
	wipe.text = COPY.text("title.start_over.yes", "Wipe it")
	wipe.focus_mode = Control.FOCUS_ALL
	wipe.pressed.connect(func() -> void:
		if _audio and _audio.has_method("play_event"):
			_audio.play_event(&"ui.start_over_confirm")
		## Wipe itself is Spin's flow — emit only.
		option_activated.emit(&"start_over_wipe")
		close_start_over_confirm()
	)
	buttons.add_child(wipe)


func _apply_window(i: int, slug: String, state: StringName, pct: int, filled: int = 0, quota: int = 5) -> void:
	var face: TextureRect = _windows[i]
	var full := BIOME.full_slug(slug)
	var pane := _tex("res://assets/ui/title/panes/pane_%s.png" % slug)
	if pane:
		face.texture = pane
		face.position = Vector2(0, 0)
		face.size = Vector2(56, 154)
		face.stretch_mode = TextureRect.STRETCH_KEEP
	else:
		## Pre-batch-2 fallback: crop of the wide face_bg plate.
		face.texture = _tex("res://assets/ui/trophy_board/face_bg_%s.png" % slug)
		face.position = Vector2(-126, 0)
		face.size = Vector2(308, 154)
		face.stretch_mode = TextureRect.STRETCH_SCALE
	var icon: TextureRect = _icons[i]
	var cap: TextureRect = _caps[i]
	var pct_l: Label = _pcts[i]
	var name_l: Label = _names[i]
	## Obsolete % marks are gone; pips / lock replace them.
	pct_l.visible = false
	pct_l.text = ""
	match state:
		&"cleared":
			face.modulate = Color(1, 1, 1)
			cap.visible = true
			icon.texture = _tex("res://assets/ui/title/progress/biome_%s_cleared.png" % full)
			name_l.add_theme_color_override("font_color", CREAM)
			_apply_cleared_emblem(i, slug, true)
			_set_twinkles(i, true)
			_set_will_pips(i, quota, quota, false)
		&"entered":
			face.modulate = Color(1, 1, 1)
			cap.visible = false
			icon.texture = _tex("res://assets/ui/title/progress/biome_%s_entered.png" % full)
			name_l.add_theme_color_override("font_color", CREAM)
			_apply_cleared_emblem(i, slug, false)
			_set_twinkles(i, false)
			_set_will_pips(i, filled if filled > 0 else int(round(float(pct) * float(maxi(quota, 1)) / 100.0)), quota, false)
		_:
			face.modulate = Color(0.36, 0.36, 0.40)
			cap.visible = false
			icon.texture = _tex("res://assets/ui/title/progress/biome_%s_gray.png" % full)
			name_l.add_theme_color_override("font_color", MUTED)
			_apply_cleared_emblem(i, slug, false)
			_set_twinkles(i, false)
			_set_will_pips(i, 0, quota, true)


func _ensure_window_fx_slots() -> void:
	while _twinkles.size() < SLUGS.size():
		_twinkles.append([])
	while _emblems.size() < SLUGS.size():
		_emblems.append(null)


func _set_will_pips(i: int, _filled: int, _quota: int, _locked: bool) -> void:
	## Wave 2: delete the five small biome pips under each logo.
	if i < 0 or i >= _pip_hosts.size():
		return
	var host: HBoxContainer = _pip_hosts[i] as HBoxContainer
	if host == null:
		return
	for c in host.get_children():
		c.queue_free()
	host.visible = false


func _on_biome_hover(i: int, on: bool) -> void:
	if preview_mode:
		return
	if i < 0 or i >= SLUGS.size():
		return
	if on:
		_flash_biome_window(i)
		_spawn_biome_swirl(i)
		_preview_biome(SLUGS[i])
	else:
		## Only clear when nothing else on the strip is hovered.
		var still := false
		if _board != null:
			for j in range(5):
				var win: Control = _board.get_node_or_null("Window_%d" % j) as Control
				if win != null and win.get_global_rect().has_point(get_global_mouse_position()):
					still = true
					_preview_biome(SLUGS[j])
					break
		if not still:
			_clear_biome_preview()


func _flash_biome_window(i: int) -> void:
	if i < 0 or i >= _windows.size():
		return
	var face: TextureRect = _windows[i]
	if face == null:
		return
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		return
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		return
	var base: Color = face.modulate
	tw.tween_property(face, "modulate", Color(1.35, 1.25, 0.9, base.a), 0.08)
	tw.tween_property(face, "modulate", base, 0.18)


func _spawn_biome_swirl(i: int) -> void:
	if preview_mode or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		return
	if i < 0 or i >= _windows.size():
		return
	var face: TextureRect = _windows[i]
	if face == null or face.get_parent() == null:
		return
	var star := _tex("res://assets/dungeon/vfx/star_04.png")
	if star == null:
		return
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var center: Vector2 = face.position + face.size * 0.5
	for n in range(6):
		var spr := Sprite2D.new()
		spr.texture = star
		spr.material = add_mat
		spr.centered = true
		spr.scale = Vector2(0.035, 0.035)
		spr.modulate = Color(1.0, 0.92, 0.62, 0.9)
		spr.z_index = 4
		spr.position = center
		face.get_parent().add_child(spr)
		var ang: float = TAU * float(n) / 6.0
		var tw := JuiceUi.process_tween(self)
		if tw == null:
			spr.queue_free()
			continue
		var end_p: Vector2 = center + Vector2(cos(ang), sin(ang)) * 28.0
		tw.set_parallel(true)
		tw.tween_property(spr, "position", end_p, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(spr, "modulate:a", 0.0, 0.45)
		tw.tween_property(spr, "rotation", ang + PI, 0.45)
		tw.chain().tween_callback(spr.queue_free)


func _preview_biome(slug: String) -> void:
	_active_biome = slug
	var splash := _tex("res://assets/ui/biome_splash/bg_%s.png" % slug)
	if splash == null:
		splash = _tex("res://assets/ui/mj_v2/title/bg_title.png")
	if _preview_bg_next == null or _preview_bg == null:
		return
	_preview_bg_next.texture = splash
	if _preview_tw != null and is_instance_valid(_preview_tw):
		_preview_tw.kill()
	_preview_tw = JuiceUi.process_tween(self)
	## Wave 2: music keeps playing — only the backdrop cross-dissolves.
	if _preview_tw == null or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		_preview_bg.texture = splash
		_preview_bg.modulate.a = 0.72
		_preview_bg_next.modulate.a = 0.0
	else:
		_preview_bg_next.modulate.a = 0.0
		_preview_tw.set_parallel(true)
		_preview_tw.tween_property(_preview_bg, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
		_preview_tw.tween_property(_preview_bg_next, "modulate:a", 0.72, 0.28).set_trans(Tween.TRANS_SINE)
		_preview_tw.finished.connect(func() -> void:
			_preview_bg.texture = _preview_bg_next.texture
			_preview_bg.modulate.a = 0.72
			_preview_bg_next.modulate.a = 0.0
		, CONNECT_ONE_SHOT)


func _clear_biome_preview() -> void:
	_active_biome = ""
	if _preview_bg == null or _preview_bg_next == null:
		return
	if _preview_tw != null and is_instance_valid(_preview_tw):
		_preview_tw.kill()
	_preview_tw = JuiceUi.process_tween(self)
	if _preview_tw == null or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		_preview_bg.modulate.a = 0.0
		_preview_bg_next.modulate.a = 0.0
		return
	_preview_tw.set_parallel(true)
	_preview_tw.tween_property(_preview_bg, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	_preview_tw.tween_property(_preview_bg_next, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)


func _apply_cleared_emblem(i: int, slug: String, on: bool) -> void:
	_ensure_window_fx_slots()
	if i < 0 or i >= _icons.size():
		return
	var icon: TextureRect = _icons[i]
	var emb: AnimatedSprite2D = _emblems[i] as AnimatedSprite2D
	if not on:
		if emb != null and is_instance_valid(emb):
			emb.visible = false
			emb.pause()
		if icon:
			icon.visible = true
		return
	## Prefer unused emblem idle frames; fall back to static cleared icon.
	if emb == null or not is_instance_valid(emb):
		emb = _build_emblem_sprite(slug)
		_emblems[i] = emb
		if emb != null and icon != null and icon.get_parent() != null:
			icon.get_parent().add_child(emb)
			emb.position = icon.position + icon.size * 0.5
	if emb == null or emb.sprite_frames == null or emb.sprite_frames.get_frame_count(&"idle") < 1:
		if icon:
			icon.visible = true
		return
	icon.visible = false
	emb.visible = true
	emb.position = icon.position + icon.size * 0.5
	if preview_mode or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		emb.animation = &"idle"
		emb.frame = 0
		emb.pause()
	else:
		emb.play(&"idle")


func _build_emblem_sprite(slug: String) -> AnimatedSprite2D:
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 6.0)
	sf.set_animation_loop(&"idle", true)
	var have := 0
	for f in range(5):
		var path := "res://assets/ui/title/emblem/emblem_%s_idle_f%d.png" % [slug, f]
		var tex := _tex(path)
		if tex == null:
			continue
		sf.add_frame(&"idle", tex)
		have += 1
	if have < 1:
		return null
	var spr := AnimatedSprite2D.new()
	spr.name = "Emblem_%s" % slug
	spr.centered = true
	spr.texture_filter = TEXTURE_FILTER_NEAREST
	spr.sprite_frames = sf
	spr.animation = &"idle"
	spr.frame = 0
	spr.scale = Vector2(1, 1)
	spr.z_index = 2
	return spr


func _set_twinkles(i: int, on: bool) -> void:
	_ensure_window_fx_slots()
	## Twinkles live in screen space above icons; skip when reduced motion / preview.
	if preview_mode or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		on = false
	var sparks: Array = _twinkles[i] if i < _twinkles.size() else []
	if not on:
		for s in sparks:
			if s is CanvasItem and is_instance_valid(s):
				(s as CanvasItem).visible = false
				var old: Variant = (s as Node).get_meta("twinkle_tw", null)
				if old is Tween and is_instance_valid(old):
					(old as Tween).kill()
		return
	if i < 0 or i >= _icons.size():
		return
	var icon: TextureRect = _icons[i]
	if icon == null or icon.get_parent() == null:
		return
	if sparks.is_empty():
		var star := _tex("res://assets/dungeon/vfx/star_04.png")
		if star == null:
			return
		sparks = []
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for n in range(3):
			var spr := Sprite2D.new()
			spr.name = "Twinkle_%d_%d" % [i, n]
			spr.texture = star
			spr.material = add_mat
			spr.centered = true
			spr.scale = Vector2(0.04, 0.04)
			spr.modulate = Color(1.0, 0.92, 0.62, 0.0)
			spr.z_index = 3
			var ox := float((n - 1) * 10)
			var oy := float(-8 - n * 4)
			spr.position = icon.position + icon.size * 0.5 + Vector2(ox, oy)
			icon.get_parent().add_child(spr)
			sparks.append(spr)
		_twinkles[i] = sparks
	for n2 in sparks.size():
		var spr2: Sprite2D = sparks[n2] as Sprite2D
		if spr2 == null or not is_instance_valid(spr2):
			continue
		spr2.visible = true
		var prev: Variant = spr2.get_meta("twinkle_tw", null)
		if prev is Tween and is_instance_valid(prev):
			(prev as Tween).kill()
		var tw := JuiceUi.process_tween(self)
		if tw == null:
			continue
		spr2.set_meta("twinkle_tw", tw)
		var delay := randf() * 1.2
		tw.tween_interval(delay)
		tw.set_loops()
		tw.tween_property(spr2, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(spr2, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_title_word_life() -> void:
	if _title_word == null or not is_instance_valid(_title_word):
		return
	var title_y: float = Storybook.TITLE_RECT.position.y
	if preview_mode:
		_title_word.modulate.a = 1.0
		_title_word.position.y = title_y
		_title_word.scale = Vector2.ONE
		return
	_title_word.pivot_offset = _title_word.size * 0.5
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		_title_word.modulate.a = 1.0
		_title_word.position.y = title_y
		_title_word.scale = Vector2.ONE
		_title_entrance_done = true
		return
	if not _title_entrance_done:
		_title_word.modulate.a = 0.0
		_title_word.position.y = title_y - 24.0
		var tw := JuiceUi.process_tween(self)
		if tw != null:
			tw.set_parallel(true)
			tw.tween_property(_title_word, "position:y", title_y, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(_title_word, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.finished.connect(func() -> void:
				_title_entrance_done = true
				_start_title_breath()
			, CONNECT_ONE_SHOT)
			return
	_start_title_breath()


func _start_title_breath() -> void:
	if _title_breath != null and is_instance_valid(_title_breath):
		_title_breath.kill()
	_title_breath = null
	if preview_mode or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		if _title_word:
			_title_word.scale = Vector2.ONE
		return
	_title_breath = JuiceUi.breath_scale_loop(self, _title_word, 1.0, 1.015, 4.0)


func _play_nib_lantern_life() -> void:
	if _nib == null or not is_instance_valid(_nib):
		return
	if _nib_bob != null and is_instance_valid(_nib_bob):
		_nib_bob.kill()
	_nib_bob = null
	if _nib_halo_tw != null and is_instance_valid(_nib_halo_tw):
		_nib_halo_tw.kill()
	_nib_halo_tw = null
	_nib.position.y = _nib_base_y
	if _nib_halo != null and is_instance_valid(_nib_halo):
		_nib_halo.modulate.a = 0.22
	if preview_mode or reduce_motion or JuiceUi.reduce_motion_enabled(self):
		return
	## Desynced from title breath (2.6s vs 4.0s).
	_nib_bob = JuiceUi.process_tween(self)
	if _nib_bob != null:
		_nib_bob.set_loops()
		_nib_bob.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_nib_bob.tween_property(_nib, "position:y", _nib_base_y - 3.0, 1.3)
		_nib_bob.tween_property(_nib, "position:y", _nib_base_y + 3.0, 1.3)
	if _nib_halo != null and is_instance_valid(_nib_halo):
		_nib_halo_tw = JuiceUi.process_tween(self)
		if _nib_halo_tw != null:
			_nib_halo_tw.set_loops()
			_nib_halo_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_nib_halo_tw.tween_property(_nib_halo, "modulate:a", 0.32, 1.3)
			_nib_halo_tw.tween_property(_nib_halo, "modulate:a", 0.18, 1.3)


func _apply_preview_mode() -> void:
	preview_mode = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _start_over:
		_start_over.visible = false
	if _replay_tut:
		_replay_tut.visible = false
	if _credits_link:
		_credits_link.visible = false
	if _settings_host:
		_settings_host.visible = false
	if _confirm_layer:
		_confirm_layer.visible = false
	if _title_breath != null and is_instance_valid(_title_breath):
		_title_breath.kill()
	_title_breath = null
	if _nib_bob != null and is_instance_valid(_nib_bob):
		_nib_bob.kill()
	_nib_bob = null
	if _nib_halo_tw != null and is_instance_valid(_nib_halo_tw):
		_nib_halo_tw.kill()
	_nib_halo_tw = null
	if _title_word:
		_title_word.modulate.a = 1.0
		_title_word.position.y = Storybook.TITLE_RECT.position.y
		_title_word.scale = Vector2.ONE
	if _nib:
		_nib.position.y = _nib_base_y
	set_options([&"new_game", &"settings", &"matchup", &"feedback"])
	set_progress(BIOME.snapshot())
	for info in _rows:
		var spr: AnimatedSprite2D = info.get("presenter")
		if spr:
			spr.pause()
			spr.frame = 0


func _on_row_focus(i: int, on: bool) -> void:
	if preview_mode or i < 0 or i >= _rows.size():
		return
	var info: Dictionary = _rows[i]
	var id: StringName = info.get("id", &"")
	var spr: AnimatedSprite2D = info.get("presenter")
	if on:
		_focus_id = id
		option_focused.emit(id)
		if _audio and _audio.has_method("play_event"):
			_audio.play_event(&"ui.hover_title")
		if spr and not reduce_motion:
			spr.play(&"idle")
		elif spr:
			spr.pause()
			spr.frame = 0
	else:
		if spr:
			spr.pause()
			spr.frame = 0
			spr.animation = &"idle"


func hub_prepare_open() -> void:
	_title_entrance_done = false
	_play_title_word_life()
	_play_nib_lantern_life()
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		return
	for info in _rows:
		var row: Control = info.get("row")
		if row == null or not row.visible:
			continue
		row.modulate.a = 0.0


func hub_stagger_in(host: Node) -> void:
	if reduce_motion or JuiceUi.reduce_motion_enabled(self):
		for info in _rows:
			var row: Control = info.get("row")
			if row != null and row.visible:
				row.modulate.a = 1.0
		return
	var nodes: Array = []
	for info in _rows:
		var row2: Control = info.get("row")
		if row2 != null and row2.visible:
			nodes.append(row2)
	JuiceUi.stagger_rise(host, nodes, 16.0, 0.18, 0.05, true)


func pulse_option_row(host: Node, id: StringName) -> Tween:
	for info in _rows:
		if info.get("id", &"") != id:
			continue
		var row: Control = info.get("row")
		if row == null:
			return null
		return JuiceUi.confirm_pulse(host, row)
	return null


func _on_tag_pressed(i: int) -> void:
	if preview_mode or i < 0 or i >= _rows.size():
		return
	var info: Dictionary = _rows[i]
	var id: StringName = info.get("id", &"")
	var tag: Button = info.get("tag")
	var spr: AnimatedSprite2D = info.get("presenter")
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.title_select")
	if not reduce_motion:
		if tag:
			var base_y: float = float(info.get("base_tag_y", 0.0))
			var tw := create_tween().bind_node(self)
			tw.tween_property(tag, "position:y", base_y + 4.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(tag, "position:y", base_y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if spr:
			var base_x: float = float(info.get("base_pres_x", 40.0))
			var tw2 := create_tween().bind_node(self)
			tw2.tween_property(spr, "position:x", base_x + 8.0, 0.08)
			tw2.tween_property(spr, "position:x", base_x, 0.08)
			spr.play(&"present")
	option_activated.emit(id)
	if id == &"settings":
		open_settings()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or preview_mode:
		return
	if _confirm_layer and _confirm_layer.visible and event.is_action_pressed("ui_cancel"):
		close_start_over_confirm()
		get_viewport().set_input_as_handled()
		return
	if _settings_host and _settings_host.visible and event.is_action_pressed("ui_cancel"):
		if _settings_panel != null and (
			(_settings_panel.has_method("is_subpage") and bool(_settings_panel.is_subpage()))
			or (_settings_panel.has_method("page") and str(_settings_panel.page()) != "main")
		):
			_settings_panel.show_page("main")
		else:
			close_settings()
		get_viewport().set_input_as_handled()
