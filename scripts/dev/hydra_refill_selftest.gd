extends SceneTree
## Hungry Heads: neighbor Defeat refills the seat from the dungeon deck; Bodyguard
## intercept counts as a Hydra Defeat (+1 head) and that seat refills; empty deck
## collapses the same way as a player kill.
##
## Run: godot --headless --path . --script res://scripts/dev/hydra_refill_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "HYDRA_REFILL_OK"
const FAIL_MARK := "HYDRA_REFILL_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_neighbor_kill_refills()
	await _case_bodyguard_credit_and_refill()
	await _case_empty_deck_collapses()
	_finish()


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for i in 30:
		await process_frame
	paused = false


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(
		bad,
		"lethal_atk_seat_uid",
		src.find("var _lethal_atk_seat_uid: int = -1") >= 0
		and src.find("_lethal_atk_seat_uid = int(m.get(\"seat_uid\", -1))") >= 0
	) or bad
	bad = _check(
		bad,
		"hydra_bite_defeated_helper",
		src.find("func _hydra_bite_defeated(") >= 0
		and src.find("_hydra_bite_defeated(dest_uid, dest_id, dest_fled, dest_hp_before, snap)") >= 0
	) or bad
	bad = _check(
		bad,
		"hit_tree_leave_flushes_mid_spin",
		_hit_tree_leave_no_spin_gate(src)
	) or bad
	bad = _check(
		bad,
		"hydra_head_before_seat_fill",
		_hydra_head_granted_before_slay(src)
	) or bad
	return bad


func _hydra_head_granted_before_slay(src: String) -> bool:
	var i: int = src.find("func _apply_hydra_on_spin")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 4000)
	var grant: int = body.find("_hydra_gain_from_defeat")
	var slay: int = body.find("await _slay_dead_after_watch()")
	return grant >= 0 and slay >= 0 and grant < slay


func _hit_tree_leave_no_spin_gate(src: String) -> bool:
	var i: int = src.find("func _hit_tree_leave")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 900)
	return body.find("await _flush_midfight_holes(true, true)") >= 0 and body.find("not _spin_inflight") < 0


func _stage_delve_fight(monsters: Array, face_id: String, deck: Array) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, ["shield"], false))
	if not str(staged).begins_with("ok"):
		return staged
	main.in_delve = true
	main.delve_deck.clear()
	for id in deck:
		main.delve_deck.append(str(id))
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = true
	main._move_busy = false
	main._walker_busy = true
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._lethal_atk_seat_uid = -1
	if main.logic_qa != null:
		main.logic_qa.busy = true
	## Pin Hungry Heads aim: only one living Neighbor so rng cannot miss.
	main.rng.seed = 1
	main._refresh()
	return staged


