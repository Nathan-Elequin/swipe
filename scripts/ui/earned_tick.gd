extends Control
## A small green tick on a dark coin. It takes the place of the gold "New!" star once
## a new item has earned its place on the trophy board by being used (shelf_rules.gd).
## Drawn, not a picture, so it needs no art and stays sharp at any size.

const SIDE := 28.0
const COIN := Color("1c1610")
const RIM := Color("e8c36a")
const TICK := Color("8fe36b")


func _init() -> void:
	name = "EarnedTick"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = Vector2(SIDE, SIDE)


func _draw() -> void:
	var c := Vector2(SIDE, SIDE) * 0.5
	draw_circle(c, 11.0, RIM)
	draw_circle(c, 9.0, COIN)
	var pts := PackedVector2Array([Vector2(8.5, 14.5), Vector2(12.5, 18.5), Vector2(19.5, 9.5)])
	draw_polyline(pts, TICK, 3.0)
