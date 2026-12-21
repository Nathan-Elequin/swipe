extends Control
## "Who is waiting below": the next dungeon's Bosses, hung over the portal in the rest
## room. Each row is a portrait, a name and the one line that says which rule that Boss
## breaks, so going deeper (or climbing home) is a choice about them.
## Fed by main.campaign_next_bosses(); knows nothing about dealing itself.

const COPY := preload("res://scripts/player_copy.gd")

const WIDTH := 400.0
const PORTRAIT := 52.0
const PARCH := Color("2a2622")
const PARCH_EDGE := Color("6a5f52")
const CREAM := Color("f0e6d8")
const TITLE_CREAM := Color("fff3d6")
const BOSS_RED := Color("e07a7a")
## At most this many Bosses get a full row, so the list still ends above the portal.
## Deep Endless can deal up to 5; the rest go in the "And {n} more Bosses" line.
const MAX_NAMED := 3

var _col: VBoxContainer
var _panel: PanelContainer
## What is on screen, for tests: [{name, line}] plus the count of unknown rows.
var shown_rows: Array = []
var shown_more: int = 0
var shown_area: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	if _panel != null:
		return
	_panel = PanelContainer.new()
	## Landscape wooden board (9-slice, same wood as the pause board). Same 400 px width,
	## same 8 px content margin as before, so the rows stay where they were.
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/dungeon/home/soup/boss_board_9.png")
	sb.texture_margin_left = 12.0
	sb.texture_margin_top = 12.0
	sb.texture_margin_right = 12.0
	sb.texture_margin_bottom = 12.0
	sb.set_content_margin_all(8.0)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 4)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_col)


## rows: [{name: String, line: String, tex: Texture2D or null}]. more: Bosses that
## will be there but cannot be named yet. Hides itself when there is nothing to say.
func show_bosses(area: String, rows: Array, more: int = 0) -> void:
	_build()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	shown_rows = []
	shown_more = maxi(0, more)
	shown_area = area
	if rows.is_empty() and shown_more <= 0:
		visible = false
		return
	visible = true
	var head := _label(COPY.fill("pack.bosses.title", {"area": area}, "Waiting in {area}"), 20, TITLE_CREAM)
	_col.add_child(head)
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var nm: String = str(row.get("name", "")).strip_edges()
		if nm == "":
			continue
		if shown_rows.size() >= MAX_NAMED:
			shown_more += 1
			continue
		var line: String = str(row.get("line", "")).strip_edges()
		shown_rows.append({"name": nm, "line": line})
		_col.add_child(_boss_row(nm, line, row.get("tex", null)))
	if shown_more > 0:
		var key := "pack.bosses.more_one" if shown_more == 1 else "pack.bosses.more_many"
		var fb := "And one more Boss. No telling who." if shown_more == 1 else "And {n} more Bosses. No telling who."
		_col.add_child(_label(COPY.fill(key, {"n": shown_more}, fb), 16, CREAM))


func _boss_row(nm: String, line: String, tex: Variant) -> Control:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex is Texture2D:
		pic.texture = tex
	top.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(words)
	words.add_child(_label(nm, 18, BOSS_RED))
	if line != "":
		words.add_child(_label(line, 14, CREAM))
	return top


func _label(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(40, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
