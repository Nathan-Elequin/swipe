extends SceneTree
## Bookworm Paper Cut — Pool 3 Elite: Discard OR non-Keep Item Use drops living
## Bookworm HP by 1 (facing and off-facing). Keep Uses do not. Stacks per leave,
## lethal to 0, Silence blocks, Undo restores.
## Run: godot --headless --path . --script res://scripts/dev/bookworm_selftest.gd
## Expect: BOOKWORM_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "I lose 1 HP each time you Discard an Item."
const OK_MARK := "BOOKWORM_OK"
const FAIL_MARK := "BOOKWORM_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	failed = _catalog_contracts() or failed
	failed = _source_wired() or failed
	failed = _assets_load() or failed
	failed = await _discard_facing_drops_hp() or failed
	failed = await _discard_off_facing_drops_hp() or failed
	failed = await _multiple_discards_stack() or failed
	failed = await _lethal_paper_cut() or failed
	failed = await _silence_blocks() or failed
	failed = await _kiss_silenced_use_does_not_hang() or failed
	failed = await _undo_restores() or failed
	failed = await _use_non_keep_triggers() or failed
	failed = await _use_glass_cannon_shard_triggers() or failed
	failed = await _use_keep_skips() or failed
	failed = await _use_non_keep_undo_restores() or failed
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return false
	print("  FAIL ", name)
	failed = true
	return true


func _fail(label: String, why: String) -> bool:
	print("  FAIL %s — %s" % [label, why])
	failed = true
	return true


func _pass(label: String) -> bool:
	print("  ok  ", label)
	return false


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _face() -> Dictionary:
	var main: Node = lib.main
	return main.wheel[main.facing_index]


