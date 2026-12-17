extends SceneTree
## Junkie (Hoarder) — Keep aura, last-Common tracker, mark, On Spin transform, silence, undo.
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
	await _case_common_kept_while_alive()
	await _case_common_that_defeats_junkie_kept()
	await _case_silenced_no_keep_no_transform()
	await _case_no_common_no_mark_no_transform()
	await _case_spin_transforms_marked()
	await _case_two_junkies()
	await _case_undo_restores_tracker_and_mark()
	await _case_decay_symmetry_layout()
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
	bad = _check(bad, "last_common_copy", src.find("var last_common_copy: Dictionary") >= 0) or bad
	bad = _check(bad, "junkie keep arm", src.find("func _junkie_arm_keep_for_use") >= 0) or bad
	bad = _check(bad, "on spin after beggar", src.find("await _apply_junkie_on_spin()") >= 0) or bad
	bad = _check(bad, "undo captures last_common", src.find('"last_common_copy": last_common_copy.duplicate(true)') >= 0) or bad
	bad = _check(bad, "toss stamps junkie keep", src.find("_junkie_keep_armed and uid == _junkie_keep_uid") >= 0) or bad
	bad = _check(bad, "fight-ending notes common", src.find("await _junkie_note_common_use(it)") >= 0) or bad
	var art := _src("res://scripts/dungeon_art.gd")
	bad = _check(bad, "MONSTER_PNG junkie", art.find('"junkie": "res://assets/dungeon/extra/junkie.png"') >= 0) or bad
	var item := _src("res://scripts/item_card.gd")
	bad = _check(bad, "item_card set_junkie_mark", item.find("func set_junkie_mark") >= 0) or bad
	bad = _check(bad, "item_card play_junkie_pick", item.find("func play_junkie_pick") >= 0) or bad
	bad = _check(bad, "item_card set_junkie_kept", item.find("func set_junkie_kept") >= 0) or bad
	bad = _check(bad, "item_card play_junkie_transform", item.find("func play_junkie_transform") >= 0) or bad
	bad = _check(bad, "item_card set_junkie_warn", item.find("func set_junkie_warn") >= 0) or bad
	bad = _check(bad, "Decay-symmetry sage", item.find("COL_JUNKIE_SAGE") >= 0) or bad
	bad = _check(bad, "Decay-symmetry tin", item.find("COL_JUNKIE_TIN") >= 0) or bad
	bad = _check(bad, "junkie pip slot", item.find("JunkiePip") >= 0) or bad
	bad = _check(bad, "junkie kept badge", item.find("JunkieKeptBadge") >= 0) or bad
	bad = _check(bad, "junkie preview chip", item.find("JunkiePreview") >= 0) or bad
	bad = _check(bad, "stamp A path", item.find("junkie_stamp.png") >= 0) or bad
	bad = _check(bad, "kw junkie mark path", item.find("kw_junkie_mark.png") >= 0) or bad
	bad = _check(bad, "main play_junkie_transform", src.find("func _play_junkie_transform") >= 0) or bad
	bad = _check(bad, "main junkie_pip_tex", src.find("func _junkie_pip_tex") >= 0) or bad
	bad = _check(bad, "main junkie hover chrome", src.find("func _set_junkie_hover_chrome") >= 0) or bad
	bad = _check(bad, "fx junkie dir", art.find("fx/monsters/junkie") >= 0) or bad
	var tele := _src("res://scripts/fx/hover_telegraph.gd")
	bad = _check(bad, "telegraph junkie_links_spec", tele.find("func junkie_links_spec") >= 0) or bad
	bad = _check(bad, "telegraph KEEP color", tele.find("9EC28E") >= 0) or bad
	bad = _check(bad, "telegraph TIN color", tele.find("C8D4E0") >= 0) or bad
	var wheel_src := _src("res://scripts/boss_wheel.gd")
	bad = _check(bad, "wheel junkie seat chrome", wheel_src.find("func _draw_junkie_seat_chrome") >= 0) or bad
	bad = _check(bad, "wheel junkie_aura flag", wheel_src.find("junkie_aura") >= 0) or bad
	var sfx := _src("res://data/sfx-map.json")
	bad = _check(bad, "sfx junkie_pick", sfx.find("junkie_pick") >= 0) or bad
	bad = _check(bad, "sfx junkie_transform", sfx.find("junkie_transform") >= 0) or bad
	bad = _check(bad, "audio junkie_pick.ogg", FileAccess.file_exists("res://assets/audio/junkie_pick.ogg")) or bad
	bad = _check(bad, "audio junkie_transform.ogg", FileAccess.file_exists("res://assets/audio/junkie_transform.ogg")) or bad
	bad = _check(bad, "art stamp", FileAccess.file_exists("res://assets/dungeon/ui/junkie_stamp.png")) or bad
	bad = _check(bad, "art kw junkie mark", FileAccess.file_exists("res://assets/ui/keyword/kw_junkie_mark.png")) or bad
	bad = _check(bad, "art pick f0", FileAccess.file_exists("res://assets/dungeon/fx/monsters/junkie/junkie_pick_f0.png")) or bad
	bad = _check(bad, "art transform f0", FileAccess.file_exists("res://assets/dungeon/fx/monsters/junkie/junkie_transform_f0.png")) or bad
	bad = _check(bad, "no stamp B shipped", not FileAccess.file_exists("res://assets/dungeon/ui/junkie_stamp_B.png")) or bad
	bad = _check(bad, "no kept lock shipped", not FileAccess.file_exists("res://assets/dungeon/ui/junkie_kept_lock.png")) or bad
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
	bad = _check(bad, "call_name Hoarder", str(found.get("call_name", "")) == "Hoarder") or bad
	bad = _check(bad, "tier 2 Elite", int(found.get("tier", 0)) == 2) or bad
	bad = _check(bad, "pool 3", int(found.get("pool", 0)) == 3) or bad
	bad = _check(bad, "hp 5", int(found.get("hp_base", 0)) == 5) or bad
	bad = _check(bad, "atk 6", int(found.get("atk_base", 0)) == 6) or bad
	var ability: String = str(found.get("ability", ""))
	bad = _check(
		bad,
		"ability exact",
		ability == "While I am here, You Keep all Common Items. On Spin, I transform one of your items into a copy of the last Common Item you Used."
	) or bad
	bad = _check(bad, "explainer Keep/Spin voice", str(found.get("explainer", "")).find("Keep") >= 0 and str(found.get("explainer", "")).find("Spin") >= 0) or bad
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


