extends SceneTree
## Gelatinous Cube seating + replacement pick-2 loot (Nathan 2026-12-26).
## When Cube is drawn from the delve deck, the player gets TWO pick-2 loots
## (Cube seating + replacement seating). Direct Enter from an already-seated Cube
## grants Curse + ONE pick-2 for the replacement. Empty deck still grants Cube's
## seating pick-2 then collapses cleanly.
## Run: godot --headless --path . --script res://scripts/dev/gelatinous_cube_seat_selftest.gd
## Expect: GELATINOUS_CUBE_SEAT_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "GELATINOUS_CUBE_SEAT_OK"
const FAIL_MARK := "GELATINOUS_CUBE_SEAT_FAIL"

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	failed = _contracts() or failed
	await _case_delve_draw_cube_two_pick2()
	await _case_delve_draw_cube_only_one_pick2()
	await _case_direct_enter_replacement_one_pick2()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return false
	print("  FAIL ", label)
	failed = true
	return true


func _contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var enter_body: String = _func_body(src, "_maybe_cube_enter_become_item")
	var fill_body: String = _func_body(src, "_fill_delve_hole_run")
	var undo_body: String = _func_body(src, "_undo_invalidate_inflight")
	bad = _check("fill depth flag", src.find("var _fill_delve_hole_depth") >= 0) or bad
	bad = _check("no skip-loot flag", src.find("var _cube_leave_skip_loot_at") < 0) or bad
	bad = _check("defer enter pending", enter_body.find("cube_enter_pending") >= 0) or bad
	bad = _check("enter calls fill_delve_hole", enter_body.find("await _fill_delve_hole(seat)") >= 0) or bad
	bad = _check("enter opens delve_hole", enter_body.find('"delve_hole": true') >= 0) or bad
	bad = _check("no quiet starter refill", enter_body.find('_seat_opener(seat, nid, "starter")') < 0) or bad
	bad = _check("resolve pending after pick", fill_body.find("await _resolve_cube_enter_pending(i)") >= 0) or bad
	bad = _check("already-offered helper", src.find("func _cube_seating_loot_already_offered(") >= 0) or bad
	bad = _check("undo clears fill depth", undo_body.find("_fill_delve_hole_depth = 0") >= 0) or bad
	return bad


func _func_body(src: String, fname: String) -> String:
	var i: int = src.find("func %s" % fname)
	if i < 0:
		return ""
	var nxt: int = src.find("\nfunc ", i + 10)
	if nxt < 0:
		nxt = src.length()
	return src.substr(i, nxt - i)


func _count_id(card_id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			n += 1
	return n


func _non_curse_hand_count() -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "gelatinous_cube_curse":
			continue
		n += 1
	return n


func _stage_hole(deck: Array, hand: Array = ["shield"]) -> int:
	## Stage a plain fight, then open one delve hole with the given deck on top.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", hand):
		return -1
	main.in_delve = true
	main.delve_deck.clear()
	for id in deck:
		main.delve_deck.append(str(id))
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main._fill_delve_pools()
	main._item_hold = false
	main._item_resolve_depth = 0
	main._flushing_holes = false
	main._fill_delve_hole_depth = 0
	## Prefer non-FX hole fill so headless seating stays deterministic.
	ProjectSettings.set_setting("deck_draw_fx/enabled", false)
	main.deck_draw_fx = null
	## Vacate face seat into a delve hole (same shape as a Defeat refill).
	var seat: int = main.facing_index
	if seat < 0 or seat >= main.wheel.size():
		seat = 0
	var slot: String = str(main.wheel[seat].get("slot", "0"))
	main._hole_serial += 1
	main.wheel[seat] = {
		"kind": "empty",
		"slot": slot,
		"delve_hole": true,
		"mimic_gift": false,
		"hole_id": main._hole_serial,
	}
	main.facing_index = -1
	if main.wheel_view != null:
		main.wheel_view.selected_index = -1
		main.wheel_view.facing_index = -1
	main._sync_wheel_stats()
	main._refresh()
	return seat


func _enable_loot_picks() -> void:
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)


func _restore_qa_instant() -> void:
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)


