extends Control
## Key Bindings live wheel preview (Visual Picker Option C — Compact Drawer + Live
## Wheel Preview, locked Dec 24 2026). Drawn dungeon wheel with real-time spin /
## move demos. Left/right keycaps sit ON the upward curved arrows (same arc family
## as combat move_arrow.gd). Does not change combat wheel size, seat, or SPIN_DURATION.

signal cap_pressed(action: String)

const COPY := preload("res://scripts/player_copy.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")

## Preview panel size inside the Keys page (drawer sits beside this).
const VIEW := Vector2(420, 460)
const HUB := Vector2(210, 218)
const RIM := 118.0
## Preview-only demo timing — matches combat feel; never written into boss_wheel.gd.
const DEMO_SPIN_S := 1.56
const DEMO_MOVE_S := 0.42
const INK := Color("1c0f07")
const WOODS := [Color("8a5a34"), Color("b98c5a")]
const GOLD := Color("ffcf5a")
const CAP := Color("f4ead0")
## Midpoints of the upward curved arrows (left / right) — keycaps land here.
## Spin / Undo / Redo stay as clickable caps around the wheel.
## Selftests read CAP_AT; runtime mid-arc updates live in `_cap_at`.
const CAP_AT := {
	"spin": Vector2(210, 218),
	"move_left": Vector2(78, 250),
	"move_right": Vector2(342, 250),
	"undo": Vector2(118, 400),
	"redo": Vector2(302, 400),
}
## Kept for callers that seat rows on the old overlay; Option C seats rows in the drawer.
const ROW_AT := {
	"move_left": Rect2(0, 0, 1, 1),
	"move_right": Rect2(0, 0, 1, 1),
	"undo": Rect2(0, 0, 1, 1),
	"redo": Rect2(0, 0, 1, 1),
	"spin": Rect2(0, 0, 1, 1),
}

## Arc geometry mirrors combat move_arrow (upward curves flanking the wheel).
const ARROW_PAD := 28.0
const ARROW_SWEEP := PI * 0.32
const ARROW_START_OFF := 0.52
const ARROW_BODY := 22.0

var listening: String = ""
var _hover: String = ""
var _clock: float = 0.0
var _rot: float = 0.0
var _demo_tw: Tween = null
var _demo_action: String = ""
var _breath_t: float = 0.0
var _arrow_pulse: Dictionary = {"move_left": 0.0, "move_right": 0.0}
## Live cap centres (left/right track the curved arrow midpoints each draw).
var _cap_at: Dictionary = CAP_AT.duplicate()


func _ready() -> void:
	custom_minimum_size = VIEW
	size = VIEW
	_cap_at = CAP_AT.duplicate()
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_exited.connect(func() -> void: hint(""))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	_breath_t += delta
	for a in _arrow_pulse.keys():
		_arrow_pulse[a] = maxf(0.0, float(_arrow_pulse[a]) - delta * 2.4)
	queue_redraw()


## Light a cap / arrow: mouse on it, or on its drawer row.
func hint(action: String) -> void:
	_hover = action
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if action != "" else Control.CURSOR_ARROW
	queue_redraw()


func cap_rect(action: String) -> Rect2:
	var t := _cap_text(action)
	var px: int = 18 if action in ["move_left", "move_right"] else 20
	var w: float = maxf(52.0, _width(t, px) + 22.0)
	var h: float = 40.0 if action in ["move_left", "move_right"] else 44.0
	var at: Vector2 = _cap_at.get(action, CAP_AT.get(action, HUB)) as Vector2
	return Rect2(at - Vector2(w * 0.5, h * 0.5), Vector2(w, h))


func action_at(p: Vector2) -> String:
	## Prefer left/right arrow hit first (wide curved shafts), then caps.
	for a in ["move_left", "move_right"]:
		if _arrow_hit(a, p):
			return a
	for a in CAP_AT:
		if a in ["move_left", "move_right"]:
			continue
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


## Play the preview animation for a rebinding / hover demo. Safe to call often.
func demo(action: String) -> void:
	if JuiceUi.reduce_motion_enabled(self):
		_flash_arrow(action)
		return
	match action:
		"move_left":
			_tween_rot(_rot - TAU / 6.0, DEMO_MOVE_S, action)
			_flash_arrow(action)
		"move_right":
			_tween_rot(_rot + TAU / 6.0, DEMO_MOVE_S, action)
			_flash_arrow(action)
		"spin":
			## One full lap + settle, cubic in-out — same family as combat spin feel.
			_tween_rot(_rot + TAU + TAU / 6.0, DEMO_SPIN_S, action)
		"undo":
			_tween_rot(_rot - TAU / 12.0, 0.28, action)
		"redo":
			_tween_rot(_rot + TAU / 12.0, 0.28, action)


func _flash_arrow(action: String) -> void:
	if action in _arrow_pulse:
		_arrow_pulse[action] = 1.0


func _tween_rot(to: float, secs: float, action: String) -> void:
	if _demo_tw != null and is_instance_valid(_demo_tw):
		_demo_tw.kill()
	_demo_action = action
	_demo_tw = create_tween()
	_demo_tw.set_trans(Tween.TRANS_CUBIC)
	_demo_tw.set_ease(Tween.EASE_IN_OUT)
	_demo_tw.tween_property(self, "_rot", to, secs)
	_demo_tw.finished.connect(func() -> void:
		_demo_action = ""
		queue_redraw()
	)


func _cap_text(action: String) -> String:
	if action == listening:
		return "?"
	var k: String = BINDS.key(action)
	## Curved rotate arrows always show the bound letter/word (defaults A / D).
	## Never paint bare "<" / ">" — those were the Dec 24 audit screen 15 mislabel.
	match k:
		"LEFT":
			return "A"
		"RIGHT":
			return "D"
		"SPACE":
			return "Sp"
	## Short letter / word for the pill on the arrow (A / D when rebound).
	var shown: String = BINDS.label(k)
	if shown.length() > 3:
		return k.substr(0, mini(2, k.length()))
	return shown


