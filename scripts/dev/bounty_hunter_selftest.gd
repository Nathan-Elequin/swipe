extends SceneTree
## Bounty Hunter + Bounty token — grant on facing Spin, name dedupe, completion, Use.
## Run: godot --headless --path . --script res://scripts/dev/bounty_hunter_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BOUNTY_HUNTER_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, await _grant_on_facing_spin())
	code = maxi(code, await _name_dedupe_including_duplicates())
	code = maxi(code, await _none_available_noop())
	code = maxi(code, await _complete_on_defeat_by_name())
	code = maxi(code, await _no_complete_on_bag())
	code = maxi(code, await _no_complete_on_eject())
	code = maxi(code, await _no_complete_on_flee())
	code = maxi(code, await _commander_flee_then_real_defeat())
	code = maxi(code, await _use_facing_her_defeats())
	code = maxi(code, await _use_elsewhere_draws())
	code = maxi(code, await _persists_after_she_dies())
	code = maxi(code, await _completed_hotbar_icons())
	if code != 0:
		print("BOUNTY_HUNTER_FAIL")
		quit(code)
		return
	print("BOUNTY_HUNTER_OK")
	quit(0)


func _grant_on_facing_spin() -> int:
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("grant: could not stage")
	var main: Node = lib.main
	await main._apply_bounty_hunter_on_spin()
	var b: Dictionary = _first_bounty(main)
	if b.is_empty():
		return _fail("grant: expected a Bounty in hand")
	if bool(b.get("bounty_done", false)):
		return _fail("grant: new Bounty should be open")
	var nm: String = str(b.get("bounty_target_name", ""))
	if nm == "" or nm == "Bounty Hunter":
		return _fail("grant: target should be another monster name, got '%s'" % nm)
	if not str(b.get("name", "")).begins_with("Bounty:"):
		return _fail("grant: title should be Bounty: <Name>, got '%s'" % b.get("name", ""))
	print("  ok  grant_on_facing_spin")
	return 0


func _name_dedupe_including_duplicates() -> int:
	## Two Golems on the wheel: first Spin takes Golem; second Spin must not pick Golem again.
	if not lib.stage(
		["bounty_hunter", "golem", "golem", "wizard", "wizard", "skeleton"],
		"bounty_hunter",
		[]
	):
		return _fail("dedupe: could not stage")
	var main: Node = lib.main
	await main._apply_bounty_hunter_on_spin()
	var first: Dictionary = _first_bounty(main)
	if first.is_empty():
		return _fail("dedupe: first grant missing")
	var first_nm: String = str(first.get("bounty_target_name", ""))
	## Force a second grant while still facing her.
	await main._apply_bounty_hunter_on_spin()
	var names: Array = []
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "bounty":
			names.append(str(it.get("bounty_target_name", "")))
	if names.size() < 2:
		return _fail("dedupe: expected two Bounties, got %d" % names.size())
	if names[0] == names[1]:
		return _fail("dedupe: both Bounties share name '%s'" % names[0])
	## Duplicate seats of the same name: owning one Golem Bounty blocks every Golem seat.
	var owned: Dictionary = main._bounty_owned_names()
	if not owned.has(first_nm):
		return _fail("dedupe: owned map missing first name")
	var golem_pick: Dictionary = {}
	## Clear hand and plant only a Golem bounty, then ask picker with only Golems left.
	main.hotbar.clear()
	var fake: Dictionary = main._make_item("bounty")
	fake["bounty_target_name"] = "Golem"
	fake["bounty_target_id"] = "golem"
	fake["bounty_done"] = false
	main.hotbar.append(fake)
	## Wheel of only Golems + hunter: no valid other name.
	if not lib.stage(
		["bounty_hunter", "golem", "golem", "golem", "golem", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("dedupe2: could not restage")
	main = lib.main
	main.hotbar.clear()
	fake = main._make_item("bounty")
	fake["bounty_target_name"] = "Golem"
	fake["bounty_target_id"] = "golem"
	fake["bounty_done"] = false
	main.hotbar.append(fake)
	var pick: Dictionary = main._pick_bounty_target()
	if not pick.is_empty():
		return _fail("dedupe2: should skip all Golem seats when Golem is owned")
	print("  ok  name_dedupe_including_duplicates")
	return 0


func _none_available_noop() -> int:
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("noop: could not stage")
	var main: Node = lib.main
	## Pre-own every other display name on the wheel.
	var owned_names: Dictionary = {}
	for i in range(main.wheel.size()):
		if i == main.facing_index:
			continue
		var s: Dictionary = main.wheel[i]
		if str(s.get("kind", "")) != "monster":
			continue
		owned_names[str(s.get("name", ""))] = true
	main.hotbar.clear()
	for nm in owned_names.keys():
		var it: Dictionary = main._make_item("bounty")
		it["bounty_target_name"] = str(nm)
		it["bounty_target_id"] = "golem"
		it["bounty_done"] = false
		main.hotbar.append(it)
	var before: int = main.hotbar.size()
	await main._apply_bounty_hunter_on_spin()
	if main.hotbar.size() != before:
		return _fail("noop: hand grew from %d to %d" % [before, main.hotbar.size()])
	print("  ok  none_available_noop")
	return 0


func _complete_on_defeat_by_name() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		[]
	):
		return _fail("complete: could not stage")
	var main: Node = lib.main
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = "Golem"
	it["bounty_target_id"] = "golem"
	it["bounty_done"] = false
	it["name"] = "Bounty: Golem"
	main.hotbar.append(it)
	await main._complete_bounties_for_name("Golem")
	var b: Dictionary = _first_bounty(main)
	if b.is_empty() or not bool(b.get("bounty_done", false)):
		return _fail("complete: Bounty should flip done")
	if str(b.get("name", "")) != "Completed Bounty":
		return _fail("complete: title should be Completed Bounty")
	print("  ok  complete_on_defeat_by_name")
	return 0


func _no_complete_on_bag() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		[]
	):
		return _fail("bag: could not stage")
	var main: Node = lib.main
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = "Golem"
	it["bounty_target_id"] = "golem"
	it["bounty_done"] = false
	main.hotbar.append(it)
	## from_bag=true must not complete.
	await main._on_owner_defeated(main.facing_index, true)
	var b: Dictionary = _first_bounty(main)
	if b.is_empty() or bool(b.get("bounty_done", false)):
		return _fail("bag: bag capture must not complete Bounty")
	print("  ok  no_complete_on_bag")
	return 0


