extends SceneTree
## Touch: the first tap on an item reads it, the second tap uses it. A mouse click still
## uses at once. A tap on a seat of the wheel shows that monster.
## Run: godot --headless --path . --script res://scripts/dev/touch_tap_selftest.gd
## Expect TOUCH_TAP_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("TOUCH_TAP_FAIL")
		quit(1)
		return
	main = lib.main
	await _finger_reads_then_uses()
	await _mouse_uses_at_once()
	await _finger_reads_a_monster()
	lib.summary("TOUCH_TAP", 3)
	quit(1 if not lib.fails.is_empty() else 0)


func _card_centre(card_id: String) -> Vector2:
	var uid: int = lib.uid_of(card_id)
	for c in main._hotbar_all_cards():
		if c != null and is_instance_valid(c) and main._control_uid(c) == uid:
			return (c as Control).get_global_rect().get_center()
	return Vector2(-1, -1)


## A windowless run has a tiny pretend window, so a point on the game's canvas has to be
## converted to that window before it is sent in as a press.
func _to_window(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


## A finger tap. Godot turns a touch into a mouse press marked as emulated; the test sends
## that press directly, which is exactly what the game code sees on a touch screen.
func _tap(at: Vector2) -> void:
	await _press(at, InputEvent.DEVICE_ID_EMULATION)


func _click(at: Vector2) -> void:
	await _press(at, 0)


func _press(at: Vector2, device: int) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.device = device
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = _to_window(at)
		ev.global_position = ev.position
		ev.pressed = down
		Input.parse_input_event(ev)
		for i in 3:
			await process_frame


func _finger_reads_then_uses() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["shield", "helmet"])
	lib.set_face(30, 1)
	for i in 10:
		await process_frame
	var at: Vector2 = _card_centre("shield")
	if at.x < 0:
		lib.fail("finger", "could not find the Shield card on screen")
		return
	var blk0: int = int(main.blk)
	await _tap(at)
	await lib.settle()
	if lib.uid_of("shield") < 0:
		lib.fail("finger", "the first tap used the item")
		return
	if int(main._touch_armed_uid) != lib.uid_of("shield"):
		lib.fail("finger", "the first tap did not mark the item as read")
	if main.fly_tip == null or not main.fly_tip.visible:
		lib.fail("finger", "the first tap did not show the item's inspect plate")
	await _tap(_card_centre("shield"))
	await lib.settle()
	if lib.uid_of("shield") >= 0:
		lib.fail("finger", "the second tap did not use the item")
	if int(main.blk) <= blk0:
		lib.fail("finger", "Block did not go up after the second tap")
	if lib.uid_of("helmet") < 0:
		lib.fail("finger", "an item nobody tapped was used")


func _mouse_uses_at_once() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["shield", "helmet"])
	lib.set_face(30, 1)
	for i in 10:
		await process_frame
	await _click(_card_centre("shield"))
	await lib.settle()
	if lib.uid_of("shield") >= 0:
		lib.fail("mouse", "a mouse click did not use the item at once")


func _finger_reads_a_monster() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["shield"])
	for i in 10:
		await process_frame
	var w: Control = main.wheel_view
	var seat: int = lib.seat_of("ogre")
	var at := Vector2(-1, -1)
	## Find a point on the ogre's seat by scanning the wheel.
	for y in range(20, int(w.size.y), 20):
		for x in range(20, int(w.size.x), 20):
			if int(w.slice_at(Vector2(x, y))) == seat:
				at = w.get_global_transform() * Vector2(x, y)
				break
		if at.x >= 0:
			break
	if at.x < 0:
		lib.fail("monster", "could not find the Ogre's seat on the wheel")
		return
	w.hover_index = -1
	await _tap(at)
	if int(w.hover_index) != seat:
		lib.fail("monster", "a tap on a seat did not show that monster")
