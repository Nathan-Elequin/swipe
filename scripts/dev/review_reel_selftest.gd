extends SceneTree
## F9 Review Reel selftest. Loads the real game, turns the reel on with F9, walks every
## stop (staging, then R), and leaves with Esc, with F9 and with the bar's Exit button.
## Fails on: a stop that does not stage, a script error while the reel is up, Space
## starting a Spin, the caption bar touching the hotbar or the Feedback button on a fight
## stop, a save file that differs after leaving, or shipped code that preloads anything
## under scripts/dev. Also: the bar's five buttons work by real mouse clicks and never
## take the keyboard, a key pressed while a stop is still being staged is honored, a
## stop that hangs cannot block the next key or Esc, and the editor's F9 "suspend the
## game" shortcut is taken out of the debugger's list (the freeze Nathan hit).
##
## Run with the save folder pointed somewhere else (see AGENTS.md "Save safety"):
##   godot --headless --path . --script res://scripts/dev/review_reel_selftest.gd
## Run bare, it still puts every save file back the way it found it before quitting.
## Expect: one "STOP <n> <id> OK" line per stop, then REVIEW_REEL_OK.

const OK_MARK := "REVIEW_REEL_OK"
const FAIL_MARK := "REVIEW_REEL_FAIL"
const MAIN_SCENE := "res://scenes/main.tscn"
const REEL := preload("res://scripts/dev/review_reel.gd")
const PLAYLIST := preload("res://scripts/dev/review_reel_playlist.gd")
const HOOK_FILE := "res://scripts/main.gd"
const FAST := 4.0
## Dev tooling that never ships; a preload of scripts/dev there cannot blank a build.
const SCAN_SKIP := ["res://scripts/dev", "res://tools", "res://addons", "res://.godot", "res://.git"]


class ErrLog extends Logger:
	var rows: Array = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		rows.append({"type": error_type, "where": "%s:%d %s" % [file, line, function], "what": rationale if rationale != "" else code})
		lock.unlock()

	func count() -> int:
		lock.lock()
		var n: int = rows.size()
		lock.unlock()
		return n

	## Script errors (null reference, bad call, ...) logged since row `from`.
	func script_errors(from: int) -> Array:
		var out: Array = []
		lock.lock()
		for i in range(from, rows.size()):
			if int(rows[i]["type"]) == Logger.ERROR_TYPE_SCRIPT:
				out.append("%s (%s)" % [str(rows[i]["what"]), str(rows[i]["where"])])
		lock.unlock()
		return out


var failed := false
var main: Node
var reel: Node
var errs: ErrLog
var _settled: Dictionary = {}
var _replays: Dictionary = {}
var _before: Dictionary = {}
var _restore_checks: int = 0
var _left_n: int = 0
var _spun: bool = false
var _slash_shown: bool = false


func _initialize() -> void:
	errs = ErrLog.new()
	OS.add_logger(errs)
	## Every save file as it is before the game is even loaded; put back at the very end.
	var keep: Dictionary = _read_saves()
	await _run()
	## Take the game down before the files go back, so nothing is left to write after.
	if current_scene != null:
		unload_current_scene()
	await process_frame
	await process_frame
	_write_saves(keep)
	OS.remove_logger(errs)
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	## The engine can crash while tearing down after the game scene was loaded (the known
	## late crash other selftests work around the same way). End here so success exits 0.
	OS.kill(OS.get_process_id())


