extends CanvasLayer
## F9 Review Reel. Dev only: main.gd loads this by path, never in a web build.
##
## F9 anywhere in a play session steps through a playlist of real game states, one after
## another, with a slim caption bar that says what to look at. The stops are data in
## review_reel_playlist.gd; this file only knows how to stage a scene and run a step.
## Ctrl+F9 loads review_reel_will_unlock_playlist.gd: Slice 5 stuck helper first (silent
## pulse, opt-in hint, Help Level), then Slice 3 danger / Delve Again (wheel skull, lethal
## Take, defeat UI), then Slice 1 Will/Lantern (cabin ledger + Will cover, Shadow Abyss
## Lantern map tip, locked rest arch, Rest Will tags, homecoming tally, area unlock reveal,
## continue-mission) — then appends Slice 2 Causal Clarity stops from
## review_reel_causal_clarity_playlist.gd (card text, first/repeat On-Spin chains, impact
## freeze), then Slice 7 feel stops (eye-flow, hover pop, Full-Block, Will glint), then
## Domino-beat 3-step chain stops (pulse → arc → rising pitch; first / repeat / Reduce Motion),
## then Smooth Easing stops when present (loot flyer, Will tally, Rest soup/rope, Reduce Motion).
## then the 3 Laws of the Wheel rules-card stop (review_reel_laws_playlist.gd).
## Ctrl+Shift+F9 loads the Slice 4 tutorial guided playlist
## (review_reel_tutorial_playlist.gd): remaining teaching beats + pop-in sample.
##
## Keys while the reel is up (all swallowed here, so Space never Spins):
##   Space / Right  next stop      Left  previous stop     R  replay this stop's FX
##   T  move the bar top/bottom    Esc or F9  leave
## The bar also has a button for each: Prev, Next, Replay FX, Move Bar, Exit.
##
## F9 in the Godot editor. The editor's own shortcut for "Suspend/Resume Embedded
## Project" is F9 too. The game-side debugger listens for it on the root window and asks
## the editor to suspend the game, and a suspended game runs no node at all: no keys, no
## clicks, no frames. So F9 opened the reel and froze it in the same breath. The reel
## takes that one shortcut out of the debugger's list (see _guard_editor_suspend), and if
## the suspend still gets through as the reel opens it asks the editor to resume. The
## Game view's Suspend button and the Next Frame key (F10) are left alone.
##
## The bar never sits on the game. On a fight stop with the bar at the bottom, the whole
## game screen ends where the bar begins (as if the window were that much shorter), so the
## leather hotbar and the Feedback button stand clear above it. T, a stop that is not a
## fight, and leaving all give the game its full height back.
##
## Save safety. On entry every file under user:// is copied to user://_review_reel_backup
## (manifest written last). On exit the game scene is unloaded, the files are put back
## byte for byte, and the game is loaded again, so it lands on the Title with nothing the
## stops did left in memory or on disk. If the game is killed while the reel is up, the
## next boot finds the manifest and puts the files back before anything reads them.

signal stop_settled(index: int, ok: bool, error: String)
signal replay_finished(index: int, error: String)
signal saves_restored
signal left

const WILL_RULES := preload("res://scripts/will_rules.gd")
const SELF_PATH := "res://scripts/dev/review_reel.gd"
const PLAYLIST_PATH := "res://scripts/dev/review_reel_playlist.gd"
const WILL_UNLOCK_PLAYLIST_PATH := "res://scripts/dev/review_reel_will_unlock_playlist.gd"
const TUTORIAL_PLAYLIST_PATH := "res://scripts/dev/review_reel_tutorial_playlist.gd"
## Slice 2 Causal Clarity stops — appended after Will unlock on Ctrl+F9.
const CAUSAL_CLARITY_PLAYLIST_PATH := "res://scripts/dev/review_reel_causal_clarity_playlist.gd"
## Slice 7 feel stops — eye-flow, hover pop, Full-Block, Will glint.
const SLICE7_PLAYLIST_PATH := "res://scripts/dev/review_reel_slice7_playlist.gd"
## Domino-beat 3-step chain stops — appended after Slice 7.
const DOMINO_BEAT_PLAYLIST_PATH := "res://scripts/dev/review_reel_domino_beat_playlist.gd"
## Optional Smooth Easing stops — appended when the file exists (never preloaded from runtime game code).
const SMOOTH_EASING_PLAYLIST_PATH := "res://scripts/dev/review_reel_smooth_easing_playlist.gd"
## 3 Laws of the Wheel — one rules-drawer stop, appended last on Ctrl+F9.
const LAWS_PLAYLIST_PATH := "res://scripts/dev/review_reel_laws_playlist.gd"
## Matchup Mode shell — one stop after Laws when present.
const MATCHUP_PLAYLIST_PATH := "res://scripts/dev/review_reel_matchup_playlist.gd"
const MAIN_SCENE := "res://scenes/main.tscn"
const NODE_NAME := "ReviewReel"
const BACKUP_DIR := "user://_review_reel_backup"
const MANIFEST := "user://_review_reel_backup/manifest.json"
## Not saves: the running log, and caches the engine rewrites as it likes.
const SKIP_DIRS := ["logs", "shader_cache", "vulkan", "_review_reel_backup"]
const LEGEND := "Space / → Next  ·  ← Prev  ·  R Replay FX  ·  T Move Bar  ·  Esc Exit"

const OAK := Color("1a110a")
const OAK_LIGHT := Color("3a2616")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const CREAM := Color("ead9b5")
const WARN := Color("ff9d7a")
const BAR_LAYER := 512
## A key pressed while a stop is still being staged cuts that stop short. If the stop is
## hung inside the game and has not let go after this long, it is abandoned.
const NAV_GRACE_MS := 1500
## The editor setting the game-side debugger listens for (Godot: scene_debugger.cpp).
const EDITOR_SUSPEND_KEY := "editor/suspend_resume_embedded_project"
## Dev probe only. 2 = normal. 1 = only look for the editor's shortcut when F9 is pressed
## (shows the "ask the editor to resume" rescue). 0 = leave the shortcut alone (shows the
## freeze this guards against).
static var embed_guard_mode: int = 2

var main: Node = null
var active: bool = false
var index: int = -1
var stops: Array = []
## Which playlist enter() loads. F9 uses the default; Ctrl+F9 uses Will unlock.
var playlist_path: String = PLAYLIST_PATH
var bar_on_top: bool = false
## What the stop on screen came to: for the bar and for the selftest.
var stop_ok: bool = false
var stop_error: String = ""
var stop_notes: Array = []
var replay_error: String = ""
var replay_busy: bool = false

## How many times the editor's F9 suspend shortcut was taken out of the debugger's list,
## and how many times the editor was asked to resume a game it had just suspended.
var embed_guard_hits: int = 0
var embed_rescues: int = 0
## Key presses the reel has heard (for the probes).
var keys_heard: int = 0
var _guard_ms: int = 0
var _rescue_until_ms: int = 0
var _tick_ms: int = 0
var _draws_since_tick: int = 0

var _want: int = 0
var _running: bool = false
var _run_ms: int = 0
## When a key asked for a stop while another was still being staged (0 = none waiting).
var _nav_ms: int = 0
## The stop on screen was cut short by a key; stage it again even if it is the one wanted.
var _redo: bool = false
## A key cut the last stop short: something of it (an item mid-use) may still be in
## flight, so the next staging first gives the game a moment to land.
var _settle_first: bool = false
## A cabin thing the reel is hovering (hover_spot), so it can let go of it.
var _hovered: Object = null
var _leaving: bool = false
var _gen: int = 0
var _fx_gen: int = 0
var _cycle_i: int = 0
## The rest-room stop on screen (empty when the stop is not the rest room), and where
## Sprout stands on its rail.
var _rest_stop: Dictionary = {}
var _rail_here: int = 0
## When true, `_apply_rest_mode` keeps the next arch shut (Will unlock tip on hover).
var _rest_locked_arch: bool = false
## Rest stop with a wall to show (Bosses beaten and waiting, a score): the rows of who
## waits below, which state of its tour R shows next, and whether the reel opened an outing.
var _rest_waiting: Array = []
var _rest_tour: int = 0
var _rest_outing: bool = false
## The Biome Entry Splash the reel put up (null when the stop on screen is not one), and
## which of the stop's `sets` it shows.
var _splash: Node = null
var _splash_set: int = 0
var _scene_path: String = MAIN_SCENE
## How many px the game screen is held off the bottom edge right now (0 = untouched), the
## game it was done to, and that game's own bottom offset to give back.
var _lift: float = 0.0
var _lift_main: Node = null
var _lift_base: float = 0.0

var _bar: PanelContainer
var _title: Label
var _legend: Label
var _look: Label
var _buttons: Dictionary = {}


## --- hook from main.gd ---

## Called at the top of Main._ready, before any save is read.
static func attach(p_main: Node) -> void:
	recover_saves()
	if p_main == null or not p_main.is_inside_tree():
		return
	var tree: SceneTree = p_main.get_tree()
	var reel: Node = tree.root.get_node_or_null(NODE_NAME)
	if reel == null:
		reel = (load(SELF_PATH) as Script).new()
		reel.name = NODE_NAME
		## The root is still adding the game scene: join it once that is done.
		tree.root.add_child.call_deferred(reel)
	reel.bind(p_main)


func bind(p_main: Node) -> void:
	main = p_main
	if p_main != null and str(p_main.scene_file_path) != "":
		_scene_path = str(p_main.scene_file_path)


func _init() -> void:
	layer = BAR_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_build_bar()
	_tick_ms = Time.get_ticks_msec()
	if not RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.connect(_on_frame_pre_draw)
	if embed_guard_mode >= 2:
		_guard_editor_suspend()


## --- the editor's own F9 ---

## Take F9 out of the game-side debugger's embedded shortcuts. Returns how many live F9
## suspend shortcuts were found (0 when there was nothing to do).
##
## The debugger connects root.window_input to its own handler with one bound Dictionary:
## {"editor/suspend_resume_embedded_project": Shortcut, "editor/next_frame_embedded_project":
## Shortcut}. The handler reads that Dictionary on every key. Erasing the suspend entry
## switches off exactly that shortcut for this run; Next Frame stays. If the entry cannot
## be erased, the handler is disconnected instead. Nothing else on the signal is touched.
func _guard_editor_suspend() -> int:
	if not is_inside_tree() or embed_guard_mode <= 0:
		return 0
	var win: Window = get_tree().root
	var found := 0
	for conn in win.get_signal_connection_list("window_input"):
		var fn: Callable = conn.get("callable", Callable())
		if not fn.is_valid() or not fn.is_custom():
			continue
		var bound: Array = fn.get_bound_arguments()
		if bound.size() != 1 or typeof(bound[0]) != TYPE_DICTIONARY:
			continue
		var keys: Dictionary = bound[0]
		if not keys.has(EDITOR_SUSPEND_KEY) or not _is_f9_shortcut(keys[EDITOR_SUSPEND_KEY]):
			continue
		found += 1
		if not keys.is_read_only():
			keys.erase(EDITOR_SUSPEND_KEY)
		## Read it back from the signal itself: is the entry really gone?
		var still := false
		for again in win.get_signal_connection_list("window_input"):
			var fn2: Callable = again.get("callable", Callable())
			if fn2 == fn:
				var b2: Array = fn2.get_bound_arguments()
				still = b2.size() == 1 and typeof(b2[0]) == TYPE_DICTIONARY and (b2[0] as Dictionary).has(EDITOR_SUSPEND_KEY)
		if still:
			win.disconnect("window_input", fn)
	if found > 0:
		embed_guard_hits += found
		print("Review Reel: F9 belongs to the reel in this run. The editor's F9 \"Suspend Embedded Project\" shortcut is switched off for the game window; the Game view's Suspend button still works.")
	return found


func _is_f9_shortcut(sc: Variant) -> bool:
	if not (sc is Shortcut):
		return false
	var ev := InputEventKey.new()
	ev.keycode = KEY_F9
	ev.physical_keycode = KEY_F9
	ev.pressed = true
	return (sc as Shortcut).matches_event(ev)


## Runs on every drawn frame, even while the editor has the game suspended (a suspended
## game still draws; it just runs no node). If frames go by with no _process right after
## F9 was pressed, the editor suspended the game: ask it to resume, once.
func _on_frame_pre_draw() -> void:
	if _rescue_until_ms == 0:
		return
	var now: int = Time.get_ticks_msec()
	if now > _rescue_until_ms:
		_rescue_until_ms = 0
		return
	_draws_since_tick += 1
	if _draws_since_tick < 6 or now - _tick_ms < 250:
		return
	_rescue_until_ms = 0
	embed_rescues += 1
	if EngineDebugger.is_active():
		EngineDebugger.send_message("request_embed_suspend_toggle", [])
	print("Review Reel: the editor's F9 shortcut suspended the game as the reel opened; asked the editor to resume it.")


## --- keys ---

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	var code: int = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	if k.pressed and not k.echo:
		keys_heard += 1
	if code == KEY_F9 and not k.shift_pressed and k.pressed and not k.echo:
		## The debugger heard this same key a moment ago if its shortcut was still live:
		## the editor is about to suspend the game. Be ready to ask it to resume.
		if _guard_editor_suspend() > 0:
			_rescue_until_ms = Time.get_ticks_msec() + 3000
			_draws_since_tick = 0
	if not active:
		## Shift+F9 stays with the text audit. Ctrl+F9 is Will unlock.
		## Ctrl+Shift+F9 is the Slice 4 tutorial guided reel.
		if code == KEY_F9:
			if k.shift_pressed and not k.ctrl_pressed:
				return
			get_viewport().set_input_as_handled()
			if k.pressed and not k.echo and not _leaving:
				if k.ctrl_pressed and k.shift_pressed:
					enter_tutorial()
				elif k.ctrl_pressed:
					enter_will_unlock()
				elif not k.shift_pressed:
					enter()
		return
	if code == KEY_F9 and k.shift_pressed and not k.ctrl_pressed:
		return
	if code not in [KEY_SPACE, KEY_RIGHT, KEY_LEFT, KEY_R, KEY_T, KEY_ESCAPE, KEY_F9]:
		return
	## Press, repeat and release are all ours, so nothing under the bar acts on them.
	get_viewport().set_input_as_handled()
	if not k.pressed or k.echo:
		return
	match code:
		KEY_SPACE, KEY_RIGHT:
			next()
		KEY_LEFT:
			prev()
		KEY_R:
			replay()
		KEY_T:
			move_bar()
		KEY_ESCAPE, KEY_F9:
			leave()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	_tick_ms = now
	_draws_since_tick = 0
	## The editor sets its shortcuts up a little after the game starts, so keep looking.
	if embed_guard_mode >= 2 and now - _guard_ms >= 500:
		_guard_ms = now
		_guard_editor_suspend()
	if not active:
		return
	## A stop that is hung inside the game must not block the stop a key asked for.
	if _running and _nav_ms > 0 and now - _nav_ms > NAV_GRACE_MS:
		_gen += 1
		_fx_gen += 1
		_running = false
		_start_run()
	## Stay the last node under the root: input reaches the last node first.
	var p: Node = get_parent()
	if p != null and get_index() != p.get_child_count() - 1:
		p.move_child(self, -1)
	## The title and the cabin pause the game; a staged stop must keep moving.
	if get_tree().paused:
		get_tree().paused = false
	## A caption that wraps makes the bar taller; keep it hugging its edge.
	_fit_bar()
	_sync_lift()
	_keep_rest_rail()


func toggle() -> void:
	if active:
		leave()
	else:
		enter()


## Ctrl+F9: Slice 5 stuck helper, Slice 3 / Will unlock, Causal Clarity, Slice 7, Domino-beat, Laws.
func enter_will_unlock() -> void:
	playlist_path = WILL_UNLOCK_PLAYLIST_PATH
	enter()


## Ctrl+Shift+F9: Slice 4 shortened tutorial beats + pop-in sample.
func enter_tutorial() -> void:
	playlist_path = TUTORIAL_PLAYLIST_PATH
	enter()


## --- in and out ---

func enter() -> void:
	if active or _leaving or not _main_ok():
		return
	if playlist_path.strip_edges() == "":
		playlist_path = PLAYLIST_PATH
	stops = _load_stops()
	if stops.is_empty():
		push_warning("Review Reel: the playlist is empty.")
		playlist_path = PLAYLIST_PATH
		return
	if not snapshot_saves():
		push_warning("Review Reel: could not back the save up, so it will not start.")
		playlist_path = PLAYLIST_PATH
		return
	active = true
	visible = true
	index = -1
	_gen += 1
	## The stops write nothing a player would keep, and send no play data.
	if main.home_cabin != null and "_persist_writes" in main.home_cabin:
		main.home_cabin._persist_writes = false
	if main.playtest_telemetry != null and "_enabled" in main.playtest_telemetry:
		main.playtest_telemetry._enabled = false
	_mute_lessons()
	_place_bar()
	_go(0)


