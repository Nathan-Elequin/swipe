extends SceneTree
## F9 Review Reel: the editor-suspend freeze, reproduced without the editor.
##
## In the Godot editor F9 is also "Suspend/Resume Embedded Project". The editor tells the
## running game about that shortcut over the debugger connection; the game then asks the
## editor to suspend it when F9 is pressed, and a suspended game runs no node. This probe
## plays both sides over a real debugger connection:
##
##   "editor"  a stand-in for the editor's debugger. It sends the game the same
##             "scene:setup_embedded_shortcuts" message the editor sends (F9 = suspend,
##             F10 = next frame), and when the game asks to be suspended it answers
##             "scene:suspend_changed [true]" exactly as the editor does. If the game then
##             stays frozen for 5 s it resumes it, so the run can end.
##   "game"    the real game, started with --remote-debug pointing at the stand-in. It
##             presses F9, Space, Right, Left, T and Esc through the normal input path and
##             prints the stop after each, and the longest gap between two frames.
##
## Run the stand-in first (headless is fine), then the game in a window:
##   godot --headless --path . --script res://scripts/dev/review_reel_embed_probe.gd -- editor 6117
##   godot --path . --remote-debug tcp://127.0.0.1:6117 --script res://scripts/dev/review_reel_embed_probe.gd -- game on
## A third mode, "-- live", needs no stand-in: the plain game in a window, F9, then every
## key and a real mouse click on each bar button, printing the stop after each.
##   godot --path . --script res://scripts/dev/review_reel_embed_probe.gd -- live
## The last word is the reel's guard: "on" (normal), "late" (only checks when F9 is
## pressed, so the editor does suspend and the reel has to ask it to resume) or "off"
## (no guard: shows the freeze).

const REEL_PATH := "res://scripts/dev/review_reel.gd"
const SUSPEND_KEY := "editor/suspend_resume_embedded_project"
const NEXT_KEY := "editor/next_frame_embedded_project"

var main: Node
var _longest_gap: int = 0
var _watch_gap: bool = false
var _ticker: Ticker
var _window_keys: int = 0


## A plain always-running node. A suspended game runs no node at all, so the longest gap
## between two of its ticks is how long the game was frozen. (The SceneTree's own
## process_frame signal keeps firing while suspended, so it cannot be used for this.)
class Ticker extends Node:
	var last_ms: int = 0
	var longest_gap: int = 0
	var watching: bool = false
	var keys_seen: int = 0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_dt: float) -> void:
		var now: int = Time.get_ticks_msec()
		if watching and last_ms > 0:
			longest_gap = maxi(longest_gap, now - last_ms)
		last_ms = now

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed:
			keys_seen += 1

	func since_ms() -> int:
		return Time.get_ticks_msec() - last_ms


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "editor":
		await _editor(int(args[1]))
	elif args.size() >= 2 and args[0] == "game":
		await _game(args[1])
	elif args.size() >= 1 and args[0] == "live":
		await _live()
	else:
		print("EMBED_PROBE usage: -- editor <port>   or   -- game on|late|off   or   -- live")
	quit(0)


## --- the stand-in editor ---

func _say(line: String) -> void:
	print("EDITOR %6d ms  %s" % [Time.get_ticks_msec(), line])


func _editor(port: int) -> void:
	var server := TCPServer.new()
	if server.listen(port, "127.0.0.1") != OK:
		_say("could not listen on port %d" % port)
		return
	_say("listening on 127.0.0.1:%d" % port)
	var peer: StreamPeerTCP = null
	var end_ms: int = Time.get_ticks_msec() + 180000
	while peer == null and Time.get_ticks_msec() < end_ms:
		await process_frame
		if server.is_connection_available():
			peer = server.take_connection()
	if peer == null:
		_say("no game connected")
		return
	_say("the game connected")
	var thread_id: int = 1
	var sent_setup := false
	var suspended := false
	var suspended_at: int = 0
	var requests := 0
	var buf := PackedByteArray()
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var n: int = peer.get_available_bytes()
		if n > 0:
			var got: Array = peer.get_data(n)
			if int(got[0]) == OK:
				buf.append_array(got[1])
		## Packets: 4 bytes of length, then one encoded Array [message, thread id, data].
		while buf.size() >= 4:
			var size: int = buf.decode_u32(0)
			if buf.size() < 4 + size:
				break
			var msg: Variant = bytes_to_var(buf.slice(4, 4 + size))
			buf = buf.slice(4 + size)
			if typeof(msg) != TYPE_ARRAY or (msg as Array).size() != 3:
				continue
			var what := str(msg[0])
			if typeof(msg[1]) == TYPE_INT:
				thread_id = int(msg[1])
			if what == "request_embed_suspend_toggle":
				requests += 1
				suspended = not suspended
				suspended_at = Time.get_ticks_msec()
				_say("the game asked: request_embed_suspend_toggle  ->  answering scene:suspend_changed [%s]" % str(suspended))
				_send(peer, "scene:suspend_changed", thread_id, [suspended])
			elif what == "request_embed_next_frame":
				_say("the game asked: request_embed_next_frame (left alone)")
			elif what == "reel_probe:line":
				_say("game says: " + str((msg[2] as Array)[0]))
		if not sent_setup:
			sent_setup = true
			## What GameViewDebugger sends at session start: each shortcut as [physical?, key].
			var shortcuts := {SUSPEND_KEY: [true, KEY_F9], NEXT_KEY: [true, KEY_F10]}
			## The editor also says which Game view mode is on. 0 is "Input": the game takes
			## the keys and the mouse. (Without this the engine assumes "select 2D nodes" and
			## keeps input away from the game after any resume.)
			_send(peer, "scene:runtime_node_select_set_type", thread_id, [0])
			_send(peer, "scene:setup_embedded_shortcuts", thread_id, [shortcuts])
			_say("sent scene:setup_embedded_shortcuts (F9 = suspend, F10 = next frame)")
		if suspended and Time.get_ticks_msec() - suspended_at > 5000:
			suspended = false
			_say("the game has been suspended for 5 s with no word from it: FROZEN. Resuming it so the run can end.")
			_send(peer, "scene:suspend_changed", thread_id, [false])
	_say("the game disconnected. Suspend requests received: %d" % requests)
	print("EMBED_PROBE_EDITOR_DONE requests=%d" % requests)


