extends SceneTree
## Silence vs extra attacks (Nathan 2026-12-27):
## - Gained swings (Cloud of Daggers winded_swings, Hydra hydra_heads) stay after Silence.
## - Passive multi-hit (Hornet Swarm, Shambling Mound) drops to 1 while Silenced.
## - Silence still blocks *gaining* new Winded swings / Hydra heads.
## Commander is ATK aura (not hit_count); covered by existing silence gates.
##
## Run: godot --headless --path . --script res://scripts/dev/silence_gained_swings_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "SILENCE_GAINED_SWINGS_OK"
const FAIL_MARK := "SILENCE_GAINED_SWINGS_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_gained_cloud_keeps_swings()
	await _case_gained_hydra_keeps_heads()
	await _case_passive_hornet_drops()
	await _case_passive_shambling_drops()
	await _case_silence_blocks_cloud_gain()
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


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return bad
	print("  FAIL ", name)
	return true


func _fail(label: String, why: String) -> void:
	failed = true
	print("  FAIL %s — %s" % [label, why])


func _pass(label: String) -> void:
	print("  ok  ", label)


func _finish() -> void:
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _fn_contains(src: String, fn_sig: String, needle: String) -> bool:
	var i: int = src.find(fn_sig)
	if i < 0:
		return false
	var j: int = src.find("\nfunc ", i + fn_sig.length())
	var body: String = src.substr(i, j - i) if j > i else src.substr(i)
	return body.find(needle) >= 0


func _source_contracts() -> bool:
	var bad := false
	var src := _src("res://scripts/main.gd")
	bad = _check(bad, "hit_count helper", src.find("func _hit_count(index: int)") >= 0) or bad
	## Silenced early return must keep Cloud / Hydra gained counters, not force 1.
	bad = _check(
		bad,
		"silence keeps cloud swings",
		_fn_contains(src, "func _hit_count(index: int)", 'if id == "cloud_of_daggers"')
		and _fn_contains(src, "func _hit_count(index: int)", "winded_swings")
	) or bad
	bad = _check(
		bad,
		"silence keeps hydra heads",
		_fn_contains(src, "func _hit_count(index: int)", "hydra_heads")
	) or bad
	bad = _check(
		bad,
		"comment names gained vs passive",
		_fn_contains(src, "func _hit_count(index: int)", "Gained extra attacks")
		and _fn_contains(src, "func _hit_count(index: int)", "Passive multi-hit")
	) or bad
	## Gain paths still silence-gate.
	bad = _check(
		bad,
		"cloud gain silence gate",
		_fn_contains(src, "func _apply_cloud_of_daggers_on_spin", "_is_silenced(")
	) or bad
	bad = _check(
		bad,
		"hydra spin silence gate",
		_fn_contains(src, "func _apply_hydra_on_spin", "_is_silenced(")
	) or bad
	return bad


func _stage(monsters: Array, face_id: String, items: Array = ["shield"]) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, items, false))
	if not str(staged).begins_with("ok"):
		return staged
	main.blk = 40
	main.hp = 12
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main.rng.seed = 42
	main._refresh()
	return staged


func _index_of(card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _silence_seat(ci: int) -> void:
	main._mark_silenced(main.wheel[ci], true)
	main.wheel[ci]["silenced"] = true
	main._stamp_atk_variants()
	main._refresh()


func _case_gained_cloud_keeps_swings() -> void:
	var label := "gained_cloud_keeps_swings"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "cloud_of_daggers")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud missing")
		return
	main.wheel[ci]["winded_swings"] = 4
	main.wheel[ci]["hp"] = 9
	main.wheel[ci]["hp_max"] = 9
	main.wheel[ci]["hp_locked"] = true
	if main._hit_count(ci) != 4:
		_fail(label, "pre-silence hit_count want 4 got %d" % main._hit_count(ci))
		return
	var pre_var: Dictionary = main._atk_variant(ci)
	if int(pre_var.get("n", 0)) != 4:
		_fail(label, "pre-silence atk_variant n want 4 got %s" % str(pre_var.get("n")))
		return
	_silence_seat(ci)
	ci = _index_of("cloud_of_daggers")
	if main._hit_count(ci) != 4:
		_fail(label, "silenced hit_count should keep 4 got %d" % main._hit_count(ci))
		return
	var post_var: Dictionary = main._atk_variant(ci)
	if int(post_var.get("n", 0)) != 4:
		_fail(label, "silenced atk_variant must match hit_count (want 4 got %s)" % str(post_var.get("n")))
		return
	_pass(label)