func leave() -> void:
	if not active or _leaving:
		return
	_leaving = true
	active = false
	_gen += 1
	_fx_gen += 1
	visible = false
	playlist_path = PLAYLIST_PATH
	_sync_lift()
	## Drop stuck helper chrome so a hint/lamp/pulse cannot linger after Exit.
	if _main_ok() and main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	var tree: SceneTree = get_tree()
	tree.paused = false
	if _main_ok() and main.ability_slash != null and main.ability_slash.has_method("abort_all"):
		main.ability_slash.abort_all()
	## Take the game down first, so nothing of it is left to write after the files go back.
	var path: String = _scene_path
	main = null
	if tree.current_scene != null:
		tree.unload_current_scene()
	else:
		var m: Node = tree.root.get_node_or_null("Main")
		if m != null:
			m.free()
	await tree.process_frame
	await tree.process_frame
	restore_saves()
	saves_restored.emit()
	tree.paused = false
	tree.change_scene_to_file(path)
	_running = false
	_nav_ms = 0
	_redo = false
	_hovered = null
	_splash = null
	replay_busy = false
	_leaving = false
	left.emit()


func next() -> void:
	if active:
		_go(wrapi(_want + 1, 0, stops.size()))


func prev() -> void:
	if active:
		_go(wrapi(_want - 1, 0, stops.size()))


func goto_stop(i: int) -> void:
	if active:
		_go(clampi(i, 0, stops.size() - 1))


func move_bar() -> void:
	bar_on_top = not bar_on_top
	_place_bar()
	_sync_lift()


func replay() -> void:
	if not active or _running or index < 0:
		return
	_run_replay(index, true)


## --- the stop runner ---

func _go(i: int) -> void:
	_want = i
	if _running:
		## A stop is still being staged. Cut its steps short so the runner moves straight
		## on to the stop asked for, and show that stop's name at once so the key is seen.
		_fx_gen += 1
		_redo = true
		_settle_first = true
		if _nav_ms == 0:
			_nav_ms = Time.get_ticks_msec()
		## Update the whole caption now (title + look) so a mid-stage cut never
		## leaves the previous stop's "look" line on the bar.
		if i >= 0 and i < stops.size():
			index = i
			_paint_bar(stops[i], "")
		return
	_start_run()


func _start_run() -> void:
	_running = true
	_gen += 1
	var gen: int = _gen
	var first := true
	while active and gen == _gen and (first or _redo or _want != index):
		first = false
		_redo = false
		_nav_ms = 0
		_run_ms = Time.get_ticks_msec()
		await _show_stop(_want, gen)
	if gen == _gen:
		_running = false
		_nav_ms = 0


func _show_stop(i: int, gen: int) -> void:
	var stop: Dictionary = stops[i]
	_fx_gen += 1
	index = i
	stop_ok = false
	stop_error = ""
	stop_notes = []
	replay_error = ""
	_cycle_i = 0
	replay_busy = false
	## Clear leftover stuck pulse / lamp / hint from the previous stop (Cherry: hint
	## from stop 2 sat on top of Settings stop 3).
	if _main_ok() and main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	_paint_bar(stop, "")
	_sync_lift()
	var err: String = await _stage(stop, gen)
	if not active or gen != _gen:
		return
	## A key cut this stop short: say nothing about it, the runner is moving on.
	if _redo or _want != i:
		return
	stop_ok = err == ""
	stop_error = err
	_paint_bar(stop, err)
	## Caption bar layout can clear rest hover tips; re-pin a locked-arch tip after paint.
	if stop_ok and _rest_locked_arch:
		call_deferred("_keep_locked_arch_tip")
	stop_settled.emit(i, stop_ok, err)
	if stop_ok and bool(stop.get("auto", false)):
		_run_replay(i, false)


## `gen` is the run this staging belongs to (-1 = a replay, which has no run of its own).
## A staging whose run was abandoned stops touching the game at the next step.
func _stage(stop: Dictionary, gen: int = -1) -> String:
	if not _main_ok():
		return "the game is not loaded"
	var fx: int = _fx_gen
	await _quiesce()
	if not _main_ok():
		return "the game went away"
	if (gen >= 0 and gen != _gen) or not active:
		return ""
	var err := ""
	match str(stop.get("scene", "")):
		"fight":
			err = await _scene_fight(stop)
		"defeat":
			err = await _scene_defeat(stop)
		"rest":
			err = await _scene_rest(stop)
		"will_hall":
			err = await _scene_will_hall(stop)
		"cabin":
			err = await _scene_cabin(stop)
		"credits_hall":
			err = await _scene_credits_hall(stop)
		"unlock_reveal":
			err = await _scene_unlock_reveal(stop)
		"biome_splash":
			err = await _scene_biome_splash(stop)
		"tutorial":
			err = await _scene_tutorial(stop)
		_:
			err = "unknown scene '%s'" % str(stop.get("scene", ""))
	if err != "":
		return err
	if (gen >= 0 and gen != _gen) or not active:
		return ""
	return await _run_steps(stop.get("after", []), stop, fx)


func _run_replay(i: int, by_key: bool) -> void:
	var stop: Dictionary = stops[i]
	_fx_gen += 1
	var fx: int = _fx_gen
	replay_busy = true
	replay_error = ""
	var err := ""
	if _main_ok() and main.ability_slash != null and main.ability_slash.visible:
		## A cut-in in flight: stop it and let its last timer run out before the next one.
		main.ability_slash.abort_all()
		await _wait(0.5)
	if by_key and bool(stop.get("restage", false)) and fx == _fx_gen:
		err = await _stage(stop)
	if err == "" and fx == _fx_gen and active:
		err = await _run_steps(stop.get("replay", []), stop, fx)
	if fx != _fx_gen or not active:
		return
	replay_busy = false
	replay_error = err
	if err != "":
		_paint_bar(stop, stop_error if stop_error != "" else "replay: " + err)
	replay_finished.emit(i, err)


func _run_steps(steps: Array, stop: Dictionary, fx: int) -> String:
	for raw in steps:
		if fx != _fx_gen or not active or not _main_ok():
			return ""
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var step: Dictionary = raw
		var err: String = await _step(step, stop, fx)
		if err != "":
			return err
	return ""


func _step(step: Dictionary, stop: Dictionary, fx: int) -> String:
	match str(step.get("do", "")):
		"wait":
			await _wait(float(step.get("sec", 0.3)))
		"refresh":
			main._refresh()
			await _frames(2)
		"use_item":
			return await _do_use_item(str(step.get("id", "")))
		"call":
			var fn := str(step.get("fn", ""))
			if not main.has_method(fn):
				return "the game has no function '%s'" % fn
			var args: Array = []
			for a in step.get("args", []):
				args.append(_arg(a))
			if bool(step.get("wait", false)):
				await main.callv(fn, args)
			else:
				main.callv(fn, args)
		"set_seat":
			var seat: int = int(_arg(step.get("seat", "@face")))
			if seat < 0 or seat >= main.wheel.size():
				return "no such seat"
			var fields: Dictionary = step.get("fields", {})
			for key in fields.keys():
				main.wheel[seat][key] = _arg(fields[key])
			main.wheel[seat]["spin_locked"] = true
		"set_item":
			var it: Dictionary = _hand(str(step.get("id", "")))
			if it.is_empty():
				return "item '%s' is not in the hand" % str(step.get("id", ""))
			var item_fields: Dictionary = step.get("fields", {})
			for key in item_fields.keys():
				it[key] = _arg(item_fields[key])
			main._hotbar_sig = ""
		"hurt":
			return await _do_hurt(int(step.get("n", 1)))
		"slash":
			return await _do_slash(step.get("ids", []), fx)
		"pick2":
			return await _do_pick2(step.get("items", []))
		"rail_hop":
			return await _do_rail_hop(stop)
		"sign_cycle":
			return _do_sign_cycle(stop)
		"will_burst":
			return await _do_will_burst(str(step.get("id", "sledgehammer")), int(step.get("pts", 16)))
		"reduce_motion":
			return _do_set_reduce_motion(bool(step.get("on", true)))
		"hover_credit":
			return _do_hover_credit(str(step.get("id", "")))
		"hover_spot":
			return await _do_hover_spot(str(step.get("id", "")))
		"open_will":
			return await _do_open_will()
		"open_map_locked":
			return await _do_open_map_locked()
		"open_map_abyss_lantern":
			return await _do_open_map_abyss_lantern()
		"show_will_ledger":
			return await _do_show_will_ledger()
		"slice8_cabin":
			return await _do_slice8_cabin(str(step.get("pct", "0%")))
		"slice8_map":
			return await _do_slice8_map(str(step.get("pct", "0%")))
		"slice8_rest":
			return await _do_slice8_rest(str(step.get("pct", "0%")))
		"rest_will_tags":
			return await _do_rest_will_tags()
		"will_area_reveal":
			return await _do_will_area_reveal()
		"lock_next_arch":
			return await _do_lock_next_arch()
		"show_return_mission":
			return await _do_show_return_mission()
		"stuck_pulse":
			return await _do_stuck_pulse()
		"stuck_hint":
			return await _do_stuck_hint()
		"stuck_settings":
			return await _do_stuck_settings()
		"reveal_click":
			return await _do_reveal_click(int(step.get("n", 1)), fx)
		"rest_tour":
			return await _do_rest_tour(stop, fx)
		"splash_next":
			return await _do_splash_next(stop)
		"causal_reset_pace":
			return _do_causal_reset_pace()
		"causal_mark_chain_seen":
			return _do_causal_mark_chain_seen()
		"domino_mark_chain_seen":
			return _do_domino_mark_chain_seen()
		"domino_reduce_motion":
			return _do_domino_reduce_motion(bool(step.get("on", true)))
		"spin_onto":
			return await _do_spin_onto(str(step.get("id", "")))
		"open_rules":
			return await _do_open_rules()
		_:
			return "unknown step '%s'" % str(step.get("do", ""))
	return ""


## Slice 2 review helpers — keep combat_pace / slash familiarity ready for the stop.
func _do_causal_reset_pace() -> String:
	if not _main_ok():
		return "no main"
	if main.combat_pace != null and main.combat_pace.has_method("reset"):
		main.combat_pace.reset()
	if main.ability_slash != null and main.ability_slash.has_method("reset_slash_seen"):
		main.ability_slash.reset_slash_seen()
	stop_notes.append("Combat pace reset: next On-Spin chain uses the first-time clear path.")
	return ""


func _do_causal_mark_chain_seen() -> String:
	if not _main_ok():
		return "no main"
	if main.combat_pace == null:
		return "combat_pace missing"
	## Seed Hydra→Fairweather as already seen, then leave the chain closed so the
	## next real Spin begins clean and still matches the familiar signature.
	if main.combat_pace.has_method("reset"):
		main.combat_pace.reset()
	if main.ability_slash != null and main.ability_slash.has_method("reset_slash_seen"):
		main.ability_slash.reset_slash_seen()
	## Ability slash still needs each id "seen" for portrait speed; chain signature
	## drives inter-step pauses / arcs.
	if main.ability_slash != null and main.ability_slash.has_method("mark_slash_seen"):
		main.ability_slash.mark_slash_seen("hydra")
		main.ability_slash.mark_slash_seen("fairweather")
	if main.combat_pace.has_method("begin_chain"):
		main.combat_pace.begin_chain()
	if main.combat_pace.has_method("chain_step"):
		main.combat_pace.chain_step("hydra")
		main.combat_pace.chain_step("fairweather")
	if main.combat_pace.has_method("finish_chain"):
		main.combat_pace.finish_chain()
	stop_notes.append("Chain marked seen: On-Spin arcs/pauses should use the snappy repeat path.")
	return ""


## Seed Hydra→Fairweather→Poison Frog as already seen (domino 3-step signature).
func _do_domino_mark_chain_seen() -> String:
	if not _main_ok():
		return "no main"
	if main.combat_pace == null:
		return "combat_pace missing"
	if main.combat_pace.has_method("reset"):
		main.combat_pace.reset()
	if main.ability_slash != null and main.ability_slash.has_method("reset_slash_seen"):
		main.ability_slash.reset_slash_seen()
	if main.ability_slash != null and main.ability_slash.has_method("mark_slash_seen"):
		main.ability_slash.mark_slash_seen("hydra")
		main.ability_slash.mark_slash_seen("fairweather")
		main.ability_slash.mark_slash_seen("poison_frog")
	if main.combat_pace.has_method("begin_chain"):
		main.combat_pace.begin_chain()
	if main.combat_pace.has_method("chain_step"):
		main.combat_pace.chain_step("hydra")
		main.combat_pace.chain_step("fairweather")
		main.combat_pace.chain_step("poison_frog")
	if main.combat_pace.has_method("finish_chain"):
		main.combat_pace.finish_chain()
	stop_notes.append("3-step chain marked seen: pulses/arcs should use the snappy repeat path.")
	return ""


func _do_domino_reduce_motion(on: bool) -> String:
	if not _main_ok():
		return "no main"
	## JuiceCombat.reduce_motion_on reads settings_ui + home_cabin (and any
	## reduce_motion property on main). Set both so the whole On-Spin chain
	## skips anticipation + AbilityLink travel arcs in review and real play.
	if main.settings_ui != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = on
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = on
	if "reduce_motion" in main:
		main.reduce_motion = on
	stop_notes.append("Reduce Motion %s for this stop." % ("on" if on else "off"))
	return ""


## Real Spin onto a living catalog id (same path as a player Spin / every_card_lib).
## Keeps visual FX on so Nathan can watch first-time vs repeat chains.
func _do_spin_onto(card_id: String) -> String:
	if not _main_ok():
		return "no main"
	var id := card_id.strip_edges()
	if id == "":
		return "spin_onto needs an id"
	var seat: int = _seat_of(id)
	if seat < 0:
		return "monster '%s' is not on the wheel" % id
	## Staging locks numbers as if a Spin already landed — unlock for a real Spin.
	for i in main.wheel.size():
		if typeof(main.wheel[i]) == TYPE_DICTIONARY:
			main.wheel[i]["spin_locked"] = false
	main.facing_index = -1
	main.phase = "ready"
	## Review stops must show FX; never leave a prior QA instant flag on.
	if main.wheel_view != null and main.wheel_view.has_meta("qa_instant"):
		main.wheel_view.remove_meta("qa_instant")
	main._refresh()
	main.set_meta("qa_spin_idx", seat)
	await main._on_spin()
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	## Wait out slash / stack so the caption is not sitting on a mid-chain freeze.
	var t0: int = Time.get_ticks_msec()
	while _main_ok() and (
		_busy()
		or bool(main.get("_on_spin_stack_open"))
		or (main.ability_slash != null and main.ability_slash.visible)
	):
		if float(Time.get_ticks_msec() - t0) / 1000.0 > 45.0:
			return "spin onto '%s' timed out (stack still open)" % id
		await _frames(1)
	if not _main_ok():
		return "the game went away"
	if bool(main.get("_on_spin_stack_open")):
		return "On-Spin stack still open after spinning onto %s" % id
	stop_notes.append("Spun onto %s — watch the On-Spin chain." % id)
	return ""


## "@face", "@face+1", "@uid:<item>", "@pos:<item>" in a playlist become live values.
func _arg(v: Variant) -> Variant:
	if typeof(v) != TYPE_STRING:
		return v
	var s: String = v
	if not s.begins_with("@"):
		return v
	if s.begins_with("@face"):
		var n: int = main.wheel.size()
		var off: int = int(s.substr(5)) if s.length() > 5 else 0
		if n <= 0:
			return -1
		return wrapi(int(main.facing_index) + off, 0, n)
	if s.begins_with("@uid:"):
		return _uid_of(s.substr(5))
	if s.begins_with("@pos:"):
		var uid: int = _uid_of(s.substr(5))
		if uid >= 0 and main.has_method("_item_card_global"):
			return main._item_card_global(uid)
		return Vector2.INF
	return v


## --- scenes ---

