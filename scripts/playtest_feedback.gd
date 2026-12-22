extends ColorRect
## F2 / bottom-right / right-click comment box. Send posts a GitHub Issue via the Worker.

signal send_wanted(note: String, card_kind: String, card_id: String)
signal tier_wanted
signal closed

const COPY := preload("res://scripts/player_copy.gd")
const UX := preload("res://scripts/ux_style.gd")
const C := preload("res://scripts/playtest_commitment.gd")
## The shared pop-up look: paper in a wooden frame, plank buttons, ink lettering.
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")

var _title: Label
var _attach: Label
var _edit: TextEdit
var _status: Label
var _card_kind: String = ""
var _card_id: String = ""
var _card_name: String = ""
var _busy: bool = false
var _demo: bool = false
var _send: Button
var _tier: Button
var _close: Button
var _panel: PanelContainer
var _wrap: CenterContainer
## The ranking maker button shows only once a playtester has reached the Crystal Cavern.
var _tier_offered: bool = false


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color("100e0ce8")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 130
	visible = false
	name = "playtest_feedback"
	add_to_group("playtest_feedback")
	## Opt-in for key_scan.blocking_root() — F2 / bug box is a real modal.
	add_to_group("key_modal")
	_wrap = CenterContainer.new()
	_wrap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wrap)
	var wrap := _wrap
	_panel = PanelContainer.new()
	var panel := _panel
	panel.add_theme_stylebox_override("panel", PARCHMENT.paper_style())
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(640, 0)
	panel.add_child(col)
	var head := Control.new()
	head.custom_minimum_size = Vector2(584, 56)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_title = Label.new()
	_title.text = COPY.text("playtest.feedback", "Feedback")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	## Polish: pop-up title in EB Garamond SemiBold.
	const TITLE_FONT := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
	if ResourceLoader.exists(TITLE_FONT):
		_title.add_theme_font_override("font", load(TITLE_FONT) as Font)
	_title.add_theme_color_override("font_color", PARCHMENT.INK)
	_title.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_title)
	_tier = Button.new()
	_tier.text = COPY.text("playtest.make_tier_list", "Make An Item/Monster Tier List")
	_tier.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tier.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	## Cause 9: tier chip was 14px — floor to readable plank size; widen head for wrap.
	PARCHMENT.dress_button(_tier, 280.0, false, 16)
	_tier.pressed.connect(_on_tier)
	_tier.anchor_left = 1.0
	_tier.anchor_top = 0.0
	_tier.anchor_right = 1.0
	_tier.anchor_bottom = 0.0
	_tier.offset_left = -280.0
	_tier.offset_top = 0.0
	_tier.offset_right = 0.0
	_tier.offset_bottom = 52.0
	head.add_child(_tier)
	_tier.visible = _tier_offered
	var hint := Label.new()
	hint.text = COPY.text("playtest.f2_hint", "F2 also opens this.")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", PARCHMENT.INK_SOFT)
	col.add_child(hint)
	_attach = Label.new()
	_attach.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_attach.add_theme_font_size_override("font_size", 16)
	_attach.add_theme_color_override("font_color", PARCHMENT.INK)
	_attach.visible = false
	col.add_child(_attach)
	_edit = TextEdit.new()
	_edit.custom_minimum_size = Vector2(580, 180)
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.placeholder_text = COPY.text("playtest.comment_placeholder", "What happened?")
	_edit.add_theme_font_size_override("font_size", 16)
	_edit.add_theme_color_override("font_color", PARCHMENT.INK)
	_edit.add_theme_color_override("font_placeholder_color", PARCHMENT.INK_SOFT)
	_edit.add_theme_color_override("caret_color", PARCHMENT.INK)
	var field := StyleBoxFlat.new()
	field.bg_color = Color("f4ead2")
	field.border_color = PARCHMENT.INK_SOFT
	field.set_border_width_all(2)
	field.set_corner_radius_all(4)
	field.set_content_margin_all(10)
	_edit.add_theme_stylebox_override("normal", field)
	_edit.add_theme_stylebox_override("focus", field)
	col.add_child(_edit)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color("3d6b3d"))
	_status.custom_minimum_size = Vector2(580, 0)
	col.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_send = _btn(COPY.text("playtest.send", "Send"), func() -> void: _on_send())
	_close = _btn(COPY.text("playtest.close", "Close"), func() -> void: close_box())
	row.add_child(_send)
	row.add_child(_close)


## B20: the ranking maker is for the playtester track, from the Cavern milestone on.
static func tier_list_open(tier: int, reached_cavern: bool) -> bool:
	return tier >= C.TIER_DEEPER and reached_cavern


func set_tier_list_offered(on: bool) -> void:
	_tier_offered = on
	if _tier:
		_tier.visible = on


func send_button() -> Control:
	return _send


func panel() -> Control:
	return _panel


func set_demo(on: bool) -> void:
	_demo = on
	mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if _edit:
		_edit.editable = not on
		_edit.focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ALL
	if _send:
		_send.disabled = on
	if _tier:
		_tier.disabled = on
	if _close:
		_close.disabled = on


func open_box(kind: String = "", card_id: String = "", card_name: String = "") -> void:
	_card_kind = kind
	_card_id = card_id
	_card_name = card_name
	_busy = false
	_status.text = ""
	_edit.text = ""
	if card_name != "" or card_id != "":
		_attach.visible = true
		_attach.text = card_name if card_name != "" else card_id
	else:
		_attach.visible = false
		_attach.text = ""
	visible = true
	move_to_front()
	if not _demo and _edit:
		_edit.grab_focus()


func show_again() -> void:
	visible = true
	move_to_front()
	if _edit:
		_edit.grab_focus()


func close_box() -> void:
	if _demo:
		return
	visible = false
	closed.emit()


func force_close() -> void:
	set_demo(false)
	visible = false


func show_result(ok: bool, detail: String) -> void:
	_busy = false
	## Dark green / dark red: readable on the paper.
	_status.add_theme_color_override("font_color", Color("3d6b3d") if ok else Color("8b1e1e"))
	_status.text = detail
	if ok:
		_edit.text = ""


func _on_tier() -> void:
	if _demo:
		return
	tier_wanted.emit()


func _on_send() -> void:
	if _demo or _busy:
		return
	_busy = true
	_status.text = ""
	send_wanted.emit(_edit.text, _card_kind, _card_id)


func _input(event: InputEvent) -> void:
	if not visible or _demo:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_box()
		get_viewport().set_input_as_handled()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	PARCHMENT.dress_button(b, 180.0)
	b.pressed.connect(cb)
	return b
