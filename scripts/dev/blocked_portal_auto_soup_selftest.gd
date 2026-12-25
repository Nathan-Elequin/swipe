extends SceneTree
## Blocked-portal auto-soup: Will-cold arch and Lantern-blocked Shadow Abyss door both
## vortex leftover haul into the soup for Dungeon Delve Score, still count as brought home,
## add pre-top-up Remaining Health + Moves, and never block climbing home.
## Run: godot --headless --path . --script res://scripts/dev/blocked_portal_auto_soup_selftest.gd
## Expect BLOCKED_PORTAL_AUTO_SOUP_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const Shell := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const SCORE := preload("res://scripts/delve_score.gd")
const HAUL := preload("res://scripts/haul_score.gd")
const RECORD := preload("res://scripts/run_record.gd")
const SOUP := preload("res://scripts/soup_rules.gd")

const OK := "BLOCKED_PORTAL_AUTO_SOUP_OK"
const FAIL := "BLOCKED_PORTAL_AUTO_SOUP_FAIL"

var failed := 0
var main: Node


func _initialize() -> void:
	var saves := OS.get_user_data_dir().to_lower()
	if saves.find("/temp/") < 0 and saves.find("/tmp") < 0:
		print(FAIL, " refuse: the save folder is not a temp sandbox (%s)" % saves)
		quit(1)
		return
	change_scene_to_file(MAIN_SCENE)
	for i in 400:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.get("_campaign") != null:
			break
	if main == null or main.get("_campaign") == null:
		print(FAIL, " boot")
		quit(1)
		return
	await _frames(12)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	paused = false
	main.descent_save_headless = true
	Engine.time_scale = 12.0

	_source_hooks()
	await _will_blocked_flow()
	await _lantern_blocked_flow()
	_postcard_delve_score_math()

	print(FAIL if failed > 0 else OK)
	quit(1 if failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed += 1
		print("  FAIL ", label)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _source_hooks() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var soup_src := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	var rope_src := FileAccess.get_file_as_string("res://scripts/cabin/rope_exit.gd")
	_check("main has blocked-portal auto-soup", main_src.find("_play_blocked_portal_auto_soup") >= 0)
	_check("main keeps brought-home credit", main_src.find("auto_soup_items") >= 0 and main_src.find("_home_haul_raw") >= 0)
	_check("main stashes pre-top-up vitals", main_src.find("rest_entry_hp") >= 0)
	_check("soup pot has vortex toss", soup_src.find("vortex") >= 0 and soup_src.find("_spawn_vortex_ring") >= 0)
	_check("climb uses soup_blocks_climb", rope_src.find("soup_blocks_climb") >= 0)
	_check("auto-soup does not block climb", main_src.find("soup_blocks_climb") >= 0 and main_src.find("_soup_auto_home") >= 0)


func _quiet_lessons() -> void:
	if main.home_cabin != null:
		for k in ["soup_pot", "rest_hello", "will", "extract_haul", "extract_haul_will"]:
			main.home_cabin.lesson_flags["coach." + k] = true
			main.home_cabin.lesson_flags[k] = true
	for k in ["nib.lesson.soup_pot", "nib.lesson.rest_hello", "nib.lesson.will", "nib.lesson.extract_haul", "nib.lesson.extract_haul_will"]:
		if main.has_method("_mark_run_lesson_seen"):
			main._mark_run_lesson_seen(k)
	main._rest_hello = false
	main._soup_lesson_queued = false
	main._rest_lesson_queued = false


func _fill_hand(ranks: Array, lantern: bool) -> void:
	main.hotbar.clear()
	var used := {}
	for r in ranks:
		for id in main.items_by_id:
			var c: Dictionary = main.items_by_id[id]
			if used.has(id) or int(c.get("tier", 0)) != int(r) or str(c.get("status", "live")) != "live" or id == "tithe_lantern":
				continue
			var it: Dictionary = main._make_item(id)
			it["pack_tier"] = int(r)
			if main._item_has_keep(it) or main._item_is_curse(it) or BucketRules.is_token(c):
				continue
			used[id] = true
			main.hotbar.append(it)
			break
	if lantern:
		main.hotbar.append(main._make_item("tithe_lantern"))


func _await_auto_soup(frames: int = 2400) -> bool:
	for i in frames:
		if bool(main._outing.get("delve_score_final_done", false)) and main._soup_done and not main._auto_soup_playing:
			return true
		if main.rope_exit != null and main.rope_exit.lesson_open() and i % 12 == 0:
			main.rope_exit._dialog.advance_or_pick()
		await process_frame
	return bool(main._outing.get("delve_score_final_done", false)) and main._soup_done


func _will_blocked_flow() -> void:
	print("--- Will-blocked portal auto-soup")
	main._reset_run()
	main._campaign.rules["will"]["on"] = true
	main._campaign.state = Shell.fresh_state()
	main._campaign.state["will"] = WILL.blank()
	Shell.begin_run(main._campaign.state, 0, false, false)
	main._campaign_on = true
	main.in_delve = true
	main.in_tutorial = false
	main.dungeon_index = 1
	main.dungeons_cleared = 1
	main._outing_begin()
	_quiet_lessons()
	_check("Will blocks the next portal", not main._campaign_can_push())
	main.hp = 1
	main.moves_left = 1
	_fill_hand([2, 2, 1], false)
	var before_ids: Array = []
	for it in main.hotbar:
		before_ids.append(str(it.get("card_id", "")))
	var expected_pips: int = SOUP.total(main._soup_hand())
	main.phase = "rest"
	main._reset_soup_for_rest()
	_check("pre-top-up vitals stashed", int(main._outing.get("rest_entry_hp", -1)) == 1 and int(main._outing.get("rest_entry_moves", -1)) == 1)
	_check("top-up raised HP/Moves", main.hp == 3 and main.moves_left == 2)
	main._refresh()
	var done: bool = await _await_auto_soup()
	_check("Will-blocked auto-soup finished", done)
	_check("vortex / auto-home flag set", main._soup_auto_home and main._soup_done)
	_check("hand emptied into soup (no lantern)", main.hotbar.is_empty())
	var home_ids: Array = main._home_haul_ids()
	_check("auto-souped items still count as brought home", home_ids.size() == before_ids.size() and before_ids.all(func(id) -> bool: return home_ids.has(id)))
	var score: int = main.delve_score_of_outing()
	var want: int = expected_pips + 1 + 1 ## leftover pips + pre-top-up HP + Moves
	_check("Dungeon Delve Score = leftovers + pre-top-up HP/Moves (%d want %d)" % [score, want], score == want)
	_check("climbing home is not blocked after auto-soup", not main.soup_blocks_climb() and not main.rope_exit._soup_blocks_climb())
	## Will-on outings paint Grandpa's Will on the plaque; delve_score still rides on the record.
	var hand: Dictionary = main._outing_hand()
	_check("brought-home hand still lists auto-souped items", (hand.get("ids", []) as Array).size() == before_ids.size())
	if main._outing_open():
		main._outing_close("home")
	var rec: Dictionary = main._postcard_pending
	_check("postcard record carries delve_score", int(rec.get("delve_score", -1)) == want)
	_check("brought-home items listed on postcard", (rec.get("items", []) as Array).size() == before_ids.size())
	## Will off: plaque is the real Dungeon Delve Score number.
	var plaque: Dictionary = RECORD.build({
		"outcome": "home",
		"area": "Verdant Hollow",
		"items": rec.get("items", []),
		"new": rec.get("new", []),
		"delve_score": want,
		"delve_score_final_pour": int(rec.get("delve_score_final_pour", 0)),
	})
	_check("Dungeon Delve Score plaque uses delve_score_of_outing", HAUL.total(plaque) == want and RECORD.score_line(plaque).contains("Dungeon Delve Score") and RECORD.score_line(plaque).contains(str(want)))


func _lantern_blocked_flow() -> void:
	print("--- Lantern-blocked Shadow Abyss door auto-soup")
	main._reset_run()
	main._campaign.rules["will"]["on"] = true
	main._campaign.state = Shell.fresh_state()
	main._campaign.state["will"] = WILL.blank()
	main._campaign.state["will"]["areas"] = ["b2", "b3", "b4", "b5"]
	Shell.begin_run(main._campaign.state, 3, false, false)
	(main._campaign.state["run"] as Dictionary)["lantern"] = false
	main._campaign_on = true
	main.in_delve = true
	main.in_tutorial = false
	main.dungeon_index = 4
	main.dungeons_cleared = 4
	main._outing_begin()
	_quiet_lessons()
	_check("Lantern door is shut", Shell.lantern_door_shut(main._campaign.rules, main._campaign.state))
	_check("Lantern block stops push", not main._campaign_can_push() and Shell.push_block_key(main._campaign.rules, main._campaign.state) == "nib.push_block.lantern")
	main.hp = 2
	main.moves_left = 0
	_fill_hand([3, 1], false)
	var before_ids: Array = []
	for it in main.hotbar:
		before_ids.append(str(it.get("card_id", "")))
	var expected_pips: int = SOUP.total(main._soup_hand())
	main.phase = "rest"
	main._reset_soup_for_rest()
	_check("pre-top-up Moves stashed at 0", int(main._outing.get("rest_entry_moves", -1)) == 0)
	_check("pre-top-up HP stashed at 2", int(main._outing.get("rest_entry_hp", -1)) == 2)
	main._refresh()
	var done: bool = await _await_auto_soup()
	_check("Lantern-blocked auto-soup finished", done)
	_check("same auto-home + soup_done flags", main._soup_auto_home and main._soup_done)
	var home_ids: Array = main._home_haul_ids()
	_check("Lantern path still credits brought home", home_ids.size() == before_ids.size())
	var score: int = main.delve_score_of_outing()
	var want: int = expected_pips + 2 + 0
	_check("Lantern path Delve Score (%d want %d)" % [score, want], score == want)
	_check("climb not blocked on Lantern path", not main.soup_blocks_climb() and not main.rope_exit._soup_blocks_climb())
	if main._outing_open():
		main._outing_close("home")
	var rec: Dictionary = main._postcard_pending
	_check("Lantern path postcard shows real Delve Score", HAUL.total(rec) == want and int(rec.get("delve_score", -1)) == want)


func _postcard_delve_score_math() -> void:
	print("--- Postcard / haul prefers live delve_score")
	var rec: Dictionary = RECORD.build({
		"outcome": "home",
		"area": "Verdant Hollow",
		"items": ["Shield", "Sai"],
		"new": ["Sai"],
		"bosses": ["Dragon"],
		"moment": "exact",
		"delve_score": 17,
		"delve_score_final_pour": 5,
		"delve_score_last_cook": 4,
	})
	_check("HAUL.total uses delve_score when present", HAUL.total(rec) == 17)
	_check("score line uses delve_score", RECORD.score_line(rec).contains("17"))
	var old: Dictionary = RECORD.build({
		"outcome": "home",
		"items": ["Shield", "Sai", "Fangs"],
		"new": ["Sai"],
		"bosses": ["Dragon"],
		"moment": "exact",
	})
	_check("old records still use haul parts", HAUL.total(old) == 3 + 2 + 5 + 2)
