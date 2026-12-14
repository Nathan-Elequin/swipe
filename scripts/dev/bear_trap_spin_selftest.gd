extends SceneTree
## Spin onto Bear Trap: it Attacks, then leaves the wheel. Must not sit at 0 HP
## after the Spin stack unlocks.
##
## Run: godot --headless --path . --script res://scripts/dev/bear_trap_spin_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "BEAR_TRAP_SPIN_OK"
const FAIL_MARK := "BEAR_TRAP_SPIN_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	await _case_spin_onto_trap_leaves()
	await _case_spin_onto_last_trap_ends_fight()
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
	## The game boots into the cabin, which pauses the tree. A fight staged from here
	## must unpause, or its tweens never finish and every wait below times out.
	paused = false


func _case_spin_onto_trap_leaves() -> void:
	var label := "spin_onto_trap_leaves"
	var staged: String = str(main.qa_staging_fight(
		["bear_trap", "goblin", "ogre", "bandit"],
		"bear_trap",
		["shield"],
		false))
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.adventure = true
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = true
	main._move_busy = false
	main._walker_busy = true
	if main.logic_qa != null:
		main.logic_qa.busy = true
	Engine.time_scale = 8.0
	main._refresh()
	var done := {"v": false}
	var wrap := func() -> void:
		await main._bear_trap_snap()
		await main._bleed_end()
		main._undo_arm()
		await main._unlock_if_fighting()
		if str(main.phase) == "fighting" and main._seat_is_dead_monster(main.facing_index):
			await main._force_clear_dead_facing()
		done["v"] = true
	wrap.call()
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 35.0:
		await process_frame
	if not done["v"]:
		_fail(label, "snap+unlock still running after 35s busy=%s phase=%s face=%s" % [
			str(_busy_flags()), str(main.phase), str(main.facing_index)])
		return
	if _trap_on_wheel():
		_fail(label, "bear trap still on wheel after spin snap phase=%s hp=%s" % [
			str(main.phase), str(_trap_hp())])
		return
	_pass(label)


func _case_spin_onto_last_trap_ends_fight() -> void:
	var label := "spin_last_trap_ends"
	var staged: String = str(main.qa_staging_fight(
		["bear_trap"],
		"bear_trap",
		["shield"],
		false))
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.adventure = true
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = true
	main._move_busy = false
	main._walker_busy = true
	main.challenge_deck.clear()
	if main.logic_qa != null:
		main.logic_qa.busy = true
	Engine.time_scale = 8.0
	main._refresh()
	var done := {"v": false}
	var wrap := func() -> void:
		await main._bear_trap_snap()
		await main._bleed_end()
		main._undo_arm()
		await main._unlock_if_fighting()
		if str(main.phase) == "fighting" and main._seat_is_dead_monster(main.facing_index):
			await main._force_clear_dead_facing()
		done["v"] = true
	wrap.call()
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 35.0:
		await process_frame
	if not done["v"]:
		_fail(label, "last-trap snap still running after 35s")
		return
	if _trap_on_wheel():
		_fail(label, "last bear trap still on wheel phase=%s" % str(main.phase))
		return
	if str(main.phase) == "fighting" and int(main.facing_index) >= 0:
		_fail(label, "still fighting after last trap phase=%s face=%s" % [
			str(main.phase), str(main.facing_index)])
		return
	_pass(label)


func _trap_on_wheel() -> bool:
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if str(s.get("card_id", "")) == "bear_trap":
			return true
	return false


func _trap_hp() -> int:
	for s in main.wheel:
		if typeof(s) == TYPE_DICTIONARY and str(s.get("card_id", "")) == "bear_trap":
			return int(s.get("hp", -1))
	return -1


func _busy_flags() -> Array:
	var bad: Array = []
	if bool(main._walker_busy):
		bad.append("walker_busy")
	if bool(main._move_busy):
		bad.append("move_busy")
	if bool(main._spin_inflight):
		bad.append("spin_inflight")
	if bool(main._slay_busy):
		bad.append("slay_busy")
	return bad


func _pass(name: String) -> void:
	print("PASS ", name)


func _fail(name: String, why: String) -> void:
	failed = true
	print("FAIL ", name, " ", why)


func _finish() -> void:
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
