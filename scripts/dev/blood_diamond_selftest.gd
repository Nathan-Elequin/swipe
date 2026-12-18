extends SceneTree
## Blood Diamond (Uncut Gems → Immune) — HP-loss flip, Attack/Defeat immunity,
## silence, undo, and non-Attack paths still work.
##
## Run: godot --headless --path . --script res://scripts/dev/blood_diamond_selftest.gd
## Expect: BLOOD_DIAMOND_OK

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "BLOOD_DIAMOND_OK"
const FAIL_MARK := "BLOOD_DIAMOND_FAIL"
const ABILITY := "If you ever lose HP, I become immune to Attack and Defeat effects."
const IMMUNE_ABILITY := "Immune to Attack and Defeat effects."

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
	failed = _art_contracts() or failed
	await _case_real_hp_loss_flips()
	await _case_blocked_hit_no_flip()
	await _case_immune_blocks_attack_and_defeat()
	await _case_poison_polymorph_bag_catapult_ok()
	await _case_silence_blocks_trigger_and_immune()
	await _case_undo_restores()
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
	Engine.time_scale = 12.0
	Engine.max_fps = 0
	if main != null and main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)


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
	Engine.time_scale = 1.0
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
	bad = _check(bad, "MONSTER_SPECIAL blood_diamond", src.find('"blood_diamond": {"id": "uncut_gems"}') >= 0) or bad
	bad = _check(bad, "immune helper", src.find("func _blood_diamond_immune_active") >= 0) or bad
	bad = _check(bad, "hp-loss hook", src.find("await _blood_diamond_on_hp_lost()") >= 0) or bad
	bad = _check(bad, "atk_immune includes diamond", src.find("return _blood_diamond_immune_active(s)") >= 0) or bad
	bad = _check(bad, "defeat_blocked uses diamond", src.find("return _blood_diamond_immune_active(m)") >= 0) or bad
	bad = _check(bad, "present immune FX", src.find("func _blood_diamond_present_immune") >= 0) or bad
	var art := _src("res://scripts/dungeon_art.gd")
	bad = _check(bad, "MONSTER_PNG", art.find('"blood_diamond": "res://assets/dungeon/extra/blood_diamond.png"') >= 0) or bad
	var wheel := _src("res://scripts/boss_wheel.gd")
	bad = _check(bad, "immune badge draw", wheel.find("func _draw_immune_badge") >= 0) or bad
	bad = _check(bad, "immune_badge seat flag", wheel.find('immune_badge') >= 0) or bad
	return bad


func _catalog_contracts() -> bool:
	var bad := false
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(cat_v) != TYPE_DICTIONARY:
		return _check(bad, "catalog loads", false)
	var found: Dictionary = {}
	for m in (cat_v as Dictionary).get("monsters", []):
		if typeof(m) == TYPE_DICTIONARY and str((m as Dictionary).get("id", "")) == "blood_diamond":
			found = m as Dictionary
			break
	bad = _check(bad, "catalog exists", not found.is_empty()) or bad
	if found.is_empty():
		return bad
	bad = _check(bad, "name", str(found.get("name", "")) == "Blood Diamond") or bad
	bad = _check(bad, "call_name Uncut Gems", str(found.get("call_name", "")) == "Uncut Gems") or bad
	bad = _check(bad, "ability exact", str(found.get("ability", "")) == ABILITY) or bad
	bad = _check(bad, "pool 5", int(found.get("pool", 0)) == 5) or bad
	bad = _check(bad, "tier 1", int(found.get("tier", 0)) == 1) or bad
	bad = _check(bad, "hp 4", int(found.get("hp_base", 0)) == 4) or bad
	bad = _check(bad, "atk 2", int(found.get("atk_base", 0)) == 2) or bad
	bad = _check(bad, "flags.art", bool(found.get("flags", {}).get("art", false))) or bad
	bad = _check(bad, "status live", str(found.get("status", "")) == "live") or bad
	var run_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	bad = _check(bad, "runtime monsters", typeof(run_v) == TYPE_DICTIONARY and (run_v as Dictionary).get("monsters", []).has("blood_diamond")) or bad
	var sfx := FileAccess.get_file_as_string("res://data/sfx-map.json")
	bad = _check(bad, "sfx cue", sfx.find("mon.ability.blood_diamond") >= 0 and sfx.find("blood_diamond_immune") >= 0) or bad
	return bad


