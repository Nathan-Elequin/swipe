extends SceneTree
## Wealth Tax On Spin (Petrify) must not leave walkers / forcing flags stuck when
## Goblin Queen is also on the wheel. Forced-item nesting is gone (Dec 24 2026);
## this still locks announce restore + once-per-Spin claim.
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
	await _case_wealth_tax_petrify_with_queen()
	_finish()


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(bad, "taxed_spin_gen", src.find("var _oligarch_taxed_spin_gen") >= 0) or bad
	var olig := _fn_body(src, "func _apply_oligarch_on_spin")
	bad = _check(
		bad,
		"petrify_not_force_use",
		olig.find("Oligarch petrifies") >= 0
		and olig.find("await _use_item(") < 0
	) or bad
	bad = _check(
		bad,
		"claim_before_await",
		olig.find("_oligarch_taxed_spin_gen = _spin_gen") >= 0
		and olig.find("_oligarch_taxed_spin_gen = _spin_gen") < olig.find("await _announce_slice")
	) or bad
	bad = _check(
		bad,
		"walker_restore_after_petrify",
		olig.find("_walker_restore") >= 0
	) or bad
	return bad


func _case_wealth_tax_petrify_with_queen() -> void:
	var label := "wealth_tax_petrify_with_queen"
	if not _stage(
		["goblin_queen", "junkie", "oligarch", "blood_diamond", "dire_wolf", "goblin"],
		"dire_wolf",
		["breastplate", "left_bracer", "shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var oi: int = _index_of("oligarch")
	if oi < 0:
		_fail(label, "missing oligarch seat")
		return
	main.blk = 0
	main.hp = 10
	_lock_stats(oi, 8, 3)
	main._sync_wheel_stats()
	lib.log_clear()
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_oligarch_on_spin()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 60.0):
		_fail(label, "Wealth Tax petrify timed out")
		return
	if bool(main._oligarch_forcing):
		_fail(label, "_oligarch_forcing still true after Wealth Tax")
		return
	if bool(main._walker_busy):
		_fail(label, "_walker_busy still true (Oligarch walker not restored)")
		return
	if main.wheel_view != null and int(main.wheel_view.portrait_away) != -1:
		_fail(label, "portrait_away=%s (Oligarch seat not restored)" % main.wheel_view.portrait_away)
		return
	var rare: Dictionary = main._find_item(_uid("breastplate"))
	var bracer: Dictionary = main._find_item(_uid("left_bracer"))
	var shield: Dictionary = main._find_item(_uid("shield"))
	if rare.is_empty() or bool(rare.get("petrified", false)):
		_fail(label, "Rare should stay free")
		return
	if bracer.is_empty() or not bool(bracer.get("petrified", false)):
		_fail(label, "Left Bracer (Common) should be petrified")
		return
	if shield.is_empty() or not bool(shield.get("petrified", false)):
		_fail(label, "Shield should be petrified")
		return
	var plain: String = str(lib.log_text()).to_lower()
	if plain.find("oligarch petrifies") < 0:
		_fail(label, "combat log missing Oligarch petrifies")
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
	main._bump_spin_gen_reset_oligarch_tax()
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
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
