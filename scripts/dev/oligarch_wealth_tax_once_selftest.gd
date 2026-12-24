extends SceneTree
## Oligarch Wealth Tax must fire at most once per Spin (`_spin_gen`).
## Guards: `_oligarch_taxed_spin_gen` claimed before the first await, and
## `_on_spin` re-entry lock across beggar / concurrent Spin calls.
## Rework (Dec 24 2026): On Spin Petrifies lower-rarity items (no forced use).
##
## Run: godot --headless --path . --script res://scripts/dev/oligarch_wealth_tax_once_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OLIGARCH_WEALTH_TAX_ONCE_OK"
const FAIL_MARK := "OLIGARCH_WEALTH_TAX_ONCE_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	_source_locks()
	await _case_single_oligarch_fires_once_on_spin()
	await _case_second_apply_same_gen_blocked()
	await _case_concurrent_on_spin_fires_once()
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print("%s (%d)" % [FAIL_MARK, fails.size()])
		quit(1)


func _source_locks() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("var _spin_gen: int = 0") < 0:
		_fail("source: missing _spin_gen")
	elif src.find("var _oligarch_taxed_spin_gen: int = -1") < 0:
		_fail("source: missing _oligarch_taxed_spin_gen")
	elif src.find("var _spin_entering: bool = false") < 0:
		_fail("source: missing _spin_entering")
	elif src.find("func _bump_spin_gen_reset_oligarch_tax(") < 0:
		_fail("source: missing _bump_spin_gen_reset_oligarch_tax")
	elif src.find("func _apply_oligarch_on_spin(spin_token: int = -1)") < 0:
		_fail("source: _apply_oligarch_on_spin must take spin_token")
	elif src.find("await _apply_oligarch_on_spin(spin_token)") < 0:
		_fail("source: _on_spin must pass spin_token to oligarch")
	elif src.find("_oligarch_taxed_spin_gen = _spin_gen") < 0:
		_fail("source: must claim _oligarch_taxed_spin_gen before awaits")
	elif src.find("oligarch tax already fired") < 0:
		_fail("source: missing double-fire diagnostic trace")
	elif src.find("Oligarch petrifies") < 0:
		_fail("source: missing petrify On Spin path")
	else:
		_ok("source_locks")


func _count_log(needle: String) -> int:
	var text: String = lib.log_text()
	var n: int = 0
	var from: int = 0
	while true:
		var i: int = text.find(needle, from)
		if i < 0:
			break
		n += 1
		from = i + needle.length()
	return n


func _stage_oligarch_ready(items: Array) -> bool:
	## Rare + Uncommon so Wealth Tax has something to petrify.
	if not lib.stage(
		["oligarch", "wraith", "snitch", "beggar", "bodyguard"],
		"beggar",
		items
	):
		return false
	for i in main.wheel.size():
		main.wheel[i]["spin_locked"] = false
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
	main.facing_index = -1
	main.phase = "ready"
	main._spin_inflight = false
	main._spin_entering = false
	main._oligarch_forcing = false
	main.items_used_this_combat = 0
	main.blk = 0
	main.hp = 10
	main._bump_spin_gen_reset_oligarch_tax()
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
	main._refresh()
	lib.log_clear()
	return true


func _case_single_oligarch_fires_once_on_spin() -> void:
	if not _stage_oligarch_ready(["breastplate", "grief_jar"]):
		_fail("once: stage")
		return
	var olig_i: int = lib.seat_of("oligarch")
	if olig_i < 0:
		_fail("once: no oligarch seat")
		return
	main.set_meta("qa_spin_idx", olig_i)
	var stuck: String = await lib.act(func() -> void: await main._on_spin(), 45.0)
	if stuck != "":
		_fail("once: spin stuck: %s" % stuck)
		return
	var tax_logs: int = _count_log("Oligarch petrifies")
	if tax_logs != 1:
		_fail("once: expected 1 Wealth Tax petrify log, got %d" % tax_logs)
		return
	var jar: Dictionary = main._find_item(_uid("grief_jar"))
	if jar.is_empty() or not bool(jar.get("petrified", false)):
		_fail("once: grief_jar should be petrified")
		return
	if int(main._oligarch_taxed_spin_gen) != int(main._spin_gen):
		_fail(
			"once: taxed gen %s should match spin gen %s"
			% [main._oligarch_taxed_spin_gen, main._spin_gen]
		)
		return
	_ok("single_oligarch_fires_once_on_spin")


func _uid(id: String) -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _case_second_apply_same_gen_blocked() -> void:
	if not _stage_oligarch_ready(["breastplate", "grief_jar"]):
		_fail("reentry: stage")
		return
	main.phase = "fighting"
	main._spin_gen += 1
	var gen: int = int(main._spin_gen)
	main._oligarch_taxed_spin_gen = gen
	## Pretend petrify already happened.
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "grief_jar":
			it["petrified"] = true
	lib.log_clear()
	var logs_before: int = _count_log("Oligarch petrifies")
	var stuck: String = await lib.act(
		func() -> void: await main._apply_oligarch_on_spin(gen),
		20.0
	)
	if stuck != "":
		_fail("reentry: apply stuck: %s" % stuck)
		return
	if _count_log("Oligarch petrifies") != logs_before:
		_fail("reentry: second apply wrote another tax log")
		return
	_ok("second_apply_same_gen_blocked")


func _case_concurrent_on_spin_fires_once() -> void:
	if not _stage_oligarch_ready(["breastplate", "grief_jar"]):
		_fail("concurrent: stage")
		return
	var olig_i: int = lib.seat_of("oligarch")
	if olig_i < 0:
		_fail("concurrent: no oligarch seat")
		return
	main._beggar_intro_running = true
	main.set_meta("qa_spin_idx", olig_i)
	var done_a := {"v": false}
	var done_b := {"v": false}
	var wrap_a := func() -> void:
		await main._on_spin()
		done_a["v"] = true
	var wrap_b := func() -> void:
		await process_frame
		await process_frame
		main.set_meta("qa_spin_idx", olig_i)
		await main._on_spin()
		done_b["v"] = true
	wrap_a.call()
	wrap_b.call()
	for _i in 8:
		await process_frame
	main._beggar_intro_running = false
	var t0 := Time.get_ticks_msec()
	while (not done_a["v"] or not done_b["v"]) and float(Time.get_ticks_msec() - t0) / 1000.0 < 45.0:
		if paused:
			paused = false
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		await process_frame
	if not done_a["v"] or not done_b["v"]:
		_fail("concurrent: timed out a=%s b=%s" % [done_a["v"], done_b["v"]])
		return
	var tax_logs: int = _count_log("Oligarch petrifies")
	if tax_logs != 1:
		_fail("concurrent: expected 1 Wealth Tax log, got %d" % tax_logs)
		return
	_ok("concurrent_on_spin_fires_once")
