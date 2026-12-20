extends SceneTree
## Soup pot, end to end in the real Main: rest room, cook, rewards, next dungeon.
## A campaign run, a dead portal, Endless and an empty hand.
##
## Sandbox only (writes a save): run with APPDATA / LOCALAPPDATA pointed at a temp folder.
##   godot --headless --path . --script res://scripts/dev/soup_pot_selftest.gd
## Expect SOUP_POT_OK. Screenshots (needs a window): -- --soupshots=C:/some/dir

const MAIN_SCENE := "res://scenes/main.tscn"
const Shell = preload("res://scripts/campaign_shell.gd")
const R = preload("res://scripts/soup_rules.gd")

var _shots := ""
var _failed := false
var main: Node
var tosses := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--soupshots="):
			_shots = str(a).trim_prefix("--soupshots=")
	## Where the save really goes, on Windows and on the Linux check machines alike.
	var saves := OS.get_user_data_dir().to_lower()
	if saves.find("/temp/") < 0 and saves.find("/tmp") < 0:
		print("SOUP_POT_FAIL refuse: the save folder is not a temp sandbox (%s)" % saves)
		quit(1)
		return
	change_scene_to_file(MAIN_SCENE)
	for i in 300:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.get("_campaign") != null:
			break
	if main == null or main.get("_campaign") == null:
		print("SOUP_POT_FAIL boot")
		quit(1)
		return
	await _frames(20)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	paused = false
	main.descent_save_headless = true
	await _campaign()
	if OS.get_environment("SOUP_ONLY") == "":
		await _top_up_rules()
		await _dead_portal()
		await _endless()
	print("SOUP_POT_FAIL" if _failed else "SOUP_POT_OK")
	quit(1 if _failed else 0)


