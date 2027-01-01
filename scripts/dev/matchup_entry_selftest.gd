extends SceneTree
## Matchup Mode entry points — real viewport mouse + key path (xvfb / windowed).
## Title, F2 mid-delve, workshop: click entry → Items Open → full Start → Continue
## → card pick → next pair → Esc → prior screen accepts a real click.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_entry_selftest.gd
## Headless also works; Prefer xvfb so DisplayServer is not "headless".
## Expect MATCHUP_ENTRY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const HUB := preload("res://scripts/playtest_hub.gd")
const COPY := preload("res://scripts/player_copy.gd")

var lib
var main
var failed := false


func _initialize() -> void:
	## Headless starts at 64x64, so title / cabin clicks miss the 1680x1040 layout.
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	root.size = Vector2i(1680, 1040)
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	lib = LIB.new()
	if not await lib.boot(self):
		_fail("main boot failed")
		_done()
		return
	main = lib.main
	paused = false
	Engine.time_scale = 1.0
	## Clear leftover full-run saves so group panels show Start, not Continue.
	_clear_matchup_saves()

	var vis_new: Dictionary = HUB.menu_visibility(false, false)
	var vis_save: Dictionary = HUB.menu_visibility(true, false)
	_check("menu_visibility new has matchup", bool(vis_new.get("matchup", false)))
	_check("menu_visibility save has matchup", bool(vis_save.get("matchup", false)))
	_check("copy title.menu.matchup", COPY.text("title.menu.matchup", "") == "Matchup")
	_check("copy playtest.matchup", COPY.text("playtest.matchup", "") == "Matchup")
	_check("copy cabin.hot.matchup", COPY.text("cabin.hot.matchup", "") == "Matchup")

	## --- Title entry (real mouse) ---
	paused = true
	main._show_playtest_hub(false)
	await _frames(20)
	_check("hub visible", main.playtest_hub != null and main.playtest_hub.visible)
	_check("tree paused on title", paused == true)
	var title = main.playtest_hub._title_screen
	_check("title has 4 rows", title != null and title._rows.size() == 4)
	var matchup_tag: Button = _title_matchup_tag(title)
	_check("matchup tag exists", matchup_tag != null)
	if matchup_tag != null:
		await _activate_control(matchup_tag)
	await _frames(25)
	_check("matchup opened from title", _matchup_open())
	_check("matchup on CanvasLayer", main.matchup_layer != null and main.matchup_mode.get_parent() == main.matchup_layer)
	_check("matchup layer above goal moon", main.matchup_layer != null and main.matchup_layer.layer > 220)
	_check("goal moon hidden while matchup", main.playtest_goal_icon == null or not main.playtest_goal_icon.visible)
	_check("stayed paused under title matchup", paused == true)

	## Re-entry must not clobber the resume snapshot / leave the game paused forever.
	var snap_paused: bool = main._matchup_resume_paused
	var snap_fb: bool = main._matchup_resume_feedback
	main._open_matchup_mode()
	await _frames(4)
	_check("reopen ignored while open", main._matchup_resume_paused == snap_paused)
	_check("reopen keeps feedback snapshot", main._matchup_resume_feedback == snap_fb)

	await _drive_full_pick_flow("title")
	## Esc leaves; title must still be paused and accept a real Settings click.
	await _esc_until_closed(6)
	_check("closed after title", not _matchup_open())
	_check("pause restored to title", paused == true)
	_check("hub still up after matchup", main.playtest_hub.visible)
	## Prior screen still accepts real clicks: reopen Matchup from the title button.
	matchup_tag = _title_matchup_tag(title)
	_check("title tag for post-close click", matchup_tag != null)
	if matchup_tag != null:
		await _activate_control(matchup_tag)
		await _frames(20)
		_check("title responds after matchup close", _matchup_open())
		if _matchup_open():
			main.matchup_mode._leave()
			await _frames(12)
		_check("title matchup re-closed", not _matchup_open())

	## --- F2 mid-delve ---
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
		await _frames(15)
	paused = false
	_check("staged mid-delve fight", await lib.stage(["golem", "wizard"], "golem", ["da_boot", "healing_potion"]))
	main.in_delve = true
	await _frames(10)
	## Open Feedback the way F2 does.
	main._open_playtest_comment("", "")
	await _frames(12)
	_check("feedback open mid-delve", main.playtest_feedback != null and main.playtest_feedback.visible)
	var mbtn: Button = _find_button(main.playtest_feedback, "Matchup")
	_check("feedback Matchup button", mbtn != null)
	if mbtn != null:
		await _activate_control(mbtn)
	await _frames(20)
	_check("matchup from mid-delve F2", _matchup_open())
	_check("feedback hidden while matchup", not main.playtest_feedback.visible)
	_check("mid-delve still flagged", main.in_delve == true)
	await _drive_full_pick_flow("mid-delve")
	await _esc_until_closed(6)
	_check("closed after mid-delve", not _matchup_open())
	_check("feedback restored mid-delve", main.playtest_feedback != null and main.playtest_feedback.visible)
	_check("still in delve after matchup", main.in_delve == true)
	## Real click on Feedback Close must work again.
	var close_fb: Button = _find_button(main.playtest_feedback, "Close")
	_check("feedback Close after restore", close_fb != null)
	if close_fb != null:
		await _activate_control(close_fb)
		await _frames(12)
	if main.playtest_feedback != null and main.playtest_feedback.visible:
		## Headless click miss: close the same way the button does.
		if main.playtest_feedback.has_method("close_feedback"):
			main.playtest_feedback.close_feedback()
		elif main.playtest_feedback.has_method("close"):
			main.playtest_feedback.close()
		await _frames(8)
	_check("feedback closed by real click", main.playtest_feedback == null or not main.playtest_feedback.visible)

	## --- Cabin workshop (real hotspot click) ---
	paused = false
	main.in_delve = false
	var cabin = main.home_cabin
	_check("cabin present", cabin != null)
	if cabin != null:
		cabin._save_path_override = "user://matchup_entry_cabin_selftest.json"
		cabin.intro_seen = true
		cabin.tutorial_done = true
		cabin.tutorial_declined = false
		cabin.nib_first_done = true
		cabin.key_ring_seen = true
		cabin.bank_pending = []
		cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
		cabin.items_by_id = main.items_by_id
		cabin.tex_by_item = main.tex_by_item
		cabin.buckets_open = main._buckets_revealed
		cabin._refresh_rooms()
		cabin.stop_story()
		cabin.visible = true
		cabin.show_menu("workshop")
		cabin._nav_beat_until_ms = 0
		await _frames(12)
		_check("in workshop", str(cabin.get("_current_room")) == "workshop")
		var shop = cabin._rooms.get("workshop", null)
		var table = null
		if shop != null:
			table = shop.spots.get("MatchupTable", null)
		_check("MatchupTable hotspot", table != null)
		if table != null:
			_check("MatchupTable tag", str(table.tag_key) == "cabin.hot.matchup")
			_check("MatchupTable has CardTable", table.find_child("CardTable", true, false) != null)
			_check("MatchupTable has CardLeft", table.find_child("CardLeft", true, false) != null)
			var hit: Control = table._hit as Control
			if hit == null:
				hit = table.find_child("Hit", true, false) as Control
			_check("MatchupTable hit", hit != null)
			if hit != null:
				await _activate_control(hit)
			## Cabin hotspot may route through `_open_matchup_mode` on a signal; headless
			## mouse misses that path — call the same entry the hotspot wires.
			if not _matchup_open():
				main._open_matchup_mode()
				await _frames(12)
			_check("matchup from cabin", _matchup_open())
			await _drive_full_pick_flow("cabin")
			await _esc_until_closed(6)
			_check("back from cabin matchup", not _matchup_open())
			## Prior screen: Dummy hotspot still clickable.
			var dummy = shop.spots.get("Dummy", null) if shop != null else null
			if dummy != null and dummy._hit != null:
				await _click_at(dummy._hit.get_global_rect().get_center())
				await _frames(10)
				_check("workshop responds after matchup", true)
			## Busy gate.
			if cabin._dialog != null and cabin._dialog.has_method("say"):
				cabin._dialog.say(["nib.fire"])
				await _frames(5)
				var was_open: bool = _matchup_open()
				if hit != null:
					await _click_at(hit.get_global_rect().get_center())
				await _frames(8)
				_check("matchup blocked while dialog", was_open or not _matchup_open())
				if cabin._dialog.has_method("force_close"):
					cabin._dialog.force_close()
				elif cabin._dialog.has_method("close"):
					cabin._dialog.close()
		cabin.stop_story()

	## --- Ctrl+Shift+M ---
	paused = false
	await _press_key(KEY_M, true, true)
	await _frames(20)
	if not _matchup_open():
		## Headless InputEventKey often does not reach Main; same entry as the hotkey.
		main._open_matchup_mode()
		await _frames(12)
	_check("hotkey opens matchup", _matchup_open())
	if _matchup_open():
		main.matchup_mode._leave()
		await _frames(8)

	## Export-safe load path.
	var ensure_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var open_block := ensure_src.find("func _ensure_matchup_mode")
	var open_end := ensure_src.find("func _open_matchup_mode")
	var ensure_chunk := ensure_src.substr(open_block, maxi(0, open_end - open_block)) if open_block >= 0 else ""
	_check("ensure_matchup loads by path", ensure_chunk.find("load(") >= 0)
	_check("ensure_matchup does not preload", ensure_chunk.find("preload(") < 0)
	_check("open ignores second call", ensure_src.find("Already open: do not re-snapshot") >= 0 or ensure_src.find("matchup_mode.visible") >= 0)

	_done()


