extends Control
## Shared settings panel. Main page: Sound Settings + Video Settings.
## Video page: sparkles / invert scroll / reduce motion. Sound page: 5 volume sliders.
## Used by Esc pause and title Settings. Toggle labels use settings.*.on/off copy keys.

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
const COMFORT := preload("res://scripts/comfort.gd")
const PX := 4.0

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
var _btn_hover_text: Button
var _btn_key_labels: Button
var _btn_fullscreen: Button
var _btn_mute: Button
var _btn_text_size: Button
var _btn_talk_speed: Button
var _btn_shake: Button
var _btn_sound: Button
var _btn_video: Button
var _sliders: Dictionary = {} ## which -> VolumeSlider
var _btn_back: Button
var _rows: VBoxContainer
var show_back: bool = true
var _page: String = "main"
var _custom_back_pos: bool = false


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
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.position = Vector2.ZERO
	_rows.custom_minimum_size = Vector2(ROW_W, 0)
	_rows.add_theme_constant_override("separation", int(ROW_SEP))
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)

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

	## One switch for all sound, on the first page so it is one click from Esc.
	_btn_mute = _toggle_row(_mute_text(), _on_mute)

	_btn_sparkles = KIT.choice_tag("pause.resume", Vector2(128, 16))
	_btn_sparkles.custom_minimum_size = Vector2(ROW_W, ROW_H)
	_btn_sparkles.size = Vector2(ROW_W, ROW_H)
	_btn_sparkles.text = COPY.text("settings.sparkles.on", "Item sparkles: on")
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

	for pair in [
		["Master", "pause.master"],
		["Music", "pause.music"],
		["Ambience", "pause.ambience"],
		["SFX", "pause.sound"],
		["UI", "pause.ui"],
	]:
		var which: String = pair[0]
		var key: String = pair[1]
		var label := COPY.text(key, which)
		var sl := VolumeSlider.new()
		sl.setup(which, label)
		sl.value_changed.connect(_on_slider.bind(which))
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
	_apply_page()


func _toggle_row(text: String, cb: Callable) -> Button:
	var b: Button = KIT.choice_tag("pause.resume", Vector2(128, 16))
	b.custom_minimum_size = Vector2(ROW_W, ROW_H)
	b.size = Vector2(ROW_W, ROW_H)
	b.text = text
	b.pressed.connect(cb)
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
	return _page == "sound" or _page == "video"


func show_page(p_page: String, emit_change: bool = true) -> void:
	var next: String = p_page
	if next != "sound" and next != "video":
		next = "main"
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
	var on_main: bool = not on_sound and not on_video
	if _btn_sound:
		_btn_sound.visible = on_main
	if _btn_video:
		_btn_video.visible = on_main
	if _btn_mute:
		_btn_mute.visible = on_main
	if _btn_sparkles:
		_btn_sparkles.visible = on_video
	if _btn_invert:
		_btn_invert.visible = on_video
	if _btn_reduce:
		_btn_reduce.visible = on_video
	if _btn_speed:
		_btn_speed.visible = on_video
	if _btn_hover_text:
		_btn_hover_text.visible = on_video
	if _btn_key_labels:
		_btn_key_labels.visible = on_video
	if _btn_fullscreen:
		_btn_fullscreen.visible = on_video
	for b in [_btn_text_size, _btn_talk_speed, _btn_shake]:
		if b:
			b.visible = on_video
	for sl in _sliders.values():
		if sl is Control:
			(sl as Control).visible = on_sound
	if _btn_back:
		_btn_back.visible = on_sound or on_video or show_back
		_layout_back()
	_fit_above_back()


func _layout_back() -> void:
	if _btn_back == null or _custom_back_pos:
		return
	var n: int = visible_row_count()
	var y: float = float(n) * ROW_H + float(maxi(n, 0)) * ROW_SEP + 24.0
	if n <= 0:
		y = 24.0
	_btn_back.position = Vector2((ROW_W - 352.0) * 0.5, y)


func set_back_position(pos: Vector2) -> void:
	_custom_back_pos = true
	if _btn_back:
		_btn_back.position = pos
	_fit_above_back()


