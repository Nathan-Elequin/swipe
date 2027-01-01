extends SceneTree
## After any removal (empty-deck collapse, Smoke leave + defeat, flee remove),
## painted wedges must be N equal slices and the facing Monster must sit under
## the pointer. Data seats and wheel_view.slices must agree.
##
## Run: godot --headless --path . --script res://scripts/dev/wheel_layout_after_remove_selftest.gd
## Expect: WHEEL_LAYOUT_AFTER_REMOVE_OK

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "WHEEL_LAYOUT_AFTER_REMOVE_OK"
const FAIL_MARK := "WHEEL_LAYOUT_AFTER_REMOVE_FAIL"
const SPAN_EPS := 0.02
const ROT_EPS := 0.03

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_empty_deck_collapse_equal_spans()
	await _case_smoke_then_empty_defeat_then_spin()
	await _case_non_delve_remove_facing()
	_finish()


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for _j in 30:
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


func _fail(label: String, why: String) -> void:
	print("FAIL %s — %s" % [label, why])
	failed = true


func _pass(label: String) -> void:
	print("  ok  ", label)


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return bad
	print("  FAIL ", name)
	return true


func _source_contracts() -> bool:
	var bad := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	bad = _check(
		bad,
		"commit_wheel_seat_layout_helper",
		main_src.find("func _commit_wheel_seat_layout(") >= 0
	) or bad
	bad = _check(
		bad,
		"ensure_wheel_layout_synced_helper",
		main_src.find("func _ensure_wheel_layout_synced(") >= 0
	) or bad
	bad = _check(
		bad,
		"empty_deck_collapse_commits_layout",
		_empty_deck_path_commits(main_src)
	) or bad
	bad = _check(
		bad,
		"auto_spin_flushes_and_syncs_layout",
		main_src.find("_flush_deferred_refresh()") >= 0
		and main_src.find("_ensure_wheel_layout_synced()") >= 0
		and _auto_spin_syncs_before_spin(main_src)
	) or bad
	bad = _check(
		bad,
		"set_slices_snaps_rot_on_count_change",
		wheel_src.find("slices.size() != old_n") >= 0
		and wheel_src.find("rotation_for_index(face)") >= 0
	) or bad
	return bad


func _empty_deck_path_commits(src: String) -> bool:
	var i: int = src.find("func _delve_refill_or_collapse(")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 4500)
	return body.find("_commit_wheel_seat_layout(") >= 0


func _auto_spin_syncs_before_spin(src: String) -> bool:
	var i: int = src.find("func _maybe_auto_spin(")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 3500)
	var flush_i: int = body.find("_flush_deferred_refresh()")
	var sync_i: int = body.find("_ensure_wheel_layout_synced()")
	var spin_i: int = body.find("await _on_spin()")
	return flush_i >= 0 and sync_i >= 0 and spin_i > sync_i and sync_i > flush_i


func _assert_equal_layout(label: String, expect_n: int) -> void:
	if main.wheel_view == null:
		_fail(label, "no wheel_view")
		return
	var n_wheel: int = main.wheel.size()
	var n_view: int = main.wheel_view.slices.size()
	if n_wheel != expect_n:
		_fail(label, "wheel size %s want %s" % [n_wheel, expect_n])
		return
	if n_view != n_wheel:
		_fail(label, "view size %s != wheel %s" % [n_view, n_wheel])
		return
	if main.wheel_view.collapse > 0.001:
		_fail(label, "collapse still %.3f" % main.wheel_view.collapse)
		return
	if n_view <= 0:
		_fail(label, "empty view")
		return
	var want: float = TAU / float(n_view)
	for i in n_view:
		var span: float = float(main.wheel_view._span(i))
		if absf(span - want) > SPAN_EPS:
			_fail(label, "span[%s]=%.4f want %.4f" % [i, span, want])
			return
	_pass("%s_equal_spans_n=%s" % [label, expect_n])


func _assert_facing_centered(label: String) -> void:
	var face: int = main.facing_index
	if face < 0 or main.wheel_view == null:
		_fail(label, "no facing")
		return
	if face >= main.wheel_view.slices.size():
		_fail(label, "facing out of range")
		return
	var target: float = main.wheel_view.rotation_for_index(face)
	var err: float = absf(fposmod(main.wheel_view.rot - target + PI, TAU) - PI)
	if err > ROT_EPS:
		_fail(label, "rot_err=%.4f" % err)
		return
	_pass("%s_facing_centered" % label)


