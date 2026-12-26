extends CanvasLayer
## F9 Review Reel. Dev only: main.gd loads this by path, never in a web build.
##
## F9 anywhere in a play session steps through a playlist of real game states, one after
## another, with a slim caption bar that says what to look at. The stops are data in
## review_reel_playlist.gd; this file only knows how to stage a scene and run a step.
##
## Keys while the reel is up (all swallowed here, so Space never Spins):
##   Space / Right  next stop      Left  previous stop     R  replay this stop's FX
##   T  move the bar top/bottom    Esc or F9  leave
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

const SELF_PATH := "res://scripts/dev/review_reel.gd"
const PLAYLIST_PATH := "res://scripts/dev/review_reel_playlist.gd"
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
const STUCK_MS := 25000

var main: Node = null
var active: bool = false
var index: int = -1
var stops: Array = []
var bar_on_top: bool = false
## What the stop on screen came to: for the bar and for the selftest.
var stop_ok: bool = false
var stop_error: String = ""
var stop_notes: Array = []
var replay_error: String = ""
var replay_busy: bool = false

var _want: int = 0
var _running: bool = false
var _run_ms: int = 0
var _leaving: bool = false
var _gen: int = 0
var _fx_gen: int = 0
var _cycle_i: int = 0
## The rest-room stop on screen (empty when the stop is not the rest room), and where
## Sprout stands on its rail.
var _rest_stop: Dictionary = {}
var _rail_here: int = 0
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


## --- keys ---

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	var code: int = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	if not active:
		## Shift+F9 stays with the text audit.
		if code == KEY_F9 and not k.shift_pressed:
			get_viewport().set_input_as_handled()
			if k.pressed and not k.echo and not _leaving:
				enter()
		return
	if code == KEY_F9 and k.shift_pressed:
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
	if not active:
		return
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


## --- in and out ---

func enter() -> void:
	if active or _leaving or not _main_ok():
		return
	stops = _load_stops()
	if stops.is_empty():
		push_warning("Review Reel: the playlist is empty.")
		return
	if not snapshot_saves():
		push_warning("Review Reel: could not back the save up, so it will not start.")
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
	_sync_lift()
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
	if _running and Time.get_ticks_msec() - _run_ms < STUCK_MS:
		return
	_running = true
	_gen += 1
	var gen: int = _gen
	var first := true
	while active and gen == _gen and (first or _want != index):
		first = false
		_run_ms = Time.get_ticks_msec()
		await _show_stop(_want, gen)
	if gen == _gen:
		_running = false


func _show_stop(i: int, gen: int) -> void:
	var stop: Dictionary = stops[i]
	_fx_gen += 1
	index = i
	stop_ok = false
	stop_error = ""
	stop_notes = []
	replay_error = ""
	_cycle_i = 0
	_paint_bar(stop, "")
	_sync_lift()
	var err: String = await _stage(stop)
	if not active or gen != _gen:
		return
	stop_ok = err == ""
	stop_error = err
	_paint_bar(stop, err)
	stop_settled.emit(i, stop_ok, err)
	if stop_ok and bool(stop.get("auto", false)):
		_run_replay(i, false)


