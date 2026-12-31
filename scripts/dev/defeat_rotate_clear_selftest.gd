extends SceneTree
## After a Defeat, the vacated seat must paint empty BEFORE the next rotation
## (hole-fill rotate_index_to_top or auto-Spin). Regression from Heavy wood
## Pass 3 (#1084): set_slices copied into a new Array, so wheel[index]=empty
## no longer cleared the painted portrait.
##
## Run: godot --headless --path . --script res://scripts/dev/defeat_rotate_clear_selftest.gd
## Expect: DEFEAT_ROTATE_CLEAR_OK

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "DEFEAT_ROTATE_CLEAR_OK"
const FAIL_MARK := "DEFEAT_ROTATE_CLEAR_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_single_vacate_clears_view()
	await _case_double_vacate_clears_view()
	await _case_hole_rotate_sees_empty()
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
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	bad = _check(
		bad,
		"vacate_calls_sync_wheel_view_seat",
		_vacate_syncs(main_src)
	) or bad
	bad = _check(
		bad,
		"sync_helper_assigns_slices",
		main_src.find("func _sync_wheel_view_seat(") >= 0
		and main_src.find("wheel_view.slices[index] = wheel[index]") >= 0
	) or bad
	bad = _check(
		bad,
		"set_slices_still_filters_enter_pending",
		wheel_src.find("enter_pending") >= 0
		and wheel_src.find("slices = filtered") >= 0
	) or bad
	bad = _check(
		bad,
		"auto_spin_still_waits_holes",
		main_src.find("auto-spin wait holes first") >= 0
		and main_src.find("if in_delve and _has_delve_holes():") >= 0
	) or bad
	bad = _check(
		bad,
		"rotate_top_records_seat_meta",
		wheel_src.find("rotate_top_kind") >= 0
	) or bad
	return bad


func _vacate_syncs(src: String) -> bool:
	var i: int = src.find("func _delve_vacate(")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 3500)
	return body.find("_sync_wheel_view_seat(index)") >= 0


func _stage_four(deck: Array) -> String:
	var staged: String = str(main.qa_staging_fight(
		["hornet_swarm", "goblin", "scorpion", "sandbag"],
		"scorpion",
		["shield", "smoke_bomb"],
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
	main._flushing_holes = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
	main._sync_wheel_stats()
	main._refresh()
	for _f in 8:
		await process_frame
	return "ok"


func _slice_kind(i: int) -> String:
	if main.wheel_view == null or i < 0 or i >= main.wheel_view.slices.size():
		return ""
	var s: Variant = main.wheel_view.slices[i]
	if typeof(s) != TYPE_DICTIONARY:
		return ""
	return str((s as Dictionary).get("kind", ""))


func _case_single_vacate_clears_view() -> void:
	var label := "single_vacate_clears_view"
	Engine.time_scale = 8.0
	var staged: String = await _stage_four(["wizard", "golem", "bandit", "slime"])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var face: int = main.facing_index
	if face < 0:
		_fail(label, "no facing")
		return
	if _slice_kind(face) != "monster":
		_fail(label, "view seat not monster before vacate (got %s)" % _slice_kind(face))
		return
	_pass("single_view_monster_before")
	var dead_id: String = str(main.wheel[face].get("card_id", ""))
	main._delve_vacate(face)
	if str(main.wheel[face].get("kind", "")) != "empty":
		_fail(label, "wheel seat not empty after vacate")
		return
	_pass("single_wheel_empty")
	if _slice_kind(face) != "empty":
		_fail(label, "view still shows %s after vacate (dead id was %s)" % [_slice_kind(face), dead_id])
		return
	_pass("single_view_empty_before_rotate")


func _case_double_vacate_clears_view() -> void:
	var label := "double_vacate_clears_view"
	Engine.time_scale = 8.0
	var staged: String = await _stage_four(["wizard", "golem", "bandit", "slime"])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var face: int = main.facing_index
	var other := -1
	for i in main.wheel.size():
		if i == face:
			continue
		if str(main.wheel[i].get("kind", "")) == "monster":
			other = i
			break
	if face < 0 or other < 0:
		_fail(label, "need two monster seats")
		return
	main._delve_vacate(face)
	main._delve_vacate(other)
	if _slice_kind(face) != "empty" or _slice_kind(other) != "empty":
		_fail(label, "view seats after double vacate: %s / %s" % [_slice_kind(face), _slice_kind(other)])
		return
	_pass("double_view_empty")


func _case_hole_rotate_sees_empty() -> void:
	var label := "hole_rotate_sees_empty"
	Engine.time_scale = 8.0
	var staged: String = await _stage_four(["wizard", "golem", "bandit", "slime"])
	if staged != "ok":
		_fail(label, "staging failed: %s" % staged)
		return
	var face: int = main.facing_index
	main._delve_vacate(face)
	if main.wheel_view == null:
		_fail(label, "no wheel_view")
		return
	## Directly exercise the hole-to-top rotate that used to carry the corpse.
	if main.wheel_view.has_meta("rotate_top_kind"):
		main.wheel_view.remove_meta("rotate_top_kind")
	await main.wheel_view.rotate_index_to_top(face, 0.05)
	var kind: String = str(main.wheel_view.get_meta("rotate_top_kind", ""))
	if kind != "empty":
		_fail(label, "rotate_top_kind want empty got %s" % kind)
		return
	_pass("rotate_meta_empty")