## Live tutorial guide at a named beat. mode: guided (default) | popin | short.
func _scene_tutorial(stop: Dictionary) -> String:
	if not _main_ok():
		return "the game is not loaded"
	var mode: String = str(stop.get("mode", "guided")).strip_edges().to_lower()
	var beat: String = str(stop.get("beat", "B01")).strip_edges()
	if beat == "":
		return "no tutorial beat listed"
	## Leave any leftover fight/cabin chrome so the ambush board is clean.
	if main.has_method("_hide_cabin_for_run"):
		main._hide_cabin_for_run()
	## Must fully finalize the previous guide before restarting. close() alone starts a
	## 0.14s juice await that would hide the newly opened guide a few frames later.
	if main.tut != null and is_instance_valid(main.tut):
		if main.tut.has_method("close_now"):
			main.tut.close_now()
		elif main.tut.has_method("_close_finalize"):
			main.tut._close_finalize()
		elif main.tut.has_method("close"):
			main.tut.close()
			## Wait out the juice if we only have the animated close.
			for _wait_close in 30:
				await _frames(1)
				if not bool(main.tut.visible) and not bool(main.tut.get("_close_busy")):
					break
	main.in_tutorial = false
	## Extra frames so a cancelled close-juice coroutine cannot race the next open.
	await _frames(8)
	if not _main_ok():
		return "the game went away"
	match mode:
		"popin":
			if not main.has_method("_start_tutorial_popin"):
				return "the game has no pop-in tutorial start"
			main._start_tutorial_popin()
		"short":
			if not main.has_method("_start_tutorial_short"):
				return "the game has no short tutorial start"
			main._start_tutorial_short()
		_:
			if not main.has_method("_start_tutorial"):
				return "the game has no tutorial start"
			main._tut_short_next = false
			main._tut_popin_next = false
			main._start_tutorial()
	## Wait for Nib's guide to open on the ambush board and stay visible.
	var tut = null
	for _i in 120:
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		tut = main.tut
		if tut != null and is_instance_valid(tut) and bool(main.in_tutorial) and bool(tut.visible):
			## Confirm a late close juice did not immediately re-hide.
			await _frames(12)
			if not _main_ok():
				return "the game went away"
			tut = main.tut
			if tut != null and is_instance_valid(tut) and bool(tut.visible):
				break
			## Hidden again — restart once more with an instant close.
			if tut != null and tut.has_method("close_now"):
				tut.close_now()
			main.in_tutorial = false
			await _frames(4)
			match mode:
				"popin":
					main._start_tutorial_popin()
				"short":
					main._start_tutorial_short()
				_:
					main._tut_short_next = false
					main._tut_popin_next = false
					main._start_tutorial()
	if tut == null or not is_instance_valid(tut) or not bool(main.in_tutorial) or not bool(tut.visible):
		return "the tutorial did not open"
	if beat != "" and tut.has_method("jump_to_beat"):
		tut.jump_to_beat(beat)
		await _frames(8)
	## Finish typing so the bar shows the full line (not a truncated "Perfec").
	if tut.has_method("finish_typing"):
		tut.finish_typing()
	elif tut.has_method("_finish_type"):
		tut._finish_type()
	## Wait long enough that a delayed close (0.14s ≈ 9 frames at 60fps) would have fired.
	await _frames(24)
	if not _main_ok():
		return "the game went away"
	tut = main.tut
	if tut == null or not is_instance_valid(tut) or not bool(tut.visible):
		return "tutorial guide hid after restage (close race)"
	var landed: String = str(tut.beat_id)
	if landed != beat and not landed.begins_with(beat):
		## Branch beats (B27a) or B01-a may land on a sibling; still usable for review.
		if not landed.begins_with(beat.substr(0, mini(3, beat.length()))):
			return "tutorial landed on %s, wanted %s" % [landed, beat]
	## Pop-in toast should still be on for the sample stop.
	if mode == "popin" and not bool(tut.popin_mode):
		return "pop-in mode did not stick after restage"
	## Live check: non-blocking one-line toast, not the full Nib dialogue + Next.
	if mode == "popin":
		if tut.has_method("is_blocking_dialogue_panel") and bool(tut.is_blocking_dialogue_panel()):
			return "pop-in still showing blocking dialogue panel"
		if tut.has_method("is_popin_toast_visible") and not bool(tut.is_popin_toast_visible()):
			return "pop-in toast not visible (face/Next still up?)"
		var go = tut.get("_go")
		if go != null and bool(go.visible):
			return "pop-in Next button still visible"
		var face = tut.get("_face")
		if face != null and bool(face.visible):
			return "pop-in still showing full Nib face panel"
	return ""


## Slice 3: live defeat sequence (same play_sequence path as a real death).
func _scene_defeat(stop: Dictionary) -> String:
	_close_title_layers()
	if main.defeat_spotlight == null:
		return "defeat spotlight is missing"
	## Match a real death: clear mid-fight Nib tips / hover plates first.
	if main.has_method("_dismiss_overlays_for_defeat"):
		main._dismiss_overlays_for_defeat()
	var ui = main.defeat_spotlight
	if ui.has_method("configure_gains"):
		ui.configure_gains({
			"will_points": int(stop.get("will_points", 12)),
			"unlocks": stop.get("unlocks", ["Crystal Cavern"]),
		})
	if ui.has_method("configure_death_drama"):
		ui.configure_death_drama(0, "Dragon", "monster", [])
	if ui.has_method("configure_report"):
		ui.configure_report(["Verdant Hollow", "Fell to Dragon"])
	main.phase = "defeat"
	if ui.has_method("play_sequence"):
		## Same entrance as a real death — not debug_show_settled (skips the rise).
		if main.wheel_view != null and main.wheel_view.has_method("play_hero"):
			main.wheel_view.play_hero("death", 1, true)
		await ui.play_sequence(main.wheel_view, main.art)
	elif ui.has_method("debug_show_settled"):
		ui.debug_show_settled(main.wheel_view, main.art)
		await _frames(4)
	else:
		return "defeat spotlight has no play_sequence"
	if not ui.visible:
		return "defeat spotlight did not show"
	if ui.has_method("buttons_ready") and not ui.buttons_ready():
		return "defeat buttons are not live"
	if ui.has_method("gains_has_readable_plate") and not ui.gains_has_readable_plate():
		return "What You Gained has no readable parchment plate"
	return ""


func _scene_fight(stop: Dictionary) -> String:
	var monsters: Array = stop.get("monsters", [])
	var items: Array = stop.get("items", [])
	if monsters.is_empty():
		return "no monsters listed"
	for id in monsters:
		if not main.monsters_by_id.has(str(id)):
			return "monster '%s' is not in the catalog" % str(id)
	for id in items:
		if not main.items_by_id.has(str(id)):
			return "item '%s' is not in the catalog" % str(id)
	var face := str(stop.get("face", monsters[0]))
	var res := str(main.qa_staging_fight(monsters, face, items, true))
	if not res.begins_with("ok"):
		return "the fight did not stage (%s)" % res
	main.in_tutorial = false
	## A dungeon behind the fight is what gives the hand its leather belt.
	main.in_delve = true
	_put("_campaign_on", false)
	_put("_await_first_spin", false)
	main.hp = int(stop.get("hp", 6))
	main.blk = int(stop.get("blk", 0))
	main._sync_wheel_stats()
	var mhp: int = int(stop.get("monster_hp", 0))
	for i in main.wheel.size():
		if mhp > 0:
			main.wheel[i]["hp"] = mhp
			main.wheel[i]["hp_max"] = mhp
		## A real Spin locks the numbers in; without this the next refresh works them out afresh.
		main.wheel[i]["spin_locked"] = true
	var f: int = int(main.facing_index)
	if f >= 0 and f < main.wheel.size():
		_put("last_mob_hp", int(main.wheel[f].get("hp", 0)))
		_put("last_mob_atk", maxi(0, int(main.wheel[f].get("atk", 0))))
	var presets: Dictionary = stop.get("item_fields", {})
	for item_id in presets.keys():
		var it: Dictionary = _hand(str(item_id))
		if it.is_empty():
			return "item '%s' is not in the hand" % str(item_id)
		var fields: Dictionary = presets[item_id]
		for key in fields.keys():
			it[key] = _arg(fields[key])
	main._hotbar_sig = ""
	## An earlier stop may have Spun the wheel for real; turn it back to the enemy.
	if main.wheel_view != null and main.wheel_view.has_method("snap_to_index"):
		main.wheel_view.snap_to_index(f)
	main._refresh()
	main._layout_play_field()
	await _frames(4)
	## No dungeon behind this fight: a kill deals no loot and the wheel is not refilled.
	if not bool(stop.get("delve", true)):
		main.in_delve = false
		_put("_dev_session", true)
	if stop.has("endless_floor") and main.endless_hud != null:
		var n: int = int(stop.get("endless_floor", 1))
		main.endless_hud.show_floor(n, int(stop.get("endless_best", n)), false)
	if bool(stop.get("goal_ring", false)) and main.playtest_goal_icon != null:
		var commitment: Script = load("res://scripts/playtest_commitment.gd") as Script
		if commitment != null and main.playtest_goal_icon.has_method("apply_state"):
			main.playtest_goal_icon.apply_state(commitment.TIER_DEEPER, false, false, false)
			main.playtest_goal_icon.visible = true
	_put("_log_user_hid", false)
	_put("_log_open", true)
	main._sync_log_panel()
	main._layout_play_field()
	await _frames(4)
	if str(main.phase) != "fighting":
		return "the fight is not live (phase %s)" % str(main.phase)
	if main.wheel.size() != monsters.size():
		return "%d of %d monsters were seated" % [main.wheel.size(), monsters.size()]
	if main.hotbar.size() != items.size():
		return "%d of %d items reached the hotbar" % [main.hotbar.size(), items.size()]
	return ""


func _scene_rest(stop: Dictionary) -> String:
	var rx = main.rope_exit
	if rx == null:
		return "the rest room is missing"
	_close_title_layers()
	## Const playlist rows are read-only in Godot 4.7 — always copy before staging.
	var stop_live: Dictionary = stop.duplicate(true)
	var areas: Array = stop_live.get("areas", [])
	var here: int = clampi(int(stop_live.get("here", 0)), 0, maxi(0, areas.size() - 2))
	if areas.size() < 2:
		return "the stop lists fewer than two areas"
	## Locked-arch Will review: no floor haul shelf (matches a clean Will-on rest).
	var locked_next: bool = bool(stop_live.get("locked_next", false))
	main.in_tutorial = false
	main.in_delve = true
	_put("_campaign_on", false)
	main.phase = "rest"
	main.facing_index = -1
	main.dungeons_cleared = here + 1
	main.hotbar.clear()
	var loot_rows: Array = []
	if not locked_next:
		for id in stop_live.get("items", []):
			if not main.items_by_id.has(str(id)):
				return "item '%s' is not in the catalog" % str(id)
			main.hotbar.append(main._make_item(str(id)))
		if main.has_method("_rope_loot_rows"):
			loot_rows = main._rope_loot_rows()
	main._hotbar_sig = ""
	if main.overlay != null:
		main.overlay.visible = false
	if main.play_field != null:
		main.play_field.visible = false
	rx.z_index = 200
	rx.open_instant = true
	rx.open_exit(here + 1, loot_rows)
	rx.modulate.a = 1.0
	_rest_stop = stop_live
	_rail_here = here
	_rest_tour = 0
	_rest_locked_arch = locked_next
	var wall_err: String = _stage_rest_wall(stop_live)
	if wall_err != "":
		return wall_err
	_apply_rest_mode()
	if _rest_outing:
		main._refresh()
	await _frames(4)
	if not rx.visible:
		return "the rest room did not open"
	var rail = rx.get("_chain")
	if rail == null or not rail.visible:
		return "the compass rail is not showing"
	if locked_next:
		## Will-on rest hides the cabinet counter; floor haul stays empty for this stop.
		var chip_b = rx.get("_chip_biome")
		var chip_c = rx.get("_chip_count")
		if chip_b != null and bool(chip_b.visible):
			return "cabinet biome chip is still showing on a Will locked-arch stop"
		if chip_c != null and bool(chip_c.visible):
			return "cabinet count chip is still showing on a Will locked-arch stop"
	return ""


## Tell the rest room which area was cleared and which comes next, the way a story run does.
func _apply_rest_mode() -> void:
	var areas: Array = _rest_stop.get("areas", [])
	var here: int = clampi(_rail_here, 0, maxi(0, areas.size() - 1))
	var base: int = clampi(int(_rest_stop.get("here", 0)), 0, maxi(0, areas.size() - 2))
	var sign_i: int = (base + 1 + _cycle_i) % areas.size()
	var next_name: String = str(areas[sign_i]) if sign_i < areas.size() else "Crystal Cavern"
	var next_id: String = "b%d" % (sign_i + 1)
	## Locked-arch review stop: dead portal + real rope.shut.sub tip (not an open swirl).
	var locked: bool = _rest_locked_arch or bool(_rest_stop.get("locked_next", false))
	## Match live Will-on rest: hide cabinet counter chips (main.gd sets chip.hidden when Will is on).
	var chip: Dictionary = {
		"biome": str(areas[base]) if base < areas.size() else "Verdant Hollow",
		"n": 0 if locked else 2,
		"quota": 5,
		"next": next_name,
		"next_id": next_id,
		"next_area": next_name,
		"show_next": true,
		"portal_alive": not locked,
		"shut_key": "rope.shut.sub",
		"push_block_key": "nib.push_block.will",
		"chain": _chain_rows(areas, here),
		"hidden": locked,
		"show_proj": false,
		"haul_line": "",
	}
	main.rope_exit.apply_exit_mode(true, not locked, false, chip, false)


## The staged fight has no story run behind it, so whenever the game redraws the rest room
## it puts the rail away and blanks the sign. Put them back.
func _keep_rest_rail() -> void:
	if _rest_stop.is_empty() or _leaving or not _main_ok():
		return
	var rx = main.rope_exit
	if rx == null or not rx.visible or str(main.phase) != "rest":
		return
	var rail = rx.get("_chain")
	var want_locked: bool = _rest_locked_arch or bool(_rest_stop.get("locked_next", false))
	if rail != null and rail.stops.is_empty():
		_apply_rest_mode()
	elif want_locked and bool(rx.get("_portal_alive")):
		## Something woke the swirl; put the shut arch back for this review stop.
		_apply_rest_mode()
	## Same for who waits below: without a story run the game clears that list.
	if not _rest_waiting.is_empty() and rx.soup != null:
		var areas: Array = _rest_stop.get("areas", [])
		var nxt: int = clampi(int(_rest_stop.get("here", 0)) + 1, 0, maxi(0, areas.size() - 1))
		rx.soup.show_bosses(str(areas[nxt]) if not areas.is_empty() else "", _rest_waiting, 0)
		## The redraw built the panels anew: rest the mouse on the Boss again.
		if _rest_tour == 1 and not replay_busy and main.fly_tip != null and not main.fly_tip.visible:
			var list = rx.soup.get("_bosses")
			var panel: Control = list.find_child("BossRow_" + str(_rest_stop.get("hover", "")), true, false) as Control if list != null else null
			if panel != null:
				_point_mouse(panel.get_global_rect().get_center())


## A rest stop may name Bosses beaten on this outing ("beaten"), Bosses waiting in the next
## dungeon ("waiting") and a Dungeon Delve Score ("score"). The beaten ones and the score go
## through an outing held in memory, so the game itself hangs the trophies and shows the score.
func _stage_rest_wall(stop: Dictionary) -> String:
	_rest_waiting = []
	for id in stop.get("waiting", []):
		var row: Dictionary = main._monster_brief(str(id))
		if row.is_empty():
			return "monster '%s' is not in the catalog" % str(id)
		_rest_waiting.append(row)
	var beaten: Array = stop.get("beaten", [])
	for id in beaten:
		if not main.monsters_by_id.has(str(id)):
			return "monster '%s' is not in the catalog" % str(id)
	if beaten.is_empty() and not stop.has("score"):
		return ""
	_rest_outing = true
	_put("_outing", {"open": true, "bosses": [], "defeated_boss_ids": beaten.duplicate(),
		"moment": "", "delve_score": int(stop.get("score", 0))})
	_put("_soup_done", false)
	_put("_soup_cooking", false)
	return ""


## The Rest Area, one state per R: the room at rest, the mouse on a waiting Boss, then the
## soup bursting and its sparks rolling the Dungeon Delve Score up. The caption follows.
func _do_rest_tour(stop: Dictionary, fx: int) -> String:
	var rx = main.rope_exit
	if rx == null or not rx.visible or rx.soup == null:
		return "the rest room is not open"
	var looks: Array = stop.get("tour_looks", [])
	_rest_tour = (_rest_tour + 1) % 3
	if _look != null and _rest_tour < looks.size():
		_look.text = str(looks[_rest_tour])
		_fit_bar()
	var list = rx.soup.get("_bosses")
	match _rest_tour:
		0:
			_point_mouse(REST_WALL)
			await _frames(3)
		1:
			var id := str(stop.get("hover", ""))
			var panel: Control = list.find_child("BossRow_" + id, true, false) as Control if list != null else null
			if panel == null:
				return "'%s' is not on the waiting list" % id
			_point_mouse(panel.get_global_rect().get_center())
			await _frames(6)
			if fx != _fx_gen or not active or not _main_ok():
				return ""
			if main.fly_tip == null or not main.fly_tip.visible:
				return "hovering '%s' showed no pop-up" % id
		2:
			_point_mouse(REST_WALL)
			await _frames(3)
			if bool(main.get("_soup_cooking")) or bool(main.get("_soup_done")):
				return ""
			var add: int = maxi(1, int(stop.get("score_add", 12)))
			var bag: Dictionary = main.get("_outing")
			bag["delve_score"] = int(bag.get("delve_score", 0)) + add
			rx.arm_delve_jackpot(int(bag["delve_score"]))
			rx.soup.set("_score_sent", 0)
			rx.soup._soup_explosion()
			await _wait(0.35)
			if fx != _fx_gen or not active or not _main_ok():
				return ""
			rx.soup._pour_score()
			var pylon = rx.get("_delve_pylon")
			var end_ms: int = Time.get_ticks_msec() + 6000
			while Time.get_ticks_msec() < end_ms:
				await _frames(1)
				if fx != _fx_gen or not active or not _main_ok():
					return ""
				if pylon == null or (not pylon.is_armed() and not pylon.is_rolling()):
					break
	return ""


