extends SceneTree
## Barkeep "A Toast!": Heal / Poison drink pick, neighbors, Silence, undo snapshot.
## Run: godot --headless --path . --script res://scripts/dev/barkeep_toast_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "BARKEEP_TOAST_OK"
const FAIL_MARK := "BARKEEP_TOAST_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	await _case_heal_path()
	await _case_poison_path()
	await _case_skip_dead_neighbor()
	await _case_silence_skips()
	await _case_undo_restores_prompt()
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


func _stage_toast(wheel: Array, hand: Array = []) -> String:
	var staged: String = str(main.qa_staging_fight(wheel, "barkeep", hand, false))
	if not str(staged).begins_with("ok"):
		return staged
	main.in_delve = true
	main.hp = 4
	main.blk = 0
	main.player_poison = 0
	main.phase = "fighting"
	main._spin_inflight = true
	main._move_busy = false
	main._walker_busy = true
	if main.logic_qa != null:
		main.logic_qa.busy = true
	Engine.time_scale = 8.0
	main._refresh()
	return "ok"


func _run_ask() -> void:
	main._barkeep_ask()
	main._refresh()
	main._undo_arm()


func _pick_drink(drink: String) -> bool:
	if not main._barkeep_toast_open():
		return false
	var uid := -1
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("barkeep_drink", "")) == drink:
			uid = int(it.get("uid", -1))
			break
	if uid < 0:
		return false
	await main._barkeep_pick(uid)
	return true


func _seat(id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _case_heal_path() -> void:
	var label := "heal_path"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	var ogre_i: int = _seat("ogre")
	var gob_i: int = _seat("goblin")
	if ogre_i < 0 or gob_i < 0:
		_fail(label, "missing neighbors")
		return
	main.wheel[ogre_i]["hp"] = 3
	main.wheel[ogre_i]["hp_max"] = 3
	main.wheel[ogre_i]["hp_locked"] = true
	main.wheel[gob_i]["hp"] = 2
	main.wheel[gob_i]["hp_max"] = 2
	main.wheel[gob_i]["hp_locked"] = true
	main.hp = 5
	_run_ask()
	if not main._barkeep_toast_open():
		_fail(label, "toast prompt did not open")
		return
	if not await _pick_drink("heal"):
		_fail(label, "could not pick heal drink")
		return
	if int(main.hp) != 6:
		_fail(label, "player heal should cap at 6, got %s" % main.hp)
		return
	if int(main.wheel[ogre_i].get("hp", 0)) != 6:
		_fail(label, "ogre should overheal to 6, got %s" % main.wheel[ogre_i].get("hp", 0))
		return
	if int(main.wheel[gob_i].get("hp", 0)) != 5:
		_fail(label, "goblin should overheal to 5, got %s" % main.wheel[gob_i].get("hp", 0))
		return
	if int(main.wheel[_seat("barkeep")].get("hp", 0)) != 3:
		_fail(label, "barkeep must not drink (heal self)")
		return
	if main._barkeep_toast_open():
		_fail(label, "toast still open after pick")
		return
	_pass(label)


func _case_poison_path() -> void:
	var label := "poison_path"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	var ogre_i: int = _seat("ogre")
	main.wheel[ogre_i]["poison"] = 0
	main.player_poison = 0
	main.hp = 6
	_run_ask()
	if not await _pick_drink("poison"):
		_fail(label, "could not pick poison drink")
		return
	if int(main.player_poison) != 3:
		_fail(label, "player should hold 3 Poison until next Spin, got %s" % main.player_poison)
		return
	if int(main.hp) != 6:
		_fail(label, "player Poison must not tick immediately, hp=%s" % main.hp)
		return
	if int(main.wheel[ogre_i].get("poison", 0)) != 3:
		_fail(label, "neighbor should keep 3 Poison stacks, got %s" % main.wheel[ogre_i].get("poison", 0))
		return
	if int(main.wheel[_seat("barkeep")].get("poison", 0)) != 0:
		_fail(label, "barkeep must not drink poison")
		return
	_pass(label)


func _case_skip_dead_neighbor() -> void:
	var label := "skip_dead_neighbor"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	var gob_i: int = _seat("goblin")
	var ogre_i: int = _seat("ogre")
	main.wheel[gob_i]["hp"] = 0
	main.wheel[gob_i]["hp_max"] = 1
	main.wheel[gob_i]["hp_locked"] = true
	main.wheel[ogre_i]["hp"] = 4
	main.wheel[ogre_i]["hp_max"] = 4
	main.wheel[ogre_i]["hp_locked"] = true
	main.hp = 3
	_run_ask()
	if not await _pick_drink("heal"):
		_fail(label, "could not pick heal")
		return
	if int(main.wheel[gob_i].get("hp", 0)) != 0:
		_fail(label, "dead neighbor must stay 0 hp, got %s" % main.wheel[gob_i].get("hp", 0))
		return
	if int(main.wheel[ogre_i].get("hp", 0)) != 7:
		_fail(label, "living neighbor should heal to 7, got %s" % main.wheel[ogre_i].get("hp", 0))
		return
	_pass(label)


func _case_silence_skips() -> void:
	var label := "silence_skips"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	var face: int = main.facing_index
	main.wheel[face]["silenced"] = true
	_run_ask()
	if main._barkeep_toast_open():
		_fail(label, "silenced Barkeep must skip the toast prompt")
		return
	var drinks := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("barkeep_drink", "")) != "":
			drinks += 1
	if drinks != 0:
		_fail(label, "silenced ask left drink tiles in hand (%s)" % drinks)
		return
	_pass(label)


func _case_undo_restores_prompt() -> void:
	var label := "undo_restores_prompt"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	main.hp = 4
	_run_ask()
	if not main._barkeep_toast_open():
		_fail(label, "prompt missing before snap")
		return
	var snap: Dictionary = main._capture_run()
	if str(snap.get("pending_feed", {}).get("kind", "")) != "barkeep_toast":
		_fail(label, "undo snapshot missing barkeep_toast pending_feed")
		return
	if not await _pick_drink("heal"):
		_fail(label, "pick failed")
		return
	if main._barkeep_toast_open():
		_fail(label, "prompt should clear after pick")
		return
	main._restore_run(snap)
	main._refresh()
	if not main._barkeep_toast_open():
		_fail(label, "restoring snapshot did not restore toast prompt")
		return
	if int(main.hp) != 4:
		_fail(label, "restore should rewind player heal, hp=%s" % main.hp)
		return
	_pass(label)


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