func _stage(stop: Dictionary) -> String:
	if not _main_ok():
		return "the game is not loaded"
	await _quiesce()
	if not _main_ok():
		return "the game went away"
	var err := ""
	match str(stop.get("scene", "")):
		"fight":
			err = await _scene_fight(stop)
		"rest":
			err = await _scene_rest(stop)
		"will_hall":
			err = await _scene_will_hall(stop)
		"credits_hall":
			err = await _scene_credits_hall(stop)
		_:
			err = "unknown scene '%s'" % str(stop.get("scene", ""))
	if err != "":
		return err
	return await _run_steps(stop.get("after", []), stop, _fx_gen)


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
		"hover_credit":
			return _do_hover_credit(str(step.get("id", "")))
		_:
			return "unknown step '%s'" % str(step.get("do", ""))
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
	var areas: Array = stop.get("areas", [])
	var here: int = clampi(int(stop.get("here", 0)), 0, maxi(0, areas.size() - 2))
	if areas.size() < 2:
		return "the stop lists fewer than two areas"
	main.in_tutorial = false
	main.in_delve = true
	_put("_campaign_on", false)
	main.phase = "rest"
	main.facing_index = -1
	main.dungeons_cleared = here + 1
	main.hotbar.clear()
	for id in stop.get("items", []):
		if not main.items_by_id.has(str(id)):
			return "item '%s' is not in the catalog" % str(id)
		main.hotbar.append(main._make_item(str(id)))
	main._hotbar_sig = ""
	if main.overlay != null:
		main.overlay.visible = false
	if main.play_field != null:
		main.play_field.visible = false
	rx.z_index = 200
	rx.open_instant = true
	rx.open_exit(here + 1, main._rope_loot_rows() if main.has_method("_rope_loot_rows") else [])
	rx.modulate.a = 1.0
	_rest_stop = stop
	_rail_here = here
	_apply_rest_mode()
	await _frames(4)
	if not rx.visible:
		return "the rest room did not open"
	var rail = rx.get("_chain")
	if rail == null or not rail.visible:
		return "the compass rail is not showing"
	return ""


## Tell the rest room which area was cleared and which comes next, the way a story run does.
func _apply_rest_mode() -> void:
	var areas: Array = _rest_stop.get("areas", [])
	var here: int = clampi(_rail_here, 0, maxi(0, areas.size() - 1))
	var base: int = clampi(int(_rest_stop.get("here", 0)), 0, maxi(0, areas.size() - 2))
	var sign_i: int = (base + 1 + _cycle_i) % areas.size()
	main.rope_exit.apply_exit_mode(true, true, false, {
		"biome": str(areas[base]),
		"n": 2,
		"quota": 5,
		"next": str(areas[sign_i]),
		"next_id": "b%d" % (sign_i + 1),
		"show_next": true,
		"portal_alive": true,
		"chain": _chain_rows(areas, here),
	}, false)


## The staged fight has no story run behind it, so whenever the game redraws the rest room
## it puts the rail away and blanks the sign. Put them back.
func _keep_rest_rail() -> void:
	if _rest_stop.is_empty() or _leaving or not _main_ok():
		return
	var rx = main.rope_exit
	if rx == null or not rx.visible or str(main.phase) != "rest":
		return
	var rail = rx.get("_chain")
	if rail != null and rail.stops.is_empty():
		_apply_rest_mode()


func _scene_will_hall(_stop: Dictionary) -> String:
	var c = main.home_cabin
	if c == null:
		return "the cabin is missing"
	if not main.has_method("_will_shelf_burst"):
		return "Grandpa's Will is not in this build"
	_close_title_layers()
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
	if not c.rooms_unlocked.has("hall"):
		c.rooms_unlocked.append("hall")
	if main.overlay != null:
		main.overlay.visible = false
	## show_menu waits on any talk the cabin starts; do not wait with it.
	c.show_menu("hall")
	var end_ms: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end_ms and not (c.visible and str(c.get("_current_room")) == "hall"):
		await _frames(1)
		if not _main_ok():
			return "the game went away"
	await _frames(6)
	if not c.visible:
		return "the cabin did not open"
	if str(c.get("_current_room")) != "hall":
		return "the cabin opened on '%s', not the hall" % str(c.get("_current_room"))
	if main.settings_ui != null and bool(main.settings_ui.get("reduce_motion")):
		stop_notes.append("Reduce motion is on, so the bar fills without sparks.")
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
	## All in memory: the bar starts empty toward the next reveal, then one shelf item lands.
	main._dev_will_jump("b2", false)
	var will: Dictionary = main._campaign.state.get("will", {})
	will["points"] = int(will.get("points", 0)) + pts
	main._campaign.state["will"] = will
	main._will_scroll()
	main._will_shelf_pts = {id: pts}
	main._will_visual_hold = pts
	main._will_seen = int(will["points"]) - pts
	await main._will_shelf_prepare()
	if not _main_ok():
		return ""
	if main.will_strip == null or not main.will_strip.visible:
		return "the Will bar did not slide in"
	await main._will_shelf_burst(id)
	if not _main_ok():
		return ""
	await _wait(0.6)
	if not _main_ok():
		return ""
	await main._will_shelf_finish()
	return ""