## Bare wall in the rest room: the mouse parked here hovers nothing.
const REST_WALL := Vector2(860, 300)

## Rest the real mouse on a point of the game screen, as a hand would.
func _point_mouse(at: Vector2) -> void:
	var win: Window = get_tree().root
	var ev := InputEventMouseMotion.new()
	ev.position = win.get_final_transform() * at
	ev.global_position = ev.position
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)


## The Biome Entry Splash, put up the way the game puts it up on entering an area: the
## game's own area name and dungeon number, the shared ambient kit, and the six monsters
## of the stop's first `set` standing in for the wheel ahead. Nothing here moves the
## mouse, and the splash is taken down again before any other stop is staged.
func _scene_biome_splash(stop: Dictionary) -> String:
	if not main.has_method("_campaign_splash_ctx") or main._campaign == null:
		return "the area splash is not in this build"
	_close_title_layers()
	main.phase = "title"
	main.in_delve = false
	main.in_tutorial = false
	_put("_campaign_on", false)
	_put("_outing", {})
	if main.overlay != null:
		main.overlay.visible = false
	_splash_set = 0
	return await _splash_show(stop)


func _splash_show(stop: Dictionary) -> String:
	var sets: Array = stop.get("sets", [])
	if sets.is_empty():
		return "the stop names no area and monsters"
	var one: Dictionary = sets[_splash_set % sets.size()]
	var biome := str(one.get("biome", "b1"))
	var script: Script = load("res://scripts/ui/biome_splash.gd") as Script
	if script == null or not script.shows_for_biome(biome):
		return "area '%s' has no splash" % biome
	_drop_splash()
	var splash = script.new()
	_splash = splash
	main.add_child(splash)
	## As in the game: the fight screen is hidden under the splash and comes back with it.
	var ui = main.get("_ui_root")
	if ui is CanvasItem:
		(ui as CanvasItem).visible = false
	if main.has_method("_on_biome_splash_tree_exiting"):
		splash.tree_exiting.connect(main._on_biome_splash_tree_exiting, CONNECT_ONE_SHOT)
	## The area's own drifting motes. (The game's helper only runs them inside an outing.)
	var ambient = main.get("biome_ambient")
	if ambient != null:
		if ambient.has_method("set_biome"):
			ambient.set_biome(biome)
		splash.attach_ambient(ambient)
	var ctx: Dictionary = main._campaign_splash_ctx(biome, int(biome.substr(1)))
	ctx["monsters"] = (one.get("monsters", []) as Array).duplicate()
	## Every page, and no walking in by itself after three seconds.
	ctx["seen_before"] = false
	if one.has("seed"):
		ctx["layout_seed"] = int(one["seed"])
	splash.play_in(biome, ctx)
	var end_ms: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end_ms:
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		if splash != _splash or not is_instance_valid(splash):
			return ""
		if bool(splash.get("_play_in_finished")):
			break
	await _frames(3)
	if not is_instance_valid(splash) or splash != _splash:
		return ""
	if int(splash.monster_count()) != (one.get("monsters", []) as Array).size():
		return "the splash shows %d monsters" % int(splash.monster_count())
	return ""


## R on the splash stop: the next area and its six monsters, standing somewhere new.
func _do_splash_next(stop: Dictionary) -> String:
	_splash_set += 1
	return await _splash_show(stop)


## Take the reel's splash down at once (no fade), handing the ambient kit back.
func _drop_splash() -> void:
	var splash: Node = _splash
	_splash = null
	if splash == null or not is_instance_valid(splash):
		return
	if splash.has_method("detach_ambient"):
		splash.detach_ambient()
	if splash.get_parent() != null:
		splash.get_parent().remove_child(splash)
	splash.queue_free()
	if _main_ok() and main.has_method("_sync_biome_ambient"):
		main._sync_biome_ambient("", true)


func splash_node() -> Node:
	return _splash if _splash != null and is_instance_valid(_splash) else null


func _scene_will_hall(_stop: Dictionary) -> String:
	## Prior map stop must not cover the Will Hall board.
	if main.campaign_map != null and main.campaign_map.visible:
		if main.campaign_map.has_method("hide_map"):
			main.campaign_map.hide_map()
		else:
			main.campaign_map.visible = false
		_set_cabin_map_backdrop_frozen_safe(false)
	var err: String = await _cabin_open("hall")
	if err != "":
		return err
	if main.campaign_map != null and main.campaign_map.visible:
		return "Grandpa's Map is still open over the Will Hall"
	return ""


## A cabin room: "main" (Front Room), "hall", "study", "workshop", "loft", or
## "designed_with" (the Workshop, then the walk in through its Designed with Friends door).
func _scene_cabin(stop: Dictionary) -> String:
	var room := str(stop.get("room", "main"))
	var walk_in: bool = room == "designed_with"
	var err: String = await _cabin_open("workshop" if walk_in else room)
	if err != "" or not walk_in:
		return err
	var c = main.home_cabin
	if not c.has_method("_dw_walking") or c.get("_codesigner") == null:
		return "this build has no Designed with Friends hall in the cabin"
	## A beat on the Workshop first, so the walk starts from a room that has been seen.
	await _wait(0.5)
	if not _main_ok():
		return "the game went away"
	c._on_hotspot("CodesignerDoor", "workshop")
	var end_ms: int = Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < end_ms:
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		if c._codesigner.visible and not c._dw_walking():
			break
	await _frames(4)
	if not c._codesigner.visible or c._dw_walking():
		return "the walk into Designed with Friends did not finish"
	return ""


func _cabin_open(room: String) -> String:
	var c = main.home_cabin
	if c == null:
		return "the cabin is missing"
	if not main.has_method("_will_shelf_burst"):
		return "Grandpa's Will is not in this build"
	_close_title_layers()
	## Close leftovers from a prior cabin/map stop before opening a room.
	if main.campaign_map != null and main.campaign_map.visible:
		if main.campaign_map.has_method("hide_map"):
			main.campaign_map.hide_map()
		else:
			main.campaign_map.visible = false
		_set_cabin_map_backdrop_frozen_safe(false)
	var prior_will = c.get("_will")
	if prior_will != null and prior_will.visible and prior_will.has_method("close"):
		prior_will.close()
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
			stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	main.phase = "title"
	main.in_delve = false
	main.in_tutorial = false
	_put("_campaign_on", false)
	_put("_outing", {})
	main.hotbar.clear()
	main._hotbar_sig = ""
	c.items_by_id = main.items_by_id
	c.tex_by_item = main.tex_by_item
	c.buckets_open = main._buckets_revealed
	c.stop_story()
	c.intro_seen = true
	c.nib_first_done = true
	c.tutorial_done = true
	c.nib_in_hall = true
	c.key_ring_seen = true
	c.run_left_behind = false
	c.bank_pending = []
	## Every room open, in memory only: the reel writes nothing and reloads the game on exit.
	for id in ["main", "hall", "study", "workshop", "loft"]:
		if not c.rooms_unlocked.has(id):
			c.rooms_unlocked.append(id)
	if c.has_method("_refresh_rooms"):
		c._refresh_rooms()
	if main.overlay != null:
		main.overlay.visible = false
	## show_menu waits on any talk the cabin starts; do not wait with it.
	c.show_menu(room)
	var end_ms: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end_ms and is_instance_valid(c) and not (c.visible and str(c.get("_current_room")) == room):
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		if not is_instance_valid(c):
			return "the cabin went away"
	await _frames(6)
	if not is_instance_valid(c):
		return "the cabin went away"
	if not c.visible:
		return "the cabin did not open"
	if str(c.get("_current_room")) != room:
		return "the cabin opened on '%s', not on '%s'" % [str(c.get("_current_room")), room]
	if main.settings_ui != null and bool(main.settings_ui.get("reduce_motion")):
		stop_notes.append("Reduce motion is on, so the bar fills without sparks.")
	return ""


## The Unlock Reveal screen on a real notch of Grandpa's Will: the first one that brings
## one item and one monster and opens no area, so the scroll says how far the next
## area is. Current Will packets are one item + one monster.
## `flipped` (optional) stands the screen on "that many cards are face up" with
## no motion; without it the screen opens the way a player sees it.
func _scene_unlock_reveal(stop: Dictionary) -> String:
	if not main.has_method("_will_show_notch") or main._campaign == null:
		return "the unlock screen is not in this build"
	_close_title_layers()
	var rules: Dictionary = main._campaign.rules
	if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
		rules["will"]["on"] = true
		stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	main.phase = "title"
	main.in_delve = false
	main.in_tutorial = false
	_put("_campaign_on", false)
	_put("_outing", {})
	var plan: Array = main._will_plan()
	var at := -1
	for i in plan.size():
		if (plan[i]["items"] as Array).size() >= 1 and (plan[i]["monsters"] as Array).size() >= 1 and str(plan[i]["opens"]) == "":
			at = i
			break
	if at < 0:
		return "Grandpa's Will has no notch with an item and a monster"
	## In memory only: everything before this notch has been watched. The reel writes
	## nothing and reloads the game on exit.
	var will: Dictionary = WILL_RULES.blank()
	will["points"] = int(plan[at - 1]["at"]) if at > 0 else 0
	WILL_RULES.reveal_due(will, plan)
	will["shown"] = will["notches"]
	WILL_RULES.catch_up(will, plan)
	will["fresh"] = []
	main._campaign.state["will"] = will
	if main.overlay != null:
		main.overlay.visible = false
	main._will_show_notch(plan[at])
	var card = null
	var end_ms: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end_ms:
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		card = main.get("will_card")
		if card != null and card.is_open():
			break
	if card == null or not card.is_open():
		return "the unlock screen did not open"
	## Always snap: UnlockRevealView auto-plays the ceremony, and without a freeze the
	## reel races it. Missing `flipped` means "backs / silhouettes only" (0 face-up).
	var flipped: int = int(stop.get("flipped", 0))
	card.skip_to(maxi(0, flipped))
	await _frames(3)
	if main.settings_ui != null and bool(main.settings_ui.get("reduce_motion")):
		stop_notes.append("Reduce motion is on, so every card is already face up.")
	return ""


## Click the Unlock Reveal screen `n` times, each once the last click has finished
## playing: a click finishes the current UnlockRevealView page (or the next Will step).
func _do_reveal_click(n: int, fx: int) -> String:
	var card = main.get("will_card")
	if card == null or not card.is_open():
		return "the unlock screen is not open"
	for k in n:
		var end_ms: int = Time.get_ticks_msec() + 8000
		while card.step_busy() and Time.get_ticks_msec() < end_ms:
			await _frames(1)
			if fx != _fx_gen or not active or not _main_ok():
				return ""
		## Reduce motion (or a player's own clicks) already turned everything.
		if not card.is_open() or not card.revealing():
			return ""
		var was_flipped: int = int(card.flipped_count())
		var was_summons: int = int(card.summons)
		var view = card.get("_unlock_view")
		var was_view: int = 0
		if view != null and view.visible and view.has_method("revealed_count"):
			was_view = int(view.revealed_count())
		card._hurry_or_close()
		while Time.get_ticks_msec() < end_ms:
			await _frames(1)
			if fx != _fx_gen or not active or not _main_ok():
				return ""
			var view_now: int = was_view
			if view != null and is_instance_valid(view) and view.visible and view.has_method("revealed_count"):
				view_now = int(view.revealed_count())
			if not card.step_busy() and (
				int(card.flipped_count()) > was_flipped
				or int(card.summons) > was_summons
				or view_now > was_view
				or not card.revealing()
			):
				break
		var view_after: int = was_view
		if view != null and is_instance_valid(view) and view.visible and view.has_method("revealed_count"):
			view_after = int(view.revealed_count())
		if (
			int(card.flipped_count()) == was_flipped
			and int(card.summons) == was_summons
			and view_after == was_view
			and card.revealing()
		):
			return "the click turned nothing"
	return ""


func _scene_credits_hall(stop: Dictionary) -> String:
	var hub = main.playtest_hub
	if hub == null:
		return "the title screen is missing"
	if main.playtest_intro != null:
		main.playtest_intro.close_intro()
	if main.has_method("_close_playtest_teaser"):
		main._close_playtest_teaser()
	_put("_playtest_boot", false)
	main.phase = "title"
	main.in_delve = false
	main.in_tutorial = false
	main.hotbar.clear()
	main._hotbar_sig = ""
	if main.overlay != null:
		main.overlay.visible = false
	hub.open_hub(false, false)
	await _wait(0.3)
	var ts = hub.get("_title_screen")
	if ts == null or not ts.has_method("open_codesigner_hall"):
		return "the title screen has no way into the hall"
	ts.open_codesigner_hall()
	await _frames(6)
	var hall = ts.get("_codesigner_hall")
	if hall == null or not hall.is_open():
		return "the hall did not open"
	var want: Dictionary = stop.get("expect_credit", {})
	if not want.is_empty():
		var found := false
		for e in hall.shelf_entries():
			if str(e.get("id", "")) == str(want.get("id", "")):
				found = str(e.get("plaque", "")) == str(want.get("plaque", ""))
				break
		if not found:
			return "%s with the placard \"%s\" is not on a plinth" % [str(want.get("id", "")), str(want.get("plaque", ""))]
	return ""


## --- steps ---

func _do_use_item(id: String) -> String:
	var uid: int = _uid_of(id)
	if uid < 0:
		return "item '%s' is not in the hand" % id
	await _idle(6.0)
	var done := {"v": false}
	var use := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	use.call()
	var fx: int = _fx_gen
	var end_ms: int = Time.get_ticks_msec() + 20000
	var asked := 0
	var quiet := 0
	while Time.get_ticks_msec() < end_ms:
		await _frames(1)
		if fx != _fx_gen or not active or not _main_ok():
			return ""
		## The game is asking: take the first choice, then the first legal target.
		if not main.pending_choice.is_empty() or not main.pending_mark.is_empty():
			quiet = 0
			asked += 1
			if asked >= 10:
				asked = 0
				await _answer()
			continue
		asked = 0
		## After a Flee the wheel waits for a Spin; the game Spins by itself when it may.
		if str(main.phase) == "ready" and not _busy() and main.has_method("_maybe_auto_spin"):
			main._maybe_auto_spin()
		if not done["v"] or _busy() or bool(main.get("_rubber_vest_due")) or str(main.phase) == "ready":
			quiet = 0
			continue
		quiet += 1
		if quiet >= 6:
			return ""
	return "using '%s' never finished" % id


func _answer() -> void:
	if not main.pending_choice.is_empty():
		var opts: Array = main.pending_choice.get("options", [])
		if opts.is_empty() or typeof(opts[0]) != TYPE_DICTIONARY:
			main.pending_choice.clear()
			return
		await main._choose_option(opts[0])
		return
	if not main.pending_mark.is_empty():
		var kind := str(main.pending_mark.get("kind", ""))
		for i in main.wheel.size():
			if i != int(main.facing_index) and main._can_mark(i, kind):
				await main._apply_mark(i)
				return
		for i in main.wheel.size():
			if main._can_mark(i, kind):
				await main._apply_mark(i)
				return
		main.pending_mark.clear()


func _do_hurt(n: int) -> String:
	if str(main.phase) != "fighting":
		return "no fight is running"
	## Never the last HP: this is a look at two items, not a defeat.
	if int(main.hp) <= n + 1:
		main.hp = 6
		main._refresh()
	await main._bleed(n, {}, "")
	return ""


func _do_slash(ids: Array, fx: int) -> String:
	var slash = main.ability_slash
	if slash == null:
		return "the cut-in layer is missing"
	for id in ids:
		var seat: int = _seat_of(str(id))
		if seat < 0:
			return "monster '%s' is not on the wheel" % str(id)
		## Seen cut-ins play at half length; show every one in full.
		slash.reset_slash_seen()
		await main._announce_slice(seat)
		var end_ms: int = Time.get_ticks_msec() + 6000
		while Time.get_ticks_msec() < end_ms and _main_ok() and (slash.is_draining() or slash.visible):
			await _frames(1)
		if fx != _fx_gen or not active or not _main_ok():
			return ""
		await _wait(0.2)
	return ""


