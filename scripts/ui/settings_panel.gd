extends Control
## Shared settings panel. Main page: Sound Settings + Video Settings + Key Bindings.
## Video page: every switch in a two-column grid by subject, with a live picture of the one
## you point at, then Preferences. Keys page (Visual Picker Option C): compact parchment
## drawer of rebinds beside a live interactive wheel preview (curved arrows carry A/D).
## Sound: Master / Music / SFX (0–100) with Mute beside Master. UI folds into SFX;
## Ambience folds into Master. Used by Esc pause and title Settings.

signal closed
signal sparkles_toggled(on: bool)
signal invert_scroll_toggled(on: bool)
signal reduce_motion_toggled(on: bool)
signal back_pressed
signal page_changed(page: String)

const COPY := preload("res://scripts/player_copy.gd")
const GAME_SPEED := preload("res://scripts/game_speed.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")
const KEY_PLAY := preload("res://scripts/keys/key_play.gd")
const COMFORT := preload("res://scripts/comfort.gd")
const STUCK := preload("res://scripts/stuck_helper.gd")
const PREVIEW := preload("res://scripts/ui/settings_preview.gd")
const KEY_WHEEL := preload("res://scripts/ui/key_wheel.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const TextLegibility := preload("res://scripts/ui/text_legibility.gd")
const PX := 4.0

## The two wide pages reach past the one-column rows, evenly on both sides.
const WIDE_W := 688.0
## Keys Option C: compact drawer + live wheel preview (wider than Video).
const KEYS_W := 760.0
const DRAWER_W := 300.0
const DRAWER_PAD := 12.0
const KEY_ROW_H := 44.0
const KEY_ROW_STEP := 48.0
const GRID_COL := 340.0
const GRID_H := 44.0
const GRID_STEP := 48.0
const HEAD_H := 30.0
const PREVIEW_H := 108.0

const ROW_W := 512.0
const ROW_H := 64.0
const ROW_SEP := 8.0

var _audio
var _sfx_ready: bool = false
var sparkles_on: bool = true
var invert_scroll: bool = false
var reduce_motion: bool = false

var _btn_sparkles: Button
var _btn_invert: Button
var _btn_reduce: Button
var _btn_speed: Button
var _btn_death_ask: Button
var _btn_help_level: Button
var _btn_hover_text: Button
var _btn_key_labels: Button
var _btn_item_words: Button
var _btn_manual_spin: Button
var _btn_fullscreen: Button
var _btn_mute: Button
var _btn_text_size: Button
var _btn_talk_speed: Button
var _btn_shake: Button
var _btn_sound: Button
var _btn_video: Button
## Playtest builds only: the switch for quiet play data (fights, picks, run ends).
var _btn_play_data: Button
var _play_data_status: Label
var _btn_keys: Button
## Keys page: one row per fight key, then the reset row.
var _key_rows: Dictionary = {} ## action -> Button
var _btn_keys_reset: Button
## The action waiting for a key, or "".
var _listen: String = ""
var _sliders: Dictionary = {} ## which -> VolumeSlider
var _master_row: HBoxContainer
var _btn_back: Button
var _rows: VBoxContainer
var _scroll: ScrollContainer
var show_back: bool = true
var _page: String = "main"
var _custom_back_pos: bool = false
var _video_page: Control
var _keys_page: Control
var _keys_drawer: Control
var _keys_title: Label
var _preview: Control
var _key_wheel: Control
var _btn_video_reset: Button


func setup(audio, p_show_back: bool = true) -> void:
	_audio = audio
	show_back = p_show_back
	name = "SettingsPanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	sync_from_audio()
	apply_toggle_labels()


func _build() -> void:
	_scroll = ScrollContainer.new()
	_scroll.name = "RowsScroll"
	_scroll.position = Vector2.ZERO
	_scroll.custom_minimum_size = Vector2(ROW_W + 8.0, 0)
	_scroll.size = Vector2(ROW_W + 8.0, 520.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scroll)

	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.position = Vector2.ZERO
	_rows.custom_minimum_size = Vector2(ROW_W, 0)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	_rows.add_theme_constant_override("separation", int(ROW_SEP))
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_rows)

	_btn_sound = KIT.choice_tag("settings.sound", Vector2(128, 16))
	_btn_sound.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_sound.size = Vector2(ROW_W, ROW_H)
	_btn_sound.text = COPY.text("settings.sound", "Sound Settings")
	_btn_sound.pressed.connect(_on_sound)
	_rows.add_child(_btn_sound)
	_hook_hover(_btn_sound)

	_btn_video = KIT.choice_tag("settings.video", Vector2(128, 16))
	_btn_video.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_video.size = Vector2(ROW_W, ROW_H)
	_btn_video.text = COPY.text("settings.video", "Video Settings")
	_btn_video.pressed.connect(_on_video)
	_rows.add_child(_btn_video)
	_hook_hover(_btn_video)

	if PlaytestFlag.chrome():
		_btn_play_data = KIT.choice_tag("pause.resume", Vector2(128, 16))
		_btn_play_data.name = "PlayData"
		_btn_play_data.custom_minimum_size = Vector2(ROW_W, ROW_H)
		_btn_play_data.size = Vector2(ROW_W, ROW_H)
		_btn_play_data.text = _play_data_text()
		_btn_play_data.tooltip_text = COPY.text("settings.play_data.tip", "")
		_btn_play_data.pressed.connect(_on_play_data)
		_rows.add_child(_btn_play_data)
		_hook_hover(_btn_play_data)
	## Keys page: change the fight keys. Phones have no keys, so no button there.
	_btn_keys = _row_button(COPY.text("settings.keys", "Key Bindings"), _on_keys_page)
	for a in BINDS.ACTIONS:
		_key_rows[a] = _row_button(_key_row_text(a), _on_key_row.bind(a))
	_btn_keys_reset = _row_button(COPY.text("settings.keys.reset", "Reset to Defaults"), _on_keys_reset)
	## Mute lives beside Master on the Sound page (Batch 4 B1-15) — not on main.
	_btn_mute = KIT.choice_tag("pause.resume", Vector2(56, 16))
	_btn_mute.custom_minimum_size = Vector2(140, ROW_H)
	_btn_mute.size = Vector2(140, ROW_H)
	_btn_mute.text = _mute_text()
	_btn_mute.pressed.connect(_on_mute)
	_hook_hover(_btn_mute)

	_btn_sparkles = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_sparkles.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_sparkles.size = Vector2(ROW_W, ROW_H)
	_btn_sparkles.text = COPY.text("settings.sparkles.on", "Shine on cards: on")
	_btn_sparkles.pressed.connect(_on_sparkles)
	_rows.add_child(_btn_sparkles)
	_hook_hover(_btn_sparkles)

	_btn_invert = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_invert.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_invert.size = Vector2(ROW_W, ROW_H)
	_btn_invert.text = COPY.text("settings.invert_scroll.off", "Invert scroll: off")
	_btn_invert.pressed.connect(_on_invert)
	_rows.add_child(_btn_invert)
	_hook_hover(_btn_invert)

	_btn_reduce = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_reduce.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_reduce.size = Vector2(ROW_W, ROW_H)
	_btn_reduce.text = COPY.text("settings.reduce_motion.off", "Reduce motion: off")
	_btn_reduce.pressed.connect(_on_reduce)
	_rows.add_child(_btn_reduce)
	_hook_hover(_btn_reduce)

	## Fight speed: 1x / 1.5x / 2x. Saved with the sound settings; main.gd reads it each frame.
	_btn_speed = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_speed.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_speed.size = Vector2(ROW_W, ROW_H)
	_btn_speed.text = _speed_text()
	_btn_speed.pressed.connect(_on_speed)
	_rows.add_child(_btn_speed)
	_hook_hover(_btn_speed)

	## Safety: ask before a click that ends the run (scripts/death_ask.gd). On by default.
	_btn_death_ask = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_death_ask.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_death_ask.size = Vector2(ROW_W, ROW_H)
	_btn_death_ask.text = _death_ask_text()
	_btn_death_ask.pressed.connect(_on_death_ask)
	_rows.add_child(_btn_death_ask)
	_hook_hover(_btn_death_ask)

	## Slice 5: stuck helper density — Full / Minimal / Off (scripts/stuck_helper.gd).
	_btn_help_level = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_help_level.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_help_level.size = Vector2(ROW_W, ROW_H)
	_btn_help_level.text = _help_level_text()
	_btn_help_level.pressed.connect(_on_help_level)
	_rows.add_child(_btn_help_level)
	_hook_hover(_btn_help_level)

	## Comfort: a larger hover box for items and monsters.
	_btn_hover_text = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_hover_text.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_hover_text.size = Vector2(ROW_W, ROW_H)
	_btn_hover_text.text = _hover_text_text()
	_btn_hover_text.pressed.connect(_on_hover_text)
	_rows.add_child(_btn_hover_text)
	_hook_hover(_btn_hover_text)

	## Key caps on the buttons and items in a fight.
	_btn_key_labels = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_key_labels.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_key_labels.size = Vector2(ROW_W, ROW_H)
	_btn_key_labels.text = _key_labels_text()
	_btn_key_labels.pressed.connect(_on_key_labels)
	_rows.add_child(_btn_key_labels)
	_hook_hover(_btn_key_labels)

	## Words under item pictures: first few outings, always, or never.
	_btn_item_words = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_item_words.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_item_words.size = Vector2(ROW_W, ROW_H)
	_btn_item_words.text = _item_words_text()
	_btn_item_words.pressed.connect(_on_item_words)
	_rows.add_child(_btn_item_words)
	_hook_hover(_btn_item_words)
	## Pace: press every Spin yourself instead of the wheel Spinning after each fight. Off by default.
	_btn_manual_spin = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_manual_spin.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_manual_spin.size = Vector2(ROW_W, ROW_H)
	_btn_manual_spin.text = _manual_spin_text()
	_btn_manual_spin.pressed.connect(_on_manual_spin)
	_rows.add_child(_btn_manual_spin)
	_hook_hover(_btn_manual_spin)

	## Comfort: fill the screen. The label reads the real window state, because a browser
	## can refuse the request or the player can leave fullscreen with Esc.
	_btn_fullscreen = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_fullscreen.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_fullscreen.size = Vector2(ROW_W, ROW_H)
	_btn_fullscreen.text = _fullscreen_text()
	_btn_fullscreen.pressed.connect(_on_fullscreen)
	_rows.add_child(_btn_fullscreen)
	_hook_hover(_btn_fullscreen)

	## Comfort: every word in the game larger (scripts/ui/text_size.gd).
	_btn_text_size = _toggle_row(_text_size_text(), _on_text_size)
	## Comfort: how fast Nib's lines type out.
	_btn_talk_speed = _toggle_row(_talk_speed_text(), _on_talk_speed)
	## Comfort: whole-screen shakes, apart from Reduce motion.
	_btn_shake = _toggle_row(_shake_text(), _on_shake)

	## Sound page: Master (+ Mute) / Music / SFX. UI → SFX, Ambience → Master.
	_master_row = HBoxContainer.new()
	_master_row.name = "MasterRow"
	_master_row.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_master_row.size = Vector2(ROW_W, ROW_H)
	_master_row.add_theme_constant_override("separation", 8)
	_master_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_master_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(_master_row)

	for pair in [
		["Master", "pause.master"],
		["Music", "pause.music"],
		["SFX", "pause.sound"],
	]:
		var which: String = pair[0]
		var key: String = pair[1]
		var label := COPY.text(key, which)
		var sl := VolumeSlider.new()
		sl.setup(which, label)
		sl.value_changed.connect(_on_slider.bind(which))
		if which == "Master":
			sl.custom_minimum_size = Vector2(ROW_W - 148.0, ROW_H)
			sl.size = Vector2(ROW_W - 148.0, ROW_H)
			_master_row.add_child(sl)
			_master_row.add_child(_btn_mute)
		else:
			_rows.add_child(sl)
		_sliders[which] = sl
		_hook_hover(sl)

	_btn_back = KIT.choice_tag("settings.back", Vector2(88, 16))
	_btn_back.text = COPY.text("settings.back", "Back")
	_btn_back.custom_minimum_size = Vector2(352, 64)
	_btn_back.size = Vector2(352, 64)
	_btn_back.pressed.connect(_on_back)
	add_child(_btn_back)
	_hook_hover(_btn_back)
	_build_video_page()
	_build_keys_page()
	for b in [_btn_sound, _btn_video, _btn_play_data, _btn_keys, _btn_mute, _btn_back]:
		if b != null:
			KIT.slim_tag(b)
	_apply_page()


