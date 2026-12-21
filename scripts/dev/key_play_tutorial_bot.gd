extends "res://scripts/dev/key_play_bot.gd"
## Plays the whole tutorial by key presses, doing only what the line on screen asks, and
## lists any line it cannot get past. Optional picture folder (needs a window):
##   godot --path . --script res://scripts/dev/key_play_tutorial_bot.gd -- <folder>
## Prints KEY_TUTORIAL_OK when the tutorial is over.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0] if a.size() > 0 else ""
	seed(7)
	change_scene_to_file("res://scenes/main.tscn")
	for i in 600:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.key_play != null:
			break
	if main.playtest_telemetry != null:
		main.playtest_telemetry._enabled = false
	await _wait(60)
	## Past the welcome note first, by its own Skip button.
	for i in 20:
		var skip: Array = _labels().filter(func(t): return _name_of(t).to_lower().contains("skip"))
		if skip.is_empty():
			break
		await _press_label(skip[0])
		await _wait(60)
	for t in _labels():
		print("TITLE ", t.key, " ", _name_of(t))
	main._start_tutorial()
	await _wait(60)
	var last := ""
	var tries := 0
	var t0 := Time.get_ticks_msec()
	while main.in_tutorial and Time.get_ticks_msec() - t0 < 900000:
		Engine.max_fps = 0
		var tut = main.tut
		var now := "%s.%d %s" % [tut.beat_id, tut.line_n, tut.wait]
		if now != last:
			last = now
			tries = 0
			print("LINE ", now, " | ", main.tut._hint.text)
		if not tut.visible or not tut.armed():
			await _wait(5)
			continue
		tries += 1
		if tries > 40:
			print("KEY_TUTORIAL_STUCK ", now, " phase=", main.phase, " q=", main.key_play.fight.question(), " reading=", main.key_play.reading())
			_dump()
			await _shot("tut_stuck")
			quit(1)
			return
		await _do(str(tut.wait), tries)
		await _wait(12)
	print("KEY_TUTORIAL_OK" if not main.in_tutorial else "KEY_TUTORIAL_SLOW " + last)
	quit(1 if main.in_tutorial else 0)


func _press_label(t: Dictionary) -> void:
	await key(KEY_SEMICOLON)
	await _wait(22)
	await key((KEY_0 + int(t.key)) if str(t.key).is_valid_int() else str(t.key).unicode_at(0))


func _wait_typing_done(max_frames: int = 480) -> void:
	## Shots used to fire mid-typewriter, so Nib looked "cut off" with empty parchment below.
	## Long Move lines needed more than 240 frames when the typewriter counted BBCode tags.
	for i in max_frames:
		if main == null or main.tut == null:
			return
		if not main.tut.has_method("is_typing") or not bool(main.tut.is_typing()):
			return
		await process_frame
	## Still typing after the budget: snap to the finished line so the shot is readable.
	if main != null and main.tut != null and main.tut.has_method("_finish_type") and bool(main.tut.is_typing()):
		main.tut._finish_type()


func _layout_warn(tag: String) -> void:
	## Soft check: gold rings intersecting Nib's text area, or unfinished typewriter text.
	if main == null or main.tut == null:
		return
	var talk: Control = main.tut.get("_talk") as Control
	var body: Control = main.tut.get("_body") as Control
	if talk == null or not talk.visible:
		return
	var tr: Rect2 = talk.get_global_rect()
	var spots: Array = main.tut.get("_spots") if main.tut.get("_spots") != null else []
	for s in spots:
		if s is Rect2 and (s as Rect2).intersects(tr):
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " highlight overlaps Nib talk")
			break
	if body != null and body.has_method("get_content_height"):
		## visible_characters still typing → incomplete line in the shot.
		if main.tut.has_method("is_typing") and bool(main.tut.is_typing()):
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " Nib still typing")


func _shot_verify_beats() -> bool:
	## Continue-only beats Nathan still wants on disk (B11 deck draw, B23 hover ask).
	var id: String = str(main.tut.beat_id)
	return id == "B11" or id == "B11a" or id == "B11aa" or id == "B23"


func _do(w: String, tries: int) -> void:
	if w != "continue" and w != "":
		await _wait(40)
		await _wait_typing_done()
		print("  HINT ", w, " -> ", main.tut._hint.text)
		if not w.begins_with("hover"):
			var shot_tag := "tut_%s_%d_%s" % [main.tut.beat_id, main.tut.line_n, w.replace(":", "_")]
			_layout_warn(shot_tag)
			await _shot(shot_tag)
	elif w == "continue" and _shot_verify_beats():
		## Default continue waits skip shots; B11 / B23 never landed in after2.
		await _wait(40)
		await _wait_typing_done()
		var cont_tag := "tut_%s_%d_continue" % [main.tut.beat_id, main.tut.line_n]
		_layout_warn(cont_tag)
		await _shot(cont_tag)
	if w.begins_with("hover"):
		await _wait(20)
		await _wait_typing_done()
		var ask_tag := "tut_%s_%d_ask" % [main.tut.beat_id, main.tut.line_n]
		_layout_warn(ask_tag)
		await _shot(ask_tag)
		var id: String = main.tut.beat_id
		await key(KEY_TAB)
		await _wait(40)
		await _wait_typing_done()
		var read_tag := "tut_%s_read" % id
		_layout_warn(read_tag)
		await _shot(read_tag)
		if main.key_play.reading() != "":
			await key(KEY_TAB)
		return
	if w.begins_with("item:"):
		## Soft-lock safety may re-grant Sai a frame late; wait for the card label.
		for _attempt in 12:
			for t in _labels():
				if str(t.tag) == "item" and _card_of(t.node) == w.substr(5):
					await item(t.key)
					return
			await _wait(5)
		print("KEY_TUTORIAL_LAYOUT_WARN missing item card for ", w)
		return
	if w.begins_with("draft:"):
		for t in _labels():
			if str(t.tag) == "pick" and "card_id" in t.node and str(t.node.card_id) == w.substr(6):
				await key(KEY_0 + int(t.key))
				return
		await key(KEY_1 if tries % 2 == 1 else KEY_2)
		return
	if w == "move":
		await key(KEY_RIGHT if tries % 2 == 1 else KEY_LEFT)
		return
	await _wait_typing_done()
	await key(KEY_SPACE)


func _card_of(n: Control) -> String:
	var uid: int = main._control_uid(n)
	for it in main.hotbar:
		if int(it.get("uid", -1)) == uid:
			return str(it.get("card_id", ""))
	return ""