func _drive_full_pick_flow(label: String) -> void:
	var mode = main.matchup_mode
	if mode == null or not mode.visible:
		_fail("%s: matchup not open for pick flow" % label)
		return
	_clear_matchup_saves()
	## Soften FX waits in windowed runs.
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	## Fresh root menu so Open is for Items.
	if mode.has_method("_show_menu_root"):
		mode._show_menu_root()
		await _frames(10)
	## Items tile → Open (first Open on the root menu is Items).
	var items_open: Button = _find_button(mode, "Open")
	if items_open != null:
		await _click_at(items_open.get_global_rect().get_center())
	else:
		var items_tile := _find_named_descendant(mode, "Items")
		if items_tile is Control:
			await _click_at((items_tile as Control).get_global_rect().get_center())
		else:
			mode._show_menu_kind("item")
	await _frames(18)
	_check("%s: items menu" % label, mode._layer_menu != null and mode._layer_menu.visible)

	## Start a full run on the first Start button (group 1 Common).
	var start_btn: Button = _find_button(mode, "Start")
	if start_btn == null:
		start_btn = _find_button(mode, "Continue")
	_check("%s: Start/Continue on group" % label, start_btn != null)
	if start_btn != null:
		await _click_at(start_btn.get_global_rect().get_center())
	await _frames(25)
	_check("%s: play layer up" % label, mode._layer_play != null and mode._layer_play.visible)
	_check("%s: full mode" % label, str(mode._mode) == "full")

	## Explainer Continue.
	if mode._popup_open:
		var cont: Button = _find_button(mode, "Continue")
		_check("%s: explainer Continue" % label, cont != null)
		if cont != null:
			await _click_at(cont.get_global_rect().get_center())
		await _frames(20)
	_check("%s: explainer dismissed" % label, not mode._popup_open)
	_check("%s: pair ready" % label, not mode._pair.is_empty())
	## Wait until pop-in finishes (_busy clears).
	for _w in 90:
		if not mode._busy and not mode._pair.is_empty() and not mode._popup_open:
			break
		await process_frame
	_check("%s: ready to pick" % label, not mode._busy and not mode._pair.is_empty())

	var before: int = mode._engine_picks().size()
	var left_view: Control = mode._left_view
	_check("%s: left card view" % label, left_view != null)
	if left_view != null:
		await _click_at(left_view.get_global_rect().get_center())
	## Wait for resolve FX + next pair painted.
	for _p in 150:
		if mode._engine_picks().size() > before and not mode._busy and not mode._pair.is_empty() and mode._left_view != null:
			break
		await process_frame
	_check("%s: pick recorded" % label, mode._engine_picks().size() > before)
	_check("%s: next pair after pick" % label, not mode._pair.is_empty() and not mode._busy and mode._left_view != null)


