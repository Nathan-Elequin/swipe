extends SceneTree
## Junkie (Hoarder) — Keep the used Common, Petrify non-Commons until Spin.
##
## Run: godot --headless --path . --script res://scripts/dev/junkie_hoarder_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "JUNKIE_HOARDER_OK"
const FAIL_MARK := "JUNKIE_HOARDER_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	failed = _catalog_contracts() or failed
	await _case_common_kept_and_petrify()
	await _case_common_that_defeats_junkie_kept()
	await _case_silenced_no_keep()
	await _case_spin_clears_petrify()
	await _case_common_kill_auto_spin_clears_petrify()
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


func _source_contracts() -> bool:
	var bad := false
	var src := _src("res://scripts/main.gd")
	bad = _check(bad, "MONSTER_SPECIAL junkie", src.find('"junkie": {"id": "hoarder"}') >= 0) or bad
	bad = _check(bad, "junkie keep arm", src.find("func _junkie_arm_keep_for_use") >= 0) or bad
	bad = _check(bad, "junkie petrify", src.find("func _junkie_petrify_non_commons") >= 0) or bad
	bad = _check(bad, "on spin after beggar", src.find("await _apply_junkie_on_spin()") >= 0) or bad
	bad = _check(bad, "toss stamps junkie keep", src.find("_junkie_keep_armed and uid == _junkie_keep_uid") >= 0) or bad
	bad = _check(bad, "fight-ending notes common", src.find("await _junkie_note_common_use(it)") >= 0) or bad
	bad = _check(bad, "close fight petrifies before auto-spin", src.find("Petrify from this Common Use must land before the auto-Spin") >= 0) or bad
	var art := _src("res://scripts/dungeon_art.gd")
	bad = _check(bad, "MONSTER_PNG junkie", art.find('"junkie": "res://assets/dungeon/extra/junkie.png"') >= 0) or bad
	return bad


func _catalog_contracts() -> bool:
	var bad := false
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(cat_v) != TYPE_DICTIONARY:
		return _check(bad, "catalog loads", false)
	var cat: Dictionary = cat_v
	var found: Dictionary = {}
	for m in cat.get("monsters", []):
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str((m as Dictionary).get("id", "")) == "junkie":
			found = m as Dictionary
			break
	bad = _check(bad, "catalog junkie exists", not found.is_empty()) or bad
	if found.is_empty():
		return bad
	bad = _check(bad, "name Junkie", str(found.get("name", "")) == "Junkie") or bad
	bad = _check(bad, "call_name Cheap Habit", str(found.get("call_name", "")) == "Cheap Habit") or bad
	bad = _check(bad, "tier 2 Elite", int(found.get("tier", 0)) == 2) or bad
	bad = _check(bad, "pool 3", int(found.get("pool", 0)) == 3) or bad
	bad = _check(bad, "hp 5", int(found.get("hp_base", 0)) == 5) or bad
	bad = _check(bad, "atk 6", int(found.get("atk_base", 0)) == 6) or bad
	var ability: String = str(found.get("ability", ""))
	bad = _check(
		bad,
		"ability exact",
		ability == "When you Use a Common Item, Keep it and Petrify all non-Common Items."
	) or bad
	bad = _check(bad, "explainer Keep/Petrify", str(found.get("explainer", "")).find("Keep") >= 0 and str(found.get("explainer", "")).find("Petrify") >= 0) or bad
	return bad


func _stage(monsters: Array, face_id: String, items: Array) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, items, false))
	if not str(staged).begins_with("ok"):
		return staged
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._junkie_keep_armed = false
	main._junkie_keep_uid = -1
	main.last_common_copy = {}
	main.last_item_copy = {}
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


