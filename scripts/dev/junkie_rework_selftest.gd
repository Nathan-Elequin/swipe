extends SceneTree
## Junkie Cheap Habit rework (2026-12-25).
## Discard Common → copy (Recycler path). Over-10 locks Commons. Slay-before-discard.
## Silence / Undo. Art untouched. Zero player-facing "ATK".
##
## Run: godot --headless --path . --script res://scripts/dev/junkie_rework_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "JUNKIE_REWORK_OK"
const FAIL_MARK := "JUNKIE_REWORK_FAIL"
const ABILITY := "When you Discard a Common Item, Gain a copy of it. When you are forced to Discard Items, you may not choose Common Items."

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
	failed = _art_untouched() or failed
	failed = _no_player_facing_atk() or failed
	await _case_discard_common_copies()
	await _case_discard_common_shard_copies()
	await _case_slay_junkie_no_copy()
	await _case_over10_blocks_commons()
	await _case_over10_allows_non_common()
	await _case_all_common_curse_aborts_gain()
	await _case_silence_disables()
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
	bad = _check(bad, "MONSTER_SPECIAL cheap_habit", src.find('"junkie": {"id": "cheap_habit"}') >= 0) or bad
	bad = _check(bad, "junkie_copy_on_discard", src.find("func _junkie_copy_on_discard") >= 0) or bad
	bad = _check(bad, "forced_gain junkie lock", src.find("func _item_blocks_forced_gain_toss") >= 0) or bad
	bad = _check(bad, "reuse recycle_insert_copy", src.find("_recycle_insert_copy(snap)") >= 0 and src.find("func _junkie_copy_on_discard") >= 0) or bad
	bad = _check(bad, "Keep aura comment gone", src.find("## Junkie Hoarder aura: Commons read as Keep") < 0) or bad
	bad = _check(bad, "arm keep retired", src.find("## Retired: Cheap Habit no longer Keeps Commons on Use.") >= 0) or bad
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
	bad = _check(bad, "ability exact", str(found.get("ability", "")) == ABILITY) or bad
	var keywords: Dictionary = cat.get("keywords", {})
	bad = _check(bad, "keywords map", str(keywords.get("junkie", "")) == ABILITY) or bad
	return bad


func _art_untouched() -> bool:
	var bad := false
	var art := _src("res://scripts/dungeon_art.gd")
	bad = _check(bad, "MONSTER_PNG junkie", art.find('"junkie": "res://assets/dungeon/extra/junkie.png"') >= 0) or bad
	for path in [
		"res://assets/dungeon/extra/junkie.png",
		"res://assets/dungeon/anim/slash/junkie_slash_f0.png",
		"res://assets/dungeon/anim/wheel/junkie_wheel_idle_f0.png",
		"res://assets/dungeon/ui/junkie_stamp.png",
	]:
		bad = _check(bad, "art exists %s" % path.get_file(), ResourceLoader.exists(path)) or bad
	return bad


func _no_player_facing_atk() -> bool:
	var bad := false
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var found: Dictionary = {}
	for m in (cat_v as Dictionary).get("monsters", []):
		if str((m as Dictionary).get("id", "")) == "junkie":
			found = m as Dictionary
			break
	for field in ["ability", "explainer", "reminder", "log_hint", "call_name"]:
		var text: String = str(found.get(field, ""))
		bad = _check(bad, "no ATK in %s" % field, text.find("ATK") < 0) or bad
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
	main.pending_feed = {}
	main._incoming_gain_uids.clear()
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


func _count_id(card_id: String) -> int:
	var n: int = 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			n += 1
	return n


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
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	await _await_done(done, 30.0)
	Engine.time_scale = 1.0


