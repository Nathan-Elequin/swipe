extends Control
## The rules card: one page on how a fight works, plus the keyword list.
## Opened from the "?" beside the Log button or from "How to play" in the pause menu.
## It pauses the game while open and puts it back the way it found it.
##
## Every line here must be true of the game. New text has fallbacks in code under
## rules.* keys, so it can be reworded in the copy file without touching this script.

signal closed

const COPY := preload("res://scripts/player_copy.gd")
const KEYWORD_DEFS := preload("res://scripts/keyword_defs.gd")
const SCREEN_FADE := preload("res://scripts/fx/screen_fade.gd")

const CARD_SIZE := Vector2(940.0, 836.0)
const PARCH := Color("e9dcc0")
const PARCH_EDGE := Color("5a4a32")
const INK := Color("3a2414")
const INK_SOFT := Color("6b5334")

## [copy key, fallback]. Order is the order of a turn, then the standing rules.
const BASICS: Array = [
	["rules.spin", "Spin the wheel. You fight whoever it lands on."],
	["rules.items", "Use as many items as you like. A used item is Discarded unless it says Keep."],
	["rules.done", "When you are done, take the hit. The monster Attacks and your Block soaks what it can."],
	["rules.block", "Block lasts until your next Spin, then it is gone."],
	["rules.leave", "A monster that has Attacked is Defeated and leaves, the same as one you killed."],
	["rules.next_spin", "Defeating a monster triggers the next Spin right away. Check who is left first."],
	["rules.moves", "You start with 4 Moves. Unspent Moves come with you. A Move steps to a neighbor without a Spin."],
	["rules.keep", "A Kept item is spent for now and comes back after your next Spin."],
	["rules.hand", "Your hand holds 10 items."],
	["rules.undo", "Undo takes back the items you used this turn. It stops working once a monster is Defeated."],
	["rules.loot", "Each monster that enters brings loot. Bigger monsters bring better loot."],
	["rules.hover", "Hover any monster or item to read what it does."],
	## The big choice in the rest room. Three rows; delete them together to retire.
	["rules.home", "Climb home from a rest room and every item in your hand comes with you."],
	["rules.deeper", "Go deeper and your whole hand goes in the soup pot. Grandpa's Lantern stays."],
	["rules.fall", "Fall in a fight and the items in your hand are lost."],
]

var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _scroll: ScrollContainer
var _tab_basics: Button
var _tab_keywords: Button
var _btn_close: Button
var _page: String = "basics"
## The house rule of the area you are in ("" when there is none): shown first.
var house_rule: String = ""
var _was_paused: bool = false
var _built: bool = false
## True from the moment it is asked to close until the close tween hides it.
var _closing: bool = false


static func basics_lines() -> Array[String]:
	var out: Array[String] = []
	for row in BASICS:
		var line: String = COPY.text(str(row[0]), str(row[1])).strip_edges()
		if line != "":
			out.append(line)
	return out


## [[title, body], ...] for every keyword players are shown, A to Z.
static func keyword_rows() -> Array:
	var rows: Array = []
	for id in KEYWORD_DEFS.all_ids():
		if not KEYWORD_DEFS.player_shows(id):
			continue
		var body: String = KEYWORD_DEFS.def_of(id).strip_edges()
		if body == "":
			continue
		rows.append([KEYWORD_DEFS.title_of(id), body])
	rows.sort_custom(func(a, b) -> bool: return str(a[0]).naturalnocasecmp_to(str(b[0])) < 0)
	return rows


func setup() -> void:
	if _built:
		return
	_built = true
	name = "RulesCard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 300
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.62)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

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

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	col.add_child(tabs)
	_tab_basics = _make_button()
	_tab_basics.pressed.connect(show_page.bind("basics"))
	tabs.add_child(_tab_basics)
	_tab_keywords = _make_button()
	_tab_keywords.pressed.connect(show_page.bind("keywords"))
	tabs.add_child(_tab_keywords)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_theme_font_size_override("normal_font_size", 22)
	_body.add_theme_font_size_override("bold_font_size", 22)
	_body.add_theme_color_override("default_color", INK)
	_body.add_theme_constant_override("line_separation", 6)
	_scroll.add_child(_body)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(foot)
	_btn_close = _make_button()
	_btn_close.pressed.connect(close_card)
	foot.add_child(_btn_close)


func _make_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(200, 46)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("8a5a2e") if state != "hover" else Color("a06c38")
		if state == "disabled":
			sb.bg_color = Color("4a341c")
		sb.border_color = Color("3a2414")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color("f6ead0"))
	b.add_theme_color_override("font_hover_color", Color("fff6dc"))
	b.add_theme_color_override("font_disabled_color", Color("f3dc9a"))
	return b


func is_open() -> bool:
	return visible and not _closing


func page() -> String:
	return _page


func body_text() -> String:
	return _body.get_parsed_text() if _body != null else ""


func open_card(start_page: String = "basics") -> void:
	setup()
	if visible and not _closing:
		return
	if not _closing:
		_was_paused = get_tree().paused
	_closing = false
	get_tree().paused = true
	visible = true
	move_to_front()
	show_page(start_page)
	SCREEN_FADE.pop_open(self, self, _panel)


func close_card() -> void:
	if not visible or _closing:
		return
	_closing = true
	SCREEN_FADE.pop_close(self, self, _panel, func() -> void:
		_closing = false
	)
	get_tree().paused = _was_paused
	closed.emit()


func show_page(which: String) -> void:
	_page = "keywords" if which == "keywords" else "basics"
	_title.text = COPY.text("rules.title", "How a fight works") if _page == "basics" else COPY.text("rules.keywords_title", "Keywords")
	_tab_basics.text = COPY.text("rules.tab_basics", "The basics")
	_tab_keywords.text = COPY.text("rules.tab_keywords", "Keywords")
	_btn_close.text = COPY.text("rules.close", "Close")
	## The tab you are on is the one you cannot press.
	_tab_basics.disabled = _page == "basics"
	_tab_keywords.disabled = _page == "keywords"
	var soft: String = INK_SOFT.to_html(false)
	var out: PackedStringArray = []
	if _page == "basics":
		if house_rule.strip_edges() != "":
			out.append("[b]%s[/b]  %s" % [COPY.text("rules.house_rule", "Here:"), house_rule])
		var n := 1
		for ln in basics_lines():
			out.append("[color=#%s]%d.[/color]  %s" % [soft, n, ln])
			n += 1
	else:
		for row in keyword_rows():
			out.append("[b]%s[/b]  [color=#%s]%s[/color]" % [str(row[0]), soft, str(row[1])])
	_body.text = "\n".join(out)
	_scroll.scroll_vertical = 0


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_card()


func _input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_card()
