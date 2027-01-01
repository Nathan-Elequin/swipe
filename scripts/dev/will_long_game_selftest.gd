extends SceneTree
## A whole game of Grandpa's Will: outing after outing from an empty save until every card
## is out, on the real main scene with the fights skipped (each dealt monster is simply
## beaten). Every deal holds only open cards, areas open in order, the Abyss is never a
## start and only opens with the Lantern in hand, every notch is turned over exactly once,
## and no rest room ever gets stuck. Prints how many dungeons each area took.
## Run: godot --headless --path . --script res://scripts/dev/will_long_game_selftest.gd
## Expect WILL_LONG_GAME_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const WILL := preload("res://scripts/will_rules.gd")
const MOST_DUNGEONS := 140

var main: Node
var failed := false
var watched := 0
var dice := RandomNumberGenerator.new()


func _initialize() -> void:
	dice.seed = 11
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_LONG_GAME_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_long_game_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	main.campaign_map.hide_map()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	main.home_cabin.lesson_flags["soup_pot"] = true
	main.descent_save_headless = true
	paused = false
	main._campaign.rules["will"]["on"] = true
	main._campaign.state = SHELL.fresh_state()
	SHELL.normalize_with_rules(main._campaign.rules, main._campaign.state)
	var state: Dictionary = main._campaign.state
	var rules: Dictionary = main._campaign.rules
	var plan: Array = main._will_plan()
	var opened_at := {}
	var weaken_at := {}
	var dungeons := 0
	var outings := 0
	var cleared_abyss := false
	Engine.time_scale = 12.0

	while dungeons < MOST_DUNGEONS and int(state["will"]["notches"]) < plan.size():
		outings += 1
		var start := 0
		for i in range(1, 5):
			if SHELL.is_biome_startable(rules, state, i):
				start = i
		_check("the Abyss is never a start", start < 4)
		SHELL.queue_tithe_ceremony_if_needed(rules, state)
		if SHELL.tithe_ceremony_pending(state):
			SHELL.complete_tithe_ceremony(state)
		## Once the Abyss is open, half the outings go for it from the top.
		if SHELL.biome_unlocked(rules, state, 4) and outings % 2 == 0:
			start = 0
		main._campaign_on = true
		SHELL.begin_run(state, start, false, false)
		main._outing_begin()
		main.in_delve = true
		main.dungeons_cleared = 0
		main.hotbar = []
		if SHELL.should_grant_tithe_lantern_on_start(state):
			main.hotbar.append(main._make_item("tithe_lantern"))
		for n in 4:
			_give(1)
		## Two dungeons, or all the way down with the Lantern.
		var legs: int = 5 if start == 0 and main._hotbar_has_tithe_lantern() else 2
		for leg in legs:
			dungeons += 1
			main.dungeons_cleared = leg + 1
			_clear_one()
			if SHELL.current_biome_id(rules, state) == "b5":
				cleared_abyss = true
				SHELL.note_tip_dungeon_cleared(rules, state)
			if not await _rest_room():
				_check("rest room %d got stuck" % dungeons, false)
				break
			for i in range(1, 5):
				if SHELL.biome_unlocked(rules, state, i) and not opened_at.has(i):
					opened_at[i] = dungeons
					_check("areas open in order", i == 1 or opened_at.has(i - 1))
			for r in [2, 3]:
				if not weaken_at.has(r) and not main._soup_downgrade_trees(r, true).is_empty():
					weaken_at[r] = dungeons
			if leg == legs - 1 or not main._way_down_open():
				break
			for id in main._soup_news:
				main.hotbar.append(main._make_item(str(id)))
			main._will_soup_served()
			_check("down a floor", SHELL.push_deeper(rules, state))
			_give(1 + dice.randi() % 2)
		if failed:
			break
		## Home, with whatever is in hand.
		SHELL.recognize_final_dungeon_clear(rules, state, SHELL.current_biome_id(rules, state))
		main._outing_close("home")
		SHELL.end_run(state)
		main._campaign_on = false
		main.in_delve = false
		main.phase = "title"
		while int(state["will"]["shown"]) < int(state["will"]["notches"]):
			var wi: int = int(state["will"]["shown"])
			WILL.open_notch(state["will"], plan[wi])
			state["will"]["shown"] = wi + 1
			watched += 1

	var will: Dictionary = state["will"]
	print("the pot could first weaken an Elite (2) and a Boss (3) after dungeon ", weaken_at)
	print("areas opened after dungeon ", opened_at, "; everything after ", dungeons, " dungeons and ", outings, " outings, ", will["points"], " points")
	_check("everything came out", int(will["notches"]) == plan.size())
	_check("each notch was watched once", watched == plan.size())
	_check("the Abyss was cleared, and that opened Endless", cleared_abyss and bool(state["endless_unlocked"]))
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_long_game_selftest.json"))
	print("WILL_LONG_GAME_FAIL" if failed else "WILL_LONG_GAME_OK")
	quit(1 if failed else 0)


func _give(n: int) -> void:
	var open: Array = []
	for id in main.items_by_id:
		if main._will_item_rank(str(id)) > 0 and main._campaign_card_ok(main.items_by_id[id]):
			open.append(str(id))
	for i in n:
		main.hotbar.append(main._make_item(open[dice.randi() % open.size()]))


## Deal a dungeon, meet and beat everyone in it, use two items.
func _clear_one() -> void:
	var ids: Array = main._campaign_roll_deal().get("ids", [])
	_check("ten monsters are dealt", ids.size() == 10)
	for id in ids:
		_check("%s is open" % id, main._campaign_card_ok(main.monsters_by_id[id]))
		var m: Dictionary = main._make_monster(str(id))
		main._outing_note_monster("met", m)
		main._will_met(m)
		main._outing_note_beaten(m)
	var kept: Array = []
	var uses := 2
	for it in main.hotbar:
		if uses > 0 and str(it["card_id"]) != "tithe_lantern":
			uses -= 1
			main._will_used(str(it["card_id"]))
		else:
			kept.append(it)
	main.hotbar = kept
	main._outing_note_clear()


## Walk in and wait for the pot (or, with the way down shut, for the cards to be done).
func _rest_room() -> bool:
	main.phase = "rest"
	main._reset_soup_for_rest()
	main._refresh()
	var end: int = Time.get_ticks_msec() + 15000
	var i := 0
	while Time.get_ticks_msec() < end:
		i += 1
		if main.will_card != null and main.will_card.is_open():
			watched += 1
			main.will_card.close_card() ## the next notch, if any, opens at once
		if i % 5 == 0 and main.rope_exit.lesson_open():
			main.rope_exit._dialog.advance_or_pick()
		## Soup waiting, soup already done (go deeper), or no way down (climb home).
		if i > 30 and not main._will_showing() and not main._will_busy and (main.soup_waiting() or main.soup_done() or not main._way_down_open()):
			return true
		await process_frame
	print("stuck: ", [main.phase, main._will_showing(), main._will_busy, main.soup_waiting(), main._way_down_open(), main.rope_exit.lesson_open(), main.rope_exit.visible])
	return false


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
