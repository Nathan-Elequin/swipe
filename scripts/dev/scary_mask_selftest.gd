extends SceneTree
## Scary Mask: Flee + Keep; −1 HP only when Take would kill you; solo Flee OK.
##
## Run: godot --headless --path . --script res://scripts/dev/scary_mask_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "SCARY_MASK_OK"
const FAIL_MARK := "SCARY_MASK_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	failed = _asset_contracts() or failed
	await _case_nonlethal_face_and_use()
	await _case_lethal_face_bleed_then_flee()
	await _case_lethal_fires_hp_loss_listener()
	await _case_lethal_with_block_math()
	await _case_one_hp_lethal_can_kill()
	await _case_solo_monster_flee()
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
	bad = _check(bad, "item_ops_scary_mask", src.find("\"scary_mask\": {\"kind\": \"scary_mask\"}") >= 0) or bad
	bad = _check(bad, "scary_mask_lethal_helper", src.find("func _scary_mask_lethal(") >= 0) or bad
	bad = _check(bad, "match_arm_scary_mask", src.find("## Wave 2: only when Take would kill you. Flee, lose 1 HP, Keep.") >= 0) or bad
	bad = _check(bad, "item_look_scary_mask_unplayable", src.find("if kind == \"scary_mask\" and not bool(view.get(\"can_use\", false)):") >= 0) or bad
	bad = _check(bad, "face_rows_scary_mask", src.find("## Flee + Keep always. −1 HP glyph only while Take would kill you now.") >= 0) or bad
	var arm_i: int = src.find("## Wave 2: only when Take would kill you. Flee, lose 1 HP, Keep.")
	var arm: String = src.substr(arm_i, 1400) if arm_i >= 0 else ""
	var bleed_i: int = arm.find("await _bleed(1)")
	var flee_i: int = arm.find("await _flee_spin()")
	bad = _check(bad, "bleed_before_flee", bleed_i >= 0 and flee_i > bleed_i) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(bad, "item_png_scary_mask", art.find("\"scary_mask\": \"res://assets/dungeon/items/scary_mask.png\"") >= 0) or bad
	bad = _check(bad, "fx_frame_dir_scary_mask", art.find("res://assets/dungeon/fx/items/scary_mask") >= 0) or bad
	bad = _check(bad, "utility_fx_scary_mask", art.find("\"scary_mask\": \"scary_mask_fx\"") >= 0) or bad
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	bad = _check(bad, "sfx_map_scary_mask_use", sfx_map.find("item.use.scary_mask") >= 0 and sfx_map.find("item_use_scary_mask") >= 0) or bad
	bad = _check(bad, "catalog_scary_mask", main.items_by_id.has("scary_mask")) or bad
	if main.items_by_id.has("scary_mask"):
		var card: Dictionary = main.items_by_id["scary_mask"]
		bad = _check(
			bad,
			"catalog_ability",
			str(card.get("ability", "")).find("Flee, Lose 1 HP, and Keep.") >= 0
		) or bad
		bad = _check(bad, "catalog_ops_kind", str((card.get("ops", {}) as Dictionary).get("kind", "")) == "scary_mask") or bad
		bad = _check(bad, "catalog_pool3_tier2", int(card.get("pool", -1)) == 3 and int(card.get("tier", -1)) == 2) or bad
		bad = _check(bad, "catalog_utility", str(card.get("card_color", "")) == "utility") or bad
	return bad


func _asset_contracts() -> bool:
	var bad := false
	bad = _check(bad, "sprite_png", ResourceLoader.exists("res://assets/dungeon/items/scary_mask.png")) or bad
	for i in 6:
		var path := "res://assets/dungeon/fx/items/scary_mask/scary_mask_fx_f%d.png" % i
		bad = _check(bad, "fx_f%d" % i, ResourceLoader.exists(path)) or bad
	bad = _check(bad, "sfx_ogg", ResourceLoader.exists("res://assets/audio/item_use_scary_mask.ogg")) or bad
	## Live load through dungeon art helper (6-frame strip).
	var frames: Array = []
	if main.art != null and main.art.has_method("fx_frames"):
		frames = main.art.fx_frames("scary_mask_fx")
	else:
		var DUNGEON_ART = load("res://scripts/dungeon_art.gd")
		frames = DUNGEON_ART.new().fx_frames("scary_mask_fx")
	bad = _check(bad, "fx_frames_6", frames.size() == 6) or bad
	var util: Array = []
	if main.art != null and main.art.has_method("item_utility_frames"):
		util = main.art.item_utility_frames("scary_mask")
	bad = _check(bad, "utility_frames_6", util.size() == 6) or bad
	return bad