func _case_neighbor_kill_refills() -> void:
	var label := "neighbor_kill_refills"
	## Face Goblin. Seat order: Goblin, Bandit(0 HP), Hydra, Skeleton(1 HP).
	## Hydra's only living Neighbor is Skeleton; deck top = lich.
	var staged: String = _stage_delve_fight(
		["goblin", "bandit", "hydra", "skeleton"],
		"goblin",
		["lich", "ogre"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var hydra_i: int = _index_of("hydra")
	var skel_i: int = _index_of("skeleton")
	var bandit_i: int = _index_of("bandit")
	if hydra_i < 0 or skel_i < 0 or bandit_i < 0:
		_fail(label, "missing hydra/skeleton/bandit seats")
		return
	## Spacer so Hydra's only monster Neighbor is Skeleton (no 0-HP corpse to sweep).
	_make_spacer(bandit_i)
	main.wheel[skel_i]["hp"] = 1
	main.wheel[skel_i]["atk"] = 0
	main.wheel[hydra_i]["atk"] = 3
	main.wheel[hydra_i]["hydra_heads"] = 0
	main._sync_wheel_stats()
	Engine.time_scale = 8.0
	var before_deck: int = main.delve_deck.size()
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_hydra_on_spin()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 45.0):
		_fail(label, "hydra bite still running after 45s")
		return
	if _has_delve_hole():
		_fail(label, "empty delve hole left after Hungry Heads kill")
		return
	if _index_of("skeleton") >= 0:
		_fail(label, "skeleton still on wheel")
		return
	if _index_of("lich") < 0:
		_fail(label, "lich did not seat from deck top")
		return
	if main.delve_deck.size() != before_deck - 1:
		_fail(label, "deck size %s want %s" % [main.delve_deck.size(), before_deck - 1])
		return
	var h2: int = _index_of("hydra")
	if h2 < 0 or int(main.wheel[h2].get("hydra_heads", 0)) < 1:
		_fail(label, "hydra did not gain a head after Defeat")
		return
	if int(main.wheel[h2].get("hydra_hp_bonus", 0)) < 2:
		_fail(label, "hydra did not gain 2 HP after Defeat")
		return
	_pass(label)


func _case_bodyguard_credit_and_refill() -> void:
	var label := "bodyguard_credit_refill"
	## Goblin (face), Bandit(0), Hydra, Skeleton (aim), Bodyguard (redirect).
	## Hungry Heads' only living Neighbor is Skeleton; Bodyguard takes the hit.
	var staged: String = _stage_delve_fight(
		["goblin", "bandit", "hydra", "skeleton", "bodyguard"],
		"goblin",
		["lich"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var hydra_i: int = _index_of("hydra")
	var skel_i: int = _index_of("skeleton")
	var bg_i: int = _index_of("bodyguard")
	var bandit_i: int = _index_of("bandit")
	if hydra_i < 0 or skel_i < 0 or bg_i < 0 or bandit_i < 0:
		_fail(label, "missing seats")
		return
	_make_spacer(bandit_i)
	main.wheel[skel_i]["hp"] = 5
	main.wheel[skel_i]["atk"] = 0
	main.wheel[bg_i]["hp"] = 1
	main.wheel[bg_i]["atk"] = 0
	main.wheel[hydra_i]["atk"] = 3
	main.wheel[hydra_i]["hydra_heads"] = 0
	main._sync_wheel_stats()
	Engine.time_scale = 8.0
	var heads_before: int = int(main.wheel[hydra_i].get("hydra_heads", 0))
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_hydra_on_spin()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 45.0):
		_fail(label, "bodyguard bite still running after 45s")
		return
	if _index_of("bodyguard") >= 0:
		_fail(label, "bodyguard still on wheel after intercept Defeat")
		return
	if _index_of("skeleton") < 0:
		_fail(label, "aimed skeleton should still be alive")
		return
	var h2: int = _index_of("hydra")
	if h2 < 0:
		_fail(label, "hydra missing after bite")
		return
	var heads_after: int = int(main.wheel[h2].get("hydra_heads", 0))
	if heads_after != heads_before + 1:
		_fail(label, "heads %s want %s (Bodyguard Defeat credit)" % [heads_after, heads_before + 1])
		return
	if _has_delve_hole():
		_fail(label, "Bodyguard seat left as empty delve hole")
		return
	if _index_of("lich") < 0:
		_fail(label, "Bodyguard seat did not refill from deck")
		return
	_pass(label)


func _case_empty_deck_collapses() -> void:
	var label := "empty_deck_collapses"
	var staged: String = _stage_delve_fight(
		["goblin", "bandit", "hydra", "skeleton"],
		"goblin",
		[]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var hydra_i: int = _index_of("hydra")
	var skel_i: int = _index_of("skeleton")
	var bandit_i: int = _index_of("bandit")
	if hydra_i < 0 or skel_i < 0 or bandit_i < 0:
		_fail(label, "missing seats")
		return
	_make_spacer(bandit_i)
	main.wheel[skel_i]["hp"] = 1
	main.wheel[hydra_i]["atk"] = 3
	main.wheel[hydra_i]["hydra_heads"] = 0
	main.delve_deck.clear()
	var seats_before: int = main.wheel.size()
	Engine.time_scale = 8.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_hydra_on_spin()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 45.0):
		_fail(label, "empty-deck bite still running after 45s")
		return
	if _has_delve_hole():
		_fail(label, "empty deck left a delve hole instead of collapsing")
		return
	if _index_of("skeleton") >= 0:
		_fail(label, "skeleton still on wheel after empty-deck collapse")
		return
	if main.wheel.size() >= seats_before:
		_fail(label, "wheel did not shrink after empty-deck collapse size=%s" % main.wheel.size())
		return
	_pass(label)


func _await_done(done: Dictionary, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < sec:
		await process_frame
	return bool(done["v"])


func _index_of(card_id: String) -> int:
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _make_spacer(index: int) -> void:
	if index < 0 or index >= main.wheel.size():
		return
	var slot: String = str(main.wheel[index].get("slot", str(index)))
	main.wheel[index] = {"kind": "empty", "slot": slot}


func _has_delve_hole() -> bool:
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool(s.get("delve_hole", false)):
			return true
	return false


func _check(failed_so_far: bool, name: String, ok: bool) -> bool:
	if ok:
		print("PASS ", name)
		return failed_so_far
	print("FAIL ", name)
	return true


func _pass(label: String) -> void:
	print("PASS ", label)


func _fail(label: String, detail: String) -> void:
	failed = true
	push_error("%s: %s" % [label, detail])
	print("FAIL ", label, " — ", detail)


func _finish() -> void:
	Engine.time_scale = 1.0
	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
