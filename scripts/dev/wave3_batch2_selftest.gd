extends SceneTree
## Wave 3 Batch 2 (Nathan, 2026-12-26): combat rules, monsters and bugs.
##  1. Berserker's -3 with less than 3 Attack drops him to 0 instead of being skipped.
##  2. Flying Saucer's Block waits through chained Spins (Sandbag) and shows its arrival.
##  3. Bookworm's Paper Cut is a light ray to its HP. The first cut of the dungeon
##     still plays the slash portrait; later cuts pulse the seat.
##  4. Fairweather (any monster on its way from the deck) never vanishes mid-draw.
##  5. Junkie: forced discards keep coming until the hand is back to 10.
##  6. Phoenix Egg: one slash portrait before it hatches.
##  7. Rubber Vest waits like Flying Saucer and pins its picture on the Block shield.
##  8. Phoenix as the last monster: its Egg is drawn and fought, the dungeon does not end.
##  9. Postcard: each Boss dealt into a dungeon is listed once (Phoenix, Polymorph).
## 10. One fight ending per kill: no stray second Spin. Sandbag's chain still spins.
## 11. Rank bags: nobody is dealt twice before that rank's bag is empty.
## Run: godot --headless --path . --script res://scripts/dev/wave3_batch2_selftest.gd
## Expect: WAVE3_BATCH2_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const RUN_RECORD := preload("res://scripts/run_record.gd")
const WILL := preload("res://scripts/will_rules.gd")

var lib
var main
var fails: Array = []
var passed: int = 0
var counts: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WAVE3_BATCH2_FAIL")
		quit(1)
		return
	main = lib.main
	var only: String = OS.get_environment("W3B2_ONLY")
	var steps := [
		["berserker", _check_berserker],
		["saucer", _check_saucer],
		["bookworm", _check_bookworm],
		["fairweather", _check_fairweather],
		["junkie", _check_junkie],
		["vest", _check_vest],
		["phoenix", _check_phoenix],
		["postcard", _check_postcard],
		["double_spin", _check_double_spin],
		["bags", _check_bags],
	]
	for step in steps:
		if only != "" and only.find(str(step[0])) < 0:
			continue
		print("== ", step[0])
		await (step[1] as Callable).call()
	if fails.is_empty():
		print("WAVE3_BATCH2_OK checks=%d %s" % [passed, _counts_text()])
	else:
		print("WAVE3_BATCH2_FAIL %d of %d: %s" % [fails.size(), passed + fails.size(), " | ".join(fails)])
	## Skips the known slow crash on quit.
	var code: int = 0 if fails.is_empty() else 1
	OS.kill(OS.get_process_id()) if code == 0 else quit(code)


func _counts_text() -> String:
	var bits: PackedStringArray = []
	for k in counts:
		bits.append("%s=%s" % [k, str(counts[k])])
	return " ".join(bits)


func _check(what: String, ok: bool, detail: String = "") -> bool:
	if ok:
		passed += 1
		print("  ok   ", what)
	else:
		fails.append(what + ((" (" + detail + ")") if detail != "" else ""))
		print("  FAIL ", what, "  ", detail)
	return ok


func _real_time(on: bool) -> void:
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", not on)


func _wheel_ids() -> Array:
	var out: Array = []
	for s in main.wheel:
		if str(s.get("kind", "")) == "monster":
			out.append(str(s.get("card_id", "")))
	return out


func _body(src: String, fn: String) -> String:
	var i: int = src.find("func %s(" % fn)
	if i < 0:
		return ""
	var j: int = src.find("\nfunc ", i + 10)
	return src.substr(i, (j - i) if j > i else 4000)


## Wait while `busy_when` stays true (at most `secs`), answering whatever the game asks.
func _wait_until(done: Callable, secs: float = 30.0, answer: bool = true) -> bool:
	var t0 := Time.get_ticks_msec()
	var asked := 0
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if paused:
			paused = false
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		await process_frame
		if done.call():
			return true
		var ask: String = lib.asking()
		if answer and ask != "":
			asked += 1
			if asked >= 8:
				asked = 0
				await lib.run(func() -> void: await lib._answer(ask), 15.0)
		else:
			asked = 0
	return done.call()


## --- 1. Berserker ---

func _check_berserker() -> void:
	for start in [2, 1, 0, 3, 5]:
		if not lib.stage(["berserker", "golem", "golem"], "berserker", []):
			_check("berserker stage", false)
			return
		var f: int = main.facing_index
		main.wheel[f]["spin_locked"] = false
		main.wheel[f]["outburst"] = start - 5
		main._sync_wheel_stats()
		var had: int = int(main.wheel[f].get("atk", -1))
		main.set_meta("qa_berserker_hot", false)
		await lib.run(func() -> void: await main._step_berserkers(), 20.0)
		main.remove_meta("qa_berserker_hot")
		main._sync_wheel_stats()
		var now: int = int(main.wheel[f].get("atk", -1))
		var want: int = maxi(0, start - 3)
		_check("Berserker at %d Attack rolls -3 and lands on %d" % [start, want], had == start and now == want, "had %d now %d" % [had, now])
	## And through a real Spin onto him, with his Attack already cut to 2.
	if lib.stage(["golem", "berserker", "golem"], "golem", []):
		var b: int = lib.seat_of("berserker")
		main.wheel[b]["outburst"] = -3
		main._sync_wheel_stats()
		main.set_meta("qa_berserker_hot", false)
		var stuck: String = await lib.spin_onto("berserker")
		main.remove_meta("qa_berserker_hot")
		b = lib.seat_of("berserker")
		_check("a real Spin onto a 2 Attack Berserker leaves him at 0", stuck == "" and b >= 0 and int(main.wheel[b].get("atk", -1)) == 0, "stuck '%s' atk %s" % [stuck, str(main.wheel[b].get("atk", "?")) if b >= 0 else "gone"])
		## The hot roll still adds its full 4.
		main.set_meta("qa_berserker_hot", true)
		await lib.run(func() -> void: await main._step_berserkers(), 20.0)
		main.remove_meta("qa_berserker_hot")
		_check("the hot roll then adds 4", int(main.wheel[b].get("atk", -1)) == 4, "atk %s" % str(main.wheel[b].get("atk", "?")))


