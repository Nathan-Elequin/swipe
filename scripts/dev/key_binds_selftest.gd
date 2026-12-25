extends SceneTree
## Changing the fight keys: the rules of the map, the fight answering to the new key, and
## the Keys page in Settings (pick a row, press a key, put the keys back).
## Run: godot --headless --path . --script res://scripts/dev/key_binds_selftest.gd
## Expect KEY_BINDS_OK.

const B := preload("res://scripts/keys/key_binds.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")

var failed := false


class FakeAudio extends RefCounted:
	var fight_keys: Dictionary = {}
	var saves: int = 0

	func set_fight_keys(map: Dictionary) -> void:
		fight_keys = B.clean(map)
		B.use(fight_keys)
		saves += 1


func _initialize() -> void:
	## --- The map. ---
	B.use({})
	_check("defaults: Space, arrows, Z, Y", B.key("spin") == "SPACE" and B.key("move_left") == "LEFT" and B.key("move_right") == "RIGHT" and B.key("undo") == "Z" and B.key("redo") == "Y")
	_check("an empty save is the defaults", B.clean({}) == B.DEFAULTS and B.is_default())
	_check("a broken save is the defaults", B.clean("nonsense") == B.DEFAULTS and B.clean(null) == B.DEFAULTS)
	_check("digits stay with the items", not B.allowed("1") and not B.allowed("9"))
	_check("Tab, Enter and Esc keep their jobs", not B.allowed("TAB") and not B.allowed("ENTER") and not B.allowed("ESC"))
	_check("letters and arrows are allowed", B.allowed("Q") and B.allowed("UP") and B.allowed("SPACE"))
	var m: Dictionary = B.with_key(B.DEFAULTS, "spin", "S")
	_check("Spin moves to S", m.spin == "S" and m.undo == "Z")
	m = B.with_key(m, "undo", "S")
	_check("taking a used key swaps the two", m.undo == "S" and m.spin == "Z")
	_check("a save with a clash is made whole", _no_clash(B.clean({"spin": "Q", "undo": "Q"})))
	_check("lower case in a save still works", B.clean({"spin": "q"}).spin == "Q")
	_check("an odd key in a save is ignored", B.clean({"spin": "7"}).spin == "SPACE")
	B.use({"move_left": "A", "move_right": "D"})
	_check("action_of reads the new keys", B.action_of("A") == "move_left" and B.action_of("D") == "move_right" and B.action_of("LEFT") == "")
	_check("names read plainly", B.label("SPACE") != "SPACE" and B.label("Q") == "Q")
	B.use({})

	## --- The Keys page. ---
	var audio := FakeAudio.new()
	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(audio, true)
	await process_frame
	_check("the main page has a Key Bindings row", panel._btn_keys != null and (panel._btn_keys.visible or not PANEL.has_keys()))
	_check("Key Bindings label", panel._btn_keys == null or str(panel._btn_keys.text).find("Key Bindings") >= 0 or not PANEL.has_keys())
	panel.show_page("keys")
	_check("the Keys page shows five keys and a reset", panel._key_rows.size() == 5 and panel._key_rows.values().all(func(b) -> bool: return b.visible) and panel._btn_keys_reset.visible)
	_check("reset says Reset to Defaults", str(panel._btn_keys_reset.text).find("Reset to Defaults") >= 0)
	_check("the Keys page is a sub page with Back", panel.is_subpage() and panel._btn_back.visible)
	_check("Option C drawer holds the rows", panel._keys_drawer != null and panel._key_rows.spin.get_parent() == panel._keys_drawer)
	_check("live wheel preview is up", panel._key_wheel != null and panel._key_wheel.visible)
	_check("rows name the key", str(panel._key_rows.spin.text).find(B.label("SPACE")) >= 0)
	_check("spin action reads Spin / End Combat", B.action_label("spin").find("Spin / End Combat") >= 0)
	panel._key_rows.spin.pressed.emit()
	_check("pressing a row waits for a key", panel.listening() == "spin" and B.listening)
	_press(KEY_1)
	_check("a digit is refused and it keeps waiting", panel.listening() == "spin" and B.key("spin") == "SPACE")
	_press(KEY_S)
	_check("S becomes Spin / End Combat", B.key("spin") == "S" and panel.listening() == "" and not B.listening and audio.fight_keys.spin == "S")
	_check("the row shows the new key", str(panel._key_rows.spin.text).find("S") >= 0)
	panel._key_rows.undo.pressed.emit()
	_press(KEY_ESCAPE)
	_check("Esc keeps the old key", B.key("undo") == "Z" and panel.listening() == "")
	panel._key_rows.undo.pressed.emit()
	panel.show_page("main")
	_check("leaving the page stops waiting", panel.listening() == "" and not B.listening)
	panel.show_page("keys")
	panel._btn_keys_reset.pressed.emit()
	_check("reset puts every key back", B.is_default() and audio.fight_keys == B.DEFAULTS)
	panel.queue_free()
	B.use({})
	print("KEY_BINDS_FAIL" if failed else "KEY_BINDS_OK")
	quit(1 if failed else 0)


func _press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	root.push_input(ev)


func _no_clash(m: Dictionary) -> bool:
	var seen := {}
	for a in B.ACTIONS:
		if seen.has(m[a]):
			return false
		seen[m[a]] = true
	return true


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
