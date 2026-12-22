extends Control
## A parchment card over a dimmed screen: a title, a scrolling body, an optional small
## line under it, and a row of buttons. The "What's new" note and the outing postcard
## are both one of these. While it is up it takes clicks and the keyboard, so nothing
## behind it reacts; Esc, Space, Enter or a click outside closes it.
##
## This is also the one look for every pop-up: paper in a wooden frame (paper_style) and
## wooden plank buttons with ink lettering (dress_button). Pop-ups that build their own
## layout (the rules card, the feedback box) still call these two, so they match.

signal closed

const SCREEN_FADE := preload("res://scripts/fx/screen_fade.gd")

const LEG := preload("res://scripts/ui/text_legibility.gd")
const PARCH := Color("e9dcc0")
const PARCH_EDGE := Color("5a3d22")
const INK := Color("3a2414")
## Cause 9: was #6b4a2c — darker soft ink so foot/hints stay crisp on parchment.
const INK_SOFT := Color("5a3a22")
## Paper in a wooden frame with brass corners (the cabin's dialog box).
const PAPER_TEX := "res://assets/dungeon/home/ui/dialog_box_9.png"
const PAPER_EDGE_PX := 48
const PAPER_PAD_PX := 56
## Wooden plank buttons, plain and primary.
const PLANK := "res://assets/ui/button/btn_plank_%s.png"
const PLANK_PRIMARY := "res://assets/ui/button/btn_plank_primary_%s.png"
const PLANK_WOOD := Color("5a3a24")

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _foot: Label
var _buttons: HBoxContainer
var _built: bool = false
## True from the moment it is asked to close until the close tween hides it.
var _closing: bool = false


func build_card(card_name: String, card_size: Vector2) -> void:
	if _built:
		return
	_built = true
	name = card_name
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 300
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	## Every parchment pop-up is a real modal (What's new, Will reveal, death ask, …).
	add_to_group("key_modal")

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", paper_style())
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = card_size
	_panel.offset_left = -card_size.x * 0.5
	_panel.offset_right = card_size.x * 0.5
	_panel.offset_top = -card_size.y * 0.5
	_panel.offset_bottom = card_size.y * 0.5
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_panel.add_child(col)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 34)
	## Polish: pop-up titles in EB Garamond SemiBold, matching the title screen wordmark.
	const TITLE_FONT := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
	if ResourceLoader.exists(TITLE_FONT):
		_title.add_theme_font_override("font", load(TITLE_FONT) as Font)
	_title.add_theme_color_override("font_color", INK)
	col.add_child(_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_theme_font_size_override("normal_font_size", 22)
	_body.add_theme_font_size_override("italics_font_size", 22)
	_body.add_theme_color_override("default_color", INK)
	_body.add_theme_constant_override("line_separation", 6)
	scroll.add_child(_body)

	_foot = Label.new()
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.add_theme_font_size_override("font_size", LEG.FLOOR_BODY)
	_foot.add_theme_color_override("font_color", INK_SOFT)
	_foot.visible = false
	col.add_child(_foot)

	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 12)
	col.add_child(_buttons)


func add_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	dress_button(b, 200.0)
	b.pressed.connect(on_press)
	_buttons.add_child(b)
	return b


## The pop-up paper: a wooden frame round parchment. Falls back to flat paper if the
## picture is missing.
static func paper_style() -> StyleBox:
	if ResourceLoader.exists(PAPER_TEX):
		var sb := StyleBoxTexture.new()
		sb.texture = load(PAPER_TEX) as Texture2D
		sb.texture_margin_left = PAPER_EDGE_PX
		sb.texture_margin_top = PAPER_EDGE_PX
		sb.texture_margin_right = PAPER_EDGE_PX
		sb.texture_margin_bottom = PAPER_EDGE_PX
		sb.set_content_margin_all(PAPER_PAD_PX)
		return sb
	var flat := StyleBoxFlat.new()
	flat.bg_color = PARCH
	flat.border_color = PARCH_EDGE
	flat.set_border_width_all(4)
	flat.set_corner_radius_all(10)
	flat.set_content_margin_all(28)
	return flat


static func _plank_style(pattern: String, state: String) -> StyleBox:
	var path := pattern % state
	if not ResourceLoader.exists(path):
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color("8a5a2e") if state != "hover" else Color("a06c38")
		flat.border_color = INK
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(6)
		flat.set_content_margin_all(8)
		return flat
	var sb := StyleBoxTexture.new()
	sb.texture = load(path) as Texture2D
	sb.texture_margin_left = 16
	sb.texture_margin_top = 16
	sb.texture_margin_right = 16
	sb.texture_margin_bottom = 20
	sb.content_margin_left = 18
	sb.content_margin_top = 8
	sb.content_margin_right = 18
	sb.content_margin_bottom = 12
	return sb


## The one pop-up button: a wooden plank with ink lettering (the cabin's plank).
## The tab or choice you are on can be shown with `disabled`, which reads as pressed-in.
static func dress_button(b: Button, min_width: float = 0.0, primary: bool = false, font_px: int = -1) -> void:
	if b == null:
		return
	## Cause 9: never drop plank buttons below the readable floor.
	var px: int = LEG.FLOOR_BUTTON_PRIMARY if font_px < 0 else maxi(font_px, LEG.FLOOR_BUTTON)
	var pattern: String = PLANK_PRIMARY if primary else PLANK
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, _plank_style(pattern, state))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(maxf(min_width, b.custom_minimum_size.x), maxf(52.0, b.custom_minimum_size.y))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", PLANK_WOOD)


func set_foot(text: String) -> void:
	_foot.text = text
	_foot.visible = text.strip_edges() != ""


func is_open() -> bool:
	return visible and not _closing


func title_text() -> String:
	return _title.text if _title != null else ""


func body_text() -> String:
	return _body.get_parsed_text() if _body != null else ""


func foot_text() -> String:
	return _foot.text if _foot != null and _foot.visible else ""


func show_card() -> void:
	_closing = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	move_to_front()
	SCREEN_FADE.pop_open(self, self, _panel)


func close_card() -> void:
	if not visible or _closing:
		return
	## Closed at once for everything that asks; the card just takes a moment to fold away.
	_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SCREEN_FADE.pop_close(self, self, _panel, func() -> void:
		_closing = false
		mouse_filter = Control.MOUSE_FILTER_STOP
	)
	closed.emit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_card()


func _input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.keycode == KEY_SPACE:
			close_card()