func _stage_six(face_id: String, items: Array, deck: Array) -> String:
	var staged: String = str(main.qa_staging_fight(
		["slime_boss", "living_armor", "cloud_of_daggers", "golem", "skeleton", "wizard"],
		face_id,
		items,
		false
	))
	if not staged.begins_with("ok"):
		return staged
	main.in_tutorial = false
	main.in_delve = true
	main.delve_deck.clear()
	for id in deck:
		main.delve_deck.append(str(id))
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.blk = 0
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._slay_busy = false
	main._on_spin_stack_open = false
	main._on_spin_held_slay = false
	main._ending_seat_uid = -1
	main._auto_spin_lock = false
	main._auto_spin_again = false
	main._refresh_deferred = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
		main.wheel_view.snap_to_index(main.facing_index)
	main._sync_wheel_stats()
	main._refresh()
	return "ok"


func _case_empty_deck_collapse_equal_spans() -> void:
	var label := "empty_deck_collapse"
	Engine.time_scale = 10.0
	var staged: String = _stage_six("wizard", ["sai"], [])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	## Hold item depth through defeat so deferred refresh used to skip set_slices.
	main._item_resolve_depth = 1
	main._arm_item_hold()
	var face: int = main.facing_index
	main.wheel[face]["hp"] = 0
	main.wheel[face]["hp_locked"] = true
	main.last_mob_hp = 1
	## Block nested auto-spin until we inspect the post-collapse layout.
	## Do not flip in_tutorial — that skips empty-deck collapse / hole fill.
	main._await_first_spin = true
	var done := {"v": false}
	var wrap := func() -> void:
		await main._begin_slay()
		done["v"] = true
	wrap.call()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while not bool(done["v"]) and Time.get_ticks_msec() / 1000.0 - t0 < 40.0:
		await process_frame
	if not bool(done["v"]):
		_fail(label, "begin_slay timed out")
		return
	main._await_first_spin = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._hold_holes = 0
	_assert_equal_layout(label, 5)
	## Simulate the old bug window: deferred refresh pending, then auto-spin sync.
	main._refresh_deferred = true
	main._ensure_wheel_layout_synced()
	_assert_equal_layout("%s_after_ensure" % label, 5)


func _case_smoke_then_empty_defeat_then_spin() -> void:
	var label := "smoke_then_empty_defeat_spin"
	Engine.time_scale = 10.0
	var staged: String = _stage_six("slime_boss", ["smoke_bomb", "sai"], [])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var smoke: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "smoke_bomb":
			smoke = it
			break
	if smoke.is_empty():
		_fail(label, "no smoke bomb")
		return
	main._item_resolve_depth += 1
	await main._apply_ops(smoke, main._ops_of(smoke), {})
	await main._end_item_resolve()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while main.phase != "fighting" and Time.get_ticks_msec() / 1000.0 - t0 < 20.0:
		await process_frame
	for _k in 20:
		await process_frame
	_assert_equal_layout("%s_after_smoke" % label, 6)
	_assert_facing_centered("%s_after_smoke" % label)

	var face: int = main.facing_index
	if face < 0:
		_fail(label, "no face after smoke")
		return
	main.wheel[face]["hp"] = 0
	main.wheel[face]["hp_locked"] = true
	main.last_mob_hp = 1
	main._item_resolve_depth = 1
	main._arm_item_hold()
	var done := {"v": false}
	var wrap := func() -> void:
		await main._begin_slay()
		done["v"] = true
	wrap.call()
	t0 = Time.get_ticks_msec() / 1000.0
	while not bool(done["v"]) and Time.get_ticks_msec() / 1000.0 - t0 < 45.0:
		await process_frame
	if not bool(done["v"]):
		_fail(label, "defeat timed out")
		return
	for _k2 in 30:
		await process_frame
	_assert_equal_layout(label, 5)
	if main.facing_index >= 0:
		_assert_facing_centered(label)
	else:
		## Auto-spin may still be pending under locks — force sync + spin.
		main._item_resolve_depth = 0
		main._item_hold = false
		main._hold_holes = 0
		main.phase = "ready"
		main._auto_spin_lock = false
		await main._maybe_auto_spin()
		for _k3 in 40:
			await process_frame
		_assert_equal_layout("%s_after_forced_spin" % label, 5)
		_assert_facing_centered("%s_after_forced_spin" % label)


func _case_non_delve_remove_facing() -> void:
	var label := "non_delve_remove"
	Engine.time_scale = 10.0
	var staged: String = str(main.qa_staging_fight(
		["goblin", "skeleton", "bandit", "slime"],
		"goblin",
		["shield"],
		false
	))
	if not staged.begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.in_tutorial = false
	main.in_delve = false
	main.phase = "fighting"
	main._item_resolve_depth = 0
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.snap_to_index(main.facing_index)
	main._refresh()
	var before: int = main.wheel.size()
	main._remove_facing()
	_assert_equal_layout(label, before - 1)
