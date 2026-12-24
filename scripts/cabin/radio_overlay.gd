extends Control
## Settings as the Snatchwick Melodeon. Knobs call the existing audio setters.
## B1-50: no Ambience dial, volumes 0–100, Left/Right station arrows, Gloria centered in tube.
## Wave 2 Batch B: correct L/R arrows, plaque chrome, no "Station" caption, Gloria hover on top.
## Layout hooks: body meta `melodeon_dials` / `title_plate` for Pixel's 3-dial + title-plate art.

signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const JuiceHome := preload("res://scripts/fx/juice_home.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const PX := 4.0
## Physical knob slots on the art (5 painted). Skip the middle Ambience slot.
## Mapped: Master, Music, Sound (SFX+UI). Pixel 3-dial art keeps these three indices.
const KNOB_SLOT_INDICES := [0, 1, 3]
const KNOB_KEYS := ["pause.master", "pause.music", "pause.sound"]
const BEDS := ["cabin", "station_inn", "station_rag", "station_harp"]
const GLORIA_NATIVE := Vector2(12, 18)
## Plaque ink: thicker cream + drop shadow for readable Melodeon chrome.
const PLAQUE_INK := Color("fff3d6")
const PLAQUE_SHADOW := Color("1a100a")

var cabin
var extra: Dictionary = {}
var audio
var _body: TextureRect
var _knobs: Array = []
var _minus: Array = []
var _plus: Array = []
var _needle: TextureRect
var _station_lab
var _station_cap
var _static_gen: int = 0
var _knob_hover: Dictionary = {}
var _knob_vals: Array = []
var _veil: CanvasItem
var _closing: bool = false
var _btn_left: BaseButton
var _btn_right: BaseButton
var _title_plate: Control
var _dial_hooks: Array = []


func setup(p_cabin, p_extra: Dictionary, p_audio) -> void:
	cabin = p_cabin
	extra = p_extra
	audio = p_audio
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	visible = false
	var v := KIT.veil()
	_veil = v
	v.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close()
	)
	add_child(v)
	var origin: Array = extra.get("overlay_origins", {}).get("overlays/radio_close.png", [60, 30])
	_body = KIT.tex_rect("overlays/radio_close.png", Vector2(float(origin[0]), float(origin[1])), Vector2(300, 200), 0)
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	_body.z_index = 1
	## Pixel hooks: 3 dials with 2 empty gaps + built-in title plate on future art.
	_body.set_meta("melodeon_dials", KNOB_SLOT_INDICES.duplicate())
	_body.set_meta("melodeon_empty_gaps", [2, 4])
	_body.set_meta("title_plate", true)
	add_child(_body)
	_title_plate = Control.new()
	_title_plate.name = "TitlePlateHook"
	_title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_plate.position = Vector2(0, (float(origin[1]) - 18.0) * PX)
	_title_plate.size = Vector2(1680, 56)
	_title_plate.z_index = 4
	_title_plate.set_meta("pixel_title_plate", true)
	add_child(_title_plate)
	var title := KIT.label("radio.title", 34, PLAQUE_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 8)
	title.size = Vector2(1680, 44)
	title.z_index = 1
	_style_plaque_label(title, 34)
	_title_plate.add_child(title)
	_place_gloria()
	var centres: Array = extra.get("radio_knobs", [])
	## Hover tips keyed by logical knob index (Master / Music / Sound).
	var tip_keys := {1: "radio.tip.music", 2: "radio.tip.sfx"}
	_knobs.clear()
	_minus.clear()
	_plus.clear()
	_knob_vals.clear()
	_dial_hooks.clear()
	for logical in range(KNOB_SLOT_INDICES.size()):
		var slot: int = int(KNOB_SLOT_INDICES[logical])
		if slot >= centres.size():
			continue
		var c: Array = centres[slot]
		var hook := Control.new()
		hook.name = "DialHook_%d" % logical
		hook.position = _body.position + Vector2(float(c[0]) - 16.0, float(c[1]) - 16.0) * PX
		hook.size = Vector2(32, 48) * PX
		hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hook.z_index = 1
		hook.set_meta("dial_index", logical)
		add_child(hook)
		_dial_hooks.append(hook)
		var kn := TextureRect.new()
		kn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		kn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kn.position = _body.position + Vector2(float(c[0]) - 12.0, float(c[1]) - 12.0) * PX
		kn.size = Vector2(24, 24) * PX
		kn.z_index = 2
		kn.mouse_filter = Control.MOUSE_FILTER_STOP
		kn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		## Only the mouse wheel turns it; the keyboard uses the + and - beside it.
		kn.set_meta("key_skip", true)
		var idx: int = logical
		kn.gui_input.connect(func(ev: InputEvent) -> void:
			_knob_input(idx, ev)
		)
		kn.mouse_entered.connect(func() -> void:
			_knob_hover[idx] = true
			_refresh_knob(idx)
			var tip: String = str(tip_keys.get(idx, ""))
			if tip != "" and cabin:
				cabin.show_hover_tag(tip, kn, {})
		)
		kn.mouse_exited.connect(func() -> void:
			_knob_hover[idx] = false
			_refresh_knob(idx)
			if cabin:
				cabin.hide_hover_tag()
		)
		add_child(kn)
		_knobs.append(kn)
		var mid_x: float = kn.position.x + 12.0 * PX
		var row_y: float = kn.position.y + 25.0 * PX
		var minus_b: Button = _plaque_step("−", Vector2(16, 14))
		minus_b.position = Vector2(mid_x - 18.0 * PX, row_y)
		minus_b.z_index = 3
		minus_b.pressed.connect(func() -> void:
			_nudge(idx, -1.0)
		)
		add_child(minus_b)
		_minus.append(minus_b)
		var plus_b: Button = _plaque_step("+", Vector2(16, 14))
		plus_b.position = Vector2(mid_x + 2.0 * PX, row_y)
		plus_b.z_index = 3
		plus_b.pressed.connect(func() -> void:
			_nudge(idx, 1.0)
		)
		add_child(plus_b)
		_plus.append(plus_b)
		var lab := KIT.label(KNOB_KEYS[logical], 18, PLAQUE_INK)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.position = Vector2(mid_x - 72.0, row_y + 14.0 * PX)
		lab.size = Vector2(176, 40)
		lab.z_index = 4
		lab.clip_contents = false
		_style_plaque_label(lab, 18)
		add_child(lab)
		lab.fit()
		var num := Label.new()
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.position = Vector2(mid_x - 32.0, kn.position.y - 12.0 * PX)
		num.size = Vector2(64, 28)
		num.z_index = 4
		num.add_theme_font_size_override("font_size", 20)
		num.add_theme_color_override("font_color", PLAQUE_INK)
		num.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
		num.add_theme_constant_override("outline_size", 6)
		num.set_meta("plaque_readout", true)
		add_child(num)
		_knob_vals.append(num)
	_needle = KIT.tex_rect("overlays/radio_needle.png", Vector2.ZERO, Vector2(4, 16), 2)
	add_child(_needle)
	_build_station_chrome()
	var close_b: Button = KIT.choice_tag("radio.close", Vector2(80, 16))
	close_b.position = KIT.pt(180, 216)
	close_b.z_index = 2
	close_b.pressed.connect(close)
	add_child(close_b)


