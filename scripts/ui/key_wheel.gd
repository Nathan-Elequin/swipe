extends Control
## The picture on the Key Bindings page: the dungeon wheel with a key cap on every part a
## key works. Click a cap (or its row) and press a new key. The rows are real buttons
## made by the settings panel; this only draws, and turns a click on a cap into its row.

signal cap_pressed(action: String)

const COPY := preload("res://scripts/player_copy.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")

const VIEW := Vector2(688, 372)
const HUB := Vector2(344, 178)
const RIM := 148.0
const INK := Color("1c0f07")
const WOODS := [Color("8a5a34"), Color("b98c5a")]
const GOLD := Color("ffcf5a")
const CAP := Color("f4ead0")
## Where each cap sits. Undo and Redo are buttons under the wheel in a fight, so they
## sit off the rim at the bottom.
const CAP_AT := {
	"spin": Vector2(344, 178),
	"move_left": Vector2(238, 66),
	"move_right": Vector2(450, 66),
	"undo": Vector2(208, 306),
	"redo": Vector2(480, 306),
}
## Row buttons: one beside each cap.
const ROW_AT := {
	"move_left": Rect2(0, 36, 184, 60),
	"move_right": Rect2(504, 36, 184, 60),
	"undo": Rect2(0, 280, 160, 52),
	"redo": Rect2(528, 280, 160, 52),
	"spin": Rect2(184, 340, 320, 52),
}

var listening: String = ""
var _hover: String = ""
var _clock: float = 0.0


func _ready() -> void:
	custom_minimum_size = VIEW
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_exited.connect(func() -> void: hint(""))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		queue_redraw()


## Light a cap up: the mouse is on it, or on its row.
func hint(action: String) -> void:
	_hover = action
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if action != "" else Control.CURSOR_ARROW


func cap_rect(action: String) -> Rect2:
	var w: float = maxf(58.0, _width(_cap_text(action), 20) + 26.0)
	return Rect2((CAP_AT[action] as Vector2) - Vector2(w * 0.5, 23), Vector2(w, 46))


func action_at(p: Vector2) -> String:
	for a in CAP_AT:
		if cap_rect(a).has_point(p):
			return a
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hint(action_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var a := action_at(event.position)
		if a != "":
			cap_pressed.emit(a)
			accept_event()


func _cap_text(action: String) -> String:
	if action == listening:
		return "?"
	match BINDS.key(action):
		"LEFT":
			return "◄" if GameFonts.body_semi().has_char(0x25C4) else "<"
		"RIGHT":
			return "►" if GameFonts.body_semi().has_char(0x25BA) else ">"
	return BINDS.label(BINDS.key(action))


func _width(text: String, px: int) -> float:
	return GameFonts.body_semi().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw() -> void:
	draw_circle(HUB, RIM + 8.0, INK)
	draw_circle(HUB, RIM + 4.0, Color("d9a05a"))
	for i in 6:
		var from: float = -PI / 2.0 - PI / 6.0 + float(i) * TAU / 6.0
		var pts := PackedVector2Array([HUB])
		for j in 13:
			pts.append(HUB + Vector2.RIGHT.rotated(from + float(j) / 12.0 * TAU / 6.0) * RIM)
		draw_colored_polygon(pts, WOODS[i % 2])
		draw_line(HUB, pts[1], INK, 3.0)
	draw_circle(HUB, 54.0, INK)
	draw_circle(HUB, 49.0, Color("5a3a24"))
	## The pointer at the top.
	draw_colored_polygon(PackedVector2Array([HUB + Vector2(-15, -RIM - 18), HUB + Vector2(15, -RIM - 18), HUB + Vector2(0, -RIM + 14)]), GOLD)
	_turn_arrow("move_left", -1.0)
	_turn_arrow("move_right", 1.0)
	for a in ROW_AT:
		var cap: Vector2 = CAP_AT[a]
		var row: Rect2 = ROW_AT[a]
		if a == "spin":
			draw_dashed_line(cap + Vector2(0, 26), Vector2(cap.x, row.position.y), Color(GOLD, 0.8), 3.0, 8.0)
		else:
			var side: float = row.end.x if cap.x > row.get_center().x else row.position.x
			draw_dashed_line(Vector2(side, row.get_center().y), cap, Color(GOLD, 0.8), 3.0, 8.0)
	for a in CAP_AT:
		_draw_cap(a)


## A curved arrow round the rim: the way the wheel turns.
func _turn_arrow(_action: String, way: float) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var ang: float = -PI / 2.0 + way * lerpf(0.30, 1.18, float(i) / 12.0)
		pts.append(HUB + Vector2.RIGHT.rotated(ang) * (RIM - 26.0))
	draw_polyline(pts, INK, 13.0, true)
	draw_polyline(pts, GOLD, 7.0, true)
	var tip: Vector2 = pts[pts.size() - 1]
	var dir: Vector2 = (tip - pts[pts.size() - 2]).normalized()
	var across := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([tip + dir * 26.0, tip - dir * 4.0 + across * 19.0, tip - dir * 4.0 - across * 19.0]), INK)
	draw_colored_polygon(PackedVector2Array([tip + dir * 19.0, tip - dir * 1.0 + across * 12.0, tip - dir * 1.0 - across * 12.0]), GOLD)


func _draw_cap(action: String) -> void:
	var r := cap_rect(action)
	var hot: bool = action == _hover or action == listening
	var face: Color = GOLD if hot else CAP
	if action == listening and not JuiceUi.reduce_motion_enabled(self):
		face = GOLD.lerp(CAP, 0.5 + 0.5 * sin(_clock * 8.0))
	draw_rect(Rect2(r.position + Vector2(-4, -4), r.size + Vector2(8, 13)), INK)
	draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color("a98a5c"))
	draw_rect(r, face)
	var t := _cap_text(action)
	var f: Font = GameFonts.body_semi()
	draw_string(f, Vector2(r.get_center().x - _width(t, 20) * 0.5, r.get_center().y + 7.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
