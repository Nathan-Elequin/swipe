extends SceneTree
## Bola: always Attack 3, then Silence if they still live with HP less than yours.
##
## Run: godot --headless --path . --script res://scripts/dev/bola_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "BOLA_OK"
const FAIL_MARK := "BOLA_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	await _case_after_hit_less_hp_silences()
	await _case_after_hit_more_hp_no_silence()
	await _case_equal_remaining_no_silence()
	await _case_lethal_no_silence()
	await _case_undo_restores_silence_and_hp()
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
	bad = _check(bad, "item_ops_bola", src.find("\"bola\": {\"kind\": \"bola\", \"n\": 3}") >= 0) or bad
	bad = _check(bad, "bola_outcome_helper", src.find("func _bola_outcome(") >= 0) or bad
	bad = _check(bad, "bola_will_silence", src.find("func _bola_will_silence_after(") >= 0) or bad
	bad = _check(bad, "bola_hit_total_helper", src.find("func _bola_hit_total(") >= 0) or bad
	bad = _check(bad, "can_silence_like_quiet", src.find("func _can_silence_like_quiet(") >= 0) or bad
	bad = _check(bad, "match_arm_bola", src.find("\"bola\":") >= 0 and src.find("_apply_bola_silence") >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(bad, "item_png_bola", art.find("\"bola\": \"res://assets/dungeon/items/bola.png\"") >= 0) or bad
	bad = _check(bad, "item_projectile_bola_spin", art.find("\"bola\": \"bola_spin\"") >= 0) or bad
	bad = _check(bad, "fx_frame_dir_bola", art.find("res://assets/dungeon/fx/items/bola") >= 0) or bad
	bad = _check(bad, "silence_icon_hook", ResourceLoader.exists("res://assets/ui/icons/silence.png")) or bad
	bad = _check(bad, "kw_silence_chip", ResourceLoader.exists("res://assets/ui/keyword/kw_silence.png")) or bad
	bad = _check(bad, "bola_spin_f0", ResourceLoader.exists("res://assets/dungeon/fx/items/bola/bola_spin_f0.png")) or bad
	bad = _check(bad, "bola_tangle_f0", ResourceLoader.exists("res://assets/dungeon/fx/items/bola/bola_tangle_f0.png")) or bad
	bad = _check(bad, "sfx_bola_throw", ResourceLoader.exists("res://assets/audio/item_use_bola.ogg")) or bad
	bad = _check(bad, "sfx_bola_hit_dmg", ResourceLoader.exists("res://assets/audio/item_hit_bola_dmg.ogg")) or bad
	bad = _check(bad, "sfx_bola_hit_silence", ResourceLoader.exists("res://assets/audio/item_hit_bola_silence.ogg")) or bad
	var face := FileAccess.get_file_as_string("res://scripts/item_face.gd")
	bad = _check(bad, "face_silence_path", face.find("res://assets/ui/icons/silence.png") >= 0) or bad
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	bad = _check(bad, "sfx_map_bola_use", sfx_map.find("item.use.bola") >= 0 and sfx_map.find("item_use_bola") >= 0) or bad
	bad = _check(bad, "sfx_map_bola_hit_dmg", sfx_map.find("item.hit.bola_dmg") >= 0) or bad
	bad = _check(bad, "sfx_map_bola_hit_silence", sfx_map.find("item.hit.bola_silence") >= 0) or bad
	var kd := FileAccess.get_file_as_string("res://data/keyword-defs.json")
	bad = _check(
		bad,
		"keyword_silence_body",
		kd.find("\"silence\"") >= 0
		and kd.find("Loses its unique ability for the rest of this Dungeon") >= 0
	) or bad
	bad = _check(bad, "silence_stem", UxStyle.def_id_of("Silence") == "silence" and UxStyle.def_id_of("Silenced") == "silence") or bad
	bad = _check(bad, "catalog_bola", main.items_by_id.has("bola")) or bad
	if main.items_by_id.has("bola"):
		var card: Dictionary = main.items_by_id["bola"]
		bad = _check(bad, "catalog_ability", str(card.get("ability", "")) == "Attack 3, then if the Monster has less HP than you, Silence them.") or bad
		bad = _check(bad, "catalog_ops_n3", int((card.get("ops", {}) as Dictionary).get("n", 0)) == 3) or bad
		bad = _check(bad, "catalog_pool3_tier1", int(card.get("pool", -1)) == 3 and int(card.get("tier", -1)) == 1) or bad
	return bad


func _stage(monsters: Array, face_id: String) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, ["bola"], false))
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
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._refresh()
	return staged


func _uid_bola() -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "bola":
			return int(it.get("uid", -1))
	return -1


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use_bola() -> bool:
	var uid: int = _uid_bola()
	if uid < 0:
		return false
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 30.0)


