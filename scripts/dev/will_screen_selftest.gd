extends SceneTree
## Grandpa's Will on screen: the scroll comes out between fights and tucks away, stays in the
## rest room, a reached notch is turned over once, and the soup pot waits for it. A notch
## that was never watched is still there after a restart. Off: none of it appears.
## Run: godot --headless --path . --script res://scripts/dev/will_screen_selftest.gd
## Expect WILL_SCREEN_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")

var main: Node
var failed := false


func _initialize() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_SCREEN_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_screen_selftest.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	main.campaign_map.hide_map()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	main.home_cabin.lesson_flags["soup_pot"] = true
	paused = false
	main.descent_save_headless = true

	## --- Off. ---
	main._campaign.rules["will"]["on"] = false
	_fight(lib)
	main._outing_note_beaten(main._make_monster("ogre"))
	await _wait(60)
	_check("off: no scroll", main.will_strip == null or main.will_strip.dock() == "off")
	_check("off: the star still means not collected", main._item_uncollected_in_hand(main.hotbar[0]) == not main.home_cabin.is_swiped("shield"))

	## --- Between fights. ---
	main._campaign.rules["will"]["on"] = true
	_fight(lib)
	main.phase = "fighting"
	main._outing_note_beaten(main._make_monster("ogre"))
	await _wait(60)
	_check("nothing moves during a fight", main.will_strip == null or main.will_strip.dock() == "off")
	main.phase = "ready"
	_check("the scroll comes out", await _until(func() -> bool: return main.will_strip != null and main.will_strip.dock() == "fight"))
	_check("the bar fills to a quarter", await _until(func() -> bool: return absf(main.will_strip.share_shown() - 0.25) < 0.01))
	_check("then it tucks away", await _until(func() -> bool: return main.will_strip.dock() == "off" and not main._will_busy))
	_check("a new item wears the star", main._item_uncollected_in_hand(main.hotbar[0]))
	main._outing.will.homed["shield"] = "half"
	_check("one that has paid does not", not main._item_uncollected_in_hand(main.hotbar[0]))

	## --- The rest room. ---
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	_check("the scroll stands in the room", await _until(func() -> bool: return main.will_strip.dock() == "rest"))
	_check("the cabinet counter is put away", not main.rope_exit._chip_count.visible and not main.rope_exit._chip_biome.visible)
	_check("Nib says what it is, then the notch is turned over", await _card_up())
	_check("Nib's line is marked said", not main._run_lesson_unseen("nib.lesson.will"))
	_check("the pot waits", main._will_showing() and not main.soup_waiting())
	## Unlocks page: item + monster slots swell in place (no trunk / spotlights / under-card caption).
	_check("unlocks page is the 2-panel split", main.will_card.page_kind() == "unlocks" and not main.will_card._banner.visible)
	_check("both halves or slots are built", main.will_card._slots.size() >= 1 and main.will_card._row.get_child_count() >= 1)
	_check("no under-card caption", main.will_card.foot_text().strip_edges() == "")
	_check("Will bar still counts unlocks", main.will_card._bar != null and str(main.will_card._bar.progress_text()).contains("Unlock"))
	main.will_card.skip_to(main.will_card._slots.size())
	for s in main.will_card._slots:
		s.pointed.emit(s, true)
	await process_frame
	_check("hovering unlock cards does not open the inspect plate", main.fly_tip == null or not main.fly_tip.visible)
	main.will_card.close_card()
	_check("watched once", await _until(func() -> bool: return int(main._campaign.state.will.shown) == 1 and not main._will_showing()))
	_check("the bar starts again", main.will_strip.share_shown() < 0.05)

	## --- A gold seal, and closing the game before watching it. ---
	var plan: Array = main._will_plan()
	main._outing.will.points = int(plan[2].at)
	main._will_reveal()
	_check("two more wait to be watched", int(main._campaign.state.will.notches) == 3 and int(main._campaign.state.will.shown) == 1)
	main._campaign.write()
	var run: Dictionary = main._campaign.state.run.duplicate(true)
	main._campaign.load_all()
	main._campaign.rules["will"]["on"] = true
	## Reading the save ends a run that was cut short; this one carries on.
	main._campaign.state.run = run
	_check("the save remembers which", int(main._campaign.state.will.shown) == 1)
	main._reset_soup_for_rest()
	main._refresh()
	_check("the next one comes up", await _card_up())
	main.will_card.close_card()
	_check("then the gold one", await _until(func() -> bool: return int(main._campaign.state.will.shown) == 2) and await _card_up())
	await _skip_will_pages_until("locations")
	_check("with its area's picture and name", main.will_card.page_kind() == "locations" and main.will_card._banner.visible and main.will_card.title_text().contains("Crystal Cavern"))
	_check("Portal Ignition shows Stirring Next", main.will_card._stirring != null and (main.will_card._stirring.visible or main.will_card._portal_frame.visible))
	main.will_card.close_card()
	_check("then the pot is free", await _until(func() -> bool: return main.soup_waiting()))
	_check("new monsters are starred on the wheel", main.wheel_view.new_ids == main._outing.will.fresh)
	main._will_soup_served()
	_check("walking on puts the scroll away", main.will_strip.dock() == "off")

	## --- Giving up while Nib explains the scroll must not leave the Will waiting. ---
	main.home_cabin.lesson_flags.erase("will")
	_check("Nib would explain again", main._run_lesson_unseen("nib.lesson.will"))
	main._will_room_done = false
	main._soup_done = false
	main.phase = "rest"
	main._reset_soup_for_rest()
	main._refresh()
	var end: int = Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < end and main._run_lesson_unseen("nib.lesson.will"):
		await process_frame
	await _wait(5)
	_check("Nib is talking", main.rope_exit.lesson_open() and main._will_busy)
	main.rope_exit.hide_exit()
	main.phase = "title"
	await _wait(30)
	_check("nothing waits once the run is given up", not main._will_busy)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_screen_selftest.json"))
	print("WILL_SCREEN_FAIL" if failed else "WILL_SCREEN_OK")
	quit(1 if failed else 0)


func _fight(lib) -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	Engine.time_scale = 1.0
	main._refresh()


func _card_up() -> bool:
	return await _until(func() -> bool: return main.will_card != null and main.will_card.is_open())


## Hurry each page, then go on, until `kind` is showing or the card closes.
func _skip_will_pages_until(kind: String) -> void:
	var end: int = Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < end and main.will_card != null and main.will_card.is_open() and main.will_card.page_kind() != kind:
		if main.will_card.revealing():
			main.will_card._finish_reveal()
			await process_frame
			await process_frame
			continue
		## Wait a beat for the Next gate so we do not close the card in the gap.
		if not main.will_card.awaiting_next() and main.will_card.page_count() > 1:
			await process_frame
			await process_frame
		main.will_card.next_page()
		await process_frame
		await process_frame


## Wait up to 12 seconds, reading past anything Nib says.
func _until(what: Callable) -> bool:
	var end: int = Time.get_ticks_msec() + 12000
	var i := 0
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		i += 1
		if i % 10 == 0 and main.rope_exit.lesson_open():
			main.rope_exit._dialog.advance_or_pick()
		await process_frame
	return false


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