func _send(peer: StreamPeerTCP, message: String, thread_id: int, data: Array) -> void:
	peer.put_var([message, thread_id, data])


## --- the game ---

func _line(text: String) -> void:
	print("GAME   %6d ms  %s" % [Time.get_ticks_msec(), text])
	if EngineDebugger.is_active():
		EngineDebugger.send_message("reel_probe:line", [text])


func _game(mode: String) -> void:
	var reel_script: Script = load(REEL_PATH) as Script
	reel_script.embed_guard_mode = 2 if mode == "on" else (1 if mode == "late" else 0)
	change_scene_to_file("res://scenes/main.tscn")
	for i in 1800:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and ("home_cabin" in m) and m.home_cabin != null:
			main = m
			break
	await _secs(1.5)
	var reel: Node = root.get_node_or_null("ReviewReel")
	## Added last, so it hears each key before anything can consume it.
	_ticker = Ticker.new()
	_ticker.name = "ProbeTicker"
	root.add_child(_ticker)
	root.window_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed:
			_window_keys += 1)
	await process_frame
	_line("guard mode: %s. Debugger attached: %s. Reel attached: %s" % [mode, str(EngineDebugger.is_active()), str(reel != null)])
	if reel == null:
		return
	_line("window_input listeners: " + _describe_listeners())
	_line("suspend shortcuts the reel has switched off so far: %d" % int(reel.embed_guard_hits))

	_ticker.watching = true
	_ticker.longest_gap = 0
	await _key(KEY_F9)
	await _secs(1.0)
	_line("1 s after F9: %s. Nodes last ran %d ms ago%s" % [_state(reel), _ticker.since_ms(), "  <-- FROZEN" if _ticker.since_ms() > 500 else ""])
	## Stay here long enough for a freeze to show (the stand-in gives up after 5 s).
	await _secs(7.0)
	_ticker.watching = false
	_longest_gap = maxi(_ticker.longest_gap, _ticker.since_ms())
	_line("longest time the game ran no node in the 8 s after F9: %d ms%s" % [_longest_gap, "  <-- the game was FROZEN" if _longest_gap > 1000 else "  (never frozen)"])
	_line("suspend shortcuts switched off: %d. Times the reel asked the editor to resume: %d" % [int(reel.embed_guard_hits), int(reel.embed_rescues)])
	_line("window_input listeners now: " + _describe_listeners())
	await _settle(reel)
	_line("stop 1 staged: %s" % _state(reel))
	for step in [["Space", KEY_SPACE], ["Right", KEY_RIGHT], ["Left", KEY_LEFT]]:
		await _key(int(step[1]))
		await _settle(reel)
		_line("after %s: %s" % [str(step[0]), _state(reel)])
	await _key(KEY_T)
	await _secs(0.3)
	_line("after T: bar on top = %s" % str(reel.bar_on_top))
	await _key(KEY_ESCAPE)
	await _secs(2.5)
	_line("after Esc: %s" % _state(reel))
	print("EMBED_PROBE_GAME_DONE mode=%s longest_gap_ms=%d guard_hits=%d rescues=%d" % [mode, _longest_gap, int(reel.embed_guard_hits), int(reel.embed_rescues)])


func _state(reel: Node) -> String:
	return "reel active=%s stop=%d of %d (keys so far: %d reached the window, %d heard by the reel)" % [str(reel.active), int(reel.index) + 1, reel.stops.size(), _window_keys, int(reel.keys_heard)]


## What is connected to the root window's window_input, and what each has bound.
func _describe_listeners() -> String:
	var rows: Array = []
	for conn in root.get_signal_connection_list("window_input"):
		var fn: Callable = conn.get("callable", Callable())
		var row := str(fn)
		if fn.is_custom():
			var bound: Array = fn.get_bound_arguments()
			if bound.size() == 1 and typeof(bound[0]) == TYPE_DICTIONARY:
				row += " bound " + str((bound[0] as Dictionary).keys())
		rows.append(row)
	return "none" if rows.is_empty() else " | ".join(rows)