## The title screen pins Back to one spot. A long page squeezes its rows to stay above it.
## (The Esc menu lays the rows out itself with layout_rows.)
func _fit_above_back() -> void:
	if not _custom_back_pos or _btn_back == null:
		return
	var n: int = visible_row_count()
	if n <= 0:
		return
	var avail: float = _btn_back.position.y - 12.0
	var gap: float = ROW_SEP
	var h: float = minf(ROW_H, (avail - gap * float(n - 1)) / float(n))
	if h < 40.0:
		gap = 2.0
		h = maxf(40.0, (avail - gap * float(n - 1)) / float(n))
	layout_rows(h, gap)


func layout_rows(row_h: float, gap: float) -> void:
	if _rows:
		_rows.add_theme_constant_override("separation", int(gap))
		for child in _rows.get_children():
			if child is Control and (child as Control).visible:
				(child as Control).custom_minimum_size = Vector2(ROW_W, row_h)
				(child as Control).size = Vector2(ROW_W, row_h)
	if _btn_back and _btn_back.visible and not _custom_back_pos:
		var n: int = visible_row_count()
		_btn_back.custom_minimum_size = Vector2(352.0, row_h)
		_btn_back.size = Vector2(352.0, row_h)
		_btn_back.position = Vector2((ROW_W - 352.0) * 0.5, float(n) * (row_h + gap))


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
	_set_slider("Ambience", float(_audio.ambience_lin) if "ambience_lin" in _audio else 1.0)
	_set_slider("SFX", float(_audio.sfx_lin) if "sfx_lin" in _audio else 1.0)
	_set_slider("UI", float(_audio.ui_lin) if "ui_lin" in _audio else 1.0)
	_sfx_ready = true


func _set_slider(which: String, lin: float) -> void:
	var sl: VolumeSlider = _sliders.get(which) as VolumeSlider
	if sl:
		sl.set_linear(lin)


func volume_slider(which: String) -> VolumeSlider:
	return _sliders.get(which) as VolumeSlider


func toggle_buttons() -> Array:
	return [_btn_sparkles, _btn_invert, _btn_reduce, _btn_speed, _btn_hover_text, _btn_key_labels, _btn_fullscreen, _btn_text_size, _btn_talk_speed, _btn_shake]


func apply_toggle_labels() -> void:
	if _btn_sparkles:
		_btn_sparkles.text = COPY.text(
			"settings.sparkles.on" if sparkles_on else "settings.sparkles.off",
			"Item sparkles: on" if sparkles_on else "Item sparkles: off"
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
	if _btn_hover_text:
		_btn_hover_text.text = _hover_text_text()
	if _btn_key_labels:
		_btn_key_labels.text = _key_labels_text()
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


func _hook_hover(ctrl: Control) -> void:
	if ctrl == null:
		return
	if ctrl is BaseButton:
		JuiceUi.hook_button(ctrl as BaseButton)
	ctrl.mouse_entered.connect(func() -> void:
		if _audio and _sfx_ready and _audio.has_method("play_event"):
			_audio.play_event(&"ui.hover_menu")
	)


func _on_slider(value: float, which: String) -> void:
	if _audio == null:
		return
	var lin: float = value / 100.0
	match which:
		"Master":
			if _audio.has_method("set_master"):
				_audio.set_master(lin)
		"Music":
			if _audio.has_method("set_music"):
				_audio.set_music(lin)
		"Ambience":
			if _audio.has_method("set_ambience"):
				_audio.set_ambience(lin)
			if _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.slider_tick", {"bus": "Ambience"})
		"SFX":
			if _audio.has_method("set_sfx"):
				_audio.set_sfx(lin)
			if _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.slider_tick", {"bus": "SFX"})
		"UI":
			if _audio.has_method("set_ui"):
				_audio.set_ui(lin)
			if _sfx_ready and _audio.has_method("play_event"):
				_audio.play_event(&"ui.slider_tick", {"bus": "UI"})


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
	return COPY.text("settings.game_speed", "Fight speed: {speed}").replace("{speed}", GAME_SPEED.label(game_speed()))


func _on_speed() -> void:
	if _audio != null and _audio.has_method("set_game_speed"):
		_audio.set_game_speed(GAME_SPEED.next(game_speed()))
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
		return COPY.text("settings.mute.on", "Mute all sound: on")
	return COPY.text("settings.mute.off", "Mute all sound: off")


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
	if _page == "sound" or _page == "video":
		show_page("main")
		return
	back_pressed.emit()
	closed.emit()
