extends SceneTree
## A player who skipped the tutorial lands in the cabin. Once Nib's welcome is over and the
## goblin is in the rocking chair, the pause menu must offer "Replay tutorial" and
## "Short tutorial". This walks the real arrival instead of setting the cabin's state by hand.
## Run: godot --headless --path . --script res://scripts/dev/cabin_tutorial_rows_selftest.gd
## Expect CABIN_TUTORIAL_ROWS_OK.

var failed := false


func _init() -> void:
	_boot.call_deferred()


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main == null:
		_done()
		return
	for i in 30:
		await process_frame
	paused = false
	var cabin = main.home_cabin
	var menu = main.settings_ui
	cabin.tutorial_done = false
	cabin.tutorial_declined = true
	cabin.intro_seen = true
	main._open_home_cabin(false, "tutorial_skipped", [], [])
	## Click through Nib's welcome, then let the cabin settle.
	var settled := false
	for i in 2400:
		await process_frame
		if cabin._dialog != null and cabin._dialog.is_open():
			if i % 20 == 0:
				cabin._dialog.advance()
			continue
		if i > 300 and cabin.can_replay_tutorial():
			settled = true
			break
	_check("the settled cabin can offer the tutorial (state: '%s', busy: %s)" % [str(cabin._beat), str(cabin._busy())], settled)
	cabin._open_pause()
	for i in 10:
		await process_frame
	_check("the pause menu is open", menu.visible)
	_check("Replay tutorial is showing", menu._btn_tutorial != null and menu._btn_tutorial.is_visible_in_tree())
	_check("Short tutorial is showing", menu._btn_tutorial_short != null and menu._btn_tutorial_short.is_visible_in_tree())
	_check("How to play is not offered here (it belongs to a fight)", menu._btn_rules == null or not menu._btn_rules.is_visible_in_tree())
	_done()


func _done() -> void:
	print("CABIN_TUTORIAL_ROWS_FAIL" if failed else "CABIN_TUTORIAL_ROWS_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