func _style_plaque_label(lab, font_px: int) -> void:
	if lab == null:
		return
	if lab is FitLabelBox:
		lab.font_color = PLAQUE_INK
		lab.max_font_size = font_px
	lab.add_theme_color_override("font_color", PLAQUE_INK)
	lab.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
	lab.add_theme_constant_override("outline_size", 6)
	lab.set_meta("plaque_style", true)


func _plaque_step(text: String, size_native: Vector2) -> Button:
	var b: Button = KIT.step_tag(text, size_native)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", PLAQUE_INK)
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", PLAQUE_INK)
	b.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
	b.add_theme_constant_override("outline_size", 5)
	return b


func _arrow_button(side: String) -> TextureButton:
	## Real left/right arrow art (trophy board arrows) — text tags both looked left-pointing.
	var b := TextureButton.new()
	b.name = "Tuner%s" % side.capitalize()
	var stem := "trophy_board/arrow_l" if side == "left" else "trophy_board/arrow_r"
	b.texture_normal = KIT.ui_tex("%s_idle" % stem)
	b.texture_hover = KIT.ui_tex("%s_hover" % stem)
	b.texture_pressed = KIT.ui_tex("%s_press" % stem)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(40, 40) * PX
	b.size = Vector2(40, 40) * PX
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("tuner_side", side)
	return b


func _place_gloria() -> void:
	## Center Gloria inside the dedicated tube box on the close-up art.
	var tube: Array = extra.get("radio_tube", [138, 14, 24, 34])
	var tube_pos := Vector2(float(tube[0]), float(tube[1]))
	var tube_sz := Vector2(float(tube[2]), float(tube[3]))
	var centered := tube_pos + (tube_sz - GLORIA_NATIVE) * 0.5
	var gloria := KIT.anim_sprite(
		["overlays/gloria_f0.png", "overlays/gloria_f1.png", "overlays/gloria_f2.png", "overlays/gloria_f3.png"],
		"g", 1000.0 / 180.0, true, centered
	)
	gloria.position = _body.position + centered * PX
	gloria.z_index = 6
	add_child(gloria)
	if gloria.sprite_frames:
		gloria.play("g")
	## Invisible hover over the tube so Gloria's tip still works — above Melodeon body.
	var tube_hit := Control.new()
	tube_hit.name = "GloriaHit"
	tube_hit.position = _body.position + tube_pos * PX
	tube_hit.size = tube_sz * PX
	tube_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	tube_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tube_hit.z_index = 30
	tube_hit.mouse_entered.connect(func() -> void:
		if cabin:
			## Force hover into the foreground so Melodeon chrome never covers Gloria's tip.
			cabin.show_hover_tag("radio.gloria", tube_hit, {})
			if cabin.get("_hover_tag") != null:
				cabin._hover_tag.z_index = 80
	)
	tube_hit.mouse_exited.connect(func() -> void:
		if cabin:
			cabin.hide_hover_tag()
	)
	tube_hit.gui_input.connect(func(ev: InputEvent) -> void:
		## Tap the glass: same as radio tip, no station change.
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	)
	add_child(tube_hit)