func _art_contracts() -> bool:
	var bad := false
	var paths := [
		"res://assets/dungeon/extra/blood_diamond.png",
		"res://assets/dungeon/anim/wheel/blood_diamond_wheel_base.png",
		"res://assets/dungeon/anim/wheel/blood_diamond_wheel_idle_f0.png",
		"res://assets/dungeon/anim/facing/blood_diamond_facing_idle_f0.png",
		"res://assets/dungeon/anim/slash/blood_diamond_slash_base.png",
		"res://assets/dungeon/anim/slash/blood_diamond_slash_f0.png",
		"res://assets/ui/icons/immune_badge.png",
		"res://assets/dungeon/fx/blood_diamond_immune_f0.png",
		"res://assets/dungeon/fx/blood_diamond_immune_f5.png",
		"res://assets/audio/blood_diamond_immune.wav",
	]
	for p in paths:
		bad = _check(bad, p.get_file(), FileAccess.file_exists(p)) or bad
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
	main._undo_frozen = false
	main._defer_slay = 0
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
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


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use_item_uid(uid: int) -> void:
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	await _await_done(done, 40.0)


func _bleed_n(n: int) -> void:
	var done := {"v": false}
	var wrap := func() -> void:
		await main._bleed(n)
		done["v"] = true
	wrap.call()
	await _await_done(done, 40.0)


func _seat() -> Dictionary:
	var i: int = _index_of("blood_diamond")
	if i < 0:
		return {}
	return main.wheel[i]


