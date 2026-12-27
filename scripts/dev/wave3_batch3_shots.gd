extends SceneTree
## Pictures for Wave 3 Batch 3 (the Unlock Reveal screen). Needs a window (not
## --headless); point the save folder somewhere else first.
## godot --path . --resolution 1680x1040 --script res://scripts/dev/wave3_batch3_shots.gd -- <folder> [which]
## `which` picks pictures by number ("1,4"); leave it out for all five.
##
## The screen is reached the way a player reaches it: a run, a cleared dungeon, the rest
## room, Grandpa's Will reaching a notch. Every click is a real mouse click.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
var lib
var main
var dir := ""
var which := ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dir = args[0]
	which = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	main.rng.seed = 20261226
	seed(20261226)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _want(n: String) -> bool:
	return which == "" or which.split(",").has(n)


func _run() -> void:
	main.home_cabin._save_path_override = "user://wave3_batch3_shots.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	main._mark_run_lesson_seen("nib.lesson.will")
	paused = false
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	## The first notch that brings two items and two monsters and opens no area: both
	## rhythms in one visit, and the scroll counts the unlocks left to the next area.
	var notch_i := 0
	for i in plan.size():
		if (plan[i].items as Array).size() >= 2 and (plan[i].monsters as Array).size() >= 2 and str(plan[i].opens) == "":
			notch_i = i
			break
	print("notch ", notch_i, " items ", plan[notch_i].items, " monsters ", plan[notch_i].monsters)
	## Everything before it is already watched.
	var will: Dictionary = WILL.blank()
	if notch_i > 0:
		will["points"] = int(plan[notch_i - 1].at)
		WILL.reveal_due(will, plan)
		will["shown"] = will["notches"]
		WILL.catch_up(will, plan)
		will["fresh"] = []
	main._campaign.state["will"] = will
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net", "throwing_knife"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	Engine.time_scale = 1.0
	main._refresh()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	await _wait(30)
	## The dungeon is cleared with enough points for the notch: on to the rest room.
	main._outing.will.points = int(plan[notch_i].at)
	main._will_seen = int(plan[notch_i].at)
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	for i in 1500:
		await process_frame
		if main.rope_exit.lesson_open() and i % 20 == 0:
			main.rope_exit._dialog.advance_or_pick()
		if main.will_card != null and main.will_card.is_open():
			break
	var card = main.will_card
	if card == null or not card.is_open():
		print("FAIL the unlock screen did not open")
		return
	## The bar fills, the chest brings out the first pair.
	await _until(func() -> bool: return card.summons >= 1 and not card.step_busy())
	await _wait(20)
	_mouse(Vector2(840, 990))
	await _wait(6)
	if _want("1"):
		await shot("01_initial_cards")
	## Click the item's card back: swirl, then the real card.
	var item = card._slots[0]
	await _click(item.get_global_rect().get_center())
	if _want("5"):
		await _wait(26)
		await shot("05_item_swirl")
	await _until(func() -> bool: return card.flipped_count() >= 1 and not card.step_busy())
	await _mouse(item.get_global_rect().get_center() + Vector2(20, 40))
	await _wait(30)
	if _want("2"):
		await shot("02_item_hover")
	## Click the monster's card back: the hit, and it steps forward.
	var monster = card._slots[1]
	await _click(monster.get_global_rect().get_center())
	await _until(func() -> bool: return card.flipped_count() >= 2 and not card.step_busy())
	await _mouse(Vector2(840, 990))
	await _wait(40)
	if _want("3"):
		await shot("03_monster_flipped")
	## The pair is put away beside its counter; the second pair comes out and is turned.
	await _click(Vector2(840, 990))
	await _until(func() -> bool: return card.summons >= 2 and not card.step_busy())
	for n in [3, 4]:
		await _click(card._slots[n - 1].get_global_rect().get_center())
		await _until(func() -> bool: return card.flipped_count() >= n and not card.step_busy())
	await _mouse(Vector2(840, 990))
	await _wait(50)
	if _want("4"):
		await shot("04_will_biome_counters")
	card.close_card()
	await _wait(20)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wave3_batch3_shots.json"))


func _until(test: Callable, frames: int = 900) -> bool:
	for i in frames:
		if test.call():
			return true
		await process_frame
	print("FAIL timed out waiting")
	return false


func _mouse(at: Vector2) -> void:
	Input.warp_mouse(at)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await _wait(3)


func _click(at: Vector2) -> void:
	await _mouse(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await _wait(2)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(dir + "/" + id + ".png")
	print("shot ", id, " ", img.get_width(), "x", img.get_height())
