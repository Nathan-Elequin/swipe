extends RefCounted
## Shared by the Wave 3 Batch 4 self-test and its pictures: walks a real campaign run into
## the Rest Area after Crystal Cavern, with the Spider Queen beaten this outing and Amalgam
## and the Dragon dealt as the Bosses of the next dungeon. Dev only (never loaded by the game).

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")

const SAVE := "user://wave3_batch4_sandbox.json"
const BEATEN := ["spider_queen"]
const WAITING := ["amalgam", "dragon"]
const HAND := ["shield", "sledgehammer", "net", "throwing_knife"]

var tree: SceneTree
var lib
var main


func boot(t: SceneTree) -> bool:
	tree = t
	lib = LIB.new()
	if not await lib.boot(t):
		return false
	main = lib.main
	return true


func wait(n: int) -> void:
	for i in n:
		await tree.process_frame


## Into the Rest Area. Returns "" or what went wrong.
func stage_rest(hand: Array = HAND) -> String:
	main.home_cabin._save_path_override = SAVE
	main._playtest_middle()
	await wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will", "rest_hello"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	for k in ["nib.lesson.will", "nib.lesson.soup_pot", "nib.lesson.rest_hello"]:
		main._mark_run_lesson_seen(k)
	tree.paused = false
	main.descent_save_headless = true
	## Grandpa's Will has opened the road as far as Ashen Crypt, and every notch is watched.
	main._dev_will_jump("b3", false)
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	(main._campaign.state["run"] as Dictionary)["biome_index"] = 1
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", hand)
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	main.hp = 4
	main.moves_left = 3
	main._refresh()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	await wait(20)
	## The dungeon is cleared, the Spider Queen among the beaten: on to the Rest Area.
	main._outing["defeated_boss_ids"] = BEATEN.duplicate()
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	## Free top-up, the Will scroll catching up: wait until the pot is ready to be clicked.
	var calm := 0
	for i in 2400:
		await tree.process_frame
		if main.rope_exit.lesson_open() and i % 20 == 0:
			main.rope_exit._dialog.advance_or_pick()
		calm = calm + 1 if main.soup_waiting() and not bool(main._will_busy) else 0
		if calm > 30:
			break
	if calm <= 30:
		return "the Rest Area never settled (phase %s, way down %s, soup done %s, cooking %s, top-up %s, will showing %s, will busy %s)" % [
			str(main.phase), str(main._way_down_open()), str(main._soup_done), str(main._soup_cooking),
			str(main._topup), str(main._will_showing()), str(main._will_busy)]
	## Who waits below: the next dungeon as dealt, with its Bosses named for this check.
	var ahead: Dictionary = SHELL.ahead_ready(main._campaign.state)
	if ahead.is_empty():
		return "the next dungeon was not dealt"
	var ids: Array = ahead.get("ids", [])
	var old: Array = (ahead.get("telegraph", []) as Array).duplicate()
	for i in WAITING.size():
		if i < old.size() and ids.has(old[i]):
			ids[ids.find(old[i])] = WAITING[i]
	ahead["telegraph"] = WAITING.duplicate()
	main._refresh()
	await wait(10)
	return ""


func mouse(at: Vector2) -> void:
	Input.warp_mouse(at)
	var ev := InputEventMouseMotion.new()
	ev.position = tree.root.get_final_transform() * at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await wait(3)


func click(at: Vector2) -> void:
	await mouse(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = tree.root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(2)


func cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
