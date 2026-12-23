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
## Boss rule banners (Wave 1): a crimson border with a soft crimson glow around the plate.
const BOSS_CRIMSON := Color("b3121f")
var _boss_frame: Panel = null
var _boss_style: StyleBoxFlat = null
var _boss_on: bool = false
var _boss_t: float = 0.0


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
	_boss_style = StyleBoxFlat.new()
	_boss_style.bg_color = Color(0, 0, 0, 0)
	_boss_style.border_color = BOSS_CRIMSON
	_boss_style.set_border_width_all(4)
	_boss_style.set_corner_radius_all(8)
	_boss_style.shadow_color = Color(BOSS_CRIMSON.r, BOSS_CRIMSON.g, BOSS_CRIMSON.b, 0.55)
	_boss_style.shadow_size = 14
	_boss_style.anti_aliasing = true
	_boss_frame = Panel.new()
	_boss_frame.name = "BossFrame"
	_boss_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_frame.add_theme_stylebox_override("panel", _boss_style)
	_boss_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_frame.offset_left = -4
	_boss_frame.offset_top = -4
	_boss_frame.offset_right = 4
	_boss_frame.offset_bottom = 4
	_boss_frame.visible = false
	add_child(_boss_frame)
	move_child(_boss_frame, 0)
	set_process(false)
	visible = false
	modulate.a = 0.0


## True while a banner is on screen. A banner whose fade was cut off (Undo kills every
## tween) is put away here, so it can never block the next one.
func is_showing() -> bool:
	if visible and (_tw == null or not _tw.is_valid()):
		hide_now()
	return visible


## A Boss's rule: crimson border and glow on the banner.
func show_boss_rule(line: String, hold_s: float) -> void:
	show_moment(line, hold_s)
	_set_boss(true)


func _set_boss(on: bool) -> void:
	_boss_on = on
	_boss_t = 0.0
	if _boss_frame != null:
		_boss_frame.visible = on
	if _label != null:
		_label.add_theme_color_override("font_color", Color("5a0c10") if on and _paper else (Color("3a2414") if _paper else Color("f3dc9a")))
	set_process(on)


func _process(delta: float) -> void:
	if not _boss_on or _boss_style == null:
		set_process(false)
		return
	_boss_t += delta
	var breath: float = 0.5 + 0.5 * sin(_boss_t * 3.2)
	_boss_style.shadow_size = 10 + int(breath * 10.0)
	_boss_style.shadow_color = Color(BOSS_CRIMSON.r, BOSS_CRIMSON.g, BOSS_CRIMSON.b, 0.35 + 0.35 * breath)


func text() -> String:
	return _label.text if _label != null else ""


func show_moment(line: String, hold_s: float = HOLD_S) -> void:
	if _label == null or line.strip_edges() == "":
		return
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_set_boss(false)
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
		_set_boss(false)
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
	_set_boss(false)
