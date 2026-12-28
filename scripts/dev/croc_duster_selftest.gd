extends SceneTree
## Croc Duster: unplayable Move Poison passive. Each _shift_facing step Poisons the
## living Enemy left behind (Poison 2 per unspent copy, even while Frozen).
## Spin/Flee do not fire.
## Run: godot --headless --path . --script res://scripts/dev/croc_duster_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "Unplayable. When you Move, Poison 2 to the Monster you left behind."
const EXPLAINER := "Each step away: Poison 2"
const OK_MARK := "CROC_DUSTER_OK"
const FAIL_MARK := "CROC_DUSTER_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, _source_wired())
	code = maxi(code, _no_player_atk())
	code = maxi(code, await _manual_move_poisons_left_behind())
	code = maxi(code, await _multi_step_poisons_each_leave())
	code = maxi(code, await _two_copies_stack_poison_4())
	code = maxi(code, await _frozen_copy_still_fires())
	code = maxi(code, await _spin_and_flee_do_not_fire())
	code = maxi(code, await _empty_or_dead_leave_skips())
	code = maxi(code, await _arrow_move_undo_reverts_poison())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _open_delve_moves(main: Node) -> void:
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append(LIB.PLAIN_A)
	main.delve_deck.append(LIB.PLAIN_B)
	main.moves_left = 4
	main._refresh()


func _poison(main: Node, seat: int) -> int:
	if seat < 0 or seat >= main.wheel.size():
		return -1
	return int(main.wheel[seat].get("poison", 0))


func _clear_all_poison(main: Node) -> void:
	for i in main.wheel.size():
		main.wheel[i]["poison"] = 0
		main.wheel[i]["poisoned"] = false


func _has(main: Node, id: String) -> bool:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return true
	return false


func _croc(main: Node) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "croc_duster":
			return it
	return {}


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _contracts() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "croc_duster":
			row = it
			break
	if row.is_empty():
		return _fail("contracts: catalog missing croc_duster")
	if str(row.get("name", "")) != "Croc Duster":
		return _fail("contracts: name")
	if str(row.get("ability", "")) != ABILITY:
		return _fail("contracts: ability")
	if str(row.get("explainer", "")) != EXPLAINER:
		return _fail("contracts: explainer")
	if int(row.get("pool", -1)) != 3 or int(row.get("tier", -1)) != 2:
		return _fail("contracts: pool/tier")
	if str(row.get("rarity", "")) != "uncommon":
		return _fail("contracts: rarity")
	if str(row.get("ops", {}).get("kind", "")) != "croc_duster":
		return _fail("contracts: ops.kind")
	if str(row.get("status", "")) != "live":
		return _fail("contracts: status")
	if not bool(row.get("flags", {}).get("art", false)):
		return _fail("contracts: art flag")
	var run: Dictionary = _load_json("res://data/runtime.json")
	if not (run.get("items", []) as Array).has("croc_duster"):
		return _fail("contracts: runtime")
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "croc_duster":
			brow = it2
			break
	if brow.is_empty() or str(brow.get("ability", "")) != ABILITY:
		return _fail("contracts: board ability")
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("items", [])
	if not b3.has("croc_duster"):
		return _fail("contracts: will-order b3")
	if not ResourceLoader.exists("res://assets/dungeon/items/croc_duster.png"):
		return _fail("contracts: missing png")
	var main: Node = lib.main
	var live: Dictionary = main.items_by_id.get("croc_duster", {})
	if live.is_empty():
		return _fail("contracts: items_by_id")
	var itv: Dictionary = main._make_item("croc_duster")
	var view: Dictionary = main._item_view(itv)
	if bool(view.get("can_use", true)):
		return _fail("contracts: can_use should be false")
	if not main._kind_always_unplayable("croc_duster"):
		return _fail("contracts: always unplayable")
	print("  ok  contracts")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('func _croc_duster_on_move_step(') < 0:
		return _fail("source: missing helper")
	var shift_i: int = src.find("func _shift_facing(")
	var shift_end: int = src.find("\nfunc ", shift_i + 10)
	var shift_body: String = src.substr(shift_i, (shift_end - shift_i) if shift_end > shift_i else 2000)
	if shift_body.find("_croc_duster_on_move_step(leave)") < 0:
		return _fail("source: _shift_facing must call helper with leave")
	if shift_body.find("_anchor_on_move_step") < 0:
		return _fail("source: _shift_facing must still call Anchor")
	if src.find('_add_monster_poison(leave, dose)') < 0 and src.find("_add_monster_poison(leave,") < 0:
		return _fail("source: helper must call _add_monster_poison")
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if art.find('"croc_duster": "res://assets/dungeon/items/croc_duster.png"') < 0:
		return _fail("source: ITEM_PNG missing")
	## Spin / Flee must not call the helper.
	for fn in ["func _on_spin(", "func _flee_spin(", "func _clear_petrify("]:
		var fi: int = src.find(fn)
		if fi < 0:
			continue
		var fe: int = src.find("\nfunc ", fi + 10)
		var body: String = src.substr(fi, (fe - fi) if fe > fi else 4000)
		if body.find("_croc_duster_on_move_step") >= 0:
			return _fail("source: %s must not call Croc Duster" % fn)
	if src.find('preload("res://scripts/dev/croc_duster_selftest.gd")') >= 0:
		return _fail("source: runtime must never preload this selftest")
	print("  ok  source_wired")
	return 0


