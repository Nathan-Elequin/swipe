extends SceneTree
## Harpy Impatient: Boulder / Recycler / leftover Use flags do not count.
## A spent item after a real hotbar click still does.
## Run: godot --headless --path . --script res://scripts/dev/harpy_impatient_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "HARPY_IMPATIENT_OK"
const FAIL_MARK := "HARPY_IMPATIENT_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	failed = _source_contracts() or failed
	await _case_boulder_on_spin_no_swing()
	await _case_armed_resolve_without_click()
	await _case_spent_click_swings()
	_finish()


func _finish() -> void:
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _fail(what: String) -> void:
	failed = true
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _source_contracts() -> bool:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var bad := false
	if src.find("func _harpy_counts_item_use(") < 0:
		_fail("source: missing _harpy_counts_item_use")
		bad = true
	else:
		_ok("source_harpy_counts")
	if src.find('"big_boulder", "recycler"') < 0:
		_fail("source: Boulder and Recycler must be excluded")
		bad = true
	else:
		_ok("source_boulder_recycler")
	if src.find("and _harpy_counts_item_use(it)") < 0:
		_fail("source: item poke must use _harpy_counts_item_use")
		bad = true
	else:
		_ok("source_poke_gate")
	if src.find("_harpy_player_click") < 0:
		_fail("source: missing _harpy_player_click")
		bad = true
	else:
		_ok("source_player_click")
	return bad


func _stage_harpy(hand: Array) -> bool:
	if not lib.stage(["harpy", "wizard", "skeleton", "golem", "ogre", "bandit"], "harpy", hand):
		_fail("could not stage")
		return false
	lib.main.hp = 6
	lib.main.blk = 0
	lib.set_face(12, 2)
	lib.main.phase = "fighting"
	lib.main._spin_inflight = false
	lib.main._harpy_did_spin_hit = true
	lib.main._walker_busy = false
	lib.main._item_hold = false
	lib.main._item_resolve_depth = 0
	return true


func _case_boulder_on_spin_no_swing() -> void:
	if not _stage_harpy(["big_boulder", "shield"]):
		return
	var hp0: int = int(lib.main.hp)
	lib.main._spin_inflight = true
	lib.main._harpy_player_click = false
	await lib.main._apply_big_boulder_on_spin()
	lib.main._spin_inflight = false
	if int(lib.main.hp) != hp0:
		_fail("boulder: Harpy must not swing when The Boulder fires")
		return
	_ok("boulder_on_spin_no_swing")


func _case_armed_resolve_without_click() -> void:
	if not _stage_harpy(["shield"]):
		return
	lib.main._harpy_player_click = false
	lib.main._after_item_use_armed = true
	lib.main.items_used_this_combat = 0
	var hp0: int = int(lib.main.hp)
	var fake := {"card_id": "big_boulder", "spent": true, "uid": -1, "name": "The Boulder"}
	await lib.main._after_item_resolved(fake)
	if int(lib.main.hp) != hp0:
		_fail("armed: leftover Use must not make Harpy swing")
		return
	_ok("armed_resolve_without_click")


func _case_spent_click_swings() -> void:
	if not _stage_harpy(["shield"]):
		return
	lib.main._harpy_player_click = true
	lib.main._after_item_use_armed = true
	lib.main.items_used_this_combat = 0
	var hp0: int = int(lib.main.hp)
	var fake := {"card_id": "longbow", "spent": true, "uid": -1, "name": "Longbow"}
	await lib.main._after_item_resolved(fake)
	if int(lib.main.hp) >= hp0:
		_fail("click: Harpy should swing after a spent item click")
		return
	_ok("spent_click_swings")
