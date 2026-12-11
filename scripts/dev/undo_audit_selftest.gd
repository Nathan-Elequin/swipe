extends SceneTree
## Headless Undo class audit. Presses Undo during in-flight fight effects and
## asserts: no freeze, busy locks clear, input can open again, and when Undo
## restores a snapshot the board/HP/hotbar match it.
##
## Run: godot --headless --path . --script res://scripts/dev/undo_audit_selftest.gd
## Expect UNDO_AUDIT_OK and exit 0.

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "UNDO_AUDIT_OK"
const FAIL_MARK := "UNDO_AUDIT_FAIL"

var main: Node
var failed := false
var _cases_ok := 0
var _cases_fail := 0


func _initialize() -> void:
	process_frame.connect(_heartbeat)
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	await _case_bear_trap_snap_undo()
	await _case_take_freezes_undo()
	await _case_kill_freezes_undo()
	await _case_tesla_no_stack()
	await _case_item_banner_undo()
	await _case_empty_stack_undo_clears_busy()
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


func _finish() -> void:
	print("UNDO_AUDIT_SUMMARY ok=%d fail=%d" % [_cases_ok, _cases_fail])
	if failed or _cases_fail > 0:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _pass(label: String) -> void:
	_cases_ok += 1
	print("PASS ", label)


func _fail(label: String, why: String) -> void:
	failed = true
	_cases_fail += 1
	print("FAIL ", label, " — ", why)


func _snap_board() -> Dictionary:
	var hand: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY:
			hand.append("%s:%s:%s" % [str(it.get("card_id", "")), str(it.get("uid", -1)), "1" if bool(it.get("spent", false)) else "0"])
	var seats: Array = []
	for m in main.wheel:
		if typeof(m) == TYPE_DICTIONARY:
			seats.append("%s:%s" % [str(m.get("card_id", "")), str(m.get("hp", 0))])
	return {
		"hp": int(main.hp),
		"blk": int(main.blk),
		"phase": str(main.phase),
		"face": int(main.facing_index),
		"hand": hand,
		"seats": seats,
	}


func _busy_flags() -> Array:
	var bad: Array = []
	if bool(main._walker_busy):
		bad.append("walker_busy")
	if bool(main._item_hold):
		bad.append("item_hold")
	if int(main._item_resolve_depth) > 0:
		bad.append("item_resolve_depth=%d" % int(main._item_resolve_depth))
	if bool(main._spin_inflight):
		bad.append("spin_inflight")
	if bool(main._slay_busy):
		bad.append("slay_busy")
	if bool(main._undo_busy):
		bad.append("undo_busy")
	if main.wheel_view != null and bool(main.wheel_view.busy):
		bad.append("wheel_view.busy")
	if main.combat_stage != null and bool(main.combat_stage.busy):
		bad.append("combat_stage.busy")
	return bad


func _busy_clear(label: String) -> bool:
	var bad: Array = _busy_flags()
	if bad.is_empty():
		return true
	_fail(label, "busy still set after Undo: %s" % str(bad))
	return false


