extends SceneTree
## Oligarch Wealth Tax must finish (walker restored, `_oligarch_forcing` clear)
## BEFORE Goblin Queen's Goblin Riot runs. Nested Riot during `_use_item` froze
## with Oligarch still standing on the hotbar (Nathan, 2026-12-24).
## Run: godot --headless --path . --script res://scripts/dev/oligarch_goblin_riot_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OLIGARCH_GOBLIN_RIOT_OK"
const FAIL_MARK := "OLIGARCH_GOBLIN_RIOT_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_wealth_tax_then_riot()
	_finish()


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(bad, "pending_flag", src.find("var _pending_goblin_riot_after_oligarch") >= 0) or bad
	bad = _check(
		bad,
		"defer_while_forcing",
		_fn_contains(src, "func _after_item_resolved", "if _oligarch_forcing:")
		and _fn_contains(src, "func _after_item_resolved", "_pending_goblin_riot_after_oligarch = true")
	) or bad
	var olig := _fn_body(src, "func _apply_oligarch_on_spin")
	var restore_at := olig.find("_walker_restore(int(_seat))")
	var riot_at := olig.find("await _goblin_queen_riot_after_use()")
	bad = _check(
		bad,
		"restore_before_deferred_riot",
		restore_at >= 0 and riot_at > restore_at
	) or bad
	bad = _check(
		bad,
		"clear_forcing_before_riot",
		olig.find("_oligarch_forcing = false") >= 0
		and olig.find("_oligarch_forcing = false") < riot_at
	) or bad
	var fx := FileAccess.get_file_as_string("res://scripts/fx_oneshot.gd")
	bad = _check(
		bad,
		"fx_await_play_guarded",
		fx.find("func await_play") >= 0
		and fx.find("max_frames") >= 0
		and fx.find("done[\"v\"]") >= 0
	) or bad
	return bad


func _case_wealth_tax_then_riot() -> void:
	var label := "wealth_tax_then_riot"
	## Nathan's Dec 24 freeze wheel (facing Dire Wolf) + Left Bracer only.
	if not _stage(
		["goblin_queen", "junkie", "oligarch", "blood_diamond", "dire_wolf", "goblin"],
		"dire_wolf",
		["left_bracer"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	var oi: int = _index_of("oligarch")
	if qi < 0 or oi < 0:
		_fail(label, "missing queen/oligarch seats")
		return
	main.blk = 0
	main.hp = 10
	_lock_stats(qi, 8, 1)
	_lock_stats(oi, 8, 3)
	_lock_stats(_index_of("junkie"), 6, 6)
	_lock_stats(_index_of("blood_diamond"), 4, 2)
	_lock_stats(_index_of("dire_wolf"), 6, 3)
	_lock_stats(_index_of("goblin"), 1, 3)
	main._sync_wheel_stats()
	var bracer_uid: int = _uid("left_bracer")
	if bracer_uid < 0:
		_fail(label, "Left Bracer missing from hand")
		return
	## Only one instant pick so Wealth Tax cannot choose something else.
	var instant: Array = main._oligarch_instant_uids()
	if instant.is_empty() or not instant.has(bracer_uid):
		_fail(label, "Left Bracer not in Oligarch instant picks (%s)" % str(instant))
		return
	var queen_hp_before: int = int(main.wheel[qi].get("hp", -1))
	var blk_before: int = int(main.blk)
	lib.log_clear()
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_oligarch_on_spin()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 60.0):
		_fail(label, "Wealth Tax + Riot timed out (freeze)")
		return
	if bool(main._oligarch_forcing):
		_fail(label, "_oligarch_forcing still true after Wealth Tax")
		return
	if bool(main._pending_goblin_riot_after_oligarch):
		_fail(label, "pending Goblin Riot flag was never drained")
		return
	if bool(main._walker_busy):
		_fail(label, "_walker_busy still true (Oligarch walker not restored)")
		return
	if main._courier != null and bool(main._courier.visible):
		_fail(label, "courier still visible on hotbar after Wealth Tax")
		return
	if main.wheel_view != null and int(main.wheel_view.portrait_away) != -1:
		_fail(label, "portrait_away=%s (Oligarch seat not restored)" % main.wheel_view.portrait_away)
		return
	## Left Bracer Block + Goblin Riot self-hit (queen ATK 1).
	if int(main.blk) <= blk_before:
		_fail(label, "Left Bracer did not grant Block (blk %s → %s)" % [blk_before, main.blk])
		return
	if int(main.wheel[qi].get("hp", -1)) >= queen_hp_before:
		_fail(label, "Goblin Riot never hit the Queen (hp %s → %s)" % [
			queen_hp_before, main.wheel[qi].get("hp")
		])
		return
	var plain: String = str(lib.log_text()).to_lower()
	if plain.find("goblin riot") < 0:
		_fail(label, "combat log missing Goblin Riot")
		return
	_pass(label)


func _stage(monsters: Array, face_id: String, items: Array) -> bool:
	if not lib.stage(monsters, face_id, items):
		return false
	var main: Node = lib.main
	main.blk = 0
	main.hp = 10
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._undo_frozen = false
	main._oligarch_forcing = false
	main._pending_goblin_riot_after_oligarch = false
	main._goblin_riot_active = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._refresh()
	return true


func _lock_stats(index: int, hp_n: int, atk_n: int) -> void:
	var main: Node = lib.main
	if index < 0 or index >= main.wheel.size():
		return
	var s: Dictionary = main.wheel[index]
	s["hp"] = hp_n
	s["hp_max"] = maxi(hp_n, int(s.get("hp_max", hp_n)))
	s["hp_locked"] = true
	s["atk"] = atk_n
	s["atk_innate"] = atk_n
	s["atk_locked"] = true
	s["spin_locked"] = true
	main.wheel[index] = s


func _uid(id: String) -> int:
	for it in lib.main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _index_of(id: String) -> int:
	for i in lib.main.wheel.size():
		if str(lib.main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _fn_body(src: String, header: String) -> String:
	var at := src.find(header)
	if at < 0:
		return ""
	var rest := src.substr(at)
	var next := rest.find("\nfunc ", 1)
	if next < 0:
		return rest
	return rest.substr(0, next)


func _fn_contains(src: String, header: String, needle: String) -> bool:
	return _fn_body(src, header).find(needle) >= 0


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("PASS ", name)
		return bad
	print("FAIL ", name)
	return true


func _pass(label: String) -> void:
	print("PASS ", label)


func _fail(label: String, why: String) -> void:
	failed = true
	print("FAIL %s: %s" % [label, why])


func _finish() -> void:
	Engine.time_scale = 1.0
	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
