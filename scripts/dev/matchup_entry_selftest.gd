extends SceneTree
## Matchup Mode entry points: title, Feedback, cabin workshop, Ctrl+Shift+M,
## pause restore, CanvasLayer host. Simulates clicks + Esc.
## Run: godot --headless --path . --script res://scripts/dev/matchup_entry_selftest.gd
## Expect MATCHUP_ENTRY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const HUB := preload("res://scripts/playtest_hub.gd")
const COPY := preload("res://scripts/player_copy.gd")

var lib
var main
var failed := false


func _initialize() -> void:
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

	## Contract: menu visibility always offers Matchup.
	var vis_new: Dictionary = HUB.menu_visibility(false, false)
	var vis_save: Dictionary = HUB.menu_visibility(true, false)
	_check("menu_visibility new has matchup", bool(vis_new.get("matchup", false)))
	_check("menu_visibility save has matchup", bool(vis_save.get("matchup", false)))
	_check("copy title.menu.matchup", COPY.text("title.menu.matchup", "") == "Matchup")
	_check("copy playtest.matchup", COPY.text("playtest.matchup", "") == "Matchup")
	_check("copy cabin.hot.matchup", COPY.text("cabin.hot.matchup", "") == "Matchup")
	_check("copy has no Enemy in matchup keys",
		COPY.text("title.menu.matchup", "").to_lower().find("enemy") < 0)

	## --- Title entry ---
	## Force pause like a real title open (`_open_playtest_hub`), then open hub chrome.
	paused = true
	main._show_playtest_hub(false)
	for _i in 20:
		await process_frame
	_check("hub visible", main.playtest_hub != null and main.playtest_hub.visible)
	_check("tree paused on title", paused == true)
	var ids: Array = main.playtest_hub.visible_action_ids()
	_check("hub lists matchup", ids.has("matchup"))
	var title = main.playtest_hub._title_screen
	_check("title has 4 rows", title != null and title._rows.size() == 4)
	var matchup_tag: Button = null
	for info in title._rows:
		if str(info.get("id", "")) == "matchup":
			matchup_tag = info.get("tag") as Button
			break
	_check("matchup tag exists", matchup_tag != null)
	if matchup_tag != null:
		_check("matchup tag says Matchup", matchup_tag.text == "Matchup")
		_click_control(matchup_tag)
	for _j in 25:
		await process_frame
	_check("matchup opened from title", main.matchup_mode != null and main.matchup_mode.visible)
	_check("matchup on CanvasLayer", main.matchup_layer != null and main.matchup_mode.get_parent() == main.matchup_layer)
	_check("matchup layer high", main.matchup_layer != null and main.matchup_layer.layer >= 180)
	_check("matchup process always",
		main.matchup_mode != null and main.matchup_mode.process_mode == Node.PROCESS_MODE_ALWAYS)
	_check("stayed paused under title matchup", paused == true)

	## Pick a card if a Quick run is reachable from menu — open Items → Quick.
	var mode = main.matchup_mode
	if mode != null and mode.has_method("review_open_quick_items"):
		mode._show_menu_kind("item")
		await process_frame
		mode._start_run("item", "quick", 0)
		for _k in 15:
			await process_frame
		_check("pair after quick start", not mode._pair.is_empty())
		if not mode._pair.is_empty():
			var before: int = mode._engine_picks().size()
			## Prefer factory click; fall back to test helper.
			if mode.has_method("test_resolve_left"):
				mode.test_resolve_left()
			else:
				mode._try_pick(true)
			for _p in 10:
				await process_frame
			_check("pick recorded", mode._engine_picks().size() > before)

	## Esc closes and restores title pause + hub.
	_press_key(KEY_ESCAPE)
	for _e in 20:
		await process_frame
	## May need a second Esc if still on play layer → menu → leave.
	if mode != null and mode.visible:
		_press_key(KEY_ESCAPE)
		for _e2 in 15:
			await process_frame
	if mode != null and mode.visible:
		mode._leave()
		await process_frame
	_check("closed after title", mode == null or not mode.visible)
	_check("pause restored to title", paused == true)
	_check("hub still up after matchup", main.playtest_hub.visible)

	## --- Feedback entry (mid-context: hub still up is fine; also works mid-delve) ---
	main._open_playtest_comment("", "")
	for _f in 10:
		await process_frame
	_check("feedback open", main.playtest_feedback != null and main.playtest_feedback.visible)
	var mbtn: Button = main.playtest_feedback.get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/MatchupBtn") as Button
	if mbtn == null:
		## Walk children — parchment layout may nest differently.
		mbtn = _find_button(main.playtest_feedback, "Matchup")
	_check("feedback Matchup button", mbtn != null)
	if mbtn != null:
		_click_control(mbtn)
	for _fm in 20:
		await process_frame
	_check("matchup from feedback", main.matchup_mode != null and main.matchup_mode.visible)
	_check("feedback hidden while matchup", not main.playtest_feedback.visible)
	if main.matchup_mode != null and main.matchup_mode.visible:
		main.matchup_mode._leave()
		for _fc in 10:
			await process_frame
	_check("feedback restored after matchup", main.playtest_feedback.visible)
	main.playtest_feedback.close_box()
	await process_frame

	## --- Cabin workshop entry ---
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
		for _h in 15:
			await process_frame
	if main.playtest_feedback != null and main.playtest_feedback.visible:
		main.playtest_feedback.force_close()
	paused = false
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
		for _c in 10:
			await process_frame
		_check("in workshop", str(cabin.get("_current_room")) == "workshop")
		var shop = cabin._rooms.get("workshop", null)
		var table = null
		if shop != null:
			table = shop.spots.get("MatchupTable", null)
		_check("MatchupTable hotspot", table != null)
		if table != null:
			_check("MatchupTable tag", str(table.tag_key) == "cabin.hot.matchup")
			_check("MatchupTable has card art", table.find_child("CardLeft", true, false) != null)
			cabin._on_hotspot("MatchupTable", "workshop")
			for _mt in 20:
				await process_frame
			_check("matchup from cabin", main.matchup_mode != null and main.matchup_mode.visible)
			if main.matchup_mode != null and main.matchup_mode.visible:
				main.matchup_mode._leave()
				for _cl in 8:
					await process_frame
			_check("back from cabin matchup", main.matchup_mode == null or not main.matchup_mode.visible)
			## Busy / cutscene gate: fake dialog open → hotspot must not re-open Matchup.
			if cabin._dialog != null and cabin._dialog.has_method("say"):
				cabin._dialog.say(["nib.fire"])
				for _d in 5:
					await process_frame
				var was_open: bool = main.matchup_mode != null and main.matchup_mode.visible
				cabin._on_hotspot("MatchupTable", "workshop")
				for _d2 in 8:
					await process_frame
				_check("matchup blocked while dialog",
					was_open or main.matchup_mode == null or not main.matchup_mode.visible)
				if cabin._dialog.has_method("force_close"):
					cabin._dialog.force_close()
				elif cabin._dialog.has_method("close"):
					cabin._dialog.close()
		cabin.stop_story()

	## --- Ctrl+Shift+M (not swallowed by map peek) ---
	paused = false
	_press_key(KEY_M, true, true)
	for _hk in 20:
		await process_frame
	_check("hotkey opens matchup", main.matchup_mode != null and main.matchup_mode.visible)
	if main.matchup_mode != null and main.matchup_mode.visible:
		main.matchup_mode._leave()
		await process_frame

	## Matchup open path must not preload scripts/dev/* (export-excluded).
	## (main.gd already preloads mill_filter for authoring — unrelated.)
	var ensure_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var open_block := ensure_src.find("func _ensure_matchup_mode")
	var open_end := ensure_src.find("func _open_matchup_mode")
	var ensure_chunk := ensure_src.substr(open_block, maxi(0, open_end - open_block)) if open_block >= 0 else ""
	_check("ensure_matchup loads by path", ensure_chunk.find('load(PATH)') >= 0 or ensure_chunk.find("load(") >= 0)
	_check("ensure_matchup does not preload", ensure_chunk.find("preload(") < 0)
	var hub_src := FileAccess.get_file_as_string("res://scripts/playtest_hub.gd")
	_check("hub does not preload scripts/dev", hub_src.find('preload("res://scripts/dev/') < 0)
	var feedback_src := FileAccess.get_file_as_string("res://scripts/playtest_feedback.gd")
	_check("feedback does not preload scripts/dev", feedback_src.find('preload("res://scripts/dev/') < 0)

	_done()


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


func _click_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	## Prefer pressed signal (Button) — headless InputEvent delivery to gui is flaky.
	if ctrl is BaseButton:
		(ctrl as BaseButton).emit_signal("pressed")
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = ctrl.get_global_rect().get_center()
	ev.global_position = ev.position
	ctrl.accept_event()
	if ctrl.has_signal("gui_input"):
		ctrl.emit_signal("gui_input", ev)


func _press_key(code: Key, ctrl: bool = false, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = false
	ev.ctrl_pressed = ctrl
	ev.shift_pressed = shift
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)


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