func _case_delve_draw_cube_two_pick2() -> void:
	## Case 1: delve-hole draw of Cube with ogre behind it → Curse + TWO pick-2 items.
	var seat: int = _stage_hole(["gelatinous_cube", "ogre"], ["shield"])
	if seat < 0:
		_check("case1 stage", false)
		return
	_enable_loot_picks()
	var before_hand: int = main.hotbar.size()
	var before_deck: int = main.delve_deck.size()
	var stuck: String = await lib.act(func() -> void: await main._fill_delve_hole(seat), 60.0)
	_restore_qa_instant()
	_check("case1 settled", stuck == "")
	_check("case1 consumed two deck cards", main.delve_deck.size() == before_deck - 2)
	_check("case1 grants curse", _count_id("gelatinous_cube_curse") >= 1)
	_check("case1 seats ogre", seat < main.wheel.size() and str(main.wheel[seat].get("card_id", "")) == "ogre")
	_check("case1 ogre draft pack", seat < main.wheel.size() and str(main.wheel[seat].get("pack_kind", "")) == "draft")
	## shield (1) + curse (1) + two pick-2 loot (2) = +3 over before_hand which was 1 shield.
	_check("case1 hand +3 (curse + two pick-2)", main.hotbar.size() >= before_hand + 3)
	_check("case1 two non-curse loot beyond starter", _non_curse_hand_count() >= 3)
	_check("case1 no softlock hole", not _has_delve_hole())


func _case_delve_draw_cube_only_one_pick2() -> void:
	## Case 2: Cube is the only deck card → Curse + ONE pick-2 (Cube seating), then collapse.
	var seat: int = _stage_hole(["gelatinous_cube"], ["shield"])
	if seat < 0:
		_check("case2 stage", false)
		return
	_enable_loot_picks()
	var before_hand: int = main.hotbar.size()
	var before_n: int = main.wheel.size()
	var stuck: String = await lib.act(func() -> void: await main._fill_delve_hole(seat), 45.0)
	_restore_qa_instant()
	_check("case2 settled", stuck == "")
	_check("case2 deck empty", main.delve_deck.is_empty())
	_check("case2 grants curse", _count_id("gelatinous_cube_curse") >= 1)
	## Cube seating pick-2 only (no replacement): +1 curse +1 loot over shield.
	_check("case2 hand +2 (curse + one pick-2)", main.hotbar.size() >= before_hand + 2)
	_check("case2 collapsed or cleared", main.wheel.size() < before_n or not _has_delve_hole())
	_check("case2 no softlock hole", not _has_delve_hole())
	_check("case2 phase playable", str(main.phase) == "fighting" or str(main.phase) == "ready" or str(main.phase) == "slaying")


func _case_direct_enter_replacement_one_pick2() -> void:
	## Case 3: Cube already on the wheel (opening seat). Direct Enter → Curse + ONE pick-2
	## for the replacement drawn from delve_deck (Cube itself had no hole-fill pick here).
	if not lib.stage(
		["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"],
		"gelatinous_cube",
		["shield"]
	):
		_check("case3 stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append("lich")
	main.delve_deck.append("ogre")
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main._fill_delve_pools()
	main._fill_delve_hole_depth = 0
	ProjectSettings.set_setting("deck_draw_fx/enabled", false)
	main.deck_draw_fx = null
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("case3 seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["cube_enter_pending"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	_enable_loot_picks()
	var before_hand: int = main.hotbar.size()
	var before_deck: int = main.delve_deck.size()
	var stuck: String = await lib.act(func() -> void: await main._maybe_cube_enter_become_item(seat), 45.0)
	_restore_qa_instant()
	_check("case3 settled", stuck == "")
	_check("case3 grants curse", _count_id("gelatinous_cube_curse") >= 1)
	_check("case3 consumed one deck card", main.delve_deck.size() == before_deck - 1)
	_check("case3 seats lich", seat < main.wheel.size() and str(main.wheel[seat].get("card_id", "")) == "lich")
	_check("case3 lich draft pack", seat < main.wheel.size() and str(main.wheel[seat].get("pack_kind", "")) == "draft")
	## shield + curse + one replacement pick-2.
	_check("case3 hand +2 (curse + one pick-2)", main.hotbar.size() >= before_hand + 2)
	_check("case3 no softlock hole", not _has_delve_hole())


func _has_delve_hole() -> bool:
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool(s.get("delve_hole", false)):
			return true
	return false