func _run() -> void:
	_scan_preloads()
	_hook_contract()
	if not await _boot():
		_check("the game loads", false)
		return
	reel = root.get_node_or_null("ReviewReel")
	_check("the reel is attached to the game", reel != null)
	if reel == null:
		return
	reel.stop_settled.connect(func(i: int, ok: bool, err: String) -> void: _settled[i] = {"ok": ok, "err": err})
	reel.replay_finished.connect(func(i: int, err: String) -> void: _replays[i] = err)
	reel.saves_restored.connect(_on_saves_restored)
	reel.left.connect(func() -> void: _left_n += 1)
	_seed_saves()
	_before = _hash_saves()
	_check("there are save files to protect", _before.size() >= 3, "files=%d" % _before.size())

	## --- F9 turns it on ---
	var total: int = PLAYLIST.STOPS.size()
	_check("the playlist has 23 stops", total == 23, "n=%d" % total)
	_editor_suspend_guard()
	_check("off before F9", not reel.active and not reel.visible)
	_key(KEY_F9)
	_check("F9 turns the reel on", reel.active and reel.visible)
	_check("a save backup is on disk while the reel is up", FileAccess.file_exists(REEL.MANIFEST))
	await _wait_settled(0)
	_bar_checks()

	## --- every stop ---
	var dirty := 0
	for i in total:
		var stop: Dictionary = PLAYLIST.STOPS[i]
		var id := str(stop.get("id", "?"))
		var from: int = errs.count()
		if i > 0:
			_settled.erase(i)
			_replays.erase(i)
			if i == 1:
				await _space_does_not_spin()
			elif i % 2 == 0:
				_key(KEY_RIGHT)
			else:
				reel.goto_stop(i)
			await _wait_settled(i)
		var why := ""
		var res: Dictionary = _settled.get(i, {})
		if res.is_empty():
			why = "staging never finished"
		elif not bool(res.get("ok", false)):
			why = str(res.get("err", "did not stage"))
		elif int(reel.index) != i:
			why = "the reel is on stop %d" % (int(reel.index) + 1)
		if why == "":
			why = _staged_check(id)
		if why == "" and str(stop.get("scene", "")) != "biome_splash" and _splash_left_up():
			why = "the area splash of an earlier stop is still up, covering the screen and taking clicks"
		if why == "" and str(stop.get("scene", "")) == "fight":
			why = _hotbar_clear_check()
		if why == "":
			var look: Label = reel.get_node("Bar").find_child("Look", true, false) as Label
			if look.get_line_count() > 1:
				why = "the caption wraps to %d lines; shorten it" % look.get_line_count()
			elif reel.bar_rect().size.y > 80.0:
				why = "the caption bar is %d px tall" % int(reel.bar_rect().size.y)
		if why == "":
			why = await _replay_stop(i, stop)
		if why == "":
			why = _replayed_check(id)
		if why == "" and id == "rest_area_wall":
			why = await _rest_wall_soup(i)
		if why == "" and str(stop.get("scene", "")) == "fight":
			why = _hotbar_clear_check()
		var script_errs: Array = errs.script_errors(from)
		if why == "" and not script_errs.is_empty():
			why = "script error: " + str(script_errs[0])
		if why == "":
			print("STOP %d %s OK" % [i + 1, id])
		else:
			failed = true
			print("STOP %d %s FAIL %s" % [i + 1, id, why])
		for note in reel.stop_notes:
			print("  note ", note)
		var now: Dictionary = _hash_saves()
		if now != _before:
			dirty += 1
	print("  stops that had changed a save file by the time they were checked: %d of %d" % [dirty, total])

	## --- Left, T ---
	_settled.erase(total - 2)
	_key(KEY_LEFT)
	await _wait_settled(total - 2)
	_check("Left goes back one stop", int(reel.index) == total - 2 and bool(_settled.get(total - 2, {}).get("ok", false)))
	_key(KEY_T)
	await _frames(3)
	_check("T moves the bar to the top", bool(reel.bar_on_top) and reel.bar_rect().position.y <= 1.0)
	_key(KEY_T)
	await _frames(3)
	_check("T moves the bar back down", not bool(reel.bar_on_top) and absf(reel.bar_rect().end.y - _view().y) <= 1.0)
	_check("a stop that is not a fight leaves the game screen at full height", _game_full_height(), _game_height_text())

	## --- T on a fight stop: the game gets its full height back, then gives it up again ---
	_settled.erase(0)
	reel.goto_stop(0)
	await _wait_settled(0)
	await _frames(6)
	var lifted_y: float = main.hotbar_panel.get_global_rect().position.y
	_check("on a fight stop the bar at the bottom clears the hotbar", _hotbar_clear_check() == "", _hotbar_clear_check())
	_key(KEY_T)
	await _frames(6)
	_check("T on a fight stop gives the game screen its full height back", bool(reel.bar_on_top) and _game_full_height(), _game_height_text())
	_check("with the bar on top the hotbar is back where the game puts it", main.hotbar_panel.get_global_rect().position.y > lifted_y + 1.0,
		"y %s -> %s" % [lifted_y, main.hotbar_panel.get_global_rect().position.y])
	_key(KEY_T)
	await _frames(6)
	_check("T again clears the hotbar again", not bool(reel.bar_on_top) and _hotbar_clear_check() == "", _hotbar_clear_check())

	await _buttons_work(total)
	await _keys_during_staging(total)
	await _hung_stop_cannot_block(total)

	## --- Esc leaves; the save is as it was ---
	var from_leave: int = errs.count()
	_key(KEY_ESCAPE)
	_check("Esc turns the reel off", not reel.active and not reel.visible)
	_check("after Esc the game is back on the Title", await _wait_title())
	_check("after Esc the game screen is at full height", _game_full_height(), _game_height_text())
	_check("Esc put the save files back byte for byte", _restore_checks == 1)
	_check("the backup is gone after leaving", not FileAccess.file_exists(REEL.MANIFEST))
	_check("no script error while leaving", errs.script_errors(from_leave).is_empty(), str(errs.script_errors(from_leave)))

	## --- F9 again: on, then off ---
	if main != null:
		_settled.clear()
		_key(KEY_F9)
		_check("F9 turns the reel on again after a round trip", reel.active)
		await _wait_settled(0)
		_check("stop 1 stages again", bool(_settled.get(0, {}).get("ok", false)), str(_settled.get(0, {})))
		_key(KEY_F9)
		_check("F9 turns the reel off", not reel.active and not reel.visible)
		_check("after F9 the game is back on the Title", await _wait_title())
		_check("F9 put the save files back byte for byte", _restore_checks == 2)
	## --- the bar's Exit button leaves too, even from a stop that hangs ---
	if main != null:
		_settled.clear()
		_key(KEY_F9)
		_check("F9 turns the reel on a third time", reel.active)
		await _wait_settled(0)
		reel.stops.append({"id": "hang", "title": "Hang", "look": "A stop whose staging never finishes, to prove nothing can block the keys.",
			"scene": "cabin", "room": "loft", "after": [{"do": "wait", "sec": 3600.0}], "replay": []})
		reel.goto_stop(reel.stops.size() - 1)
		await _real_secs(0.5)
		_check("the hung stop is still staging", bool(reel._running) and not _settled.has(reel.stops.size() - 1))
		await _click(reel.bar_button("exit"))
		_check("the Exit button turns the reel off, hung stop or not", not reel.active and not reel.visible)
		_check("after Exit the game is back on the Title", await _wait_title())
		_check("Exit put the save files back byte for byte", _restore_checks == 3)
		_check("the backup is gone after Exit", not FileAccess.file_exists(REEL.MANIFEST))
	_check("left three times", _left_n == 3, "n=%d" % _left_n)


## --- the editor's F9 ---

## The Godot editor tells the running game about its "Suspend/Resume Embedded Project"
## shortcut (F9) with a debugger message; the game then connects root.window_input to the
## debugger's handler with the shortcuts bound as one Dictionary. No editor is attached in
## a selftest, so stand in for that handler with a callable of the same shape and check
## the reel takes the F9 suspend entry out of it, leaves Next Frame alone, leaves a
## rebound (not F9) shortcut alone, and leaves every other connection alone.
func _shortcut_key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _suspend_stand_in(heard: Array) -> Callable:
	return func(ev: InputEvent, settings: Dictionary) -> void:
		var sc = settings.get(REEL.EDITOR_SUSPEND_KEY, null)
		if ev is InputEventKey and ev.pressed and not ev.echo and sc is Shortcut and sc.matches_event(ev):
			heard.append("suspend")


