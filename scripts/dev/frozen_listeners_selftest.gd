extends SceneTree
## Nathan 2026-12-26 Frozen rule: Frozen only blocks manual Use.
## Counters, listeners, and automatic On-Spin / Move triggers still fire.
##
## Run: godot --headless --path . --script res://scripts/dev/frozen_listeners_selftest.gd
## Expect: FROZEN_LISTENERS_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "FROZEN_LISTENERS_OK"
const FAIL_MARK := "FROZEN_LISTENERS_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> int:
	fails.append(what)
	print("  FAIL ", what)
	return 1


func _ok(what: String) -> int:
	print("  ok  ", what)
	return 0


func _hand(cid: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			return it
	return {}


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _source_contract())
	code = maxi(code, await _manual_use_blocked_while_frozen())
	code = maxi(code, await _counters_and_triggers_while_frozen())
	code = maxi(code, await _undo_restores_frozen_and_counters())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_contract() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _item_stoned(") < 0:
		return _fail("source: missing _item_stoned")
	## Manual Use gate must still call _item_stoned.
	var use_i: int = src.find("func _use_item(")
	var use_next: int = src.find("\nfunc ", use_i + 1)
	var use_body: String = src.substr(use_i, use_next - use_i) if use_i >= 0 and use_next > use_i else ""
	if use_body.find("if _item_stoned(it):") < 0:
		return _fail("source: _use_item must still block Frozen manual Use")
	## Counter / listener helpers must NOT skip Frozen.
	for pair in [
		["func _step_spinning_tops()", 500],
		["func _step_marbles()", 500],
		["func _tick_hex_countdowns()", 500],
		["func _step_hexs()", 700],
		["func _apply_boomerang_on_spin()", 900],
		["func _apply_big_boulder_on_spin()", 700],
		["func _apply_nebula_on_spin()", 900],
		["func _apply_venom_veins_on_spin()", 900],
		["func _croc_duster_on_move_step(", 700],
	]:
		var needle: String = str(pair[0])
		var width: int = int(pair[1])
		var idx: int = src.find(needle)
		if idx < 0:
			return _fail("source: missing %s" % needle)
		var chunk: String = src.substr(idx, width)
		## Ignore comment-only mentions; require no live call.
		var live := false
		for ln in chunk.split("\n"):
			var t: String = ln.strip_edges()
			if t.begins_with("##") or t.begins_with("#"):
				continue
			if "_item_stoned(" in t:
				live = true
				break
		if live:
			return _fail("source: %s still skips Frozen via _item_stoned" % needle)
	## can_use still false while Frozen.
	if src.find("if _item_stoned(it):\n\t\tout[\"can_use\"] = false") < 0 \
			and src.find('if _item_stoned(it):\n\t\tout["can_use"] = false') < 0:
		## Fallback: both lines exist near _item_view.
		var view_i: int = src.find("func _item_view(")
		var view_chunk: String = src.substr(view_i, 2500) if view_i >= 0 else ""
		if view_chunk.find("_item_stoned(it)") < 0 or view_chunk.find("can_use") < 0:
			return _fail("source: _item_view must still grey Frozen items")
	return _ok("source_contract")


func _manual_use_blocked_while_frozen() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["spinning_top", "shield"]
	):
		return _fail("manual: stage")
	lib.set_face(12, 1)
	var top: Dictionary = _hand("spinning_top")
	if top.is_empty():
		return _fail("manual: missing spinning_top")
	top["spinning_top_n"] = 3
	top["petrified"] = true
	top["petrify_source"] = "gargoyle"
	if bool(main._item_view(top).get("can_use", true)):
		return _fail("manual: can_use should be false while Frozen")
	var uid: int = int(top.get("uid", -1))
	var n_before: int = int(top.get("spinning_top_n", 0))
	var hp_before: int = int(main.wheel[main.facing_index].get("hp", 0))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("manual: use stuck")
	top = main._find_item(uid)
	if top.is_empty():
		return _fail("manual: Top vanished after blocked Use")
	if int(top.get("spinning_top_n", -1)) != n_before:
		return _fail("manual: blocked Use must not change spinning_top_n")
	if int(main.wheel[main.facing_index].get("hp", 0)) != hp_before:
		return _fail("manual: blocked Use must not deal Attack")
	if not main._item_stoned(top):
		return _fail("manual: must stay Frozen")
	return _ok("manual_use_blocked_while_frozen")


