extends SceneTree
## Two monsters die in one item resolve (face kill + Ohhhhhgr God of Empathy).
## Each defeat must place from the dungeon deck before the next auto-Spin.
##
## Run: godot --headless --path . --script res://scripts/dev/double_defeat_refill_selftest.gd
## Expect: DOUBLE_DEFEAT_REFILL_OK

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "DOUBLE_DEFEAT_REFILL_OK"
const FAIL_MARK := "DOUBLE_DEFEAT_REFILL_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_empathy_plus_face_refills()
	await _case_empty_deck_collapses_both()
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


func _finish() -> void:
	Engine.time_scale = 1.0
	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return bad
	print("  FAIL ", name)
	return true


func _fail(label: String, why: String) -> void:
	print("FAIL %s — %s" % [label, why])
	failed = true


func _pass(label: String) -> void:
	print("  ok  ", label)


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(
		bad,
		"kill_neighbor_skips_nested_face_when_deferred",
		_kill_neighbor_defers_face(src)
	) or bad
	bad = _check(
		bad,
		"auto_spin_resolves_holes_first",
		src.find("auto-spin wait holes first") >= 0
		and src.find("if in_delve and _has_delve_holes():") >= 0
	) or bad
	bad = _check(
		bad,
		"begin_slay_clears_held_arm",
		_begin_slay_clears_held(src)
	) or bad
	bad = _check(
		bad,
		"spin_clears_held_uid",
		src.find("_on_spin_held_slay = false") >= 0
		and src.find("_on_spin_held_slay_uid = -1") >= 0
	) or bad
	return bad


func _kill_neighbor_defers_face(src: String) -> bool:
	var i: int = src.find("func _kill_neighbor(")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 3500)
	return body.find("var defer_holes: bool = phase == \"fighting\" and _should_defer_hole_fill()") >= 0 \
		and body.find("if defer_holes:") >= 0 \
		and body.find("return") >= 0


func _begin_slay_clears_held(src: String) -> bool:
	var i: int = src.find("func _begin_slay(")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 2500)
	return body.find("_on_spin_held_slay = false") >= 0 \
		and body.find("_on_spin_held_slay_uid = -1") >= 0