func _editor_suspend_guard() -> void:
	var heard: Array = []
	var f9 := Shortcut.new()
	f9.events = [_shortcut_key(KEY_F9)]
	var f10 := Shortcut.new()
	f10.events = [_shortcut_key(KEY_F10)]
	var keys := {REEL.EDITOR_SUSPEND_KEY: f9, "editor/next_frame_embedded_project": f10}
	## The stand-in does what the engine's handler does: reads the bound Dictionary on
	## every key and "asks the editor to suspend" when the shortcut matches.
	var bound: Callable = _suspend_stand_in(heard).bind(keys)
	var other := func(_ev: InputEvent) -> void: pass
	root.window_input.connect(bound)
	root.window_input.connect(other)
	var press := InputEventKey.new()
	press.keycode = KEY_F9
	press.physical_keycode = KEY_F9
	press.pressed = true
	root.window_input.emit(press)
	_check("before the guard, F9 reaches the editor's suspend shortcut", heard == ["suspend"], str(heard))
	heard.clear()
	var hits_before: int = int(reel.embed_guard_hits)
	var found: int = int(reel._guard_editor_suspend())
	_check("the guard finds the editor's F9 suspend shortcut", found == 1 and int(reel.embed_guard_hits) == hits_before + 1, "found=%d" % found)
	_check("the suspend entry is gone from the debugger's list", not keys.has(REEL.EDITOR_SUSPEND_KEY))
	_check("Next Frame is left alone", keys.has("editor/next_frame_embedded_project"))
	root.window_input.emit(press)
	_check("after the guard, F9 no longer asks the editor to suspend", heard.is_empty(), str(heard))
	_check("the debugger's handler itself is still connected", root.window_input.is_connected(bound))
	_check("other listeners on the window are left alone", root.window_input.is_connected(other))
	_check("the guard finds nothing the second time", int(reel._guard_editor_suspend()) == 0)
	## A suspend shortcut the user moved to another key is not the reel's business.
	var f8 := Shortcut.new()
	f8.events = [_shortcut_key(KEY_F8)]
	var keys2 := {REEL.EDITOR_SUSPEND_KEY: f8}
	var bound2: Callable = _suspend_stand_in(heard).bind(keys2)
	root.window_input.connect(bound2)
	_check("a suspend shortcut that is not F9 is left alone", int(reel._guard_editor_suspend()) == 0 and keys2.has(REEL.EDITOR_SUSPEND_KEY))
	## A list that cannot be edited: the handler is disconnected instead.
	var keys3 := {REEL.EDITOR_SUSPEND_KEY: f9}
	keys3.make_read_only()
	var bound3: Callable = _suspend_stand_in(heard).bind(keys3)
	root.window_input.connect(bound3)
	_check("a list that cannot be edited gets its handler disconnected", int(reel._guard_editor_suspend()) == 1 and not root.window_input.is_connected(bound3))
	root.window_input.emit(press)
	_check("F9 is quiet after that too", heard.is_empty(), str(heard))
	for c in [bound, bound2, other]:
		if root.window_input.is_connected(c):
			root.window_input.disconnect(c)
	## The rescue: frames drawn with no _process right after F9 mean the editor suspended
	## the game; the reel asks it to resume, once.
	var rescues: int = int(reel.embed_rescues)
	reel._rescue_until_ms = Time.get_ticks_msec() + 3000
	reel._tick_ms = Time.get_ticks_msec() - 400
	reel._draws_since_tick = 0
	for _i in 8:
		reel._on_frame_pre_draw()
	_check("frames with no tick right after F9 ask the editor to resume, once", int(reel.embed_rescues) == rescues + 1 and int(reel._rescue_until_ms) == 0, "rescues=%d" % int(reel.embed_rescues))
	for _i in 8:
		reel._on_frame_pre_draw()
	_check("no second resume request", int(reel.embed_rescues) == rescues + 1)
	reel._tick_ms = Time.get_ticks_msec()


## --- the bar's buttons ---

func _buttons_work(total: int) -> void:
	_settled.erase(0)
	reel.goto_stop(0)
	await _wait_settled(0)
	var bar: Control = reel.get_node("Bar") as Control
	var seen := 0
	for id in ["prev", "next", "replay", "move", "exit"]:
		var b: Button = reel.bar_button(id)
		_check("the bar has a %s button" % id, b != null and b.is_visible_in_tree())
		if b == null:
			continue
		seen += 1
		_check("the %s button never takes the keyboard" % id, b.focus_mode == Control.FOCUS_NONE)
		_check("the %s button takes the mouse" % id, b.mouse_filter == Control.MOUSE_FILTER_STOP)
		_check("the %s button sits inside the bar" % id, bar.get_global_rect().grow(0.5).encloses(b.get_global_rect()), "%s in %s" % [b.get_global_rect(), bar.get_global_rect()])
		_check("the %s button is big enough to click" % id, b.size.x >= 36.0 and b.size.y >= 14.0, str(b.size))
		_check("the %s button works while the game is paused" % id, b.process_mode == Node.PROCESS_MODE_ALWAYS)
	_check("five buttons", seen == 5)
	var texts: Array = []
	for id in ["prev", "next", "replay", "move", "exit"]:
		texts.append(reel.bar_button(id).text if reel.bar_button(id) != null else "")
	_check("the buttons read Prev, Next, Replay FX, Move Bar, Exit", texts == ["Prev", "Next", "Replay FX", "Move Bar", "Exit"], str(texts))
	## Nothing on the bar overlaps anything else on it.
	var title: Label = bar.find_child("Title", true, false) as Label
	var legend: Label = bar.find_child("Legend", true, false) as Label
	var boxes: Array = [legend.get_global_rect()]
	for id in ["prev", "next", "replay", "move", "exit"]:
		boxes.append(reel.bar_button(id).get_global_rect())
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			_check("bar parts %d and %d do not overlap" % [i, j], not (boxes[i] as Rect2).intersects(boxes[j] as Rect2))
	var title_w: float = title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
	_check("the title is not cut short by the buttons", title_w <= title.size.x + 0.5, "%s in %s" % [title_w, title.size.x])
	_check("the legend is still whole", legend.text == REEL.LEGEND and legend.size.x >= legend.get_minimum_size().x - 0.5)

	## Real clicks, through the viewport, at the middle of each button.
	_settled.erase(1)
	await _click(reel.bar_button("next"))
	_check("a click on Next asks for stop 2", int(reel._want) == 1)
	await _wait_settled(1)
	_check("Next by mouse lands on stop 2", int(reel.index) == 1 and bool(_settled.get(1, {}).get("ok", false)), str(_settled.get(1, {})))
	var focus: Control = root.gui_get_focus_owner()
	_check("the click left the keyboard alone", focus == null or not bar.is_ancestor_of(focus))
	## Space right after a click still means Next, not "press that button again".
	_settled.erase(2)
	_key(KEY_SPACE)
	await _wait_settled(2)
	_check("Space after a click still goes to the next stop", int(reel.index) == 2)
	_settled.erase(1)
	await _click(reel.bar_button("prev"))
	await _wait_settled(1)
	_check("Prev by mouse goes back one stop", int(reel.index) == 1 and bool(_settled.get(1, {}).get("ok", false)))
	_settled.erase(0)
	await _click(reel.bar_button("prev"))
	await _wait_settled(0)
	_check("Prev by mouse again lands on stop 1", int(reel.index) == 0)
	await _click(reel.bar_button("move"))
	await _frames(3)
	_check("Move Bar by mouse puts the bar on top", bool(reel.bar_on_top) and reel.bar_rect().position.y <= 1.0)
	_check("the buttons move with the bar", reel.bar_rect().grow(0.5).encloses(reel.bar_button("move").get_global_rect()))
	await _click(reel.bar_button("move"))
	await _frames(3)
	_check("Move Bar by mouse again puts it back", not bool(reel.bar_on_top))
	## Replay FX on the Blood Bank stop: each press costs 1 HP.
	_settled.erase(3)
	reel.goto_stop(3)
	await _wait_settled(3)
	_replays.erase(3)
	var jar_before: int = int(_hand("grief_jar").get("siphon_blk", 0))
	await _click(reel.bar_button("replay"))
	_check("Replay FX by mouse replays the stop", await _wait_replay(3) and str(_replays.get(3, "x")) == "", str(_replays.get(3, "never")))
	_check("the replay really ran (Swear Jar gained Block)", int(_hand("grief_jar").get("siphon_blk", 0)) >= jar_before + 2,
		"%d -> %d" % [jar_before, int(_hand("grief_jar").get("siphon_blk", 0))])
	_check("only the buttons take the mouse", _only_buttons_stop(bar))
	_settled.erase(total - 2)
	reel.goto_stop(total - 2)
	await _wait_settled(total - 2)