func _do_pick2(ids: Array) -> String:
	if ids.size() != 2:
		return "a Pick-2 needs two items"
	var draft = main.delve_draft_ui
	if draft == null:
		return "the Pick-2 screen is missing"
	var pair: Array = []
	for id in ids:
		if not main.items_by_id.has(str(id)):
			return "item '%s' is not in the catalog" % str(id)
		var it: Dictionary = main._make_item(str(id))
		main._stamp_pack(it, int(main.items_by_id[str(id)].get("tier", 1)), "draft")
		pair.append(it)
	main._delve_pair = pair
	if main.wheel_view != null and main.wheel_view.has_method("ensure_living_chrome"):
		main.wheel_view.ensure_living_chrome()
	if main.has_method("_dismiss_inspect_for_pick2"):
		main._dismiss_inspect_for_pick2()
	draft.present("", "", main._delve_draft_card(pair[0]), main._delve_draft_card(pair[1]), pair[0], pair[1])
	main._layout_play_field()
	main._refresh()
	## The real offer, already dealt: it waits on the player, so Pick works and is not awaited here.
	main._delve_offer_pick("", "", int(main.items_by_id[str(ids[0])].get("tier", 1)), false, false, true)
	await _frames(8)
	if not draft.visible:
		return "the Pick-2 did not open"
	return ""


func _do_rail_hop(stop: Dictionary) -> String:
	var rx = main.rope_exit
	var rail = rx.get("_chain") if rx != null else null
	if rail == null or not rx.visible:
		return "the compass rail is not showing"
	var areas: Array = stop.get("areas", [])
	var here: int = clampi(int(stop.get("here", 0)), 0, maxi(0, areas.size() - 2))
	if rail.has_method("force_reduce_motion"):
		rail.force_reduce_motion(false)
	## Back to the area just cleared (going back snaps), then hop on.
	_rail_here = here
	rail.show_chain(_chain_rows(areas, here))
	await _frames(2)
	rail.trigger_advance_hop()
	var end_ms: int = Time.get_ticks_msec() + 5000
	await _frames(2)
	while Time.get_ticks_msec() < end_ms and _main_ok() and (rail.hop_busy() or rail.hop_tween_alive()):
		await _frames(1)
	_rail_here = here + 1
	return ""


func _do_sign_cycle(stop: Dictionary) -> String:
	var rx = main.rope_exit
	if rx == null or not rx.visible:
		return "the rest room is not open"
	var areas: Array = stop.get("areas", [])
	if areas.is_empty():
		return "the stop lists no areas"
	## The stop opens on the second area's sign; step on from there.
	_cycle_i = (_cycle_i + 1) % areas.size()
	var i: int = (int(stop.get("here", 0)) + 1 + _cycle_i) % areas.size()
	rx.set_biome_sign(str(areas[i]), "b%d" % (i + 1))
	return ""


func _do_will_burst(id: String, pts: int) -> String:
	if main._campaign == null:
		return "no campaign is loaded"
	if not main.items_by_id.has(id):
		return "item '%s' is not in the catalog" % id
	## Every play/replay starts clean: no leftover +N labels, no stale shelf hold.
	_clear_will_float_labels()
	var rules: Dictionary = main._campaign.rules
	if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
		rules["will"]["on"] = true
		stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	main._will_busy = false
	main._will_shelf_pts.clear()
	main._will_visual_hold = 0
	main._will_tick_rise = 0
	## Stage Will at the start of a notch whose cost ≈ pts so +pts fills all four diamonds
	## (share → 1.0). A huge later notch only paints a hairline.
	var plan: Array = main._will_plan()
	if plan.is_empty():
		return "Grandpa's Will has no notches"
	var notch_i := _will_burst_notch_index(plan, pts)
	var notch: Dictionary = plan[notch_i]
	var cost: int = maxi(1, int(notch["cost"]))
	var base: int = int(notch["at"]) - cost
	var will: Dictionary = WILL_RULES.blank()
	will["points"] = base
	WILL_RULES.reveal_due(will, plan)
	will["shown"] = will["notches"]
	WILL_RULES.catch_up(will, plan)
	will["fresh"] = []
	(will["homed"] as Dictionary).erase(id)
	main._campaign.state["will"] = will
	## Mini outing so bring_home uses the real shelf path (cabin review clears outing).
	main._outing = {
		"open": true,
		"will": will.duplicate(true),
		"will_from": {},
		"will_first": [],
		"will_used": [],
		"will_blocks": [],
		"used": {},
		"auto_soup_items": [],
	}
	main.hotbar = [main._make_item(id)]
	main._hotbar_sig = ""
	main._will_seen = base
	## Real earn: points land on the outing Will, held off the strip until the burst.
	var paid: int = WILL_RULES.bring_home(rules, main._outing["will"], id, main._will_item_rank(id))
	if paid <= 0:
		return "bring_home paid 0 for '%s'" % id
	if paid != pts:
		pts = paid
		stop_notes.append("Shelf paid +%d for %s (rank home value)." % [paid, id])
	main._will_shelf_pts = {id: paid}
	main._will_visual_hold = paid
	main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	## Unbank first so the Rares face starts without this id, then bank + claim so the
	## counter visibly moves on every play/replay (not stuck at an already-banked 1/22).
	var state: Dictionary = main._campaign.state
	var banked: Variant = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	(banked as Dictionary).erase(id)
	state["banked"] = banked
	var pool := "b1"
	if main.has_method("_campaign_pool_of_item"):
		pool = str(main._campaign_pool_of_item(id))
	var board = null
	var cabin = main.home_cabin
	if cabin != null and "_trophy_board" in cabin:
		board = cabin._trophy_board
	var face_i: int = _will_burst_face_index(board, id)
	if board != null:
		if board.has_method("set_campaign_state"):
			board.set_campaign_state(state)
		if board.has_method("set_hold"):
			board.set_hold([])
		## Drop a stale landed mark from a prior replay so apply_states can recount.
		if "_landed" in board and typeof(board._landed) == TYPE_DICTIONARY:
			(board._landed as Dictionary).erase(id)
		if face_i >= 0 and board.has_method("slide_to"):
			if board.has_method("current_face") and int(board.current_face()) != face_i:
				await board.slide_to(face_i, true)
				await _frames(2)
		_will_burst_refresh_board(board)
		await _frames(1)
	var rares_before: int = _will_burst_face_home_count(board, face_i)
	## Now bank + claim — counters must rise by one.
	(banked as Dictionary)[id] = pool
	state["banked"] = banked
	if board != null:
		if board.has_method("set_campaign_state"):
			board.set_campaign_state(state)
		if board.has_method("place_claimed"):
			board.place_claimed(id, false)
		_will_burst_refresh_board(board)
		await _frames(1)
	var rares_after: int = _will_burst_face_home_count(board, face_i)
	if rares_after < rares_before + 1:
		return "Rares count did not move after banking %s (was %d, now %d)" % [id, rares_before, rares_after]
	## Keep Hall ceremony on so cabin sync cannot tuck the filled strip mid-look.
	main._will_hall_ceremony = true
	await main._will_shelf_prepare()
	if not _main_ok():
		return ""
	if main.will_strip == null or not main.will_strip.visible:
		return "the Will bar did not slide in"
	var seen0: int = int(main._will_seen)
	var share0: float = float(main.will_strip.share_shown()) if main.will_strip.has_method("share_shown") else 0.0
	await main._will_shelf_burst(id)
	if not _main_ok():
		return ""
	if int(main._will_seen) < seen0 + pts:
		return "Will strip did not advance by +%d (was %d, now %d)" % [pts, seen0, int(main._will_seen)]
	var share1: float = float(main.will_strip.share_shown()) if main.will_strip.has_method("share_shown") else 0.0
	if share1 <= share0 + 0.02:
		return "Will diamonds did not fill after +%d (share %.3f → %.3f)" % [pts, share0, share1]
	## +pts into a ~pts-cost notch should settle near a full bar (all four diamonds).
	if share1 < 0.9:
		return "Will diamonds did not settle filled after +%d (share %.3f, cost %d)" % [pts, share1, cost]
	## Let the +N float play. Do not run hall finish (it tucks the strip and clears ceremony).
	await _wait(0.75)
	if not _main_ok():
		return ""
	## Catch any leftover hold without hiding the strip.
	if main._will_visual_hold > 0:
		main._will_visual_hold = 0
	for k in main._will_shelf_pts.keys():
		main._will_shelf_pts[k] = 0
	main._will_hall_ceremony = true
	main._will_busy = false
	if main.will_strip != null:
		main.will_strip.go("cabin", true)
		main.will_strip.show_state(main._will_face(int(main._will_seen)), true)
	## Sync campaign Will, but keep the mini outing open so _will_face still reads these points.
	if main._outing.has("will"):
		main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	## Re-assert after settle: chrome sync must not wipe the fill or the Rares count.
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await _frames(2)
	if main.will_strip == null or not main.will_strip.visible \
			or float(main.will_strip.share_shown()) < 0.9:
		## Chrome may still try to tuck — force the filled look for the review caption.
		main._will_hall_ceremony = true
		if main.will_strip != null:
			main.will_strip.go("cabin", true)
			main.will_strip.show_state(main._will_face(int(main._will_seen)), true)
	var share_final: float = float(main.will_strip.share_shown()) if main.will_strip != null else 0.0
	if share_final < 0.9:
		return "Will diamonds emptied after settle (share %.3f)" % share_final
	var rares_final: int = _will_burst_face_home_count(board, face_i)
	if rares_final < rares_before + 1:
		return "Rares count reset after settle (was %d → %d, now %d)" % [rares_before, rares_after, rares_final]
	await _wait(0.12)
	_clear_will_float_labels()
	return ""


## Notch index whose cost is closest to `pts` (prefer cost >= pts so +pts can fill the bar).
func _will_burst_notch_index(plan: Array, pts: int) -> int:
	var best_i := 0
	var best_d: int = 999999
	for i in plan.size():
		var c: int = int(plan[i].get("cost", 0))
		if c < maxi(1, pts):
			continue
		var d: int = c - pts
		if d < best_d:
			best_d = d
			best_i = i
			if d == 0:
				break
	## Fallback: first notch with any positive cost.
	if best_d >= 999999:
		for i in plan.size():
			if int(plan[i].get("cost", 0)) > 0:
				return i
	return best_i


## apply_states on every face so Rares / crest labels match banked (not only current).
func _will_burst_refresh_board(board) -> void:
	if board == null:
		return
	var faces: Array = board.get("_face_nodes") if "_face_nodes" in board else []
	var rules = board.get("_rules") if "_rules" in board else {}
	var state = board.get("_campaign_state") if "_campaign_state" in board else {}
	var seen = board.get("_cabin_seen") if "_cabin_seen" in board else {}
	var hold = board.get("_hold") if "_hold" in board else []
	var landed = board.get("_landed") if "_landed" in board else {}
	for face_n in faces:
		if face_n != null and face_n.has_method("apply_states"):
			face_n.apply_states(rules, state, seen, hold, landed)
	if board.has_method("_update_chrome"):
		board._update_chrome()


## Claimed-home count on a trophy face (Rares / Uncommons / Commons plate).
func _will_burst_face_home_count(board, face_i: int) -> int:
	if board == null or face_i < 0:
		return 0
	var faces: Array = board.get("_face_nodes") if "_face_nodes" in board else []
	if face_i >= faces.size():
		return 0
	var face_n = faces[face_i]
	if face_n == null:
		return 0
	if face_n.has_method("get_count_text"):
		var text: String = str(face_n.get_count_text())
		if text.contains("/"):
			return int(text.get_slice("/", 0).strip_edges())
	var home_lab = face_n.get("_count_home") if "_count_home" in face_n else null
	if home_lab != null and "text" in home_lab:
		return int(str(home_lab.text))
	return 0


## Drop leftover shelf +N labels from a prior auto/replay (parented on Main).
func _clear_will_float_labels() -> void:
	if main == null or not is_instance_valid(main):
		return
	for c in main.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus"):
			(c as Label).queue_free()
	if main.will_strip != null and is_instance_valid(main.will_strip):
		for c in main.will_strip.get_children():
			if c is Label and (c as Label).has_meta("will_float_plus"):
				(c as Label).queue_free()


## Face index that holds `card_id` on the trophy board (-1 if missing).
func _will_burst_face_index(board, card_id: String) -> int:
	if board == null or not board.has_method("slot_node"):
		return -1
	var faces: Array = board.get("_face_nodes") if "_face_nodes" in board else []
	for i in faces.size():
		var face_n = faces[i]
		if face_n != null and face_n.has_method("slot_node") and face_n.slot_node(card_id) != null:
			return i
	return -1


func _do_hover_credit(id: String) -> String:
	var hall = _credits_hall()
	if hall == null or not hall.is_open():
		return "the hall is not open"
	if not hall.show_hover_for(id):
		return "'%s' has no card to show in the hall" % id
	return ""


## Open Grandpa's Will parchment in the cabin (cover text is the unlock explainer).
## Always force the cover page — a save that already read the Will would otherwise open
## on the ledger folio and hide paragraphs 3–4.
## Open the ? rules drawer on The basics so the 3 Laws card is visible.
func _do_open_rules() -> String:
	if not _main_ok():
		return "no main"
	## Tutorial hides "?"; this stop is a fight review, not a tutorial beat.
	if "in_tutorial" in main:
		main.in_tutorial = false
	## open_card toggles shut when already open — close first for a clean reopen.
	if main.rules_card != null and main.rules_card.has_method("is_open") and main.rules_card.is_open():
		if main.rules_card.has_method("close_card"):
			main.rules_card.close_card()
		await _frames(6)
	if not main.has_method("_open_rules_card"):
		return "rules card open is missing"
	await main._open_rules_card("basics")
	await _frames(12)
	var card = main.rules_card
	if card == null or not card.has_method("is_open") or not card.is_open():
		return "rules card did not open"
	if str(card.page()) != "basics":
		return "rules card is not on The basics"
	var plain: String = ""
	if card.has_method("laws_text"):
		plain = str(card.laws_text())
	if plain == "" and card.has_method("body_text"):
		plain = str(card.body_text())
	if plain.find("On Spin") < 0 or plain.find("Full Block") < 0 or plain.find("Lose HP") < 0:
		return "3 Laws card text missing"
	var laws_panel = card.get_node_or_null("Drawer/VBox/KeywordScroll/ScrollContent/LawsCard")
	if laws_panel == null:
		## Fallback: find by name anywhere under the drawer.
		laws_panel = card.find_child("LawsCard", true, false)
	if laws_panel == null or not bool(laws_panel.visible):
		return "Laws card panel is missing"
	stop_notes.append("Rules drawer open — 3 Laws card at the top of The basics.")
	return ""


func _do_open_will() -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	if not c.has_method("_open_will"):
		return "this build has no Will overlay"
	## Ensure Will is on so cover paragraphs 3–4 use the Will unlock lines.
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
			stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	## In-memory only (reel disables cabin persist); makes open_will pick cover, not folio.
	if "will_read" in c:
		c.will_read = false
	c._open_will()
	await _frames(6)
	var will_n = c.get("_will")
	if will_n == null or not will_n.visible:
		return "Grandpa's Will did not open"
	## Belt-and-suspenders: if open_will still chose folio (save already read), flip to cover and refill.
	if will_n.has_method("_show_mode"):
		will_n._show_mode("cover", false)
	if will_n.has_method("_fill_cover_text"):
		will_n._fill_cover_text()
	## Intact wax seal matches a first-read cover, even when the save had already opened the Will.
	## Load the PNG directly — do not preload cabin runtime scripts from scripts/dev.
	var seal_n = will_n.get("_seal")
	if seal_n != null and "texture" in seal_n:
		var seal_tex: Texture2D = load("res://assets/dungeon/home/overlays/wax_seal.png") as Texture2D
		if seal_tex != null:
			seal_n.texture = seal_tex
	await _frames(3)
	if will_n.has_method("cover_visible") and not bool(will_n.cover_visible()):
		return "Grandpa's Will opened on the ledger, not the cover"
	var body = will_n.get("_body")
	if body != null and "text" in body:
		var cover: String = str(body.text)
		if cover.find("gold seals") < 0 and cover.to_lower().find("cabinet is full") >= 0:
			return "cover still shows the old cabinet deed line"
		stop_notes.append("Will cover is up (paragraphs 3–4 are the Will unlock lines).")
	return ""