func _wide_page(page_name: String) -> Control:
	var c := Control.new()
	c.name = page_name
	c.position = Vector2((ROW_W - WIDE_W) * 0.5, 0)
	## STOP so empty parchment under the grid still belongs to this page (not a sibling board).
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.visible = false
	add_child(c)
	return c


func _heading(host: Control, at: Vector2, key: String, fallback: String) -> void:
	var l := Label.new()
	GameFonts.dress_title(l, 24)
	l.text = COPY.text(key, fallback)
	l.add_theme_color_override("font_color", TextLegibility.LIGHT_INK)
	l.position = at
	l.size = Vector2(GRID_COL, HEAD_H)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(l)


func _seat(b: Button, host: Control, r: Rect2) -> void:
	if b.get_parent() != null:
		b.get_parent().remove_child(b)
	host.add_child(b)
	KIT.slim_tag(b)
	## Without this a button may not be narrower than its words, and would not shrink.
	b.clip_text = true
	b.set_meta("seat", r)
	_reseat(b)


func _reseat(b: Button) -> void:
	var r: Rect2 = b.get_meta("seat")
	b.custom_minimum_size = r.size
	b.position = r.position
	b.size = r.size


## Subject columns on top, the live picture, then Preferences and its reset at the bottom.
func _build_video_page() -> void:
	_video_page = _wide_page("VideoPage")
	var right: float = WIDE_W - GRID_COL
	_heading(_video_page, Vector2(8, 0), "settings.group.words", "Words")
	_heading(_video_page, Vector2(right + 8, 0), "settings.group.screen", "Screen")
	var words := [[_btn_text_size, "text_size"], [_btn_hover_text, "hover_text"], [_btn_item_words, "item_words"], [_btn_talk_speed, "talk_speed"]]
	var screen := [[_btn_fullscreen, "fullscreen"], [_btn_shake, "shake"], [_btn_sparkles, "sparkles"], [_btn_key_labels, "key_labels"]]
	for i in 4:
		var y: float = HEAD_H + float(i) * GRID_STEP
		_seat_switch(words[i], Rect2(0, y, GRID_COL, GRID_H))
		_seat_switch(screen[i], Rect2(right, y, GRID_COL, GRID_H))
	var below: float = HEAD_H + 4.0 * GRID_STEP + 4.0
	_preview = PREVIEW.new()
	_preview.name = "Preview"
	_preview.position = Vector2(0, below)
	_preview.size = Vector2(WIDE_W, PREVIEW_H)
	_video_page.add_child(_preview)
	below += PREVIEW_H + 2.0
	_heading(_video_page, Vector2(8, below), "settings.group.preferences", "Preferences")
	below += HEAD_H
	_btn_video_reset = _row_button(COPY.text("settings.video.reset", "Reset to Defaults"), _on_video_reset)
	var prefs := [[_btn_reduce, "reduce_motion"], [_btn_speed, "speed"], [_btn_invert, "invert"], [_btn_death_ask, "death_ask"], [_btn_manual_spin, "manual_spin"], [_btn_help_level, "help_level"]]
	for i in prefs.size():
		_seat_switch(prefs[i], Rect2(right * float(i % 2), below + floorf(float(i) * 0.5) * GRID_STEP, GRID_COL, GRID_H))
	## Six prefs → three rows; Reset sits on the next row, left column.
	_seat(_btn_video_reset, _video_page, Rect2(0, below + 3.0 * GRID_STEP, GRID_COL, GRID_H))
	_dress_reset(_btn_video_reset)
	_btn_video_reset.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_video_reset.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_video_reset.z_index = 2
	_video_page.size = Vector2(WIDE_W, below + 4.0 * GRID_STEP)
	_fit_host_to_wide_page()