func _seat_of(id: String) -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _hand_uid(card_id: String) -> int:
	var main: Node = lib.main
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == card_id and not bool(it.get("spent", false)):
			return int(it.get("uid", -1))
	return -1


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "bookworm":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Bookworm") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Paper Cut") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp12", int(row.get("hp_base", 0)) == 12) or bad
	bad = _check("catalog_atk5", int(row.get("atk_base", 0)) == 5) or bad
	bad = _check("catalog_tier2", int(row.get("tier", 0)) == 2) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("bookworm")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "bookworm":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	bad = _check("will_order", preload("res://scripts/will_rules.gd").line_has("bookworm")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("bookworm", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"bookworm": {"id": "paper_cut"}') >= 0) or bad
	bad = _check("helper_on_discard", src.find("func _apply_bookworm_on_discard(") >= 0) or bad
	bad = _check("toss_hook", src.find("await _apply_bookworm_on_discard()") >= 0 or src.find("await _apply_bookworm_on_discard(1)") >= 0 or src.find("await _apply_bookworm_on_discard") >= 0) or bad
	## Nathan 2026-12-26: non-Keep Item Uses count; the old played=false gate must be gone.
	bad = _check("uses_count_as_discard", src.find("Item Uses do not count") < 0) or bad
	var toss_i: int = src.find("func _toss_item(")
	var toss_end: int = src.find("\nfunc ", toss_i + 10)
	var toss_body: String = src.substr(toss_i, (toss_end - toss_i) if toss_end > toss_i else 4000)
	bad = _check(
		"toss_no_played_gate",
		toss_body.find("if not played and not snap.is_empty():") < 0
		and toss_body.find("_kick_bookworm_paper_cut") >= 0
		and toss_body.find("_bookworm_queued_discards += 1") >= 0
	) or bad
	bad = _check("kick_helper", src.find("func _kick_bookworm_paper_cut(") >= 0) or bad
	bad = _check("can_paper_cut_helper", src.find("func _bookworm_can_paper_cut(") >= 0) or bad
	bad = _check("no_runtime_dev_preload", src.find('preload("res://scripts/dev/') < 0) or bad
	var helper_i: int = src.find("func _apply_bookworm_on_discard(")
	var helper_end: int = src.find("\nfunc ", helper_i + 10)
	var helper_body: String = src.substr(helper_i, (helper_end - helper_i) if helper_end > helper_i else 2400)
	bad = _check("helper_no_ATK_string", helper_body.find('"ATK"') < 0 and helper_body.find(" ATK ") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"bookworm": "res://assets/dungeon/extra/bookworm.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_strike", fam.find('"bookworm": "strike"') >= 0) or bad
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "bookworm":
			row = m
			break
	var flow: String = str(row.get("flow", ""))
	bad = _check("flow_mentions_non_keep_use", flow.find("non-Keep Item Use") >= 0) or bad
	bad = _check("flow_no_old_use_exclusion", flow.find("not a normal Item Use") < 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/bookworm.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_base.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/bookworm_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/bookworm_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_base.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f0.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f1.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f2.png",
		"res://assets/dungeon/anim/slash/bookworm_slash_f3.png",
	]
	bad = _check("art_file_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("asset_%s" % p.get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("bookworm") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _discard_one(card_id: String = "shield") -> bool:
	var main: Node = lib.main
	var uid: int = _hand_uid(card_id)
	if uid < 0:
		return false
	await main._discard_from_hand(uid)
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	return true


func _discard_facing_drops_hp() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger"]
	):
		return _fail("facing", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	var before: int = int(_face().get("hp", 0))
	if before != 12:
		return _fail("facing", "precondition HP want 12 got %s" % before)
	if not await _discard_one("shield"):
		return _fail("facing", "no shield to discard")
	var after: int = int(_face().get("hp", 0))
	if after != 11:
		return _fail("facing", "facing Discard want HP 11 got %s" % after)
	return _pass("discard_facing_drops_1")


func _discard_off_facing_drops_hp() -> bool:
	if not lib.stage(
		["golem", "bookworm", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield", "dagger"]
	):
		return _fail("off", "could not stage")
	var main: Node = lib.main
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("off", "bookworm missing")
	main.wheel[seat]["hp"] = 12
	main.wheel[seat]["hp_max"] = 12
	main.wheel[seat]["atk"] = 5
	main._refresh()
	if not await _discard_one("shield"):
		return _fail("off", "no shield to discard")
	var after: int = int(main.wheel[seat].get("hp", 0))
	if after != 11:
		return _fail("off", "off-facing Discard want HP 11 got %s" % after)
	return _pass("discard_off_facing_drops_1")


func _multiple_discards_stack() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger", "net"]
	):
		return _fail("stack", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	if not await _discard_one("shield"):
		return _fail("stack", "discard 1 failed")
	if not await _discard_one("dagger"):
		return _fail("stack", "discard 2 failed")
	if not await _discard_one("net"):
		return _fail("stack", "discard 3 failed")
	var after: int = int(_face().get("hp", 0))
	if after != 9:
		return _fail("stack", "3 Discards want HP 9 got %s" % after)
	return _pass("multiple_discards_stack")


func _lethal_paper_cut() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("lethal", "could not stage")
	var main: Node = lib.main
	lib.set_face(1, 5)
	if not await _discard_one("shield"):
		return _fail("lethal", "no shield to discard")
	## Death sweep may remove the seat; HP 0 or seat gone both count as clean kill.
	var seat: int = _seat_of("bookworm")
	if seat >= 0:
		var hp_left: int = int(main.wheel[seat].get("hp", 0))
		if hp_left > 0:
			return _fail("lethal", "Bookworm still alive at HP %s" % hp_left)
	return _pass("lethal_paper_cut_kills")


func _silence_blocks() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	if not await _discard_one("shield"):
		return _fail("silence", "no shield to discard")
	var after: int = int(_face().get("hp", 0))
	if after != 12:
		return _fail("silence", "Silenced Bookworm must stay at 12, got %s" % after)
	return _pass("silence_blocks_paper_cut")


## Kiss of Death counts as Silence for Paper Cut. A following non-Keep Use must
## not sit forever in `_toss_item`'s Paper Cut wait (Take / hotbar dead).
func _kiss_silenced_use_does_not_hang() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger"]
	):
		return _fail("kiss_hang", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	var m: Dictionary = main.wheel[main.facing_index]
	if main.has_method("_paint_kiss_lifelink"):
		main._paint_kiss_lifelink(m)
		main.wheel[main.facing_index] = m
	else:
		m["kiss_lifelink"] = true
		main.wheel[main.facing_index] = m
	main._sync_wheel_stats()
	if not bool(main._is_silenced(main.wheel[main.facing_index])):
		return _fail("kiss_hang", "Kiss did not silence Bookworm")
	if not await _use_item("shield"):
		return _fail("kiss_hang", "Shield Use hung or failed after Kiss Silence")
	if bool(main._item_hold) or int(main._item_resolve_depth) > 0 or bool(main._walker_busy):
		return _fail(
			"kiss_hang",
			"leftover locks hold=%s depth=%s walker=%s" % [
				main._item_hold, main._item_resolve_depth, main._walker_busy
			]
		)
	if int(_face().get("hp", 0)) != 12:
		return _fail("kiss_hang", "Kiss-Silenced Bookworm must stay at 12, got %s" % _face().get("hp"))
	return _pass("kiss_silenced_use_does_not_hang")


func _undo_restores() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	if not await _discard_one("shield"):
		return _fail("undo", "no shield to discard")
	if int(_face().get("hp", 0)) != 11:
		return _fail("undo", "precondition want HP 11 got %s" % _face().get("hp"))
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("undo", "Bookworm missing after Undo")
	if int(main.wheel[seat].get("hp", 0)) != 12:
		return _fail("undo", "Undo must restore HP 12, got %s" % main.wheel[seat].get("hp"))
	return _pass("undo_restores_hp")


func _use_item(card_id: String) -> bool:
	var main: Node = lib.main
	var uid: int = _hand_uid(card_id)
	if uid < 0:
		return false
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return false
	## `_use_item` fire-and-forgets `_toss_item`; Paper Cut runs as a sibling
	## coroutine. Wait until it drains so HP asserts are stable.
	if not await _wait_paper_cut_idle():
		return false
	return true


func _wait_paper_cut_idle(secs: float = 12.0) -> bool:
	var main: Node = lib.main
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		var busy: bool = bool(main._bookworm_paper_cut_busy)
		var queued: int = int(main._bookworm_queued_discards)
		if not busy and queued == 0:
			## A couple of quiet frames so a just-queued kick can start.
			var saw_busy := false
			for _i in 8:
				await main.get_tree().process_frame
				if bool(main._bookworm_paper_cut_busy) or int(main._bookworm_queued_discards) > 0:
					saw_busy = true
					break
			if not saw_busy:
				return true
		await main.get_tree().process_frame
	print("  FAIL paper_cut_idle timed out busy=%s queued=%s" % [
		main._bookworm_paper_cut_busy, main._bookworm_queued_discards
	])
	return false


## Non-Keep Item Use (Shield) leaves the hand → Paper Cut −1 HP.
func _use_non_keep_triggers() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield", "dagger"]
	):
		return _fail("use_non_keep", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	if not await _use_item("shield"):
		return _fail("use_non_keep", "Shield Use failed")
	var after: int = int(_face().get("hp", 0))
	if after != 11:
		return _fail("use_non_keep", "Shield Use want HP 11 got %s" % after)
	## Shield must have left the hand (non-Keep).
	if _hand_uid("shield") >= 0:
		return _fail("use_non_keep", "Shield still in hand after Use")
	return _pass("use_non_keep_triggers_paper_cut")


## Glass Cannon Attack then leave: Attack damage first, then Paper Cut −1 if still alive.
func _use_glass_cannon_shard_triggers() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["glass_cannon", "shield"]
	):
		return _fail("use_shard", "could not stage")
	var main: Node = lib.main
	## 12 HP − 8 Attack − 1 Paper Cut = 3, and the card is gone.
	lib.set_face(12, 5)
	if not await _use_item("glass_cannon"):
		return _fail("use_shard", "Glass Cannon Use failed")
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("use_shard", "Bookworm missing after Glass Cannon")
	var after: int = int(main.wheel[seat].get("hp", 0))
	if after != 3:
		return _fail("use_shard", "Glass Cannon Use want HP 3 (8+1) got %s" % after)
	if _hand_uid("glass_cannon") >= 0:
		return _fail("use_shard", "Glass Cannon still in hand after Use")
	return _pass("use_glass_cannon_triggers_paper_cut")


## Keep Item Use stays in hand → Paper Cut does not fire.
## Wand of Nope Keeps without Moving the wheel (unlike Swift Sneaks).
func _use_keep_skips() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["wand_of_nope", "shield"]
	):
		return _fail("use_keep", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	var seat_before: int = _seat_of("bookworm")
	var hp_before: int = int(main.wheel[seat_before].get("hp", 0))
	if not await _use_item("wand_of_nope"):
		return _fail("use_keep", "Wand of Nope Use failed")
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("use_keep", "Bookworm missing after Keep Use")
	var after: int = int(main.wheel[seat].get("hp", 0))
	if after != hp_before:
		return _fail("use_keep", "Keep Use must leave HP %s, got %s" % [hp_before, after])
	if _hand_uid("wand_of_nope") < 0:
		return _fail("use_keep", "Wand of Nope left the hand (expected Keep)")
	return _pass("use_keep_skips_paper_cut")


## Undo after a non-Keep Item Use restores Bookworm HP.
func _use_non_keep_undo_restores() -> bool:
	if not lib.stage(
		["bookworm", "golem", "wizard", "golem", "wizard", "golem"],
		"bookworm",
		["shield"]
	):
		return _fail("use_undo", "could not stage")
	var main: Node = lib.main
	lib.set_face(12, 5)
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	if not await _use_item("shield"):
		return _fail("use_undo", "Shield Use failed")
	if int(_face().get("hp", 0)) != 11:
		return _fail("use_undo", "precondition want HP 11 got %s" % _face().get("hp"))
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var seat: int = _seat_of("bookworm")
	if seat < 0:
		return _fail("use_undo", "Bookworm missing after Undo")
	if int(main.wheel[seat].get("hp", 0)) != 12:
		return _fail("use_undo", "Undo after Use must restore HP 12, got %s" % main.wheel[seat].get("hp"))
	return _pass("use_non_keep_undo_restores")
