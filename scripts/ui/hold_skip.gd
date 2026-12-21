extends Control
## "Hold to skip" for story scenes: a small ring that fills while the player holds
## Space, Enter, the mouse button or a finger, then skips the whole scene. A quick tap
## still does what it always did (advance a line or page); only a hold skips.
## The host calls arm() when its scene starts and disarm() when it ends, and listens
## to `completed`. Rules (when a hold counts) are in hold_progress() for the self-test.

signal completed

const COPY := preload("res://scripts/player_copy.gd")
## A tap is shorter than this: nothing shows.
const GRACE_S := 0.25
## Ring fill time once the grace is over.
const FILL_S := 0.9
const RING_R := 13.0
const RING_W := 4.0
const SIZE := Vector2(200.0, 34.0)
const INK := Color("efe0b6")
const TRACK := Color(0.94, 0.88, 0.71, 0.28)

var _armed: bool = false
## A press that began before the scene (the click that started it) must be let go first.
var _need_release: bool = true
var _held_s: float = 0.0
var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	_label = Label.new()
	_label.text = COPY.text("intro.hold_skip", "Hold to skip")
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", INK)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(0.0, 0.0)
	_label.size = Vector2(SIZE.x - RING_R * 2.0 - 14.0, SIZE.y)
	add_child(_label)
	## arm() may come before this node enters the tree; keep its answer.
	visible = _armed
	set_process(_armed)


func arm() -> void:
	_armed = true
	_need_release = true
	_held_s = 0.0
	visible = true
	modulate.a = 0.6
	set_process(true)
	queue_redraw()


func disarm() -> void:
	_armed = false
	_held_s = 0.0
	visible = false
	set_process(false)


func is_armed() -> bool:
	return _armed


## 0..1 ring fill for a hold of `held_s` seconds. Pure, for the self-test.
static func hold_progress(held_s: float) -> float:
	## Said outright: (0.25 + 0.9 - 0.25) / 0.9 comes out a hair under 1.
	if held_s >= GRACE_S + FILL_S:
		return 1.0
	return clampf((held_s - GRACE_S) / FILL_S, 0.0, 1.0)


static func held_now() -> bool:
	return Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) \
		or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _process(delta: float) -> void:
	if not _armed:
		return
	var held: bool = held_now()
	if _need_release:
		if held:
			return
		_need_release = false
	if held:
		_held_s += delta
	else:
		_held_s = 0.0
	var p: float = hold_progress(_held_s)
	modulate.a = 1.0 if p > 0.0 else 0.6
	queue_redraw()
	if p >= 1.0:
		disarm()
		completed.emit()


func _draw() -> void:
	var c := Vector2(SIZE.x - RING_R - 2.0, SIZE.y * 0.5)
	draw_arc(c, RING_R, 0.0, TAU, 32, TRACK, RING_W, true)
	var p: float = hold_progress(_held_s)
	if p > 0.0:
		draw_arc(c, RING_R, -PI * 0.5, -PI * 0.5 + TAU * p, 32, INK, RING_W, true)