func _find_uid(card_id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			return int(it.get("uid", -1))
	return -1


func _item_by_uid(uid: int) -> Dictionary:
	return main._find_item(uid)


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use_item_uid(uid: int) -> void:
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	await _await_done(done, 30.0)
	Engine.time_scale = 1.0


func _case_common_kept_and_petrify() -> void:
	var label := "common_kept_and_petrify"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var shield_uid: int = _find_uid("shield")
	var flail_uid: int = _find_uid("spiked_flail")
	if shield_uid < 0 or flail_uid < 0:
		_fail(label, "missing cards")
		return
	await _use_item_uid(shield_uid)
	var it: Dictionary = _item_by_uid(shield_uid)
	if it.is_empty():
		_fail(label, "shield left the hand")
		return
	if not bool(it.get("keep_after", false)):
		_fail(label, "shield keep_after false while Junkie alive")
		return
	var flail: Dictionary = _item_by_uid(flail_uid)
	if flail.is_empty() or not bool(flail.get("petrified", false)):
		_fail(label, "non-Common was not Petrified")
		return
	if str(flail.get("petrify_source", "")) != "junkie":
		_fail(label, "petrify_source want junkie")
		return
	var ji: int = _index_of("junkie")
	if ji >= 0 and int(main.wheel[ji].get("junkie_mark", -1)) >= 0:
		_fail(label, "transform mark should stay off")
		return
	_pass(label)


func _case_common_that_defeats_junkie_kept() -> void:
	var label := "common_defeats_junkie_kept"
	var staged: String = _stage(["junkie"], "junkie", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hotbar.clear()
	var blade: Dictionary = main._make_item("shield")
	blade["ops"] = {"kind": "atk", "n": 3}
	blade["pack_tier"] = 1
	blade["name"] = "Shield"
	blade["card_id"] = "shield"
	main.hotbar.append(blade)
	var ji: int = _index_of("junkie")
	main.wheel[ji]["hp"] = 1
	main.wheel[ji]["atk"] = 0
	main._sync_wheel_stats()
	var uid: int = int(blade.get("uid", -1))
	await _use_item_uid(uid)
	var kept: Dictionary = main._find_item(uid)
	if kept.is_empty():
		_fail(label, "Common left the hand after defeating Junkie")
		return
	if not bool(kept.get("keep_after", false)):
		_fail(label, "Common that Defeated Junkie was not Kept")
		return
	_pass(label)


func _case_silenced_no_keep() -> void:
	var label := "silenced_no_keep"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "quiet_bell"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ji: int = _index_of("junkie")
	main._mark_silenced(main.wheel[ji], true)
	if main._junkie_aura_active():
		_fail(label, "aura still active while silenced")
		return
	var shield_uid: int = _find_uid("shield")
	main._junkie_arm_keep_for_use(main._find_item(shield_uid))
	if main._junkie_keep_armed:
		_fail(label, "Keep armed while Junkie silenced")
		return
	_pass(label)


func _case_spin_clears_petrify() -> void:
	var label := "spin_clears_petrify"
	var staged: String = _stage(["junkie", "goblin"], "goblin", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var flail: Dictionary = main._find_item(_find_uid("spiked_flail"))
	flail["petrified"] = true
	flail["petrify_source"] = "junkie"
	var before_uid: int = int(flail.get("uid", -1))
	await main._clear_petrify()
	var after: Dictionary = main._find_item(before_uid)
	if after.is_empty():
		_fail(label, "flail vanished")
		return
	if bool(after.get("petrified", false)):
		_fail(label, "Spin did not clear Junkie petrify")
		return
	if str(after.get("card_id", "")) != "spiked_flail":
		_fail(label, "Spin must not transform the petrified card")
		return
	_pass(label)


func _case_common_kill_auto_spin_clears_petrify() -> void:
	## Common that Defeats the face while Junkie is elsewhere: Petrify, then the
	## auto-Spin must cleanse it. After the Use finishes, non-Commons are free.
	var label := "common_kill_auto_spin_clears_petrify"
	var staged: String = _stage(["junkie", "bandit"], "bandit", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var flail_uid: int = _find_uid("spiked_flail")
	var shield_uid: int = _find_uid("shield")
	if shield_uid < 0 or flail_uid < 0:
		_fail(label, "missing cards")
		return
	var si: int = _index_of("bandit")
	if si < 0:
		_fail(label, "bandit missing")
		return
	main.wheel[si]["hp"] = 1
	main.wheel[si]["atk"] = 0
	main._sync_wheel_stats()
	var blade: Dictionary = main._find_item(shield_uid)
	blade["ops"] = {"kind": "atk", "n": 3}
	await _use_item_uid(shield_uid)
	var flail: Dictionary = main._find_item(flail_uid)
	if flail.is_empty():
		_fail(label, "flail vanished")
		return
	## QA skips the auto-Spin itself (`_qa_busy`), but `_close_fight_item_use`
	## still Petrifies first. Live Play then `_clear_petrify`s on that Spin.
	if not bool(flail.get("petrified", false)):
		_fail(label, "Common kill did not Petrify before the next Spin")
		return
	if str(flail.get("petrify_source", "")) != "junkie":
		_fail(label, "petrify_source want junkie")
		return
	await main._clear_petrify()
	flail = main._find_item(flail_uid)
	if flail.is_empty() or bool(flail.get("petrified", false)):
		_fail(label, "Spin did not clear Junkie petrify after the Common kill")
		return
	_pass(label)