## --- 2. Flying Saucer ---

func _check_saucer() -> void:
	if not lib.stage(["golem", "sandbag", "golem", "golem"], "golem", ["flying_saucer"]):
		_check("saucer stage", false)
		return
	main.hp = 5
	main.blk = 0
	main._refresh()
	var fx0: int = int(main._saucer_fx_count)
	var gen0: int = int(main._spin_gen)
	var early := {"blk": 0, "seen_due": false, "sandbag_fled": false}
	main.set_meta("qa_spin_idx", lib.seat_of("sandbag"))
	var done := {"v": false}
	var go := func() -> void:
		await main._use_item(lib.uid_of("flying_saucer"))
		done["v"] = true
	go.call()
	var ok: bool = await _wait_until(func() -> bool:
		if int(main._saucer_blk_due) > 0:
			early["seen_due"] = true
			early["blk"] = maxi(int(early["blk"]), int(main.blk))
		if int(main._sandbag_streak) > 0:
			early["sandbag_fled"] = true
		return done["v"] and int(main._saucer_blk_due) == 0 and str(main.phase) == "fighting" and not lib.busy()
	, 60.0)
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	var spins: int = int(main._spin_gen) - gen0
	counts["saucer_chain_spins"] = spins
	_check("Flying Saucer chain settles in a fight", ok, "phase %s due %s" % [str(main.phase), str(main._saucer_blk_due)])
	_check("Sandbag fled, so the Saucer's Spin chained into another", bool(early["sandbag_fled"]) and spins >= 2, "spins %d" % spins)
	_check("no Block arrived while the chain was still spinning", bool(early["seen_due"]) and int(early["blk"]) == 0, "blk seen %s" % str(early["blk"]))
	_check("the 5 Block arrived once the chain stopped", int(main.blk) == 5, "blk %d" % int(main.blk))
	_check("the Block's arrival was shown exactly once", int(main._saucer_fx_count) - fx0 == 1, "shown %d" % (int(main._saucer_fx_count) - fx0))
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("the arrival plays the saucer-onto-shield animation", _body(src, "_play_saucer_block_fx").find("JUICE_ITEMS.saucer_block_arrive(") >= 0 and FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd").find("static func saucer_block_arrive(") >= 0)


## --- 3. Bookworm ---

func _check_bookworm() -> void:
	if not lib.stage(["golem", "bookworm", "golem"], "golem", ["shield", "dagger", "net"]):
		_check("bookworm stage", false)
		return
	var b: int = lib.seat_of("bookworm")
	var hp0: int = int(main.wheel[b].get("hp", 0))
	var fx0: int = int(main._paper_cut_fx_count)
	var slash0: int = int(main._announce_counts.get("bookworm", 0))
	for id in ["shield", "dagger", "net"]:
		var uid: int = lib.uid_of(id)
		await lib.run(func() -> void: await main._discard_from_hand(uid), 20.0)
		await _wait_until(func() -> bool: return not bool(main._bookworm_paper_cut_busy) and int(main._bookworm_queued_discards) == 0, 15.0)
	await lib.settle(15.0)
	b = lib.seat_of("bookworm")
	_check("three discards cut Bookworm three times", b >= 0 and int(main.wheel[b].get("hp", 0)) == hp0 - 3, "hp %s from %d" % [str(main.wheel[b].get("hp", "?")) if b >= 0 else "gone", hp0])
	_check("each Paper Cut played its light tell", int(main._paper_cut_fx_count) - fx0 == 3, "tells %d" % (int(main._paper_cut_fx_count) - fx0))
	_check("first Paper Cut played the slash portrait", int(main._announce_counts.get("bookworm", 0)) - slash0 == 1, "portraits %d" % (int(main._announce_counts.get("bookworm", 0)) - slash0))
	var body: String = _body(FileAccess.get_file_as_string("res://scripts/main.gd"), "_apply_bookworm_on_discard")
	_check("Paper Cut uses the ray to HP and the downward tick", body.find("_radiate_causal(") >= 0 and body.find("_play_stat_count(") >= 0 and body.find("_frequent_passive_portrait_first(") >= 0)
	_check("the fight is still open after Paper Cuts", str(main.phase) == "fighting", str(main.phase))


## --- 4. Fairweather joins from the deck ---

func _check_fairweather() -> void:
	if not lib.stage(["golem", "wizard", "wizard"], "golem", ["glass_cannon"]):
		_check("fairweather stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append("fairweather")
	main.wheel[main.facing_index]["hp"] = 1
	main._refresh()
	_real_time(true)
	var done := {"v": false}
	var go := func() -> void:
		await main._use_item(lib.uid_of("glass_cannon"))
		done["v"] = true
	go.call()
	## The golem falls, Fairweather leaves the deck and hangs while the item pick is open.
	var hanging: bool = await _wait_until(func() -> bool: return not main._deck_transit.is_empty() and lib.asking() == "item_offer", 40.0, false)
	_check("Fairweather is on its way from the deck while the item pick is open", hanging, "transit %s asking %s deck %s wheel %s" % [str(main._deck_transit), lib.asking(), str(main.delve_deck), str(_wheel_ids())])
	## The player presses Undo with nothing to undo: the pick is cancelled.
	main._undo_invalidate_inflight()
	await _wait_until(func() -> bool: return false, 1.5)
	var on_wheel: int = _wheel_ids().count("fairweather")
	var in_deck: int = 0
	for card in main.delve_deck:
		if str(main._deck_card_id(card)) == "fairweather":
			in_deck += 1
	_check("Fairweather is still in the dungeon after the pick is cancelled", on_wheel + in_deck == 1 and main._deck_transit.is_empty(), "wheel %d deck %d transit %s" % [on_wheel, in_deck, str(main._deck_transit)])
	_real_time(false)
	## The plain path: kill, pick an item, and Fairweather takes the empty seat.
	if not lib.stage(["golem", "wizard", "wizard"], "golem", ["glass_cannon"]):
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append("fairweather")
	main.wheel[main.facing_index]["hp"] = 1
	main._refresh()
	var stuck: String = await lib.act(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), 60.0)
	_check("after a normal kill Fairweather sits on the wheel", _wheel_ids().count("fairweather") == 1 and main.delve_deck.is_empty(), "stuck '%s' wheel %s deck %s" % [stuck, str(_wheel_ids()), str(main.delve_deck)])
	main.in_delve = false


## --- 5. Junkie ---

func _hand_ids() -> Array:
	var out: Array = []
	for it in main.hotbar:
		out.append(str(it.get("card_id", "")))
	return out


func _ids_of_rarity(tier: int, n: int) -> Array:
	var out: Array = []
	for id in main.items_by_id.keys():
		var card: Dictionary = main.items_by_id[id]
		if int(card.get("tier", 0)) != tier or str(card.get("status", "live")) != "live":
			continue
		if str(card.get("ops", {}).get("kind", "")) == "curse" or bool(card.get("curse", false)):
			continue
		out.append(str(id))
		if out.size() >= n:
			break
	return out


func _check_junkie() -> void:
	## Thirteen Uncommon items against a live Junkie: three must go, one prompt after another.
	var unc: Array = _ids_of_rarity(2, 13)
	if not lib.stage(["junkie", "golem"], "junkie", unc):
		_check("junkie stage", false)
		return
	_check("thirteen items in hand to start", main.hotbar.size() == 13, str(main.hotbar.size()))
	var stuck: String = await lib.act(func() -> void: await main._enforce_hand_cap(), 60.0)
	_check("forced discards go on until the hand is 10", main.hotbar.size() == 10, "stuck '%s' hand %d" % [stuck, main.hotbar.size()])
	## Commons cannot be chosen: two Uncommon and ten Common leaves exactly the Commons.
	var hand: Array = _ids_of_rarity(2, 2)
	for i in 10:
		hand.append("shield")
	if not lib.stage(["junkie", "golem"], "junkie", hand):
		return
	stuck = await lib.act(func() -> void: await main._enforce_hand_cap(), 60.0)
	_check("only the two Uncommon items could go, leaving 10", main.hotbar.size() == 10 and _hand_ids().count("shield") == 10, "stuck '%s' hand %s" % [stuck, str(_hand_ids())])
	## A copy that lands a beat after the discard still gets asked about.
	hand = _ids_of_rarity(2, 10)
	hand.append("shield")
	if not lib.stage(["junkie", "golem"], "junkie", hand):
		return
	main._kick_hand_cap_late()
	await _wait_until(func() -> bool: return main.hotbar.size() <= 10 and int(main._hand_cap_depth) == 0, 30.0)
	_check("a late copy over 10 is asked about too", main.hotbar.size() == 10, "hand %d" % main.hotbar.size())
	counts["junkie_hand"] = main.hotbar.size()


## --- 7. Rubber Vest ---

func _check_vest() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	## Golem faced; the Spin after Rubber Vest lands on a Wizard that poison kills on the
	## Spin, so the vest has to wait for the Spin after that.
	if not lib.stage(["golem", "wizard", "golem", "golem"], "golem", ["rubber_vest"]):
		_check("vest stage", false)
		return
	main.hp = 6
	var w: int = lib.seat_of("wizard")
	main.wheel[w]["hp"] = 1
	main.wheel[w]["poison"] = 3
	main.wheel[w]["poisoned"] = true
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "golem":
			main.wheel[i]["hp"] = 9
			main.wheel[i]["hp_max"] = 9
	main._refresh()
	var golem_hp0: int = 0
	for s in main.wheel:
		if str(s.get("card_id", "")) == "golem":
			golem_hp0 += int(s.get("hp", 0))
	var gen0: int = int(main._spin_gen)
	main.set_meta("qa_spin_idx", w)
	var seen := {"badge_while_due": true, "due_frames": 0, "badge_after": false, "wizard_died_while_due": false, "rect": Rect2()}
	var done := {"v": false}
	var go := func() -> void:
		await main._use_item(lib.uid_of("rubber_vest"))
		done["v"] = true
	go.call()
	var ok: bool = await _wait_until(func() -> bool:
		if bool(main._rubber_vest_due):
			seen["due_frames"] = int(seen["due_frames"]) + 1
			if not main.take_arc.has_pending_badge():
				seen["badge_while_due"] = false
			else:
				seen["rect"] = main.take_arc.pending_badge_global_rect()
			if lib.seat_of("wizard") < 0:
				seen["wizard_died_while_due"] = true
		return done["v"] and not bool(main._rubber_vest_due) and str(main.phase) == "fighting" and not lib.busy()
	, 80.0)
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	var golem_hp1: int = 0
	for s in main.wheel:
		if str(s.get("card_id", "")) == "golem":
			golem_hp1 += int(s.get("hp", 0))
	var spins: int = int(main._spin_gen) - gen0
	counts["vest_chain_spins"] = spins
	_check("Rubber Vest settles in a fight", ok, "phase %s due %s wheel %s" % [str(main.phase), str(main._rubber_vest_due), str(_wheel_ids())])
	_check("the Wizard died to poison on the Spin and the vest kept waiting", bool(seen["wizard_died_while_due"]) and spins >= 2, "spins %d wizard gone while due %s" % [spins, str(seen["wizard_died_while_due"])])
	var face: Dictionary = main.wheel[main.facing_index] if main.facing_index >= 0 else {}
	_check("the next monster landed on hit itself for its 3 Attack", str(face.get("card_id", "")) == "golem" and int(face.get("hp_max", 0)) - int(face.get("hp", 0)) == 3, "facing %s hp %s of %s (all golems %d from %d)" % [str(face.get("card_id", "")), str(face.get("hp", "?")), str(face.get("hp_max", "?")), golem_hp1, golem_hp0])
	_check("the Rubber Vest picture was pinned to the Block shield the whole wait", int(seen["due_frames"]) > 0 and bool(seen["badge_while_due"]), "frames %d" % int(seen["due_frames"]))
	_check("the picture is gone once the vest has gone off", not main.take_arc.has_pending_badge())
	var r: Rect2 = seen["rect"]
	_check("the picture sits on the shield's corner at a readable size", r.size.x >= 20.0 and r.size.x <= 40.0, str(r))
	## Undo and a saved fight keep the wait.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("the wait is kept by Undo and resume", src.find('"rubber_vest_due": _rubber_vest_due') >= 0 and src.find('_rubber_vest_due = bool(snap.get("rubber_vest_due", false))') >= 0)


## --- 6 and 8. Phoenix and its Egg ---

func _check_phoenix() -> void:
	if not lib.stage(["phoenix"], "phoenix", ["glass_cannon", "glass_cannon", "glass_cannon", "glass_cannon"]):
		_check("phoenix stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.wheel[main.facing_index]["hp"] = 1
	main._refresh()
	_real_time(true)
	var gen0: int = int(main._spin_gen)
	var cleared0: int = int(main.dungeons_cleared)
	var done := {"v": false}
	var go := func() -> void:
		await main._use_item(lib.uid_of("glass_cannon"))
		done["v"] = true
	go.call()
	var ok: bool = await _wait_until(func() -> bool:
		return done["v"] and str(main.phase) == "fighting" and main.facing_index >= 0 and not lib.busy()
	, 90.0)
	_check("after the last-monster Phoenix falls the fight goes on", ok, "phase %s wheel %s deck %s transit %s" % [str(main.phase), str(_wheel_ids()), str(main.delve_deck), str(main._deck_transit)])
	_check("the Phoenix Egg was drawn onto the wheel and is faced", _wheel_ids() == ["phoenix_egg"] and main.facing_index >= 0 and str(main.wheel[main.facing_index].get("card_id", "")) == "phoenix_egg", str(_wheel_ids()))
	_check("the dungeon did not end", int(main.dungeons_cleared) == cleared0 and bool(main.in_delve) and str(main.phase) != "rest")
	_check("nothing is left hanging between deck and wheel", main._deck_transit.is_empty() and main.delve_deck.is_empty(), "transit %s deck %s" % [str(main._deck_transit), str(main.delve_deck)])
	_check("one Spin onto the Egg, not two", int(main._spin_gen) - gen0 == 1, "spins %d" % (int(main._spin_gen) - gen0))
	counts["phoenix_egg_spins"] = int(main._spin_gen) - gen0
	if not ok:
		_real_time(false)
		main.in_delve = false
		return
	## Now beat the Egg: one slash portrait, then it hatches.
	var slash0: int = int(main._announce_counts.get("phoenix_egg", 0))
	done["v"] = false
	var go2 := func() -> void:
		await main._use_item(lib.uid_of("glass_cannon"))
		done["v"] = true
	go2.call()
	ok = await _wait_until(func() -> bool:
		return done["v"] and str(main.phase) == "fighting" and main.facing_index >= 0 and not lib.busy()
	, 90.0)
	var portraits: int = int(main._announce_counts.get("phoenix_egg", 0)) - slash0
	counts["egg_portraits"] = portraits
	_check("the beaten Egg hatched into a Phoenix", ok and _wheel_ids() == ["phoenix"], "phase %s wheel %s" % [str(main.phase), str(_wheel_ids())])
	_check("the Egg's slash portrait played once", portraits == 1, "portraits %d" % portraits)
	_real_time(false)
	main.in_delve = false


## --- 9. Postcard ---

func _check_postcard() -> void:
	main.in_tutorial = false
	main._outing_begin()
	if not _check("an outing is open", bool(main._outing_open())):
		return
	## Dungeon one: Phoenix is dealt as the Boss and beaten twice (through its Egg).
	if not lib.stage(["phoenix"], "phoenix", ["glass_cannon", "glass_cannon", "glass_cannon", "glass_cannon", "glass_cannon"]):
		_check("postcard stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main._outing_seed_dungeon()
	_check("Phoenix is noted as this dungeon's dealt Boss", (main._outing.get("seeded_bosses", []) as Array) == ["phoenix"], str(main._outing.get("seeded_bosses", [])))
	var beaten := 0
	for step in 6:
		var f: int = main.facing_index
		if f < 0 or str(main.phase) != "fighting":
			break
		var id: String = str(main.wheel[f].get("card_id", ""))
		if id == "golem" or lib.uid_of("glass_cannon") < 0:
			break
		main.wheel[f]["hp"] = 1
		var before: int = int(main.mobs_defeated)
		await lib.act(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), 90.0)
		await _wait_until(func() -> bool: return str(main.phase) == "fighting" and main.facing_index >= 0 and not lib.busy(), 30.0)
		if id == "phoenix" and int(main.mobs_defeated) > before:
			beaten += 1
		if beaten >= 2:
			break
	counts["phoenix_beaten"] = beaten
	_check("Phoenix was beaten twice in one dungeon", beaten >= 2, "beaten %d wheel %s deck %s" % [beaten, str(_wheel_ids()), str(main.delve_deck)])
	_check("the postcard lists Phoenix once", (main._outing["bosses"] as Array) == ["Phoenix"], str(main._outing["bosses"]))
	main._outing_note_clear()
	_check("clearing the dungeon does not list it again", (main._outing["bosses"] as Array) == ["Phoenix"], str(main._outing["bosses"]))
	## Dungeon two: Dragon is dealt, Polymorph turns it into a Golem, the Golem is beaten.
	if not lib.stage(["dragon", "golem", "golem"], "dragon", ["polymorph", "glass_cannon"]):
		_check("postcard stage two", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main._outing_seed_dungeon()
	await lib.act(func() -> void: await main._use_item(lib.uid_of("polymorph")), 60.0)
	var f2: int = main.facing_index
	_check("Polymorph turned the Dragon into a Golem", f2 >= 0 and str(main.wheel[f2].get("card_id", "")) == "golem" and str(main.wheel[f2].get("seeded_as", "")) == "dragon", "facing %s" % (str(main.wheel[f2].get("card_id", "")) if f2 >= 0 else "none"))
	if f2 >= 0:
		main.wheel[f2]["hp"] = 1
		await lib.act(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), 90.0)
	_check("beating that Golem credits the Dragon, once", (main._outing["bosses"] as Array) == ["Phoenix", "Dragon"], str(main._outing["bosses"]))
	## A Golem made into a copy of a Boss is not a dealt Boss.
	main._outing_note_beaten({"kind": "monster", "card_id": "dragon", "name": "Dragon", "seeded_as": "golem", "tier": 3})
	main._outing_note_beaten({"kind": "monster", "card_id": "phoenix_egg", "name": "Phoenix Egg", "tier": 3})
	_check("a copy of a Boss and an Egg add nothing", (main._outing["bosses"] as Array) == ["Phoenix", "Dragon"], str(main._outing["bosses"]))
	main._outing_note_clear()
	_check("the cleared dungeon still lists each Boss once", (main._outing["bosses"] as Array) == ["Phoenix", "Dragon"], str(main._outing["bosses"]))
	## Dungeon three: a dealt Boss that left without a kill still counts once it is cleared.
	main._outing["seeded_bosses"] = ["vampire"]
	main._outing["boss_credit"] = []
	main._outing_note_clear()
	_check("a cleared dungeon credits its dealt Boss", (main._outing["bosses"] as Array) == ["Phoenix", "Dragon", "Vampire"], str(main._outing["bosses"]))
	var rec: Dictionary = RUN_RECORD.build({"outcome": "home", "bosses": main._outing["bosses"]})
	_check("the journal record carries three Bosses, no doubles", (rec["bosses"] as Array) == ["Phoenix", "Dragon", "Vampire"] and RUN_RECORD.best_value(rec, "bosses") == 3, str(rec["bosses"]))
	_check("the rest room's trophy list has no doubles", (main._outing.get("defeated_boss_ids", []) as Array) == ["phoenix", "dragon", "vampire"], str(main._outing.get("defeated_boss_ids", [])))
	main._outing["open"] = false
	main._outing = {}
	main.in_delve = false


## --- 10. One ending per kill ---

func _check_double_spin() -> void:
	## A real kill by an item (the item is then discarded, which used to start a second
	## ending of the same fight): exactly one Spin follows.
	if not lib.stage(["golem", "wizard", "golem"], "golem", ["glass_cannon"]):
		_check("double spin stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.hp = 6
	main.wheel[main.facing_index]["hp"] = 1
	main._refresh()
	_real_time(true)
	var gen0: int = int(main._spin_gen)
	var beaten0: int = int(main.mobs_defeated)
	var done := {"v": false}
	var go := func() -> void:
		await main._use_item(lib.uid_of("glass_cannon"))
		done["v"] = true
	go.call()
	var ok: bool = await _wait_until(func() -> bool:
		return done["v"] and str(main.phase) == "fighting" and main.facing_index >= 0 and not lib.busy()
	, 90.0)
	## Give a stray second Spin time to show itself.
	await _wait_until(func() -> bool: return false, 2.0)
	_check("the kill ends in the next fight", ok and str(main.phase) == "fighting", str(main.phase))
	_check("a kill is followed by exactly one Spin", int(main._spin_gen) - gen0 == 1, "spins %d" % (int(main._spin_gen) - gen0))
	_check("the monster is counted beaten once", int(main.mobs_defeated) - beaten0 == 1, "beaten %d" % (int(main.mobs_defeated) - beaten0))
	counts["kill_spins"] = int(main._spin_gen) - gen0
	_real_time(false)
	## Two callers notice the same corpse at once: still one ending, one Spin.
	if not lib.stage(["golem", "wizard", "golem"], "golem", []):
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.hp = 6
	main.wheel[main.facing_index]["hp"] = 0
	gen0 = int(main._spin_gen)
	beaten0 = int(main.mobs_defeated)
	var dupes0: int = int(main._fight_end_dupes)
	var ends := {"n": 0}
	## The two that really met: the killing item's own check, and the sweep for the dead.
	var a := func() -> void:
		await main._slay_dead_after_watch()
		ends["n"] = int(ends["n"]) + 1
	var b := func() -> void:
		await main._run_dead_sweep()
		ends["n"] = int(ends["n"]) + 1
	a.call()
	b.call()
	await _wait_until(func() -> bool: return int(ends["n"]) >= 2 and str(main.phase) == "fighting" and not lib.busy(), 60.0)
	await _wait_until(func() -> bool: return false, 1.0)
	_check("two endings of one fight make one Spin", int(main._spin_gen) - gen0 == 1, "spins %d" % (int(main._spin_gen) - gen0))
	_check("and one monster beaten", int(main.mobs_defeated) - beaten0 == 1 and _wheel_ids().size() == 2, "beaten %d wheel %s" % [int(main.mobs_defeated) - beaten0, str(_wheel_ids())])
	counts["endings_turned_away"] = int(main._fight_end_dupes) - dupes0
	main.in_delve = false


## --- 11. Rank bags ---

var _model: Dictionary = {}
var _reshuffles: Dictionary = {}
var _dealt_total: int = 0


func _rank_in(rows: Array, id: String) -> int:
	for r in rows:
		if str(r.get("id", "")) == id:
			return maxi(1, int(r.get("tier", 1)))
	return 0


func _universe(rows: Array, rank: int) -> Array:
	var out: Array = []
	for r in rows:
		if maxi(1, int(r.get("tier", 1))) == rank and not out.has(str(r.get("id", ""))):
			out.append(str(r.get("id", "")))
	return out


## The player's own tally: who has been dealt since each rank last ran out. A monster may
## only come again once every monster of its rank has been dealt.
func _tally(rows: Array, deal: Array, label: String, held: Array = []) -> bool:
	var ok := true
	for rank in [1, 2, 3]:
		var uni: Array = _universe(rows, rank)
		var mine: Array = []
		for raw in deal:
			var id := str(raw)
			if _rank_in(rows, id) != rank:
				continue
			if mine.has(id) and uni.size() > mine.size():
				ok = false
				fails.append("%s: %s dealt twice in one dungeon" % [label, id])
			mine.append(id)
		var had: Dictionary = _model.get(rank, {})
		var again: Array = []
		var fresh: Array = []
		for id in mine:
			if had.has(id):
				again.append(id)
			else:
				fresh.append(id)
		_dealt_total += mine.size()
		if again.is_empty():
			for id in mine:
				had[id] = true
			_model[rank] = had
			continue
		var left: Array = []
		for u in uni:
			if not had.has(u) and not fresh.has(u):
				left.append(u)
		if not left.is_empty():
			ok = false
			fails.append("%s: rank %d %s came again with %s never dealt" % [label, rank, str(again), str(left)])
		_reshuffles[rank] = int(_reshuffles.get(rank, 0)) + 1
		## The bag starts over; whoever this dungeon already holds stays out of it.
		var next: Dictionary = {}
		for id in mine:
			next[id] = true
		for raw_h in held:
			if _rank_in(rows, str(raw_h)) == rank:
				next[str(raw_h)] = true
		_model[rank] = next
	return ok


func _seen_now() -> Dictionary:
	return (SHELL.mill_seen_monsters_of(main._campaign.state) as Dictionary).duplicate(true)


func _same_bag(a: Dictionary, b: Dictionary) -> bool:
	for k in ["1", "2", "3"]:
		var x: Array = (a.get(k, []) as Array).duplicate()
		var y: Array = (b.get(k, []) as Array).duplicate()
		x.sort()
		y.sort()
		if x != y:
			return false
	return true


func _sim(label: String, endless: bool, dungeons: int, reveal_at: int) -> void:
	var C = main._campaign
	main._campaign_on = true
	main.in_tutorial = false
	main.in_delve = true
	main.wheel.clear()
	main.delve_deck.clear()
	main.hotbar.clear()
	SHELL.begin_run(C.state, 0, false, endless)
	main._campaign_seed_next_run_if_needed(true)
	_model = {}
	_reshuffles = {}
	var bad := 0
	var preview: Array = []
	var preview_bag: Dictionary = {}
	var previews_ok := 0
	var resumes_ok := 0
	var played := 0
	var refills := 0
	var newcomers: Array = []
	var newcomers_met: Array = []
	for d in dungeons:
		var biome: String = SHELL.current_biome_id(C.rules, C.state)
		var rows: Array = SHELL.rows_for_biome(C.rules, C.state, main._campaign_rows(false), biome)
		main._campaign_arm_delve()
		var deal: Array = (main._campaign_queue as Array).duplicate()
		played += 1
		if not preview.is_empty():
			if deal == preview and _same_bag(_seen_now(), preview_bag):
				previews_ok += 1
			else:
				bad += 1
				fails.append("%s dungeon %d: dealt %s but the rest room showed %s (bag changed: %s)" % [label, d + 1, str(deal), str(preview), str(not _same_bag(_seen_now(), preview_bag))])
		if OS.get_environment("W3B2_VERBOSE") != "":
			print("  %s %d %s deal=%s bags=%s sizes=%d/%d/%d" % [label, d + 1, biome, str(deal), str(_seen_now()), _universe(rows, 1).size(), _universe(rows, 2).size(), _universe(rows, 3).size()])
		for id in deal:
			if newcomers.has(str(id)) and not newcomers_met.has(str(id)):
				newcomers_met.append(str(id))
		if d == 0:
			counts[label + "_pool"] = "%d/%d/%d" % [_universe(rows, 1).size(), _universe(rows, 2).size(), _universe(rows, 3).size()]
		if not _tally(rows, deal, "%s dungeon %d" % [label, d + 1]):
			bad += 1
		## A seat the deal left empty is filled mid-dungeon by one more draw from the bags.
		if d % 3 == 1:
			main.wheel.clear()
			main.delve_deck = deal.duplicate()
			var extra: String = str(main._delve_take_monster())
			main.delve_deck.clear()
			if extra != "":
				refills += 1
				if deal.has(extra) and _universe(rows, _rank_in(rows, extra)).size() > deal.size():
					bad += 1
					fails.append("%s dungeon %d refill: %s is already in this dungeon" % [label, d + 1, extra])
				if not _tally(rows, [extra], "%s dungeon %d refill" % [label, d + 1], deal):
					bad += 1
		if d == dungeons - 1 or not main._campaign_can_push():
			break
		## The rest room: the next dungeon is dealt now.
		var before_preview: Dictionary = _seen_now()
		main._campaign_deal_ahead()
		var first: Array = SHELL.ahead_left(SHELL.ahead_ready(C.state))
		## Thrown away unused, its draws go back; dealt again it may differ, and costs nothing extra.
		if d % 4 == 2:
			SHELL.ahead_drop(C.state)
			if not _same_bag(_seen_now(), before_preview):
				bad += 1
				fails.append("%s dungeon %d: a preview thrown away kept its draws" % [label, d + 1])
			main._campaign_deal_ahead()
		preview = SHELL.ahead_left(SHELL.ahead_ready(C.state))
		preview_bag = _seen_now()
		## Grandpa's Will turns over three notches in this rest room: new monsters open.
		if d == reveal_at:
			var will: Dictionary = C.state.get("will", {})
			var plan: Array = main._will_plan()
			var k: int = int(will.get("notches", 0))
			if k + 2 < plan.size():
				will["points"] = int(plan[k + 2]["at"])
			for notch in WILL.reveal_due(will, plan):
				WILL.open_notch(will, notch)
			will["shown"] = will["notches"]
			C.state["will"] = will
			for id in will.get("fresh", []):
				if main.monsters_by_id.has(str(id)):
					newcomers.append(str(id))
			counts[label + "_new_monsters"] = newcomers.size()
		## Looking again, or the Will turning a notch, never deals again.
		main._campaign_deal_ahead()
		main._campaign_deal_ahead(true)
		var again: Array = SHELL.ahead_left(SHELL.ahead_ready(C.state))
		if d != reveal_at and (again != preview or not _same_bag(_seen_now(), preview_bag)):
			bad += 1
			fails.append("%s dungeon %d: looking again changed the next dungeon" % [label, d + 1])
		preview = again
		preview_bag = _seen_now()
		if OS.get_environment("W3B2_VERBOSE") != "":
			print("    rest %d first=%s final=%s bag=%s seated=%s fresh=%s" % [d + 1, str(first), str(preview), str(preview_bag.get("1", [])), str(C.state["run"].get("will_dealt", [])), str(C.state.get("will", {}).get("fresh", []))])
		if first.is_empty() or preview.is_empty():
			bad += 1
			fails.append("%s dungeon %d: the rest room dealt nothing" % [label, d + 1])
		## The Bosses named over the portal are the Bosses dealt.
		var a: Dictionary = SHELL.ahead_ready(C.state)
		var named: Array = SHELL.ahead_left(a, "telegraph")
		var next_rows: Array = main._campaign_rows(false)
		var bosses: Array = []
		for id in preview:
			if int((main.monsters_by_id.get(str(id), {}) as Dictionary).get("tier", 0)) == 3:
				bosses.append(str(id))
		named.sort()
		bosses.sort()
		if named != bosses:
			bad += 1
			fails.append("%s dungeon %d: portal names %s, dealt Bosses %s" % [label, d + 1, str(named), str(bosses)])
		## Save, and read the save back: the bags and the waiting deal are in it.
		C.write()
		var disk: Dictionary = SHELL.read_json(SHELL.SAVE_PATH)
		var disk_run: Dictionary = disk.get("run", {})
		var disk_ahead: Array = SHELL.ahead_left(disk_run.get("ahead", {}))
		if _same_bag(disk_run.get("mill_seen_monsters", {}), preview_bag) and disk_ahead == preview:
			resumes_ok += 1
		else:
			bad += 1
			fails.append("%s dungeon %d: the save lost the bags or the waiting deal" % [label, d + 1])
		if d % 5 == 3:
			## Resume from that save.
			C._copy_state(disk)
			SHELL.normalize_with_rules(C.rules, C.state)
			if not _same_bag(_seen_now(), preview_bag) or SHELL.ahead_left(SHELL.ahead_ready(C.state)) != preview:
				bad += 1
				fails.append("%s dungeon %d: resuming reset the bags" % [label, d + 1])
		SHELL.push_deeper(C.rules, C.state)
	counts[label + "_dungeons"] = played
	counts[label + "_refills"] = refills
	counts[label + "_reshuffles"] = "%d/%d/%d" % [int(_reshuffles.get(1, 0)), int(_reshuffles.get(2, 0)), int(_reshuffles.get(3, 0))]
	_check("%s: %d dungeons, nobody dealt twice before their rank ran out" % [label, played], bad == 0, "%d problems" % bad)
	if reveal_at >= 0:
		_check("%s: the %d monsters the Will opened mid-outing were each dealt" % [label, newcomers.size()], not newcomers.is_empty() and newcomers_met.size() == newcomers.size(), "met %s of %s" % [str(newcomers_met), str(newcomers)])
	_check("%s: every rest-room preview was exactly what was dealt" % label, previews_ok == played - 1 and played > 1, "%d of %d" % [previews_ok, played - 1])
	_check("%s: the save always held the bags and the waiting deal" % label, resumes_ok == played - 1, "%d of %d" % [resumes_ok, played - 1])
	SHELL.end_run(C.state)
	main._campaign_queue = []
	main._campaign_on = false
	main.in_delve = false


func _check_bags() -> void:
	var C = main._campaign
	if not _check("the campaign is loaded", C != null):
		return
	## Everything below rewrites the (sandboxed) save. Put it back afterwards, so the
	## tests that run after this one start from the same save they always do.
	var keep: Dictionary = (C.state as Dictionary).duplicate(true)
	main.rng.seed = 20261226
	## As a new player has it: only the opening set, in Endless so the rooms never run out.
	SHELL.debug_mark_map_fully_open(C.rules, C.state)
	C.state["will"] = WILL.blank()
	await _sim("starter", true, 24, 6)
	var small := [int(_reshuffles.get(1, 0)), int(_reshuffles.get(2, 0)), int(_reshuffles.get(3, 0))]
	_check("the small opening set ran out and reshuffled in every rank", small[0] > 0 and small[1] > 0 and small[2] > 0, str(small))
	## Everything unlocked: the five areas in order, then deep into Endless.
	C.state["will"] = WILL.jump(main._will_plan(), "")
	SHELL.debug_unlock_all_pools(C.rules, C.state, main._campaign_item_entries())
	main.rng.seed = 777
	await _sim("adventure", false, 5, -1)
	main.rng.seed = 4242
	await _sim("endless", true, 60, -1)
	var big := [int(_reshuffles.get(1, 0)), int(_reshuffles.get(2, 0)), int(_reshuffles.get(3, 0))]
	_check("deep in Endless every rank ran out and reshuffled", big[0] > 0 and big[1] > 0 and big[2] > 0, str(big))
	counts["monsters_dealt"] = _dealt_total
	## A new outing starts with full bags.
	SHELL.begin_run(C.state, 0, false, true)
	var fresh: Dictionary = SHELL.mill_seen_monsters_of(C.state)
	_check("a new outing starts with full bags", (fresh.get("1", []) as Array).is_empty() and (fresh.get("2", []) as Array).is_empty() and (fresh.get("3", []) as Array).is_empty())
	SHELL.end_run(C.state)
	(C.state as Dictionary).clear()
	for k in keep:
		C.state[k] = keep[k]
	C.write()
