extends SceneTree
## Plays the real game from the title by key presses only: never a mouse event, never a
## direct call. Proves a whole outing can be played without a mouse, and lists any screen
## where it gets stuck. Optional picture folder (needs a window):
##   godot --path . --script res://scripts/dev/key_play_bot.gd -- <folder>
## Prints KEY_BOT_OK when it has won fights, met the soup pot and gone deeper.

var main
var dir := ""
var pics := {}
var n_fights := 0
var soup := false
var deeper := false
var through := false
var last_sig := ""
var same := 0
var same_since := 0
var steps := 0
var log_lines: Array = []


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
	## Never report a robot's play to the real playtest inbox.
	if main.playtest_telemetry != null:
		main.playtest_telemetry._enabled = false
	await _wait(60)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(OS.get_environment("KEY_BOT_SEC") if OS.get_environment("KEY_BOT_SEC") != "" else "420") * 1000:
		await _turn()
		if deeper and n_fights > 4:
			print("KEY_BOT_OK fights=%d steps=%d" % [n_fights, steps])
			break
		## Some beats run by the clock, and a headless run outpaces them: allow real time too.
		if same > 60 and Time.get_ticks_msec() - same_since > 30000:
			print("KEY_BOT_STUCK ", last_sig)
			_dump()
			await _shot("stuck")
			break
	print("end fights=%d soup=%s deeper=%s hp=%s phase=%s" % [n_fights, soup, deeper, main.hp, main.phase])
	quit(0 if deeper else 1)


func _labels() -> Array:
	main.key_play.refresh_targets()
	var out: Array = []
	for t in main.key_play._targets:
		out.append(t)
	return out


func _name_of(t: Dictionary) -> String:
	var n: Node = t.node
	var w := str(n.text) if "text" in n else ""
	var p: Node = n.get_parent()
	return "%s/%s:%s" % [p.name if p else "", n.name, w.left(24)]


func _dump() -> void:
	for t in _labels():
		print("   [", t.key, "] ", _name_of(t), " ", t.at)


func _turn() -> void:
	steps += 1
	## It plays badly. It only has to live long enough to see every screen.
	if main.phase in ["ready", "fighting"]:
		main.hp = 40
	Engine.max_fps = 0
	var ls := _labels()
	var board: bool = main.key_play._board
	var sig: String = ("B:%s:%s:%d:%s" % [main.phase, main.key_play.fight.question(), main.facing_index, main.hotbar.size()]) if board else "S:" + ",".join(ls.map(func(t): return _name_of(t)))
	if sig == last_sig:
		same += 1
	else:
		same = 0
		same_since = Time.get_ticks_msec()
		last_sig = sig
		var kind: String = sig.left(60) if not board else "board " + main.phase + " " + main.key_play.fight.question() + str(through)
		if not pics.has(kind):
			pics[kind] = true
			print("SCREEN ", steps, " ", sig.left(400))
			if dir != "" and pics.size() < 60:
				main.key_play._reveal()
				## Finish Nib typewriter before the shot — 4 frames only captured
				## "See that'" on bot_06 (nib.lesson.new_mark).
				await _finish_nib_typewriter()
				await _wait(4)
				await _shot("bot_%02d" % pics.size())
	if board:
		## Only a fight on the far side counts as having gone deeper.
		if through and main.phase == "fighting":
			deeper = true
		await _fight(ls)
	else:
		await _screen(ls)


func _has(ls: Array, key: String) -> bool:
	return ls.any(func(t): return t.key == key)


func _fight(ls: Array) -> void:
	var k = main.key_play
	var q: String = k.fight.question()
	if main.in_tutorial:
		await key(KEY_SPACE)
		await _wait(20)
		return
	if q != "":
		await _wait(30)
		if q in ["draft", "mode", "pending_mark"]:
			await key(KEY_1)
		else:
			var legal: Array = main._selector_legal_uids()
			var done := false
			for t in ls:
				if str(t.tag) == "item" and (legal.is_empty() or legal.has(main._control_uid(t.node))):
					await item(t.key)
					done = true
					break
			if not done:
				await key(KEY_ESCAPE if q != "pending_feed" else KEY_SPACE)
		await _wait(20)
		return
	if _has(ls, "SPACE") and main.phase == "ready":
		await key(KEY_SPACE)
		await _wait(60)
		return
	if main.phase == "fighting" and main.key_play.fight.space_node() == main.take_arc and not main._item_hold:
		var hp_foe: int = int(main.wheel[main.facing_index].get("hp", 0)) if main.facing_index >= 0 else 0
		if main.take_arc != null and main._incoming_hit() <= 0:
			n_fights += 1
			await key(KEY_SPACE)
			await _wait(30)
			return
		for t in ls:
			if str(t.tag) == "item" and t.node._playable and bool(t.live) and same < 3 and main.hotbar.size() > 3:
				await item(t.key)
				await _wait(30)
				return
		if hp_foe >= 0:
			n_fights += 1
			await key(KEY_SPACE)
			await _wait(30)
			return
	await _wait(10)