func _case_common_kept_while_alive() -> void:
	var label := "common_kept_while_alive"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var shield_uid: int = _find_uid("shield")
	if shield_uid < 0:
		_fail(label, "no shield")
		return
	## Shield is Common (tier 1). Flail is not required here.
	await _use_item_uid(shield_uid)
	var it: Dictionary = _item_by_uid(shield_uid)
	if it.is_empty():
		_fail(label, "shield left the hand")
		return
	if not bool(it.get("keep_after", false)) and not bool(it.get("spent", false)):
		_fail(label, "shield not spent/kept")
		return
	if not bool(it.get("keep_after", false)):
		_fail(label, "shield keep_after false while Junkie alive")
		return
	if main.last_common_copy.is_empty() or str(main.last_common_copy.get("card_id", "")) != "shield":
		_fail(label, "last_common_copy not shield")
		return
	var ji: int = _index_of("junkie")
	if ji < 0 or int(main.wheel[ji].get("junkie_mark", -1)) < 0:
		_fail(label, "Junkie did not mark after Common use")
		return
	_pass(label)


func _case_common_that_defeats_junkie_kept() -> void:
	var label := "common_defeats_junkie_kept"
	## Use a Common Attack strong enough to kill Junkie (6 ATK needs more — use Sai? Shield is blk.
	## Arrow Head / boot — use throwing_knife? Simpler: stage Junkie at 1 HP, use a Common ATK item.
	var staged: String = _stage(["junkie"], "junkie", ["shield"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	## Give a Common ATK via mint: spiked_flail is often higher tier. Prefer sai (tier 1 if present).
	var common_atk := ""
	for cand in ["sai", "shield", "smoke_bomb"]:
		if main.items_by_id.has(cand) and int(main.items_by_id[cand].get("tier", 0)) == 1:
			common_atk = cand
			break
	## Force a lethal Common: mint dagger-like via hotbar replace with a recipe ATK item.
	## Use `_deal` path: set Junkie HP to 1, give player a Common with atk ops.
	main.hotbar.clear()
	var blade: Dictionary = main._make_item("shield")
	## Override to a simple ATK 3 Common so it can kill a 1-HP Junkie when we set ops.
	blade["ops"] = {"kind": "atk", "n": 3}
	blade["pack_tier"] = 1
	blade["name"] = "Shield"
	blade["card_id"] = "shield"
	main.hotbar.append(blade)
	var ji: int = _index_of("junkie")
	main.wheel[ji]["hp"] = 1
	main.wheel[ji]["atk"] = 0
	main._sync_wheel_stats()
	main.last_common_copy = {}
	var uid: int = int(blade.get("uid", -1))
	## Capture epoch before use; fight may end.
	await _use_item_uid(uid)
	var kept: Dictionary = main._find_item(uid)
	if kept.is_empty():
		## Still Kept means it stayed in hand — if missing, fail.
		_fail(label, "Common left the hand after defeating Junkie")
		return
	if not bool(kept.get("keep_after", false)):
		_fail(label, "Common that Defeated Junkie was not Kept")
		return
	if main.last_common_copy.is_empty() or str(main.last_common_copy.get("card_id", "")) != "shield":
		_fail(label, "last Common not updated on fight-ending use")
		return
	_pass(label)


func _case_silenced_no_keep_no_transform() -> void:
	var label := "silenced_no_keep_no_transform"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "quiet_bell"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ji: int = _index_of("junkie")
	main._mark_silenced(main.wheel[ji], true)
	main.wheel[ji]["junkie_mark"] = 999
	main.last_common_copy = {"card_id": "shield", "name": "Shield", "pack_tier": 1, "ops": {"kind": "blk", "n": 4}}
	## Keep aura off while silenced.
	if main._junkie_aura_active():
		_fail(label, "aura still active while silenced")
		return
	main._junkie_drop_invalid_owners()
	if int(main.wheel[ji].get("junkie_mark", -1)) >= 0:
		_fail(label, "mark not cleared when silenced")
		return
	var shield_uid: int = _find_uid("shield")
	main._junkie_arm_keep_for_use(main._find_item(shield_uid))
	if main._junkie_keep_armed:
		_fail(label, "Keep armed while Junkie silenced")
		return
	## On Spin should no-op transform while silenced.
	var before: Array = main.hotbar.duplicate(true)
	await main._apply_junkie_on_spin()
	if main.hotbar.size() != before.size():
		_fail(label, "hotbar size changed on silenced Spin")
		return
	if int(main.hotbar[0].get("uid", -1)) != int(before[0].get("uid", -1)):
		_fail(label, "transformed while silenced")
		return
	_pass(label)


func _case_no_common_no_mark_no_transform() -> void:
	var label := "no_common_no_mark_no_transform"
	var staged: String = _stage(["junkie", "goblin"], "goblin", ["spiked_flail", "breastplate"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.last_common_copy = {}
	await main._junkie_remark_all(false)
	var ji: int = _index_of("junkie")
	if int(main.wheel[ji].get("junkie_mark", -1)) >= 0:
		_fail(label, "mark shown with no Common Used")
		return
	var before_uids: Array = []
	for it in main.hotbar:
		before_uids.append(int(it.get("uid", -1)))
	await main._apply_junkie_on_spin()
	var after_uids: Array = []
	for it2 in main.hotbar:
		after_uids.append(int(it2.get("uid", -1)))
	if before_uids != after_uids:
		_fail(label, "Spin transformed with no Common Used")
		return
	_pass(label)


func _case_spin_transforms_marked() -> void:
	var label := "spin_transforms_marked"
	var staged: String = _stage(["junkie", "goblin"], "goblin", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	## Seed last Common + force mark onto flail.
	main.last_common_copy = main._item_echo_snapshot(main._find_item(_find_uid("shield")))
	main.last_common_copy["pack_tier"] = 1
	var flail_uid: int = _find_uid("spiked_flail")
	var ji: int = _index_of("junkie")
	main.wheel[ji]["junkie_mark"] = flail_uid
	main.set_meta("qa_junkie_uid", flail_uid)
	Engine.time_scale = 12.0
	await main._apply_junkie_on_spin()
	Engine.time_scale = 1.0
	## Flail should be gone; a Shield copy should exist with a new uid.
	if _find_uid("spiked_flail") >= 0 and main._find_item(flail_uid).get("card_id", "") == "spiked_flail":
		## Old flail uid must not remain as flail.
		if int(main._find_item(flail_uid).get("uid", -1)) == flail_uid and str(main._find_item(flail_uid).get("card_id", "")) == "spiked_flail":
			_fail(label, "marked flail was not replaced")
			return
	var shields := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "shield":
			shields += 1
	if shields < 2:
		_fail(label, "expected Shield original + transformed copy, got %s" % shields)
		return
	_pass(label)


func _case_two_junkies() -> void:
	var label := "two_junkies"
	var staged: String = _stage(["junkie", "junkie", "goblin"], "goblin", ["shield", "sai", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		## If sai missing, retry with breastplate filler.
		staged = _stage(["junkie", "junkie", "goblin"], "goblin", ["shield", "breastplate", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.last_common_copy = main._item_echo_snapshot(main._find_item(_find_uid("shield")))
	main.last_common_copy["pack_tier"] = 1
	await main._junkie_remark_all(false)
	var marks: Dictionary = {}
	var junkie_count := 0
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) != "junkie":
			continue
		junkie_count += 1
		var mid: int = int(main.wheel[i].get("junkie_mark", -1))
		if mid < 0:
			_fail(label, "Junkie %s has no mark" % i)
			return
		marks[mid] = int(marks.get(mid, 0)) + 1
	if junkie_count < 2:
		_fail(label, "need two Junkies, got %s" % junkie_count)
		return
	## Prefer distinct marks when enough items exist.
	if marks.size() < 2 and main.hotbar.size() >= 2:
		_fail(label, "two Junkies shared a mark with free items available")
		return
	_pass(label)


func _case_decay_symmetry_layout() -> void:
	## Layout: Kept pip/badge and Marked stamp stay clear of the title band.
	var label := "decay_symmetry_layout"
	var staged: String = _stage(["junkie", "goblin"], "junkie", ["shield", "spiked_flail", "helmet"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.last_common_copy = main._item_echo_snapshot(main._find_item(_find_uid("shield")))
	main.last_common_copy["pack_tier"] = 1
	main.last_common_copy["name"] = "Shield"
	var mark_uid: int = _find_uid("spiked_flail")
	var ji: int = _index_of("junkie")
	main.wheel[ji]["junkie_mark"] = mark_uid
	main._sync_wheel_stats()
	main._refresh()
	for _i in 12:
		await process_frame
	if main.hotbar_box == null:
		_fail(label, "no hotbar_box")
		return
	## Title band is the top ~22px of the idle card face.
	const TITLE_BAND := 22.0
	var kept_ok := false
	var mark_ok := false
	for node in main.hotbar_box.get_children():
		if not (node is Control):
			continue
		var card: Control = node
		var uid_n: int = main._control_uid(card)
		if uid_n < 0:
			continue
		var pip: Control = card.find_child("JunkiePip", true, false) as Control
		var badge: Control = card.find_child("JunkieKeptBadge", true, false) as Control
		var stamp: Control = card.find_child("JunkieIcon", true, false) as Control
		var preview: Control = card.find_child("JunkiePreview", true, false) as Control
		if main._junkie_aura_active() and main._item_is_common(main._find_item(uid_n)) and not main._junkie_marked(uid_n):
			if pip == null or not pip.visible:
				_fail(label, "Kept Common missing TL pip uid=%s" % uid_n)
				return
			if badge == null or not badge.visible:
				_fail(label, "Kept Common missing KEPT badge uid=%s" % uid_n)
				return
			if absf(pip.offset_left - 2.0) > 0.5 or absf(pip.offset_top - 2.0) > 0.5:
				_fail(label, "Kept pip not at Decay slot +2,+2 uid=%s" % uid_n)
				return
			if badge.position.y < card.size.y * 0.55:
				_fail(label, "KEPT badge not bottom-anchored uid=%s" % uid_n)
				return
			kept_ok = true
		if main._junkie_marked(uid_n):
			if stamp == null or not stamp.visible:
				_fail(label, "Marked card missing stamp uid=%s" % uid_n)
				return
			if stamp.position.y < TITLE_BAND:
				_fail(label, "Marked stamp still in title band uid=%s y=%s" % [uid_n, stamp.position.y])
				return
			if preview == null or not preview.visible:
				_fail(label, "Marked card missing transform preview uid=%s" % uid_n)
				return
			var lab_n: Label = preview.find_child("Lab", true, false) as Label
			if lab_n == null or (lab_n.text.find("Shield") < 0 and lab_n.text.find("→") < 0):
				_fail(label, "preview chip missing arrow/name uid=%s" % uid_n)
				return
			mark_ok = true
	if not kept_ok:
		_fail(label, "no Kept Common chrome found")
		return
	if not mark_ok:
		_fail(label, "no Marked transform chrome found")
		return
	if not bool(main.wheel[ji].get("junkie_aura", false)):
		_fail(label, "Junkie seat missing junkie_aura")
		return
	if str(main.wheel[ji].get("junkie_copy_id", "")) != "shield":
		_fail(label, "Junkie seat copy id want shield got %s" % main.wheel[ji].get("junkie_copy_id", ""))
		return
	var tele = load("res://scripts/fx/hover_telegraph.gd")
	var spec: Dictionary = tele.junkie_links_spec(
		main.wheel,
		[ji],
		main._junkie_kept_uids(),
		main._junkie_marked_uids(),
		"Shield"
	)
	if (spec.get("entries", []) as Array).is_empty():
		_fail(label, "junkie_links_spec empty")
		return
	var has_keep := false
	var has_mark := false
	for e in spec.get("entries", []):
		if str(e.get("kind", "")) == "junkie_keep":
			has_keep = true
		if str(e.get("kind", "")) == "junkie_mark":
			has_mark = true
	if not has_keep or not has_mark:
		_fail(label, "junkie_links_spec missing keep/mark kinds")
		return
	_pass(label)


func _case_undo_restores_tracker_and_mark() -> void:
	var label := "undo_tracker_and_mark"
	var staged: String = _stage(["junkie", "goblin"], "goblin", ["shield", "spiked_flail"])
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	main.last_common_copy = {"card_id": "shield", "name": "Shield", "pack_tier": 1, "ops": {"kind": "blk", "n": 4}}
	var flail_uid: int = _find_uid("spiked_flail")
	var ji: int = _index_of("junkie")
	main.wheel[ji]["junkie_mark"] = flail_uid
	var snap: Dictionary = main._capture_run()
	## Mutate away from snapshot.
	main.last_common_copy = {}
	main.wheel[ji]["junkie_mark"] = -1
	## Restore via the same fields undo applies.
	main.last_common_copy = main._undo_dup(snap.get("last_common_copy", {}))
	var w: Variant = snap.get("wheel", [])
	if typeof(w) == TYPE_ARRAY:
		main.wheel = (w as Array).duplicate(true)
	if str(main.last_common_copy.get("card_id", "")) != "shield":
		_fail(label, "last_common_copy not restored")
		return
	ji = _index_of("junkie")
	if int(main.wheel[ji].get("junkie_mark", -1)) != flail_uid:
		_fail(label, "junkie_mark not restored from wheel snap")
		return
	_pass(label)
