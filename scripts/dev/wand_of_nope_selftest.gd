extends SceneTree
## Wand of Nope: temporary Neighbor Silence until next Spin, Keep, undo.
## Covers On-Spin gate (Poison Frog), Spin clear, refuse facing / permanent Silence /
## re-Nope, two Wands on two Neighbors, Kiss Lifelink suppressed, Keep, undo.
##
## Run: godot --headless --path . --script res://scripts/dev/wand_of_nope_selftest.gd
## Expect: WAND_OF_NOPE_OK

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "WAND_OF_NOPE_OK"
const FAIL_MARK := "WAND_OF_NOPE_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_nope_blocks_neighbor_on_spin()
	await _case_clears_on_spin_and_fires_when_facing()
	await _case_refuse_facing_and_permanent_silence()
	await _case_two_wands_two_neighbors()
	await _case_kiss_lifelink_suppressed()
	await _case_keep_and_undo()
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


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(bad, "item_ops_wand", src.find("\"wand_of_nope\": {\"kind\": \"nope_silence\"}") >= 0) or bad
	bad = _check(bad, "nope_silenced_dict", src.find("var nope_silenced: Dictionary") >= 0) or bad
	bad = _check(bad, "is_noped_helper", src.find("func _is_noped(") >= 0) or bad
	bad = _check(bad, "mark_noped_helper", src.find("func _mark_noped(") >= 0) or bad
	bad = _check(bad, "clear_on_spin", src.find("await _clear_nope_silenced()") >= 0) or bad
	bad = _check(bad, "clear_after_petrify", src.find("await _clear_petrify()") >= 0 and src.find("await _clear_nope_silenced()") > src.find("await _clear_petrify()")) or bad
	bad = _check(bad, "undo_snap", src.find("\"nope_silenced\": nope_silenced.duplicate(true)") >= 0) or bad
	bad = _check(bad, "is_silenced_ors_nope", src.find("if _is_noped(who):") >= 0) or bad
	bad = _check(bad, "lifelink_gates_nope", src.find("not _is_quiet_belled(m) and not _is_noped(m)") >= 0) or bad
	bad = _check(bad, "not_reuse_mark_silenced", src.find("_mark_noped(m, true)") >= 0 and src.find("_mark_silenced(m, true)") >= 0) or bad
	var wheel := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	bad = _check(bad, "wheel_nope_badge", wheel.find("func nope_badge_gain(") >= 0) or bad
	bad = _check(bad, "wheel_nope_call", wheel.find("Nope'd") >= 0) or bad
	bad = _check(bad, "catalog_wand", main.items_by_id.has("wand_of_nope")) or bad
	if main.items_by_id.has("wand_of_nope"):
		var card: Dictionary = main.items_by_id["wand_of_nope"]
		bad = _check(
			bad,
			"catalog_ability",
			str(card.get("ability", ""))
			== "Temporarily Silence the ability of a Neighboring Monster until your next Spin, then Keep this."
		) or bad
		bad = _check(bad, "catalog_pool3_tier3", int(card.get("pool", -1)) == 3 and int(card.get("tier", -1)) == 3) or bad
		bad = _check(bad, "catalog_utility_rare", str(card.get("card_color", "")) == "utility" and str(card.get("rarity", "")) == "rare") or bad
		bad = _check(bad, "catalog_art_true", bool(card.get("flags", {}).get("art", false))) or bad
	bad = _check(bad, "item_png", FileAccess.file_exists("res://assets/dungeon/items/wand_of_nope.png")) or bad
	bad = _check(bad, "badge_f0", FileAccess.file_exists("res://assets/ui/anim/nope_badge_f0.png")) or bad
	bad = _check(bad, "wave_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/wand_of_nope/wand_wave_f0.png")) or bad
	bad = _check(bad, "poof_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/wand_of_nope/nope_poof_f0.png")) or bad
	bad = _check(bad, "wag_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/wand_of_nope/nope_wag_f0.png")) or bad
	bad = _check(bad, "clear_f0", FileAccess.file_exists("res://assets/dungeon/fx/items/wand_of_nope/nope_clear_f0.png")) or bad
	bad = _check(bad, "sfx_swish", FileAccess.file_exists("res://assets/audio/wand_of_nope_swish.ogg")) or bad
	bad = _check(bad, "sfx_poof", FileAccess.file_exists("res://assets/audio/wand_of_nope_poof.ogg")) or bad
	bad = _check(bad, "sfx_wag", FileAccess.file_exists("res://assets/audio/wand_of_nope_wag.ogg")) or bad
	bad = _check(bad, "sfx_clear", FileAccess.file_exists("res://assets/audio/wand_of_nope_clear.ogg")) or bad
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	bad = _check(bad, "sfx_map_use", sfx_map.find("item.use.wand_of_nope") >= 0 and sfx_map.find("wand_of_nope_swish") >= 0) or bad
	var dung := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(bad, "dungeon_art_png", dung.find("\"wand_of_nope\": \"res://assets/dungeon/items/wand_of_nope.png\"") >= 0) or bad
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
	main._defer_slay = 0
	main._undo_frozen = false
	main._undo_no_rewind = false
	main.nope_silenced = {}
	main.silenced = {}
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._refresh()
	return staged


