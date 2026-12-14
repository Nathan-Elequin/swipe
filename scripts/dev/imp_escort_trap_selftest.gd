extends SceneTree
## Imp Execution Escort walks onto Bear Trap: trap attacks, dies, then the
## outer Spin unlock fills the hole. Must not nest slay/draw/auto-Spin under
## `_move_busy` (that froze the game).
##
## Run: godot --headless --path . --script res://scripts/dev/imp_escort_trap_selftest.gd
## Expect IMP_ESCORT_TRAP_OK and exit 0.

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "IMP_ESCORT_TRAP_OK"
const FAIL_MARK := "IMP_ESCORT_TRAP_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	process_frame.connect(_heartbeat)
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	await _case_source_lock()
	await _case_escort_over_trap()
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


func _case_source_lock() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check(
		"defer helper",
		src.find("func _bear_trap_should_defer_exit") >= 0
		and src.find("return _move_busy or _spin_inflight") >= 0
	)
	_check(
		"snap uses defer",
		src.find("if _bear_trap_should_defer_exit():") >= 0
		and src.find("await _bear_trap_mark_defeated()") >= 0
	)
	_check(
		"imp does not slay under move_busy",
		_imp_body_skips_begin_slay(src)
	)
	var deck := FileAccess.get_file_as_string("res://scripts/dungeon_deck.gd")
	_check(
		"deck draw uses bound tween",
		deck.find("await AwaitUtil.bound_tween(self, tw)") >= 0
		and deck.find("await tw.finished") < 0
	)


func _imp_body_skips_begin_slay(src: String) -> bool:
	var i: int = src.find("func _apply_imp_on_spin")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 4000)
	return body.find("await _begin_slay()") < 0


func _case_escort_over_trap() -> void:
	var label := "escort_over_trap"
	var staged: String = str(main.qa_staging_fight(
		["imp", "bear_trap", "ogre", "goblin"],
		"imp",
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
	## Token draw skips the loot picker so this test can finish headless.
	main.challenge_deck = ["phoenix_egg"]
	if main.dungeon_deck_ui:
		main.dungeon_deck_ui.set_count(main.challenge_deck.size())
	if main.logic_qa != null:
		main.logic_qa.busy = true
	Engine.time_scale = 8.0
	main._refresh()
	var done := {"v": false}
	var wrap := func() -> void:
		var ended: bool = await main._apply_imp_on_spin()
		main._spin_inflight = false
		if ended or int(main.hp) <= 0:
			await main._unlock_if_fighting()
		else:
			main._walker_busy = false
		done["v"] = true
	wrap.call()
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 35.0:
		if main.challenge_draft_ui != null and main.challenge_draft_ui.visible:
			var picked := false
			if main.challenge_draft_ui.has_method("pick_card_id"):
				for it in [main.challenge_draft_ui.left_it, main.challenge_draft_ui.right_it]:
					if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) != "":
						picked = main.challenge_draft_ui.pick_card_id(str(it.get("card_id", "")))
						if picked:
							break
			if not picked:
				main.challenge_draft_ui.hide_draft()
				main._loot_epoch += 1
		await process_frame
	if not done["v"]:
		_fail(label, "escort+unlock still running after 35s (frozen) busy=%s phase=%s face=%s" % [
			str(_busy_flags()), str(main.phase), str(main.facing_index)])
		return
	if bool(main._move_busy):
		_fail(label, "move_busy still set after escort")
		return
	if bool(main._spin_inflight):
		_fail(label, "spin_inflight still set after escort")
		return
	var trap_live := false
	for s in main.wheel:
		if typeof(s) == TYPE_DICTIONARY and str(s.get("card_id", "")) == "bear_trap" and int(s.get("hp", 0)) > 0:
			trap_live = true
	if trap_live:
		_fail(label, "bear trap still alive after escort walk")
		return
	_pass(label)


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


func _check(name: String, ok: bool) -> void:
	if ok:
		_pass(name)
	else:
		_fail(name, "source lock failed")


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


var _hb_ms: int = 0


func _heartbeat() -> void:
	var now := Time.get_ticks_msec()
	if now - _hb_ms >= 5000:
		_hb_ms = now
		print("IMP_ESCORT_TRAP_HB t=%d" % (now / 1000))
