extends "res://scripts/ui/hub_cue_capsule.gd"
## The "Next Spin" strip: one line saying what the next Spin does to you for certain
## (scripts/next_spin.gd writes the line). Same dark pill as the cue under the wheel, so it
## reads as one family. It sits in the gutter left of the wheel, level with the wheel's
## top, above the log button. Shown only while it has something to say; never takes a click.

const GAP := 12.0
const TOP_DROP := 8.0
const W_MIN := 200.0
const W_MAX := 340.0
const PAD_X := 56.0
const LINE_H := 24.0
const PAD_Y := 24.0
const MAX_LINES := 3
const MEASURE_PX := 18
const CALM := Color(0.0, 0.0, 0.0, 0.82)
## The next Spin would take the last HP.
const ALARM := Color(0.42, 0.06, 0.06, 0.92)


## `wheel` is the wheel's rect on screen; `left_edge` is the first free x in that gutter.
func show_line(line: String, alarm: bool, wheel: Rect2, left_edge: float) -> void:
	if line.strip_edges() == "" or _label == null:
		clear_hold()
		return
	_label.max_lines = MAX_LINES
	_label.max_font_size = 20
	place(line, wheel, left_edge)
	if _style != null:
		_style.bg_color = ALARM if alarm else CALM
	show_hold(line, "alarm" if alarm else "calm")


func place(line: String, wheel: Rect2, left_edge: float) -> void:
	var w: float = clampf(wheel.position.x - GAP - left_edge, W_MIN, W_MAX)
	var rows: int = 1
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var tw: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, MEASURE_PX).x
		rows = clampi(int(ceil(tw / maxf(1.0, w - PAD_X))), 1, MAX_LINES)
	var h: float = PAD_Y + LINE_H * float(rows)
	global_position = Vector2(maxf(8.0, wheel.position.x - GAP - w), wheel.position.y + TOP_DROP)
	size = Vector2(w, h)
	## A tall strip is a rounded box, not a full pill.
	if _style != null:
		_style.set_corner_radius_all(int(round(minf(h * 0.5, 24.0))))
