extends RefCounted
## Shared by the two every-card tests. Stages a small fight, answers whatever the game
## asks the player (first choice, first legal target), and waits for the game to go quiet,
## with a time limit so a stuck card shows up as a named failure instead of a hung run.

const PLAIN_A := "golem"   ## 7 HP, 3 Attack, no ability.
const PLAIN_B := "wizard"  ## 2 HP, 5 Attack, no ability.
const FAST := 12.0

var tree: SceneTree
var main: Node
var fails: Array = []
var notes: Array = []
var _sfx_map: Dictionary = {}
## Which option to take when the game offers a choice (0 = the first).
var pick_option: int = 0
var pick_option_id: String = ""


func boot(t: SceneTree) -> bool:
	tree = t
	tree.change_scene_to_file("res://scenes/main.tscn")
	for i in 900:
		await tree.process_frame
		var m: Node = tree.root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		return false
	for i in 30:
		await tree.process_frame
	tree.paused = false
	Engine.time_scale = FAST
	Engine.max_fps = 0
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	var f := FileAccess.open("res://data/sfx-map.json", FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			_sfx_map = parsed
	return true


func fail(card: String, what: String) -> void:
	fails.append("%s: %s" % [card, what])
	print("FAIL %s: %s" % [card, what])


func note(card: String, what: String) -> void:
	notes.append("%s: %s" % [card, what])


## The cards to run: everything in play, or just the ids named in EVERY_CARD_ONLY
## (ids of the other kind are ignored, so one list can name items and monsters).
func ids_to_run(kind: String) -> Array:
	var only: PackedStringArray = OS.get_environment("EVERY_CARD_ONLY").split(",", false)
	if only.is_empty():
		return live_ids(kind)
	var table: Dictionary = main.items_by_id if kind == "items" else main.monsters_by_id
	var out: Array = []
	for id in only:
		if table.has(str(id)):
			out.append(str(id))
	return out


func live_ids(kind: String) -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/runtime.json", FileAccess.READ)
	if f == null:
		return out
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var table: Dictionary = main.items_by_id if kind == "items" else main.monsters_by_id
	for id in parsed.get(kind, []):
		if table.has(str(id)) and str(table[str(id)].get("status", "live")) == "live":
			out.append(str(id))
	return out


## --- staging ---

func stage(monsters: Array, face: String, items: Array) -> bool:
	_clear_pending()
	pick_option = 0
	pick_option_id = ""
	var res: String = str(main.qa_staging_fight(monsters, face, items, false))
	if not res.begins_with("ok"):
		return false
	main.in_tutorial = false
	main.in_delve = false
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
	tree.paused = false
	## A real Spin locks the faced monster's numbers in. Do the same, or the next
	## refresh works them out afresh and undoes whatever the test set.
	var f: int = main.facing_index
	main._sync_wheel_stats()
	main.wheel[f]["spin_locked"] = true
	main.last_mob_hp = int(main.wheel[f].get("hp", 0))
	main.last_mob_atk = maxi(0, int(main.wheel[f].get("atk", 0)))
	log_clear()
	return true


## Change the faced monster's numbers for a test scene. Pass -1 to leave one alone.
func set_face(hp_n: int, atk_n: int) -> void:
	var f: int = main.facing_index
	if f < 0:
		return
	if hp_n >= 0:
		main.wheel[f]["hp"] = hp_n
		main.wheel[f]["hp_max"] = maxi(hp_n, int(main.wheel[f].get("hp_max", hp_n)))
	if atk_n >= 0:
		main.wheel[f]["atk"] = atk_n
		main.wheel[f]["atk_innate"] = atk_n
	main._refresh()


func log_clear() -> void:
	if main.log_label != null and main.log_label.has_method("clear_all"):
		main.log_label.clear_all()


func log_text() -> String:
	if main.log_label != null and main.log_label.has_method("dump_plain"):
		return str(main.log_label.dump_plain())
	return ""


## True when the game turned the last click down ("cannot").
func refused() -> bool:
	return log_text().to_lower().find("cannot") >= 0


func _clear_pending() -> void:
	for key in ["pending_choice", "pending_mark", "pending_item", "pending_feed", "pending_waste", "pending_chaos", "pending_nebula", "pending_monster"]:
		if key in main:
			main.get(key).clear()
	main._item_hold = false
	main._item_resolve_depth = 0
	main._walker_busy = false
	main._move_busy = false
	main._undo_busy = false
	main._spin_inflight = false
	main._delve_loot_wait = false
	main.player_poison = 0
	if main.delve_draft_ui != null:
		main.delve_draft_ui.visible = false


func uid_of(card_id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			return int(it.get("uid", -1))
	return -1


func seat_of(card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


## Start the staged fight the way a player would: Spin, and land on `card_id`.
## Monsters whose numbers are worked out on the Spin (Bandit, Dire Wolf) need this.
func spin_onto(card_id: String, secs: float = 40.0) -> String:
	var seat: int = seat_of(card_id)
	if seat < 0:
		return "no such monster on the wheel"
	for i in main.wheel.size():
		main.wheel[i]["spin_locked"] = false
	main.facing_index = -1
	main.phase = "ready"
	main._refresh()
	main.set_meta("qa_spin_idx", seat)
	var stuck: String = await act(func() -> void: await main._on_spin(), secs)
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	return stuck


## --- running one step with a time limit ---

func run(step: Callable, secs: float = 20.0) -> bool:
	var done := {"v": false}
	var wrap := func() -> void:
		await step.call()
		done["v"] = true
	wrap.call()
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if tree.paused:
			tree.paused = false
		## The game puts its own speed back after a fast-forward. Keep ours.
		if Engine.time_scale < FAST:
			Engine.time_scale = FAST
		await tree.process_frame
	return done["v"]


func asking() -> String:
	for key in ["pending_choice", "pending_mark", "pending_waste", "pending_feed", "pending_item", "pending_chaos", "pending_nebula", "pending_homunculus", "pending_monster"]:
		if key in main and not main.get(key).is_empty():
			return key
	if main.delve_draft_ui != null and main.delve_draft_ui.visible:
		return "item_offer"
	return ""


func busy() -> bool:
	if bool(main._walker_busy) or main._wheel_busy() or str(main.phase) == "spinning" or int(main._item_resolve_depth) > 0 or bool(main._undo_busy):
		return true
	## Wave 2 slash banners stay visible after resolve; treat them as busy so settle waits.
	if main.has_method("overlay_anim_busy") and bool(main.overlay_anim_busy()):
		return true
	return false


## Do one thing (use an item, spin, end the turn) and wait until the game is quiet again.
## Whatever the game asks the player meanwhile gets the first legal answer. Returns ""
## when all is quiet, or a short description of what it is still waiting on.
func act(step: Callable, secs: float = 30.0) -> String:
	var done := {"v": false}
	var wrap := func() -> void:
		await step.call()
		done["v"] = true
	wrap.call()
	var t0 := Time.get_ticks_msec()
	var res: String = await _wait_quiet(done, secs)
	if OS.get_environment("EVERY_CARD_TIMING") != "":
		print("  step took %d ms (phase %s)" % [Time.get_ticks_msec() - t0, str(main.phase)])
	return res


func settle(secs: float = 30.0) -> String:
	return await _wait_quiet({"v": true}, secs)


func _wait_quiet(done: Dictionary, secs: float) -> String:
	var t0 := Time.get_ticks_msec()
	var quiet := 0
	var asked_for := 0
	var answered := 0
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if tree.paused:
			tree.paused = false
		## The game puts its own speed back after a fast-forward. Keep ours.
		if Engine.time_scale < FAST:
			Engine.time_scale = FAST
		await tree.process_frame
		var ask := asking()
		if ask != "":
			quiet = 0
			asked_for += 1
			## The game has been waiting on the player for a few frames: answer it.
			if asked_for >= 8:
				asked_for = 0
				if answered >= 14:
					return "kept asking (%s)" % ask
				answered += 1
				var ok: bool = await run(func() -> void: await _answer(ask), 15.0)
				if not ok and ask != "item_offer":
					return "answering %s never finished" % ask
			continue
		asked_for = 0
		## The player went down: that is an ending, not a stuck game.
		if str(main.phase) == "defeat":
			return ""
		if not done["v"] or busy():
			quiet = 0
			continue
		quiet += 1
		if quiet >= 6:
			return ""
	return "still busy: finished=%s phase=%s asking=%s walker=%s wheel=%s depth=%s" % [str(done["v"]), str(main.phase), asking(), str(main._walker_busy), str(main._wheel_busy()), str(main._item_resolve_depth)]


func _answer(ask: String) -> void:
	match ask:
		"pending_choice":
			var opts: Array = main.pending_choice.get("options", [])
			if opts.is_empty() or typeof(opts[0]) != TYPE_DICTIONARY:
				main.pending_choice.clear()
				return
			var want: int = clampi(pick_option, 0, opts.size() - 1)
			if typeof(opts[want]) != TYPE_DICTIONARY:
				want = 0
			if pick_option_id != "":
				for i in opts.size():
					if typeof(opts[i]) == TYPE_DICTIONARY and str(opts[i].get("id", "")) == pick_option_id:
						want = i
						break
			await main._choose_option(opts[want])
		"pending_mark":
			var kind: String = str(main.pending_mark.get("kind", ""))
			var pick := -1
			for i in main.wheel.size():
				if i != main.facing_index and main._can_mark(i, kind):
					pick = i
					break
			if pick < 0:
				for i in main.wheel.size():
					if main._can_mark(i, kind):
						pick = i
						break
			if pick < 0:
				main.pending_mark.clear()
				main._walker_busy = false
				return
			await main._apply_mark(pick)
		"pending_waste":
			## Wastebasket: bin one other item, then press Done.
			var picked: Array = main.pending_waste.get("picks", [])
			if picked.is_empty():
				var options: Array = main._waste_options(int(main.pending_waste.get("uid", -1)))
				if options.is_empty():
					main.pending_waste.clear()
					return
				await main._use_item(int(options[0]))
				return
			await main._on_done()
		"pending_chaos":
			## Mute Stone: click the first item it will accept.
			var stone: int = int(main.pending_chaos.get("uid", -1))
			var taken: Array = main.pending_chaos.get("picks", [])
			var pick_uid := -1
			for c in main._chaos_candidates(stone):
				if not taken.has(c) and not taken.has(int(c)):
					pick_uid = int(c)
					break
			if pick_uid < 0:
				main.pending_chaos.clear()
				return
			await main._use_item(pick_uid)
		"pending_nebula":
			## Nebula: mandatory Swap of one other eligible item.
			var neb: int = int(main.pending_nebula.get("uid", -1))
			var neb_pick := -1
			for c in main._nebula_swap_candidates(neb):
				neb_pick = int(c)
				break
			if neb_pick < 0:
				main.pending_nebula.clear()
				return
			await main._use_item(neb_pick)
		"pending_homunculus":
			## Homunculus: pick other items to discard, then Done finishes the fuse.
			var picks: Array = main.pending_homunculus.get("picks", [])
			var need: int = int(main.pending_homunculus.get("need", 1))
			if picks.size() < need:
				var basket: int = int(main.pending_homunculus.get("uid", -1))
				var options: Array = main._homunculus_options(basket) if main.has_method("_homunculus_options") else []
				var pick_uid := -1
				for c in options:
					var cu: int = int(c)
					if not picks.has(cu) and not picks.has(c):
						pick_uid = cu
						break
				if pick_uid < 0:
					await main._on_done()
					return
				await main._use_item(pick_uid)
				return
			await main._on_done()
		"pending_feed":
			var allowed: Array = main.pending_feed.get("uids", [])
			var uid := -1
			if not allowed.is_empty():
				uid = int(allowed[0])
			elif not main.hotbar.is_empty():
				uid = int(main.hotbar[main.hotbar.size() - 1].get("uid", -1))
			var before: String = str(main.pending_feed)
			if uid >= 0:
				await main._use_item(uid)
			if not main.pending_feed.is_empty() and str(main.pending_feed) == before:
				await main._on_done()
			if not main.pending_feed.is_empty() and str(main.pending_feed) == before:
				main.pending_feed.clear()
		"item_offer":
			## An item offer: take the left one.
			var left: Dictionary = main.delve_draft_ui.left_it
			if left.is_empty():
				main.delve_draft_ui.visible = false
				main._delve_loot_wait = false
				return
			main.delve_draft_ui.chosen.emit(int(left.get("uid", 0)))
			for i in 20:
				await tree.process_frame
		_:
			main.get(ask).clear()


## --- what changed ---

func snapshot() -> String:
	var parts: Array = [str(main.phase), str(main.hp), str(main.blk), str(main.player_poison), str(main.moves_left), str(main.facing_index)]
	for s in main.wheel:
		parts.append("%s/%s/%s/%s/%s" % [str(s.get("card_id", s.get("kind", ""))), str(s.get("hp", "")), str(s.get("atk", "")), str(s.get("poison", "")), str(s.get("muted", s.get("silenced", "")))])
	for it in main.hotbar:
		parts.append(str(it))
	return "|".join(parts)


## --- pieces every card should have ---

func check_sound(kind: String, id: String) -> void:
	var look = _sfx_map.get("lookup", {}).get("card_id", {}).get(id, null)
	if typeof(look) != TYPE_DICTIONARY or look.is_empty():
		note(id, "no sound of its own (plays the stock sound)")
		return
	var cues: Dictionary = _sfx_map.get("cues", {})
	var prefix: String = str(_sfx_map.get("path_prefix", "res://assets/audio/"))
	for key in look.keys():
		var cue = look[key]
		if typeof(cue) != TYPE_STRING:
			continue
		if not cues.has(cue):
			## Older entries name a built-in sound directly instead of a cue. Not broken.
			continue
		for stem in cues[cue].get("files", []):
			if not ResourceLoader.exists(prefix + str(stem) + ".ogg") and not ResourceLoader.exists(prefix + str(stem) + ".wav"):
				fail(id, "its sound '%s' points at a file that is not there (%s)" % [str(cue), str(stem)])


func summary(mark: String, count: int) -> void:
	if not notes.is_empty():
		print("NOTES (%d), not failures:" % notes.size())
		for n in notes:
			print("  note ", n)
	if fails.is_empty():
		print("%s_OK %d cards" % [mark, count])
	else:
		print("%s_FAIL %d of %d cards" % [mark, fails.size(), count])