## Slice 5: silent pulse on the primary action (Spin on a quiet board).
func _do_stuck_pulse() -> String:
	if main == null:
		return "no game"
	if main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	## Ready-to-Spin so the primary action is Spin (and Spin is visible).
	if "phase" in main:
		main.phase = "ready"
	if "_await_first_spin" in main:
		main._await_first_spin = true
	if main.has_method("stuck_helper_review_pulse"):
		main.stuck_helper_review_pulse()
	else:
		return "stuck helper review pulse is missing"
	await _frames(4)
	var pulsed: bool = main.has_method("stuck_helper_pulse_active") and bool(main.stuck_helper_pulse_active())
	if not pulsed:
		return "silent pulse did not land on a visible target (pulse=false)"
	var spin = main.get("btn_spin")
	if spin == null or not bool(spin.visible):
		return "Spin was not visible for the silent pulse stop"
	stop_notes.append("Silent pulse on Spin (no text). pulse=true")
	return ""


## Slice 5: opt-in Nib lamp on a lethal board — hint stays hidden until click.
func _do_stuck_hint() -> String:
	if main == null:
		return "no game"
	if main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	if "hp" in main:
		main.hp = 1
	if "blk" in main:
		main.blk = 0
	if "moves_left" in main:
		main.moves_left = maxi(2, int(main.moves_left))
	if "phase" in main:
		main.phase = "fighting"
	if main.has_method("stuck_helper_review_hint"):
		main.stuck_helper_review_hint()
	else:
		return "stuck helper review hint is missing"
	await _frames(4)
	if main.has_method("stuck_helper_lamp_waiting") and not bool(main.stuck_helper_lamp_waiting()):
		return "opt-in lamp should wait for a click (hint must stay hidden)"
	stop_notes.append("Nib lamp up — click it for the tactical line (not a forced popup).")
	return ""


## Slice 5: open Video Settings on the Help Level row.
func _do_stuck_settings() -> String:
	if main == null:
		return "no game"
	if main.has_method("stuck_helper_review_settings"):
		main.stuck_helper_review_settings()
	else:
		return "stuck helper review settings is missing"
	await _frames(6)
	var menu = main.settings_ui
	if menu == null or not bool(menu.visible):
		return "settings menu did not open"
	## Must leave the pause root (_page == settings) and show the Video page.
	if str(menu.get("_page")) != "settings":
		return "still on the pause page — Help Level is not visible"
	var panel = menu.settings_panel_node() if menu.has_method("settings_panel_node") else null
	if panel == null or not bool(panel.visible):
		return "settings panel is hidden"
	if panel.has_method("page") and str(panel.page()) != "video":
		return "Video Settings page did not open (page=%s)" % str(panel.page())
	var help_btn = panel.get("_btn_help_level")
	if help_btn == null or not bool(help_btn.visible):
		return "Help Level switch is not visible on Video Settings"
	stop_notes.append("Settings → Video → Help: Full / Minimal / Off.")
	return ""


## Front Room: standing Will ledger with next-seal / next-reward rows visible.
func _do_show_will_ledger() -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
			stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	if str(c.get("_current_room")) != "main":
		var err: String = await _cabin_open("main")
		if err != "":
			return err
	## Close overlays that would cover the ledger.
	if c.get("_will") != null and c._will.visible and c._will.has_method("close"):
		c._will.close()
	if main.campaign_map != null and main.campaign_map.visible and main.has_method("_close_campaign_map"):
		main._close_campaign_map()
	var main_room = c._rooms.get("main") if c.get("_rooms") != null else null
	if main_room == null or main_room.get("will_ledger") == null:
		return "the Front Room has no Will ledger"
	var ledger = main_room.will_ledger
	if c.has_method("will_ledger_facts"):
		ledger.set_facts(c.will_ledger_facts())
	ledger.visible = true
	await _frames(4)
	if not ledger.visible:
		return "the Will ledger stayed hidden"
	var rows: Array = ledger.row_texts() if ledger.has_method("row_texts") else []
	if rows.size() < 2:
		return "the Will ledger has no rows"
	var joined: String = " / ".join(PackedStringArray(rows))
	if joined.to_lower().find("lever") >= 0 or joined.to_lower().find("cabinet") >= 0:
		return "ledger still teaches lever/cabinet: %s" % joined
	stop_notes.append("Ledger rows: %s" % joined)
	_point_mouse(ledger.get_global_rect().get_center())
	return ""


## Held map: Shadow Abyss stamp hover shows Lantern break-vs-Bellyvault callout.
func _do_open_map_abyss_lantern() -> String:
	if main._campaign == null or main.campaign_map == null:
		return "the campaign map is missing"
	var rules: Dictionary = main._campaign.rules
	if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
		rules["will"]["on"] = true
		stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	var state: Dictionary = main._campaign.state
	## Open through Cinder so Abyss is the next seal / lantern door without Endless.
	state["will"] = WILL_RULES.blank()
	state["will"]["areas"] = ["b2", "b3", "b4", "b5"]
	state["will"]["points"] = 2000
	state["will"]["notches"] = 40
	state["will"]["shown"] = 40
	state["map_pieces"] = ["b1", "b2", "b3", "b4", "b5"]
	state["endless_unlocked"] = false
	state["tithe_lantern_owned"] = true
	## Dimmed loadout: Abyss stays non-startable so WhyNot shows the Lantern tip.
	state["mudroom_loadout"] = []
	if typeof(state.get("run", null)) != TYPE_DICTIONARY:
		state["run"] = {}
	(state["run"] as Dictionary)["lantern"] = false
	if main.home_cabin != null and main.home_cabin.visible:
		_set_cabin_map_backdrop_frozen_safe(true)
	main.campaign_map.show_map(rules, state, main.monsters_by_id, {})
	await _frames(6)
	if not main.campaign_map.visible:
		return "the map did not open"
	var held = null
	if main.campaign_map.has_method("held_map"):
		held = main.campaign_map.held_map()
	if held == null:
		held = main.campaign_map.get("_held")
	if held == null:
		return "the held map is missing"
	## Sticky on-map tip — do not fake mouse_entered (Godot then fires mouse_exited and clears it).
	var tip := ""
	if held.has_method("show_blocked_tip_for"):
		tip = str(held.show_blocked_tip_for("b5"))
	elif held.has_method("_blocked_start_tip") and held.has_method("_show_tip_at") and held.has_method("_spot_for_pool"):
		tip = str(held._blocked_start_tip("b5"))
		held._show_tip_at(held._spot_for_pool("b5") + Vector2(0, -48), tip)
	## Point at the Abyss WhyNot so a real hover also stays warm without clearing sticky.
	var why = null
	var hits = held.get("_hits")
	if hits != null:
		why = hits.get_node_or_null("WhyNot_b5")
	if why == null and held.get("_pins") != null:
		why = held._pins.get_node_or_null("WhyNot_b5")
	if why is Control:
		_point_mouse((why as Control).get_global_rect().get_center())
	await _frames(4)
	## Caption bar layout can race; re-pin sticky tip after a beat.
	if held.has_method("show_blocked_tip_for"):
		tip = str(held.show_blocked_tip_for("b5"))
	await _frames(2)
	if tip.strip_edges() == "" and held.has_method("tip_plain"):
		tip = str(held.tip_plain())
	if tip.strip_edges() == "":
		var COPY = load("res://scripts/player_copy.gd")
		tip = str(COPY.text("map.abyss.from_top", "")) if COPY != null else ""
	if tip.strip_edges() == "":
		return "Shadow Abyss Lantern tip is blank"
	var low: String = tip.to_lower()
	if low.find("lever") >= 0:
		return "Abyss tip still teaches a lever"
	if low.find("lantern") < 0 and low.find("bellyvault") < 0:
		return "Abyss tip is missing Lantern / Bellyvault wording"
	if held.has_method("tip_is_visible") and not bool(held.tip_is_visible()):
		return "Shadow Abyss Lantern tip did not show on the map"
	## Short note only — full tip lives on the parchment, not in the caption.
	stop_notes.append("Abyss tip on map.")
	call_deferred("_keep_abyss_lantern_tip")
	return ""


## Re-pin the sticky Abyss tip after the caption bar finishes laying out.
func _keep_abyss_lantern_tip() -> void:
	if not active or not _main_ok() or main.campaign_map == null or not main.campaign_map.visible:
		return
	var held = main.campaign_map.held_map() if main.campaign_map.has_method("held_map") else main.campaign_map.get("_held")
	if held != null and held.has_method("show_blocked_tip_for"):
		held.show_blocked_tip_for("b5")


## Rest: paint Will +N tags on floor finds, hover rope then portal with Will haul lines.
func _do_rest_will_tags() -> String:
	var rx = main.rope_exit
	if rx == null or str(main.phase) != "rest" or not rx.visible:
		return "the rest room is not on screen"
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
	## Force Will-on chip with haul points from the playlist.
	var haul_pts: int = int(_rest_stop.get("will_haul_pts", 24))
	var areas: Array = _rest_stop.get("areas", [])
	var next_name: String = str(areas[1]) if areas.size() > 1 else "Crystal Cavern"
	var chip: Dictionary = {
		"biome": str(areas[0]) if not areas.is_empty() else "Verdant Hollow",
		"n": 0,
		"quota": 5,
		"next": next_name,
		"next_id": "b2",
		"next_area": next_name,
		"show_next": true,
		"portal_alive": true,
		"shut_key": "rope.shut.sub",
		"push_block_key": "nib.push_block.will",
		"chain": _chain_rows(areas, 0),
		"hidden": true,
		"show_proj": false,
		"haul_line": "",
		"will_haul_pts": haul_pts,
	}
	## Rebuild floor loot with explicit Will tags from the playlist.
	var tag_by: Dictionary = {}
	for raw in _rest_stop.get("will_tags", []):
		if typeof(raw) == TYPE_DICTIONARY:
			tag_by[str(raw.get("id", ""))] = raw
	var loot: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var id: String = str(it.get("card_id", ""))
		var tag: Dictionary = tag_by.get(id, {})
		var pts: int = int(tag.get("will_pts", 0))
		var mode: String = str(tag.get("will_mode", "none"))
		loot.append({
			"id": id,
			"name": str(it.get("name", id)),
			"tier": int(it.get("tier", 1)),
			"rank": int(it.get("tier", 1)),
			"will_pts": pts,
			"will_mode": mode,
			"is_new": pts > 0,
			"is_dud": false,
			"tex": main.tex_by_item.get(id, null) if main.get("tex_by_item") != null else null,
			"uid": int(it.get("uid", -1)),
		})
	rx.open_exit(maxi(1, int(main.dungeons_cleared)), loot)
	rx.apply_exit_mode(true, true, false, chip, false)
	await _frames(4)
	## Confirm at least one WillTag label landed on the floor.
	var tagged := 0
	var grid = rx.get("_loot_grid")
	if grid != null:
		for cell in grid.get_children():
			if cell.get_node_or_null("WillTag") != null:
				tagged += 1
	if tagged < 1:
		return "no Will +N tags on the rest floor"
	## Hover the rope (climb) so the Will haul line shows.
	var hatch = rx.get("_hatch_hit")
	if hatch is Control:
		_point_mouse((hatch as Control).get_global_rect().get_center())
		if rx.has_method("_set_climb_hot"):
			rx._set_climb_hot(true, hatch)
		await _frames(4)
	stop_notes.append("Will tags on floor: %d · haul +%d" % [tagged, haul_pts])
	## Hover the open portal second so the soup/go-deeper Will warning is readable.
	var gate = rx.get("_gate_hit")
	if gate is Control:
		_point_mouse((gate as Control).get_global_rect().get_center())
		if rx.has_method("_set_delve_hot"):
			rx._set_delve_hot(true, gate)
		await _frames(4)
	return ""


## Stage a real Will notch that opens an area: inheritance title + gold page, live cue.
func _do_will_area_reveal() -> String:
	if main._campaign == null:
		return "campaign is missing"
	if not main.has_method("_will_show_notch") or not main.has_method("_will_plan"):
		return "the unlock screen is not in this build"
	_close_title_layers()
	var rules: Dictionary = main._campaign.rules
	if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
		rules["will"]["on"] = true
		stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	var COPY = load("res://scripts/player_copy.gd")
	if COPY == null:
		return "player_copy failed to load"
	var title: String = str(COPY.text("will.reveal.title", ""))
	if title.strip_edges() == "":
		return "will.reveal.title is blank"
	if title.to_lower().find("dangerous") >= 0:
		return "will.reveal.title still frames progress as danger"
	main.phase = "title"
	main.in_delve = false
	main.in_tutorial = false
	_put("_campaign_on", false)
	_put("_outing", {})
	var plan: Array = main._will_plan()
	var at := -1
	for i in plan.size():
		var notch: Dictionary = plan[i]
		if str(notch.get("opens", "")) == "":
			continue
		var n_cards: int = (notch.get("items", []) as Array).size() + (notch.get("monsters", []) as Array).size()
		if n_cards >= 1:
			at = i
			break
	if at < 0:
		return "Grandpa's Will has no notch that opens an area with cards"
	## In memory only: everything before this notch has been watched.
	var will: Dictionary = WILL_RULES.blank()
	will["points"] = int(plan[at - 1]["at"]) if at > 0 else 0
	WILL_RULES.reveal_due(will, plan)
	will["shown"] = will["notches"]
	WILL_RULES.catch_up(will, plan)
	will["fresh"] = []
	main._campaign.state["will"] = will
	if main.overlay != null:
		main.overlay.visible = false
	## Fire-and-forget: _will_show_notch awaits the closed signal; reel keeps the card open.
	main._will_show_notch(plan[at])
	var card = null
	var end_ms: int = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end_ms:
		await _frames(1)
		if not _main_ok():
			return "the game went away"
		card = main.get("will_card")
		if card != null and card.has_method("is_open") and card.is_open():
			break
	if card == null or not card.is_open():
		return "the unlock screen did not open"
	await _frames(4)
	var shown: String = ""
	if card.get("_title") != null and "text" in card._title:
		shown = str(card._title.text)
	if shown.strip_edges() == "":
		return "reveal title is missing on screen"
	if shown.to_lower().find("dangerous") >= 0:
		return "on-screen reveal title still says dangerous"
	## Inheritance beat on the unlocks page (cards + chest); gold page follows on Got it / Next.
	if shown.to_lower().find("will") < 0 and shown.to_lower().find("heirloom") < 0 and shown.to_lower().find("inherit") < 0:
		## Gold-only page is wrong for this stop — we staged cards so unlocks should lead.
		if card.has_method("page_kind") and str(card.page_kind()) == "locations":
			return "reveal opened on the gold page without the inheritance title"
	stop_notes.append("Reveal title: %s" % shown)
	return ""


## Held map with only Verdant unlocked — Crystal stays locked; Endless sealed tip is Will-aware.
func _do_open_map_locked() -> String:
	if main._campaign == null or main.campaign_map == null:
		return "the campaign map is missing"
	var rules: Dictionary = main._campaign.rules
	if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
		rules["will"]["on"] = true
		stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	var state: Dictionary = main._campaign.state
	## Fresh Will: no gold seals yet, so Crystal / later areas stay locked.
	state["will"] = WILL_RULES.blank()
	state["map_pieces"] = []
	state["endless_unlocked"] = false
	if main.home_cabin != null and main.home_cabin.visible:
		_set_cabin_map_backdrop_frozen_safe(true)
	main.campaign_map.show_map(rules, state, main.monsters_by_id, {})
	await _frames(6)
	if not main.campaign_map.visible:
		return "the map did not open"
	return ""


func _set_cabin_map_backdrop_frozen_safe(on: bool) -> void:
	if main.has_method("_set_cabin_map_backdrop_frozen"):
		main._set_cabin_map_backdrop_frozen(on)
	elif main.home_cabin != null and main.home_cabin.has_method("set_map_backdrop_frozen"):
		main.home_cabin.set_map_backdrop_frozen(on)