func _only_buttons_stop(n: Node) -> bool:
	if n is Control and not (n is Button) and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for c in n.get_children():
		if not _only_buttons_stop(c):
			return false
	return true


## --- keys while a stop is being staged ---

func _keys_during_staging(total: int) -> void:
	_settled.clear()
	reel.goto_stop(0)
	## Do not wait: stop 1 uses two items on arrival, which takes a while.
	await _frames(3)
	_check("stop 1 is still being staged", bool(reel._running) and not _settled.has(0))
	var t0: int = Time.get_ticks_msec()
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	_check("two presses during staging ask for two stops on", int(reel._want) == 2)
	var title: Label = reel.get_node("Bar").find_child("Title", true, false) as Label
	_check("the bar names the stop asked for at once", title.text.begins_with("Stop 3 / "), title.text)
	await _wait_settled(2)
	_check("both presses were honored", int(reel.index) == 2 and bool(_settled.get(2, {}).get("ok", false)), "index %d %s" % [int(reel.index), str(_settled.get(2, {}))])
	_check("the stop that was cut short did not report as staged", not _settled.has(0))
	print("  keys during staging: stop 3 was up %d ms after the first press" % (Time.get_ticks_msec() - t0))
	## Next then Prev during staging comes back to the same stop, staged whole.
	_settled.clear()
	reel.goto_stop(5)
	await _frames(3)
	_key(KEY_RIGHT)
	_key(KEY_LEFT)
	await _wait_settled(5)
	_check("Next then Prev during staging lands back on the stop", int(reel.index) == 5 and bool(_settled.get(5, {}).get("ok", false)))
	_check("and that stop is whole", _staged_check("rubber_vest_item_fx") == "", _staged_check("rubber_vest_item_fx"))
	_settled.erase(total - 2)
	reel.goto_stop(total - 2)
	await _wait_settled(total - 2)


## --- a stop that hangs ---

func _hung_stop_cannot_block(total: int) -> void:
	## A stop whose arrival step never comes back, the way a game call that never returns
	## would behave.
	reel.stops.append({"id": "hang", "title": "Hang", "look": "A stop whose staging never finishes, to prove nothing can block the keys.",
			"scene": "cabin", "room": "loft", "after": [{"do": "wait", "sec": 3600.0}], "replay": []})
	var hang: int = reel.stops.size() - 1
	_settled.clear()
	reel.goto_stop(hang)
	await _real_secs(1.0)
	_check("the hung stop never finishes staging", bool(reel._running) and not _settled.has(hang) and int(reel.index) == hang)
	var t0: int = Time.get_ticks_msec()
	_key(KEY_LEFT)
	_check("Left on a hung stop asks for the stop before", int(reel._want) == hang - 1)
	var ok: bool = await _wait_settled(hang - 1, 30.0)
	var took: int = Time.get_ticks_msec() - t0
	_check("a hung stop cannot block Left", ok and int(reel.index) == hang - 1 and bool(_settled.get(hang - 1, {}).get("ok", false)), "took %d ms" % took)
	_check("the reel let go of the hung stop quickly", took < int(REEL.NAV_GRACE_MS) + 12000, "took %d ms" % took)
	print("  hung stop: the stop before it was up %d ms after Left" % took)
	_check("the runner is free again", not bool(reel._running))
	reel.stops.pop_back()
	_settled.erase(total - 2)
	reel.goto_stop(total - 2)
	await _wait_settled(total - 2)


## --- per-stop checks: is the real thing on screen? ---

## The Unlock Reveal stops: the screen is open on its unlocks page, with `flipped` cards
## face up. Will notches are one item + one monster (will_rules). UnlockRevealView owns
## the faces (trunk + spotlight); legacy Slot chips on the table are hidden proxies.
func _unlock_reveal_check(flipped: int) -> String:
	var card = main.will_card
	if card == null or not card.is_open() or card.page_kind() != "unlocks":
		return "the unlock screen is not open"
	if card.card_count() < 2:
		return "the notch has %d cards, not an item and a monster" % card.card_count()
	if flipped >= 0 and int(card.flipped_count()) != flipped:
		return "%d cards are face up, not %d" % [int(card.flipped_count()), flipped]
	var view = card.get("_unlock_view")
	if view != null and view.visible:
		if flipped >= 0 and view.has_method("revealed_count") and int(view.revealed_count()) != flipped:
			return "%d unlock faces are up, not %d" % [int(view.revealed_count()), flipped]
	elif card._slots.filter(func(s): return s.visible and not s.chipped).size() > 2:
		return "more than two cards are on the table"
	if not card._bar.is_visible_in_tree() or card._bar.segment_colors().size() < 5:
		return "the Will bar's area stretches are not showing"
	if not str(card._bar.callout_text()).contains("more unlock"):
		return "the scroll does not count unlocks to the next area: '%s'" % str(card._bar.callout_text())
	if not card.find_children("Star", "", true, false).is_empty():
		return "a star is on the screen"
	return ""


## Wave 3 batch 5: the Biome Entry Splash stop. Six monsters of the named set, pure black,
## looking left, feet on Sprout's ground; and the reel never moved the mouse to show it.
func _splash_check(set_i: int) -> String:
	var splash = reel.splash_node()
	if splash == null or not splash.visible or not splash.is_inside_tree():
		return "the area splash is not up"
	var stop: Dictionary = {}
	for st in PLAYLIST.STOPS:
		if str(st.get("id", "")) == "biome_entry_splash":
			stop = st
	var sets: Array = stop.get("sets", [])
	var want: Array = sets[set_i % sets.size()].get("monsters", [])
	if Array(splash.splash_monster_ids()) != want:
		return "the splash shows %s, not %s" % [str(splash.splash_monster_ids()), str(want)]
	if str(splash._biome_id) != str(sets[set_i % sets.size()].get("biome", "")):
		return "the splash is for area %s" % str(splash._biome_id)
	if not splash.monsters_fully_black():
		return "a monster is not a pure black shape"
	if not splash.monsters_face_left():
		return "a monster does not look left"
	var ground: float = splash.ground_y()
	for i in splash.monster_count():
		var r: Rect2 = splash.monster_visible_rect(i)
		if r.end.y < ground - 26.51 or r.end.y > ground + 30.51:
			return "monster %d does not stand on Sprout's ground" % i
		if r.position.x < splash.sprout_visible_rect().end.x or r.end.x > 1680.0:
			return "monster %d is off screen or behind Sprout" % i
	if str(splash.narration_text()) == "":
		return "the splash has no words"
	return ""


