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
const ELITE_SILVER := Color("c5cdd8")
const UP_GOLD := Color("ffd84a")
## More than this many names, or any promoted one, and the list goes to two short columns
## (portrait and name only) so it still ends above the portal.
const FULL_ROWS := 3
const SMALL_PORTRAIT := 30.0

var _col: VBoxContainer
var _panel: PanelContainer
## What is on screen, for tests: [{name, line}] plus the count of unknown rows.
var shown_rows: Array = []
var shown_more: int = 0
var shown_area: String = ""
## Endless: how many of the names were promoted a rank this loop (they wear an up-arrow).
var shown_up: int = 0
var shown_small: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	if _panel != null:
		return
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH
	sb.border_color = PARCH_EDGE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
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
## Endless adds `up: true` on a monster promoted this loop, and `rank` (2 is an Elite).
func show_bosses(area: String, rows: Array, more: int = 0) -> void:
	_build()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	shown_rows = []
	shown_more = maxi(0, more)
	shown_area = area
	shown_up = 0
	shown_small = false
	if rows.is_empty() and shown_more <= 0:
		visible = false
		return
	visible = true
	var head := _label(COPY.fill("pack.bosses.title", {"area": area}, "Waiting in {area}"), 20, TITLE_CREAM)
	_col.add_child(head)
	var named: Array = []
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var nm: String = str(row.get("name", "")).strip_edges()
		if nm == "":
			continue
		var line: String = str(row.get("line", "")).strip_edges()
		shown_rows.append({"name": nm, "line": line})
		named.append(row)
		if bool(row.get("up", false)):
			shown_up += 1
	shown_small = shown_up > 0 or named.size() > FULL_ROWS
	if shown_small:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 3)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col.add_child(grid)
		for row2 in named:
			grid.add_child(_small_row(row2))
	else:
		for row3 in named:
			_col.add_child(_boss_row(str(row3.get("name", "")).strip_edges(), str(row3.get("line", "")).strip_edges(), row3.get("tex", null)))
	if shown_up > 0:
		var up_key := "pack.bosses.meaner_one" if shown_up == 1 else "pack.bosses.meaner_many"
		var up_fb := "1 of these got meaner." if shown_up == 1 else "{n} of these got meaner."
		var note := HBoxContainer.new()
		note.add_theme_constant_override("separation", 6)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.add_child(_up_mark(true))
		note.add_child(_label(COPY.fill(up_key, {"n": shown_up}, up_fb), 16, UP_GOLD))
		_col.add_child(note)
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


## A short row for the two-column list: up-arrow (or its gap), portrait, name.
func _small_row(row: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_up_mark(bool(row.get("up", false))))
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(SMALL_PORTRAIT, SMALL_PORTRAIT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if row.get("tex", null) is Texture2D:
		pic.texture = row["tex"]
	box.add_child(pic)
	var elite: bool = int(row.get("rank", 3)) == 2
	var nm := _label(str(row.get("name", "")).strip_edges(), 14, ELITE_SILVER if elite else BOSS_RED)
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nm.max_lines_visible = 2
	box.add_child(nm)
	return box


## The small up-arrow a promoted monster wears. `on` false leaves the same gap empty,
## so portraits line up.
func _up_mark(on: bool) -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(12, 16)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:
		var arrow := Polygon2D.new()
		arrow.polygon = PackedVector2Array([
			Vector2(6, 0), Vector2(12, 7), Vector2(8, 7), Vector2(8, 16),
			Vector2(4, 16), Vector2(4, 7), Vector2(0, 7),
		])
		arrow.color = UP_GOLD
		mark.add_child(arrow)
	return mark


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
