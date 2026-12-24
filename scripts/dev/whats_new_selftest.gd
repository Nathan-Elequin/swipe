extends SceneTree
## The "What's new" note: a brand-new player is never shown it, a returning player sees
## the tag at the cabin until they read it, and feedback carries the build number.
## Run: godot --headless --path . --script res://scripts/dev/whats_new_selftest.gd
## Expect WHATS_NEW_OK.

const CARD := preload("res://scripts/ui/whats_new_card.gd")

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

	## --- The note itself. ---
	var notes: Array = CARD.notes()
	_check("there is a note to show", not notes.is_empty() and CARD.latest_id() != "")
	var ids := {}
	for n in notes:
		_check("note %s has lines" % str(n.get("id", "")), not (n.get("lines", []) as Array).is_empty())
		_check("note id %s is used once" % str(n.get("id", "")), not ids.has(n.get("id", "")))
		ids[n.get("id", "")] = true
		for l in n.get("lines", []):
			_check("a line is short enough to read at a glance: %s" % str(l).left(30), str(l).length() <= 130)
		for l in n.get("you_asked", []):
			_check("a you-asked line is short enough: %s" % str(l).left(30), str(l).length() <= 160)

	## --- "You asked. I changed it." section: optional, read from the note's data. ---
	var asked: Array = CARD.you_asked_lines({"you_asked": [
		{"change": "The pot shows each pip as it spends it.", "from": "the soup was hard to follow"},
		"A whole line written by hand.",
		{"change": "", "from": "no change named, so skipped"},
		{"change": "No kind of feedback given, so the change stands alone."},
	]})
	_check("you-asked: three lines kept", asked.size() == 3)
	_check("you-asked: change and feedback make one line", asked.size() > 0 and str(asked[0]).contains("the soup was hard to follow") and str(asked[0]).contains("The pot shows each pip"))
	_check("you-asked: a plain string is shown as written", asked.size() > 1 and str(asked[1]) == "A whole line written by hand.")
	_check("you-asked: missing or empty means no section", CARD.you_asked_lines({}).is_empty() and CARD.you_asked_lines({"you_asked": []}).is_empty())
	var key: String = CARD.seen_key(CARD.latest_id())
	var cabin = main.home_cabin

	## --- Brand-new player: never shown. ---
	cabin.coach_seen.erase(key)
	main._whats_new_fresh = true
	_check("a brand-new player is not told what is new", not main.whats_new_due())

	## --- Returning player at the cabin: tag shows until read. ---
	main._whats_new_fresh = false
	cabin.coach_seen.erase(key)
	_check("a returning player has a note waiting", main.whats_new_due())
	main._open_home_cabin(false, "win", [], [])
	for i in 40:
		await process_frame
	## Click through anything Nib says on arrival.
	for i in 40:
		if cabin.dialog_open():
			cabin._dialog.advance_or_pick()
		await process_frame
	main._sync_playtest_chrome()
	var tag: Button = main.whats_new_btn
	## A first boot still has the playtest welcome up: the tag waits behind it.
	if main.playtest_intro != null and main.playtest_intro.visible:
		_check("the tag waits while the welcome talk is up", tag != null and not tag.visible)
		main.playtest_intro.visible = false
		main._sync_playtest_chrome()
	_check("the tag shows at the cabin", tag != null and tag.visible)
	## Coming in through the title screen: the title fades for a moment after Continue,
	## and the tags must turn up by themselves once it has gone (nobody re-asks).
	main._show_playtest_hub(false)
	for i in 10:
		await process_frame
	_check("the tag hides under the title screen", tag != null and not tag.visible)
	main.playtest_hub._on_option_activated(&"continue")
	for i in 120:
		await process_frame
		if not main.playtest_hub.visible:
			break
	for i in 5:
		await process_frame
	_check("the title has gone", not main.playtest_hub.visible)
	_check("the tag is back by itself after Continue", tag != null and tag.visible)
	_check("so is the Feedback tag", main.playtest_fab != null and main.playtest_fab.visible == main.PLAYTEST_FLAG.chrome())
	if tag == null or not tag.visible:
		print("  why: cabin_up=", main._cabin_up(), " tut=", main.in_tutorial, " talk=", cabin.dialog_open(), " cut=", cabin.cutscene_playing(), " hub=", main.playtest_hub != null and main.playtest_hub.visible, " intro=", main.playtest_intro != null and main.playtest_intro.visible, " settings=", main.settings_ui.visible, " due=", main.whats_new_due(), " strip=", cabin.get("_editor_strip") != null and cabin._editor_strip.visible)
	if tag != null:
		var r: Rect2 = tag.get_global_rect()
		_check("the tag is on screen (%.0f, %.0f)" % [r.position.x, r.position.y], r.position.x >= 0 and r.end.x <= 1680.0 and r.position.y >= 0 and r.end.y <= 1040.0)
		if main.playtest_fab != null:
			_check("the tag does not sit on Feedback", not r.intersects(main.playtest_fab.get_global_rect()))
		tag.pressed.emit()
	for i in 5:
		await process_frame
	var card = main.whats_new_card
	_check("pressing it opens the note", card != null and card.is_open())
	if card != null:
		_check("the note lists what changed", card.body_text().count("•") == (notes[0].get("lines", []) as Array).size())
		_check("the build number is on it: %s" % card.foot_text(), card.foot_text().contains(BuildStamp.cached_text()))
		_check("the tag is put away once read", not tag.visible and not main.whats_new_due())
		## Esc closes the note and does not open the cabin's menu behind it.
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		var kev := InputEventKey.new()
		kev.keycode = KEY_ESCAPE
		kev.pressed = true
		Input.parse_input_event(kev)
		for i in 5:
			await process_frame
		_check("Esc closes the note", not card.is_open())
		_check("Esc did not open the menu behind it", main.settings_ui == null or not main.settings_ui.visible)
	main._sync_playtest_chrome()
	_check("the tag stays away after closing", tag == null or not tag.visible)

	## --- In a fight the tag never shows, even with a note waiting. ---
	cabin.coach_seen.erase(key)
	main.qa_staging_fight(["goblin", "ogre"], "goblin", ["shield"], false)
	for i in 20:
		await process_frame
	main._sync_playtest_chrome()
	_check("no tag during a fight", tag == null or not tag.visible)

	## --- Feedback says which build it came from. ---
	var payload: Dictionary = main._playtest_payload({})
	_check("feedback carries the build number: %s" % str(payload.get("build", "")), str(payload.get("build", "")).contains(BuildStamp.cached_text()) and BuildStamp.cached_text() != "")
	_done()


func _done() -> void:
	print("WHATS_NEW_FAIL" if failed else "WHATS_NEW_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