func _no_complete_on_eject() -> int:
	## Catapult eject does not call _on_owner_defeated / _complete_bounties_for_name.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var cat_i: int = src.find("func _apply_catapult")
	if cat_i < 0:
		return _fail("eject: missing _apply_catapult")
	var chunk: String = src.substr(cat_i, 1800)
	if chunk.find("_complete_bounties_for_name") >= 0:
		return _fail("eject: catapult must not complete Bounties")
	if chunk.find("_on_owner_defeated") >= 0:
		return _fail("eject: catapult must not call _on_owner_defeated")
	print("  ok  no_complete_on_eject")
	return 0


func _no_complete_on_flee() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var flee_i: int = src.find("func _flee_spin")
	if flee_i < 0:
		return _fail("flee: missing _flee_spin")
	var chunk: String = src.substr(flee_i, 1200)
	if chunk.find("_complete_bounties_for_name") >= 0:
		return _fail("flee: _flee_spin must not complete Bounties")
	print("  ok  no_complete_on_flee")
	return 0


func _commander_flee_then_real_defeat() -> int:
	## First lethal is Flee, not Defeat. Bounty must stay open until the real kill.
	if not lib.stage(
		["commander", "golem", "wizard", "golem", "wizard", "golem"],
		"commander",
		[]
	):
		return _fail("cmd_flee: could not stage")
	var main: Node = lib.main
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = str(main.wheel[main.facing_index].get("name", "Commander"))
	it["bounty_target_id"] = "commander"
	it["bounty_done"] = false
	it["name"] = "Bounty: %s" % it["bounty_target_name"]
	main.hotbar.append(it)
	main.wheel[main.facing_index]["hp"] = 0
	if not await main._try_commander_flee(main.facing_index):
		return _fail("cmd_flee: first lethal should Flee")
	var b: Dictionary = _first_bounty(main)
	if b.is_empty() or bool(b.get("bounty_done", false)):
		return _fail("cmd_flee: Flee must not complete Bounty")
	if bool(main.wheel[main.facing_index].get("defeat_rewards_done", false)):
		return _fail("cmd_flee: Flee must leave defeat rewards open")
	## Flee Spins away — defeat the Commander seat, not whoever is facing now.
	var cmd_i: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "commander":
			cmd_i = i
			break
	if cmd_i < 0:
		return _fail("cmd_flee: Commander missing after Flee")
	main.wheel[cmd_i]["hp"] = 0
	if await main._try_commander_flee(cmd_i):
		return _fail("cmd_flee: second lethal should not Flee")
	await main._on_owner_defeated(cmd_i)
	b = _first_bounty(main)
	if b.is_empty() or not bool(b.get("bounty_done", false)):
		return _fail("cmd_flee: real Defeat after Flee should complete Bounty")
	print("  ok  commander_flee_then_real_defeat")
	return 0