func _case_gained_hydra_keeps_heads() -> void:
	var label := "gained_hydra_keeps_heads"
	var staged: String = _stage(["hydra", "goblin", "wizard", "golem"], "hydra")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("hydra")
	if ci < 0:
		_fail(label, "hydra missing")
		return
	main.wheel[ci]["hydra_heads"] = 2
	if main._hit_count(ci) != 3:
		_fail(label, "pre-silence hit_count want 3 (1+2 heads) got %d" % main._hit_count(ci))
		return
	_silence_seat(ci)
	ci = _index_of("hydra")
	if main._hit_count(ci) != 3:
		_fail(label, "silenced hydra should keep 3 swings got %d" % main._hit_count(ci))
		return
	if int(main._atk_variant(ci).get("n", 0)) != 3:
		_fail(label, "silenced hydra UI n should be 3")
		return
	_pass(label)


func _case_passive_hornet_drops() -> void:
	var label := "passive_hornet_drops"
	var staged: String = _stage(["hornet_swarm", "goblin", "wizard", "golem"], "hornet_swarm")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("hornet_swarm")
	if ci < 0:
		_fail(label, "hornet missing")
		return
	if main._hit_count(ci) != 2:
		_fail(label, "live hornet want 2 got %d" % main._hit_count(ci))
		return
	_silence_seat(ci)
	ci = _index_of("hornet_swarm")
	if main._hit_count(ci) != 1:
		_fail(label, "silenced hornet want 1 got %d" % main._hit_count(ci))
		return
	if int(main._atk_variant(ci).get("n", 0)) != 1:
		_fail(label, "silenced hornet UI n should be 1")
		return
	_pass(label)


func _case_passive_shambling_drops() -> void:
	var label := "passive_shambling_drops"
	var staged: String = _stage(["shambling_mound", "goblin", "wizard", "golem"], "shambling_mound")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("shambling_mound")
	if ci < 0:
		_fail(label, "shambling missing")
		return
	main.wheel[ci]["hp"] = 5
	main.wheel[ci]["hp_max"] = 5
	main.wheel[ci]["hp_locked"] = true
	if main._hit_count(ci) != 5:
		_fail(label, "live shambling want 5 swings got %d" % main._hit_count(ci))
		return
	if not main._self_deconstructs(ci):
		_fail(label, "live shambling should self-deconstruct")
		return
	_silence_seat(ci)
	ci = _index_of("shambling_mound")
	if main._hit_count(ci) != 1:
		_fail(label, "silenced shambling want 1 got %d" % main._hit_count(ci))
		return
	if main._self_deconstructs(ci):
		_fail(label, "silenced shambling must not self-deconstruct")
		return
	_pass(label)


func _case_silence_blocks_cloud_gain() -> void:
	var label := "silence_blocks_cloud_gain"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "goblin")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud missing")
		return
	main.wheel[ci]["winded_swings"] = 3
	_silence_seat(ci)
	Engine.time_scale = 12.0
	main._spin_inflight = true
	var done := {"v": false}
	var wrap := func() -> void:
		await main._apply_cloud_of_daggers_on_spin()
		done["v"] = true
	wrap.call()
	for i in 45 * 60:
		if bool(done.get("v", false)):
			break
		await process_frame
	main._spin_inflight = false
	Engine.time_scale = 1.0
	ci = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud vanished")
		return
	if int(main.wheel[ci].get("winded_swings", 0)) != 3:
		_fail(label, "silenced must not gain swing (got %d)" % int(main.wheel[ci].get("winded_swings", 0)))
		return
	if main._hit_count(ci) != 3:
		_fail(label, "kept swings still count (want 3 got %d)" % main._hit_count(ci))
		return
	_pass(label)
