extends SceneTree
## Resume after closing the tab. The game saves at the rest room between dungeons;
## this walks a clear, a "restart", the title row, the resume, and then both ways on
## (deeper, and home), and checks the save is gone the moment the player walks on.
## Run: godot --headless --path . --script res://scripts/dev/descent_resume_selftest.gd
## Expect DESCENT_RESUME_OK.

const Shell := preload("res://scripts/campaign_shell.gd")

var failed := false
var main: Node = null


func _init() -> void:
	_boot.call_deferred()


func _saved() -> bool:
	return FileAccess.file_exists(Shell.DESCENT_PATH) and FileAccess.open(Shell.DESCENT_PATH, FileAccess.READ).get_length() >= 8


## Stand at the rest room after a real clear commit, with a known hand.
func _clear_a_dungeon(items: Array) -> void:
	var state: Dictionary = main._campaign.state
	state["map_pieces"] = ["b2"]
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main._hide_cabin_for_run()
	main._outing_begin()
	main.qa_staging_fight(["goblin", "ogre"], "goblin", items, false)
	main.in_delve = true
	for i in 20:
		await process_frame
	main._outing_bump("moves")
	main._clear_committed = false
	main._clear_commit_visual_only = false
	main._commit_dungeon_clear()
	for i in 20:
		await process_frame


## What a closed tab leaves behind: the files on disk, and nothing in memory.
func _restart() -> void:
	main._campaign.write()
	main._undo_clear()
	main._reset_run()
	main.hotbar.clear()
	main._outing = {}
	main._campaign_on = false
	main.in_delve = false
	main.phase = "title"
	if main.rope_exit:
		main.rope_exit.hide_exit()
	main._campaign.load_all()
	main._descent_boot_check()
	for i in 5:
		await process_frame


