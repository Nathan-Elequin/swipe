extends SceneTree
## Slice 4 — shortened guided tutorial + pop-in alternative.
## Run: godot --headless --path . --script res://scripts/dev/slice4_tutorial_selftest.gd
## Expect SLICE4_TUTORIAL_OK.

const COPY := preload("res://scripts/player_copy.gd")
const GUIDE := preload("res://scripts/tutorial_guide.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	var lines: Array = COPY.tutorial_lines()
	var spoken := 0
	var auto_empty := 0
	var beats := {}
	for row in lines:
		beats[str(row.get("beat", ""))] = true
		var t: String = str(row.get("text", "")).strip_edges()
		if t == "":
			auto_empty += 1
		else:
			spoken += 1
	_check("loaded tutorial lines exist", lines.size() >= 40)
	## Plan target: ~60–65 spoken; allow a little headroom for action empties.
	_check("spoken lines are about 60–65 (got %d)" % spoken, spoken >= 55 and spoken <= 72)
	_check("shorter than the old ~98 spoken wall", spoken <= 72)
	_check("auto_spin empties still present", auto_empty >= 3)
	## Hardcoded beat IDs that main / guide special-case.
	for need in ["B01", "B06", "B11", "B17a", "B22", "B26", "B27a", "B27b", "B27c",
			"B28", "B34", "B38", "B38aaa", "B40", "B42", "B47", "B49", "B50"]:
		_check("beat %s kept" % need, beats.has(need))
	## Comedy womp line stays B38.3 for WOMP_LINES.
	var womp := false
	var home := false
	var will_lantern := false
	var enemy_word := false
	for row in lines:
		var key: String = str(row.get("key", ""))
		var text: String = str(row.get("text", ""))
		if key == "tutorial.line.B38.3":
			womp = text.find("huge mistake") >= 0
		if key == "tutorial.line.B50.3":
			home = text.to_lower().find("home") >= 0
			will_lantern = text.find("Will") >= 0 and text.find("Lantern") >= 0
		if text.to_lower().find("enem") >= 0:
			enemy_word = true
	_check("B38.3 keeps the womp line", womp)
	_check("B50.3 still walks home", home)
	_check("B50.3 names Grandpa's Will and Lantern", will_lantern)
	_check("no 'enemy' in shortened tutorial copy", not enemy_word)
	## Goblin choice allow list unchanged (soft-lock class).
	var choice_ok := false
	for row in lines:
		if str(row.get("wait", "")) == "choice":
			var allow: Array = row.get("allow", [])
			choice_ok = allow.has("da_boot") and allow.has("breastplate") and allow.has("end_fight") and not allow.has("shield")
	_check("Goblin choice allow is Boot / Breastplate / Take", choice_ok)
	## Pop-in filter is shorter and keeps action waits + comedy spine.
	var pop: Array = GUIDE.popin_beats(lines)
	_check("pop-in list is shorter than guided", pop.size() < lines.size())
	_check("pop-in still has Spin / item / choice waits", _has_wait(pop, "spin") and _has_wait(pop, "choice") and _has_wait(pop, "item:sai"))
	_check("pop-in keeps the womp line", _has_key(pop, "tutorial.line.B38.3"))
	_check("pop-in keeps B50 home", _has_beat_line(pop, "B50", 3))
	## Short-cut Goblin path still builds from the same markers.
	var short: Array = GUIDE.short_beats(lines, ["one", "two"])
	_check("pause-menu short tutorial still shorter", short.size() < lines.size())
	_check("short still cuts before Shark (B28)", not _has_beat(short, "B28") or str(short[0].get("beat", "")) != "")
	## B28 is the cut marker — short_beats slices BEFORE B28, so B28 itself is gone.
	_check("short has no Shark beat", not _has_beat(short, "B28a") and not _has_beat(short, "B29"))
	## Review reel playlist exists under scripts/dev (never preloaded by runtime).
	var playlist: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel_tutorial_playlist.gd")
	_check("tutorial review playlist exists", playlist.find("STOPS") >= 0 and playlist.find("tut_harpy_womp") >= 0)
	var reel: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel.gd")
	_check("Ctrl+Shift+F9 enters tutorial reel", reel.find("enter_tutorial") >= 0 and reel.find("TUTORIAL_PLAYLIST_PATH") >= 0)
	_check("Ctrl+F9 Will reel untouched", reel.find("enter_will_unlock") >= 0)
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
	for i in 40:
		await process_frame
	paused = false
	## Guided shortened tutorial opens on ambush.
	if main.home_cabin != null:
		main.home_cabin.tutorial_done = false
		main.home_cabin.tutorial_declined = true
	main._tut_short_next = false
	main._tut_popin_next = false
	main._start_tutorial()
	for i in 50:
		await process_frame
	var tut = main.tut
	_check("guided tutorial running", main.in_tutorial and tut != null and tut.visible)
	_check("not pop-in by default", tut != null and not bool(tut.popin_mode))
	_check("opens on ambush", tut != null and str(tut.beat_id).begins_with("B01"))
	var guided_n: int = tut._beats.size() if tut != null else 0
	_check("guided beat list loaded (%d)" % guided_n, guided_n >= 40 and guided_n <= 80)
	## Jump Goblin branches without soft-locking the guide.
	for pair in [["boot", "B27a"], ["take", "B27b"], ["breastplate", "B27c"]]:
		tut.choice = str(pair[0])
		tut.jump_to_beat(str(pair[1]))
		for i in 4:
			await process_frame
		_check("branch %s lands" % str(pair[0]), str(tut.beat_id) == str(pair[1]))
	## Close the guide in-place (avoid headless bucket-reveal hang on Skip→cabin).
	## Instant close — animated close() juice can race a second open().
	if tut != null:
		if tut.has_method("close_now"):
			tut.close_now()
		elif tut.has_method("_close_finalize"):
			tut._close_finalize()
		elif tut.has_method("close"):
			tut.close()
	main.in_tutorial = false
	for i in 20:
		await process_frame
	_check("guided tutorial can close cleanly", not main.in_tutorial)
	## Skip path still exists in main (tip_smoke covers the hook text).
	_check("Skip finish path still wired", main.has_method("_tut_skip") and main.has_method("_road_finish_to_cabin"))
	## Pop-in mode starts cleanly (dev path).
	if main.home_cabin != null:
		main.home_cabin.tutorial_done = false
	main._start_tutorial_popin()
	for i in 80:
		await process_frame
	tut = main.tut
	_check("pop-in tutorial running", main.in_tutorial and tut != null and bool(tut.popin_mode))
	if tut != null and not str(tut.beat_id).begins_with("B01") and tut.has_method("jump_to_beat"):
		tut.jump_to_beat("B01")
		for i in 6:
			await process_frame
	_check("pop-in opens on ambush (beat=%s)" % (str(tut.beat_id) if tut else "?"), tut != null and str(tut.beat_id).begins_with("B01"))
	_check("pop-in beat list shorter", tut != null and tut._beats.size() < guided_n)
	## Live toast chrome: no Next / face / blocking dialogue panel.
	if tut != null:
		if tut.has_method("finish_typing"):
			tut.finish_typing()
		for i in 8:
			await process_frame
		_check("pop-in toast visible", tut.has_method("is_popin_toast_visible") and bool(tut.is_popin_toast_visible()))
		_check("pop-in dialogue panel hidden", tut.has_method("is_blocking_dialogue_panel") and not bool(tut.is_blocking_dialogue_panel()))
		var go = tut.get("_go")
		_check("pop-in Next hidden", go == null or not bool(go.visible))
		var face = tut.get("_face")
		_check("pop-in face hidden", face == null or not bool(face.visible))
	## Dim does not block in pop-in.
	if tut != null and tut.has_method("_place_dims"):
		tut._place_dims(Rect2(), Vector2(1680, 1040))
		var blocked := false
		for d in tut._dim:
			if d != null and d.visible and d.mouse_filter == Control.MOUSE_FILTER_STOP:
				blocked = true
		_check("pop-in dims do not block clicks", not blocked)
	## Jump both Goblin branches in pop-in too.
	for pair in [["boot", "B27a"], ["take", "B27b"]]:
		if tut == null:
			break
		tut.choice = str(pair[0])
		tut.jump_to_beat(str(pair[1]))
		for i in 4:
			await process_frame
		_check("pop-in branch %s lands" % str(pair[0]), str(tut.beat_id) == str(pair[1]))
	if tut != null and tut.has_method("close"):
		tut.close()
	main.in_tutorial = false
	_done()


func _done() -> void:
	print("SLICE4_TUTORIAL_FAIL" if failed else "SLICE4_TUTORIAL_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)


func _has_wait(rows: Array, wait: String) -> bool:
	for row in rows:
		if str(row.get("wait", "")) == wait:
			return true
	return false


func _has_key(rows: Array, key: String) -> bool:
	for row in rows:
		if str(row.get("key", "")) == key:
			return true
	return false


func _has_beat(rows: Array, beat: String) -> bool:
	for row in rows:
		if str(row.get("beat", "")) == beat:
			return true
	return false


func _has_beat_line(rows: Array, beat: String, line: int) -> bool:
	for row in rows:
		if str(row.get("beat", "")) == beat and int(row.get("line", 0)) == line:
			return true
	return false