func _do_hover_credit(id: String) -> String:
	var hall = _credits_hall()
	if hall == null or not hall.is_open():
		return "the hall is not open"
	if not hall.show_hover_for(id):
		return "'%s' has no card to show in the hall" % id
	return ""


## --- cleaning up between stops ---

## Put the game in a calm, empty state whatever was on screen: the last stop, or the
## game Nathan was playing when he pressed F9.
func _quiesce() -> void:
	var tree: SceneTree = get_tree()
	_rest_stop = {}
	tree.paused = false
	_put("_mill_seq", int(main.get("_mill_seq")) + 1)
	_put("_playtest_boot", false)
	## Credits hall, then the title under it.
	var hall = _credits_hall()
	if hall != null and hall.is_open():
		hall.close()
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
	## Pause menu, Will card and bar.
	if main.settings_ui != null and main.settings_ui.visible and main.settings_ui.has_method("close_menu"):
		main.settings_ui.close_menu()
	var will_card = main.get("will_card")
	if will_card != null and will_card.has_method("is_open") and will_card.is_open():
		will_card.close_card()
	var strip = main.get("will_strip")
	if strip != null and strip.has_method("go"):
		strip.go("off", true)
	for flag in ["_will_hall_ceremony", "_will_busy", "_topup_playing", "_rest_hello", "_soup_cooking",
			"_auto_soup_playing", "_soup_lesson_queued", "_rest_lesson_queued"]:
		_put(flag, false)
	_put("_will_visual_hold", 0)
	if "_will_shelf_pts" in main:
		main._will_shelf_pts = {}
	## Cabin.
	if main.home_cabin != null:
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
	await _frames(2)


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
	var scr: Script = load(PLAYLIST_PATH) as Script
	if scr == null:
		return []
	var out: Array = []
	for s in scr.STOPS:
		if typeof(s) == TYPE_DICTIONARY:
			out.append(s)
	return out


## --- caption bar ---

func _build_bar() -> void:
	_bar = PanelContainer.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_bottom", 0)
	_bar.add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -6)
	margin.add_child(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	_title = _bar_label(14, BRASS_BRIGHT)
	_title.name = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_title)
	_legend = _bar_label(12, BRASS)
	_legend.name = "Legend"
	_legend.text = LEGEND
	## The game's own font draws arrows as 12 px pixel art in dark ink: unreadable on oak.
	var arrows := SystemFont.new()
	arrows.font_names = PackedStringArray(["Segoe UI", "Arial", "Helvetica Neue", "DejaVu Sans", "Noto Sans"])
	arrows.font_weight = 600
	_legend.add_theme_font_override("font", arrows)
	_legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_legend)
	_look = _bar_label(13, CREAM)
	_look.name = "Look"
	_look.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_look.custom_minimum_size = Vector2(200, 0)
	col.add_child(_look)
	_place_bar()


func _bar_label(px: int, color: Color) -> Label:
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.add_theme_font_size_override("font_size", px)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lab.add_theme_constant_override("outline_size", 3)
	lab.add_theme_constant_override("line_spacing", -2)
	return lab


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
	_title.text = "Stop %d / %d — %s" % [index + 1, stops.size(), str(stop.get("title", ""))]
	var text := str(stop.get("look", ""))
	for note in stop_notes:
		text += "  (" + str(note) + ")"
	if problem != "":
		text = "Could not stage this stop: %s.  %s" % [problem, text]
	_look.text = text
	_look.add_theme_color_override("font_color", WARN if problem != "" else CREAM)
	_fit_bar()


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
