extends SceneTree
## Gelatinous Cube leave → replacement seating + pick-2 loot (Nathan 2026-12-26).
## Cube seating loot stays; after jump-to-hotbar the vacated seat uses standard
## delve hole fill (draft seating + pick-2), not quiet starter seating.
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
	await _case_cube_seating_grants_curse()
	await _case_replacement_standard_seat_and_loot()
	await _case_empty_deck_no_softlock()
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
	var fill_body: String = _func_body(src, "_fill_delve_hole")
	var undo_body: String = _func_body(src, "_undo_invalidate_inflight")
	bad = _check("cube leave skip-loot flag", src.find("var _cube_leave_skip_loot_at") >= 0) or bad
	bad = _check("enter calls fill_delve_hole", enter_body.find("await _fill_delve_hole(seat)") >= 0) or bad
	bad = _check("enter opens delve_hole", enter_body.find('"delve_hole": true') >= 0) or bad
	bad = _check("no quiet starter refill", enter_body.find('_seat_opener(seat, nid, "starter")') < 0) or bad
	bad = _check("fill skips outer double loot", fill_body.find("i == _cube_leave_skip_loot_at") >= 0) or bad
	bad = _check("undo clears skip-loot", undo_body.find("_cube_leave_skip_loot_at = -1") >= 0) or bad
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


func _stage_delve(monsters: Array, face: String, items: Array, deck: Array) -> bool:
	if not lib.stage(monsters, face, items):
		return false
	main.in_delve = true
	main.delve_deck.clear()
	for id in deck:
		main.delve_deck.append(str(id))
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main._fill_delve_pools()
	main._cube_leave_skip_loot_at = -1
	main._item_hold = false
	main._item_resolve_depth = 0
	main._flushing_holes = false
	## Prefer non-FX hole fill so headless seating stays deterministic.
	if ProjectSettings.has_setting("deck_draw_fx/enabled"):
		ProjectSettings.set_setting("deck_draw_fx/enabled", false)
	else:
		ProjectSettings.set_setting("deck_draw_fx/enabled", false)
	main.deck_draw_fx = null
	main._refresh()
	return true


func _case_cube_seating_grants_curse() -> void:
	## Seating / Enter still grants the Cube Curse item (original seating loot path).
	if not _stage_delve(
		["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"],
		"gelatinous_cube",
		["shield"],
		["lich", "ogre"]
	):
		_check("seat curse stage", false)
		return
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("seat curse seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	var before: int = _count_id("gelatinous_cube_curse")
	await main._maybe_cube_enter_become_item(seat)
	_check("seating grants curse item", _count_id("gelatinous_cube_curse") == before + 1)
	_check("cube left the wheel", lib.seat_of("gelatinous_cube") < 0 or bool(main.wheel[lib.seat_of("gelatinous_cube")].get("cube_entered", true)))


func _case_replacement_standard_seat_and_loot() -> void:
	## After Cube jumps to hotbar, deck top seats with draft pack (standard seating)
	## and pick-2 runs (qa_instant skips the wait; prove offer by turning it off).
	if not _stage_delve(
		["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"],
		"gelatinous_cube",
		["shield"],
		["lich", "ogre"]
	):
		_check("replace stage", false)
		return
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("replace seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	var before_deck: int = main.delve_deck.size()
	var before_hand: int = main.hotbar.size()
	## Path A (qa_instant): seating + draft pack, no softlock.
	await main._maybe_cube_enter_become_item(seat)
	_check("replace consumed deck top", main.delve_deck.size() == before_deck - 1)
	_check("replace cursed hand", _count_id("gelatinous_cube_curse") >= 1)
	_check("no leftover delve hole", not _has_delve_hole())
	var seated_id: String = str(main.wheel[seat].get("card_id", "")) if seat < main.wheel.size() else ""
	_check("replace seated lich", seated_id == "lich")
	var pack: String = str(main.wheel[seat].get("pack_kind", "")) if seat < main.wheel.size() else ""
	_check("replace uses draft seating not starter", pack == "draft")
	_check("hand grew at least by curse", main.hotbar.size() >= before_hand + 1)

	## Path B: pick-2 actually opens and grants an item (auto-answer the offer).
	if not _stage_delve(
		["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"],
		"gelatinous_cube",
		["shield"],
		["ogre", "lich"]
	):
		_check("loot stage", false)
		return
	seat = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("loot seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)
	before_hand = main.hotbar.size()
	var stuck: String = await lib.act(func() -> void: await main._maybe_cube_enter_become_item(seat), 45.0)
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	_check("loot path settled", stuck == "")
	_check("loot path seated ogre", seat < main.wheel.size() and str(main.wheel[seat].get("card_id", "")) == "ogre")
	## Curse (+1) plus one pick-2 loot (+1) → at least +2 over starting shield.
	_check("pick-2 granted an item", main.hotbar.size() >= before_hand + 2)
	_check("loot path pack draft", seat < main.wheel.size() and str(main.wheel[seat].get("pack_kind", "")) == "draft")


func _case_empty_deck_no_softlock() -> void:
	if not _stage_delve(
		["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"],
		"gelatinous_cube",
		["shield"],
		[]
	):
		_check("empty deck stage", false)
		return
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("empty deck seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	var before_n: int = main.wheel.size()
	var stuck: String = await lib.act(func() -> void: await main._maybe_cube_enter_become_item(seat), 30.0)
	_check("empty deck settled", stuck == "")
	_check("empty deck grants curse", _count_id("gelatinous_cube_curse") >= 1)
	_check("empty deck no softlock hole", not _has_delve_hole())
	## Collapse removes the vacated seat when the deck is empty.
	_check("empty deck collapsed or cleared seat", main.wheel.size() < before_n or (seat < main.wheel.size() and str(main.wheel[seat].get("card_id", "")) != "gelatinous_cube"))
	_check("empty deck phase playable", str(main.phase) == "fighting" or str(main.phase) == "ready" or str(main.phase) == "slaying")


func _has_delve_hole() -> bool:
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool(s.get("delve_hole", false)):
			return true
	return false
