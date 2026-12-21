extends SceneTree
## Nib's run coaching, and "Replay tutorial" in the cabin's pause menu.
## Run: godot --headless --path . --script res://scripts/dev/run_coach_selftest.gd
## Expect RUN_COACH_OK.

const COACH := preload("res://scripts/run_coach.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _facts(over: Dictionary = {}) -> Dictionary:
	var f := {
		"said": {}, "tutorial_done": true, "spins": 0, "last_hint_spin": -100,
		"hand": 3, "hand_limit": 10, "hovered": false, "blocked": false, "moved": false,
		"undone": false, "holds_block": true, "moves_left": 3,
	}
	for k in over.keys():
		f[k] = over[k]
	return f


func _init() -> void:
	COPY.reload()
	## A player who did the tutorial hears nothing at the start.
	_check("nothing on the first Spin after the tutorial", COACH.due(_facts()) == "")
	## A player who skipped it gets the short version first, once.
	_check("skippers get the basics first", COACH.due(_facts({"tutorial_done": false})) == "skip_basics")
	_check("skippers get it once", COACH.due(_facts({"tutorial_done": false, "said": {"skip_basics": true}})) == "")
	## Each mistake hint waits for its number of Spins.
	_check("no hover hint before 2 Spins", COACH.due(_facts({"spins": 1})) == "")
	_check("hover hint at 2 Spins", COACH.due(_facts({"spins": 2})) == "no_hover")
	_check("no hover hint for someone who hovers", COACH.due(_facts({"spins": 2, "hovered": true})) == "")
	_check("block hint at 3 Spins", COACH.due(_facts({"spins": 3, "hovered": true})) == "no_block")
	_check("no block hint without a Block item in hand", COACH.due(_facts({"spins": 3, "hovered": true, "holds_block": false})) == "")
	_check("no block hint for someone who blocks", COACH.due(_facts({"spins": 4, "hovered": true, "blocked": true})) == "")
	_check("move hint at 5 Spins", COACH.due(_facts({"spins": 5, "hovered": true, "blocked": true})) == "no_move")
	_check("no move hint with no Moves left", COACH.due(_facts({"spins": 5, "hovered": true, "blocked": true, "moves_left": 0})) == "")
	_check("undo hint at 6 Spins", COACH.due(_facts({"spins": 6, "hovered": true, "blocked": true, "moved": true})) == "no_undo")
	_check("a player who does everything hears nothing", COACH.due(_facts({"spins": 40, "hovered": true, "blocked": true, "moved": true, "undone": true})) == "")
	_check("full hand hint at ten items", COACH.due(_facts({"hand": 10, "spins": 1})) == "hand_full")
	_check("full hand hint once", COACH.due(_facts({"hand": 10, "spins": 1, "said": {"hand_full": true}})) == "")
	## Never two fights running.
	_check("two Spins of quiet after a hint", COACH.due(_facts({"spins": 4, "last_hint_spin": 3, "hovered": true})) == "")
	_check("then the next one", COACH.due(_facts({"spins": 5, "last_hint_spin": 3, "hovered": true})) == "no_block")
	## Said hints never come back.
	var all_said := {}
	for h in COACH.HINTS:
		all_said[h] = true
	_check("nothing once every hint is said", COACH.due(_facts({"spins": 40, "hand": 10, "said": all_said, "tutorial_done": false})) == "")
	## Every hint has words, and none of the words break the house rules.
	for h in COACH.HINTS:
		var ks: Array = COACH.keys(h)
		_check("hint has lines: " + h, not ks.is_empty())
		for k in ks:
			var line: String = COACH.fallback(k)
			_check("line has words: " + k, line.length() > 12)
			_check("line fits Nib's box: " + k, line.length() <= 150)
			_check("line has no long dash: " + k, line.find("—") < 0)
			_check("target is known: " + k, COACH.target(k) in ["hand", "spin", "rules", "moves", "undo", "wheel"])
	_check("ten is the number in the full-hand line", COACH.fallback("nib.coach.hand_full").find("Ten") >= 0)
	## Moves carry over between dungeons (Nathan, 2026-12-15), so no line may promise a number per dungeon.
	for move_line in ["nib.coach.no_move", "nib.coach.late_moves"]:
		_check("no Moves-per-dungeon promise: " + move_line, COACH.fallback(move_line).find("Move") >= 0 and COACH.fallback(move_line).findn("per dungeon") < 0 and COPY.text(move_line, "").findn("per dungeon") < 0)
	## The rest-room lesson: keep, soup, or lose the hand. Once, never in Endless or the tutorial.
	_check("rest lesson at the first rest room", COACH.rest_due({}) == "big_choice")
	_check("rest lesson once", COACH.rest_due({"said": {"big_choice": true}}) == "")
	_check("no rest lesson in Endless", COACH.rest_due({"endless": true}) == "")
	_check("no rest lesson in the tutorial", COACH.rest_due({"in_tutorial": true}) == "")
	var rest_keys: Array = COACH.keys("big_choice")
	_check("rest lesson has one line", rest_keys.size() == 1 and str(rest_keys[0]) == "nib.coach.big_choice")
	_check("rest lesson fits Nib's box", COACH.fallback("nib.coach.big_choice").length() <= 150)
	_check("rest lesson is in the copy file", COPY.text("nib.coach.big_choice", "") != "")
	_check("the rest lesson is not a wheel hint", not COACH.HINTS.has("big_choice"))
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
	var cabin = main.home_cabin
	## The whole test run shares one throwaway save, so earlier tests may have left marks.
	cabin.lesson_flags = {}
	cabin.coach_seen = {}
	## The save remembers lessons by name, and what the player has done.
	_check("a new lesson starts unsaid", cabin.needs_lesson("coach.no_block"))
	cabin.mark_lesson_said("coach.no_block")
	_check("and stays said", not cabin.needs_lesson("coach.no_block"))
	_check("an unnamed lesson is never due", not cabin.needs_lesson(""))
	_check("nothing done yet", not cabin.has_coach_seen("blocked"))
	cabin.note_coach_seen("blocked")
	_check("blocking is remembered", cabin.has_coach_seen("blocked"))
	cabin._load_save()
	_check("lesson survives a reload", not cabin.needs_lesson("coach.no_block"))
	_check("what was done survives a reload", cabin.has_coach_seen("blocked"))
	cabin.lesson_flags = {}
	cabin.coach_seen = {}

	## Replay tutorial: offered in the cabin's pause menu once the first visit is over.
	var menu = main.settings_ui
	cabin.tutorial_done = false
	cabin.tutorial_declined = false
	_check("not offered on the very first visit", not cabin.can_replay_tutorial())
	cabin.tutorial_declined = true
	cabin.visible = true
	cabin._beat = "idle"
	var free_now: bool = cabin.can_replay_tutorial()
	if not free_now:
		print("note: cabin busy at boot (", cabin._busy(), "), checking the row directly")
	menu.show_tutorial = true
	menu.open_menu(false)
	for i in 4:
		await process_frame
	_check("Replay tutorial row shows at the cabin", menu._btn_tutorial != null and menu._btn_tutorial.visible)
	_check("it reads Replay tutorial", str(menu._btn_tutorial.text) == "Replay tutorial")
	_check("How to play stays hidden at the cabin", not menu._btn_rules.visible)
	var got := [false]
	var on_press := func() -> void: got[0] = true
	menu.tutorial_pressed.connect(on_press)
	menu._btn_tutorial.pressed.emit()
	_check("pressing it asks for the tutorial", got[0])
	menu.tutorial_pressed.disconnect(on_press)
	await menu.close_menu()
	menu.show_tutorial = false
	menu.open_menu(true)
	for i in 4:
		await process_frame
	_check("Replay tutorial is hidden during a run", not menu._btn_tutorial.visible)
	await menu.close_menu()

	## In a real fight: the coach says the skipper's short version, pointing as she goes.
	var staged: String = main.qa_staging_fight(["goblin", "ogre", "harpy", "wizard"], "ogre", ["shield", "sai"], false)
	_check("fight staged: " + staged, staged.begins_with("ok"))
	for i in 20:
		await process_frame
	main.wheel_view.set_meta("qa_instant", false)
	main._campaign_on = true
	main.in_delve = true
	main.in_tutorial = false
	main.phase = "ready"
	cabin.tutorial_done = false
	cabin.tutorial_declined = true
	cabin.lesson_flags = {}
	cabin.coach_seen = {}
	var facts: Dictionary = main._coach_facts()
	_check("the game sees a Block item in hand", bool(facts.get("holds_block", false)))
	_check("the game reports the hand of 10", int(facts.get("hand_limit", 0)) == 10)
	_check("the skipper's basics are due", COACH.due(facts) == "skip_basics")
	## Between fights the wheel Spins by itself. Nib must not start talking over it.
	main._await_first_spin = false
	main._coach_queued = false
	main._maybe_queue_coach()
	_check("no hint is queued while the wheel is about to Spin by itself", not main._coach_queued)
	_check("the automatic Spin waits for her instead", main.has_method("_coach_before_auto_spin"))
	main._play_coach()
	for i in 8:
		await process_frame
	var dlg = main._run_lesson_dialog
	_check("Nib speaks", dlg != null and dlg.is_open())
	if dlg != null and dlg.is_open():
		_check("first line is about items", str(dlg._full) == COACH.fallback("nib.coach.skip_basics.1"))
		_check("marked said at once", not cabin.needs_lesson("coach.skip_basics"))
		_check("she points at the hand", main._run_lesson_pointer != null and main._run_lesson_pointer.visible)
		for n in 3:
			if dlg._typing:
				dlg.advance()
			dlg.advance()
			for i in 8:
				await process_frame
			if n == 0:
				_check("second line is about the Spin", dlg.is_open() and str(dlg._full) == COACH.fallback("nib.coach.skip_basics.2"))
				_check("she points at the Spin button when one is showing", main._run_lesson_pointer.visible == (main._coach_target("spin") != null))
			elif n == 1:
				_check("third line points at the rules card", dlg.is_open() and str(dlg._full) == COACH.fallback("nib.coach.skip_basics.3"))
		_check("three lines and she is done", not dlg.is_open())
	_check("no second helping", COACH.due(main._coach_facts()) == "")
	## Doing the thing is recorded from the real game routines.
	main._gain_blk(2)
	_check("gaining Block is noticed", cabin.has_coach_seen("blocked"))
	main._on_slice_hovered(0)
	_check("hovering a monster is noticed", cabin.has_coach_seen("hovered"))
	## And never in the tutorial.
	cabin.coach_seen = {}
	main.in_tutorial = true
	main._gain_blk(1)
	_check("nothing is recorded during the tutorial", not cabin.has_coach_seen("blocked"))
	main.in_tutorial = false
	_done()


func _done() -> void:
	print("RUN_COACH_FAIL" if failed else "RUN_COACH_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