func _campaign() -> void:
	print("--- campaign, deeper from the first area")
	_start(false, 2)
	## An earlier check may have used this save: let Nib read the note again.
	main.home_cabin.lesson_flags.erase("soup_pot")
	main.home_cabin.lesson_flags.erase("soup_ladles")
	main.hp = 2
	main.moves_left = 1
	_hand([3, 3, 2, 2, 1, 1], true)
	main.phase = "rest"
	main._reset_soup_for_rest()
	_check("walking in tops up to 3 HP and 2 Moves (%d, %d)" % [main.hp, main.moves_left], main.hp == 3 and main.moves_left == 2)
	_check("the room remembers it walked in with 2 HP and 1 Move", int(main._topup.get("hp", -1)) == 2 and int(main._topup.get("moves", -1)) == 1)
	_check("the pot waits for the top-up", not main.soup_waiting())
	var run: Dictionary = main._campaign.state["run"]
	var ahead: Dictionary = Shell.ahead_ready(main._campaign.state)
	_check("the next dungeon is dealt in the rest room", (ahead.get("ids", []) as Array).size() == 10)
	_check("standing in the same area until the portal", int(run.get("biome_index", -1)) == 0)
	## A roll with both kinds of weaker monster and something to pick, so all of it is seen.
	## The Thin ladle is picked below, so look for the roll under that ladle.
	for s in range(1, 5000):
		var dice := RandomNumberGenerator.new()
		dice.seed = s
		var ctx: Dictionary = main._soup_ctx()
		ctx["room"] = 3
		ctx["ladle"] = "thin"
		var kinds: Array = R.cook(24, ctx, dice).orders.map(func(o) -> String: return "%s%d" % [o.kind, o.rank])
		if kinds.has("downgrade2") and kinds.has("downgrade3") and kinds.has("item1"):
			main._soup_seed = s
			break
	main._descent_save_write()
	main._refresh()
	## The extract lesson may speak first; the top-up waits for it.
	for i in 600:
		if main.rope_exit.lesson_open() and i % 20 == 0:
			main.rope_exit._dialog.advance_or_pick()
		if main.rope_exit.soup._topping:
			break
		await process_frame
	for k in 8:
		await _frames(7)
		await _shot("1t_%d" % k)
	await _topped()
	_check("after the top-up the pot is ready", main.soup_waiting() and not main.rope_exit.soup._topping)
	var pot = main.rope_exit.soup
	_check("room and pot on screen", main.rope_exit.visible and pot.is_visible_in_tree())
	_check("the Boss list matches the deal", _same(_ids(main.campaign_next_bosses().rows), ahead.telegraph))
	await _shot("1_room")
	var told := false
	## By the clock, not by frames: the speech box runs on real time.
	var i := 0
	var note_end: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < note_end:
		i += 1
		if not main.rope_exit.lesson_open():
			if not main._run_lesson_unseen("nib.lesson.soup_pot"):
				break
			await process_frame
			continue
		if not main._run_lesson_unseen("nib.lesson.soup_pot") and not told:
			told = true
			await _frames(150)
			await _shot("1b_lesson")
		if i > 30 and i % 5 == 0:
			main.rope_exit._dialog.advance_or_pick()
		await process_frame
	_check("Nib read out the note", told)
	await _shot("1c_room")
	var pips: int = R.total(main._soup_hand())
	_check("hand pays 24 + lantern 0 (%d)" % pips, pips == 24)
	main.rope_exit._on_deeper()
	_check("portal click starts the soup instead of walking", main._soup_cooking)
	_check("hand is gone but the Lantern stays", main.hotbar.size() == 1 and str(main.hotbar[0].card_id) == "tithe_lantern")
	var got: Dictionary = await _serve("2", "thin")
	_check("soup finished", main._soup_done and not main._soup_cooking)
	_check("three ladles were held out, all of them live (%s)" % [got.live], (got.live as Array).size() == 3)
	_check("the Thin ladle was taken and remembered", str(got.ladle) == "thin" and main._soup_ladle == "thin")
	_check("Nib explained the ladles, once", bool(got.told) and not main._run_lesson_unseen("nib.lesson.soup_ladles"))
	var sums: String = str(pot._caption.text)
	_check("the sums are read out: 24 in, an Elite and a Boss watered down (%s)" % sums, pot._caption.visible and sums.contains("24") and sums.contains("Thin") and sums.contains("Elite") and sums.contains("Boss") and not sums.contains("{"))
	_check("HP only went up, never past 6 (%d)" % main.hp, main.hp >= 3 and main.hp <= 6)
	_check("items taken = picks made", main.hotbar.size() == 1 + int(got.items))
	_check("at most 4 in hand before the next six", main.hotbar.size() <= 4)
	await _frames(10)
	await _shot("5_done")
	await _long_words()
	main.rope_exit._on_climb()
	await _frames(5)
	_check("no climbing home after soup", main.rope_exit.visible and not main.rope_exit.is_busy())
	var hp: int = main.hp
	var moves: int = main.moves_left
	var left: Array = Shell.ahead_left(Shell.ahead_ready(main._campaign.state))
	_check("one Elite and one Boss were weakened (%s)" % [got.swaps], (got.swaps as Array).size() == 2)
	_check("the dungeon is still ten monsters, all different", left.size() == 10 and left.all(func(id) -> bool: return left.count(id) == 1))
	_check("no item pick came after a monster pick", not bool(got.late_item))
	for sw in got.swaps:
		_check("%s is out and %s is in, one rank lower" % sw, not left.has(sw[0]) and left.has(sw[1]) and _tier(sw[1]) == _tier(sw[0]) - 1)
	var bosses: Array = _ids(main.campaign_next_bosses().rows)
	_check("the weakened Boss left the Boss list", (got.swaps as Array).all(func(sw) -> bool: return not bosses.has(sw[0])) and bosses.size() == (ahead.telegraph as Array).size() - 1)
	## The descent saved on entering this room must come back to the same pot.
	var snap: Dictionary = main._descent_save_read() if main.has_method("_descent_save_read") else {}
	if not snap.is_empty():
		_check("saved descent remembers HP, Moves and the pot", int(snap.get("hp", 0)) == 3 and int(snap.get("moves", -1)) == 2 and int(snap.get("soup_seed", 0)) != 0)
		_check("saved descent remembers the ladle and still holds the hand", str(snap.get("soup_ladle", "")) == "thin" and (snap.get("hotbar", []) as Array).size() == 7)
	main.rope_exit._on_deeper()
	await _until(func() -> bool: return main.dungeon_index == 2 and _settled(), 6000)
	_check("walked into dungeon 2 (phase %s)" % main.phase, main.dungeon_index == 2)
	_check("HP carried over (%d, was %d)" % [main.hp, hp], main.hp == hp)
	_check("Moves carried over (%d, was %d)" % [main.moves_left, moves], main.moves_left == moves)
	_check("six fresh items on top of the soup (%d)" % main.hotbar.size(), main.hotbar.size() == mini(10, 7 + int(got.items)))
	print("state: busy=%s action=%s wheel=%d deck=%d hand=%s exit=%s" % [main._delve_busy, main.draft_action, main.wheel.size(), main.delve_deck.size(), main.hotbar.map(func(i): return i.card_id), main.rope_exit.visible])
	var seated: Array = []
	for m in main.wheel:
		if typeof(m) == TYPE_DICTIONARY and not m.is_empty():
			seated.append(str(m.get("card_id", m.get("id", ""))))
	_check("wheel is the dealt monsters", seated.size() == 6 and seated.all(func(id) -> bool: return left.has(id)))
	_check("the deck holds the other four (%d)" % main.delve_deck.size(), main.delve_deck.size() == 4)
	var met: Dictionary = Shell.mill_seen_monsters_of(main._campaign.state)
	_check("what the soup made will not be dealt again this outing", (got.swaps as Array).all(func(sw) -> bool: return (met[str(_tier(sw[1]))] as Array).has(sw[1])))
	await _frames(30)
	await _shot("6_next_dungeon")


