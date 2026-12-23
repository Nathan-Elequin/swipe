extends Control
## Five stops on the way down, top left of the rest room: a dotted path, a little Sprout
## bouncing on the area just cleared, and planks nailed over the way into a shut one.
## Fed by main (rope_exit's chip "chain"): [{name, state}], state "done", "here", "open"
## or "shut". Knows nothing about the campaign itself.

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const SPROUT := "res://assets/dungeon/anim/player/sprout_idle_f0.png"

## Sit clear of the top-left Playtest Goal ring (16 margin + 78 ring + 12 gap).
## scripts/playtest_goal_icon.gd CORNER_MARGIN / RING_SIZE — keep these in sync.
const BOX := Rect2(106, 16, 688, 140)
const BACK_ALPHA := 1.0
const FIRST_X := 72.0
const STEP := 136.0
const STOP_Y := 74.0
const R := 14.0
const SPROUT_SIZE := 64.0
const HOP := 8.0
const INK := Color("1c120c")
## Fully opaque so Rest Area chrome under the bar (loot tip / banner) cannot bleed through.
const BACK := Color(0.09, 0.06, 0.045, BACK_ALPHA)
const EDGE := Color("7a4a26")
const CREAM := Color("fff3d6")
const DIM := Color("b9a892")
const GOLD := Color("ffd84a")
const DOT := Color("d8b26a")
const SHUT := Color("4a4038")
const PLANK := Color("9a6234")
const PLANK_DARK := Color("4a2a14")
## One colour an area, top to bottom, so a stop is known before it is read.
const HUES: Array[Color] = [Color("6fae4a"), Color("5aa9d8"), Color("b0a4b8"), Color("e07a3a"), Color("8a63c8")]

var stops: Array = []
var _names: Array[Label] = []
var _sprout: TextureRect
var _t := 0.0


func _init() -> void:
	name = "BiomeChain"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_sprout = TextureRect.new()
	_sprout.name = "MiniSprout"
	_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprout.size = Vector2(SPROUT_SIZE, SPROUT_SIZE)
	_sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprout.visible = false
	add_child(_sprout)


## An empty list puts it away.
func show_chain(rows: Array) -> void:
	stops = rows.duplicate(true)
	visible = not stops.is_empty()
	for l in _names:
		l.queue_free()
	_names.clear()
	if ResourceLoader.exists(SPROUT):
		_sprout.texture = load(SPROUT)
	for i in stops.size():
		var l := Label.new()
		## "Verdant Hollow" stands on two lines, so five fit side by side.
		l.text = str(stops[i].get("name", "")).replace(" ", "\n")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", FONTS.body_semi())
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_constant_override("line_spacing", -4)
		l.add_theme_color_override("font_color", DIM if state_of(i) == "shut" else CREAM)
		l.position = Vector2(stop_x(i) - STEP * 0.5, STOP_Y + R + 1.0)
		l.size = Vector2(STEP, 44)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_names.append(l)
	_sprout.visible = here() >= 0
	_seat_sprout()
	queue_redraw()


func state_of(i: int) -> String:
	return str(stops[i].get("state", "shut")) if i >= 0 and i < stops.size() else ""


func here() -> int:
	for i in stops.size():
		if state_of(i) == "here":
			return i
	return -1


func stop_x(i: int) -> float:
	return FIRST_X + STEP * float(i)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or here() < 0:
		return
	_t += delta
	_seat_sprout()


func _seat_sprout() -> void:
	if here() < 0:
		return
	var hop: float = 0.0 if JUICE.reduce_motion_enabled(self) else absf(sin(_t * 4.2)) * HOP
	_sprout.position = Vector2(stop_x(here()) - SPROUT_SIZE * 0.5, STOP_Y - R + 4.0 - SPROUT_SIZE - roundf(hop))


func _draw() -> void:
	if stops.is_empty():
		return
	var box := StyleBoxFlat.new()
	box.bg_color = BACK
	box.border_color = EDGE
	box.set_border_width_all(4)
	box.set_corner_radius_all(6)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	for i in range(1, stops.size()):
		_path(i)
	for i in stops.size():
		_stop(i)


func _path(i: int) -> void:
	var shut: bool = state_of(i) == "shut"
	var from: float = stop_x(i - 1) + R + 8.0
	var to: float = stop_x(i) - R - 8.0
	var n := 7
	for k in n:
		var x: float = lerpf(from, to, float(k) / float(n - 1))
		draw_circle(Vector2(x, STOP_Y), 3.0, SHUT if shut else DOT)
	if shut:
		_barrier(Vector2((from + to) * 0.5, STOP_Y))


## Two posts and two crossed planks: no way through here yet.
func _barrier(at: Vector2) -> void:
	for sx in [-18.0, 18.0]:
		draw_rect(Rect2(at + Vector2(sx - 4.0, -20.0), Vector2(8, 40)), PLANK_DARK)
		draw_rect(Rect2(at + Vector2(sx - 2.0, -18.0), Vector2(4, 36)), PLANK)
	for sy in [-1.0, 1.0]:
		var a := at + Vector2(-20.0, -11.0 * sy)
		var b := at + Vector2(20.0, 11.0 * sy)
		draw_line(a, b, PLANK_DARK, 11.0)
		draw_line(a, b, PLANK, 7.0)


func _stop(i: int) -> void:
	var at := Vector2(stop_x(i), STOP_Y)
	var st: String = state_of(i)
	var hue: Color = HUES[i % HUES.size()]
	draw_circle(at, R + 4.0, INK)
	draw_circle(at, R + 2.0, GOLD if st == "here" else (SHUT if st == "shut" else DOT))
	draw_circle(at, R - 1.0, INK if st == "shut" else hue)
	if st == "done" or st == "here":
		var tick := PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-2, 5), at + Vector2(7, -6)])
		draw_polyline(tick, INK, 7.0)
		draw_polyline(tick, CREAM, 3.5)
	elif st == "shut":
		draw_arc(at + Vector2(0, -2), 4.0, PI, TAU, 8, DIM, 2.0)
		draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 9)), DIM)