func _width(text: String, px: int) -> float:
	return GameFonts.body_semi().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw() -> void:
	## Soft parchment well behind the wheel.
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color("e8d9b8"))
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color("7a4e2b"), false, 3.0)
	_draw_wheel()
	_draw_arrow("move_left", -1)
	_draw_arrow("move_right", 1)
	## Caps: spin in hub, undo/redo under the rim. Left/right keycaps ride the arrows.
	_draw_cap("spin")
	_draw_cap("undo")
	_draw_cap("redo")
	_draw_cap("move_left")
	_draw_cap("move_right")


func _draw_wheel() -> void:
	draw_circle(HUB, RIM + 8.0, INK)
	draw_circle(HUB, RIM + 4.0, Color("d9a05a"))
	for i in 6:
		var from: float = _rot - PI / 2.0 - PI / 6.0 + float(i) * TAU / 6.0
		var pts := PackedVector2Array([HUB])
		for j in 13:
			pts.append(HUB + Vector2.RIGHT.rotated(from + float(j) / 12.0 * TAU / 6.0) * RIM)
		draw_colored_polygon(pts, WOODS[i % 2])
		draw_line(HUB, pts[1], INK, 3.0)
	draw_circle(HUB, 48.0, INK)
	draw_circle(HUB, 43.0, Color("5a3a24"))
	## Gold pointer at the top (fixed — wheel turns under it).
	draw_colored_polygon(PackedVector2Array([
		HUB + Vector2(-14, -RIM - 16),
		HUB + Vector2(14, -RIM - 16),
		HUB + Vector2(0, -RIM + 12),
	]), GOLD)


## Upward curved arrow flanking the wheel — same span math as combat move_arrow.
func _arrow_pts(pointing: int) -> PackedVector2Array:
	var a0: float = PI * 0.5 - float(pointing) * ARROW_START_OFF
	var sweep: float = -float(pointing) * ARROW_SWEEP
	var rad: float = RIM + ARROW_PAD
	var pts := PackedVector2Array()
	for i in 24:
		var t: float = float(i) / 23.0
		pts.append(HUB + Vector2.from_angle(a0 + sweep * t) * rad)
	return pts


func _arrow_hit(action: String, p: Vector2) -> bool:
	var pointing: int = -1 if action == "move_left" else 1
	var pts: PackedVector2Array = _arrow_pts(pointing)
	var best: float = 1.0e9
	for i in pts.size() - 1:
		best = minf(best, _dist_seg(p, pts[i], pts[i + 1]))
	if cap_rect(action).has_point(p):
		return true
	return best <= ARROW_BODY * 0.65


func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var den: float = ab.length_squared()
	if den < 0.001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / den, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _draw_arrow(action: String, pointing: int) -> void:
	var pts: PackedVector2Array = _arrow_pts(pointing)
	var hot: bool = action == _hover or action == listening or action == _demo_action
	var pulse: float = float(_arrow_pulse.get(action, 0.0))
	var breath: float = 0.88 + 0.12 * sin(_breath_t * (TAU / 1.8))
	if JuiceUi.reduce_motion_enabled(self):
		breath = 1.0
	var face := Color("d9c79c")
	var ink_edge := INK
	var trim := Color("b08a3c")
	if hot or pulse > 0.05:
		face = GOLD.lerp(face, 0.25 - 0.15 * pulse)
		trim = GOLD
		breath = 1.0
	## Shaft bands (simplified move_arrow look).
	draw_polyline(pts, Color(ink_edge, breath), ARROW_BODY + 4.0, true)
	draw_polyline(pts, Color(Color("7a5232"), breath), ARROW_BODY, true)
	draw_polyline(pts, Color(face, breath), ARROW_BODY - 8.0, true)
	draw_polyline(pts, Color(trim, breath * 0.9), 3.0, true)
	## Arrow head at the upper tip.
	var tip: Vector2 = pts[pts.size() - 1]
	var prev: Vector2 = pts[pts.size() - 2]
	var dir: Vector2 = (tip - prev).normalized()
	var across := Vector2(-dir.y, dir.x)
	var head_ink := PackedVector2Array([tip + dir * 18.0, tip - dir * 3.0 + across * 14.0, tip - dir * 3.0 - across * 14.0])
	var head_face := PackedVector2Array([tip + dir * 13.0, tip - dir * 1.0 + across * 9.0, tip - dir * 1.0 - across * 9.0])
	draw_colored_polygon(head_ink, ink_edge)
	draw_colored_polygon(head_face, Color(face, breath))
	## Keycap rides the real curve midpoint.
	_cap_at[action] = pts[int(pts.size() * 0.45)]


func _draw_cap(action: String) -> void:
	var r := cap_rect(action)
	var hot: bool = action == _hover or action == listening or action == _demo_action
	var face: Color = GOLD if hot else CAP
	if action == listening and not JuiceUi.reduce_motion_enabled(self):
		face = GOLD.lerp(CAP, 0.5 + 0.5 * sin(_clock * 8.0))
	## Keycap pill (Nunito via GameFonts) — matches in-fight key tags.
	draw_rect(Rect2(r.position + Vector2(-3, -3), r.size + Vector2(6, 10)), INK)
	draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color("a98a5c"))
	draw_rect(r, face)
	var t := _cap_text(action)
	var px: int = 18 if action in ["move_left", "move_right"] else 20
	var f: Font = GameFonts.body_semi()
	draw_string(f, Vector2(r.get_center().x - _width(t, px) * 0.5, r.get_center().y + 7.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
