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
	await _case_choice_ui_matches_hired_hand()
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


func _await_layout_frames(n: int = 4) -> void:
	## Tree + layout/process frames so hotbar CHOICE / toss-pick paint settles.
	for _i in n:
		await process_frame
	if main != null and main.get_tree() != null:
		await main.get_tree().process_frame


func _drink_uids() -> Dictionary:
	var out := {"heal": -1, "poison": -1}
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var drink: String = str(it.get("barkeep_drink", ""))
		if drink == "heal" or drink == "poison":
			out[drink] = int(it.get("uid", -1))
	return out


func _hotbar_card(uid: int) -> Control:
	if main.has_method("_hotbar_card_by_uid"):
		return main._hotbar_card_by_uid(uid)
	return null


func _case_choice_ui_matches_hired_hand() -> void:
	## After ask + layout frames: same pending_feed / toss-pick CHOICE path as Hired Hand bribe.
	var label := "choice_ui_hired_hand"
	var st: String = await _stage_toast(["goblin", "barkeep", "ogre"], ["shield", "net"])
	if not st.begins_with("ok"):
		_fail(label, "staging failed: %s" % st)
		return
	_run_ask()
	await _await_layout_frames(6)
	if not main._barkeep_toast_open():
		_fail(label, "toast prompt did not open")
		return
	if not main._toss_pick_mode():
		_fail(label, "Barkeep toast must use Hired Hand toss-pick mode")
		return
	if str(main.pending_feed.get("kind", "")) != "barkeep_toast":
		_fail(label, "pending_feed kind should be barkeep_toast")
		return
	var drinks: Dictionary = _drink_uids()
	if int(drinks.heal) < 0 or int(drinks.poison) < 0:
		_fail(label, "Heal 3 and Poison 3 tiles missing from hotbar")
		return
	var allowed: Array = main.pending_feed.get("uids", [])
	if not main._uid_in(allowed, int(drinks.heal)) or not main._uid_in(allowed, int(drinks.poison)):
		_fail(label, "pending_feed uids must list both drinks")
		return
	## Real hand items stay; drinks get CHOICE / toss-pick glow like Hired Hand pay tiles.
	var shield_uid: int = -1
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "shield":
			shield_uid = int(it.get("uid", -1))
			break
	if shield_uid < 0:
		_fail(label, "shield missing from staged hand")
		return
	var heal_card: Control = _hotbar_card(int(drinks.heal))
	var poison_card: Control = _hotbar_card(int(drinks.poison))
	var shield_card: Control = _hotbar_card(shield_uid)
	if heal_card == null or poison_card == null:
		_fail(label, "drink ItemCards missing after layout frames")
		return
	if "_toss_pick" in heal_card and not bool(heal_card.get("_toss_pick")):
		_fail(label, "Heal 3 must paint toss-pick CHOICE like Hired Hand")
		return
	if "_upgrade_offer" in heal_card and not bool(heal_card.get("_upgrade_offer")):
		_fail(label, "Heal 3 must use the Merchant offer plate")
		return
	if "_upgrade_offer" in poison_card and not bool(poison_card.get("_upgrade_offer")):
		_fail(label, "Poison 3 must use the Merchant offer plate")
		return
	if shield_card != null and "_upgrade_offer" in shield_card and bool(shield_card.get("_upgrade_offer")):
		_fail(label, "real hand items must not use the Merchant offer plate during Barkeep")
		return
	if "_toss_pick" in poison_card and not bool(poison_card.get("_toss_pick")):
		_fail(label, "Poison 3 must paint toss-pick CHOICE like Hired Hand")
		return
	if shield_card != null and "_toss_pick" in shield_card and bool(shield_card.get("_toss_pick")):
		_fail(label, "non-drink hand items must not be toss-pick targets")
		return
	## Green Merchant plate hack is gone — toast drinks keep the default hotbar fill.
	var heal_view: Dictionary = main._item_view(main._find_item(int(drinks.heal)))
	var poison_view: Dictionary = main._item_view(main._find_item(int(drinks.poison)))
	if Color(heal_view.get("fill", Color.BLACK)).is_equal_approx(Color("2f5a3a")):
		_fail(label, "Heal 3 still uses the old green Merchant plate fill")
		return
	if Color(poison_view.get("fill", Color.BLACK)).is_equal_approx(Color("2e4a32")):
		_fail(label, "Poison 3 still uses the old green Merchant plate fill")
		return
	if str(heal_view.get("kind", "")) != "HEAL" or str(poison_view.get("kind", "")) != "POISON":
		_fail(label, "drink faces must stay Heal / Poison labels")
		return
	## Soft Hired Hand wheel dim (not Merchant-black).
	if main.wheel_view != null:
		var mod: Color = main.wheel_view.modulate
		if mod.is_equal_approx(Color(0.28, 0.26, 0.24, 1.0)):
			_fail(label, "wheel still uses Merchant dim; want Hired Hand soft dim")
			return
		if not mod.is_equal_approx(Color(0.42, 0.40, 0.38, 1.0)):
			_fail(label, "wheel modulate should match Hired Hand soft dim, got %s" % mod)
			return
	## Pick cleans up the shared choice UI.
	if not await _pick_drink("heal"):
		_fail(label, "could not resolve Heal 3")
		return
	await _await_layout_frames(4)
	if main._barkeep_toast_open() or main._toss_pick_mode():
		_fail(label, "choice UI must clear after pick")
		return
	var leftover := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("barkeep_drink", "")) != "":
			leftover += 1
	if leftover != 0:
		_fail(label, "drink tiles must leave the hotbar after pick (%s left)" % leftover)
		return
	_pass(label)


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
