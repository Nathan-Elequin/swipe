extends SceneTree
## Stakes at the rope and the first-reroll lesson.
## Run: godot --headless --path . --script res://scripts/dev/rope_stakes_selftest.gd
## Expect ROPE_STAKES_OK.

const COPY := preload("res://scripts/player_copy.gd")
const CABIN := preload("res://scripts/home_cabin.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	var push_sub: String = COPY.text("rope.campaign.push_sub", "")
	_check("Push deeper says the stakes", push_sub.to_lower().find("none of it comes home") >= 0)
	_check("Push deeper no longer promises the whole hand", push_sub.to_lower().find("carry this hand") < 0)
	## The line under the banner went (Wave 1); Nib and the tags carry the choice now.
	var next_carry: String = COPY.text("rope.home.sub", "") + " " + COPY.text("nib.coach.big_choice", "") + " " + COPY.text("nib.coach.big_choice.2", "")
	_check("carry line no longer promises the hand and a reroll", next_carry.to_lower().find("your hand") < 0 and next_carry.to_lower().find("1 reroll") < 0)
	_check("the choice is spelled out: home with it, or soup", next_carry.to_lower().find("home") >= 0 and next_carry.to_lower().find("soup") >= 0)
	var lesson: String = COPY.text("nib.lesson.loot_reroll", "")
	_check("reroll lesson exists", lesson != "" and lesson.to_lower().find("reroll") >= 0)
	## Nathan's own words (Wave 1), with the reroll picture inside the sentence.
	_check("reroll lesson is Nathan's line", lesson == "When a monster enters, you get new loot! You may [reroll] reroll if you don't like what you see, but these are rare, so spend them wisely.")

	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	for needle in [
		"var lesson_loot_reroll_said: bool = false",
		"lesson_loot_reroll_said = bool(parsed.get(\"lesson_loot_reroll_said\", false))",
		"data[\"lesson_loot_reroll_said\"] = lesson_loot_reroll_said",
		"\"loot_reroll\":",
	]:
		_check("cabin save knows the lesson: " + needle, cabin_src.find(needle) >= 0)

	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("lesson fires on an offer with a Reroll", main_src.find("reroll_ok and charges > 0 and not _qa_instant() and _run_lesson_unseen(\"nib.lesson.loot_reroll\")") >= 0)
	_check("the offer never waits on Nib", main_src.find("await _say_run_lesson([\"nib.lesson.loot_reroll\"])") < 0)

	_finish.call_deferred()


## Nib really says the line, over the game, and one click puts her away.
func _finish() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main != null:
		for i in 30:
			await process_frame
		paused = false
		main._say_run_lesson(["nib.lesson.loot_reroll"])
		for i in 6:
			await process_frame
		var dlg = main._run_lesson_dialog
		_check("Nib's speech box opens", dlg != null and dlg.is_open())
		if dlg != null:
			_check("it shows the reroll line", str(dlg._full) == COPY.text("nib.lesson.loot_reroll", "").replace("[reroll]", dlg.INLINE_GAP))
			_check("the reroll picture sits inside the line", int(dlg._inline_at) > 0 and dlg._inline_icon != null)
			dlg.advance()
			dlg.advance()
			for i in 6:
				await process_frame
			_check("one click-through closes it", not dlg.is_open())
	print("ROPE_STAKES_FAIL" if failed else "ROPE_STAKES_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