## A splash the reel forgot to take down: full screen, on top, and it takes every click.
func _splash_left_up() -> bool:
	if reel.splash_node() != null:
		return true
	for c in main.get_children():
		if c.has_method("splash_monster_ids") and not c.is_queued_for_deletion():
			return true
	return false


func _staged_check(id: String) -> String:
	match id:
		"biome_entry_splash":
			return _splash_check(0)
		"unlock_reveal_summon":
			return _unlock_reveal_check(0)
		"unlock_reveal_item":
			## Arrival plays the flip by itself, so one card may already be up.
			return _unlock_reveal_check(-1)
		"unlock_reveal_monster", "unlock_reveal_counters":
			return _unlock_reveal_check(-1)
		"combat_overhaul":
			if not main.in_delve or not main._hotbar_uses_seats():
				return "the hotbar is not the leather belt"
			for want in ["shield", "sai", "net"]:
				if _hand(want).is_empty():
					return "%s is not in the hotbar" % want
			if _log_rows() < 2:
				return "the Combat Log has %d entries, want 2 or more" % _log_rows()
			if main.log_label == null or not main.log_label.visible:
				return "the Combat Log is not showing"
			if main.log_btn == null or not main.log_btn.visible or main.log_btn.text.find("Hide log") < 0:
				return "the Hide log button is not showing"
			if main.rules_btn == null or not main.rules_btn.visible:
				return "the ? button is not showing"
			if main.endless_hud == null or not main.endless_hud.visible:
				return "the Endless floor plaque is not showing"
			var n_lab: Label = main.endless_hud.get_node_or_null("Root/DungeonN") as Label
			var plaque: Control = main.endless_hud.get_node_or_null("Root/EndlessPlaque") as Control
			if n_lab == null or plaque == null or not plaque.get_global_rect().grow(1.0).encloses(n_lab.get_global_rect()):
				return "the floor number is not inside the plaque"
			var goal = main.playtest_goal_icon
			if goal == null or not goal.visible:
				return "the goal ring is not showing"
			if main.log_btn.get_global_rect().intersects(goal.get_global_rect()) or main.rules_btn.get_global_rect().intersects(goal.get_global_rect()):
				return "Hide log or ? overlaps the goal ring"
			if main.reroll_badge != null and main.reroll_badge.visible:
				return "the blue reroll counter is showing beside the deck"
		"pick2_slabs":
			var draft = main.delve_draft_ui
			if draft == null or not draft.visible:
				return "the Pick-2 is not open"
			var ids := [str(draft.left_it.get("card_id", "")), str(draft.right_it.get("card_id", ""))]
			if ids != ["sledgehammer", "grief_jar"]:
				return "the Pick-2 shows %s" % str(ids)
			var face: Dictionary = main.wheel[main.facing_index]
			if str(face.get("card_id", "")) != "bounty_hunter" or int(face.get("hp", 0)) <= 0:
				return "the 12 o'clock monster is not alive"
			if main.wheel_view != null and (int(main.wheel_view.slay_index) >= 0 or float(main.wheel_view.collapse) > 0.001):
				return "the 12 o'clock seat is drawn collapsed"
		"poison_fx":
			var poisoned := 0
			for m in main.wheel:
				if int(m.get("poison", 0)) > 0:
					poisoned += 1
			if poisoned < 2:
				return "%d monsters carry Poison, want 2" % poisoned
		"blood_bank_swear_jar":
			if _hand("blood_bank").is_empty() or _hand("grief_jar").is_empty():
				return "Blood Bank or Swear Jar is not in the hotbar"
		"frozen_infinite":
			if not main._item_stoned(_hand("spinning_top")) or not main._item_stoned(_hand("grief_jar")):
				return "Spinning Top or Swear Jar is not Frozen"
			if not bool(_hand("sai").get("infinite", false)):
				return "Sai is not Infinite"
		"rubber_vest_item_fx":
			for want in ["rubber_vest", "freeze_ray", "homunculus", "throwing_knife"]:
				if _hand(want).is_empty():
					return "%s is not in the hotbar" % want
		"compass_rail", "rest_area", "rest_area_wall":
			var rx = main.rope_exit
			if rx == null or not rx.visible or str(main.phase) != "rest":
				return "the rest room is not open"
			if rx._chain == null or not rx._chain.is_visible_in_tree():
				return "the compass rail is not showing"
			var sign: Node = rx.find_child("BiomeSign", true, false)
			if sign == null or not (sign as CanvasItem).visible:
				return "the hanging area sign is not showing"
			if sign.get_node_or_null("ChainLeft") == null or sign.get_node_or_null("ChainRight") == null:
				return "the sign has no ceiling chains"
			if id == "rest_area_wall":
				return _rest_wall_check(rx)
		"damsel_slash", "monster_slashes":
			if main.ability_slash == null:
				return "the cut-in layer is missing"
			## Stop 6 Spins the wheel for real; the next fight must still face its enemy.
			var w = main.wheel_view
			if absf(angle_difference(float(w.rot), float(w.rotation_for_index(int(main.facing_index))))) > 0.01:
				return "the wheel is not turned to the enemy"
		"will_hall":
			var c = main.home_cabin
			if c == null or not c.visible or str(c._current_room) != "hall":
				return "the hall is not open"
		"credits_hall":
			var hall = reel._credits_hall()
			if hall == null or not hall.is_open() or not hall.is_visible_in_tree():
				return "the hall is not open"
			if hall.get_node_or_null("ShelfHost/Display_fungal_colony") == null:
				return "Fungal Colony is not on a plinth"
		"cabin_front_room":
			var why_main := _cabin_room_check("main", ["HearthGlow", "DustMotes", "FireflyGlow", "PlaqueLeftDoor", "PlaqueSideDoor"])
			if why_main != "":
				return why_main
			var ledger = main.home_cabin._rooms["main"].get("will_ledger")
			if ledger == null or not ledger.is_visible_in_tree():
				return "the standing Will ledger is not showing"
		"cabin_will_hall":
			return _cabin_room_check("hall", ["PlaqueBackDoor"])
		"cabin_workshop_doorway":
			var why_ws := _cabin_room_check("workshop", ["HangingLamp", "Sawdust", "BenchSparks", "PlaqueLadder"])
			if why_ws != "":
				return why_ws
			var ws = main.home_cabin._rooms["workshop"]
			if ws.dw_sign == null or not ws.dw_sign.is_visible_in_tree():
				return "the Designed with Friends sign is not showing"
			if Rect2(ws.dw_sign.position, ws.dw_sign.size).intersects(ws.PEGBOARD):
				return "the Designed with Friends sign touches the pegboard"
		"cabin_designed_with":
			var cab = main.home_cabin
			if cab == null or not cab.visible or str(cab._current_room) != "workshop":
				return "the cabin is not on the Workshop"
			if cab._codesigner == null or not cab._codesigner.is_visible_in_tree() or cab._dw_walking():
				return "the Designed with Friends hall is not open"
			if cab._codesigner.return_door() == null:
				return "the hall has no doorway back"
		"cabin_loft":
			var why_loft := _cabin_room_check("loft", ["MoonMotes", "CandleSmoke0", "HatchCue", "HatchGlow", "PlaqueHatch"])
			if why_loft != "":
				return why_loft
			if main.home_cabin._rooms["loft"].cat_sleep == null:
				return "the cat is missing"
	return ""