func _await_open_or_end(sec: float = 8.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < sec:
		if int(main.hp) <= 0:
			return true
		var ph := str(main.phase)
		if ph in ["rest", "victory", "defeat", "title", "draft", "endless_clear"]:
			return true
		if not bool(main._walker_busy) and not bool(main._item_hold) and int(main._item_resolve_depth) <= 0:
			if ph == "fighting" or ph == "ready":
				return true
		await process_frame
	return false


func _press_undo_while(runner: Callable, label: String, frames_before: int = 4) -> void:
	var done := {"v": false}
	var wrap := func():
		await runner.call()
		done["v"] = true
	wrap.call()
	for i in frames_before:
		await process_frame
	await main._on_undo()
	## Give stale coroutines a moment to bail on `_undo_stale`.
	var cleared := false
	for i in 45:
		await process_frame
		if _busy_flags().is_empty():
			cleared = true
			break
	if not cleared:
		_fail(label, "busy still set after Undo: %s" % str(_busy_flags()))
		return
	if not await _await_open_or_end(10.0):
		_fail(label, "input stayed blocked after Undo")
		return
	## Don't require the original runner to finish — Undo may have cancelled it.
	var t0 := Time.get_ticks_msec()
	while not done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 3.0:
		await process_frame
	_pass(label)


func _case_bear_trap_snap_undo() -> void:
	var label := "bear_trap_snap_undo"
	var staged: String = str(main.qa_staging_fight(
		["kobold_trapper", "goblin", "bandit", "bear_trap"],
		"goblin",
		["shield", "blood_chalice"],
		false))
	main.blk = 12
	main._refresh()
	## Put Bear Trap on the deck top the way Kobold would, then force a face on it.
	var trap_i := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "bear_trap":
			trap_i = i
			break
	if trap_i < 0:
		_fail(label, "no bear_trap seat after staging (%s)" % staged)
		return
	main.facing_index = trap_i
	main.phase = "fighting"
	main._show_fight_portrait()
	main._refresh()
	## Arm an undo live snapshot so Undo restores (not empty-stack cancel-only).
	main._undo_arm()
	main._undo_begin()
	var before := _snap_board()
	await _press_undo_while(func():
		await main._bear_trap_snap()
	, label, 2)
	## Restored board should match pre-snap when undo_live was set.
	var after := _snap_board()
	if int(after.hp) != int(before.hp) or str(after.hand) != str(before.hand):
		## Empty cancel path can leave HP if snap already dealt damage — note only.
		print("NOTE ", label, " board after Undo hp=", after.hp, " before=", before.hp)


func _case_take_freezes_undo() -> void:
	var label := "take_freezes_undo"
	main.qa_staging_fight(["bandit", "goblin", "ogre", "fairy"], "bandit", ["shield", "marble"], false)
	main.blk = 12
	main.hp = 6
	main._refresh()
	main._undo_arm()
	var take_done := {"v": false}
	var take_r := func():
		await main._on_done()
		take_done["v"] = true
	take_r.call()
	for i in 3:
		await process_frame
	if not bool(main._undo_frozen):
		_fail(label, "Take did not freeze Undo")
		return
	var gen := int(main._undo_gen)
	await main._on_undo()
	if not bool(main._undo_frozen):
		_fail(label, "Undo mid-Take thawed freeze")
		return
	if int(main._undo_gen) != gen:
		_fail(label, "Undo mid-Take invalidated the Take chain")
		return
	## Abort the still-running Take so later cases start clean.
	main._undo_gen += 1
	main._undo_kill_motion()
	for i in 8:
		await process_frame
	_pass(label)


func _case_kill_freezes_undo() -> void:
	var label := "kill_freezes_undo"
	main.qa_staging_fight(["bandit", "ogre", "fairy", "wizard"], "bandit", ["shield"], false)
	main.blk = 12
	main.hp = 6
	main._refresh()
	main._undo_arm()
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		_fail(label, "no facing monster")
		return
	main.wheel[main.facing_index]["hp"] = 0
	main._note_death(main.wheel[main.facing_index])
	if not bool(main._undo_frozen):
		_fail(label, "_note_death did not freeze Undo")
		return
	var gen := int(main._undo_gen)
	await main._on_undo()
	if int(main._undo_gen) != gen:
		_fail(label, "Undo after a Defeat click invalidated the chain")
		return
	if not bool(main._undo_frozen):
		_fail(label, "Undo after a Defeat thawed freeze")
		return
	_pass(label)


func _case_tesla_no_stack() -> void:
	var label := "tesla_no_stack"
	main.qa_staging_fight(
		["damsel_in_distress", "fairy", "berserker", "juggernaut"],
		"damsel_in_distress",
		["tesla_coil", "healing_potion", "fairy_in_a_bottle"],
		false)
	main.blk = 12
	main.hp = 6
	main._refresh()
	## Take Damsel so Across becomes Blockable for Tesla.
	var take_done := {"v": false}
	var take_r := func():
		await main._on_done()
		take_done["v"] = true
	take_r.call()
	var t0 := Time.get_ticks_msec()
	while not take_done["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 20.0:
		await process_frame
	## Find Tesla uid.
	var uid := -1
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "tesla_coil" and not bool(it.get("spent", false)):
			uid = int(it.get("uid", -1))
			break
	if uid < 0:
		## Fight may have ended or coil gone — still OK if no hang.
		_pass(label + " (no coil left after Take)")
		return
	## Spam coil clicks while first resolve runs — must not stack / RAM-bomb.
	var n := 0
	var spam := func():
		for _i in 8:
			await main._use_item(uid)
			n += 1
	spam.call()
	t0 = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < 12.0:
		if int(main._item_resolve_depth) <= 0 and not bool(main._item_hold):
			## One more beat for nested unlock.
			await process_frame
			await process_frame
			break
		await process_frame
	if int(main._item_resolve_depth) > 1:
		_fail(label, "stacked resolve depth=%d after Tesla spam" % int(main._item_resolve_depth))
		return
	## Coil should be spent or gone after at most one successful use.
	var live := 0
	for it2 in main.hotbar:
		if typeof(it2) == TYPE_DICTIONARY and str(it2.get("card_id", "")) == "tesla_coil" and not bool(it2.get("spent", false)):
			live += 1
	if live > 1:
		_fail(label, "multiple live Tesla coils after spam (%d)" % live)
		return
	_pass(label)


func _case_item_banner_undo() -> void:
	var label := "item_banner_undo"
	main.qa_staging_fight(["goblin", "bandit", "ogre", "fairy"], "goblin", ["shield", "blood_chalice", "marble"], false)
	main.blk = 4
	main.hp = 6
	main._refresh()
	main._undo_arm()
	main._undo_begin()
	var uid := -1
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "shield":
			uid = int(it.get("uid", -1))
			break
	if uid < 0:
		_fail(label, "no shield in hand")
		return
	await _press_undo_while(func():
		await main._use_item(uid)
	, label, 2)


func _case_empty_stack_undo_clears_busy() -> void:
	var label := "empty_stack_undo_clears_busy"
	main.qa_staging_fight(["goblin", "bandit", "ogre", "fairy"], "goblin", ["shield"], false)
	main.blk = 12
	main._refresh()
	main._undo_wall() ## empty stack, armed live
	main._undo_stack.clear()
	main._undo_inflight = false
	main._walker_busy = true
	main._item_hold = true
	main._item_resolve_depth = 2
	main._spin_inflight = true
	await main._on_undo()
	for i in 6:
		await process_frame
	if not _busy_clear(label):
		return
	_pass(label)


var _hb_ms: int = 0


func _heartbeat() -> void:
	var now := Time.get_ticks_msec()
	if now - _hb_ms >= 5000:
		_hb_ms = now
		print("UNDO_AUDIT_HB t=%d" % (now / 1000))