## The longest texts of every rank still leave the row of items on screen.
func _long_words() -> void:
	var pot = main.rope_exit.soup
	for r in [2, 3]:
		var by := {r: [], r - 1: []}
		for id in main.monsters_by_id:
			var t: int = _tier(id)
			if by.has(t) and str(main.monsters_by_id[id].get("status", "")) == "live":
				by[t].append(main._monster_brief(id))
		for t in by:
			(by[t] as Array).sort_custom(func(a, b) -> bool: return str(a.line).length() > str(b.line).length())
		var hi: Array = by[r]
		var lo: Array = by[r - 1]
		pot.pick_downgrade(0, [{"from": hi[0], "to": [lo[0], lo[1]]}, {"from": hi[1], "to": [lo[2], lo[3]]}], main.hotbar)
		await _frames(30)
		var small: Control = pot._trees.get_child(0).get_child(0)
		var foot: float = small.global_position.y + small.size.y
		_check("longest rank %d texts fit (tiles end %.0f, items %.0f to %.0f)" % [r, foot, pot._held.position.y, pot._held.position.y + pot._held.size.y], foot <= pot._held.position.y and pot._held.position.y + pot._held.size.y <= 1036.0)
		await _shot("9_long%d" % r)
		pot.cancel()
		await _frames(3)


func _dead_portal() -> void:
	print("--- dead portal")
	_start(false, 0)
	_hand([1, 1], false)
	main.phase = "rest"
	main._reset_soup_for_rest()
	main._refresh()
	await _frames(30)
	await _topped()
	main.rope_exit._on_deeper()
	main.soup_cook()
	_check("a cold pot cooks nothing", not main._soup_cooking and main.hotbar.size() == 2)
	await _shot("7_dead_portal")
	if main.rope_exit.lesson_open():
		main.rope_exit._dialog.dismiss()


func _endless() -> void:
	print("--- endless, three rooms in a row")
	for k in ["new_mark", "move"]:
		main._mark_run_lesson_seen("nib.lesson." + k)
	_start(true, 0)
	await _calm()
	for n in 3:
		main.hp = 3
		_hand([1, 2, 3, 1], false)
		main.phase = "endless_clear"
		main._delve_busy = false
		var at: int = int(main._campaign.state["run"].biome_index)
		await main._endless_continue()
		await _frames(10)
		_check("rest room opens (phase %s)" % main.phase, main.phase == "rest" and main.rope_exit.visible)
		_check("no ladder in Endless", not main.rope_exit._ladder.visible and not main.rope_exit._hatch_hit.visible)
		for i in 400:
			if not main.rope_exit.lesson_open():
				break
			main.rope_exit._dialog.advance_or_pick()
			await process_frame
		if n == 0:
			await _shot("8_endless")
		await _topped()
		main.soup_cook()
		var served: Dictionary = await _serve("")
		if n == 0:
			_check("Endless holds the ladles out too (%s)" % [served.live], (served.live as Array).has("hearty") and (served.live as Array).has("chunky"))
			_check("Endless: the play-through took Hearty", str(served.ladle) == "hearty" and main._soup_ladle == "hearty")
		var gone: Array = Shell.ahead_ready(main._campaign.state).get("swaps", {}).keys()
		var left: int = Shell.ahead_left(Shell.ahead_ready(main._campaign.state)).size()
		main.rope_exit._on_deeper()
		await _until(func() -> bool: return int(main._campaign.state["run"].biome_index) == at + 1 and _settled(), 6000)
		## Arrival Enter (Gelatinous Cube → Curse Item) finishes before we assert phase / counts.
		await _calm()
		_check("down to floor %d (phase %s)" % [at + 2, main.phase], main.phase in ["ready", "fighting"])
		## A Shambling Mound may add one of its own. Cube Enter moves one dealt Boss into the hand.
		var cube_in_hand: int = 0
		for it in main.hotbar:
			if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "gelatinous_cube_curse":
				cube_in_hand += 1
		_check(
			"at least the %d dealt are here" % left,
			6 + main.delve_deck.size() + cube_in_hand >= left
		)
		var here: Array = main.delve_deck.duplicate()
		for m in main.wheel:
			here.append(str(m.get("card_id", "")))
		_check("nobody who was weakened turned up (%s)" % [gone], gone.all(func(id) -> bool: return not here.has(id)))
	## An empty hand still gets through.
	main.hotbar.clear()
	main.phase = "endless_clear"
	await main._endless_continue()
	await _topped()
	main.soup_cook()
	var bare: Dictionary = await _serve("")
	_check("nothing to throw in: the portal still opens", main._soup_done)
	_check("nothing to throw in: no ladle is asked for", str(bare.ladle) == "" and main._soup_ladle == "none")


