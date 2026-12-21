extends SceneTree
## Pictures of Grandpa's Will on screen. Needs a window (not --headless).
## godot --path . --script res://scripts/dev/will_shots.gd -- <folder>
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
var lib
var main
var dir := ""


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_shots.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	paused = false
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net", "throwing_knife", "crossbow", "healing_potion", "helmet"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	Engine.time_scale = 1.0
	main._refresh()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	var plan: Array = main._will_plan()
	await _wait(60)
	main._outing_note_beaten(main._make_monster("ogre"))
	await _wait(40)
	await shot("01_fight_sparks")
	await _wait(45)
	await shot("02_fight_filled")
	await _wait(150)
	await shot("03_fight_after")
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	for i in 900:
		await process_frame
		if main.rope_exit.lesson_open():
			if i % 90 == 80:
				await shot("04_rest_nib")
			if i % 20 == 0:
				main.rope_exit._dialog.advance_or_pick()
		if main.will_card != null and main.will_card.is_open():
			break
	await _wait(80)
	await shot("05_reveal")
	main.will_card.close_card()
	await _wait(60)
	await shot("06_rest_after")
	main._outing.will.points = int(plan[2].at)
	main._reset_soup_for_rest()
	main._refresh()
	for n in 2:
		for i in 900:
			await process_frame
			if main.rope_exit.lesson_open() and i % 20 == 0:
				main.rope_exit._dialog.advance_or_pick()
			if main.will_card.is_open():
				break
		await _wait(150)
		await shot("07_reveal_%d" % n)
		main.will_card.close_card()
		await _wait(40)
	await _wait(60)
	await shot("08_rest_open")
	main.wheel.clear()
	lib.stage([str(plan[0].monsters[0]), "wizard", "ogre", "vampire", str(plan[1].monsters[0]), "dire_wolf"], "wizard", [str(plan[0].items[0]), "shield"])
	main.rope_exit.hide_exit()
	main.in_delve = true
	main.phase = "ready"
	main._refresh()
	await _wait(60)
	await shot("09_new_on_wheel")
	## A full notch late on: as many cards as one ever holds.
	var most := {}
	for n in plan:
		if most.is_empty() or n.items.size() + n.monsters.size() >= most.items.size() + most.monsters.size():
			most = n
	main._will_show_notch(most)
	await _wait(170)
	await shot("10_reveal_most")
	main.will_card.close_card()
	await _wait(40)
	## Home: climb out with a new item and let the cabin show the rest.
	main.phase = "rest"
	main.hotbar = [main._make_item(str(plan[3].items[0])), main._make_item("sledgehammer")]
	main._outing.will.points = int(plan[4].at) - 20
	main._outing_close("home")
	SHELL.end_run(main._campaign.state)
	main._campaign_on = false
	main.in_delve = false
	main.phase = "title"
	main.rope_exit.hide_exit()
	main.home_cabin.open_cabin(main.items_by_id, main.tex_by_item, main._buckets_revealed, false)
	for i in 1500:
		await process_frame
		if i % 30 == 0:
			main._sync_playtest_chrome()
			if main.home_cabin._dialog != null and main.home_cabin._dialog.is_open():
				main.home_cabin._dialog.advance_or_pick()
		if main.postcard_card != null and main.postcard_card.is_open():
			break
	await _wait(60)
	await shot("11_postcard")
	if main.postcard_card != null:
		main.postcard_card.close_card()
	for i in 1200:
		await process_frame
		if i % 30 == 0:
			main._sync_playtest_chrome()
			if main.home_cabin._dialog != null and main.home_cabin._dialog.is_open():
				main.home_cabin._dialog.advance_or_pick()
		if main.will_card.is_open():
			break
	await _wait(120)
	await shot("12_cabin_reveal")
	for n in 6:
		main.will_card.close_card()
		await _wait(90)
	await shot("13_cabin")
	quit(0)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")
	print("shot ", id)