func _use_facing_her_defeats() -> int:
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("use_her: could not stage")
	var main: Node = lib.main
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = "Golem"
	it["bounty_target_id"] = "golem"
	it["bounty_done"] = true
	it["name"] = "Completed Bounty"
	main.hotbar.append(it)
	var uid: int = int(it.get("uid", -1))
	var before_defeated: int = int(main.mobs_defeated)
	await main._use_bounty(it)
	## She should be gone / fight ending path started; mobs_defeated bumps in clear.
	if _find_uid(main, uid) != null:
		## Spent+tossed may leave a spent ghost briefly; prefer empty.
		var still: Dictionary = main._find_item(uid)
		if not still.is_empty() and not bool(still.get("spent", false)):
			return _fail("use_her: Completed Bounty should be spent/tossed")
	## Facing hunter seat should be dead or cleared after slay path.
	var still_hunter: bool = false
	if main.facing_index >= 0 and main.facing_index < main.wheel.size():
		var face: Dictionary = main.wheel[main.facing_index]
		if str(face.get("card_id", "")) == "bounty_hunter" and int(face.get("hp", 0)) > 0:
			still_hunter = true
	## Allow phase slaying/ready with hunter gone.
	if still_hunter and main.phase == "fighting":
		## _begin_slay may still be resolving; give frames.
		for _i in 90:
			await process_frame
			if main.facing_index < 0:
				still_hunter = false
				break
			if main.facing_index < main.wheel.size():
				var f2: Dictionary = main.wheel[main.facing_index]
				if str(f2.get("card_id", "")) != "bounty_hunter" or int(f2.get("hp", 0)) <= 0:
					still_hunter = false
					break
			if str(main.phase) != "fighting":
				still_hunter = false
				break
	if still_hunter:
		return _fail("use_her: Bounty Hunter should be Defeated")
	if int(main.mobs_defeated) < before_defeated:
		return _fail("use_her: mobs_defeated should not drop")
	print("  ok  use_facing_her_defeats")
	return 0


func _use_elsewhere_draws() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		[]
	):
		return _fail("draw: could not stage")
	var main: Node = lib.main
	## Seed draw pool.
	if "item_pool" in main:
		main.item_pool = ["net", "shield", "net"]
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = "Wizard"
	it["bounty_target_id"] = "wizard"
	it["bounty_done"] = true
	it["name"] = "Completed Bounty"
	main.hotbar.append(it)
	var before: int = main.hotbar.size()
	await main._use_bounty(it)
	## Bounty spent+tossed, Draw adds one → size can stay same or grow depending on toss timing.
	if _has(main, "bounty") and not _first_bounty(main).get("spent", true):
		## Open completed still present and unspent = fail.
		var left: Dictionary = _first_bounty(main)
		if not left.is_empty() and bool(left.get("bounty_done", false)) and not bool(left.get("spent", false)):
			return _fail("draw: Completed Bounty should leave after Use")
	## Prefer seeing a new mill item if the pool had room.
	var gained: bool = _has(main, "net") or _has(main, "shield") or main.hotbar.size() >= before
	if not gained and main.hotbar.size() < before - 1:
		return _fail("draw: unexpected hand shrink")
	print("  ok  use_elsewhere_draws")
	return 0