## Rest room: shut the next arch for real, then hover it so rope.shut.sub shows on the tip.
func _do_lock_next_arch() -> String:
	var rx = main.rope_exit
	if rx == null:
		return "the rest room has no rope exit"
	if str(main.phase) != "rest" or not rx.visible:
		return "the rest room is not on screen"
	## Will on + no gold seals: matches a real locked Crystal arch after Verdant.
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
			stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
		var state: Dictionary = main._campaign.state
		state["will"] = WILL_RULES.blank()
		state["map_pieces"] = []
	_rest_locked_arch = true
	## Playlist / prior assign may be read-only — always write on a mutable copy.
	if not _rest_stop.is_empty():
		_rest_stop = _rest_stop.duplicate(true)
		_rest_stop["locked_next"] = true
	_apply_rest_mode()
	await _frames(4)
	## Dead portal: swirl off, gate still hoverable.
	if bool(rx.get("_portal_alive")):
		return "the next arch is still awake"
	var gate = rx.get("_gate_hit")
	if gate == null or not is_instance_valid(gate):
		return "the rest room has no gate hotspot"
	## Real hover path — same tip a player sees on a shut arch.
	## Keep focus + mouse on the gate so mouse_exited does not clear the tip.
	if gate is Control:
		(gate as Control).grab_focus()
		_point_mouse((gate as Control).get_global_rect().get_center())
	if rx.has_method("_set_delve_hot"):
		rx._set_delve_hot(true, gate)
	await _frames(4)
	var tip_n = rx.get("_hover_tip")
	if tip_n == null or not tip_n.visible:
		return "the locked-arch tip did not show on the gate"
	## FitLabelBox exposes `.text` / `_plain` for the last set_plain / set_copy body.
	var shown: String = ""
	if tip_n.get("_plain") != null:
		shown = str(tip_n.get("_plain"))
	if shown.strip_edges() == "" and "text" in tip_n:
		shown = str(tip_n.text)
	var COPY_SHUT = load("res://scripts/player_copy.gd")
	var want_body: String = str(COPY_SHUT.text("rope.shut.sub", "")) if COPY_SHUT != null else ""
	if want_body.strip_edges() == "":
		return "rope.shut.sub is blank"
	if shown.strip_edges() == "":
		return "could not read the locked-arch tip text"
	if shown.find("Grandpa's Will") < 0:
		return "locked-arch tip is missing Grandpa's Will wording"
	if shown.to_lower().find("lever") >= 0 or shown.to_lower().find("five") >= 0:
		return "locked-arch tip still teaches lever/cabinet quotas"
	stop_notes.append("Locked arch tip: %s" % shown.replace("\n", " / "))
	## Bar layout after staging can fire mouse_exited; re-pin on the next frames.
	call_deferred("_keep_locked_arch_tip")
	## Leave the tip up for the reviewer; Space advances the reel.
	return ""


## Re-apply the shut-arch hover tip after the caption bar finishes laying out.
func _keep_locked_arch_tip() -> void:
	if not active or not _rest_locked_arch or not _main_ok():
		return
	var rx = main.rope_exit
	if rx == null or not rx.visible:
		return
	var gate = rx.get("_gate_hit")
	if gate == null or not is_instance_valid(gate):
		return
	if gate is Control:
		(gate as Control).grab_focus()
		_point_mouse((gate as Control).get_global_rect().get_center())
	if rx.has_method("_set_delve_hot"):
		rx._set_delve_hot(true, gate)


## Front Room after keys: Nib's continue-mission talk bar (Will-on wording) + map pointer.
## Do not await dialog.finished — that dismisses the line before the reviewer can read it.
func _do_show_return_mission() -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	var dialog = c.get("_dialog")
	if dialog == null or not dialog.has_method("say"):
		return "the cabin has no talk bar"
	## Will on so unlock_key picks nib.return.continue_mission.will.
	if main._campaign != null:
		var rules: Dictionary = main._campaign.rules
		if typeof(rules.get("will", null)) == TYPE_DICTIONARY and not bool(rules["will"].get("on", false)):
			rules["will"]["on"] = true
			stop_notes.append("Grandpa's Will was switched off in the data; it is on for this stop only.")
	if str(c.get("_current_room")) != "main":
		var err: String = await _cabin_open("main")
		if err != "":
			return err
	## Close overlays that would cover the talk bar.
	if c.get("_will") != null and c._will.visible and c._will.has_method("close"):
		c._will.close()
	if main.campaign_map != null and main.campaign_map.visible and main.has_method("_close_campaign_map"):
		main._close_campaign_map()
	## Same staging as home_cabin._point_map_continue_mission, but leave the bar open.
	c.nib_in_hall = false
	var main_room = c._rooms.get("main") if c.get("_rooms") != null else null
	if main_room != null and main_room.get("nib") != null:
		(main_room.nib as CanvasItem).visible = true
		var nib_hot = null
		if typeof(main_room.get("spots")) == TYPE_DICTIONARY:
			nib_hot = (main_room.spots as Dictionary).get("Nib", null)
		if nib_hot is CanvasItem:
			(nib_hot as CanvasItem).visible = true
			if nib_hot is Control:
				(nib_hot as Control).mouse_filter = Control.MOUSE_FILTER_STOP
		if main_room.nib.sprite_frames and main_room.nib.sprite_frames.has_animation("point"):
			main_room.nib.play("point")
	var COPY = load("res://scripts/player_copy.gd")
	if COPY == null:
		return "player_copy failed to load"
	var key: String = str(COPY.unlock_key("nib.return.continue_mission", true))
	var want: String = str(COPY.unlock_text("nib.return.continue_mission", true, ""))
	if want.strip_edges() == "":
		return "nib.return.continue_mission.will is blank"
	if want.to_lower().find("cabinet") >= 0 and want.find("Grandpa's Will") < 0:
		return "return-mission copy still teaches the cabinet"
	dialog.say([key])
	## Finish typing so the full line is readable; do not advance/dismiss.
	for _i in 90:
		await _frames(1)
		if dialog.get("_typing") != null and not bool(dialog.get("_typing")):
			break
	## Pointer at the wall map (same as the real return-home beat).
	var map_hit: Control = null
	if c.has_method("_map_hotspot"):
		map_hit = c._map_hotspot() as Control
	if map_hit != null and is_instance_valid(map_hit) and c.has_method("show_nib_pointer_at"):
		c.show_nib_pointer_at(map_hit)
		if c.has_method("ensure_nib_pointer"):
			var ptr = c.ensure_nib_pointer()
			if ptr != null and ptr.has_method("set_long_arrow"):
				ptr.set_long_arrow(true)
	await _frames(4)
	var open_ok: bool = bool(dialog.visible)
	if dialog.has_method("is_open"):
		open_ok = bool(dialog.is_open())
	if not open_ok:
		return "Nib's talk bar did not open"
	## Read the live talk-bar body, not only the copy table.
	var shown: String = ""
	if dialog.get("_full") != null:
		shown = str(dialog.get("_full"))
	if shown.strip_edges() == "" and dialog.get("_text") != null and "text" in dialog._text:
		shown = str(dialog._text.text)
	if shown.strip_edges() == "":
		return "Nib's talk bar opened but the line is blank"
	if shown.find("Grandpa's Will") < 0:
		return "talk bar is missing Grandpa's Will wording"
	if dialog.has_method("line_key") and str(dialog.line_key()) != key:
		return "talk bar key is %s, expected %s" % [str(dialog.line_key()), key]
	stop_notes.append("Nib talk bar: %s" % shown.replace("\n", " "))
	## Leave the bar + pointer up; Space advances the reel (do not await finished).
	return ""


## Hover a thing in the cabin room on screen, as the mouse would: its hover art, its
## direction chevron and its label. "ReturnDoor" is the doorway inside Designed with Friends.
func _do_hover_spot(id: String) -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	_unhover()
	var spot: Object = null
	var hall = c.get("_codesigner")
	if hall != null and hall.visible:
		if id == "ReturnDoor" and hall.has_method("return_door"):
			spot = hall.return_door()
	else:
		var room = c._rooms.get(str(c.get("_current_room")), null)
		if room != null:
			spot = room.spots.get(id, null)
	if spot == null or not is_instance_valid(spot):
		return "'%s' is not in this room" % id
	if spot.has_method("_on_enter"):
		spot._on_enter()
	elif spot is Control:
		(spot as Control).mouse_entered.emit()
	else:
		return "'%s' cannot be hovered" % id
	_hovered = spot
	await _frames(3)
	return ""


func _unhover() -> void:
	var spot: Object = _hovered
	_hovered = null
	if spot == null or not is_instance_valid(spot):
		return
	if spot.has_method("_on_exit"):
		spot._on_exit()
	elif spot is Control:
		(spot as Control).mouse_exited.emit()


## --- cleaning up between stops ---

## Put the game in a calm, empty state whatever was on screen: the last stop, or the
## game Nathan was playing when he pressed F9.
func _quiesce() -> void:
	var tree: SceneTree = get_tree()
	if _settle_first:
		_settle_first = false
		if str(main.phase) == "fighting" or str(main.phase) == "spinning" or str(main.phase) == "ready":
			await _idle(1.2)
			if not _main_ok():
				return
	_rest_stop = {}
	_rest_waiting = []
	_rest_locked_arch = false
	## The area splash covers the whole screen and takes clicks: it goes first.
	_drop_splash()
	if _rest_outing:
		_rest_outing = false
		_put("_outing", {})
	tree.paused = false
	_put("_mill_seq", int(main.get("_mill_seq")) + 1)
	_put("_playtest_boot", false)
	## Credits hall, then the title under it.
	var hall = _credits_hall()
	if hall != null and hall.is_open():
		hall.close()
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
	## Held map / Will parchment from a prior stop must not cover the next scene.
	## hide_map only — do not call main._close_campaign_map (that resets the run).
	if main.campaign_map != null:
		var held_clear = null
		if main.campaign_map.has_method("held_map"):
			held_clear = main.campaign_map.held_map()
		if held_clear != null and held_clear.has_method("clear_sticky_tip"):
			held_clear.clear_sticky_tip()
		if main.campaign_map.visible:
			if main.campaign_map.has_method("hide_map"):
				main.campaign_map.hide_map()
			else:
				main.campaign_map.visible = false
			_set_cabin_map_backdrop_frozen_safe(false)
	## Pause menu, rules drawer, Will card and bar.
	if main.settings_ui != null and main.settings_ui.visible and main.settings_ui.has_method("close_menu"):
		main.settings_ui.close_menu()
	if main.rules_card != null and main.rules_card.has_method("is_open") and main.rules_card.is_open():
		if main.rules_card.has_method("close_card"):
			main.rules_card.close_card()
	var will_card = main.get("will_card")
	if will_card != null:
		## Always tear down between stops — a crashed / mid-play reveal must not
		## leave the cave splash over Nib's next line.
		if will_card.has_method("close_card"):
			will_card.close_card()
		will_card.visible = false
	var strip = main.get("will_strip")
	if strip != null and strip.has_method("go"):
		strip.go("off", true)
	for flag in ["_will_hall_ceremony", "_will_busy", "_topup_playing", "_rest_hello", "_soup_cooking",
			"_auto_soup_playing", "_soup_lesson_queued", "_rest_lesson_queued"]:
		_put(flag, false)
	_put("_will_visual_hold", 0)
	if "_will_shelf_pts" in main:
		main._will_shelf_pts = {}
	## Cabin: let go of a hover, step out of Designed with Friends, then close the cabin.
	_unhover()
	if main.home_cabin != null:
		var cab = main.home_cabin
		if cab.has_method("_dw_abort"):
			cab._dw_abort()
		var dw_hall = cab.get("_codesigner")
		if dw_hall != null and dw_hall.visible and dw_hall.has_method("close"):
			dw_hall.close()
		if cab.has_method("hide_hover_tag"):
			cab.hide_hover_tag()
		var will_overlay = cab.get("_will")
		if will_overlay != null and will_overlay.visible and will_overlay.has_method("close"):
			will_overlay.close()
		var dialog = cab.get("_dialog")
		if dialog != null and dialog.has_method("dismiss"):
			dialog.dismiss()
		elif dialog != null and dialog.has_method("is_open") and bool(dialog.is_open()) and dialog.has_method("_close"):
			dialog._close(-1)
		if cab.has_method("clear_nib_pointer"):
			cab.clear_nib_pointer()
		main.home_cabin.stop_story()
		main.home_cabin.hide_for_run()
		main.home_cabin.visible = false
	## Rest room.
	var rx = main.rope_exit
	if rx != null:
		var rail = rx.get("_chain")
		if rail != null and rail.has_method("show_chain"):
			rail.show_chain([])
		rx.hide_exit()
		rx.z_index = 80
	## Fight: open Pick-2, anything mid-flight, anything the game is asking.
	if main.has_method("_undo_invalidate_inflight"):
		main._undo_invalidate_inflight()
	for key in ["pending_choice", "pending_mark", "pending_item", "pending_feed", "pending_waste",
			"pending_chaos", "pending_nebula", "pending_monster", "pending_homunculus"]:
		if key in main and typeof(main.get(key)) == TYPE_DICTIONARY:
			main.get(key).clear()
	for flag in ["_rubber_vest_due", "_await_first_spin", "_move_busy", "_undo_busy", "_delve_loot_wait",
			"_walker_busy", "_dev_session", "_auto_spin_lock"]:
		_put(flag, false)
	_put("player_poison", 0)
	_put("items_used_this_combat", 0)
	_put("lost_hp_this_combat", false)
	_put("hp_loss_events", 0)
	if main.ability_slash != null and main.ability_slash.has_method("reset_slash_seen"):
		main.ability_slash.reset_slash_seen()
	if main.has_method("_cancel_spent_item_vfx"):
		main._cancel_spent_item_vfx()
	if main.has_method("_hide_fight_hover"):
		main._hide_fight_hover()
	if main.log_label != null and main.log_label.has_method("clear_all"):
		main.log_label.clear_all()
	if main.endless_hud != null and main.endless_hud.has_method("hide_hud"):
		main.endless_hud.hide_hud()
	if main.has_method("_sync_commitment_goal_icon"):
		main._sync_commitment_goal_icon()
	if main.play_field != null:
		main.play_field.visible = true
	if main.overlay != null:
		main.overlay.visible = false
	_close_popups()
	await _frames(2)


## An open pop-up window (a menu, a dialog) takes every key before the reel sees it.
func _close_popups() -> void:
	for w in get_tree().root.find_children("*", "Window", true, false):
		var win := w as Window
		if win != null and win.visible and (win is Popup or win is AcceptDialog):
			win.hide()


## Nib's one-time lessons would talk over a stop on a save that has not heard them yet.
## Marked as heard in memory only: nothing is saved, and leaving the reel reloads the game.
func _mute_lessons() -> void:
	var c = main.home_cabin
	if c == null:
		return
	for prop in c.get_property_list():
		var pname := str(prop.get("name", ""))
		if pname.begins_with("lesson_") and pname.ends_with("_said") and typeof(c.get(pname)) == TYPE_BOOL:
			c.set(pname, true)
	if typeof(c.get("lesson_flags")) != TYPE_DICTIONARY:
		return
	for flag in ["rest_hello", "soup_pot", "will", "loot_reroll", "rope", "haul"]:
		c.lesson_flags[flag] = true
	var coach: Script = load("res://scripts/run_coach.gd") as Script
	if coach != null:
		for hint in coach.HINTS + coach.REST_HINTS:
			c.lesson_flags["coach." + str(hint)] = true


func _close_title_layers() -> void:
	if main.playtest_intro != null:
		main.playtest_intro.close_intro()
	if main.has_method("_close_playtest_teaser"):
		main._close_playtest_teaser()
	if main.playtest_hub != null:
		main.playtest_hub.close_hub()
	if main.defeat_spotlight != null and main.defeat_spotlight.visible \
			and main.defeat_spotlight.has_method("dismiss"):
		main.defeat_spotlight.dismiss()
	_put("_playtest_boot", false)


func _credits_hall():
	if not _main_ok() or main.playtest_hub == null:
		return null
	var ts = main.playtest_hub.get("_title_screen")
	if ts == null:
		return null
	return ts.get("_codesigner_hall")


## --- small helpers ---

func _main_ok() -> bool:
	return main != null and is_instance_valid(main) and main.is_inside_tree()


func _put(prop: String, value: Variant) -> void:
	if prop in main:
		main.set(prop, value)