func _stage(monsters: Array, face_id: String) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, ["scary_mask"], false))
	if not str(staged).begins_with("ok"):
		return staged
	main.blk = 0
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


func _uid_mask() -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "scary_mask":
			return int(it.get("uid", -1))
	return -1


func _has_mask() -> bool:
	return _uid_mask() >= 0


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use_mask() -> bool:
	var uid: int = _uid_mask()
	if uid < 0:
		return false
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 40.0)


func _face_icons() -> Array:
	var uid: int = _uid_mask()
	if uid < 0:
		return []
	var it: Dictionary = main._find_item(uid)
	if it.is_empty():
		return []
	var rows: Array = main._face_rows(it, main._item_view(it))
	if rows.is_empty():
		return []
	return rows[0]


func _icon_ids(row: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for g in row:
		if typeof(g) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = g
		var k: String = str(d.get("k", ""))
		if k == "icon":
			out.append(str(d.get("id", "")))
		elif k == "heart":
			out.append("heart:%s" % str(d.get("t", "")))
		else:
			out.append(k)
	return out


func _row_has(row: Array, kind: String, id_or_text: String = "") -> bool:
	for g in row:
		if typeof(g) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = g
		if str(d.get("k", "")) != kind:
			continue
		if id_or_text == "":
			return true
		if kind == "icon" and str(d.get("id", "")) == id_or_text:
			return true
		if kind == "heart" and str(d.get("t", "")) == id_or_text:
			return true
	return false


func _set_face_atk(atk: int) -> void:
	var f: int = main.facing_index
	if f < 0 or f >= main.wheel.size():
		return
	## `_sync_wheel_stats` rewrites innate ATK from catalog — set after sync.
	main._sync_wheel_stats()
	main.wheel[f]["atk"] = atk
	main.wheel[f]["atk_innate"] = atk
	main._refresh()


func _await_fighting(secs: float = 20.0) -> bool:
	## Flee defers `_maybe_auto_spin`; wait until we are facing again.
	var frames: int = int(secs * 60.0)
	for i in frames:
		if str(main.phase) == "fighting" and main.facing_index >= 0 and main.facing_index < main.wheel.size():
			if int(main.wheel[main.facing_index].get("hp", 0)) > 0:
				return true
		await process_frame
	return str(main.phase) == "fighting" and main.facing_index >= 0


func _case_nonlethal_face_and_use() -> void:
	var label := "nonlethal_face_and_use"
	var staged: String = _stage(["goblin", "skeleton", "bandit", "wizard"], "goblin")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 6
	main.blk = 20
	_set_face_atk(3)
	if bool(main._scary_mask_lethal()):
		_fail(label, "should not be lethal with blk 20 vs atk 3")
		return
	var row: Array = _face_icons()
	if _row_has(row, "heart", "−1"):
		_fail(label, "non-lethal should not show −1 HP")
		return
	var it_nl: Dictionary = main._find_item(_uid_mask())
	var view: Dictionary = main._item_view(it_nl)
	if bool(view.get("can_use", true)):
		_fail(label, "Wave 2: Scary Mask should refuse when Take would not kill you")
		return
	var look_nl: Dictionary = main._item_look(it_nl)
	if not bool(look_nl.get("unplayable", false)):
		_fail(label, "non-lethal hotbar look should report unplayable")
		return
	var hp_before: int = main.hp
	var face_before: int = main.facing_index
	Engine.time_scale = 8.0
	if not await _use_mask():
		_fail(label, "use timed out")
		return
	if main.hp != hp_before:
		_fail(label, "HP changed %s → %s (want no loss)" % [hp_before, main.hp])
		return
	if not _has_mask():
		_fail(label, "Scary Mask should stay in hand when refused")
		return
	if main.facing_index != face_before:
		_fail(label, "refused use should not Flee")
		return
	_pass(label)


func _case_lethal_face_bleed_then_flee() -> void:
	var label := "lethal_face_bleed_then_flee"
	var staged: String = _stage(["ogre", "skeleton", "bandit", "wizard"], "ogre")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 4
	main.blk = 0
	_set_face_atk(5)
	if not bool(main._scary_mask_lethal()):
		_fail(label, "want lethal (_incoming_hit %s >= hp %s)" % [main._incoming_hit(), main.hp])
		return
	var it_lethal: Dictionary = main._find_item(_uid_mask())
	var view_lethal: Dictionary = main._item_view(it_lethal)
	if not bool(view_lethal.get("can_use", false)):
		_fail(label, "lethal hotbar view should report can_use")
		return
	var look_lethal: Dictionary = main._item_look(it_lethal)
	if bool(look_lethal.get("unplayable", true)):
		_fail(label, "lethal hotbar look should not be unplayable")
		return
	var row: Array = _face_icons()
	if not (_row_has(row, "icon", "flee") and _row_has(row, "heart", "−1") and _row_has(row, "icon", "retain")):
		_fail(label, "want Flee + −1 + Keep, got %s" % ",".join(_icon_ids(row)))
		return
	## Blood Diamond listener: real HP loss should flip it when present.
	## Stage without diamond; just assert HP drops by 1 and Keep.
	var hp_before: int = main.hp
	Engine.time_scale = 8.0
	if not await _use_mask():
		_fail(label, "use timed out")
		return
	if main.hp != hp_before - 1 and main.hp > 0:
		## If Revival saved from 0, hp may be restored; otherwise expect −1.
		if main.phase != "defeat" and main.hp != hp_before - 1:
			_fail(label, "HP %s want %s (direct −1 before Flee)" % [main.hp, hp_before - 1])
			return
	if main.hp <= 0 and main.phase != "defeat":
		## May still be resolving; allow defeat phase.
		pass
	if main.hp > 0 and not _has_mask():
		_fail(label, "Scary Mask should Keep after lethal Flee")
		return
	_pass(label)


func _case_lethal_fires_hp_loss_listener() -> void:
	var label := "lethal_fires_blood_diamond"
	## Blood Diamond flips to immune on real HP lost — proves `_bleed` / `_note_hp_lost`.
	var staged: String = str(main.qa_staging_fight(["blood_diamond", "skeleton", "bandit", "wizard"], "skeleton", ["scary_mask"], false))
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.blk = 0
	main.hp = 3
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	## Face a hard-hitting skeleton seat; Blood Diamond sits elsewhere.
	var face: int = main.facing_index
	main.wheel[face]["atk"] = 9
	main.wheel[face]["atk_innate"] = 9
	main._sync_wheel_stats()
	main._refresh()
	if not bool(main._scary_mask_lethal()):
		_fail(label, "want lethal for bleed path")
		return
	var diamond_i := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "blood_diamond":
			diamond_i = i
			break
	if diamond_i < 0:
		_fail(label, "Blood Diamond missing from wheel")
		return
	if bool(main.wheel[diamond_i].get("blood_diamond_immune", false)):
		_fail(label, "Blood Diamond already immune before use")
		return
	Engine.time_scale = 8.0
	if not await _use_mask():
		_fail(label, "use timed out")
		return
	if not bool(main.wheel[diamond_i].get("blood_diamond_immune", false)):
		_fail(label, "Blood Diamond should flip after Scary Mask −1 HP bleed")
		return
	_pass(label)


func _case_lethal_with_block_math() -> void:
	var label := "lethal_block_math_toggles_icon"
	var staged: String = _stage(["ogre", "skeleton", "bandit", "wizard"], "ogre")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 3
	main.blk = 0
	_set_face_atk(4)
	## 4 incoming vs 3 HP → lethal, show −1.
	if not bool(main._scary_mask_lethal()):
		_fail(label, "want lethal with blk 0")
		return
	if not _row_has(_face_icons(), "heart", "−1"):
		_fail(label, "lethal face missing −1")
		return
	## Gain Block so Take would no longer kill → icon drops −1.
	main.blk = 10
	main._refresh()
	if bool(main._scary_mask_lethal()):
		_fail(label, "blk 10 should clear lethal")
		return
	if _row_has(_face_icons(), "heart", "−1"):
		_fail(label, "−1 should hide after Block clears lethal")
		return
	var it_safe: Dictionary = main._find_item(_uid_mask())
	if bool(main._item_view(it_safe).get("can_use", true)) or not bool(main._item_look(it_safe).get("unplayable", false)):
		_fail(label, "after Block clears lethal: want can_use false and unplayable true")
		return
	## Drop Block again → −1 returns live.
	main.blk = 0
	main._refresh()
	if not bool(main._scary_mask_lethal()) or not _row_has(_face_icons(), "heart", "−1"):
		_fail(label, "−1 should return when Block clears")
		return
	var it_again: Dictionary = main._find_item(_uid_mask())
	if not bool(main._item_view(it_again).get("can_use", false)) or bool(main._item_look(it_again).get("unplayable", true)):
		_fail(label, "lethal again: want can_use true and unplayable false")
		return
	_pass(label)


func _case_one_hp_lethal_can_kill() -> void:
	var label := "one_hp_lethal_can_kill"
	var staged: String = _stage(["ogre", "skeleton", "bandit", "wizard"], "ogre")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	## Strip Revival so −1 at 1 HP can end the run.
	for it in main.hotbar.duplicate():
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "healing_potion":
			main.hotbar.erase(it)
	main.hp = 1
	main.blk = 0
	_set_face_atk(5)
	if not bool(main._scary_mask_lethal()):
		_fail(label, "want lethal at 1 HP")
		return
	var view: Dictionary = main._item_view(main._find_item(_uid_mask()))
	if not bool(view.get("can_use", false)):
		_fail(label, "should stay playable at 1 HP facing lethal")
		return
	Engine.time_scale = 8.0
	if not await _use_mask():
		_fail(label, "use timed out")
		return
	## Without Revival, bleed to 0 should defeat and skip Flee.
	if main.hp > 0 and main.phase != "defeat":
		_fail(label, "expected death at 0 HP (no Revival); hp=%s phase=%s" % [main.hp, main.phase])
		return
	_pass(label)


func _case_solo_monster_flee() -> void:
	var label := "solo_monster_flee"
	var staged: String = _stage(["ogre"], "ogre")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hp = 4
	main.blk = 0
	## Ogre catalog ATK is 5; force lethal so solo still pays −1 before Flee.
	_set_face_atk(9)
	if not bool(main._scary_mask_lethal()):
		_fail(label, "want lethal solo (incoming %s hp %s)" % [main._incoming_hit(), main.hp])
		return
	var view: Dictionary = main._item_view(main._find_item(_uid_mask()))
	if not bool(view.get("can_use", false)):
		_fail(label, "solo living monster should be playable")
		return
	var hp_before: int = main.hp
	Engine.time_scale = 8.0
	if not await _use_mask():
		_fail(label, "use timed out")
		return
	if main.hp != hp_before - 1 and main.hp > 0:
		_fail(label, "solo lethal should cost 1 HP; hp=%s" % main.hp)
		return
	if main.hp > 0 and not _has_mask():
		_fail(label, "should Keep after solo Flee")
		return
	## Flee leaves Ready with the monster still alive; auto-spin (blocked while
	## logic_qa.busy) is what lands back on them — drive that path explicitly.
	if main.hp > 0:
		if int(main._monsters_left()) != 1:
			_fail(label, "solo Flee should leave exactly 1 living monster, got %s" % main._monsters_left())
			return
		if main.logic_qa != null:
			main.logic_qa.busy = false
		main._flee_random_spin = true
		main._delve_force_spin = true
		var done := {"v": false}
		var wrap := func() -> void:
			await main._maybe_auto_spin()
			done["v"] = true
		wrap.call()
		if not await _await_done(done, 40.0):
			_fail(label, "auto-spin after solo Flee timed out")
			return
		if not await _await_fighting(10.0):
			_fail(label, "auto-spin after solo Flee never reached fighting (phase=%s face=%s)" % [main.phase, main.facing_index])
			return
		if str(main.wheel[main.facing_index].get("card_id", "")) != "ogre":
			_fail(label, "solo Flee should land back on Ogre, got %s" % main.wheel[main.facing_index].get("card_id"))
			return
		if int(main.wheel[main.facing_index].get("hp", 0)) <= 0:
			_fail(label, "landed on a dead seat after solo Flee")
			return
	_pass(label)


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  %s" % name)
		return bad
	print("  FAIL %s" % name)
	return true


func _pass(label: String) -> void:
	print("  ok  %s" % label)


func _fail(label: String, why: String) -> void:
	failed = true
	print("  FAIL %s — %s" % [label, why])


func _finish() -> void:
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