func _index_of(id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _log_kind_count(kind: String) -> int:
	var n := 0
	if main.session_log == null or not main.session_log.has_method("dump"):
		return 0
	for ev in main.session_log.dump():
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		if str(ev.get("kind", "")) == kind:
			n += 1
	return n


func _stage_double(deck: Array) -> String:
	var staged: String = str(main.qa_staging_fight(
		["hornet_swarm", "ohhhhhgr", "scorpion", "sandbag"],
		"scorpion",
		["throwing_knife", "shield"],
		false
	))
	if not str(staged).begins_with("ok"):
		return staged
	main.in_tutorial = false
	main.in_delve = true
	main.delve_deck.clear()
	for id in deck:
		main.delve_deck.append(str(id))
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._slay_busy = false
	main._on_spin_held_slay = false
	main._on_spin_held_slay_uid = -1
	main._auto_spin_lock = false
	main._auto_spin_again = false
	main._flushing_holes = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
	main._sync_wheel_stats()
	var face: int = main.facing_index
	var oh: int = _index_of("ohhhhhgr")
	if face < 0 or oh < 0:
		return "missing seats"
	main.wheel[face]["hp"] = 1
	main.wheel[face]["hp_max"] = 1
	main.wheel[face]["hp_locked"] = true
	main.wheel[face]["spin_locked"] = true
	main.wheel[oh]["hp"] = 1
	main.wheel[oh]["hp_max"] = 22
	main.wheel[oh]["hp_locked"] = true
	main.wheel[oh]["silenced"] = false
	for id2 in ["hornet_swarm", "sandbag"]:
		var si: int = _index_of(id2)
		if si >= 0:
			main.wheel[si]["hp"] = maxi(2, int(main.wheel[si].get("hp", 2)))
			main.wheel[si]["hp_locked"] = true
			main.wheel[si]["spin_locked"] = false
	main.last_mob_hp = 1
	main.last_mob_atk = maxi(0, int(main.wheel[face].get("atk", 0)))
	main.mobs_defeated = 6
	main._refresh()
	return "ok"


func _run_double_resolve() -> bool:
	var face: int = main.facing_index
	var done := {"v": false}
	var wrap := func() -> void:
		main._item_resolve_depth += 1
		main._arm_item_hold()
		await main._deal_atk_at(face, 3)
		main._sync_wheel_stats()
		await main._slay_dead_after_watch()
		await main._end_item_resolve()
		var knife: Dictionary = {}
		for it in main.hotbar:
			if str(it.get("card_id", "")) == "throwing_knife":
				knife = it
				break
		if not knife.is_empty():
			knife["spent"] = true
			knife["keep_after"] = true
			main._after_item_use_armed = true
			await main._after_item_resolved(knife)
		await main._unlock_if_fighting(true)
		for _j in 180:
			await process_frame
		done["v"] = true
	wrap.call()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while not done["v"] and (Time.get_ticks_msec() / 1000.0) - t0 < 60.0:
		await process_frame
	return done["v"]


func _case_empathy_plus_face_refills() -> void:
	var label := "empathy_plus_face_refills"
	Engine.time_scale = 12.0
	var staged: String = _stage_double(["goblin", "wizard", "golem", "bandit"])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var wheel_before: int = main.wheel.size()
	var defeated_before: int = main.mobs_defeated
	var place_before: int = _log_kind_count("on_place")
	var remove_before: int = _log_kind_count("on_remove_slice")
	if not await _run_double_resolve():
		_fail(label, "timed out")
		return
	var defeated_gain: int = main.mobs_defeated - defeated_before
	var place_gain: int = _log_kind_count("on_place") - place_before
	var remove_gain: int = _log_kind_count("on_remove_slice") - remove_before
	var holes := 0
	for s in main.wheel:
		if typeof(s) == TYPE_DICTIONARY and bool(s.get("delve_hole", false)):
			holes += 1
	if defeated_gain != 2:
		_fail(label, "defeats want 2 got %s" % defeated_gain)
	else:
		_pass("two_defeats")
	if remove_gain != 2:
		_fail(label, "removes want 2 got %s" % remove_gain)
	else:
		_pass("two_removes")
	if place_gain != 2:
		_fail(label, "places want 2 got %s" % place_gain)
	else:
		_pass("two_places")
	if place_gain != defeated_gain:
		_fail(label, "place count %s != defeat count %s" % [place_gain, defeated_gain])
	else:
		_pass("place_equals_defeat")
	if main.wheel.size() != wheel_before:
		_fail(label, "wheel size %s want %s" % [main.wheel.size(), wheel_before])
	else:
		_pass("wheel_size_stable")
	if holes != 0:
		_fail(label, "leftover holes %s" % holes)
	else:
		_pass("no_pending_holes")
	if bool(main._on_spin_held_slay) or int(main._on_spin_held_slay_uid) >= 0:
		_fail(label, "stale held_slay flag=%s uid=%s" % [main._on_spin_held_slay, main._on_spin_held_slay_uid])
	else:
		_pass("held_slay_cleared")


func _case_empty_deck_collapses_both() -> void:
	var label := "empty_deck_collapses_both"
	Engine.time_scale = 12.0
	var staged: String = _stage_double([])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var defeated_before: int = main.mobs_defeated
	if not await _run_double_resolve():
		_fail(label, "timed out")
		return
	var defeated_gain: int = main.mobs_defeated - defeated_before
	if defeated_gain != 2:
		_fail(label, "defeats want 2 got %s" % defeated_gain)
	else:
		_pass("empty_two_defeats")
	if main.wheel.size() != 2:
		_fail(label, "empty deck want wheel 2 got %s" % main.wheel.size())
	else:
		_pass("empty_collapses_to_2")
	if main._has_delve_holes():
		_fail(label, "empty deck left holes")
	else:
		_pass("empty_no_holes")