## Nothing moving for two whole seconds.
func _calm() -> void:
	var since: int = Time.get_ticks_msec()
	var end: int = since + 20000
	while Time.get_ticks_msec() < end and Time.get_ticks_msec() - since < 2000:
		if not _settled():
			since = Time.get_ticks_msec()
		await process_frame


## The free top-up in the rest room has played.
func _topped() -> void:
	var end: int = Time.get_ticks_msec() + 15000
	var i := 0
	while not main._topup.is_empty() and Time.get_ticks_msec() < end:
		## It waits for Bartleby: click through him like a player.
		i += 1
		if main.rope_exit.lesson_open() and i % 20 == 0:
			main.rope_exit._dialog.advance_or_pick()
		await process_frame


## Above half there is nothing to top up; lots of Moves become one foot and a count.
func _top_up_rules() -> void:
	print("--- top-up rules")
	_start(false, 0)
	main.hp = 4
	main.moves_left = 3
	main.phase = "rest"
	main._reset_soup_for_rest()
	_check("4 HP and 3 Moves: nothing happens (%d, %d)" % [main.hp, main.moves_left], main.hp == 4 and main.moves_left == 3 and main._topup.is_empty())
	main.hp = 1
	main.moves_left = 9
	main._reset_soup_for_rest()
	_check("1 HP and 9 Moves: HP to 3, Moves stay 9 (%d, %d)" % [main.hp, main.moves_left], main.hp == 3 and main.moves_left == 9)
	main._refresh()
	await _topped()
	await _frames(20)
	var pot = main.rope_exit.soup
	_check("9 Moves show as one foot and a count", pot._feet_count.visible and pot._feet_count.text.contains("9") and pot._feet[0].visible and not pot._feet[1].visible)
	await _shot("7b_many_moves")
	main.moves_left = 6
	main._sync_soup_room()
	await _frames(5)
	_check("6 Moves fit as six feet", not pot._feet_count.visible and pot._feet[5].visible)
	await _shot("7c_six_moves")
	main.moves_left = 0
	main.hp = 6
	main._sync_soup_room()
	await _frames(5)
	_check("0 Moves show four empty spots", pot._feet[3].visible and not pot._feet[4].visible and pot._feet[0].modulate.v < 0.5)
	if main.rope_exit.lesson_open():
		main.rope_exit._dialog.dismiss()