func _prep_face(hp_now: int) -> int:
	## Ogre can be Silenced (Golem cannot).
	var staged: String = _stage(["ogre", "skeleton", "bandit", "wizard"], "ogre")
	if not str(staged).begins_with("ok"):
		return -1
	var face: int = main.facing_index
	main._sync_wheel_stats()
	## After sync so catalog HP (Ogre 10) does not overwrite the case.
	main.wheel[face]["hp"] = hp_now
	main.wheel[face]["atk"] = 0
	return face


func _case_after_hit_less_hp_silences() -> void:
	var label := "after_hit_less_hp_silences"
	## 8 HP, Attack 3 → 5 remaining, player 6 → Silence.
	var face: int = _prep_face(8)
	if face < 0:
		_fail(label, "staging failed")
		return
	if not bool(main._bola_will_silence_after()):
		_fail(label, "preview should Silence (remain 5 < 6)")
		return
	Engine.time_scale = 8.0
	if not await _use_bola():
		_fail(label, "use timed out")
		return
	if int(main.wheel[face].get("hp", -1)) != 5:
		_fail(label, "HP %s want 5" % main.wheel[face].get("hp"))
		return
	if not bool(main._is_quiet_belled(main.wheel[face])):
		_fail(label, "should Silence after remaining 5 < 6")
		return
	if _uid_bola() >= 0:
		_fail(label, "Bola still in hand after spend")
		return
	_pass(label)


func _case_after_hit_more_hp_no_silence() -> void:
	var label := "after_hit_more_hp_no_silence"
	## 10 HP → 7 remaining, player 6 → no Silence.
	var face: int = _prep_face(10)
	if face < 0:
		_fail(label, "staging failed")
		return
	if bool(main._bola_will_silence_after()):
		_fail(label, "preview should not Silence (remain 7)")
		return
	Engine.time_scale = 8.0
	if not await _use_bola():
		_fail(label, "use timed out")
		return
	if int(main.wheel[face].get("hp", -1)) != 7:
		_fail(label, "HP %s want 7" % main.wheel[face].get("hp"))
		return
	if bool(main._is_quiet_belled(main.wheel[face])):
		_fail(label, "Silenced when remaining 7 >= 6")
		return
	_pass(label)


func _case_equal_remaining_no_silence() -> void:
	var label := "equal_remaining_no_silence"
	## 9 HP → 6 remaining, player 6 → no Silence (strictly less).
	var face: int = _prep_face(9)
	if face < 0:
		_fail(label, "staging failed")
		return
	Engine.time_scale = 8.0
	if not await _use_bola():
		_fail(label, "use timed out")
		return
	if int(main.wheel[face].get("hp", -1)) != 6:
		_fail(label, "HP %s want 6" % main.wheel[face].get("hp"))
		return
	if bool(main._is_quiet_belled(main.wheel[face])):
		_fail(label, "Silenced on equal remaining HP")
		return
	_pass(label)


func _case_lethal_no_silence() -> void:
	var label := "lethal_no_silence"
	var face: int = _prep_face(3)
	if face < 0:
		_fail(label, "staging failed")
		return
	if bool(main._bola_will_silence_after()):
		_fail(label, "lethal preview should not Silence")
		return
	Engine.time_scale = 8.0
	if not await _use_bola():
		_fail(label, "use timed out")
		return
	## Seat may stay as a corpse or the wheel may have moved; do not require Silence.
	if face >= 0 and face < main.wheel.size() and str(main.wheel[face].get("kind", "")) == "monster":
		if bool(main._is_quiet_belled(main.wheel[face])) and int(main.wheel[face].get("hp", 0)) > 0:
			_fail(label, "living Silenced after a lethal 3")
			return
	_pass(label)


func _case_undo_restores_silence_and_hp() -> void:
	var label := "undo_silence_and_hp"
	var face: int = _prep_face(8)
	if face < 0:
		_fail(label, "staging failed")
		return
	main._undo_arm()
	Engine.time_scale = 8.0
	if not await _use_bola():
		_fail(label, "use timed out")
		return
	if not bool(main._is_quiet_belled(main.wheel[face])):
		_fail(label, "pre-undo: not Silenced")
		return
	if int(main.wheel[face].get("hp", -1)) != 5:
		_fail(label, "pre-undo: HP drifted")
		return
	await main._on_undo()
	for i in 20:
		await process_frame
	face = main.facing_index
	if face < 0 or face >= main.wheel.size():
		_fail(label, "facing lost after undo")
		return
	if bool(main._is_quiet_belled(main.wheel[face])):
		_fail(label, "Silence still on after Undo")
		return
	if int(main.wheel[face].get("hp", -1)) < 8:
		_fail(label, "HP after Undo %s — should be back up" % main.wheel[face].get("hp"))
		return
	if _uid_bola() < 0:
		_fail(label, "Bola not restored to hand after Undo")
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
