extends Control
class_name PipRow
## Pip purse display: stitched pips in rows of PER_ROW.
## Placeholder art drawn in code until pip sprites exist.
##
## Order left→right, top→bottom: saved (blue), new this room (warm), then
## ghost pips (outlined, a "+N" preview of what leaving items will pay).
## Spent pips are taken from the end of the filled run and drawn dim.

const PER_ROW := 8
const WARM := Color("ffd84a")
const WARM_RIM := Color("8a5a12")
const SAVED := Color("7fc8ff")
const SAVED_RIM := Color("1f4f7a")
const DIM := Color(0.32, 0.27, 0.22, 0.85)
const GHOST := Color(0.85, 1.0, 0.85, 0.9)
const INK := Color("100e0c")

@export var pip_d: float = 18.0
@export var gap: float = 6.0

var saved: int = 0
var fresh: int = 0
var spent: int = 0
var ghost: int = 0
## Pips that will fizzle (over the savings cap) get a red ring on the ghost run.
var fizzle: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_pips(p_saved: int, p_fresh: int, p_spent: int, p_ghost: int = 0, p_fizzle: int = 0) -> void:
	saved = maxi(0, p_saved)
	fresh = maxi(0, p_fresh)
	spent = maxi(0, p_spent)
	ghost = maxi(0, p_ghost)
	fizzle = maxi(0, p_fizzle)
	custom_minimum_size = needed_size()
	queue_redraw()


func total() -> int:
	return saved + fresh


func count_drawn() -> int:
	return maxi(saved + fresh, spent) + ghost


func needed_size() -> Vector2:
	var n := maxi(1, count_drawn())
	var rows := int(ceili(float(n) / float(PER_ROW)))
	var cols := mini(n, PER_ROW)
	return Vector2(cols * pip_d + (cols - 1) * gap, rows * pip_d + (rows - 1) * gap)


## Centre of pip i in local space (for fly-to targets).
func pip_center(i: int) -> Vector2:
	var col := i % PER_ROW
	var row := i / PER_ROW
	return Vector2(col * (pip_d + gap) + pip_d * 0.5, row * (pip_d + gap) + pip_d * 0.5)


func _draw() -> void:
	var filled := saved + fresh
	var over := maxi(0, spent - filled)
	var live_end := filled - mini(spent, filled)
	var r := pip_d * 0.5
	var i := 0
	## Filled pips (saved first, then fresh); the last `spent` go dim.
	for k in filled:
		var c := pip_center(i)
		if k >= live_end:
			_pip(c, r, DIM, INK)
		elif k < saved:
			_pip(c, r, SAVED, SAVED_RIM)
		else:
			_pip(c, r, WARM, WARM_RIM)
		i += 1
	## Overspent: red hollow pips past the purse.
	for k in over:
		draw_arc(pip_center(i), r - 2.0, 0.0, TAU, 20, Color("e07a7a"), 3.0, true)
		i += 1
	## Ghost preview: what leaving the unpacked items would pay.
	for k in ghost:
		var c := pip_center(i)
		var col := Color("e07a7a") if k >= ghost - fizzle else GHOST
		draw_arc(c, r - 2.0, 0.0, TAU, 20, col, 2.0, true)
		draw_circle(c, r * 0.3, col)
		i += 1


func _pip(c: Vector2, r: float, fill: Color, rim: Color) -> void:
	draw_circle(c, r, INK)
	draw_circle(c, r - 2.0, rim)
	draw_circle(c, r - 4.0, fill)
	draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.22, Color(1, 1, 1, 0.55))