func _case_discard_common_copies() -> void:
	var label := "discard_common_copies"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var shield: Dictionary = main._find_item(_find_uid("shield"))
	shield["pack_tier"] = 1
	var before: int = _count_id("shield")
	var uid: int = int(shield.get("uid", -1))
	await main._discard_from_hand(uid, false, true)
	var after: int = _count_id("shield")
	if after != before:
		## discarded 1, copied 1 → same count
		pass
	if after != before:
		_fail(label, "want shield count stable (discard+copy), before=%s after=%s" % [before, after])
		return
	if after < 1:
		_fail(label, "no shield after Junkie copy")
		return
	_pass(label)


func _case_discard_common_shard_copies() -> void:
	var label := "discard_common_shard_copies"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["small_shard", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		## small_shard may need manual plant
		staged = _stage(["junkie", "goblin"], "junkie", ["spiked_flail"])
		if not str(staged).begins_with("ok"):
			_fail(label, "staging failed: %s" % staged)
			return
		var shard: Dictionary = main._make_item("small_shard")
		shard["pack_tier"] = 1
		main.hotbar.append(shard)
		main._refresh()
	var uid: int = _find_uid("small_shard")
	if uid < 0:
		_fail(label, "small_shard missing")
		return
	var it: Dictionary = main._find_item(uid)
	it["pack_tier"] = 1
	if not main._item_is_common(it):
		_fail(label, "small_shard not treated as Common")
		return
	var before: int = _count_id("small_shard")
	await main._discard_from_hand(uid, false, true)
	var after: int = _count_id("small_shard")
	if after != before:
		_fail(label, "want shard count stable (discard+copy), before=%s after=%s" % [before, after])
		return
	_pass(label)


func _case_slay_junkie_no_copy() -> void:
	var label := "slay_junkie_no_copy"
	var staged: String = _stage(["junkie"], "junkie", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hotbar.clear()
	var blade: Dictionary = main._make_item("shield")
	blade["ops"] = {"kind": "atk", "n": 9}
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
	## Junkie dead → spent shield discarded → no copy.
	var shields: int = _count_id("shield")
	if shields > 0 and bool(main._find_item(_find_uid("shield")).get("keep_after", false)):
		_fail(label, "old Keep behavior still active")
		return
	## After defeat, spent discard should leave 0 shields (no Cheap Habit copy).
	if shields != 0:
		## Some Keep items / timing may leave spent=false; force discard path check.
		if main._junkie_aura_active():
			_fail(label, "Junkie aura still active after slay")
			return
		## If shield still in hand as Keep leftover, that is also wrong for this rework.
		_fail(label, "expected no shield copy after slaying Junkie, have %s" % shields)
		return
	_pass(label)


func _case_over10_blocks_commons() -> void:
	var label := "over10_blocks_commons"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	## Build a hand of 11: commons + one uncommon.
	main.hotbar.clear()
	for i in 9:
		var c: Dictionary = main._make_item("shield")
		c["pack_tier"] = 1
		main.hotbar.append(c)
	var rare: Dictionary = main._make_item("spiked_flail")
	rare["pack_tier"] = 2
	main.hotbar.append(rare)
	var extra: Dictionary = main._make_item("marble")
	extra["pack_tier"] = 1
	main.hotbar.append(extra)
	main._incoming_gain_uids = [int(extra.get("uid", -1))]
	if not main._junkie_aura_active():
		_fail(label, "Junkie aura off")
		return
	var uids: Array = main._filter_toss_uids(main._hand_all_uids(), true, true)
	for uidv in uids:
		var it: Dictionary = main._find_item(int(uidv))
		if main._item_is_common(it):
			_fail(label, "Common uid %s still tossable under Junkie" % uidv)
			return
	if uids.is_empty():
		_fail(label, "expected non-Common still tossable")
		return
	var rare_uid: int = int(rare.get("uid", -1))
	if not uids.has(rare_uid):
		_fail(label, "non-Common not in toss list")
		return
	## Telegraph helper: locked commons listed for hover.
	var locked: Array = main._junkie_kept_uids()
	## _junkie_kept_uids only when cap discard open — open it.
	main.pending_feed = {"uids": uids, "kind": "forced_gain"}
	locked = main._junkie_kept_uids()
	if locked.is_empty():
		_fail(label, "no locked Commons telegraphed")
		return
	if not main._item_blocks_forced_gain_toss(main._find_item(_find_uid("shield"))):
		_fail(label, "shield not blocked by forced_gain toss")
		return
	main.pending_feed = {}
	_pass(label)


func _case_over10_allows_non_common() -> void:
	var label := "over10_allows_non_common"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["spiked_flail", "shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var flail: Dictionary = main._find_item(_find_uid("spiked_flail"))
	flail["pack_tier"] = 2
	if main._item_blocks_forced_gain_toss(flail):
		_fail(label, "non-Common blocked by Junkie")
		return
	_pass(label)


func _case_all_common_curse_aborts_gain() -> void:
	var label := "all_common_curse_aborts_gain"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.hotbar.clear()
	for i in 10:
		var c: Dictionary = main._make_item("shield")
		c["pack_tier"] = 1
		main.hotbar.append(c)
	## Optional: one curse still blocks.
	if main.items_by_id.has("toll"):
		var curse: Dictionary = main._make_item("toll")
		main.hotbar[0] = curse
	if not main._hand_cannot_admit():
		_fail(label, "hand with only Commons(+curse) should refuse new gains under Junkie")
		return
	var before_n: int = main.hotbar.size()
	## Simulate enforce path: empty toss list → dump incoming only.
	var gain: Dictionary = main._make_item("marble")
	gain["pack_tier"] = 1
	main.hotbar.append(gain)
	main._incoming_gain_uids = [int(gain.get("uid", -1))]
	main._dump_incoming_over_cap()
	if main.hotbar.size() > 10:
		_fail(label, "over-cap not cleaned; size=%s" % main.hotbar.size())
		return
	## Incoming gain should be gone (aborted), Commons remain.
	if _count_id("marble") > 0 and int(gain.get("uid", -1)) == _find_uid("marble"):
		## marble might exist if dump failed
		if main.hotbar.size() > before_n:
			_fail(label, "incoming gain was not aborted")
			return
	_pass(label)


func _case_silence_disables() -> void:
	var label := "silence_disables"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ji: int = _index_of("junkie")
	main._mark_silenced(main.wheel[ji], true)
	if main._junkie_aura_active():
		_fail(label, "aura still active while silenced")
		return
	var shield: Dictionary = main._find_item(_find_uid("shield"))
	shield["pack_tier"] = 1
	var before: int = _count_id("shield")
	await main._discard_from_hand(int(shield.get("uid", -1)), false, true)
	var after: int = _count_id("shield")
	if after != before - 1:
		_fail(label, "silenced Junkie should not copy; before=%s after=%s" % [before, after])
		return
	if main._item_blocks_forced_gain_toss(main._make_item("shield")):
		## make_item may not set pack_tier; stamp and recheck via staged uncommon path
		pass
	var probe: Dictionary = main._make_item("shield")
	probe["pack_tier"] = 1
	if main._item_blocks_forced_gain_toss(probe):
		_fail(label, "silenced Junkie still locks Commons in over-10")
		return
	_pass(label)


func _case_undo_restores() -> void:
	var label := "undo_restores"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var shield: Dictionary = main._find_item(_find_uid("shield"))
	shield["pack_tier"] = 1
	var want: int = _count_id("shield")
	var uid: int = int(shield.get("uid", -1))
	var run_snap: Dictionary = main._capture_run()
	await main._discard_from_hand(uid, false, true)
	if _count_id("shield") == 0:
		_fail(label, "copy failed before undo")
		return
	main._restore_run(run_snap)
	var restored: int = _count_id("shield")
	if restored != want:
		_fail(label, "undo shield count want %s got %s" % [want, restored])
		return
	_pass(label)