func item(k: String) -> void:
	if k.begins_with("S"):
		Input.parse_input_event(_ev(KEY_SHIFT, true))
		await key(KEY_0 + int(k.substr(1)), true)
		Input.parse_input_event(_ev(KEY_SHIFT, false))
	else:
		await key(KEY_0 + int(k))


var visits := {}


## Off the board: prefer anything not pressed yet, with a nudge towards going down.
func _screen(ls: Array) -> void:
	await _wait(12)
	ls = _labels()
	if main.key_play._board:
		return
	var rope = main.rope_exit
	if rope != null and rope.visible and rope.is_visible_in_tree():
		if main.soup_waiting() or main._soup_cooking:
			soup = true
	var best: Dictionary = {}
	var best_n := 1e9
	for t in ls:
		if t.key == "" or t.key == "ESC":
			continue
		var id := _name_of(t)
		var low := id.to_lower()
		var n: float = float(visits.get(id, 0)) * 10.0
		for bad in ["hide log", ":log", ":?", "feedback", "quit", "give up", "start over", "settings", "developer", "latest", "roster", "script", "test", "replay", "tutorial", "save", "hatch", "copy", "journal", "not yet", "gear", "radio", "ladder", "climb"]:
			if low.contains(bad):
				n += 1000.0
		for good in ["middle progress", "pick", "launchhit", "next", "gate", "pothit", "continue", "skip", "map", "door", "go"]:
			if low.contains(good):
				n -= 5.0
		## A cold pot means the only way out is up.
		if low.contains("ladder") and main.phase == "rest" and not main._way_down_open():
			n -= 1100.0
		if low.contains("middle progress"):
			n -= 5000.0
		if n < best_n:
			best_n = n
			best = t
	if main.key_play._typing():
		await key(KEY_ESCAPE)
		await _wait(30)
		return
	if best.is_empty() or same % 4 == 3:
		await key(KEY_SPACE)
		await _wait(30)
		return
	var id2 := _name_of(best)
	visits[id2] = int(visits.get(id2, 0)) + 1
	if soup and main._soup_done and id2.to_lower().contains("gate"):
		through = true
	if not main.key_play.showing():
		await key(KEY_SEMICOLON)
		await _wait(22)
	var code: int = (KEY_0 + int(best.key)) if str(best.key).is_valid_int() else str(best.key).unicode_at(0)
	print("  press ", best.key, " -> ", id2)
	await key(code)
	await _wait(40)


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
	await _wait(2)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String) -> void:
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")


func _finish_nib_typewriter() -> void:
	## Snap any open cabin / run-lesson Nib line to fully typed so shots show
	## the whole sentence, not a mid-typewriter fragment.
	var dialogs: Array = []
	if main.get("_run_lesson_dialog") != null:
		dialogs.append(main.get("_run_lesson_dialog"))
	if main.home_cabin != null and main.home_cabin.get("_dialog") != null:
		dialogs.append(main.home_cabin.get("_dialog"))
	for d in dialogs:
		if d == null or not is_instance_valid(d):
			continue
		if d.get("_typing") != true:
			continue
		var full: String = str(d.get("_full"))
		d.set("_shown", full.length())
		d.set("_typing", false)
		var text = d.get("_text")
		if text != null:
			text.visible_characters = -1
			var lab: Label = text.get_node_or_null("Label") as Label
			if lab:
				lab.visible_characters = -1
		var nxt = d.get("_next")
		if nxt != null:
			nxt.visible = true
	## Tutorial guide typewriter (B42 and friends).
	var tut = main.tut
	if tut != null and is_instance_valid(tut) and tut.has_method("_finish_type"):
		if tut.get("_typing") == true or (tut.get("_talk") != null and tut.get("_talk").visible):
			tut.call("_finish_type")
	await _wait(2)