func _build_station_chrome() -> void:
	var dr: Array = extra.get("station_dial", [66, 70, 168, 26])
	var dial_pos := _body.position + Vector2(float(dr[0]), float(dr[1])) * PX
	var dial_sz := Vector2(float(dr[2]), float(dr[3])) * PX

	## Wave 2: delete the tiny "Station" caption under/near Firefly.
	_station_cap = null

	## Station name BELOW the dial — plaque styled, no "station" word.
	_station_lab = KIT.label("radio.station.0", 28, PLAQUE_INK)
	_station_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_station_lab.position = Vector2(dial_pos.x, dial_pos.y + dial_sz.y + 4.0 * PX)
	_station_lab.size = Vector2(dial_sz.x, 32.0 * PX)
	_station_lab.z_index = 4
	_style_plaque_label(_station_lab, 28)
	add_child(_station_lab)

	var dial := Control.new()
	dial.position = dial_pos
	dial.size = dial_sz
	dial.mouse_filter = Control.MOUSE_FILTER_STOP
	dial.z_index = 2
	dial.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_step_station(1)
	)
	add_child(dial)

	## Large Left / Right arrows flanking the dial — textures point the correct way.
	## Copy keys radio.tuner.left / radio.tuner.right stay as tooltips (anim_r2 lock).
	_btn_left = _arrow_button("left")
	_btn_left.tooltip_text = KIT.copy_text("radio.tuner.left")
	if _btn_left.tooltip_text.strip_edges() == "":
		_btn_left.tooltip_text = "Left"
	_btn_left.position = Vector2(dial_pos.x - 46.0 * PX, dial_pos.y + (dial_sz.y - 40.0 * PX) * 0.5)
	_btn_left.z_index = 5
	_btn_left.pressed.connect(func() -> void: _step_station(-1))
	add_child(_btn_left)

	_btn_right = _arrow_button("right")
	_btn_right.tooltip_text = KIT.copy_text("radio.tuner.right")
	if _btn_right.tooltip_text.strip_edges() == "":
		_btn_right.tooltip_text = "Right"
	_btn_right.position = Vector2(dial_pos.x + dial_sz.x + 6.0 * PX, dial_pos.y + (dial_sz.y - 40.0 * PX) * 0.5)
	_btn_right.z_index = 5
	_btn_right.pressed.connect(func() -> void: _step_station(1))
	add_child(_btn_right)

	## Keep the old station knob clickable as a next-station control.
	var sk := Control.new()
	var skc: Array = extra.get("station_knob", [262, 84])
	sk.position = _body.position + Vector2(float(skc[0]) - 12.0, float(skc[1]) - 12.0) * PX
	sk.size = Vector2(24, 24) * PX
	sk.mouse_filter = Control.MOUSE_FILTER_STOP
	sk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sk.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_step_station(1)
	)
	add_child(sk)


func open_radio() -> void:
	if _closing:
		return
	visible = true
	_refresh()
	_hum_static(-34.0, 0.25)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_on")
	JuiceUi.scale_open_back(self, _body, 0.95, 6.0, 0.18)
	if _veil != null:
		_veil.modulate.a = 0.0
		var tw := JuiceUi.process_tween(self)
		if tw != null:
			tw.tween_property(_veil, "modulate:a", 1.0, 0.12)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	stop_static()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	await JuiceHome.await_overlay_close(self, _body, _veil)
	visible = false
	_closing = false
	if _body:
		_body.scale = Vector2.ONE
		_body.modulate.a = 1.0
	closed.emit()


func stop_static() -> void:
	_static_gen += 1
	if cabin and cabin.sfx and cabin.sfx.has_method("loop_stop"):
		cabin.sfx.loop_stop(&"amb.radio_static", 0.3)


func _vol(i: int) -> float:
	if audio == null:
		return 1.0
	match i:
		0:
			return float(audio.master_lin)
		1:
			return float(audio.music_lin)
		2:
			return float(audio.sfx_lin)
	return 1.0