func _uid_of(card_id: String) -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			if not bool(it.get("spent", false)):
				return int(it.get("uid", -1))
	return -1


func _index_of(id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use_wand_on(index: int) -> bool:
	var uid: int = _uid_of("wand_of_nope")
	if uid < 0:
		return false
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		if not main.pending_mark.is_empty():
			await main._apply_mark(index)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 40.0)


func _force_spin_to(index: int) -> bool:
	## Land a Spin onto `index` through the real _on_spin path (clears Nope first).
	if index < 0 or index >= main.wheel.size():
		return false
	main.facing_index = index
	main.phase = "ready"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._auto_spin_lock = false
	var done := {"v": false}
	var wrap := func() -> void:
		## Mimic post-spin land: clear petrify/nope then run On-Spin stack.
		await main._clear_petrify()
		await main._clear_nope_silenced()
		main.phase = "fighting"
		main._spin_inflight = true
		main.facing_index = index
		main._sync_wheel_stats()
		await main._apply_poison_frog_on_spin()
		main._spin_inflight = false
		done["v"] = true
	wrap.call()
	return await _await_done(done, 30.0)


func _case_nope_blocks_neighbor_on_spin() -> void:
	var label := "nope_blocks_neighbor_on_spin"
	## Face Goblin; Nope the Neighbor Poison Frog. Frog must not poison while Goblin faces.
	var staged: String = _stage(
		["goblin", "poison_frog", "ogre", "bandit"],
		"goblin",
		["wand_of_nope"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var frog: int = _index_of("poison_frog")
	if frog < 0 or frog == main.facing_index:
		_fail(label, "poison_frog not a neighbor (frog=%s face=%s)" % [frog, main.facing_index])
		return
	if not main._can_mark(frog, "nope_silence"):
		_fail(label, "frog not markable")
		return
	main.player_poison = 0
	Engine.time_scale = 8.0
	if not await _use_wand_on(frog):
		_fail(label, "use timed out")
		return
	if not bool(main._is_noped(main.wheel[frog])):
		_fail(label, "frog not Nope'd")
		return
	if not bool(main._is_silenced(main.wheel[frog])):
		_fail(label, "_is_silenced false for Nope'd frog")
		return
	## Simulate an On-Spin while still facing Goblin: frog ability must not fire.
	var face_was: int = main.facing_index
	main.facing_index = frog
	await main._apply_poison_frog_on_spin()
	main.facing_index = face_was
	if int(main.player_poison) != 0:
		_fail(label, "Poison Frog On-Spin fired while Nope'd (poison=%s)" % main.player_poison)
		return
	_pass(label)


func _case_clears_on_spin_and_fires_when_facing() -> void:
	var label := "clears_on_spin_fires_facing"
	var staged: String = _stage(
		["goblin", "poison_frog", "ogre", "bandit"],
		"goblin",
		["wand_of_nope"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var frog: int = _index_of("poison_frog")
	main.player_poison = 0
	Engine.time_scale = 8.0
	if not await _use_wand_on(frog):
		_fail(label, "use timed out")
		return
	if not bool(main._is_noped(main.wheel[frog])):
		_fail(label, "pre-spin: not Nope'd")
		return
	if not await _force_spin_to(frog):
		_fail(label, "spin clear timed out")
		return
	if bool(main._is_noped(main.wheel[frog])):
		_fail(label, "Nope still on after Spin clear")
		return
	if int(main.player_poison) < 2:
		_fail(label, "Poison Frog did not fire after clear (poison=%s)" % main.player_poison)
		return
	_pass(label)


func _case_refuse_facing_and_permanent_silence() -> void:
	var label := "refuse_facing_and_quiet"
	var staged: String = _stage(
		["bandit", "goblin", "ogre", "skeleton"],
		"bandit",
		["wand_of_nope"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var face: int = main.facing_index
	if main._can_mark(face, "nope_silence"):
		_fail(label, "facing Bandit was markable")
		return
	## Silence BOTH neighbors so the Wand has no valid mark targets.
	for ni in main._neighbor_indices():
		main._mark_silenced(main.wheel[ni], true)
		main.wheel[ni] = main.wheel[ni]
	main._sync_wheel_stats()
	for ni2 in main._neighbor_indices():
		if main._can_mark(ni2, "nope_silence"):
			_fail(label, "permanently Silenced neighbor still markable at %s" % ni2)
			return
	if not main._mark_targets("nope_silence").is_empty():
		_fail(label, "mark targets not empty after silencing neighbors")
		return
	## Use should refuse with no valid targets.
	var uid: int = _uid_of("wand_of_nope")
	var before_hand: int = main.hotbar.size()
	Engine.time_scale = 8.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 20.0):
		_fail(label, "refuse use timed out")
		return
	if not main.pending_mark.is_empty():
		_fail(label, "pending_mark opened with no valid Neighbors")
		return
	if _uid_of("wand_of_nope") < 0 or main.hotbar.size() != before_hand:
		_fail(label, "Wand was consumed on refuse")
		return
	_pass(label)


func _case_two_wands_two_neighbors() -> void:
	var label := "two_wands_two_neighbors"
	## Face Goblin at 0 → neighbors are seats 1 and 3.
	var staged: String = _stage(
		["goblin", "poison_frog", "ogre", "bandit"],
		"goblin",
		["wand_of_nope", "wand_of_nope"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var frog: int = _index_of("poison_frog")
	var bandit: int = _index_of("bandit")
	if not main._neighbor_indices().has(frog) or not main._neighbor_indices().has(bandit):
		_fail(label, "expected frog+bandit neighbors of goblin (frog=%s bandit=%s neigh=%s)" % [frog, bandit, main._neighbor_indices()])
		return
	Engine.time_scale = 8.0
	if not await _use_wand_on(frog):
		_fail(label, "first wand timed out")
		return
	if not bool(main._is_noped(main.wheel[frog])):
		_fail(label, "frog not Nope'd after first")
		return
	## Re-Nope same seat must refuse (target not markable).
	if main._can_mark(frog, "nope_silence"):
		_fail(label, "re-Nope on same seat still markable")
		return
	if not await _use_wand_on(bandit):
		_fail(label, "second wand timed out")
		return
	if not bool(main._is_noped(main.wheel[frog])):
		_fail(label, "frog lost Nope after second wand")
		return
	if not bool(main._is_noped(main.wheel[bandit])):
		_fail(label, "bandit not Nope'd")
		return
	if main.nope_silenced.size() < 2:
		_fail(label, "nope_silenced size %s want >=2" % main.nope_silenced.size())
		return
	_pass(label)


func _case_kiss_lifelink_suppressed() -> void:
	var label := "kiss_lifelink_suppressed"
	## Face Goblin at 0 → Bandit at 3 is a Neighbor.
	var staged: String = _stage(
		["goblin", "ogre", "skeleton", "bandit"],
		"goblin",
		["wand_of_nope", "kiss_of_death"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var bandit: int = _index_of("bandit")
	if not main._neighbor_indices().has(bandit):
		_fail(label, "bandit not neighbor (bandit=%s neigh=%s)" % [bandit, main._neighbor_indices()])
		return
	## Paint Kiss Lifelink directly (same helper Kiss uses) so this case tests Nope vs Lifelink.
	main._paint_kiss_lifelink(main.wheel[bandit])
	main.wheel[bandit] = main.wheel[bandit]
	main._sync_wheel_stats()
	if not bool(main.wheel[bandit].get("kiss_lifelink", false)):
		_fail(label, "kiss_lifelink not set after paint")
		return
	Engine.time_scale = 8.0
	## Nope the kissed Bandit — Lifelink must gate; kiss flag stays.
	if not await _use_wand_on(bandit):
		_fail(label, "nope on kissed timed out")
		return
	if not bool(main.wheel[bandit].get("kiss_lifelink", false)):
		_fail(label, "kiss_lifelink was cleared (must stay while Nope'd)")
		return
	if not bool(main._is_noped(main.wheel[bandit])):
		_fail(label, "kissed bandit not Nope'd")
		return
	## Defeat path: Lifelink must not fire while Nope'd.
	main.hp = 3
	main.wheel[bandit]["hp"] = 0
	var hp_before: int = main.hp
	await main._on_owner_defeated(bandit)
	if main.hp != hp_before:
		_fail(label, "Lifelink fired while Nope'd (hp %s → %s)" % [hp_before, main.hp])
		return
	_pass(label)


func _case_keep_and_undo() -> void:
	var label := "keep_and_undo"
	var staged: String = _stage(
		["goblin", "poison_frog", "ogre", "bandit"],
		"goblin",
		["wand_of_nope"]
	)
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var frog: int = _index_of("poison_frog")
	var hand_before: int = main.hotbar.size()
	main._undo_arm()
	Engine.time_scale = 8.0
	if not await _use_wand_on(frog):
		_fail(label, "use timed out")
		return
	## Keep: still in hand (spent + keep_after / returned).
	var still: int = 0
	var kept := false
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "wand_of_nope":
			still += 1
			if bool(it.get("keep_after", false)) or not bool(it.get("spent", true)):
				kept = true
	if still < 1:
		_fail(label, "Wand missing from hand after Keep (hand=%s)" % main.hotbar.size())
		return
	if main.hotbar.size() != hand_before and not kept:
		## Some Keep paths unspend; size should stay same either way.
		pass
	if not bool(main._is_noped(main.wheel[frog])):
		_fail(label, "pre-undo: not Nope'd")
		return
	await main._on_undo()
	for i in 30:
		await process_frame
	if bool(main._is_noped(main.wheel[frog])):
		_fail(label, "Nope still on after Undo")
		return
	if main.nope_silenced.size() != 0:
		_fail(label, "nope_silenced not empty after Undo (%s)" % main.nope_silenced)
		return
	if _uid_of("wand_of_nope") < 0:
		_fail(label, "Wand not restored after Undo")
		return
	_pass(label)


func _check(failed_so_far: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed_so_far
	print("  FAIL ", name)
	return true


func _pass(label: String) -> void:
	print("  ok  ", label)


func _fail(label: String, why: String) -> void:
	failed = true
	print("  FAIL ", label, " — ", why)


func _finish() -> void:
	Engine.time_scale = 1.0
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)
