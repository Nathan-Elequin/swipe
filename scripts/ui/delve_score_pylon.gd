extends Control
## Fancy animated running "Dungeon Delve Score" on the far-left wooden pylon in the Rest Area.
## Fed by main via set_score(); knows nothing about soup rules itself.

const COPY := preload("res://scripts/player_copy.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")

## Far-left wooden post beside the soup pot (screen space).
const BOX := Rect2(24, 420, 160, 280)
const TITLE := "Dungeon Delve Score"
const INK := Color("1c120c")
const CREAM := Color("fff3d6")
const GOLD := Color("ffd84a")
const WOOD := Color("5a3a24")
const WOOD_EDGE := Color("2a180c")

var _title: Label
var _value: Label
var _shown: int = 0
var _pulse: float = 0.0
var _fx: Control


func _ready() -> void:
	name = "DelveScorePylon"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 14
	_build()


func _build() -> void:
	var post := ColorRect.new()
	post.name = "Post"
	post.color = WOOD
	post.position = Vector2(48, 0)
	post.size = Vector2(64, size.y)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(post)
	var edge := ColorRect.new()
	edge.color = WOOD_EDGE
	edge.position = Vector2(48, 0)
	edge.size = Vector2(8, size.y)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)
	var plate := Panel.new()
	plate.name = "ScorePlate"
	plate.position = Vector2(8, 36)
	plate.size = Vector2(size.x - 16, 160)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.05, 0.92)
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	plate.add_theme_stylebox_override("panel", sb)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	_title = Label.new()
	_title.name = "Title"
	_title.text = COPY.text("delve.score.title", TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override("font", FONTS.body_semi())
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", CREAM)
	_title.position = Vector2(12, 10)
	_title.size = Vector2(plate.size.x - 24, 56)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(_title)
	_value = Label.new()
	_value.name = "Value"
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value.add_theme_font_override("font", FONTS.display())
	_value.add_theme_font_size_override("font_size", 48)
	_value.add_theme_color_override("font_color", GOLD)
	_value.add_theme_color_override("font_outline_color", INK)
	_value.add_theme_constant_override("outline_size", 8)
	_value.position = Vector2(8, 70)
	_value.size = Vector2(plate.size.x - 16, 72)
	_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(_value)
	_fx = Control.new()
	_fx.name = "PulseFx"
	_fx.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	set_score(0)


func set_score(n: int, animate: bool = true) -> void:
	var next: int = maxi(0, n)
	if next == _shown and _value != null and _value.text != "":
		return
	var prev: int = _shown
	_shown = next
	## SceneTree scripts may call set_score in _init before _ready builds labels.
	if _value == null:
		return
	_value.text = str(_shown)
	if animate and next > prev and not JUICE.reduce_motion_enabled(self):
		_pulse = 1.0
		var tw := create_tween()
		tw.tween_property(_value, "scale", Vector2(1.18, 1.18), 0.12)
		tw.tween_property(_value, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_value.pivot_offset = _value.size * 0.5


func score() -> int:
	return _shown


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 1.6)
		queue_redraw()


func _draw() -> void:
	if _pulse <= 0.0:
		return
	var a: float = _pulse * 0.45
	draw_circle(Vector2(size.x * 0.5, 116), 28.0 + (1.0 - _pulse) * 40.0, Color(GOLD.r, GOLD.g, GOLD.b, a))
