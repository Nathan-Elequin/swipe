extends Control
## A short gold banner at the top of the fight screen for a "moment" (exact kill, big
## overkill, Boss fully blocked, dungeon cleared on the last heart). One at a time: a new
## one replaces the old. Never blocks input and never makes the game wait.

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")

const SIZE := Vector2(520.0, 46.0)
const TOP_Y := 6.0
const HOLD_S := 1.1
const FADE_S := 0.35

var _plate: ColorRect
var _rim: ColorRect
var _label: Label
var _tw: Tween = null
var _paper: bool = false


func setup() -> void:
	name = "MomentCallout"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 121
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -SIZE.x * 0.5
	offset_right = SIZE.x * 0.5
	offset_top = TOP_Y
	offset_bottom = TOP_Y + SIZE.y
	pivot_offset = SIZE * 0.5
	_rim = ColorRect.new()
	_rim.color = Color("e8c36a")
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rim)
	_plate = ColorRect.new()
	_plate.color = Color("1c1610")
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	add_child(_plate)
	## Polish: moment / Boss rule / cheer banner on the shared tooltip parchment instead of flat rects.
	const PAPER := "res://assets/dungeon/home/ui/tooltip_parchment_9.png"
	if ResourceLoader.exists(PAPER):
		_rim.visible = false
		_plate.visible = false
		var paper := NinePatchRect.new()
		paper.name = "Paper"
		paper.texture = load(PAPER) as Texture2D
		paper.patch_margin_left = 12
		paper.patch_margin_right = 12
		paper.patch_margin_top = 12
		paper.patch_margin_bottom = 12
		paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(paper)
		_paper = true
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color("f3dc9a"))
	_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	if _paper:
		_label.add_theme_color_override("font_color", Color("3a2414"))
		_label.add_theme_constant_override("outline_size", 0)
	else:
		_label.add_theme_constant_override("outline_size", 3)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_label)
	visible = false
	modulate.a = 0.0


func is_showing() -> bool:
	return visible


func text() -> String:
	return _label.text if _label != null else ""


func show_moment(line: String, hold_s: float = HOLD_S) -> void:
	if _label == null or line.strip_edges() == "":
		return
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_label.text = line
	_fit_font(line)
	visible = true
	modulate.a = 1.0
	scale = Vector2.ONE
	## Pop in (skipped under Reduce Motion), hold, fade. Wall-clock, so fight speed and
	## fast-forward do not shorten the read time.
	JuiceUi.stamp_overshoot(self, self, 1.18, 0.10, 0.12)
	_tw = create_tween()
	_tw.set_ignore_time_scale(true)
	_tw.tween_interval(maxf(hold_s, HOLD_S))
	_tw.tween_property(self, "modulate:a", 0.0, FADE_S)
	_tw.finished.connect(func() -> void:
		visible = false
		_tw = null
	)


## Longer lines (a Boss's rule) shrink to fit the plate instead of spilling past it.
func _fit_font(line: String) -> void:
	var fs: int = 24
	var font: Font = _label.get_theme_font("font")
	var wrap := false
	if font != null:
		while fs > 18 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > SIZE.x - 24.0:
			fs -= 1
		## Still too wide: two lines at a size that fits the plate's height.
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > SIZE.x - 24.0:
			fs = 17
			wrap = true
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_label.add_theme_font_size_override("font_size", fs)


func hide_now() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	visible = false
	modulate.a = 0.0
