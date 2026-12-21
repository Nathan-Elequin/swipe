extends Node
## Play with a controller. Nothing here knows any screen: a button becomes the key that
## keyboard play already understands (scripts/keys/key_play.gd), and the d-pad or left stick
## moves the gold cursor to the nearest thing in that direction (the same cursor Tab uses).
##
##   d-pad / left stick   move the cursor (in a fight: over the items and buttons)
##   A                    press what the cursor is on (Enter). With no cursor in a fight: Spin
##   B                    back (Esc)
##   X                    Spin, then Take (Space)
##   Y                    read the wheel (Tab)
##   LB / RB              Move left / right
##   LT / Select          Undo        RT   Redo
##   Start                the pause menu (Esc)
##
## The bindings live in Godot's InputMap under the names in BUTTONS and STICK, added when
## the game starts, so a later Settings page can change them.
## It sits last under the root, so it hears a pad before any screen does, and swallows the
## pad's own event: screens that listen for ui_accept get the key instead, once.

const DEAD := 0.5
const FIRST_REPEAT := 0.38
const REPEAT := 0.14

## action -> [key, shift, joypad buttons...]
const BUTTONS := {
	"pad_press": [KEY_ENTER, false, JOY_BUTTON_A],
	"pad_back": [KEY_ESCAPE, false, JOY_BUTTON_B],
	"pad_spin": [KEY_SPACE, false, JOY_BUTTON_X],
	"pad_read": [KEY_TAB, false, JOY_BUTTON_Y],
	"pad_move_left": [KEY_LEFT, false, JOY_BUTTON_LEFT_SHOULDER],
	"pad_move_right": [KEY_RIGHT, false, JOY_BUTTON_RIGHT_SHOULDER],
	"pad_undo": [KEY_Z, false, JOY_BUTTON_BACK],
	"pad_menu": [KEY_ESCAPE, false, JOY_BUTTON_START],
}
## The triggers are axes on most pads.
const TRIGGERS := {"pad_undo_trigger": JOY_AXIS_TRIGGER_LEFT, "pad_redo": JOY_AXIS_TRIGGER_RIGHT}
const TRIGGER_KEYS := {"pad_undo_trigger": KEY_Z, "pad_redo": KEY_Y}
## action -> [d-pad button, stick axis, axis sign, arrow key]
const STICK := {
	"pad_left": [JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0, KEY_LEFT],
	"pad_right": [JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0, KEY_RIGHT],
	"pad_up": [JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0, KEY_UP],
	"pad_down": [JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0, KEY_DOWN],
}

## The keyboard play node (scripts/keys/key_play.gd). Null in a bare test.
var keys
## Every key this sends, for tests.
var sent: Array = []
var _dir: Vector2 = Vector2.ZERO
var _next_step: float = 0.0
var _triggers: Dictionary = {}


static func add_actions() -> void:
	for a in BUTTONS.keys():
		_action(a, DEAD)
		for b in (BUTTONS[a] as Array).slice(2):
			var ev := InputEventJoypadButton.new()
			ev.button_index = b
			InputMap.action_add_event(a, ev)
	for a in TRIGGERS.keys():
		_action(a, DEAD)
		var ev := InputEventJoypadMotion.new()
		ev.axis = TRIGGERS[a]
		ev.axis_value = 1.0
		InputMap.action_add_event(a, ev)
	for a in STICK.keys():
		_action(a, DEAD)
		var s: Array = STICK[a]
		var b := InputEventJoypadButton.new()
		b.button_index = s[0]
		InputMap.action_add_event(a, b)
		var m := InputEventJoypadMotion.new()
		m.axis = s[1]
		m.axis_value = s[2]
		InputMap.action_add_event(a, m)


static func _action(a: String, dead: float) -> void:
	if InputMap.has_action(a):
		InputMap.action_erase_events(a)
		InputMap.action_set_deadzone(a, dead)
	else:
		InputMap.add_action(a, dead)


func _ready() -> void:
	name = "KeyPad"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_actions()


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion:
		for a in TRIGGERS.keys():
			var held: bool = Input.get_action_strength(a) > DEAD
			if held and not bool(_triggers.get(a, false)):
				tap(TRIGGER_KEYS[a])
			_triggers[a] = held
		return
	if not event.pressed:
		return
	for a in BUTTONS.keys():
		if event.is_action_pressed(a):
			var b: Array = BUTTONS[a]
			tap(b[0], b[1])
			return


func _process(delta: float) -> void:
	if keys != null and not is_instance_valid(keys):
		queue_free()
		return
	var d := Input.get_vector("pad_left", "pad_right", "pad_up", "pad_down", DEAD)
	if d.length() < DEAD:
		_dir = Vector2.ZERO
		return
	## Snap to the strongest direction, so a stick held a little off true still steps.
	var snap := Vector2(signf(d.x), 0.0) if absf(d.x) >= absf(d.y) else Vector2(0.0, signf(d.y))
	if snap != _dir:
		_dir = snap
		_next_step = FIRST_REPEAT
		step(snap)
		return
	_next_step -= delta
	if _next_step <= 0.0:
		_next_step = REPEAT
		step(snap)


## One step of the cursor. While the wheel or the hand is open for reading, the arrows
## already step through it, so the pad sends an arrow.
func step(dir: Vector2) -> void:
	if keys != null and is_instance_valid(keys) and keys.reading() == "" and keys.has_method("pad_step"):
		if keys.pad_step(dir):
			sent.append("STEP")
			return
	for a in STICK.keys():
		var s: Array = STICK[a]
		if (dir.x != 0.0 and s[1] == JOY_AXIS_LEFT_X and signf(dir.x) == s[2]) or (dir.y != 0.0 and s[1] == JOY_AXIS_LEFT_Y and signf(dir.y) == s[2]):
			tap(s[3])
			return


## Press and let go of a key, as if typed.
func tap(code: Key, shift: bool = false) -> void:
	sent.append(OS.get_keycode_string(code))
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.shift_pressed = shift
		ev.pressed = down
		Input.parse_input_event(ev)


## Which of `points` is nearest in direction `dir` from `from`, or -1 when nothing is that
## way. With no starting point, the first one. Things straight ahead beat things off to
## the side.
static func nearest(from: Vector2, dir: Vector2, points: Array) -> int:
	if points.is_empty():
		return -1
	if not from.is_finite():
		return 0
	var best := -1
	var best_score := INF
	for i in points.size():
		var p: Vector2 = points[i]
		if not p.is_finite():
			continue
		var d: Vector2 = p - from
		var along: float = d.dot(dir)
		if along <= 6.0:
			continue
		var side: float = absf(d.cross(dir))
		if side > along * 2.5:
			continue
		var score: float = along + side * 2.0
		if score < best_score:
			best_score = score
			best = i
	return best