func _counters_and_triggers_while_frozen() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["spinning_top", "hex", "marble", "recycler"]
	):
		return _fail("tick: stage")
	lib.set_face(20, 1)
	var top: Dictionary = _hand("spinning_top")
	var hex: Dictionary = _hand("hex")
	var marble: Dictionary = _hand("marble")
	var recycler: Dictionary = _hand("recycler")
	if top.is_empty() or hex.is_empty() or marble.is_empty() or recycler.is_empty():
		return _fail("tick: missing counter item")
	top["spinning_top_n"] = 2
	top["petrified"] = true
	hex["hex_n"] = 3
	hex["petrified"] = true
	marble["marble_n"] = 1
	marble["petrified"] = true
	recycler["recycle_n"] = 4
	recycler["petrified"] = true
	var top_n: int = int(top.get("spinning_top_n", 0))
	var hex_n: int = int(hex.get("hex_n", 0))
	var mar_n: int = int(marble.get("marble_n", 0))
	var rec_n: int = int(recycler.get("recycle_n", 0))
	var top_uid: int = int(top.get("uid", -1))
	var hex_uid: int = int(hex.get("uid", -1))
	var mar_uid: int = int(marble.get("uid", -1))
	var rec_uid: int = int(recycler.get("uid", -1))
	main._tick_spin_count_items()
	## Recycler listens on discard — toss a spent shield-shaped snap.
	var gone: Dictionary = main._make_item("shield")
	gone["spent"] = true
	main._recycle_after_gone(gone)
	top = main._find_item(top_uid)
	hex = main._find_item(hex_uid)
	marble = main._find_item(mar_uid)
	recycler = main._find_item(rec_uid)
	if top.is_empty() or int(top.get("spinning_top_n", 0)) != top_n + 1:
		return _fail("tick: Frozen spinning_top must grow")
	if hex.is_empty() or int(hex.get("hex_n", 0)) != hex_n - 1:
		return _fail("tick: Frozen hex must countdown")
	if marble.is_empty() or int(marble.get("marble_n", 0)) != mar_n + 1:
		return _fail("tick: Frozen marble must grow")
	if recycler.is_empty() or int(recycler.get("recycle_n", 0)) != rec_n - 1:
		return _fail("tick: Frozen recycler must countdown")
	## All still Frozen after their listeners fire.
	if not main._item_stoned(top) or not main._item_stoned(hex) \
			or not main._item_stoned(marble) or not main._item_stoned(recycler):
		return _fail("tick: items must stay Frozen after listeners")
	return _ok("counters_and_triggers_while_frozen")


func _undo_restores_frozen_and_counters() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["spinning_top", "hex"]
	):
		return _fail("undo: stage")
	lib.set_face(12, 1)
	var top: Dictionary = _hand("spinning_top")
	var hex: Dictionary = _hand("hex")
	top["spinning_top_n"] = 5
	top["petrified"] = true
	hex["hex_n"] = 2
	hex["petrified"] = true
	var snap: Dictionary = main._capture_run()
	main._tick_spin_count_items()
	top = _hand("spinning_top")
	hex = _hand("hex")
	if int(top.get("spinning_top_n", 0)) != 6 or int(hex.get("hex_n", 0)) != 1:
		return _fail("undo: preconditions after tick")
	main._restore_run(snap)
	top = _hand("spinning_top")
	hex = _hand("hex")
	if top.is_empty() or not main._item_stoned(top) or int(top.get("spinning_top_n", 0)) != 5:
		return _fail("undo: spinning_top Frozen + n=5 must restore")
	if hex.is_empty() or not main._item_stoned(hex) or int(hex.get("hex_n", 0)) != 2:
		return _fail("undo: hex Frozen + n=2 must restore")
	return _ok("undo_restores_frozen_and_counters")