func _cabin_room_check(room: String, want: Array) -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	if str(c._current_room) != room:
		return "the cabin is on '%s', not '%s'" % [str(c._current_room), room]
	if c._codesigner != null and c._codesigner.visible:
		return "Designed with Friends is still open over the room"
	var r = c._rooms.get(room, null)
	if r == null:
		return "the room is missing"
	for id in want:
		var n = r.cozy.get(id, null)
		if not (n is Control) or not (n as Control).is_visible_in_tree():
			return "%s is not showing" % str(id)
	return ""


## After R on a cabin stop: a hover label is up, and it is not on the door's own sign.
func _cabin_hover_check(spot: String) -> String:
	var c = main.home_cabin
	var tag: Rect2 = c.hover_tag_rect()
	if tag.size.x < 8.0:
		return "no hover label showed for %s" % spot
	var signs: Array = []
	if c._codesigner != null and c._codesigner.visible:
		var door: Control = c._codesigner.return_door()
		if door != null and door.get_node_or_null("DoorSign") != null:
			signs.append(door.get_node("DoorSign"))
	else:
		signs = c._rooms[str(c._current_room)].signs_for(spot)
	if signs.is_empty():
		return "%s has no sign to keep clear of" % spot
	for s in signs:
		if tag.intersects((s as Control).get_global_rect()):
			return "the hover label covers %s" % str((s as Control).name)
	return ""


## Wave 3 batch 4: the Rest Area stop shows the beaten Spider Queen as a bare shield, the
## waiting Bosses in red panels, a two-number score, and no tally marks.
func _rest_wall_check(rx) -> String:
	var mount: Node = rx.find_child("Trophy_spider_queen", true, false)
	if mount == null or not (mount as CanvasItem).is_visible_in_tree():
		return "the Spider Queen's trophy is not on the wall"
	if mount.get_node_or_null("ShieldPlacard") == null or mount.get_child_count() != 1:
		return "the trophy is not a bare shield"
	for id in ["amalgam", "dragon"]:
		var panel: Node = rx.find_child("BossRow_" + id, true, false)
		if panel == null or not (panel as CanvasItem).is_visible_in_tree():
			return "%s has no threat panel" % id
	if rx.find_child("Trophy_dragon", true, false) != null:
		return "a Boss still waiting hangs as a trophy"
	if int(rx._delve_pylon.drum_count()) != 2 or int(rx.delve_score()) != 6:
		return "the score is not two numbers showing 6"
	return ""


## The Rest Area stop's second R: the soup bursts, sparks fly, and the score rolls from 6 to
## 18 only as they land. Its third R is the room at rest again, pop-up gone.
func _rest_wall_soup(i: int) -> String:
	var rx = main.rope_exit
	var bursts: int = int(rx.soup.explosions)
	var motes: int = int(rx.soup.score_motes)
	_replays.erase(i)
	_key(KEY_R)
	for f in 4:
		await process_frame
	if int(rx.soup.explosions) != bursts + 1:
		return "the soup did not burst"
	if int(rx._delve_pylon.shown_number()) != 6:
		return "the score moved before any spark landed"
	if not await _wait_replay(i):
		return "the soup R never finished"
	if str(_replays.get(i, "")) != "":
		return "R: " + str(_replays[i])
	if int(rx.soup.score_motes) <= motes:
		return "no sparks flew to the score"
	if int(rx._delve_pylon.shown_number()) != 18 or int(rx.delve_score()) != 18:
		return "the score did not roll up to 18 (shows %d)" % int(rx._delve_pylon.shown_number())
	if main.fly_tip != null and main.fly_tip.visible:
		return "the Dragon's pop-up stayed up after the mouse left"
	main._sync_overlay()
	for f in 6:
		await process_frame
	if int(rx.delve_score()) != 18 or rx.find_child("BossRow_dragon", true, false) == null:
		return "the wall did not outlive the game redrawing the rest room"
	_replays.erase(i)
	_key(KEY_R)
	if not await _wait_replay(i):
		return "the third R never finished"
	return str(_replays.get(i, ""))


func _replayed_check(id: String) -> String:
	match id:
		"biome_entry_splash":
			## R: the next area and its six monsters.
			return _splash_check(1)
		"rest_area_wall":
			## First R: the mouse rests on the Dragon and its pop-up stays up.
			if main.fly_tip == null or not main.fly_tip.visible:
				return "the Dragon's pop-up is not showing"
			if main.rope_exit.find_child("BossRow_dragon", true, false) == null:
				return "the Dragon's panel went away"
			var look: Label = reel.get_node("Bar").find_child("Look", true, false) as Label
			if look.text.find("Dragon") < 0 or look.get_line_count() > 1:
				return "the caption did not follow the tour"
			return ""
		"unlock_reveal_summon":
			return _unlock_reveal_check(0)
		"unlock_reveal_item":
			## UnlockRevealView hurry finishes the whole current page (1 item + 1 monster).
			var why_item := _unlock_reveal_check(2)
			if why_item == "" and main.will_card._bar.item_badge.value != int(main.will_card._timeline()["items_before"]) + 1:
				return "the Items counter did not tick up"
			return why_item
		"unlock_reveal_monster":
			## One item + one monster: after both faces, flipped_count is 2.
			var why_mon := _unlock_reveal_check(2)
			if why_mon == "":
				var view_m = main.will_card.get("_unlock_view")
				if view_m != null and view_m.visible:
					var saw_stats := false
					for slot in view_m.card_controls():
						if not (slot is Control):
							continue
						var c := slot as Control
						if str(c.get_meta("card_kind", "")) != "monster":
							continue
						if not bool(c.get_meta("revealed", false)):
							continue
						if c.get_meta("stats", null) != null:
							saw_stats = true
							break
					if not saw_stats:
						return "the monster shows no HP and Attack"
				elif main.will_card._slots[1].hp_icon == null or main.will_card._slots[1].atk_icon == null:
					return "the monster shows no HP and Attack"
			return why_mon
		"unlock_reveal_counters":
			## 1+1 notch: flipped=2 means both faces are up. Chips land on the next
			## click (replay), not on skip_to(2) staging.
			return _unlock_reveal_check(2)
		"poison_fx":
			var golem_alive := false
			for m in main.wheel:
				if str(m.get("card_id", "")) == "golem" and int(m.get("hp", 0)) > 0:
					golem_alive = true
			if golem_alive:
				return "the poisoned enemy did not die"
		"blood_bank_swear_jar":
			if int(_hand("grief_jar").get("siphon_blk", 0)) < 2:
				return "Swear Jar did not gain +2 Block"
			if int(_hand("blood_bank").get("blood_bank_n", 0)) < 1:
				return "Blood Bank did not bank the lost HP"
		"frozen_infinite":
			if int(_hand("spinning_top").get("spinning_top_n", 0)) != 3:
				return "the Frozen Spinning Top did not tick (it reads %d)" % int(_hand("spinning_top").get("spinning_top_n", 0))
			if int(_hand("grief_jar").get("siphon_blk", 0)) < 2:
				return "the Frozen Swear Jar did not tick"
			var sais := 0
			var fresh := 0
			for it in main.hotbar:
				if str(it.get("card_id", "")) == "sai":
					sais += 1
					if not bool(it.get("spent", false)):
						fresh += 1
			if sais < 2 or fresh < 1:
				return "using the Infinite Sai left no unused copy (%d Sai, %d unused)" % [sais, fresh]
		"rubber_vest_item_fx":
			if bool(main._rubber_vest_due):
				return "the bounce never happened"
			if str(main.phase) != "fighting":
				return "the fight did not come back after the Flee (phase %s)" % str(main.phase)
		"compass_rail":
			if int(main.rope_exit._chain.here()) != 1:
				return "Sprout did not hop to the next area"
		"damsel_slash", "monster_slashes":
			if not _slash_shown:
				return "no cut-in showed"
		"will_hall":
			if int(main._will_visual_hold) != 0:
				return "the Will bar did not take the points"
		"credits_hall":
			var hall = reel._credits_hall()
			if hall == null or not hall.inspect_visible():
				return "the Fungal Colony card did not show"
		"cabin_front_room":
			var ledger = main.home_cabin._rooms["main"].get("will_ledger")
			if ledger == null or not ledger.is_hovering():
				return "the Will ledger is not hovered"
		"cabin_will_hall":
			return _cabin_hover_check("BackDoor")
		"cabin_workshop_doorway":
			return _cabin_hover_check("CodesignerDoor")
		"cabin_designed_with":
			return _cabin_hover_check("ReturnDoor")
		"cabin_loft":
			return _cabin_hover_check("Hatch")
	return ""


