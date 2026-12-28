extends ColorRect
## Escape overlay: Master volume plus Resume / Peek / Give up / Quit.
## Visual Picker Option A (locked Dec 24 2026): Carved Tabletop Crest Menu —
## warm carved oak plate, brass/gilt crest header, parchment/slate inset, Nunito stack.

signal closed
signal quit_pressed
signal mode_picked(mode: String)
signal roster_pressed
signal script_pressed
signal peek_pressed
signal give_up_confirmed
signal fresh_save_pressed
signal complete_save_pressed
signal playtest_path_pressed(kind: String)
signal bucket_progress_pressed
signal go_deeper_pressed
signal victory_code_pressed
signal nickname_pressed
signal rules_pressed
signal tutorial_pressed
signal tutorial_short_pressed
## Dev-menu only: Slice 4 pop-in tutorial comparison (not offered to new players).
signal tutorial_popin_pressed
signal sparkles_toggled(on: bool)
signal invert_scroll_toggled(on: bool)
signal reduce_motion_toggled(on: bool)

const COPY := preload("res://scripts/player_copy.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const Crest := preload("res://scripts/ui/carved_crest_chrome.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const PX := 4.0

var _master: VolumeSlider
var _audio
var _sfx_ready: bool = false
var _title
var _hint: Label
var _play: Label
var _btn_resume: Button
var _btn_quit: Button
var _btn_how: Button
var _btn_dive: Button
var _btn_home: Button
var _btn_peek: Button
var _btn_rules: Button
var _btn_settings: Button
var _btn_tutorial: Button
var _btn_tutorial_short: Button
var _btn_tutorial_popin: Button
var _btn_give_up: Button
var _btn_go_deeper: Button
var _btn_victory_code: Button
var _btn_nickname: Button
var _btn_dev: Button
var _btn_fresh: Button
var _btn_complete: Button
var _btn_path_quick: Button
var _btn_path_deeper: Button
var _btn_path_big: Button
var _btn_buckets: Button
var _btn_sparkles: Button
var sparkles_on: bool = true
var invert_scroll: bool = false
var reduce_motion: bool = false
var show_go_deeper: bool = false
var show_victory_code: bool = false
## Playtester nickname entry (B16). main.gd sets both.
var show_nickname: bool = false
var nickname_text: String = ""
## One line under the board: how close the next trophy-board lever is. Set by the
## caller before open_menu ("" hides it). See scripts/lever_progress.gd.
var lever_note: String = ""
var _lever_label: FitLabelBox
## "How to play" row. Main turns it off during the tutorial.
var show_rules: bool = true
## Set by the cabin before opening: true when Nib is free to run the tutorial again.
var show_tutorial: bool = false
var _btn_invert: Button
var _btn_reduce: Button
var _btn_dev_back: Button
var _confirm: Control
var _confirm_ask = null
var _confirm_yes: Button = null
var _confirm_no: Button = null
var _crest_header: Panel = null
var _table_inset: Panel = null
var _in_run: bool = true
var _board: Control
var _veil: CanvasItem
var _close_tw: Tween = null
var _keep_paused: bool = false
var _board_y: float = 160.0
var _page: String = "main"
var _settings_panel = null
## Dev-only bottom strip (Play Latest / Roster / …). Null in release builds.
var _editor_row: HBoxContainer = null

## Carved Tabletop Crest: title sits in the brass crest band; buttons in the inset.
const _TITLE_POS := Vector2(64, 28)
const _TITLE_SIZE := Vector2(672, 58)
## Inner slate/parchment inset. Buttons and the Master bar stay in this band.
const _CONTENT_TOP := 128.0
const _CONTENT_BOTTOM := 648.0
const _ROW_H := 64.0
const _ROW_GAP := 12.0
const _BTN_X := 144.0
const _BOARD_W := 800.0
const _BOARD_H := 720.0
## Minimum margin so the carved crest never kisses the 1680×1040 edges (Dec 24 audit screen 14).
const _BOARD_MARGIN := 48.0
## Developer Mode (and editor strip) only with `--dev-menu` — never in normal F5 playtest UI.
const _DEV_MENU_FLAG := "--dev-menu"


func setup(audio) -> void:
	_audio = audio
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color(0, 0, 0, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 120
	## Opt-in for key_scan.blocking_root() — pause / settings overlay owns the keyboard.
	add_to_group("key_modal")

	## Campfire behind Veil. First child so Veil still darkens over it. Hides with this menu.
	var camp := "res://assets/ui/mj_preview/pause/bg_pause_campfire.png"
	if ResourceLoader.exists(camp):
		var pause_bg := TextureRect.new()
		pause_bg.name = "PauseCampfireBg"
		pause_bg.texture = load(camp) as Texture2D
		pause_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pause_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pause_bg.stretch_mode = TextureRect.STRETCH_SCALE
		pause_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		pause_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pause_bg)

	_veil = KIT.veil()
	_veil.gui_input.connect(_on_dim_input)
	add_child(_veil)

	## Option A — Carved Tabletop Crest Menu: oak shell + brass crest + slate inset.
	## Same 800×720 plate footprint as the old pause_board art (110,40 native ×4).
	_board = Control.new()
	_board.name = "Board"
	## Children (settings grid / Reset) own clicks; the carved plate is look-only.
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.size = Vector2(_BOARD_W, _BOARD_H)
	_board.z_index = 1
	add_child(_board)
	_center_board()

	var oak := Panel.new()
	oak.name = "OakShell"
	oak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	oak.add_theme_stylebox_override("panel", Crest.oak_panel_style())
	oak.z_index = 0
	_board.add_child(oak)

	_crest_header = Panel.new()
	_crest_header.name = "CrestHeader"
	_crest_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest_header.position = Crest.CREST_RECT.position
	_crest_header.size = Crest.CREST_RECT.size
	_crest_header.add_theme_stylebox_override("panel", Crest.crest_header_style())
	_crest_header.z_index = 0
	_board.add_child(_crest_header)

	_table_inset = Panel.new()
	_table_inset.name = "TableInset"
	_table_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table_inset.position = Crest.INSET_RECT.position
	_table_inset.size = Crest.INSET_RECT.size
	_table_inset.add_theme_stylebox_override("panel", Crest.inset_style())
	_table_inset.z_index = 0
	_board.add_child(_table_inset)

	_title = KIT.label("pause.settings", 32, KIT.TITLE_CREAM)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.max_lines = 1
	_title.position = _TITLE_POS
	_title.size = _TITLE_SIZE
	_title.z_index = 2
	_board.add_child(_title)
	Crest.dress_crest_title(_title)

	_hint = Label.new()
	_hint.visible = false
	_board.add_child(_hint)

	_lever_label = KIT.raw_label("", 22, KIT.INK, true)
	_lever_label.name = "PauseLeverNote"
	_lever_label.show_frame = true
	_lever_label.frame_texture = KIT.load_tex("ui/tooltip_parchment_9.png")
	_lever_label.patch_margin_left = 32
	_lever_label.patch_margin_right = 32
	_lever_label.patch_margin_top = 16
	_lever_label.patch_margin_bottom = 16
	_lever_label.padding = 12
	_lever_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lever_label.position = Vector2(48, 728)
	_lever_label.size = Vector2(_BOARD_W - 96.0, 72)
	_lever_label.visible = false
	_board.add_child(_lever_label)

	_btn_resume = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_resume.pressed.connect(_on_resume)
	_board.add_child(_btn_resume)
	_dress_pause_button(_btn_resume)
	_hook_hover(_btn_resume)

	## Wave 2: one Settings button opens the same panel as the title screen.
	## Uses title.menu.settings so the crest can read "Paused" from pause.settings.
	_btn_settings = KIT.choice_tag("title.menu.settings", Vector2(128, 16))
	_btn_settings.pressed.connect(_on_open_settings)
	_board.add_child(_btn_settings)
	_dress_pause_button(_btn_settings)
	_hook_hover(_btn_settings)

	## "How to play": opens the rules card. Shown in a run, where the rules matter.
	_btn_rules = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_rules.pressed.connect(_on_rules)
	_board.add_child(_btn_rules)
	_dress_pause_button(_btn_rules)
	_hook_hover(_btn_rules)

	## "Replay tutorial": at the cabin only. The practice dummy offers the same thing, but
	## it sits in a room that is locked until the first trip home.
	_btn_tutorial = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_tutorial.pressed.connect(_on_tutorial)
	_board.add_child(_btn_tutorial)
	_dress_pause_button(_btn_tutorial)
	_hook_hover(_btn_tutorial)

	## "Short tutorial": the trial three-fight version, offered beside the full one.
	_btn_tutorial_short = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_tutorial_short.pressed.connect(_on_tutorial_short)
	_board.add_child(_btn_tutorial_short)
	_dress_pause_button(_btn_tutorial_short)
	_hook_hover(_btn_tutorial_short)

	_btn_peek = KIT.choice_tag("pause.peek", Vector2(128, 16))
	_btn_peek.pressed.connect(_on_peek)
	_board.add_child(_btn_peek)
	_dress_pause_button(_btn_peek)
	_hook_hover(_btn_peek)

	_btn_give_up = KIT.choice_tag("pause.give_up", Vector2(128, 16))
	_btn_give_up.pressed.connect(_on_give_up)
	_board.add_child(_btn_give_up)
	_dress_pause_button(_btn_give_up)
	_hook_hover(_btn_give_up)

	_btn_go_deeper = KIT.choice_tag("pause.go_deeper", Vector2(128, 16))
	_btn_go_deeper.pressed.connect(_on_go_deeper)
	_board.add_child(_btn_go_deeper)
	_dress_pause_button(_btn_go_deeper)
	_hook_hover(_btn_go_deeper)

	_btn_victory_code = KIT.choice_tag("pause.victory_code", Vector2(128, 16))
	_btn_victory_code.pressed.connect(_on_victory_code)
	_board.add_child(_btn_victory_code)
	_dress_pause_button(_btn_victory_code)
	_hook_hover(_btn_victory_code)

	_btn_nickname = KIT.choice_tag("pause.nickname_none", Vector2(128, 16))
	_btn_nickname.pressed.connect(_on_nickname)
	_board.add_child(_btn_nickname)
	_dress_pause_button(_btn_nickname)
	_hook_hover(_btn_nickname)

	## Shared SettingsPanel (Sound + Video pages) — same type as title Settings.
	## Toggle copy keys (also applied inside SettingsPanel.apply_toggle_labels):
	## settings.sparkles.on / settings.sparkles.off
	## settings.invert_scroll.on / settings.invert_scroll.off
	## settings.reduce_motion.on / settings.reduce_motion.off
	## settings.sound / settings.video / settings.back
	_settings_panel = SETTINGS_PANEL.new()
	## Wave 2: Back from Settings returns to the 5-button pause root.
	_settings_panel.setup(audio, true)
	_settings_panel.sparkles_toggled.connect(func(on: bool) -> void:
		sparkles_on = on
		sparkles_toggled.emit(on)
	)
	_settings_panel.invert_scroll_toggled.connect(func(on: bool) -> void:
		invert_scroll = on
		invert_scroll_toggled.emit(on)
	)
	_settings_panel.reduce_motion_toggled.connect(func(on: bool) -> void:
		reduce_motion = on
		reduce_motion_toggled.emit(on)
	)
	_settings_panel.page_changed.connect(func(_p: String) -> void:
		apply_copy()
		_layout_buttons()
	)
	_settings_panel.back_pressed.connect(func() -> void:
		if _on_settings_subpage():
			_settings_panel.show_page("main")
			apply_copy()
			_layout_buttons()
		else:
			_set_page("main")
	)
	_board.add_child(_settings_panel)
	## Aliases so existing layout/copy paths keep working.
	_btn_sparkles = _settings_panel._btn_sparkles
	_btn_invert = _settings_panel._btn_invert
	_btn_reduce = _settings_panel._btn_reduce
	_master = _settings_panel.volume_slider("Master")

	_btn_quit = KIT.choice_tag("pause.quit", Vector2(128, 16))
	_btn_quit.pressed.connect(_on_quit)
	if not OS.has_feature("web"):
		_board.add_child(_btn_quit)
		_dress_pause_button(_btn_quit)
		_hook_hover(_btn_quit)
	else:
		_btn_quit.visible = false

	## Developer Mode is opt-in via `--dev-menu` only (never normal F5 playtest Settings).
	if _dev_menu_enabled():
		_btn_dev = KIT.choice_tag("pause.resume", Vector2(128, 16))
		_btn_dev.text = "Developer Mode"
		_btn_dev.pressed.connect(_on_developer)
		_board.add_child(_btn_dev)
		_dress_pause_button(_btn_dev)
		_hook_hover(_btn_dev)
		_btn_fresh = KIT.choice_tag("pause.resume", Vector2(152, 16))
		_btn_fresh.text = "Fresh Save"
		_btn_fresh.pressed.connect(_on_fresh)
		_btn_fresh.visible = false
		_board.add_child(_btn_fresh)
		_dress_pause_button(_btn_fresh)
		_hook_hover(_btn_fresh)
		_btn_complete = KIT.choice_tag("pause.resume", Vector2(160, 16))
		_btn_complete.text = "One Hundred Percent Complete"
		_btn_complete.pressed.connect(_on_complete)
		_btn_complete.visible = false
		_board.add_child(_btn_complete)
		_dress_pause_button(_btn_complete)
		_hook_hover(_btn_complete)
		_btn_path_quick = KIT.choice_tag("pause.resume", Vector2(160, 16))
		_btn_path_quick.text = "Complete Quick Path"
		_btn_path_quick.pressed.connect(_on_path.bind("quick"))
		_btn_path_quick.visible = false
		_board.add_child(_btn_path_quick)
		_dress_pause_button(_btn_path_quick)
		_hook_hover(_btn_path_quick)
		_btn_path_deeper = KIT.choice_tag("pause.resume", Vector2(160, 16))
		_btn_path_deeper.text = "Complete Deeper Path"
		_btn_path_deeper.pressed.connect(_on_path.bind("deeper"))
		_btn_path_deeper.visible = false
		_board.add_child(_btn_path_deeper)
		_dress_pause_button(_btn_path_deeper)
		_hook_hover(_btn_path_deeper)
		_btn_path_big = KIT.choice_tag("pause.resume", Vector2(160, 16))
		_btn_path_big.text = "Complete Big Path"
		_btn_path_big.pressed.connect(_on_path.bind("big"))
		_btn_path_big.visible = false
		_board.add_child(_btn_path_big)
		_dress_pause_button(_btn_path_big)
		_hook_hover(_btn_path_big)
		_btn_buckets = KIT.choice_tag("pause.resume", Vector2(152, 16))
		_btn_buckets.text = "Bucket Progress"
		_btn_buckets.pressed.connect(_on_buckets)
		_btn_buckets.visible = false
		_board.add_child(_btn_buckets)
		_dress_pause_button(_btn_buckets)
		_hook_hover(_btn_buckets)
		_btn_dev_back = KIT.choice_tag("pause.resume", Vector2(128, 16))
		_btn_dev_back.text = "Back"
		_btn_dev_back.pressed.connect(_on_dev_back)
		_btn_dev_back.visible = false
		_board.add_child(_btn_dev_back)
		_dress_pause_button(_btn_dev_back)
		_hook_hover(_btn_dev_back)
		## Slice 4 pop-in comparison — developer page only, never on the main pause list.
		_btn_tutorial_popin = KIT.choice_tag("pause.resume", Vector2(160, 16))
		_btn_tutorial_popin.text = "Pop-in tutorial"
		_btn_tutorial_popin.pressed.connect(_on_tutorial_popin)
		_btn_tutorial_popin.visible = false
		_board.add_child(_btn_tutorial_popin)
		_dress_pause_button(_btn_tutorial_popin)
		_hook_hover(_btn_tutorial_popin)

	## Matching carved-crest Give Up confirmation: destructive Yes vs safe No.
	_confirm = PanelContainer.new()
	_confirm.name = "GiveUpConfirm"
	_confirm.visible = false
	_confirm.z_index = 3
	_confirm.position = Vector2(48, 160)
	_confirm.size = Vector2(_BOARD_W - 96.0, 360)
	_confirm.add_theme_stylebox_override("panel", Crest.confirm_panel_style())
	_confirm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board.add_child(_confirm)
	var ask := VBoxContainer.new()
	ask.add_theme_constant_override("separation", 18)
	ask.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm.add_child(ask)
	## Confirm ask copy stays Nunito (theme body) — crest title alone is Crimson Pro.
	_confirm_ask = KIT.label("pause.give_up_ask", Crest.CONFIRM_ASK_FONT_PX, Crest.PARCHMENT, true)
	_confirm_ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_ask.custom_minimum_size = Vector2(_BOARD_W - 180.0, 56)
	_confirm_ask.font_color = Crest.PARCHMENT
	if _confirm_ask.has_method("set_card_title_face"):
		_confirm_ask.set_card_title_face(false)
	ask.add_child(_confirm_ask)
	_confirm_yes = KIT.choice_tag("pause.give_up_yes", Vector2(140, 18))
	_confirm_yes.custom_minimum_size = Vector2(420, 64)
	_confirm_yes.size = Vector2(420, 64)
	_confirm_yes.pressed.connect(_on_give_up_yes)
	Crest.dress_danger_button(_confirm_yes)
	ask.add_child(_confirm_yes)
	_hook_hover(_confirm_yes)
	_confirm_no = KIT.choice_tag("pause.give_up_no", Vector2(140, 18))
	_confirm_no.custom_minimum_size = Vector2(420, 64)
	_confirm_no.size = Vector2(420, 64)
	_confirm_no.pressed.connect(_on_give_up_no)
	Crest.dress_safe_button(_confirm_no)
	ask.add_child(_confirm_no)
	_hook_hover(_confirm_no)

	if _dev_menu_enabled():
		## Opt-in `--dev-menu` strip. Hidden during in-run pause so gameplay never leaks
		## Play Latest / Roster / Script under the Wave 2 five-button menu.
		_editor_row = HBoxContainer.new()
		_editor_row.name = "EditorChromeRow"
		_editor_row.position = Vector2(24, 1000)
		_editor_row.add_theme_constant_override("separation", 10)
		_editor_row.visible = false
		add_child(_editor_row)
		_editor_row.add_child(_btn("Play Latest", Color("3a3220"), Color("e8c36a"), _pick.bind("latest"), 160))
		_editor_row.add_child(_btn("Developer Test", Color("1c1814"), Color("8a8178"), _pick.bind("dev"), 180))
		_editor_row.add_child(_btn("Roster", Color("3a2820"), Color("c4a574"), _on_roster, 110))
		_editor_row.add_child(_btn("Script", Color("3a2820"), Color("c4a574"), _on_script, 110))
	_layout_buttons()
	apply_copy()


func apply_copy() -> void:
	if _title:
		if _page == "developer":
			_title.text = "Developer Mode"
		elif _page == "settings" and _settings_panel != null and _settings_panel.has_method("page"):
			match str(_settings_panel.page()):
				"sound":
					_title.text = COPY.text("settings.sound", "Sound Settings")
				"video":
					_title.text = COPY.text("settings.video", "Video Settings")
				"keys":
					_title.text = COPY.text("settings.keys", "Key Bindings")
				_:
					## Settings sub-page keeps the Settings label (not the crest "Paused").
					_title.text = COPY.text("title.menu.settings", "Settings")
		elif _confirm != null and _confirm.visible:
			_title.text = COPY.text("pause.give_up", "Give up")
		else:
			## Crest root title — Nathan locked "Paused" (Dec 25 audit screen 14).
			_title.text = COPY.text("pause.settings", "Paused")
		## Crest title stays Crimson Pro Bold after copy refresh.
		Crest.dress_crest_title(_title)
	if _hint:
		_hint.text = COPY.text("pause.hint", "")
	if _btn_resume:
		_btn_resume.text = COPY.text("pause.resume", "Resume")
	if _btn_settings:
		## Button stays "Settings"; crest uses pause.settings → "Paused".
		_btn_settings.text = COPY.text("title.menu.settings", "Settings")
	if _btn_rules:
		_btn_rules.text = COPY.text("pause.how_to_play", "How to play")
	if _btn_tutorial:
		_btn_tutorial.text = COPY.text("pause.replay_tutorial", "Replay tutorial")
	if _btn_tutorial_short:
		_btn_tutorial_short.text = COPY.text("pause.short_tutorial", "Short tutorial")
	if _btn_tutorial_popin:
		_btn_tutorial_popin.text = "Pop-in tutorial"
	if _btn_quit:
		_btn_quit.text = COPY.text("pause.quit", "Quit")
	if _btn_peek:
		_btn_peek.text = COPY.text("pause.peek", "")
	if _btn_give_up:
		_btn_give_up.text = COPY.text("pause.give_up", "Give up")
	if _btn_go_deeper:
		_btn_go_deeper.text = COPY.text("pause.go_deeper", "Go deeper")
	if _btn_victory_code:
		_btn_victory_code.text = COPY.text("pause.victory_code", "My victory code")
	if _btn_nickname:
		_btn_nickname.text = nickname_label(nickname_text)
	if _btn_dev:
		_btn_dev.text = "Developer Mode"
	if _btn_fresh:
		_btn_fresh.text = "Fresh Save"
	if _btn_complete:
		_btn_complete.text = "One Hundred Percent Complete"
	if _btn_path_quick:
		_btn_path_quick.text = "Complete Quick Path"
	if _btn_path_deeper:
		_btn_path_deeper.text = "Complete Deeper Path"
	if _btn_path_big:
		_btn_path_big.text = "Complete Big Path"
	if _btn_buckets:
		_btn_buckets.text = "Bucket Progress"
	if _btn_dev_back:
		_btn_dev_back.text = "Back"
	## Re-assert Nunito / danger chrome after text refresh (FitButton can strip faces).
	for b in [_btn_resume, _btn_settings, _btn_rules, _btn_tutorial, _btn_tutorial_short,
			_btn_tutorial_popin,
			_btn_peek, _btn_give_up, _btn_go_deeper, _btn_victory_code, _btn_nickname,
			_btn_quit, _btn_dev, _btn_fresh, _btn_complete, _btn_path_quick, _btn_path_deeper,
			_btn_path_big, _btn_buckets, _btn_dev_back]:
		if b != null and bool(b.get_meta("carved_crest", false)):
			Crest.dress_menu_button(b)
	if _confirm_yes != null:
		Crest.dress_danger_button(_confirm_yes)
	if _confirm_no != null:
		Crest.dress_safe_button(_confirm_no)


func _on_settings_subpage() -> bool:
	if _settings_panel == null:
		return false
	if _settings_panel.has_method("is_subpage"):
		return bool(_settings_panel.is_subpage())
	if _settings_panel.has_method("page"):
		var p := str(_settings_panel.page())
		return p == "sound" or p == "video"
	return false


func _collect_visible(buttons: Array) -> Array:
	var shown: Array = []
	for b in buttons:
		if b == null or not b.visible or b.get_parent() != _board:
			continue
		shown.append(b)
	return shown


func _dress_pause_button(b: Button) -> void:
	## Carved crest parchment / brass stack (Nunito). Replaces wooden slim_tag look.
	if b == null:
		return
	Crest.dress_menu_button(b)


func _place_row(b2: Button, y: float, row_h: float, on_dev: bool) -> float:
	var tag_w: float = 128.0 * PX
	var wide: bool = on_dev and b2 != _btn_dev_back
	var w: float = (160.0 * PX) if wide else tag_w
	## Keep carved crest chrome through layout (do not re-apply wooden slim_tag).
	if not bool(b2.get_meta("carved_crest", false)):
		_dress_pause_button(b2)
	elif bool(b2.get_meta("carved_danger", false)):
		Crest.dress_danger_button(b2)
	else:
		Crest.dress_menu_button(b2)
	b2.custom_minimum_size = Vector2(w, row_h)
	b2.size = Vector2(w, row_h)
	var x: float = (_BOARD_W - w) * 0.5 if wide else _BTN_X
	b2.position = Vector2(x, y)
	return y


func _layout_buttons() -> void:
	## Wave 2: 5 clean top-level buttons — Resume, Give up, Quit, Settings, How to play.
	## Settings opens the shared panel (Video / Sound / Key Bindings) plus nickname,
	## victory code, and Developer Mode.
	var on_dev: bool = _page == "developer"
	var on_settings: bool = _page == "settings"
	var on_sub: bool = on_settings and _on_settings_subpage()
	var on_main: bool = (not on_dev) and (not on_settings)
	if _btn_resume:
		_btn_resume.visible = on_main
	if _btn_settings:
		_btn_settings.visible = on_main
	if _btn_peek:
		_btn_peek.visible = false
	if _btn_rules:
		_btn_rules.visible = on_main and _in_run and show_rules
	## Cabin (not mid-run): Replay + Short tutorial stay on the pause board.
	## In a run, Wave 2 keeps the five clean buttons and hides these.
	if _btn_tutorial:
		_btn_tutorial.visible = on_main and (not _in_run) and show_tutorial
	if _btn_tutorial_short:
		_btn_tutorial_short.visible = on_main and (not _in_run) and show_tutorial
	if _btn_give_up:
		_btn_give_up.visible = on_main and _in_run
	if _btn_go_deeper:
		_btn_go_deeper.visible = false
	if _btn_victory_code:
		_btn_victory_code.visible = on_settings and (not on_sub) and show_victory_code
	if _btn_nickname:
		_btn_nickname.visible = on_settings and (not on_sub) and show_nickname
		_btn_nickname.text = nickname_label(nickname_text)
	if _settings_panel:
		_settings_panel.visible = on_settings
		_settings_panel.sparkles_on = sparkles_on
		_settings_panel.invert_scroll = invert_scroll
		_settings_panel.reduce_motion = reduce_motion
		_settings_panel.apply_toggle_labels()
	if _btn_quit:
		_btn_quit.visible = on_main and not OS.has_feature("web")
	if _btn_dev:
		_btn_dev.visible = on_settings and (not on_sub) and _dev_menu_enabled()
	if _btn_fresh:
		_btn_fresh.visible = on_dev
	if _btn_complete:
		_btn_complete.visible = on_dev
	if _btn_path_quick:
		_btn_path_quick.visible = on_dev
	if _btn_path_deeper:
		_btn_path_deeper.visible = on_dev
	if _btn_path_big:
		_btn_path_big.visible = on_dev
	if _btn_buckets:
		_btn_buckets.visible = false
	if _btn_tutorial_popin:
		_btn_tutorial_popin.visible = on_dev
	if _btn_dev_back:
		_btn_dev_back.visible = on_dev
	if _lever_label:
		_lever_label.visible = on_main and lever_note != ""
		if lever_note != "":
			_lever_label.set_plain(lever_note)
	if _master:
		_master.visible = on_sub and _settings_panel != null and str(_settings_panel.page()) == "sound"
	var shown_top: Array = []
	var shown_bottom: Array = []
	if on_dev:
		shown_top = _collect_visible([_btn_fresh, _btn_path_quick, _btn_path_deeper, _btn_path_big, _btn_complete, _btn_tutorial_popin, _btn_dev_back])
	elif on_main:
		## Wave 2 in-run order: Resume, How to play, Settings, Give up, Quit.
		## Cabin (not mid-run): Replay + Short tutorial also collect (visibility gated above).
		shown_top = _collect_visible([_btn_resume, _btn_tutorial, _btn_tutorial_short, _btn_rules, _btn_settings, _btn_give_up, _btn_quit])
	else:
		shown_bottom = _collect_visible([_btn_nickname, _btn_victory_code, _btn_dev])
	var panel_rows: int = 0
	if _settings_panel != null and _settings_panel.visible:
		if _settings_panel.has_method("visible_row_count"):
			panel_rows = int(_settings_panel.visible_row_count())
		else:
			panel_rows = 2
		if on_sub:
			panel_rows += 1
	var row_count: int = shown_top.size() + shown_bottom.size() + panel_rows
	var gap: float = _ROW_GAP
	var row_h: float = _ROW_H
	var avail: float = _CONTENT_BOTTOM - _CONTENT_TOP
	var block: float = 0.0
	if row_count > 0:
		block = float(row_count) * row_h + float(maxi(row_count - 1, 0)) * gap
		if block < avail and row_count > 1:
			## Equal vertical spacing across the five top-level buttons.
			gap = (avail - float(row_count) * row_h) / float(row_count - 1)
			gap = clampf(gap, _ROW_GAP, 40.0)
			block = float(row_count) * row_h + float(row_count - 1) * gap
		if block > avail:
			gap = 0.0
			if row_count > 1:
				gap = maxf(0.0, (avail - float(row_count) * row_h) / float(row_count - 1))
			block = float(row_count) * row_h + float(maxi(row_count - 1, 0)) * gap
			if block > avail:
				gap = 0.0
				row_h = maxf(40.0, avail / float(row_count))
				block = float(row_count) * row_h
	var y: float = _CONTENT_TOP + maxf(0.0, (avail - block) * 0.5)
	for b2 in shown_top:
		y = _place_row(b2, y, row_h, on_dev) + row_h + gap
	if _settings_panel != null and _settings_panel.visible:
		if _settings_panel.has_method("is_wide") and _settings_panel.is_wide():
			y = _CONTENT_TOP - 4.0
		_settings_panel.position = Vector2((_BOARD_W - 512.0) * 0.5, y)
		if _settings_panel.has_method("layout_rows"):
			_settings_panel.layout_rows(row_h, gap)
		elif _settings_panel._rows:
			_settings_panel._rows.add_theme_constant_override("separation", int(gap))
			for child in _settings_panel._rows.get_children():
				if child is Control:
					(child as Control).custom_minimum_size = Vector2(512.0, row_h)
					(child as Control).size = Vector2(512.0, row_h)
		if panel_rows > 0:
			y += float(panel_rows) * row_h + float(maxi(panel_rows - 1, 0)) * gap + gap
	for b3 in shown_bottom:
		y = _place_row(b3, y, row_h, on_dev) + row_h + gap


func _set_page(page: String) -> void:
	_page = page
	apply_copy()
	_layout_buttons()


func _add_slider(host: Node, which: String, label: String) -> VolumeSlider:
	var sl := VolumeSlider.new()
	sl.setup(which, label)
	sl.value_changed.connect(_on_slider.bind(which))
	host.add_child(sl)
	return sl


func _btn(text: String, fill: Color, rim: Color, cb: Callable, width: float = 140) -> Button:
	## Cause 9: pause/settings chip buttons — readable floor, taller padding.
	const LEG := preload("res://scripts/ui/text_legibility.gd")
	var b := FitButton.new()
	b.max_font_size = LEG.FLOOR_BUTTON
	b.min_font_size = LEG.FLOOR_BODY
	b.text = text
	b.custom_minimum_size = Vector2(width, 40)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color", LEG.LIGHT_INK)
	var n := StyleBoxFlat.new()
	n.bg_color = fill
	n.border_color = rim
	n.set_border_width_all(2)
	n.set_corner_radius_all(999)
	n.content_margin_left = 14
	n.content_margin_right = 14
	n.content_margin_top = 8
	n.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate()
	(h as StyleBoxFlat).bg_color = fill.lightened(0.16)
	b.add_theme_stylebox_override("hover", h)
	b.pressed.connect(cb)
	_hook_hover(b)
	return b


func _hook_hover(b: Button) -> void:
	## Dynamic reduce-motion lookup inside JuiceUi — do not freeze the bool at hook time.
	JuiceUi.hook_button(b)
	b.mouse_entered.connect(func() -> void:
		if _audio and _audio.has_method("play_event"):
			_audio.play_event(&"ui.hover_menu")
	)
	## Consistent click SFX across Pause / Settings (Batch E audio juice).
	if not bool(b.get_meta("pause_click_sfx", false)):
		b.set_meta("pause_click_sfx", true)
		b.pressed.connect(_play_menu_click)


func _play_menu_click() -> void:
	if _audio == null:
		return
	if _audio.has_method("play_event"):
		_audio.play_event(&"ui.click2")
	else:
		_audio.play("click", -10.0)


func open_menu(in_run: bool = true) -> void:
	_in_run = in_run
	_keep_paused = get_tree().paused
	_page = "main"
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("main", false)
	if _confirm:
		_confirm.visible = false
	## In-run: five Wave 2 buttons only. Editor chrome stays cabin/title-only.
	if _editor_row != null:
		_editor_row.visible = (not _in_run) and _dev_menu_enabled()
	_layout_buttons()
	apply_copy()
	if _audio:
		_sfx_ready = false
		if _settings_panel and _settings_panel.has_method("sync_from_audio"):
			_settings_panel._audio = _audio
			_settings_panel.sync_from_audio()
		elif _master:
			_master.set_linear(_audio.master_lin)
		_sfx_ready = true
		if _audio.has_method("on_pause"):
			_audio.on_pause(true)
		if _audio.has_method("play_event"):
			_audio.play_event(&"ui.menu_open")
	visible = true
	move_to_front()
	get_tree().paused = true
	if _board:
		## Recenter every open (viewport may differ from setup). No TRANS_BACK overshoot
		## that could park the crest above the top edge (Dec 24 audit screen 14).
		_center_board()
		var target_y: float = _board_y
		_board.position.y = target_y - _BOARD_H * 0.35
		if _veil:
			_veil.modulate.a = 1.0
		if JuiceUi.reduce_motion_enabled(self):
			_board.position.y = target_y
		else:
			var tw := JuiceUi.process_tween(self)
			if tw != null:
				tw.set_trans(Tween.TRANS_QUAD)
				tw.set_ease(Tween.EASE_OUT)
				tw.tween_property(_board, "position:y", target_y, 0.18)
				tw.finished.connect(func() -> void:
					if _board != null and is_instance_valid(_board):
						_board.position.y = _board_y
				)
			else:
				_board.position.y = target_y


func close_menu() -> void:
	if _close_tw != null and is_instance_valid(_close_tw):
		_close_tw.kill()
		_close_tw = null
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.resume")
	elif _audio:
		_audio.play("click", -10.0)
	if _audio and _audio.has_method("on_pause"):
		_audio.on_pause(false)
	_page = "main"
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("main", false)
	if _board == null or JuiceUi.reduce_motion_enabled(self):
		visible = false
		if not _keep_paused:
			get_tree().paused = false
		closed.emit()
		return
	var off_y: float = _board_y - _BOARD_H * 0.45
	_close_tw = JuiceUi.process_tween(self)
	_close_tw.set_parallel(true)
	_close_tw.tween_property(_board, "position:y", off_y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _veil:
		_close_tw.tween_property(_veil, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await JuiceUi.await_tween(self, _close_tw)
	_close_tw = null
	visible = false
	if _veil:
		_veil.modulate.a = 1.0
	_center_board()
	if not _keep_paused:
		get_tree().paused = false
	closed.emit()


## True only when the player launched with `--dev-menu` (never plain editor F5 playtest).
static func _dev_menu_enabled() -> bool:
	if not ReleaseConfig.developer_commands():
		return false
	for arg in OS.get_cmdline_user_args():
		if str(arg) == _DEV_MENU_FLAG:
			return true
	for arg in OS.get_cmdline_args():
		if str(arg) == _DEV_MENU_FLAG:
			return true
	return false


## Seat the 800×720 carved plate fully inside the design viewport with generous margins.
func _center_board() -> void:
	if _board == null:
		return
	var vp: Vector2 = size
	if vp.x < 8.0 or vp.y < 8.0:
		vp = Vector2(1680.0, 1040.0)
	var x: float = (vp.x - _BOARD_W) * 0.5
	var y: float = (vp.y - _BOARD_H) * 0.5
	x = clampf(x, _BOARD_MARGIN, maxf(_BOARD_MARGIN, vp.x - _BOARD_W - _BOARD_MARGIN))
	y = clampf(y, _BOARD_MARGIN, maxf(_BOARD_MARGIN, vp.y - _BOARD_H - _BOARD_MARGIN))
	_board_y = y
	_board.position = Vector2(x, y)
	_board.size = Vector2(_BOARD_W, _BOARD_H)


func _on_slider(value: float, which: String) -> void:
	if _audio == null:
		return
	var lin: float = value / 100.0
	match which:
		"Master":
			_audio.set_master(lin)
			if _audio.has_method("set_ambience"):
				_audio.set_ambience(lin)
		"Music":
			_audio.set_music(lin)
		"SFX":
			_audio.set_sfx(lin)
			if _audio.has_method("set_ui"):
				_audio.set_ui(lin)
			if _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.slider_tick", {"bus": "SFX"})


func settings_panel_node():
	return _settings_panel


func open_sound_page() -> void:
	## Leave the pause root so the shared Settings panel is actually visible.
	_page = "settings"
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("sound")
		apply_copy()
		_layout_buttons()


func open_video_page() -> void:
	## Leave the pause root so Video Preferences (Help Level, etc.) are on screen.
	## Callers that only call open_video_page after open_menu used to stay on Pause.
	_page = "settings"
	visible = true
	move_to_front()
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("video")
		apply_copy()
		_layout_buttons()


func _on_sparkles() -> void:
	sparkles_on = not sparkles_on
	if _settings_panel:
		_settings_panel.sparkles_on = sparkles_on
		_settings_panel.apply_toggle_labels()
	sparkles_toggled.emit(sparkles_on)


func _on_invert_scroll() -> void:
	invert_scroll = not invert_scroll
	if _settings_panel:
		_settings_panel.invert_scroll = invert_scroll
		_settings_panel.apply_toggle_labels()
	invert_scroll_toggled.emit(invert_scroll)


func _on_reduce_motion() -> void:
	reduce_motion = not reduce_motion
	if _settings_panel:
		_settings_panel.reduce_motion = reduce_motion
		_settings_panel.apply_toggle_labels()
	reduce_motion_toggled.emit(reduce_motion)


func _on_resume() -> void:
	close_menu()


func _pick(mode: String) -> void:
	if _audio:
		_audio.play("confirm", -8.0)
	close_menu()
	mode_picked.emit(mode)


func _on_roster() -> void:
	if _audio:
		_audio.play("book", -10.0)
	visible = false
	roster_pressed.emit()


func _on_script() -> void:
	if _audio:
		_audio.play("book", -10.0)
	visible = false
	script_pressed.emit()


func _on_quit() -> void:
	get_tree().paused = false
	quit_pressed.emit()
	get_tree().quit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_menu()


func _on_tutorial_short() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	tutorial_short_pressed.emit()


func _on_tutorial_popin() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	tutorial_popin_pressed.emit()


func _on_tutorial() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	tutorial_pressed.emit()


func _on_rules() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	rules_pressed.emit()


func _on_peek() -> void:
	peek_pressed.emit()


func _on_give_up() -> void:
	if _confirm:
		_confirm.visible = true
		apply_copy()


func _on_open_settings() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	_page = "settings"
	if _settings_panel and _settings_panel.has_method("show_page"):
		_settings_panel.show_page("main", false)
	apply_copy()
	_layout_buttons()


func _on_go_deeper() -> void:
	close_menu()
	go_deeper_pressed.emit()


func _on_victory_code() -> void:
	close_menu()
	victory_code_pressed.emit()


static func nickname_label(nick: String) -> String:
	var n := nick.strip_edges()
	if n == "":
		return COPY.text("pause.nickname_none", "Pick a nickname")
	return COPY.fill("pause.nickname", {"name": n}, "Nickname: {name}")


func _on_nickname() -> void:
	close_menu()
	nickname_pressed.emit()


func _on_give_up_yes() -> void:
	_confirm.visible = false
	## Leaving the run — never keep the pre-menu pause latch (stuck SceneTree.paused).
	_keep_paused = false
	close_menu()
	give_up_confirmed.emit()


func _on_give_up_no() -> void:
	if _confirm:
		_confirm.visible = false
	apply_copy()


func _on_developer() -> void:
	_set_page("developer")


func _on_dev_back() -> void:
	## Wave 2: Developer Mode lives under Settings, so Back returns there.
	if _audio:
		_audio.play("click", -10.0)
	_set_page("settings")


func _on_fresh() -> void:
	if _audio:
		_audio.play("confirm", -8.0)
	fresh_save_pressed.emit()


func _on_complete() -> void:
	if _audio:
		_audio.play("confirm", -8.0)
	complete_save_pressed.emit()


func _on_path(kind: String) -> void:
	if _audio:
		_audio.play("confirm", -8.0)
	playtest_path_pressed.emit(kind)


func _on_buckets() -> void:
	if _audio:
		_audio.play("book", -10.0)
	bucket_progress_pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _master != null and _master.slider != null and _master.slider.has_focus():
		if event is InputEventKey and event.pressed:
			return
	if event.is_action_pressed("ui_cancel"):
		if _confirm and _confirm.visible:
			_confirm.visible = false
			apply_copy()
		elif _page == "developer":
			_set_page("settings")
		elif _page == "settings" and _on_settings_subpage():
			_settings_panel.show_page("main")
			apply_copy()
			_layout_buttons()
		elif _page == "settings":
			_set_page("main")
		else:
			close_menu()
		get_viewport().set_input_as_handled()