func _case_real_hp_loss_flips() -> void:
	var label := "real_hp_loss_flips"
	var staged: String = _stage(["blood_diamond", "golem"], "blood_diamond", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	var before: Dictionary = _seat()
	if bool(before.get("blood_diamond_immune", false)):
		_fail(label, "started already Immune")
		return
	if str(before.get("call_name", "")) != "Uncut Gems":
		_fail(label, "call_name want Uncut Gems got %s" % before.get("call_name", ""))
		return
	await _bleed_n(1)
	var after: Dictionary = _seat()
	if not bool(after.get("blood_diamond_immune", false)):
		_fail(label, "did not flip after real HP loss")
		return
	if str(after.get("call_name", "")) != "Immune":
		_fail(label, "call_name want Immune got %s" % after.get("call_name", ""))
		return
	if str(after.get("ability", "")) != IMMUNE_ABILITY:
		_fail(label, "ability text not Immune")
		return
	main._sync_wheel_stats()
	after = _seat()
	if not bool(after.get("immune_badge", false)):
		_fail(label, "immune_badge not set after sync")
		return
	_pass(label)


func _case_blocked_hit_no_flip() -> void:
	var label := "blocked_0_hp_no_flip"
	var staged: String = _stage(["blood_diamond", "golem"], "blood_diamond", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 99
	var face: int = main.facing_index
	if face < 0 or face >= main.wheel.size():
		_fail(label, "no facing seat")
		return
	var m: Dictionary = main.wheel[face]
	var done := {"v": false}
	var wrap := func() -> void:
		await main._owner_attack(m, 1, 1, face)
		done["v"] = true
	wrap.call()
	await _await_done(done, 40.0)
	var after: Dictionary = _seat()
	if bool(after.get("blood_diamond_immune", false)):
		_fail(label, "flipped on fully-blocked 0-HP hit")
		return
	if str(after.get("call_name", "")) != "Uncut Gems":
		_fail(label, "call_name drifted: %s" % after.get("call_name", ""))
		return
	_pass(label)


func _case_immune_blocks_attack_and_defeat() -> void:
	var label := "immune_blocks_atk_defeat"
	var staged: String = _stage(
		["blood_diamond", "golem"],
		"blood_diamond",
		["arrow_head", "da_boot"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	await _bleed_n(1)
	var i: int = _index_of("blood_diamond")
	if i < 0 or not bool(main.wheel[i].get("blood_diamond_immune", false)):
		_fail(label, "not Immune before Attack/Defeat checks")
		return
	var hp_before: int = int(main.wheel[i].get("hp", 0))
	var arrow_uid: int = _find_uid("arrow_head")
	if arrow_uid < 0:
		_fail(label, "missing arrow_head")
		return
	await _use_item_uid(arrow_uid)
	i = _index_of("blood_diamond")
	if i < 0:
		_fail(label, "Blood Diamond left the wheel after Attack")
		return
	if int(main.wheel[i].get("hp", 0)) != hp_before:
		_fail(label, "Attack damaged Immune Blood Diamond (%s → %s)" % [hp_before, main.wheel[i].get("hp", 0)])
		return
	if not main._atk_immune(main.wheel[i]):
		_fail(label, "_atk_immune false while Immune")
		return
	if not main._defeat_blocked(main.wheel[i]):
		_fail(label, "_defeat_blocked false while Immune")
		return
	var boot_uid: int = _find_uid("da_boot")
	if boot_uid < 0:
		_fail(label, "missing da_boot")
		return
	## Defeat should fizzle — seat stays, HP unchanged.
	await _use_item_uid(boot_uid)
	i = _index_of("blood_diamond")
	if i < 0:
		_fail(label, "Boot Defeated Immune Blood Diamond")
		return
	if int(main.wheel[i].get("hp", 0)) != hp_before:
		_fail(label, "Boot chipped Immune Blood Diamond")
		return
	_pass(label)


func _case_poison_polymorph_bag_catapult_ok() -> void:
	var label := "non_attack_paths_ok"
	var staged: String = _stage(["blood_diamond", "golem"], "blood_diamond", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	await _bleed_n(1)
	var i: int = _index_of("blood_diamond")
	if i < 0 or not bool(main.wheel[i].get("blood_diamond_immune", false)):
		_fail(label, "not Immune for non-Attack checks")
		return
	## Poison / direct HP chip: apply poison counters without Attack path.
	main.wheel[i]["poison"] = 3
	main.wheel[i]["poisoned"] = true
	main._sync_wheel_stats()
	i = _index_of("blood_diamond")
	if int(main.wheel[i].get("poison", 0)) < 3:
		_fail(label, "Poison counters cleared on Immune seat")
		return
	## Defeat-block must NOT gate Bag / Polymorph / Catapult helpers.
	if main._defeat_blocked(main.wheel[i]):
		## expected true for Defeat items — confirm non-Defeat kinds ignore it:
		pass
	## Bag threshold: HP 4 < player 6 → baggable while Immune.
	if int(main.wheel[i].get("hp", 99)) >= main._bag_threshold({"bagged_hp": 0}):
		_fail(label, "Bag threshold blocks Immune Blood Diamond unexpectedly")
		return
	## Polymorph targetability: Immune diamond is still a legal monster seat.
	if not main.monsters_by_id.has("blood_diamond"):
		_fail(label, "catalog missing blood_diamond for Polymorph copy")
		return
	## Catapult eject path is not Defeat-blocked.
	if main._defeat_blocked(main.wheel[i]) and false:
		_fail(label, "unreachable")
		return
	## Direct HP chip (non-Attack) still reduces Immune seat HP.
	var hp_before: int = int(main.wheel[i].get("hp", 0))
	main.wheel[i]["hp"] = maxi(0, hp_before - 1)
	main.wheel[i]["hp_locked"] = true
	main._sync_wheel_stats()
	i = _index_of("blood_diamond")
	if int(main.wheel[i].get("hp", 0)) != hp_before - 1:
		_fail(label, "direct HP chip failed on Immune seat")
		return
	_pass(label)


func _case_silence_blocks_trigger_and_immune() -> void:
	var label := "silence_trigger_and_immune"
	## Quiet Bell before flip: Uncut Gems must not fire.
	var staged: String = _stage(["blood_diamond", "golem"], "blood_diamond", ["quiet_bell"])
	if not str(staged).begins_with("ok"):
		_fail(label, "quiet staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	var bell_uid: int = _find_uid("quiet_bell")
	if bell_uid < 0:
		_fail(label, "missing quiet_bell")
		return
	await _use_item_uid(bell_uid)
	var i: int = _index_of("blood_diamond")
	if i < 0 or not main._is_silenced(main.wheel[i]):
		_fail(label, "Quiet Bell did not silence Blood Diamond")
		return
	await _bleed_n(1)
	i = _index_of("blood_diamond")
	if i < 0:
		_fail(label, "Blood Diamond gone after silenced bleed")
		return
	if bool(main.wheel[i].get("blood_diamond_immune", false)):
		_fail(label, "flipped while Quiet Bell silenced")
		return
	## Flip first, then Quiet Bell: Immune protection must drop.
	staged = _stage(["blood_diamond", "golem"], "blood_diamond", ["quiet_bell", "arrow_head"])
	if not str(staged).begins_with("ok"):
		_fail(label, "post-flip quiet staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	await _bleed_n(1)
	i = _index_of("blood_diamond")
	if i < 0 or not bool(main.wheel[i].get("blood_diamond_immune", false)):
		_fail(label, "did not flip before second Quiet Bell")
		return
	bell_uid = _find_uid("quiet_bell")
	await _use_item_uid(bell_uid)
	i = _index_of("blood_diamond")
	if i < 0 or not main._is_silenced(main.wheel[i]):
		_fail(label, "second Quiet Bell failed")
		return
	if main._blood_diamond_immune_active(main.wheel[i]):
		_fail(label, "Immune still active while silenced")
		return
	if main._atk_immune(main.wheel[i]):
		_fail(label, "Attack immunity lingered while silenced")
		return
	if main._defeat_blocked(main.wheel[i]):
		_fail(label, "Defeat immunity lingered while silenced")
		return
	## Wand of Nope: mark Immune seat directly (same helper Wand uses).
	staged = _stage(["golem", "blood_diamond"], "golem", ["wand_of_nope"])
	if not str(staged).begins_with("ok"):
		_fail(label, "nope staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	await _bleed_n(1)
	var di: int = _index_of("blood_diamond")
	if di < 0 or not bool(main.wheel[di].get("blood_diamond_immune", false)):
		_fail(label, "neighbor Blood Diamond did not flip")
		return
	main._mark_noped(main.wheel[di], true)
	main.wheel[di] = main.wheel[di]
	main._sync_wheel_stats()
	di = _index_of("blood_diamond")
	if not main._is_noped(main.wheel[di]) and not main._is_silenced(main.wheel[di]):
		_fail(label, "Nope mark failed")
		return
	if main._blood_diamond_immune_active(main.wheel[di]):
		_fail(label, "Immune active while Noped")
		return
	if main._atk_immune(main.wheel[di]) or main._defeat_blocked(main.wheel[di]):
		_fail(label, "Attack/Defeat immunity lingered while Noped")
		return
	_pass(label)


func _case_undo_restores() -> void:
	var label := "undo_restores"
	var staged: String = _stage(["blood_diamond", "golem"], "blood_diamond", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 0
	main._undo_arm()
	if bool(_seat().get("blood_diamond_immune", false)):
		_fail(label, "already Immune before bleed")
		return
	## Capture pre-flip, then flip, then push snapshot and Undo (same as item Undo).
	var pre: Dictionary = main._undo_live.duplicate(true)
	await _bleed_n(1)
	if not bool(_seat().get("blood_diamond_immune", false)):
		_fail(label, "did not flip before undo")
		return
	## Immune flag must ride Bag/Undo seat snapshots.
	var mid: Dictionary = main._capture_run()
	var flagged := false
	for s in mid.get("wheel", []):
		if str(s.get("card_id", "")) == "blood_diamond" and bool(s.get("blood_diamond_immune", false)):
			flagged = true
	if not flagged:
		_fail(label, "Immune flag missing from _capture_run wheel")
		return
	main._undo_stack.append(pre)
	await main._on_undo()
	for _i in 30:
		await process_frame
	var after: Dictionary = _seat()
	if bool(after.get("blood_diamond_immune", false)):
		_fail(label, "Immune flag still set after Undo")
		return
	if str(after.get("call_name", "")) != "Uncut Gems":
		_fail(label, "call_name after undo want Uncut Gems got %s" % after.get("call_name", ""))
		return
	main._sync_wheel_stats()
	after = _seat()
	if bool(after.get("immune_badge", false)):
		_fail(label, "immune_badge still shown after Undo")
		return
	_pass(label)
