extends Control
class_name HourglassBadge
## Small gold hourglass: "last trip" marker (expires at the next portal room).
## Placeholder art drawn in code until a badge sprite exists.
## outline_only = the softer pack-screen hint ("this will be its last trip").

const GOLD := Color("ffd84a")
const SAND := Color("e8a33a")
const INK := Color("100e0c")

var outline_only: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if size == Vector2.ZERO:
		size = Vector2(24, 28)


func set_outline_only(on: bool) -> void:
	outline_only = on
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var top := PackedVector2Array([Vector2(w * 0.18, h * 0.16), Vector2(w * 0.82, h * 0.16), Vector2(w * 0.5, h * 0.5)])
	var bot := PackedVector2Array([Vector2(w * 0.5, h * 0.5), Vector2(w * 0.82, h * 0.84), Vector2(w * 0.18, h * 0.84)])
	if not outline_only:
		draw_circle(Vector2(w, h) * 0.5, minf(w, h) * 0.55, Color(INK, 0.75))
		draw_colored_polygon(top, Color(SAND, 0.55))
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, h * 0.62), Vector2(w * 0.74, h * 0.84), Vector2(w * 0.26, h * 0.84)]), SAND)
	var col := GOLD if not outline_only else Color(GOLD, 0.75)
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], bot[1], bot[2], top[2], top[0]]), col, 2.0, true)
	draw_line(Vector2(w * 0.1, h * 0.12), Vector2(w * 0.9, h * 0.12), col, 3.0)
	draw_line(Vector2(w * 0.1, h * 0.88), Vector2(w * 0.9, h * 0.88), col, 3.0)