## Auto stops replay by themselves on arrival; then R is pressed on every stop.
func _replay_stop(i: int, stop: Dictionary) -> String:
	_slash_shown = false
	if bool(stop.get("auto", false)):
		if not await _wait_replay(i):
			return "the replay on arrival never finished"
		if str(_replays.get(i, "")) != "":
			return "replay on arrival: " + str(_replays[i])
	_replays.erase(i)
	_settled.erase(i)
	_key(KEY_R)
	if not await _wait_replay(i):
		return "R never finished"
	if str(_replays.get(i, "")) != "":
		return "R: " + str(_replays[i])
	if int(reel.index) != i:
		return "R moved the reel"
	if str(stop.get("scene", "")) == "rest":
		## The game redraws the rest room on its own; the rail must outlive that.
		var seat: int = int(main.rope_exit._chain.here())
		main._sync_overlay()
		for f in 6:
			await process_frame
		var rail = main.rope_exit._chain
		if not rail.is_visible_in_tree() or int(rail.here()) != seat:
			return "the rail went away when the game redrew the rest room"
		var sign: Node = main.rope_exit.find_child("BiomeSign", true, false)
		if sign == null or not (sign as CanvasItem).visible:
			return "the area sign went away when the game redrew the rest room"
	return ""


## A fight stop with the bar at the bottom: the bar touches no hotbar item, not the leather
## belt, not the Feedback button, and the game screen ends where the bar begins.
func _hotbar_clear_check() -> String:
	if bool(reel.bar_on_top):
		return "the bar is on top"
	var bar: Rect2 = reel.bar_rect()
	if absf(bar.end.y - _view().y) > 1.0:
		return "the bar is not at the bottom edge (%s)" % str(bar)
	var seen := 0
	for c in main._hotbar_all_cards():
		var card := c as Control
		if card == null or not card.is_visible_in_tree():
			continue
		seen += 1
		if card.get_global_rect().intersects(bar):
			return "the caption bar covers a hotbar item (bar %s, item %s)" % [str(bar), str(card.get_global_rect())]
	if seen == 0:
		return "no hotbar item is showing"
	if main.hotbar_panel == null or not main.hotbar_panel.is_visible_in_tree():
		return "the hotbar is not showing"
	var belt: Rect2 = main.hotbar_panel.get_global_rect()
	if belt.intersects(bar):
		return "the caption bar covers the hotbar's belt (bar %s, belt %s)" % [str(bar), str(belt)]
	var fab: Control = main.playtest_fab as Control
	if fab != null and fab.is_visible_in_tree() and fab.get_global_rect().intersects(bar):
		return "the caption bar covers the Feedback button (bar %s, button %s)" % [str(bar), str(fab.get_global_rect())]
	if absf((main as Control).get_global_rect().end.y - bar.position.y) > 1.0:
		return "the game screen does not end where the bar begins (%s)" % _game_height_text()
	return ""


func _game_full_height() -> bool:
	return main != null and absf((main as Control).get_global_rect().end.y - _view().y) <= 0.5 and absf(float(reel.lift())) <= 0.01


func _game_height_text() -> String:
	return "game %s, bar %s, lift %s" % [str((main as Control).get_global_rect()) if main != null else "gone", str(reel.bar_rect()), str(reel.lift())]


func _space_does_not_spin() -> void:
	var was_phase := str(main.phase)
	var was_face: int = int(main.facing_index)
	_spun = false
	_key(KEY_SPACE)
	_check("Space goes to the next stop", int(reel._want) == 1)
	for _i in 6:
		await process_frame
		_watch()
	_check("Space did not start a Spin", not _spun, "phase %s -> %s, facing %d -> %d" % [was_phase, str(main.phase), was_face, int(main.facing_index)])


func _bar_checks() -> void:
	var bar: Control = reel.get_node_or_null("Bar") as Control
	_check("the bar exists", bar != null)
	if bar == null:
		return
	var r: Rect2 = bar.get_global_rect()
	_check("the bar is pinned to the bottom edge", absf(r.end.y - _view().y) <= 1.0 and r.position.x <= 1.0 and r.end.x >= _view().x - 1.0, str(r))
	## Two-line caption bar is taller than the old 37 px single line; 80 matches the stop check.
	_check("the bar is slim", r.size.y <= 80.0, "h=%s" % r.size.y)
	_check("the reel draws above the game", int(reel.layer) >= 200)
	_check("the bar itself never takes the mouse (only its buttons do)", _only_buttons_stop(bar))
	var title: Label = bar.find_child("Title", true, false) as Label
	var legend: Label = bar.find_child("Legend", true, false) as Label
	var look: Label = bar.find_child("Look", true, false) as Label
	_check("the bar reads Stop 1 / 23", title != null and title.text.begins_with("Stop 1 / 23 — "), title.text if title != null else "")
	_check("the bar has the key legend", legend != null and legend.text.find("Space / → Next") >= 0 and legend.text.find("← Prev") >= 0 \
		and legend.text.find("Prev") >= 0 and legend.text.find("R Replay FX") >= 0 and legend.text.find("T Move Bar") >= 0 and legend.text.find("Esc Exit") >= 0)
	_check("the bar says what to look at", look != null and look.text.length() > 20)
	for s in PLAYLIST.STOPS:
		_check("stop '%s' has a title and a caption" % str(s.get("id", "?")), str(s.get("title", "")) != "" and str(s.get("look", "")).length() > 20 and str(s.get("look", "")).length() <= 300)


