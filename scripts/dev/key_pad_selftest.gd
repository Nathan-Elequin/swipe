extends SceneTree
## Controller play: the pad's buttons become the keys keyboard play knows, the stick steps
## to the nearest thing that way, and the pad's own event never reaches a screen as well.
## Run: godot --headless --path . --script res://scripts/dev/key_pad_selftest.gd
## Expect KEY_PAD_OK.

const PAD := preload("res://scripts/keys/key_pad.gd")

var failed := false


class Ear extends Node:
	var heard: Array = []
	var keys: Array = []

	func _input(event: InputEvent) -> void:
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			heard.append("pad")
		elif event is InputEventKey and event.pressed:
			keys.append(event.keycode)


func _initialize() -> void:
	## --- Nearest thing in a direction. ---
	var pts := [Vector2(100, 100), Vector2(200, 100), Vector2(300, 100), Vector2(200, 220), Vector2(120, 400)]
	_check("right from the first goes to the next one along", PAD.nearest(pts[0], Vector2.RIGHT, pts) == 1)
	_check("right again goes on", PAD.nearest(pts[1], Vector2.RIGHT, pts) == 2)
	_check("nothing further right", PAD.nearest(pts[2], Vector2.RIGHT, pts) == -1)
	_check("down picks the one below, not the far corner", PAD.nearest(pts[1], Vector2.DOWN, pts) == 3)
	_check("left from below the row goes back up the row only if nothing else", PAD.nearest(pts[3], Vector2.LEFT, pts) == -1 or PAD.nearest(pts[3], Vector2.LEFT, pts) == 0)
	_check("no starting point starts at the first", PAD.nearest(Vector2.INF, Vector2.RIGHT, pts) == 0)
	_check("an empty screen has nothing", PAD.nearest(Vector2.ZERO, Vector2.RIGHT, []) == -1)

	## --- Buttons become keys. ---
	var ear := Ear.new()
	root.add_child(ear)
	var pad = PAD.new()
	root.add_child(pad)
	await process_frame
	_check("the pad's actions are in the InputMap", InputMap.has_action("pad_press") and InputMap.has_action("pad_left") and InputMap.has_action("pad_redo"))
	for pair in [[JOY_BUTTON_A, "Enter"], [JOY_BUTTON_B, "Escape"], [JOY_BUTTON_X, "Space"], [JOY_BUTTON_Y, "Tab"], [JOY_BUTTON_LEFT_SHOULDER, "Left"], [JOY_BUTTON_RIGHT_SHOULDER, "Right"], [JOY_BUTTON_BACK, "Z"], [JOY_BUTTON_START, "Escape"]]:
		pad.sent.clear()
		await _button(pair[0], true)
		await _button(pair[0], false)
		_check("pad button %d sends %s once" % [pair[0], pair[1]], pad.sent == [pair[1]])
	pad.sent.clear()
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_check("a squeezed right trigger sends Y once", pad.sent == ["Y"])
	_check("no screen hears the pad itself", ear.heard.is_empty())
	_check("screens hear the keys instead", ear.keys.has(KEY_ENTER) and ear.keys.has(KEY_TAB) and ear.keys.has(KEY_Y))

	## --- With no keyboard play to steer, a step is an arrow key. ---
	pad.sent.clear()
	pad.step(Vector2.LEFT)
	pad.step(Vector2.DOWN)
	_check("bare steps send arrows", pad.sent == ["Left", "Down"])
	pad.queue_free()
	ear.queue_free()
	print("KEY_PAD_FAIL" if failed else "KEY_PAD_OK")
	quit(1 if failed else 0)


func _button(b: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await process_frame


func _axis(axis: JoyAxis, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = v
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await process_frame


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
