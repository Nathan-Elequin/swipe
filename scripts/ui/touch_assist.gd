extends Node
## Phones and tablets. A finger cannot hover, has no Shift key, and is wider than a mouse
## pointer. This node fills those gaps; a mouse never sets any of it off, because a finger
## arrives as mouse presses from the emulation device.
##
##   Tap to read: the "hover" stays where the last tap landed, so a tapped monster, a state
##   badge on the wheel or an item keeps showing its card (the same pin keyboard Tab uses,
##   scripts/keys/key_pointer.gd). Keyword notes beside the card show at once.
##   Press and hold: shows the exact numbers, the way holding Shift does. main.gd reads
##   `holding` next to its Shift check.
##   Near misses: a tap that lands on nothing, just beside a small button, presses it.
##   Small buttons get a wider target without moving anything on screen.

const SCAN := preload("res://scripts/keys/key_scan.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")

const HOLD_S := 0.45
## A finger that wanders further than this is dragging, not holding.
const HOLD_SLOP := 24.0
## How far outside a small button a tap still counts as that button.
const SNAP_PX := 22.0
## A button with a side shorter than this is small.
const SMALL_PX := 64.0

## True while a finger has been held still for a moment. Read as Shift.
static var holding: bool = false

var main
var _scan = SCAN.new()
var _down_at: Vector2 = Vector2.INF
var _down_for: float = 0.0
var _eat_release: bool = false
var _sending: bool = false
var _fast_keywords: bool = false


func _ready() -> void:
	name = "TouchAssist"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	holding = false


static func is_finger(event: InputEvent) -> bool:
	return event.device == InputEvent.DEVICE_ID_EMULATION


func _input(event: InputEvent) -> void:
	if _sending:
		return
	if event is InputEventMouseMotion:
		if is_finger(event):
			if _down_at.is_finite() and (event as InputEventMouseMotion).position.distance_to(_down_at) > HOLD_SLOP:
				_end_hold()
		elif POINTER.active() and _fast_keywords:
			## A real mouse is back: it hovers by itself.
			_mouse_back()
		return
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var mb := event as InputEventMouseButton
	if not is_finger(mb):
		if mb.pressed and _fast_keywords:
			_mouse_back()
		return
	if not mb.pressed:
		_end_hold()
		if _eat_release:
			_eat_release = false
			get_viewport().set_input_as_handled()
		return
	_down_at = mb.position
	_down_for = 0.0
	var near = near_miss(mb.position)
	if near != null:
		get_viewport().set_input_as_handled()
		_eat_release = true
		_end_hold()
		_click.call_deferred(near)
		return
	_quick_keywords()
	_pin.call_deferred(mb.position)


func _process(delta: float) -> void:
	if main != null and not is_instance_valid(main):
		queue_free()
		return
	if not _down_at.is_finite():
		return
	_down_for += delta
	if not holding and _down_for >= HOLD_S:
		holding = true


func _end_hold() -> void:
	_down_at = Vector2.INF
	_down_for = 0.0
	holding = false


## Keep the hover where the finger landed.
func _pin(at: Vector2) -> void:
	if not is_inside_tree():
		return
	POINTER.at = at
	_motion(at)


func _mouse_back() -> void:
	_fast_keywords = false
	POINTER.at = POINTER.NONE
	var tip = _fly_tip()
	if tip != null and not _keys_reading():
		tip.keyword_tips_delay = 0.8


## The finger is not resting on the card, so the keyword notes come at once.
func _quick_keywords() -> void:
	var tip = _fly_tip()
	if tip != null and "keyword_tips_delay" in tip:
		tip.keyword_tips_delay = 0.0
		_fast_keywords = true


func _fly_tip():
	if main == null or not is_instance_valid(main) or not ("fly_tip" in main):
		return null
	return main.fly_tip


func _keys_reading() -> bool:
	return main != null and is_instance_valid(main) and "key_play" in main and main.key_play != null and main.key_play.reading() != ""


## The small button a tap at `p` just missed, or null. Only when the tap itself lands on
## nothing that listens (or on a whole-screen backdrop), so a tap on the wheel or the hand
## is never taken.
func near_miss(p: Vector2):
	if not is_inside_tree():
		return null
	var screen: Rect2 = get_viewport().get_visible_rect()
	var found: Array = _scan.run(get_tree().root, screen, self)
	var top: Control = _scan.top_at(p)
	if top != null and SCAN.rect_of(top).get_area() < screen.get_area() * SCAN.BACKDROP:
		return null
	return pick_near(p, found)


## Of the clickable things in `found` ({node, at}), the small button nearest to `p` within
## SNAP_PX of its edge, or null.
static func pick_near(p: Vector2, found: Array):
	var best = null
	var best_d := INF
	for t in found:
		var c = t.node
		if not (c is BaseButton) or not is_instance_valid(c):
			continue
		var r: Rect2 = SCAN.rect_of(c)
		if minf(r.size.x, r.size.y) >= SMALL_PX or r.has_point(p):
			continue
		var d: float = (p - p.clamp(r.position, r.end)).length()
		if d <= SNAP_PX and d < best_d:
			best_d = d
			best = c
	return best


func _click(c: Control) -> void:
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return
	var at: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
	_motion(at)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		_send(ev)


func _motion(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	_send(ev)


func _send(ev: InputEvent) -> void:
	_sending = true
	get_viewport().push_input(ev, true)
	_sending = false