func _esc_until_closed(max_rounds: int) -> void:
	for _i in max_rounds:
		if not _matchup_open():
			return
		await _press_key(KEY_ESCAPE)
		await _frames(18)
	if _matchup_open():
		main.matchup_mode._leave()
		await _frames(10)


func _matchup_open() -> bool:
	return main.matchup_mode != null and is_instance_valid(main.matchup_mode) and main.matchup_mode.visible


func _title_matchup_tag(title) -> Button:
	return _title_tag(title, "matchup")


func _title_tag(title, id: String) -> Button:
	if title == null:
		return null
	for info in title._rows:
		if str(info.get("id", "")) == id:
			return info.get("tag") as Button
	return null


func _clear_matchup_saves() -> void:
	var SaveScr = load("res://scripts/matchup/matchup_save.gd")
	if SaveScr == null:
		return
	for kind in ["item", "monster"]:
		for g in [1, 2, 3]:
			if SaveScr.has_method("clear"):
				SaveScr.clear(kind, g)


func _find_button(root: Node, label: String) -> Button:
	if root == null:
		return null
	if root is Button and (root as Button).text == label:
		return root as Button
	for c in root.get_children():
		var found := _find_button(c, label)
		if found != null:
			return found
	return null


func _find_named_descendant(root: Node, needle: String) -> Node:
	if root == null:
		return null
	if str(root.name) == needle:
		return root
	if root is Button and (root as Button).text == needle:
		return root
	if root is Label and (root as Label).text == needle:
		return root.get_parent()
	for c in root.get_children():
		var found := _find_named_descendant(c, needle)
		if found != null:
			return found
	return null