func _no_player_atk() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for it in cat.get("items", []):
		if str(it.get("id", "")) != "croc_duster":
			continue
		for k in ["ability", "explainer", "reminder", "log_hint", "flow", "notes"]:
			if str(it.get(k, "")).find("ATK") >= 0:
				return _fail("no_ATK: catalog %s" % k)
	var board: Dictionary = _load_json("res://data/content-board.json")
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) != "croc_duster":
			continue
		for k2 in ["ability", "explainer", "reminder", "log_hint", "flow", "notes"]:
			if str(it2.get(k2, "")).find("ATK") >= 0:
				return _fail("no_ATK: board %s" % k2)
	print("  ok  no_player_facing_ATK")
	return 0


func _manual_move_poisons_left_behind() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster"]):
		return _fail("manual: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var leave: int = main.facing_index
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("manual: Move stuck (%s)" % stuck)
	if _poison(main, leave) != 2:
		return _fail("manual: left-behind want Poison 2, got %d" % _poison(main, leave))
	if main.facing_index == leave:
		return _fail("manual: facing should have changed")
	if not _has(main, "croc_duster"):
		return _fail("manual: should stay in hand")
	print("  ok  manual_move_poisons_left_behind")
	return 0


func _multi_step_poisons_each_leave() -> int:
	## Two _shift_facing steps (Swift Sneaks / Hook / Imp style) each poison their leave.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster"]):
		return _fail("multi: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var first_leave: int = main.facing_index
	if not await lib.run(func() -> void: await main._shift_facing(1, false)):
		return _fail("multi: first step stuck")
	var second_leave: int = main.facing_index
	if not await lib.run(func() -> void: await main._shift_facing(1, false)):
		return _fail("multi: second step stuck")
	if _poison(main, first_leave) != 2:
		return _fail("multi: first leave want 2, got %d" % _poison(main, first_leave))
	if _poison(main, second_leave) != 2:
		return _fail("multi: second leave want 2, got %d" % _poison(main, second_leave))
	if first_leave == second_leave:
		return _fail("multi: leaves should differ")
	print("  ok  multi_step_poisons_each_leave")
	return 0


func _two_copies_stack_poison_4() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster", "croc_duster"]):
		return _fail("stack: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var leave: int = main.facing_index
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("stack: Move stuck (%s)" % stuck)
	if _poison(main, leave) != 4:
		return _fail("stack: two copies want Poison 4, got %d" % _poison(main, leave))
	print("  ok  two_copies_stack_poison_4")
	return 0


func _frozen_copy_still_fires() -> int:
	## Frozen only blocks manual Use — Move listeners still stack Poison.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster", "croc_duster"]):
		return _fail("frozen: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var first := true
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "croc_duster":
			continue
		if first:
			it["petrified"] = true
			first = false
	var leave: int = main.facing_index
	var stuck: String = await lib.act(func() -> void: await main._try_move(1))
	if stuck != "":
		return _fail("frozen: Move stuck (%s)" % stuck)
	if _poison(main, leave) != 4:
		return _fail("frozen: 1 Frozen + 1 live want Poison 4, got %d" % _poison(main, leave))
	print("  ok  frozen_copy_still_fires")
	return 0


func _spin_and_flee_do_not_fire() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster"]):
		return _fail("nonmove: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var before_total := 0
	for i in main.wheel.size():
		before_total += _poison(main, i)
	## Direct Spin clear path (no _shift_facing).
	var stuck: String = await lib.act(func() -> void: await main._clear_petrify())
	if stuck != "":
		return _fail("nonmove: clear stuck (%s)" % stuck)
	var after_clear := 0
	for i2 in main.wheel.size():
		after_clear += _poison(main, i2)
	if after_clear != before_total:
		return _fail("nonmove: Spin/_clear_petrify must not Poison")
	if main.has_method("_flee_spin"):
		await lib.act(func() -> void: await main._flee_spin(false))
		var after_flee := 0
		for i3 in main.wheel.size():
			after_flee += _poison(main, i3)
		if after_flee != before_total:
			return _fail("nonmove: Flee must not Poison via Croc Duster")
	print("  ok  spin_and_flee_do_not_fire")
	return 0


func _empty_or_dead_leave_skips() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster"]):
		return _fail("skip: could not stage")
	var main: Node = lib.main
	_clear_all_poison(main)
	## Dead seat.
	var dead: int = (main.facing_index + 1) % main.wheel.size()
	main.wheel[dead]["hp"] = 0
	main._croc_duster_on_move_step(dead)
	if _poison(main, dead) != 0:
		return _fail("skip: dead leave must not gain Poison")
	## Empty seat (no card_id).
	var empty: int = (main.facing_index + 2) % main.wheel.size()
	main.wheel[empty]["card_id"] = ""
	main.wheel[empty]["hp"] = 4
	main._croc_duster_on_move_step(empty)
	if _poison(main, empty) != 0:
		return _fail("skip: empty leave must not gain Poison")
	## Out of range.
	main._croc_duster_on_move_step(-1)
	main._croc_duster_on_move_step(99)
	print("  ok  empty_or_dead_leave_skips")
	return 0


func _arrow_move_undo_reverts_poison() -> int:
	## Arrow Move uses _undo_begin → _shift_facing → _undo_commit. Capture the same
	## way, then Undo: monster poison is in the pre-Move snapshot.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["croc_duster"]):
		return _fail("undo: could not stage")
	var main: Node = lib.main
	_open_delve_moves(main)
	_clear_all_poison(main)
	var leave: int = main.facing_index
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	if not await lib.run(func() -> void: await main._shift_facing(1, true)):
		return _fail("undo: Move step stuck")
	if _poison(main, leave) != 2:
		return _fail("undo: setup want Poison 2, got %d" % _poison(main, leave))
	if main.facing_index == leave:
		return _fail("undo: Move should change facing")
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	if _poison(main, leave) != 0:
		return _fail("undo: Poison should revert to 0, got %d" % _poison(main, leave))
	if main.facing_index != leave:
		return _fail("undo: facing should restore (want %d got %d)" % [leave, main.facing_index])
	print("  ok  arrow_move_undo_reverts_poison")
	return 0