func _set_vol(i: int, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if audio == null:
		return
	match i:
		0:
			audio.set_master(v)
		1:
			audio.set_music(v)
		2:
			audio.set_sfx(v)
			audio.set_ui(v)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_knob")
	KIT.cue(cabin.sfx if cabin else null, &"ui.slider_tick")
	_refresh_knob(i)


func _refresh() -> void:
	for i in _knobs.size():
		_refresh_knob(i)
	_place_needle()
	var st: int = int(cabin.radio_station) if cabin else 0
	_station_lab.text = KIT.copy_text("radio.station.%d" % st)


func _refresh_knob(i: int) -> void:
	var frame: int = clampi(int(round(_vol(i) * 8.0)), 0, 8)
	var hovered: bool = bool(_knob_hover.get(i, false))
	var rel: String = "overlays/radio_knob_hover_f%d.png" % frame if hovered else "overlays/radio_knob_f%d.png" % frame
	var tex: Texture2D = KIT.load_tex(rel)
	if tex == null and hovered:
		tex = KIT.load_tex("overlays/radio_knob_f%d.png" % frame)
	(_knobs[i] as TextureRect).texture = tex
	var v: float = _vol(i)
	## Always show 0–100.
	if i < _knob_vals.size() and _knob_vals[i] is Label:
		(_knob_vals[i] as Label).text = str(clampi(int(round(v * 100.0)), 0, 100))
	if i < _minus.size():
		(_minus[i] as Button).disabled = v <= 0.001
	if i < _plus.size():
		(_plus[i] as Button).disabled = v >= 0.999


func _nudge(i: int, dir: float) -> void:
	## 1% per click (0–100). Shift = 5%.
	var step: float = 0.05 if Input.is_key_pressed(KEY_SHIFT) else 0.01
	_set_vol(i, _vol(i) + dir * step)


func _place_needle(animate: bool = false) -> void:
	var dr: Array = extra.get("station_dial", [66, 70, 168, 26])
	var st: int = int(cabin.radio_station) if cabin else 0
	var x: float = float(dr[0]) + 6.0 + float(st) * (float(dr[2]) - 12.0) / 3.0
	var dest: Vector2 = _body.position + Vector2(x, float(dr[1])) * PX
	if not animate or _needle == null:
		_needle.position = dest
		return
	var rm := JuiceUi.reduce_motion_enabled(self) or (cabin != null and bool(cabin.get("reduce_motion")))
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		_needle.position = dest
		return
	if rm:
		tw.tween_property(_needle, "position:x", dest.x, 0.1).set_trans(Tween.TRANS_LINEAR)
	else:
		## 0.28 BACK with 2px overshoot.
		var over: float = dest.x + (2.0 if dest.x >= _needle.position.x else -2.0)
		tw.tween_property(_needle, "position:x", over, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_needle, "position:x", dest.x, 0.06)
	_needle.position.y = dest.y


func _knob_input(i: int, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var dir: float = 1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else (-1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0)
		if cabin != null and bool(cabin.get("invert_scroll")):
			dir = -dir
		if dir != 0.0:
			_nudge(i, dir)


func _hum_static(db: float, fade_s: float) -> void:
	_static_gen += 1
	if cabin and cabin.sfx and cabin.sfx.has_method("loop_start"):
		cabin.sfx.loop_start(&"amb.radio_static", fade_s, db)


func _burst_static() -> void:
	_hum_static(-18.0, 0.05)
	var gen: int = _static_gen
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if gen != _static_gen or not visible:
			return
		_hum_static(-34.0, 0.3)
	)


func _step_station(dir: int) -> void:
	if cabin == null:
		return
	cabin.radio_station = (int(cabin.radio_station) + int(dir)) % 4
	if cabin.radio_station < 0:
		cabin.radio_station += 4
	cabin._save()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_tune")
	_burst_static()
	_place_needle(true)
	_station_lab.text = KIT.copy_text("radio.station.%d" % cabin.radio_station)
	## Station label static flicker synced to burst (skip on RM).
	if not (JuiceUi.reduce_motion_enabled(self) or (cabin != null and bool(cabin.get("reduce_motion")))):
		var tw := JuiceUi.process_tween(self)
		if tw != null and _station_lab != null:
			tw.tween_property(_station_lab, "modulate:a", 0.3, 0.05)
			tw.tween_property(_station_lab, "modulate:a", 1.0, 0.05)
			tw.tween_property(_station_lab, "modulate:a", 0.5, 0.07)
			tw.tween_property(_station_lab, "modulate:a", 1.0, 0.07)
	if cabin.sfx and cabin.sfx.has_method("music_to"):
		cabin.sfx.music_to(StringName(BEDS[cabin.radio_station]), 0.6)


func _next_station() -> void:
	_step_station(1)