func _hand_names() -> Array:
	var out: Array = []
	for it in main.hotbar:
		out.append(str(it.get("card_id", "")))
	return out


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
	if main.playtest_intro != null:
		main.playtest_intro.visible = false
	main._descent_save_clear()
	var cabin = main.home_cabin
	cabin.run_history = []
	## The title only offers to continue once there is a save at all.
	cabin._save()

	## --- 0. Unattended runs write nothing unless asked. ---
	await _clear_a_dungeon(["shield", "sai"])
	_check("at the rest room", main.phase == "rest")
	_check("an unattended run leaves no descent save", not _saved())
	main._campaign_abort()
	main._reset_run()
	main.descent_save_headless = true

	## --- 1. Clearing a dungeon saves the descent. ---
	await _clear_a_dungeon(["shield", "sai", "fangs"])
	_check("the descent is saved at the rest room", _saved() and main.descent_waiting())
	var hand_before: Array = _hand_names()
	var uids_before: Array = []
	for it in main.hotbar:
		uids_before.append(int(it.get("uid", -1)))
	main.hp = 3
	main.moves_left = 2
	main._descent_save_write()
	## A ladle was picked before the tab was closed. Noting it must not touch the saved hand.
	main._soup_ladle = "chunky"
	main._descent_save_ladle()
	var soup_before: int = main._soup_seed
	var deal_before: Array = Shell.ahead_ready(main._campaign.state).get("ids", []).duplicate()
	var cleared_before: int = main.dungeons_cleared
	var dare_before: String = str(main._outing.get("dare", ""))
	_check("there is a hand to carry (%d)" % hand_before.size(), hand_before.size() >= 2)

	## --- 2. Close the tab and come back: the title offers the descent. ---
	await _restart()
	_check("the run is still marked as going", bool(main._campaign.state.get("run", {}).get("active", false)))
	_check("nothing is in memory", main.hotbar.is_empty() and main.phase == "title")
	_check("a descent is waiting", main.descent_waiting())
	main._show_playtest_hub(false)
	for i in 10:
		await process_frame
	var hub = main.playtest_hub
	_check("the title's first row is the descent", hub._option_ids.size() >= 1 and hub._option_ids[0] == &"descent")
	var row0: Dictionary = hub._title_screen._rows[0]
	_check("the row says so: %s" % str(row0["tag"].text), str(row0["tag"].text).strip_edges() != "" and str(row0["id"]) == "descent")
	await hub._on_option_activated(&"descent")
	for i in 30:
		await process_frame

	## --- 3. Back at the rest room, as it was. ---
	_check("back at the rest room", main.phase == "rest" and main.in_delve and main._campaign_on)
	_check("the title is gone", not hub.visible)
	_check("the same hand, in order", _hand_names() == hand_before)
	var uids_after: Array = []
	for it in main.hotbar:
		uids_after.append(it.get("uid", -1))
	_check("items keep their marks as whole numbers", uids_after == uids_before and typeof(uids_after[0]) == TYPE_INT)
	_check("dungeons cleared is remembered", main.dungeons_cleared == cleared_before)
	_check("HP and Moves are as they were (%d, %d)" % [main.hp, main.moves_left], main.hp == 3 and main.moves_left == 2)
	_check("the soup is the same roll", main._soup_seed == soup_before and soup_before != 0 and main.soup_waiting())
	_check("the ladle picked before is still picked, so it cannot be chosen again", main._soup_ladle == "chunky")
	_check("the same monsters are waiting below", deal_before.size() == 10 and Shell.ahead_ready(main._campaign.state).get("ids", []) == deal_before)
	_check("the outing's tally came back", main._outing_open() and int(main._outing.get("moves", 0)) == 1 and str(main._outing.get("dare", "")) == dare_before)
	_check("the rope room is on screen", main.rope_exit != null and main.rope_exit.visible)
	_check("the save is still there until the player walks on", _saved())

	## --- 4. Close the tab again at the same room: still there. ---
	await _restart()
	_check("a second restart still finds it", main.descent_waiting())
	main._show_playtest_hub(false)
	await main.playtest_hub._on_option_activated(&"descent")
	for i in 30:
		await process_frame
	_check("resumed a second time", main.phase == "rest" and _hand_names() == hand_before)

	## --- 5. Walk on deeper: the save is gone, and the next dungeon really starts. ---
	main._delve_continue()
	for i in 10:
		await process_frame
	_check("walking on throws the save away", not _saved())
	var dealt := false
	for i in 1500:
		await process_frame
		## Click the area title card away, as a player would.
		if i % 60 == 59:
			for c in main.get_children():
				if c.has_method("wait_dismissed") and c.has_method("_request_skip"):
					c._request_skip()
		if main.phase == "ready" or main.phase == "draft":
			var n := 0
			for s in main.wheel:
				if str(s.get("kind", "")) == "monster":
					n += 1
			if n >= 2 and main.phase == "ready":
				dealt = true
				break
	_check("the next dungeon is dealt and ready (phase %s)" % main.phase, dealt)
	_check("it is the next area", int(main._campaign.state.get("run", {}).get("biome_index", 0)) == 1)
	## Closing the tab now loses the run, as it always has.
	await _restart()
	_check("mid-dungeon, a closed tab still ends the run", not main.descent_waiting() and not bool(main._campaign.state.get("run", {}).get("active", false)))
	main._show_playtest_hub(false)
	for i in 5:
		await process_frame
	_check("and the title offers plain Continue", main.playtest_hub._option_ids[0] == &"continue")
	main.playtest_hub.close_hub()

	## --- 6. Resume, then climb home: the haul is banked and written down. ---
	await _clear_a_dungeon(["shield", "sai"])
	_check("saved again", _saved())
	await _restart()
	main._show_playtest_hub(false)
	await main.playtest_hub._on_option_activated(&"descent")
	for i in 30:
		await process_frame
	var n_hist: int = cabin.run_history.size()
	await main._delve_leave()
	for i in 30:
		await process_frame
	_check("climbing home throws the save away", not _saved())
	_check("the trip is written in the journal", cabin.run_history.size() == n_hist + 1 and str(cabin.run_history[0].get("outcome", "")) == "home")
	_check("home at the cabin", main._cabin_up())

	## --- 7. A save that cannot be trusted is never offered. ---
	await _clear_a_dungeon(["shield"])
	var f := FileAccess.open(Shell.DESCENT_PATH, FileAccess.WRITE)
	f.store_string("not a save at all, just some words")
	f.close()
	await _restart()
	_check("a broken save is not offered", not main.descent_waiting())
	_check("and the run behind it is ended", not bool(main._campaign.state.get("run", {}).get("active", false)))
	_check("and the file is cleared away", not _saved())
	## An empty file (what a browser may leave behind after a delete) is no descent, and
	## a run still marked as going with only that behind it is ended at boot.
	await _clear_a_dungeon(["shield"])
	FileAccess.open(Shell.DESCENT_PATH, FileAccess.WRITE).close()
	_check("an empty file still exists on disk", FileAccess.file_exists(Shell.DESCENT_PATH))
	await _restart()
	_check("an empty save is not offered", not main.descent_waiting())
	_check("and its run is ended", not bool(main._campaign.state.get("run", {}).get("active", false)))
	## An item this build no longer has.
	await _clear_a_dungeon(["shield"])
	main.hotbar[0]["card_id"] = "no_such_item_any_more"
	main._descent_save_write()
	await _restart()
	_check("a save holding an unknown item is not offered", not main.descent_waiting())

	## --- 8. Start over wipes it too. ---
	await _clear_a_dungeon(["shield"])
	_check("saved once more", _saved())
	main._descent_save_clear()
	_check("clearing removes it", not _saved())
	main.descent_save_headless = false
	main._campaign_abort()
	_done()


func _done() -> void:
	print("DESCENT_RESUME_FAIL" if failed else "DESCENT_RESUME_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