func _settle(reel: Node) -> void:
	var end_ms: int = Time.get_ticks_msec() + 40000
	await _secs(0.2)
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		if not bool(reel.active) or not bool(reel._running):
			return


func _key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame
		await process_frame


func _secs(s: float) -> void:
	var end_ms: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		await process_frame


## --- live: the plain game in a window, keys and real clicks ---

func _live() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for i in 1800:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and ("home_cabin" in m) and m.home_cabin != null:
			main = m
			break
	await _secs(1.5)
	var reel: Node = root.get_node_or_null("ReviewReel")
	_ticker = Ticker.new()
	_ticker.name = "ProbeTicker"
	root.add_child(_ticker)
	await process_frame
	_line("LIVE windowed run, no editor. Window %s. Debugger attached: %s. Reel attached: %s" % [str(root.size), str(EngineDebugger.is_active()), str(reel != null)])
	if reel == null:
		print("F9_LIVE_FAIL no reel")
		return
	_line("window_input listeners: " + _describe_listeners())
	var ok := true
	var want: Array = []
	_ticker.watching = true
	await _key(KEY_F9)
	await _settle(reel)
	ok = _live_line(reel, "F9 (key)", 1, true) and ok
	await _key(KEY_SPACE)
	await _settle(reel)
	ok = _live_line(reel, "Space (key)", 2, true) and ok
	await _key(KEY_RIGHT)
	await _settle(reel)
	ok = _live_line(reel, "Right (key)", 3, true) and ok
	await _key(KEY_LEFT)
	await _settle(reel)
	ok = _live_line(reel, "Left (key)", 2, true) and ok
	var top_before: bool = bool(reel.bar_on_top)
	await _key(KEY_T)
	await _secs(0.4)
	_line("after T (key): bar on top %s -> %s" % [str(top_before), str(reel.bar_on_top)])
	ok = ok and bool(reel.bar_on_top) != top_before
	await _mouse_click(reel, "next")
	await _settle(reel)
	ok = _live_line(reel, "click on Next", 3, true) and ok
	await _mouse_click(reel, "next")
	await _settle(reel)
	ok = _live_line(reel, "click on Next", 4, true) and ok
	await _mouse_click(reel, "prev")
	await _settle(reel)
	ok = _live_line(reel, "click on Prev", 3, true) and ok
	await _mouse_click(reel, "replay")
	await _settle(reel)
	ok = _live_line(reel, "click on Replay FX", 3, true) and ok
	top_before = bool(reel.bar_on_top)
	await _mouse_click(reel, "move")
	await _secs(0.4)
	_line("after click on Move Bar: bar on top %s -> %s" % [str(top_before), str(reel.bar_on_top)])
	ok = ok and bool(reel.bar_on_top) != top_before
	## Keys pressed while a stop is still being set up: the last one wins, promptly.
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	await _settle(reel)
	ok = _live_line(reel, "Right x3 pressed fast, mid set-up", 6, true) and ok
	await _key(KEY_ESCAPE)
	await _secs(3.0)
	ok = _live_line(reel, "Esc (key)", 6, false) and ok
	## Open again and leave with the Exit button.
	await _key(KEY_F9)
	await _settle(reel)
	ok = _live_line(reel, "F9 again (key)", 1, true) and ok
	await _mouse_click(reel, "exit")
	await _secs(3.0)
	ok = _live_line(reel, "click on Exit", 1, false) and ok
	_ticker.watching = false
	_line("longest time the game ran no node during all of that: %d ms" % _ticker.longest_gap)
	print("F9_LIVE_OK" if ok else "F9_LIVE_FAIL")


func _live_line(reel: Node, what: String, want_stop: int, want_active: bool) -> bool:
	var got_stop: int = int(reel.index) + 1
	var good: bool = bool(reel.active) == want_active and (not want_active or got_stop == want_stop)
	var title := ""
	if bool(reel.active) and int(reel.index) >= 0 and int(reel.index) < reel.stops.size():
		title = str((reel.stops[int(reel.index)] as Dictionary).get("title", ""))
	_line("after %s: reel on=%s, stop %d of %d %s  [%s]" % [what, str(reel.active), got_stop, reel.stops.size(), ("\"" + title + "\"") if title != "" else "", "ok" if good else "WRONG, wanted stop %d on=%s" % [want_stop, str(want_active)]])
	return good


## A real mouse press and release at the middle of a bar button, through the same path
## the operating system's mouse takes.
func _mouse_click(reel: Node, id: String) -> void:
	var btn: Control = reel.bar_button(id)
	if btn == null:
		_line("no button " + id)
		return
	var at: Vector2 = root.get_final_transform() * btn.get_global_rect().get_center()
	_line("mouse click at %s (the middle of %s, \"%s\")" % [str(at.round()), btn.name, (btn as Button).text])
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await process_frame
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await process_frame
		await process_frame
