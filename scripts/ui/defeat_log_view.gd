extends Control
## The fight log, readable on the defeat screen.
##
## The blackout hides the real log panel at the moment it is most wanted. This adds a
## small "Fight log" button in the top-left corner of the defeat screen (top-right is
## reserved for the compact Defeated-by stamp); it opens a read-only copy of the log's
## rows (the same words the panel showed). Lines come from the combat log's
## `shown_lines()`; nothing here changes the run.

const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

const PANEL_W := 470.0
## Clear of the top-left Playtest Goal ring (16 margin + 78 ring + 12 gap).
## Keep in sync with scripts/playtest_goal_icon.gd and scripts/ui/biome_chain.gd.
const GOAL_CLEAR_LEFT := 106.0
const MARGIN_TOP := 16.0
const MARGIN_EDGE := 28.0
const BTN_W := 160.0
const BTN_H := 40.0
const PANEL_GAP := 12.0
const MAX_ROWS := 120

var _btn: Button
var _panel: PanelContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _lines: Array = []
var _open: bool = false


func _ready() -> void:
	name = "DefeatLogView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	set_live(false)


## Rows from the combat log's `shown_lines()`. Call before the defeat screen settles.
func configure(lines: Array) -> void:
	_lines = lines.duplicate()
	if _lines.size() > MAX_ROWS:
		_lines = _lines.slice(_lines.size() - MAX_ROWS)
	_fill()


## The button shows only once the defeat screen's own buttons can be pressed.
func set_live(on: bool) -> void:
	visible = on and not _lines.is_empty()
	if not on:
		_set_open(false)


func is_open() -> bool:
	return _open


func toggle() -> void:
	_set_open(not _open)


func button() -> Button:
	return _btn


func _set_open(on: bool) -> void:
	_open = on
	if _panel:
		_panel.visible = on
	if _btn:
		_btn.text = PLAYER_COPY.text("defeat.log.close" if on else "defeat.log.open")
	if on:
		_scroll_to_end()


func _scroll_to_end() -> void:
	await get_tree().process_frame
	if _scroll == null or not is_inside_tree():
		return
	var bar := _scroll.get_v_scroll_bar()
	if bar:
		_scroll.scroll_vertical = int(bar.max_value)


func _unhandled_input(event: InputEvent) -> void:
	if _open and visible and event.is_action_pressed("ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()


func _build() -> void:
	_btn = Button.new()
	_btn.name = "FightLogButton"
	_btn.text = PLAYER_COPY.text("defeat.log.open")
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn.add_theme_font_override("font", GameFonts.body_semi())
	_btn.add_theme_font_size_override("font_size", 18)
	_btn.add_theme_color_override("font_color", Color("f3e3c3"))
	_btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	for st in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("4a3020") if st == "hover" else Color("3a2414")
		s.border_color = Color("a07040") if st == "hover" else Color("8a5d34")
		s.set_border_width_all(2)
		s.set_corner_radius_all(9)
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		_btn.add_theme_stylebox_override(st, s)
	## Polish (batch 4): Fight log button on the shared plank (half size). Look only.
	const LOG_PLANK := "res://scripts/ui/parchment_card.gd"
	if ResourceLoader.exists("res://assets/ui/button/btn_plank_normal_half.png"):
		var keep := _btn.custom_minimum_size
		(load(LOG_PLANK) as GDScript).dress_button(_btn, 0.0, false, 18)
		_btn.custom_minimum_size = keep
		for st2 in ["normal", "hover", "pressed", "disabled"]:
			var psb := _btn.get_theme_stylebox(st2)
			if psb is StyleBoxTexture:
				psb.texture = load((psb.texture.resource_path as String).replace(".png", "_half.png")) as Texture2D
				psb.texture_margin_left = 8
				psb.texture_margin_right = 8
				psb.texture_margin_top = 8
				psb.texture_margin_bottom = 10
				psb.content_margin_top = 4
				psb.content_margin_bottom = 6
	## Right of the Playtest Goal ring; Defeated-by stamp keeps the top-right corner.
	_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_btn.grow_horizontal = Control.GROW_DIRECTION_END
	_btn.offset_left = GOAL_CLEAR_LEFT
	_btn.offset_right = GOAL_CLEAR_LEFT + BTN_W
	_btn.offset_top = MARGIN_TOP
	_btn.offset_bottom = MARGIN_TOP + BTN_H
	_btn.pressed.connect(toggle)
	add_child(_btn)

	_panel = PanelContainer.new()
	_panel.name = "FightLogPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("120f0cf0")
	sb.border_color = Color("8a5d34")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", sb)
	## Polish (batch 4): fight log panel on the wood board. Look only.
	const LOG_BOARD := "res://assets/dungeon/home/soup/boss_board_9.png"
	if ResourceLoader.exists(LOG_BOARD):
		var bt := StyleBoxTexture.new()
		bt.texture = load(LOG_BOARD) as Texture2D
		bt.texture_margin_left = 24
		bt.texture_margin_right = 24
		bt.texture_margin_top = 24
		bt.texture_margin_bottom = 24
		bt.content_margin_left = 28
		bt.content_margin_right = 28
		bt.content_margin_top = 24
		bt.content_margin_bottom = 24
		_panel.add_theme_stylebox_override("panel", bt)
		_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_panel.offset_left = GOAL_CLEAR_LEFT
	_panel.offset_right = GOAL_CLEAR_LEFT + PANEL_W
	_panel.offset_top = MARGIN_TOP + BTN_H + PANEL_GAP
	_panel.offset_bottom = -MARGIN_EDGE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	var title := Label.new()
	title.text = PLAYER_COPY.text("defeat.log.title")
	title.add_theme_font_override("font", GameFonts.body_bold())
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("e8c36a"))
	col.add_child(title)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)


func _fill() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for row in _lines:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = row
		var t: String = str(d.get("text", "")).strip_edges()
		if t == "":
			continue
		var head: bool = bool(d.get("head", false))
		var lab := Label.new()
		lab.text = t
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.add_theme_font_override("font", GameFonts.body_bold() if head else GameFonts.body())
		lab.add_theme_font_size_override("font_size", 15 if head else 14)
		lab.add_theme_color_override("font_color", Color("e8c36a") if head else Color("d8cbb8"))
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 16 * clampi(int(d.get("depth", 0)), 0, 3))
		pad.add_theme_constant_override("margin_top", 6 if head else 0)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_child(lab)
		_list.add_child(pad)