func _all_ignore(n: Node) -> bool:
	if n is Control and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for c in n.get_children():
		if not _all_ignore(c):
			return false
	return true


## --- source rules ---

func _scan_preloads() -> void:
	var hits: Array = []
	var tooling: Array = []
	_walk("res://", hits, tooling)
	for h in hits:
		print("  preload of scripts/dev outside scripts/dev: ", h)
	_check("no shipped script preloads anything under scripts/dev", hits.is_empty(), "%d found" % hits.size())
	if not tooling.is_empty():
		print("  note: %d dev-tool scripts under tools/ preload scripts/dev (never shipped, not counted)" % tooling.size())


func _walk(path: String, hits: Array, tooling: Array) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		var full: String = path.path_join(n)
		if d.current_is_dir():
			if not n.begins_with(".") and full != "res://scripts/dev":
				_walk(full, hits, tooling)
		elif n.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(full)
			if text.find("preload(\"res://scripts/dev/") >= 0 or text.find("preload('res://scripts/dev/") >= 0:
				var skip := false
				for s in SCAN_SKIP:
					if full.begins_with(str(s) + "/"):
						skip = true
				if skip:
					tooling.append(full)
				else:
					hits.append(full)
		n = d.get_next()
	d.list_dir_end()


func _hook_contract() -> void:
	var src := FileAccess.get_file_as_string(HOOK_FILE)
	var at: int = src.find("func _attach_review_reel()")
	_check("main.gd has the reel hook", at >= 0)
	if at < 0:
		return
	var body: String = src.substr(at, src.find("\nfunc ", at + 10) - at)
	_check("the hook is off in web builds", body.find("OS.has_feature(\"web\")") >= 0)
	_check("the hook checks the reel script is there", body.find("ResourceLoader.exists(\"res://scripts/dev/review_reel.gd\")") >= 0)
	_check("the hook loads by path", body.find("load(\"res://scripts/dev/review_reel.gd\")") >= 0 and body.find("preload(") < 0)
	_check("the hook is tiny", body.split("\n").size() <= 14, "lines=%d" % body.split("\n").size())
	_check("the text audit moved to Shift+F9", src.find("event.keycode == KEY_F9 and event.shift_pressed") >= 0)
	for name in ["review_reel.gd", "review_reel_playlist.gd", "review_reel_selftest.gd"]:
		_check("%s is under scripts/dev" % name, FileAccess.file_exists("res://scripts/dev/" + name))


## --- driving the game ---

func _boot() -> bool:
	change_scene_to_file(MAIN_SCENE)
	return await _wait_title()


## The game scene is up, on the Title, and the old one is gone.
func _wait_title() -> bool:
	main = null
	var end_ms: int = Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null and m == current_scene:
			main = m
			break
	if main == null:
		return false
	for _i in 30:
		await process_frame
	paused = false
	Engine.time_scale = FAST
	return str(main.phase) == "title"


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		root.push_input(ev)


## A real left click through the viewport at the middle of a control.
func _click(c: Control) -> void:
	if c == null:
		return
	var at: Vector2 = c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv, true)
	await process_frame
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await process_frame


func _real_secs(s: float) -> void:
	var end_ms: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		_watch()


func _wait_settled(i: int, secs: float = 90.0) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if _settled.has(i) and int(reel.index) == i:
			return true
		await process_frame
		_watch()
	return false


func _wait_replay(i: int, secs: float = 90.0) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if _replays.has(i):
			return true
		await process_frame
		_watch()
	return false


## Things only visible in passing: a Spin, a cut-in on screen. Also keeps the run quick.
func _watch() -> void:
	if Engine.time_scale < FAST:
		Engine.time_scale = FAST
	if main == null or not is_instance_valid(main):
		return
	if str(main.phase) == "spinning" or bool(main._spin_inflight):
		_spun = true
	if main.ability_slash != null and main.ability_slash.visible:
		_slash_shown = true


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _view() -> Vector2:
	return root.get_visible_rect().size


func _hand(id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _log_rows() -> int:
	if main.log_label == null or main.log_label.get("_col") == null:
		return 0
	return int(main.log_label._col.get_child_count())


## --- save files ---

## A fresh save folder has little in it. Have the game write its own files once, so there
## is something real to compare. Files that are already there are left alone.
func _seed_saves() -> void:
	if not FileAccess.file_exists("user://campaign_save.json") and main._campaign != null:
		main._campaign.write()
	if not FileAccess.file_exists("user://home_cabin.json") and main.home_cabin != null:
		main.home_cabin._save()
	if not FileAccess.file_exists("user://playtest_meta.json"):
		main._save_playtest_meta({})
	if not FileAccess.file_exists("user://bucket_progress.json"):
		main._save_bucket_progress()


func _on_saves_restored() -> void:
	var now: Dictionary = _hash_saves()
	var same: bool = now == _before
	if same:
		_restore_checks += 1
	else:
		for k in now.keys():
			if not _before.has(k):
				print("  save file left behind: ", k)
			elif _before[k] != now[k]:
				print("  save file changed: ", k)
		for k in _before.keys():
			if not now.has(k):
				print("  save file missing: ", k)
	_check("save files are byte-identical after leaving", same)


func _hash_saves() -> Dictionary:
	var out: Dictionary = {}
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		var bytes := FileAccess.get_file_as_bytes("user://" + str(rel))
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		if bytes.size() > 0:
			ctx.update(bytes)
		out[str(rel)] = "%d:%s" % [bytes.size(), ctx.finish().hex_encode()]
	return out


func _read_saves() -> Dictionary:
	var out: Dictionary = {}
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		out[str(rel)] = FileAccess.get_file_as_bytes("user://" + str(rel))
	return out


func _write_saves(keep: Dictionary) -> void:
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		if not keep.has(str(rel)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + str(rel)))
	for rel in keep.keys():
		var path: String = "user://" + str(rel)
		if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == keep[rel]:
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(keep[rel])
			f.close()


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed = true
		print("  FAIL ", label, ((" — " + detail) if detail != "" else ""))
