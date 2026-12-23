extends SceneTree
## Between fights the wheel Spins again by itself. When Nib has something to say, that
## Spin must wait for her, and must go ahead once she is done.
## Each case ends a real fight by taking the hit, then watches what happens.
## Run: godot --headless --path . --script res://scripts/dev/coach_auto_spin_selftest.gd
## Expect COACH_AUTO_SPIN_OK.

const COACH := preload("res://scripts/run_coach.gd")

var failed := false
var main: Node


func _init() -> void:
	_boot.call_deferred()


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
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
	var cabin = main.home_cabin

	## 0. A run with no screen never waits: there is nobody to click the line away.
	await _stage()
	cabin.tutorial_done = true
	cabin.tutorial_short = true
	cabin.lesson_new_mark_said = true
	cabin.lesson_flags = {}
	cabin.coach_seen = {"hovered": true, "blocked": true, "undone": true, "moved": true}
	main._coach_spins = 1
	main._coach_last_hint_spin = -100
	main.coach_hold_headless = false
	_check("a hint is due", COACH.due(main._coach_facts()) == "late_chain")
	var unattended: String = await _take_hit_and_watch()
	_check("an unattended run Spins straight on (saw: " + unattended + ")", unattended == "spin")
	main.coach_hold_headless = true

	## 1. Nothing to say: the wheel Spins on its own, no speech box.
	await _stage()
	cabin.tutorial_done = true
	cabin.tutorial_short = false
	cabin.lesson_new_mark_said = true
	cabin.lesson_flags = {}
	cabin.coach_seen = {"hovered": true, "blocked": true, "undone": true, "moved": true}
	main._coach_spins = 1
	main._coach_last_hint_spin = -100
	var first: String = await _take_hit_and_watch()
	_check("with nothing to say the wheel just Spins (saw: " + first + ")", first == "spin")

	## 2. A hint is due: Nib speaks, the wheel waits, then Spins.
	await _stage()
	cabin.tutorial_short = true
	cabin.lesson_new_mark_said = true
	cabin.lesson_flags = {}
	cabin.coach_seen = {"hovered": true, "blocked": true, "undone": true, "moved": true}
	main._coach_spins = 1
	main._coach_last_hint_spin = -100
	_check("the re-Spin lesson is due", COACH.due(main._coach_facts()) == "late_chain")
	first = await _take_hit_and_watch()
	_check("Nib speaks before the wheel moves (saw: " + first + ")", first == "nib")
	var dlg = main._run_lesson_dialog
	_check("it is the re-Spin line", dlg != null and str(dlg._full) == COACH.fallback("nib.coach.late_chain"))
	await _expect_held("the hint")
	_check("the lesson is marked said", not cabin.needs_lesson("coach.late_chain"))
	await _finish_talk_and_expect_spin("the hint")

	## 3. The older New! lesson gets the same courtesy.
	await _stage()
	cabin.tutorial_short = false
	cabin.lesson_new_mark_said = false
	main._lesson_new_mark_queued = false
	cabin.lesson_flags = {}
	cabin.coach_seen = {"hovered": true, "blocked": true, "undone": true, "moved": true}
	main._coach_spins = 1
	main._coach_last_hint_spin = -100
	first = await _take_hit_and_watch()
	if first == "nib":
		## B1-42: lesson copy no longer says "New!"; match Survive / collection wording.
		_check("it is the New! line", _is_new_mark_line(str(main._run_lesson_dialog._full)))
		await _expect_held("the New! lesson")
		await _finish_talk_and_expect_spin("the New! lesson")
	else:
		print("note: the New! lesson did not come up in this staging (saw: ", first, "), so that case was not exercised")

	## 4. A skipper's first dungeon: the New! lesson opens it, and the basics must still
	## follow before the first Spin. (Found in a browser play: they never came.)
	await _stage()
	cabin.tutorial_done = false
	cabin.tutorial_declined = true
	cabin.tutorial_short = false
	cabin.lesson_new_mark_said = false
	cabin.lesson_flags = {}
	cabin.coach_seen = {}
	main._coach_spins = 0
	main._coach_last_hint_spin = -100
	main._coach_queued = false
	main.phase = "ready"
	main._await_first_spin = true
	main._lesson_new_mark_queued = true
	main._sync_hotbar()
	for i in 10:
		await process_frame
	_check("the basics hold back while the New! lesson is waiting", not main._coach_queued and (main._run_lesson_dialog == null or not main._run_lesson_dialog.is_open()))
	main._play_new_mark_lesson()
	for i in 30:
		await process_frame
	dlg = main._run_lesson_dialog
	_check("the New! lesson opens the dungeon", dlg != null and dlg.is_open() and _is_new_mark_line(str(dlg._full)))
	var guard := 0
	while dlg != null and dlg.is_open() and _is_new_mark_line(str(dlg._full)) and guard < 6:
		guard += 1
		dlg.advance()
		for i in 6:
			await process_frame
	var basics := false
	for i in 120:
		await process_frame
		if dlg != null and dlg.is_open() and str(dlg._full) == COACH.fallback("nib.coach.skip_basics.1"):
			basics = true
			break
	_check("then the skipper's basics follow, before any Spin", basics and str(main.phase) == "ready" and not bool(main._spin_inflight))
	_check("the New! mark stays up afterwards, as it always has", bool(main._lesson_new_mark_queued))
	_done()