func _hand(id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _uid_of(id: String) -> int:
	var it: Dictionary = _hand(id)
	return int(it.get("uid", -1)) if not it.is_empty() else -1


func _seat_of(id: String) -> int:
	for i in main.wheel.size():
		if typeof(main.wheel[i]) == TYPE_DICTIONARY and str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _chain_rows(areas: Array, here: int) -> Array:
	var rows: Array = []
	for i in areas.size():
		var state := "shut"
		if i < here:
			state = "done"
		elif i == here:
			state = "here"
		elif i == here + 1:
			state = "open"
		rows.append({"name": str(areas[i]), "state": state})
	return rows


func _busy() -> bool:
	if bool(main._walker_busy) or main._wheel_busy() or str(main.phase) == "spinning" \
			or int(main._item_resolve_depth) > 0 or bool(main._undo_busy) or bool(main._spin_inflight):
		return true
	return main.has_method("overlay_anim_busy") and bool(main.overlay_anim_busy())


func _idle(secs: float) -> void:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	var quiet := 0
	while Time.get_ticks_msec() < end_ms and _main_ok():
		await _frames(1)
		if not _main_ok():
			return
		quiet = 0 if _busy() else quiet + 1
		if quiet >= 4:
			return


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(maxf(0.01, sec), true, false, false).timeout


func _load_stops() -> Array:
	var path: String = playlist_path if playlist_path.strip_edges() != "" else PLAYLIST_PATH
	var scr: Script = load(path) as Script
	if scr == null:
		return []
	var out: Array = []
	for s in scr.STOPS:
		if typeof(s) == TYPE_DICTIONARY:
			out.append(s)
	## Ctrl+F9 Will reel: Causal Clarity → Slice 7 → Domino-beat → Smooth Easing.
	## Separate playlist files so edits merge cleanly. Never preload scripts/dev/* from
	## runtime game code — ResourceLoader.exists + load only.
	if path == WILL_UNLOCK_PLAYLIST_PATH or path.ends_with("review_reel_will_unlock_playlist.gd"):
		_append_playlist_if_present(out, CAUSAL_CLARITY_PLAYLIST_PATH)
		_append_playlist_if_present(out, SLICE7_PLAYLIST_PATH)
		_append_playlist_if_present(out, DOMINO_BEAT_PLAYLIST_PATH)
		_append_playlist_if_present(out, SMOOTH_EASING_PLAYLIST_PATH)
		_append_playlist_if_present(out, LAWS_PLAYLIST_PATH)
		_append_playlist_if_present(out, MATCHUP_PLAYLIST_PATH)
	return out


func _append_playlist_if_present(out: Array, path: String) -> void:
	if out == null or path.strip_edges() == "":
		return
	if not ResourceLoader.exists(path):
		return
	var extra: Script = load(path) as Script
	if extra == null:
		return
	for s in extra.STOPS:
		if typeof(s) == TYPE_DICTIONARY:
			out.append(s)


func _do_set_reduce_motion(on: bool) -> String:
	if not _main_ok():
		return "the game went away"
	if main.has_method("_smooth_easing_review_set_reduce_motion"):
		main._smooth_easing_review_set_reduce_motion(on)
	elif main.settings_ui != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = on
	if on:
		stop_notes.append("Reduce motion is on for this stop.")
	return ""


## --- caption bar ---

func _build_bar() -> void:
	_bar = PanelContainer.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_bar.add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	margin.add_child(col)
	## Line 1: stop title (left) + controls (right). Caption stays out of this crush.
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	_title = _bar_label(18, BRASS_BRIGHT)
	_title.name = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_title)
	## One button per key, for the mouse. They never take keyboard focus, so Space still
	## goes to the reel's own key handling and never "presses" the last button clicked.
	var btn_row := HBoxContainer.new()
	btn_row.name = "Buttons"
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_row.add_theme_constant_override("separation", 6)
	btn_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(btn_row)
	for spec in [["prev", "Prev", prev], ["next", "Next", next], ["replay", "Replay FX", replay],
			["move", "Move Bar", move_bar], ["exit", "Exit", leave]]:
		var b: Button = _bar_button(str(spec[1]))
		b.name = "Btn" + str(spec[0]).capitalize()
		b.pressed.connect(spec[2])
		btn_row.add_child(b)
		_buttons[str(spec[0])] = b
	_legend = _bar_label(13, BRASS)
	_legend.name = "Legend"
	_legend.text = LEGEND
	## The game's own font draws arrows as 12 px pixel art in dark ink: unreadable on oak.
	var arrows := SystemFont.new()
	arrows.font_names = PackedStringArray(["Segoe UI", "Arial", "Helvetica Neue", "DejaVu Sans", "Noto Sans"])
	arrows.font_weight = 600
	_legend.add_theme_font_override("font", arrows)
	_legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_legend)
	## Line 2: what to look at — one or two short, readable lines full-width under controls.
	_look = _bar_label(17, CREAM)
	_look.name = "Look"
	_look.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_look.max_lines_visible = 2
	_look.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_look.custom_minimum_size = Vector2(400, 0)
	_look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_look)
	_place_bar()


func _bar_label(px: int, color: Color) -> Label:
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.add_theme_font_size_override("font_size", px)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lab.add_theme_constant_override("outline_size", 3)
	lab.add_theme_constant_override("line_spacing", 0)
	return lab


## A small brass-edged button on the bar. It acts on mouse-down (nothing to go wrong
## between press and release), works while the game is paused, and never takes focus.
func _bar_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.add_theme_font_size_override("font_size", 12)
	for state in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(state, CREAM)
	b.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	b.add_theme_color_override("font_pressed_color", OAK)
	b.add_theme_color_override("font_hover_pressed_color", OAK)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = OAK_LIGHT if state == "normal" or state == "disabled" else (BRASS_BRIGHT if state == "pressed" else Color("553a22"))
		if state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = BRASS_BRIGHT if state == "hover" else BRASS
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 9.0
		sb.content_margin_right = 9.0
		sb.content_margin_top = 0.0
		sb.content_margin_bottom = 1.0
		b.add_theme_stylebox_override(state, sb)
	return b


## The bar's button for "prev", "next", "replay", "move" or "exit".
func bar_button(id: String) -> Button:
	return _buttons.get(id, null) as Button


## Dark oak plank with one brass rule on the edge that faces the game.
func _place_bar() -> void:
	if _bar == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OAK, 0.95)
	sb.border_color = BRASS
	sb.border_width_top = 0 if bar_on_top else 2
	sb.border_width_bottom = 2 if bar_on_top else 0
	sb.shadow_color = Color(OAK_LIGHT, 0.9)
	sb.shadow_size = 2
	_bar.add_theme_stylebox_override("panel", sb)
	_fit_bar()


## Full width, only as tall as its text, flush with the top or bottom edge.
func _fit_bar() -> void:
	if _bar == null:
		return
	var h: float = _bar.get_combined_minimum_size().y
	var edge: float = 0.0 if bar_on_top else 1.0
	_bar.anchor_left = 0.0
	_bar.anchor_right = 1.0
	_bar.anchor_top = edge
	_bar.anchor_bottom = edge
	_bar.offset_left = 0.0
	_bar.offset_right = 0.0
	_bar.offset_top = 0.0 if bar_on_top else -h
	_bar.offset_bottom = h if bar_on_top else 0.0


func _paint_bar(stop: Dictionary, problem: String) -> void:
	if _title == null:
		return
	_title.text = _title_text(index)
	## Keep the caption to one or two short lines — never dump the full tip / notes.
	var text := str(stop.get("look", "")).strip_edges()
	if problem != "":
		text = "Could not stage: %s" % problem
	elif not stop_notes.is_empty():
		var note := str(stop_notes[stop_notes.size() - 1]).strip_edges()
		if note != "" and text.find(note) < 0 and note.length() <= 48:
			text = "%s · %s" % [text, note] if text != "" else note
	if text.length() > 140:
		text = text.substr(0, 137) + "…"
	_look.text = text
	_look.add_theme_color_override("font_color", WARN if problem != "" else CREAM)
	_fit_bar()
	## After layout, re-pin sticky map tip if this is the Abyss Lantern stop.
	if stop_ok and str(stop.get("id", "")) == "will_map_abyss_lantern":
		call_deferred("_keep_abyss_lantern_tip")


func _title_text(i: int) -> String:
	if i < 0 or i >= stops.size():
		return ""
	return "Stop %d / %d — %s" % [i + 1, stops.size(), str(stops[i].get("title", ""))]


func bar_rect() -> Rect2:
	return _bar.get_global_rect() if _bar != null else Rect2()


## --- keeping the hotbar clear of the bar ---

## How far the game screen should end above the bottom edge: the bar's height on a fight
## stop while the bar is at the bottom, otherwise nothing.
func _lift_wanted() -> float:
	if not active or _leaving or bar_on_top or _bar == null:
		return 0.0
	if index < 0 or index >= stops.size() or str(stops[index].get("scene", "")) != "fight":
		return 0.0
	return ceilf(_bar.get_combined_minimum_size().y)


## The game lays itself out inside its own root; pull that root's bottom edge up and the
## game's own layout code does the rest. Nothing in the game is edited or moved by hand.
func _sync_lift() -> void:
	var want: float = _lift_wanted()
	if _lift_main != null and (not is_instance_valid(_lift_main) or _lift_main != main):
		## The game was reloaded: the new one starts untouched.
		_lift_main = null
		_lift = 0.0
	if not _main_ok() or not (main is Control):
		return
	if is_equal_approx(want, _lift):
		return
	var game := main as Control
	if _lift_main == null:
		_lift_main = main
		_lift_base = game.offset_bottom
	game.offset_bottom = _lift_base - want
	_lift = want
	if want <= 0.0:
		_lift_main = null
	if main.has_method("_layout_play_field"):
		main._layout_play_field()


func lift() -> float:
	return _lift


## --- save guard ---

static func _user_files(dir_rel: String, out: Array) -> void:
	var d := DirAccess.open("user://" + dir_rel)
	if d == null:
		return
	d.include_hidden = true
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if n != "." and n != "..":
			var rel: String = n if dir_rel == "" else dir_rel + "/" + n
			if d.current_is_dir():
				if not (dir_rel == "" and SKIP_DIRS.has(n)):
					_user_files(rel, out)
			else:
				out.append(rel)
		n = d.get_next()
	d.list_dir_end()


## Copy every save file aside. The manifest goes last: it is what says "a backup is here".
static func snapshot_saves() -> bool:
	if FileAccess.file_exists(MANIFEST):
		## A reel that never got to put its files back. Do that first.
		if not restore_saves():
			return false
	_drop_backup()
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP_DIR)) != OK \
			and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(BACKUP_DIR)):
		return false
	var files: Array = []
	_user_files("", files)
	var entries: Array = []
	for i in files.size():
		var rel := str(files[i])
		var bytes := FileAccess.get_file_as_bytes("user://" + rel)
		if FileAccess.get_open_error() != OK:
			_drop_backup()
			return false
		var bak := "f%d.bin" % i
		if not _store_bytes(BACKUP_DIR + "/" + bak, bytes):
			_drop_backup()
			return false
		entries.append({"rel": rel, "bak": bak, "size": bytes.size()})
	var f := FileAccess.open(MANIFEST, FileAccess.WRITE)
	if f == null:
		_drop_backup()
		return false
	f.store_string(JSON.stringify({"files": entries}))
	f.close()
	return true


## Put the files back exactly: new files go, changed files are rewritten, the rest is left alone.
static func restore_saves() -> bool:
	if not FileAccess.file_exists(MANIFEST):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("files", null)) != TYPE_ARRAY:
		## Half-written manifest: the backup never finished, so nothing was staged on top of it.
		_drop_backup()
		return false
	var entries: Array = parsed["files"]
	var keep := {}
	for e in entries:
		keep[str(e.get("rel", ""))] = true
	var ok := true
	var now: Array = []
	_user_files("", now)
	for rel in now:
		if not keep.has(str(rel)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + str(rel)))
	for e in entries:
		var rel := str(e.get("rel", ""))
		var bak: String = BACKUP_DIR + "/" + str(e.get("bak", ""))
		if not FileAccess.file_exists(bak):
			ok = false
			continue
		var want := FileAccess.get_file_as_bytes(bak)
		if want.size() != int(e.get("size", -1)):
			ok = false
			continue
		var path: String = "user://" + rel
		if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == want:
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		if not _store_bytes(path, want):
			ok = false
	if ok:
		_drop_backup()
	else:
		push_warning("Review Reel: some save files could not be put back; the backup is kept in %s." % ProjectSettings.globalize_path(BACKUP_DIR))
	return ok


## Boot: a reel that was killed mid-way left its backup behind. Put the save back.
static func recover_saves() -> void:
	if FileAccess.file_exists(MANIFEST):
		if restore_saves():
			print("Review Reel: the save was put back as it was before the last reel.")


static func _store_bytes(path: String, bytes: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	return true


static func _drop_backup() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(BACKUP_DIR)
	var d := DirAccess.open(BACKUP_DIR)
	if d == null:
		return
	## Manifest first: without it, whatever is left is never mistaken for a backup.
	if FileAccess.file_exists(MANIFEST):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MANIFEST))
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if not d.current_is_dir():
			DirAccess.remove_absolute(abs_dir.path_join(n))
		n = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(abs_dir)


## --- Slice 8: cabin and map world-state polish review stops. ---

## Stage the Will / Lantern state for a Slice 8 review stop, in memory only.
func _slice8_stage_state(pct: String) -> void:
	if main._campaign == null:
		return
	var state: Dictionary = main._campaign.state
	var rules: Dictionary = main._campaign.rules
	var will: Dictionary = WILL_RULES.blank()
	var plan: Array = main._will_plan() if main.has_method("_will_plan") else []
	state["tithe_lantern_owned"] = false
	state["tithe_ceremony_seen"] = false
	state["mudroom_loadout"] = []
	var c = main.home_cabin
	match pct:
		"0%":
			state["map_pieces"] = ["b1"]
		"50%":
			## Areas follow the shown notches (the Will strips areas no shown notch opened),
			## so stage through the notch that opens Ashen Crypt.
			var upto := 0
			for j in plan.size():
				if str(plan[j].get("opens", "")) == "b3":
					upto = j + 1
					break
			will["notches"] = upto
			will["shown"] = upto
			WILL_RULES.catch_up(will, plan)
			will["fresh"] = []
			state["map_pieces"] = ["b1", "b2", "b3"]
			## About halfway through the next notch.
			if upto < plan.size():
				var notch: Dictionary = plan[upto]
				var from: int = int(notch["at"]) - int(notch["cost"])
				will["points"] = from + int(round(float(notch["cost"]) * 0.5))
			elif upto > 0:
				will["points"] = int(plan[upto - 1]["at"])
		_:
			will["notches"] = plan.size()
			will["shown"] = plan.size()
			WILL_RULES.catch_up(will, plan)
			will["fresh"] = []
			will["areas"] = ["b2", "b3", "b4", "b5"]
			will["points"] = 2000
			state["map_pieces"] = ["b1", "b2", "b3", "b4", "b5"]
			state["tithe_lantern_owned"] = true
			state["tithe_ceremony_seen"] = true
			state["mudroom_loadout"] = ["tithe_lantern"]
			if c != null and "lantern_best" in c:
				c.lantern_best = 5
	if pct != "Abyss ready" and c != null and "lantern_best" in c:
		c.lantern_best = 0
	state["will"] = will
	state["endless_unlocked"] = false


func _do_slice8_cabin(pct: String) -> String:
	var c = main.home_cabin
	if c == null or not c.visible:
		return "the cabin is not open"
	_slice8_stage_state(pct)
	if c.get("_will") != null and c._will.visible and c._will.has_method("close"):
		c._will.close()
	if main.campaign_map != null and main.campaign_map.visible and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	if c.has_method("_refresh_tithe_mantel"):
		c._refresh_tithe_mantel()
	var main_room = c._rooms.get("main") if c.get("_rooms") != null else null
	if main_room == null or main_room.get("will_ledger") == null:
		return "the Front Room has no Will ledger"
	var ledger = main_room.will_ledger
	if c.has_method("will_ledger_facts"):
		ledger.set_facts(c.will_ledger_facts())
	await _frames(6)
	var f: Dictionary = ledger.facts() if ledger.has_method("facts") else {}
	var filled: int = ledger.seals_filled() if ledger.has_method("seals_filled") else -1
	var mantel = c.get("_tithe_mantel")
	var stage := -1
	if mantel != null and is_instance_valid(mantel) and mantel.has_method("warmth_stage"):
		stage = int(mantel.warmth_stage())
	stop_notes.append("Seals filled %d/5 (share %.2f). Lantern warmth %s." % [filled, float(f.get("share", 0.0)), str(stage) if stage > 0 else "-"])
	return ""


func _do_slice8_map(pct: String) -> String:
	if main._campaign == null or main.campaign_map == null:
		return "the campaign map is missing"
	_slice8_stage_state(pct)
	var rules: Dictionary = main._campaign.rules
	var state: Dictionary = main._campaign.state
	if main.home_cabin != null and main.home_cabin.visible:
		_set_cabin_map_backdrop_frozen_safe(true)
	main.campaign_map.show_map(rules, state, main.monsters_by_id, {})
	await _frames(8)
	if not main.campaign_map.visible:
		return "the map did not open"
	var held = main.campaign_map.held_map() if main.campaign_map.has_method("held_map") else main.campaign_map.get("_held")
	if held == null:
		return "the held map is missing"
	var glow: int = held.abyss_lantern_seal_glowing() if held.has_method("abyss_lantern_seal_glowing") else -2
	stop_notes.append("Abyss Lantern seal: %s." % ("glowing" if glow == 1 else ("quiet" if glow == 0 else "missing")))
	return ""


func _do_slice8_rest(pct: String) -> String:
	var rx = main.rope_exit
	if rx == null or not rx.visible:
		return "the rest room is not on screen"
	await _frames(4)
	var post = rx.get("_lantern_post")
	if post == null or not bool(post.visible):
		return "the Lantern post is not showing (Lantern not in the staged haul)"
	## The rest scene caps `here` at the fourth belly, so the Abyss rest is set here.
	var stage: int = rx.lantern_warmth_stage() if rx.has_method("lantern_warmth_stage") else -1
	stop_notes.append("Lantern warmth %d/5." % stage)
	return ""
