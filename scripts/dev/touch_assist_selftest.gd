extends SceneTree
## Phones and tablets: a tap that just misses a small button presses it (and never a big
## one), a held finger reads as Shift, and a tap pins the hover where it landed.
## Run: godot --headless --path . --script res://scripts/dev/touch_assist_selftest.gd
## Expect TOUCH_ASSIST_OK.

const T := preload("res://scripts/ui/touch_assist.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")

var failed := false
var pressed: Array = []


func _initialize() -> void:
	var ui := Control.new()
	ui.size = Vector2(1680, 1040)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ui)
	var small := _button(ui, "small", Vector2(400, 300), Vector2(40, 40))
	var big := _button(ui, "big", Vector2(800, 300), Vector2(240, 90))
	var t := T.new()
	root.add_child(t)
	await process_frame
	await process_frame

	var found := [{"node": small}, {"node": big}]
	_check("a tap 10 px beside a small button is that button", T.pick_near(Vector2(450, 320), found) == small)
	_check("30 px away is nothing", T.pick_near(Vector2(470, 320), found) == null)
	_check("inside the button is left to the button itself", T.pick_near(Vector2(420, 320), found) == null)
	_check("a big button is never stretched", T.pick_near(Vector2(1050, 340), found) == null)

	## A real finger tap beside the small button presses it.
	await _finger(Vector2(450, 320), true)
	await _finger(Vector2(450, 320), false)
	await process_frame
	await process_frame
	_check("a near miss presses the small button once", pressed == ["small"])

	## A tap on open ground pins the hover there.
	pressed.clear()
	await _finger(Vector2(1200, 800), true)
	await process_frame
	_check("the hover stays where the finger landed", POINTER.at.distance_to(Vector2(1200, 800)) < 1.0)
	_check("a short tap is not a hold", not T.holding)
	await create_timer(0.6).timeout
	_check("a held finger reads as Shift", T.holding)
	await _finger(Vector2(1200, 800), false)
	_check("letting go ends it", not T.holding)
	_check("open ground pressed nothing", pressed.is_empty())
	POINTER.at = POINTER.NONE
	t.queue_free()
	ui.queue_free()
	print("TOUCH_ASSIST_FAIL" if failed else "TOUCH_ASSIST_OK")
	quit(1 if failed else 0)


func _button(host: Control, id: String, at: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.position = at
	b.size = sz
	b.pressed.connect(func() -> void: pressed.append(id))
	host.add_child(b)
	return b


func _finger(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	ev.position = at
	ev.global_position = at
	ev.pressed = down
	root.push_input(ev, true)
	await process_frame


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