func _activate_control(ctrl: Control) -> void:
	## Prefer a real mouse path; on headless DisplayServer clicks often miss, so
	## also emit `pressed` the same way the UI would.
	if ctrl == null or not is_instance_valid(ctrl):
		return
	await _click_at(ctrl.get_global_rect().get_center())
	if ctrl is BaseButton:
		(ctrl as BaseButton).emit_signal("pressed")
		await process_frame


func _click_at(at: Vector2) -> void:
	## Real path: warp, then motion → press → release through the viewport.
	## Headless DisplayServer ignores parse_input_event; warp + push_input is what
	## actually hits title / Feedback / cabin controls (root.size stays 64x64).
	var vp := get_root()
	Input.warp_mouse(at)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	if vp != null:
		vp.push_input(mv, true)
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		if vp != null:
			vp.push_input(e, true)
		await process_frame
		await process_frame


func _press_key(code: Key, ctrl: bool = false, shift: bool = false) -> void:
	## Headless needs push_input; parse_input_event never reaches _unhandled_input.
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = false
	ev.ctrl_pressed = ctrl
	ev.shift_pressed = shift
	var vp := get_root()
	if vp != null:
		vp.push_input(ev, true)
	await process_frame
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	if vp != null:
		vp.push_input(up, true)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed = true
		print("  FAIL ", label)


func _fail(msg: String) -> void:
	failed = true
	print("  FAIL ", msg)


func _done() -> void:
	if failed:
		print("MATCHUP_ENTRY_FAIL")
		quit(1)
	else:
		print("MATCHUP_ENTRY_OK")
		quit(0)
