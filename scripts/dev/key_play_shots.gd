extends SceneTree
## Plays by key presses only and saves pictures. Needs a window (not --headless).
## godot --path . --script res://scripts/dev/key_play_shots.gd -- <folder>
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var main
var dir := ""


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	lib = LIB.new()
	await _wait(60)
	var m = root.get_node_or_null("Main")
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	await _wait(120)
	print("phase ", main.phase, " hub ", main.playtest_hub.visible)
	await key(KEY_Q)
	dump()
	await shot("01_title")
	if main.playtest_hub != null: main.playtest_hub.visible = false
	main._playtest_boot = false
	await lib.stage(["golem", "wizard", "ogre", "dragon", "goblin", "vampire"], "golem", ["shield", "net", "throwing_knife", "crossbow", "healing_potion", "helmet", "dagger", "longbow"])
	Engine.time_scale = 1.0
	lib.set_face(30, 1)
	main.in_delve = true
	main.moves_left = 3
	main._refresh()
	await _wait(40)
	dump()
	await key(KEY_Q)
	await shot("02_fight_labels")
	Input.parse_input_event(_ev(KEY_SHIFT, true))
	await _wait(25)
	await shot("03_shift")
	Input.parse_input_event(_ev(KEY_SHIFT, false))
	await _wait(25)
	await key(KEY_TAB)
	await _wait(40)
	await shot("04_tab_item")
	await key(KEY_UP)
	await _wait(40)
	await shot("05_tab_monster")
	await key(KEY_ESCAPE)
	await _wait(10)
	print("esc opened settings ", main.settings_ui.visible)
	await key(KEY_Q)
	dump()
	await shot("06_settings")
	await key(KEY_ESCAPE)
	await _wait(20)
	for id in ["net", "crossbow"]:
		var i := 0
		for c in main.key_play.fight.seats():
			i += 1
			if c != null and main._control_uid(c) == lib.uid_of(id):
				break
		print("press ", id, " ", i)
		if i > 5:
			Input.parse_input_event(_ev(KEY_SHIFT, true))
		await key(KEY_0 + (i - 1) % 5 + 1, i > 5)
		Input.parse_input_event(_ev(KEY_SHIFT, false))
		await _wait(60)
		print("question ", main.key_play.fight.question())
		dump()
		await shot("07_" + id)
		await key(KEY_1)
		await _wait(90)
	print("left ", main.hotbar.size())
	quit()


func dump() -> void:
	main.key_play.refresh_targets()
	print("board=", main.key_play._board)
	for t in main.key_play._targets:
		print("  ", t.key, "  ", t.node.name, " ", t.node.text if "text" in t.node else "", " ", t.at)


func _ev(code: int, down: bool, sh := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.shift_pressed = sh
	return e


func key(code: int, sh := false) -> void:
	Input.parse_input_event(_ev(code, true, sh))
	await _wait(2)
	Input.parse_input_event(_ev(code, false, sh))
	await _wait(6)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")