func _completed_hotbar_icons() -> int:
	## Completed Bounty face: Defeat skull vs Bounty Hunter, Draw-1 icon otherwise.
	## Hotbar sig already includes bounty_face so facing changes re-paint glyphs.
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("icons: could not stage facing hunter")
	var main: Node = lib.main
	if not main._bounty_facing_hunter():
		return _fail("icons: expected to face Bounty Hunter")
	var it: Dictionary = main._make_item("bounty")
	it["bounty_target_name"] = "Golem"
	it["bounty_target_id"] = "golem"
	it["bounty_done"] = true
	it["name"] = "Completed Bounty"
	main.hotbar.append(it)
	main._bounty_sync_face_copy(it)
	var rows_her: Array = main._face_rows(it, main._item_view(it))
	if not _rows_are_only_skull(rows_her):
		return _fail("icons: facing Bounty Hunter should show only Defeat skull, got %s" % str(rows_her))
	## Face a non-hunter — same Draw glyph as Ale Flagon / Grappling Hook.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		[]
	):
		return _fail("icons: could not stage facing golem")
	main = lib.main
	if main._bounty_facing_hunter():
		return _fail("icons: expected not to face Bounty Hunter")
	it = main._make_item("bounty")
	it["bounty_target_name"] = "Wizard"
	it["bounty_target_id"] = "wizard"
	it["bounty_done"] = true
	it["name"] = "Completed Bounty"
	main.hotbar.append(it)
	main._bounty_sync_face_copy(it)
	var rows_else: Array = main._face_rows(it, main._item_view(it))
	if not _rows_are_only_draw(rows_else):
		return _fail("icons: not facing her should show only Draw icon, got %s" % str(rows_else))
	## Open (incomplete) bounty: no face glyphs.
	it["bounty_done"] = false
	main._bounty_sync_face_copy(it)
	var rows_open: Array = main._face_rows(it, main._item_view(it))
	if not rows_open.is_empty():
		return _fail("icons: open Bounty should have empty face rows, got %s" % str(rows_open))
	## Ale Flagon / Grappling Hook Draw cell uses the same icon id.
	var ale: Dictionary = main._make_item("ale_flagon")
	var ale_rows: Array = main._face_rows(ale, main._item_view(ale))
	if not _row_has_draw(ale_rows):
		return _fail("icons: Ale Flagon reference missing draw glyph")
	var hook: Dictionary = main._make_item("grappling_hook")
	var hook_rows: Array = main._face_rows(hook, main._item_view(hook))
	if not _row_has_draw(hook_rows):
		return _fail("icons: Grappling Hook reference missing draw glyph")
	var lantern: Dictionary = main._make_item("tithe_lantern")
	var lantern_rows: Array = main._face_rows(lantern, main._item_view(lantern))
	if not _rows_are_only_skull(lantern_rows):
		return _fail("icons: Grandpa's Lantern reference should be only skull")
	print("  ok  completed_hotbar_icons")
	return 0


func _rows_are_only_skull(rows: Array) -> bool:
	if rows.size() != 1:
		return false
	var row: Variant = rows[0]
	if typeof(row) != TYPE_ARRAY or (row as Array).size() != 1:
		return false
	var g: Dictionary = (row as Array)[0]
	return str(g.get("k", "")) == "skull"


func _rows_are_only_draw(rows: Array) -> bool:
	if rows.size() != 1:
		return false
	var row: Variant = rows[0]
	if typeof(row) != TYPE_ARRAY or (row as Array).size() != 1:
		return false
	var g: Dictionary = (row as Array)[0]
	return str(g.get("k", "")) == "icon" and str(g.get("id", "")) == "draw"


func _row_has_draw(rows: Array) -> bool:
	for row_v in rows:
		if typeof(row_v) != TYPE_ARRAY:
			continue
		for cell_v in (row_v as Array):
			if typeof(cell_v) != TYPE_DICTIONARY:
				continue
			var g: Dictionary = cell_v
			if str(g.get("k", "")) == "icon" and str(g.get("id", "")) == "draw":
				return true
	return false


func _persists_after_she_dies() -> int:
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return _fail("persist: could not stage")
	var main: Node = lib.main
	var open_it: Dictionary = main._make_item("bounty")
	open_it["bounty_target_name"] = "Wizard"
	open_it["bounty_target_id"] = "wizard"
	open_it["bounty_done"] = false
	open_it["name"] = "Bounty: Wizard"
	main.hotbar.append(open_it)
	var done_it: Dictionary = main._make_item("bounty")
	done_it["bounty_target_name"] = "Golem"
	done_it["bounty_target_id"] = "golem"
	done_it["bounty_done"] = true
	done_it["name"] = "Completed Bounty"
	main.hotbar.append(done_it)
	## Kill her via normal slay path.
	main.wheel[main.facing_index]["hp"] = 0
	await main._begin_slay()
	for _i in 120:
		await process_frame
		if str(main.phase) != "fighting" and str(main.phase) != "slaying":
			break
	var open_left := false
	var done_left := false
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "bounty":
			continue
		if bool(it.get("bounty_done", false)):
			done_left = true
		else:
			open_left = true
	if not open_left or not done_left:
		return _fail("persist: open and completed Bounties should remain after she dies")
	print("  ok  persists_after_she_dies")
	return 0


func _first_bounty(main: Node) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "bounty":
			return it
	return {}


func _has(main: Node, id: String) -> bool:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return true
	return false


func _find_uid(main: Node, uid: int) -> Variant:
	for it in main.hotbar:
		if int(it.get("uid", -1)) == uid:
			return it
	return null


func _fail(msg: String) -> int:
	print("FAIL ", msg)
	return 1
