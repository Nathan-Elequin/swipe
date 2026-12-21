extends Control
## SPI-8: Grandfather's combination: 5-digit tester code entry in the cabin.

signal submitted(code: String)
signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const CHEATS := preload("res://scripts/cabin/cheat_codes.gd")
const PX := 4.0

var _box: NinePatchRect
var _title
var _hint
var _status
var _field: LineEdit
var _shake_tw: Tween


func setup() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := KIT.veil()
	v.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close()
	)
	add_child(v)
	_box = KIT.nine("ui/dialog_box_9.png", Vector2(12, 12))
	_box.size = KIT.pt(180, 120)
	_box.position = KIT.pt(120, 70)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.pivot_offset = _box.size * 0.5
	add_child(_box)
	_title = KIT.raw_label("", 28, KIT.INK)
	_title.position = Vector2(14, 10) * PX
	_title.size = Vector2(152, 22) * PX
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_title)
	_hint = KIT.raw_label("", 20, KIT.MUTED_INK)
	_hint.position = Vector2(14, 34) * PX
	_hint.size = Vector2(152, 16) * PX
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_hint)
	_field = LineEdit.new()
	_field.max_length = CHEATS.CODE_DIGITS
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.placeholder_text = "•••••"
	_field.position = Vector2(50, 54) * PX
	_field.size = Vector2(80, 22) * PX
	_field.add_theme_font_size_override("font_size", 28)
	_field.add_theme_color_override("font_color", KIT.INK)
	_field.add_theme_color_override("font_placeholder_color", KIT.MUTED)
	## Polish: code field in the journal search-box look (cream paper, square ink border) instead of the default grey box.
	_field.add_theme_color_override("caret_color", KIT.INK)
	for state in ["normal", "focus", "read_only"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f3e6c8")
		sb.border_color = KIT.MUTED_INK if state == "normal" else Color("8a5a2e")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(0)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		_field.add_theme_stylebox_override(state, sb)
	_field.text_changed.connect(_on_text_changed)
	_field.text_submitted.connect(func(_t: String) -> void:
		_try_submit()
	)
	_field.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.keycode == KEY_ESCAPE:
				close()
				accept_event()
	)
	_box.add_child(_field)
	_status = KIT.raw_label("", 18, KIT.MUTED_INK)
	_status.position = Vector2(14, 82) * PX
	_status.size = Vector2(152, 18) * PX
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_status)
	var close_b := KIT.choice_tag("cabin.dev.code.close", Vector2(60, 14))
	close_b.position = Vector2(60, 100) * PX
	close_b.pressed.connect(close)
	_box.add_child(close_b)


func open_modal() -> void:
	_title.text = KIT.copy_text("cabin.dev.code.title")
	_hint.text = KIT.copy_text("cabin.dev.code.hint")
	_status.text = ""
	_field.text = ""
	visible = true
	_box.scale = Vector2(0.92, 0.92)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_box, "scale", Vector2.ONE, 0.15)
	call_deferred("_focus_field")


func _focus_field() -> void:
	if visible and is_instance_valid(_field):
		_field.grab_focus()
		_field.caret_column = _field.text.length()


func close() -> void:
	if not visible:
		return
	visible = false
	_field.release_focus()
	closed.emit()


func show_wrong() -> void:
	_status.text = KIT.copy_text("cabin.dev.code.wrong")
	_shake()


func show_status_key(key: String, vars: Dictionary = {}) -> void:
	_status.text = KIT.fill_text(key, vars) if vars.size() > 0 else KIT.copy_text(key)


func _on_text_changed(t: String) -> void:
	var cleaned := ""
	for i in t.length():
		var ch := t.unicode_at(i)
		if ch >= 48 and ch <= 57:
			cleaned += char(ch)
	if cleaned != t:
		_field.text = cleaned
		_field.caret_column = cleaned.length()
	_status.text = ""


func _try_submit() -> void:
	var code := _field.text.strip_edges()
	if code.length() != CHEATS.CODE_DIGITS:
		show_wrong()
		return
	submitted.emit(code)


func _shake() -> void:
	if _shake_tw != null and is_instance_valid(_shake_tw):
		_shake_tw.kill()
	var base_x: float = KIT.pt(120, 70).x
	_box.position.x = base_x
	_shake_tw = create_tween()
	_shake_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shake_tw.tween_property(_box, "position:x", base_x + 6.0, 0.04)
	_shake_tw.tween_property(_box, "position:x", base_x - 6.0, 0.04)
	_shake_tw.tween_property(_box, "position:x", base_x + 4.0, 0.04)
	_shake_tw.tween_property(_box, "position:x", base_x, 0.04)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