## Answer every choice the pot asks until it is done. `want`: the ladle to take when the
## three are held out (the first live one if that one is greyed).
func _serve(shot: String, want: String = "hearty") -> Dictionary:
	var pot = main.rope_exit.soup
	var got := {"items": 0, "swaps": [], "late_item": false, "ladle": "", "live": [], "told": false}
	var seen := {}
	var shots := shot != "" and _shots != ""
	pot.speed = 1.0 if shots else 40.0
	var tick := 0
	for i in 20000:
		if not main._soup_cooking:
			break
		tick += 1
		if shots and tick in [40, 130, 175, 195, 215]:
			await _shot("%s_t%03d" % [shot, tick])
		if main.rope_exit.lesson_open():
			## Nib, about the ladles. By the clock: the speech box runs on real time.
			got.told = true
			var nib_end: int = Time.get_ticks_msec() + 20000
			var nib_i := 0
			while main.rope_exit.lesson_open() and Time.get_ticks_msec() < nib_end:
				nib_i += 1
				if nib_i > 30 and nib_i % 5 == 0:
					main.rope_exit._dialog.advance_or_pick()
				await process_frame
		elif pot._ladles.visible and pot._picked == null and pot._ladles.modulate.a > 0.95 and str(got.ladle) == "":
			var live: Array = []
			var mine: Control = null
			for c in pot._ladles.get_children():
				if c.has_meta("ladle") and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
					live.append(str(c.get_meta("ladle")))
					if mine == null or str(c.get_meta("ladle")) == want:
						mine = c
			if mine != null:
				if shots:
					await _frames(30)
					await _shot("%s_ladles" % shot)
				got.live = live
				got.ladle = str(mine.get_meta("ladle"))
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				mine.gui_input.emit(tap)
		elif pot._draft.visible and pot._picked == null and not pot._draft._busy and not pot._draft.left_it.is_empty():
			if not seen.has("item"):
				seen["item"] = true
				await _frames(30)
				await _shot("%s_item" % shot)
			if pot._draft.pick_card_id(str(pot._draft.left_it.card_id)):
				got.items += 1
				got.late_item = bool(got.late_item) or not (got.swaps as Array).is_empty()
		elif pot._trees.visible and pot._picked == null and pot._trees.modulate.a > 0.95 and pot._tree_picked.is_empty():
			var tree: Node = pot._trees.get_child((got.swaps as Array).size() % 2)
			var small: Control = tree.get_child(got.swaps.size() % 2)
			if tree.is_queued_for_deletion() or not small.has_meta("to"):
				await process_frame
				continue
			var n: int = got.swaps.size()
			if shots:
				await _frames(50)
				await _shot("%s_tree%d" % [shot, n])
				small.mouse_entered.emit()
				await _frames(8)
				await _shot("%s_tree%d_hover" % [shot, n])
			got.swaps.append([str(small.get_meta("from")), str(small.get_meta("to"))])
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = true
			small.gui_input.emit(press)
			if shots:
				for k in 18:
					await _wait(0.2)
					await _shot("%s_turn%d_%02d" % [shot, n, k])
		await process_frame
	return got


func _start(endless: bool, banked: int) -> void:
	main._reset_run()
	main._campaign.state = Shell.fresh_state()
	var st: Dictionary = main._campaign.state
	if banked > 0:
		## Any state that wakes the portal will do; ask the shell's own rule.
		for p in ["b2", "b3"]:
			if not (st.map_pieces as Array).has(p):
				st.map_pieces.append(p)
	Shell.begin_run(st, 0, false, endless)
	main._campaign_on = true
	main.in_delve = true
	main.dungeon_index = 1
	main.dungeons_cleared = 1
	main._fill_delve_pools()
	main._clear_resolving = false
	main._delve_busy = false
	main.rope_exit.hide_exit()


func _hand(ranks: Array, lantern: bool) -> void:
	main.hotbar.clear()
	var used := {}
	for r in ranks:
		for id in main.items_by_id:
			var c: Dictionary = main.items_by_id[id]
			if used.has(id) or int(c.get("tier", 0)) != r or str(c.get("status", "live")) != "live" or id == "tithe_lantern":
				continue
			var it: Dictionary = main._make_item(id)
			it["pack_tier"] = r
			if main._item_has_keep(it) or main._item_is_curse(it) or BucketRules.is_token(c):
				continue
			used[id] = true
			main.hotbar.append(it)
			break
	if lantern:
		main.hotbar.append(main._make_item("tithe_lantern"))


func _tier(id: String) -> int:
	return int(main.monsters_by_id[id].get("tier", 0))


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _ids(rows: Array) -> Array:
	return rows.map(func(r) -> String: return str(r.id))


func _same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and a.size() > 0 and a.all(func(x) -> bool: return b.has(x))


## The next dungeon is dealt and waiting for a spin.
func _settled() -> bool:
	return main.phase == "ready" and not main._delve_busy and main.draft_action != "busy" and not main.rope_exit.visible


func _until(ok: Callable, frames: int) -> void:
	for i in frames:
		if ok.call():
			return
		## A monster that hands over an item on arrival can push a full hand to 11:
		## throw one away, as the game asks.
		if i % 20 == 19 and not main.hotbar.is_empty() and (not main.pending_feed.is_empty() or main._delve_loot_wait):
			tosses += 1
			var ok_uids: Array = main.pending_feed.get("uids", [])
			main._use_item(int(ok_uids[0] if not ok_uids.is_empty() else main.hotbar[0].uid))
		## Read the area's title card for a good while, then click it away.
		if i % 300 == 299:
			for c in main.get_children():
				if c.has_method("wait_dismissed") and c.has_method("_request_skip"):
					c._request_skip()
		await process_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(nm: String) -> void:
	if _shots == "" or nm.begins_with("_"):
		return
	for c in main.get_children():
		if c.has_method("dismiss") and c.has_method("say") and c is CanvasItem and c.visible:
			c.dismiss()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, nm])


func _check(label: String, ok: bool) -> void:
	if not ok:
		_failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