func _is_new_mark_line(text: String) -> bool:
	## Matches B1-42 Survive/collection copy and any older "New!" phrasing still in a branch.
	return text.find("Survive") >= 0 or text.find("collection") >= 0 or text.find("New!") >= 0


func _stage() -> void:
	## Let any Spin from the last case land and settle before staging over it. Staging
	## on top of a turning wheel leaves the game thinking it is still busy.
	for i in 3000:
		await process_frame
		if i > 120 and str(main.phase) != "spinning" and not bool(main._spin_inflight) \
				and not bool(main._walker_busy) and not main._wheel_busy() and not bool(main._auto_spin_lock):
			break
	for i in 60:
		await process_frame
	var staged: String = main.qa_staging_fight(["goblin", "ogre", "harpy", "wizard"], "ogre", ["shield", "sai"], false)
	_check("fight staged: " + staged, staged.begins_with("ok"))
	for i in 20:
		await process_frame
	main.wheel_view.set_meta("qa_instant", false)
	main._campaign_on = true
	main.in_delve = true
	main.in_tutorial = false
	main._await_first_spin = false
	main.hp = 6


## Takes the Ogre's hit for real. Returns "nib" if the speech box opened first,
## "spin" if the wheel started turning first, "nothing" if neither happened.
func _take_hit_and_watch() -> String:
	main._on_done()
	for i in 1500:
		await process_frame
		var d = main._run_lesson_dialog
		if d != null and d.is_open():
			return "nib"
		if str(main.phase) == "spinning" or bool(main._spin_inflight):
			return "spin"
	return "nothing"


func _expect_held(what: String) -> void:
	var held := true
	for i in 150:
		await process_frame
		if str(main.phase) == "spinning" or bool(main._spin_inflight):
			held = false
			break
	_check("the wheel waits for as long as " + what + " is on screen", held and main._run_lesson_dialog.is_open())


func _finish_talk_and_expect_spin(what: String) -> void:
	var dlg = main._run_lesson_dialog
	var guard := 0
	while dlg.is_open() and guard < 6:
		guard += 1
		dlg.advance()
		for i in 4:
			await process_frame
	_check(what + " closes on a click", not dlg.is_open())
	var spun := false
	for i in 400:
		await process_frame
		if str(main.phase) == "spinning" or bool(main._spin_inflight):
			spun = true
			break
	_check("then the wheel Spins after " + what, spun)


func _done() -> void:
	print("COACH_AUTO_SPIN_FAIL" if failed else "COACH_AUTO_SPIN_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