func _seat_switch(pair: Array, r: Rect2) -> void:
	var b: Button = pair[0]
	_seat(b, _video_page, r)
	b.set_meta("preview", str(pair[1]))
	b.mouse_entered.connect(_show_preview.bind(str(pair[1])))
	b.pressed.connect(_show_preview.bind(str(pair[1])))


func preview_node() -> Control:
	return _preview


func _show_preview(which: String) -> void:
	if _preview != null:
		_preview.show_for(which, _preview_value(which))


func _preview_value(which: String) -> Variant:
	match which:
		"text_size":
			return text_size()
		"hover_text":
			return hover_text_large()
		"item_words":
			return item_words_mode()
		"talk_speed":
			return talk_speed()
		"fullscreen":
			return is_fullscreen()
		"shake":
			return screen_shake()
		"sparkles":
			return sparkles_on
		"key_labels":
			return key_labels()
		"reduce_motion":
			return reduce_motion
		"speed":
			return game_speed()
		"invert":
			return invert_scroll
		"death_ask":
			return death_ask()
		"manual_spin":
			return manual_spin()
		"help_level":
			return help_level()
	return null


## Resets stand apart from the switches: dark red wood, light words.
func _dress_reset(b: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color("6e2418"), "hover": Color("8f3222"), "pressed": Color("531a11")}[state]
		sb.border_color = Color("e0a040") if state == "hover" else Color("1c0f07")
		sb.set_border_width_all(4)
		sb.set_content_margin_all(6)
		b.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, TextLegibility.LIGHT_INK)


