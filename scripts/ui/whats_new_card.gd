extends Control
## The "What's new" note: a short list of what changed since the player last looked,
## with the build number at the bottom. The words live in data/whats-new.json, newest
## note first; give each new note a new id and returning players are shown it once.

signal closed

const COPY := preload("res://scripts/player_copy.gd")
const NOTES_PATH := "res://data/whats-new.json"
const CARD_SIZE := Vector2(820, 640)
const PARCH := Color("e9dcc0")
const PARCH_EDGE := Color("5a3d22")
const INK := Color("3a2414")
const INK_SOFT := Color("6b4a2c")

static var _cache: Array = []
static var _cache_loaded: bool = false

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _foot: Label
var _btn_close: Button
var _built: bool = false


## Every note, newest first: [{id, title, lines}].
static func notes() -> Array:
	if _cache_loaded:
		return _cache
	_cache_loaded = true
	_cache = []
	if not FileAccess.file_exists(NOTES_PATH):
		return _cache
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NOTES_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return _cache
	var raw: Variant = (parsed as Dictionary).get("notes", [])
	if typeof(raw) != TYPE_ARRAY:
		return _cache
	for n in raw:
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var id: String = str((n as Dictionary).get("id", "")).strip_edges()
		var lines: Array = []
		var raw_lines: Variant = (n as Dictionary).get("lines", [])
		if typeof(raw_lines) == TYPE_ARRAY:
			for l in raw_lines:
				var s: String = str(l).strip_edges()
				if s != "":
					lines.append(s)
		if id == "" or lines.is_empty():
			continue
		_cache.append({"id": id, "title": str((n as Dictionary).get("title", "")).strip_edges(), "lines": lines})
	return _cache


static func latest_id() -> String:
	var all: Array = notes()
	return str(all[0].get("id", "")) if not all.is_empty() else ""


## The name a note is remembered under once the player has read it.
static func seen_key(id: String) -> String:
	return "whats_new." + id


func setup() -> void:
	if _built:
		return
	_built = true
	name = "WhatsNewCard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 300
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH
	sb.border_color = PARCH_EDGE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = CARD_SIZE
	_panel.offset_left = -CARD_SIZE.x * 0.5
	_panel.offset_right = CARD_SIZE.x * 0.5
	_panel.offset_top = -CARD_SIZE.y * 0.5
	_panel.offset_bottom = CARD_SIZE.y * 0.5
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_panel.add_child(col)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 34)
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
	_body.add_theme_color_override("default_color", INK)
	_body.add_theme_constant_override("line_separation", 6)
	scroll.add_child(_body)

	_foot = Label.new()
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.add_theme_font_size_override("font_size", 16)
	_foot.add_theme_color_override("font_color", INK_SOFT)
	col.add_child(_foot)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(200, 46)
	_btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed"]:
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("8a5a2e") if state != "hover" else Color("a06c38")
		bsb.border_color = Color("3a2414")
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(6)
		bsb.set_content_margin_all(8)
		_btn_close.add_theme_stylebox_override(state, bsb)
	_btn_close.add_theme_color_override("font_color", Color("f6ead0"))
	_btn_close.add_theme_color_override("font_hover_color", Color("fff6dc"))
	_btn_close.pressed.connect(close_card)
	row.add_child(_btn_close)


func is_open() -> bool:
	return visible


func body_text() -> String:
	return _body.get_parsed_text() if _body != null else ""


func foot_text() -> String:
	return _foot.text if _foot != null else ""


## Shows the newest note. `build` is the build number printed at the bottom.
func open_card(build: String = "") -> void:
	setup()
	var all: Array = notes()
	if all.is_empty():
		return
	var note: Dictionary = all[0]
	var title: String = str(note.get("title", ""))
	_title.text = title if title != "" else COPY.text("whats_new.title", "What's new")
	var out: PackedStringArray = []
	for l in note.get("lines", []):
		out.append("•  " + str(l))
	_body.text = "\n\n".join(out)
	_foot.text = COPY.fill("whats_new.build", {"build": build}, "Build {build}") if build.strip_edges() != "" else ""
	_foot.visible = _foot.text != ""
	_btn_close.text = COPY.text("whats_new.close", "Close")
	visible = true
	move_to_front()


func close_card() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_card()


## While the note is up it takes the keyboard, so Space and Esc close it instead of
## reaching the cabin behind it.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.keycode == KEY_SPACE:
			close_card()