## Every Video and Preferences switch back to how a new game has it.
## Fullscreen defaults to off (windowed) and the Video row updates to match.
func _on_video_reset() -> void:
	if not sparkles_on:
		_on_sparkles()
	if invert_scroll:
		_on_invert()
	if reduce_motion:
		_on_reduce()
	if _audio != null:
		for pair in [["set_game_speed", 1.0], ["set_death_ask", true], ["set_help_level", ""], ["set_hover_text_large", false], ["set_key_labels", true],
				["set_item_words", "auto"], ["set_manual_spin", false], ["set_text_size", 0], ["set_talk_speed", COMFORT.TALK_NORMAL],
				["set_screen_shake", true]]:
			if _audio.has_method(pair[0]):
				_audio.call(pair[0], pair[1])
		if _audio.has_method("play_event"):
			_audio.play_event(&"ui.resume")
	## Default is windowed. Apply even when already windowed so the label syncs.
	_reset_fullscreen_to_default()


## Fullscreen is not saved across boots; Reset still returns it to the new-game default.
func _reset_fullscreen_to_default() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	apply_toggle_labels()
	if is_inside_tree():
		get_tree().create_timer(0.35, true, false, true).timeout.connect(apply_toggle_labels)


func _build_keys_page() -> void:
	## Option C — Compact Drawer (left) + Live Wheel Preview (right).
	_keys_page = _wide_page("KeysPage")
	_keys_page.position = Vector2((ROW_W - KEYS_W) * 0.5, 0)
	_keys_drawer = _make_keys_drawer()
	_keys_page.add_child(_keys_drawer)
	_key_wheel = KEY_WHEEL.new()
	_key_wheel.name = "KeyWheel"
	_key_wheel.position = Vector2(DRAWER_W + 16.0, 4.0)
	_keys_page.add_child(_key_wheel)
	_key_wheel.cap_pressed.connect(_on_key_row)
	## Rows start near the top of the drawer (no duplicate KeysTitle header).
	var y: float = 16.0
	for a in BINDS.ACTIONS:
		var b: Button = _key_rows[a]
		_seat(b, _keys_drawer, Rect2(DRAWER_PAD, y, DRAWER_W - DRAWER_PAD * 2.0, KEY_ROW_H))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GameFonts.dress_body(b, 18, true)
		b.add_theme_color_override("font_color", TextLegibility.DARK_INK)
		b.add_theme_color_override("font_hover_color", TextLegibility.DARK_INK)
		b.add_theme_color_override("font_pressed_color", TextLegibility.DARK_INK)
		_dress_drawer_row(b)
		b.mouse_entered.connect(_on_key_row_hover.bind(a))
		b.mouse_exited.connect(_on_key_row_unhover.bind(a))
		y += KEY_ROW_STEP
	var note := Label.new()
	note.name = "FixedKeys"
	GameFonts.dress_body(note, 15, true)
	note.text = COPY.text("settings.keys.fixed", "1-5 and Shift+1-5 use your items. Tab reads the monsters.")
	note.add_theme_color_override("font_color", TextLegibility.DARK_INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	note.position = Vector2(DRAWER_PAD, y + 4.0)
	note.size = Vector2(DRAWER_W - DRAWER_PAD * 2.0, 56.0)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_drawer.add_child(note)
	_seat(_btn_keys_reset, _keys_drawer, Rect2(DRAWER_PAD, y + 64.0, DRAWER_W - DRAWER_PAD * 2.0, KEY_ROW_H))
	_dress_reset(_btn_keys_reset)
	GameFonts.dress_body(_btn_keys_reset, 18, true)
	_keys_drawer.size = Vector2(DRAWER_W, maxf(y + 120.0, KEY_WHEEL.VIEW.y + 8.0))
	_keys_page.size = Vector2(KEYS_W, maxf(_keys_drawer.size.y, KEY_WHEEL.VIEW.y + 12.0))


func _make_keys_drawer() -> Control:
	## Plain Control so rebind rows can be seated absolutely (PanelContainer would reflow them).
	var drawer := Control.new()
	drawer.name = "KeysDrawer"
	drawer.position = Vector2(0, 4)
	drawer.size = Vector2(DRAWER_W, 460)
	drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := Panel.new()
	paper.name = "DrawerPaper"
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f0e6d8")
	sb.border_color = Color("c9a45c")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	paper.add_theme_stylebox_override("panel", sb)
	drawer.add_child(paper)
	## No in-drawer "Key Bindings" title — pause crest / title plaque already name the page.
	## A second KeysTitle stacked on the plaque was the Dec 24 audit screen 15 duplicate (+ "lic" clip).
	_keys_title = null
	return drawer


## Compact parchment row chrome (Nunito already on the button).
func _dress_drawer_row(b: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		match state:
			"hover":
				sb.bg_color = Color("fff3d6")
				sb.border_color = Color("e8c36a")
			"pressed":
				sb.bg_color = Color("e4d4b8")
				sb.border_color = Color("c9a45c")
			_:
				sb.bg_color = Color("e7d5ac")
				sb.border_color = Color("8a693e")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		b.add_theme_stylebox_override(state, sb)


func _on_key_row_hover(action: String) -> void:
	if _key_wheel != null:
		_key_wheel.hint(action)
		if _key_wheel.has_method("demo") and _listen == "":
			_key_wheel.demo(action)


func _on_key_row_unhover(_action: String) -> void:
	if _key_wheel != null:
		_key_wheel.hint("")


## The pages laid out by hand, not in the row column.
func is_wide() -> bool:
	return _page == "video" or _page == "keys"


func wide_page_size() -> Vector2:
	var pg: Control = _video_page if _page == "video" else _keys_page
	return pg.size if is_wide() and pg != null else Vector2.ZERO


func _toggle_row(text: String, cb: Callable) -> Button:
	return _row_button(text, cb)


func _row_button(text: String, act: Callable) -> Button:
	var b: Button = KIT.choice_tag("pause.resume", Vector2(128, 16))
	b.custom_minimum_size = Vector2(ROW_W, ROW_H)
	b.size = Vector2(ROW_W, ROW_H)
	b.text = text
	b.pressed.connect(act)
	_rows.add_child(b)
	_hook_hover(b)
	return b


func page() -> String:
	return _page


func visible_row_count() -> int:
	if _rows == null:
		return 0
	var n := 0
	for child in _rows.get_children():
		if child is Control and (child as Control).visible:
			n += 1
	return n


func is_subpage() -> bool:
	return _page == "sound" or _page == "video" or _page == "keys"


func show_page(p_page: String, emit_change: bool = true) -> void:
	var next: String = p_page
	if next != "sound" and next != "video" and next != "keys":
		next = "main"
	_stop_listening()
	if _page == next:
		_apply_page()
		return
	_page = next
	_apply_page()
	if emit_change:
		page_changed.emit(_page)


func _apply_page() -> void:
	var on_sound: bool = _page == "sound"
	var on_video: bool = _page == "video"
	var on_keys: bool = _page == "keys"
	var on_main: bool = not on_sound and not on_video and not on_keys
	if _video_page:
		_video_page.visible = on_video
	if _keys_page:
		_keys_page.visible = on_keys
	if _scroll:
		_scroll.visible = not is_wide()
	for host in [_video_page, _key_wheel, _keys_page, _keys_drawer]:
		if host == null:
			continue
		for b in host.get_children():
			if b.has_meta("seat"):
				_reseat(b)
	if _btn_video_reset != null:
		_btn_video_reset.visible = on_video
		_btn_video_reset.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_wide():
		_fit_host_to_wide_page()
	if _preview and not on_video:
		_preview.show_for("", null)
	if _btn_sound:
		_btn_sound.visible = on_main
	if _btn_video:
		_btn_video.visible = on_main
	if _btn_play_data:
		_btn_play_data.visible = on_main
	if _play_data_status:
		_play_data_status.visible = on_main and _play_data_status.text != ""
	if _btn_keys:
		_btn_keys.visible = on_main and has_keys()
	for b in _key_rows.values():
		(b as Control).visible = on_keys
	if _btn_keys_reset:
		_btn_keys_reset.visible = on_keys
	if _master_row:
		_master_row.visible = on_sound
	if _btn_mute:
		_btn_mute.visible = on_sound
	if _btn_sparkles:
		_btn_sparkles.visible = on_video
	if _btn_invert:
		_btn_invert.visible = on_video
	if _btn_reduce:
		_btn_reduce.visible = on_video
	if _btn_speed:
		_btn_speed.visible = on_video
	if _btn_death_ask:
		_btn_death_ask.visible = on_video
	if _btn_help_level:
		_btn_help_level.visible = on_video
	if _btn_hover_text:
		_btn_hover_text.visible = on_video
	if _btn_key_labels:
		_btn_key_labels.visible = on_video
	if _btn_item_words:
		_btn_item_words.visible = on_video
	if _btn_manual_spin:
		_btn_manual_spin.visible = on_video
	if _btn_fullscreen:
		_btn_fullscreen.visible = on_video
	for b in [_btn_text_size, _btn_talk_speed, _btn_shake]:
		if b:
			b.visible = on_video
	for which in _sliders.keys():
		var sl: Control = _sliders[which] as Control
		if sl == null:
			continue
		## Master lives inside _master_row; Music/SFX are direct children.
		sl.visible = on_sound
	if _btn_back:
		_btn_back.visible = on_sound or on_video or on_keys or show_back
		_btn_back.custom_minimum_size = Vector2(352, 64)
		_btn_back.size = Vector2(352, 64)
		_layout_back()
	_fit_above_back()


func _layout_back() -> void:
	if _btn_back == null or _custom_back_pos:
		return
	if is_wide():
		_back_under_wide_page()
		return
	var n: int = visible_row_count()
	var y: float = float(n) * ROW_H + float(maxi(n, 0)) * ROW_SEP + 24.0
	if n <= 0:
		y = 24.0
	_btn_back.position = Vector2((ROW_W - 352.0) * 0.5, y)
	_size_scroll_to_back()


func _back_under_wide_page() -> void:
	_btn_back.custom_minimum_size = Vector2(352.0, 48.0)
	_btn_back.size = Vector2(352.0, 48.0)
	_btn_back.position = Vector2((ROW_W - 352.0) * 0.5, wide_page_size().y + 6.0)


## Grow this host so the wide page (which starts at a negative x) stays inside our hit rect.
## Otherwise a sibling pause/title board can swallow clicks on Reset at the right edge.
func _fit_host_to_wide_page() -> void:
	var pg: Control = _video_page if _page == "video" else _keys_page
	if pg == null or not pg.visible:
		return
	var left: float = minf(0.0, pg.position.x)
	var right: float = maxf(ROW_W + 8.0, pg.position.x + pg.size.x)
	var bottom: float = pg.position.y + pg.size.y
	if _btn_back != null and _btn_back.visible and not _custom_back_pos:
		bottom = maxf(bottom, _btn_back.position.y + _btn_back.size.y)
	elif _btn_back != null and _btn_back.visible:
		bottom = maxf(bottom, _btn_back.position.y + _btn_back.size.y)
	size = Vector2(right - left, maxf(bottom, size.y))
	## Keep children visually where they were when left is negative.
	if left < 0.0 and position.x + left >= 0.0:
		## Only shift our own origin when we are free to — title/pause set position.
		pass


func set_back_position(pos: Vector2) -> void:
	_custom_back_pos = true
	if _btn_back:
		_btn_back.position = pos
	_fit_above_back()


## The title screen pins Back to one spot. Long pages scroll above it instead of spilling.
## (The Esc menu lays the rows out itself with layout_rows.)
func _fit_above_back() -> void:
	_size_scroll_to_back()
	if not _custom_back_pos or _btn_back == null:
		return
	## Keep a readable row height; ScrollContainer handles overflow past Back.
	layout_rows(ROW_H, ROW_SEP)


func _size_scroll_to_back() -> void:
	if _scroll == null:
		return
	var back_y: float = 520.0
	if _btn_back != null and _btn_back.visible:
		back_y = maxf(120.0, _btn_back.position.y - 12.0)
	_scroll.size = Vector2(ROW_W + 8.0, back_y)
	_scroll.custom_minimum_size = Vector2(ROW_W + 8.0, back_y)


func layout_rows(row_h: float, gap: float) -> void:
	if is_wide():
		if _btn_back and not _custom_back_pos:
			_back_under_wide_page()
		return
	## Wave 2: equal vertical spacing across Title Settings / Sound / Play data rows.
	var n: int = visible_row_count()
	var use_gap: float = gap
	var use_h: float = row_h
	var avail: float = 520.0
	if _scroll != null and _scroll.size.y > 80.0:
		avail = _scroll.size.y
	if n > 0:
		var block: float = float(n) * use_h + float(maxi(n - 1, 0)) * use_gap
		if block < avail - 8.0 and n > 1:
			use_gap = maxf(use_gap, (avail - float(n) * use_h) / float(n - 1))
			use_gap = minf(use_gap, 36.0)
	if _rows:
		_rows.add_theme_constant_override("separation", int(use_gap))
		_rows.alignment = BoxContainer.ALIGNMENT_CENTER
		for child in _rows.get_children():
			if child is Control and (child as Control).visible:
				var c := child as Control
				if c == _master_row:
					c.custom_minimum_size = Vector2(ROW_W, use_h)
					c.size = Vector2(ROW_W, use_h)
					continue
				c.custom_minimum_size = Vector2(ROW_W, use_h)
				c.size = Vector2(ROW_W, use_h)
	if _btn_back and _btn_back.visible and not _custom_back_pos:
		_btn_back.custom_minimum_size = Vector2(352.0, use_h)
		_btn_back.size = Vector2(352.0, use_h)
		_btn_back.position = Vector2((ROW_W - 352.0) * 0.5, float(n) * (use_h + use_gap))
	_size_scroll_to_back()


## Hand the panel its sound-and-settings store after it was built. The title screen builds
## its panel before the store exists; without this its sliders and Fight speed did nothing.
func set_audio(audio) -> void:
	_audio = audio
	sync_from_audio()
	apply_toggle_labels()


func has_audio() -> bool:
	return _audio != null


func sync_from_audio() -> void:
	if _audio == null:
		return
	_sfx_ready = false
	_set_slider("Master", float(_audio.master_lin) if "master_lin" in _audio else 1.0)
	_set_slider("Music", float(_audio.music_lin) if "music_lin" in _audio else 1.0)
	_set_slider("SFX", float(_audio.sfx_lin) if "sfx_lin" in _audio else 1.0)
	_sfx_ready = true


func _set_slider(which: String, lin: float) -> void:
	var sl: VolumeSlider = _sliders.get(which) as VolumeSlider
	if sl:
		sl.set_linear(lin)


func volume_slider(which: String) -> VolumeSlider:
	return _sliders.get(which) as VolumeSlider


func toggle_buttons() -> Array:
	return [_btn_sparkles, _btn_invert, _btn_reduce, _btn_speed, _btn_hover_text, _btn_key_labels, _btn_item_words, _btn_fullscreen, _btn_text_size, _btn_talk_speed, _btn_shake]


func apply_toggle_labels() -> void:
	if _btn_sparkles:
		_btn_sparkles.text = COPY.text(
			"settings.sparkles.on" if sparkles_on else "settings.sparkles.off",
			"Shine on cards: on" if sparkles_on else "Shine on cards: off"
		)
	if _btn_invert:
		_btn_invert.text = COPY.text(
			"settings.invert_scroll.on" if invert_scroll else "settings.invert_scroll.off",
			"Invert scroll: on" if invert_scroll else "Invert scroll: off"
		)
	if _btn_reduce:
		_btn_reduce.text = COPY.text(
			"settings.reduce_motion.on" if reduce_motion else "settings.reduce_motion.off",
			"Reduce motion: on" if reduce_motion else "Reduce motion: off"
		)
	if _btn_speed:
		_btn_speed.text = _speed_text()
	if _btn_death_ask:
		_btn_death_ask.text = _death_ask_text()
	if _btn_help_level:
		_btn_help_level.text = _help_level_text()
	if _btn_hover_text:
		_btn_hover_text.text = _hover_text_text()
	if _btn_key_labels:
		_btn_key_labels.text = _key_labels_text()
	if _btn_item_words:
		_btn_item_words.text = _item_words_text()
	if _btn_manual_spin:
		_btn_manual_spin.text = _manual_spin_text()
	if _btn_fullscreen:
		_btn_fullscreen.text = _fullscreen_text()
	if _btn_mute:
		_btn_mute.text = _mute_text()
	if _btn_text_size:
		_btn_text_size.text = _text_size_text()
	if _btn_talk_speed:
		_btn_talk_speed.text = _talk_speed_text()
	if _btn_shake:
		_btn_shake.text = _shake_text()
	if _btn_sound:
		_btn_sound.text = COPY.text("settings.sound", "Sound Settings")
	if _btn_video:
		_btn_video.text = COPY.text("settings.video", "Video Settings")
	if _btn_play_data:
		_btn_play_data.text = _play_data_text()
	if _btn_keys:
		_btn_keys.text = COPY.text("settings.keys", "Key Bindings")
	for a in _key_rows.keys():
		(_key_rows[a] as Button).text = _key_row_text(a)
	if _btn_keys_reset:
		_btn_keys_reset.text = COPY.text("settings.keys.reset", "Reset to Defaults")
	if _key_wheel:
		_key_wheel.listening = _listen
	if _preview and str(_preview.which) != "":
		_show_preview(str(_preview.which))


func _hook_hover(ctrl: Control) -> void:
	if ctrl == null:
		return
	if ctrl is BaseButton:
		JuiceUi.hook_button(ctrl as BaseButton)
		## Consistent click SFX across Settings toggles (pairs with pause menu clicks).
		if not bool(ctrl.get_meta("settings_click_sfx", false)):
			ctrl.set_meta("settings_click_sfx", true)
			(ctrl as BaseButton).pressed.connect(_play_click)
	if not bool(ctrl.get_meta("settings_hover_sfx", false)):
		ctrl.set_meta("settings_hover_sfx", true)
		ctrl.mouse_entered.connect(func() -> void:
			if _audio and _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.hover_menu")
		)


func _play_click() -> void:
	if _audio and _sfx_ready and _audio.has_method("play_event"):
		_audio.play_event(&"ui.click2")


func _on_slider(value: float, which: String) -> void:
	if _audio == null:
		return
	var lin: float = value / 100.0
	match which:
		"Master":
			if _audio.has_method("set_master"):
				_audio.set_master(lin)
			## Ambience folds into Master (Batch 4 B1-15).
			if _audio.has_method("set_ambience"):
				_audio.set_ambience(lin)
		"Music":
			if _audio.has_method("set_music"):
				_audio.set_music(lin)
		"SFX":
			if _audio.has_method("set_sfx"):
				_audio.set_sfx(lin)
			## UI sounds fold into SFX (Batch 4 B1-15).
			if _audio.has_method("set_ui"):
				_audio.set_ui(lin)
			if _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.slider_tick", {"bus": "SFX"})


func _on_sparkles() -> void:
	sparkles_on = not sparkles_on
	apply_toggle_labels()
	sparkles_toggled.emit(sparkles_on)


func _on_invert() -> void:
	invert_scroll = not invert_scroll
	apply_toggle_labels()
	invert_scroll_toggled.emit(invert_scroll)


func _on_reduce() -> void:
	reduce_motion = not reduce_motion
	apply_toggle_labels()
	reduce_motion_toggled.emit(reduce_motion)


func game_speed() -> float:
	if _audio != null and "game_speed" in _audio:
		return GAME_SPEED.clean(float(_audio.game_speed))
	return 1.0


func _speed_text() -> String:
	return COPY.text("settings.game_speed", "Animation speed: {speed}").replace("{speed}", GAME_SPEED.label(game_speed()))


func _on_speed() -> void:
	if _audio != null and _audio.has_method("set_game_speed"):
		_audio.set_game_speed(GAME_SPEED.next(game_speed()))
	apply_toggle_labels()


func death_ask() -> bool:
	return _audio == null or not ("death_ask" in _audio) or bool(_audio.death_ask)


func _death_ask_text() -> String:
	return COPY.text("settings.death_ask.on" if death_ask() else "settings.death_ask.off")


func _on_death_ask() -> void:
	if _audio != null and _audio.has_method("set_death_ask"):
		_audio.set_death_ask(not death_ask())
	apply_toggle_labels()


func help_level() -> String:
	if _audio != null and "help_level" in _audio:
		return STUCK.clean_level(_audio.help_level)
	return ""


func _help_level_text() -> String:
	var saved: String = help_level()
	if saved == "":
		## Unset: show the post-tutorial default so the row never says Auto.
		return STUCK.level_label("minimal")
	return STUCK.level_label(saved)


func _on_help_level() -> void:
	if _audio != null and _audio.has_method("set_help_level"):
		_audio.set_help_level(STUCK.next_level(help_level()))
	apply_toggle_labels()


func key_labels() -> bool:
	return _audio == null or not ("key_labels" in _audio) or bool(_audio.key_labels)


func _key_labels_text() -> String:
	if key_labels():
		return COPY.text("settings.key_labels.on", "Key labels: on")
	return COPY.text("settings.key_labels.off", "Key labels: off")


func _on_key_labels() -> void:
	if _audio != null and _audio.has_method("set_key_labels"):
		_audio.set_key_labels(not key_labels())
	apply_toggle_labels()


func _play_data_text() -> String:
	if TELEMETRY.sharing_on():
		return COPY.text("settings.play_data.on", "Play data: on")
	return COPY.text("settings.play_data.off", "Play data: off")


func _on_play_data() -> void:
	TELEMETRY.set_sharing(not TELEMETRY.sharing_on())
	apply_toggle_labels()
	_show_play_data_status()


func _show_play_data_status() -> void:
	if _btn_play_data == null:
		return
	if _play_data_status == null:
		_play_data_status = Label.new()
		_play_data_status.name = "PlayDataStatus"
		_play_data_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_play_data_status.custom_minimum_size = Vector2(ROW_W, 36)
		GameFonts.dress_body(_play_data_status, 18, true)
		_play_data_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_play_data_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		## Light on the dark board: dark ink here was all but invisible, so the button
		## looked as if it did nothing.
		_play_data_status.add_theme_color_override("font_color", TextLegibility.LIGHT_INK)
		_play_data_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx: int = _btn_play_data.get_index()
		_rows.add_child(_play_data_status)
		_rows.move_child(_play_data_status, idx + 1)
	if TELEMETRY.sharing_on():
		_play_data_status.text = COPY.text(
			"settings.play_data.status.on",
			"On — quiet run notes go to Nathan. Your typed Feedback still sends either way."
		)
	else:
		_play_data_status.text = COPY.text(
			"settings.play_data.status.off",
			"Off — no quiet run notes. Your typed Feedback still sends."
		)
	_play_data_status.modulate.a = 1.0
	_play_data_status.visible = _page == "main"
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.resume")
	## Wave 2: fade the note out cleanly after a few seconds so it does not linger.
	var note: Label = _play_data_status
	var tw := JuiceUi.process_tween(self)
	if tw != null:
		tw.tween_interval(2.8)
		tw.tween_property(note, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if note != null and is_instance_valid(note):
				note.visible = false
				note.text = ""
				note.modulate.a = 1.0
				page_changed.emit(_page)
		)
	## The Esc menu lays its own buttons round these rows; tell it there is one more.
	page_changed.emit(_page)


func item_words_mode() -> String:
	if _audio == null or not ("item_words" in _audio):
		return "auto"
	return str(_audio.item_words)


func _item_words_text() -> String:
	var mode: String = item_words_mode()
	return COPY.text("settings.item_words.%s" % mode, "")


func _on_item_words() -> void:
	if _audio != null and _audio.has_method("set_item_words"):
		_audio.set_item_words(preload("res://scripts/item_words.gd").next_mode(item_words_mode()))
	apply_toggle_labels()


func manual_spin() -> bool:
	return _audio != null and "manual_spin" in _audio and bool(_audio.manual_spin)


func _manual_spin_text() -> String:
	return COPY.text("settings.manual_spin.on" if manual_spin() else "settings.manual_spin.off")


func _on_manual_spin() -> void:
	if _audio != null and _audio.has_method("set_manual_spin"):
		_audio.set_manual_spin(not manual_spin())
	apply_toggle_labels()


func hover_text_large() -> bool:
	return _audio != null and "hover_text_large" in _audio and bool(_audio.hover_text_large)


func _hover_text_text() -> String:
	if hover_text_large():
		return COPY.text("settings.hover_text.large", "Hover text: large")
	return COPY.text("settings.hover_text.normal", "Hover text: normal")


func _on_hover_text() -> void:
	if _audio != null and _audio.has_method("set_hover_text_large"):
		_audio.set_hover_text_large(not hover_text_large())
	apply_toggle_labels()


func muted() -> bool:
	return _audio != null and "muted" in _audio and bool(_audio.muted)


func _mute_text() -> String:
	if muted():
		return COPY.text("settings.mute.on", "Mute: on")
	return COPY.text("settings.mute.off", "Mute: off")


func _on_mute() -> void:
	if _audio != null and _audio.has_method("set_muted"):
		_audio.set_muted(not muted())
	apply_toggle_labels()


func text_size() -> int:
	if _audio != null and "text_size" in _audio:
		return COMFORT.clean_text_size(int(_audio.text_size))
	return 0


func _text_size_text() -> String:
	var i: int = text_size()
	return COPY.text(COMFORT.TEXT_KEYS[i], COMFORT.TEXT_WORDS[i])


func _on_text_size() -> void:
	if _audio != null and _audio.has_method("set_text_size"):
		_audio.set_text_size(COMFORT.next_text_size(text_size()))
	apply_toggle_labels()


func talk_speed() -> int:
	if _audio != null and "talk_speed" in _audio:
		return COMFORT.clean_talk_speed(int(_audio.talk_speed))
	return COMFORT.TALK_NORMAL


func _talk_speed_text() -> String:
	var i: int = talk_speed()
	return COPY.text(COMFORT.TALK_KEYS[i], COMFORT.TALK_WORDS[i])


func _on_talk_speed() -> void:
	if _audio != null and _audio.has_method("set_talk_speed"):
		_audio.set_talk_speed(COMFORT.next_talk_speed(talk_speed()))
	apply_toggle_labels()


func screen_shake() -> bool:
	return _audio == null or not ("screen_shake" in _audio) or bool(_audio.screen_shake)


func _shake_text() -> String:
	if screen_shake():
		return COPY.text("settings.screen_shake.on", "Screen shake: on")
	return COPY.text("settings.screen_shake.off", "Screen shake: off")


func _on_shake() -> void:
	if _audio != null and _audio.has_method("set_screen_shake"):
		_audio.set_screen_shake(not screen_shake())
	apply_toggle_labels()


static func is_fullscreen() -> bool:
	var mode: int = DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _fullscreen_text() -> String:
	if is_fullscreen():
		return COPY.text("settings.fullscreen.on", "Fullscreen: on")
	return COPY.text("settings.fullscreen.off", "Fullscreen: off")


func _on_fullscreen() -> void:
	## Not saved: a browser only allows this from a click, so it cannot be restored at boot.
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED if is_fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN
		)
	## The mode changes a frame or two later (and may be refused), so relabel after it settles.
	apply_toggle_labels()
	if is_inside_tree():
		get_tree().create_timer(0.35, true, false, true).timeout.connect(apply_toggle_labels)


func _on_sound() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	show_page("sound")


func _on_video() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	show_page("video")


func _on_back() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.resume")
	if is_subpage():
		show_page("main")
		return
	back_pressed.emit()
	closed.emit()


## --- Keys page ---

## Phones and tablets have no keys to change.
static func has_keys() -> bool:
	return not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"))


func _on_keys_page() -> void:
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.menu_open")
	show_page("keys")


func _key_row_text(action: String) -> String:
	if action == _listen:
		return COPY.fill("settings.keys.listen", {"action": BINDS.action_label(action)}, "Press a key for {action}")
	return COPY.fill("settings.keys.row", {"action": BINDS.action_label(action), "key": BINDS.label(BINDS.key(action))}, "{action}: {key}")


func listening() -> String:
	return _listen


func _on_key_row(action: String) -> void:
	_listen = "" if _listen == action else action
	BINDS.listening = _listen != ""
	apply_toggle_labels()
	## Live preview: clicking a cap / row demos how that bind steers the wheel.
	if _listen == "" and _key_wheel != null and _key_wheel.has_method("demo"):
		_key_wheel.demo(action)
	elif _key_wheel != null:
		_key_wheel.hint(action)


func _stop_listening() -> void:
	if _listen == "":
		return
	_listen = ""
	BINDS.listening = false
	apply_toggle_labels()


func _on_keys_reset() -> void:
	_stop_listening()
	_store_keys({})
	if _audio and _audio.has_method("play_event"):
		_audio.play_event(&"ui.resume")


func _store_keys(map: Dictionary) -> void:
	if _audio != null and _audio.has_method("set_fight_keys"):
		_audio.set_fight_keys(map)
	else:
		BINDS.use(map)
	apply_toggle_labels()


## The next key press goes to the row that is waiting. Esc keeps the old key.
func _input(event: InputEvent) -> void:
	if _listen == "" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if not is_visible_in_tree():
		_stop_listening()
		return
	var k := KEY_PLAY.key_name(event as InputEventKey)
	if k == "":
		return
	get_viewport().set_input_as_handled()
	if k == "ESC":
		_stop_listening()
		return
	if not BINDS.allowed(k):
		if _audio and _audio.has_method("play"):
			_audio.play("error", -18.0, 1.2)
		return
	var action := _listen
	_listen = ""
	BINDS.listening = false
	_store_keys(BINDS.with_key(BINDS.current(), action, k))
	## After a successful rebind, play the live wheel preview for that action.
	if _key_wheel != null and _key_wheel.has_method("demo"):
		_key_wheel.demo(action)


func _exit_tree() -> void:
	if _listen != "":
		BINDS.listening = false
