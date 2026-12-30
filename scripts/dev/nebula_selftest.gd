extends SceneTree
## Nebula (id nebula): On Use — Silence facing, randomly Discard 1 other, Swap another. Keep.
## Grey if the hand is only Nebula. One other card: discard it, skip Swap.
##
## Run: godot --headless --path . --script res://scripts/dev/nebula_selftest.gd
## Expect: NEBULA_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "NEBULA_OK"
const FAIL_MARK := "NEBULA_FAIL"
const ABILITY := "Silence your Enemy, then randomly Discard 1 Item and Swap another. Keep."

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


func _hand_count() -> int:
	var n := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and not bool(it.get("spent", false)):
			n += 1
	return n


func _is_silenced_facing() -> bool:
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return false
	return main._is_quiet_belled(main.wheel[main.facing_index])


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _source_and_catalog())
	code = maxi(code, await _grey_when_alone())
	code = maxi(code, await _silence_and_discard_one())
	code = maxi(code, await _skips_swap_when_one_other())
	code = maxi(code, await _keeps_after_use())
	code = maxi(code, await _on_spin_does_not_fire())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"nebula": {"kind": "nebula"}') < 0:
		return _fail("source: ITEM_OPS nebula missing")
	if src.find("func _use_nebula(") < 0:
		return _fail("source: missing _use_nebula")
	if src.find("await _use_nebula(it)") < 0:
		return _fail("source: _use_item must call _use_nebula")
	if src.find("func _apply_nebula_on_spin(") < 0:
		return _fail("source: keep _apply_nebula_on_spin hook")
	if not main.items_by_id.has("nebula"):
		return _fail("catalog: nebula missing")
	var card: Dictionary = main.items_by_id["nebula"]
	if str(card.get("name", "")) != "Nebula":
		return _fail("catalog: name")
	if int(card.get("pool", -1)) != 4 or int(card.get("tier", -1)) != 3:
		return _fail("catalog: pool/tier")
	if str(card.get("ability", "")) != ABILITY:
		return _fail("catalog: ability text")
	if str(card.get("ops", {}).get("kind", "")) != "nebula":
		return _fail("catalog: ops.kind")
	if not FileAccess.file_exists("res://assets/dungeon/items/nebula.png"):
		return _fail("art: nebula.png missing")
	return _ok("source_and_catalog")


func _grey_when_alone() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula"]):
		return _fail("alone: stage")
	var neb: Dictionary = _hand("nebula")
	if neb.is_empty():
		return _fail("alone: missing Nebula")
	var view: Dictionary = main._item_view(neb)
	if bool(view.get("can_use", true)):
		return _fail("alone: must be grey with no other Item")
	return _ok("grey_when_alone")


func _silence_and_discard_one() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("use: stage")
	lib.set_face(4, 1)
	var neb: Dictionary = _hand("nebula")
	var uid: int = int(neb.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_nebula(neb)):
		return _fail("use: stuck")
	if not _is_silenced_facing():
		return _fail("use: facing should be Silenced")
	var after: Dictionary = main._find_item(uid)
	if after.is_empty():
		return _fail("use: Nebula should Keep")
	if not bool(after.get("spent", false)):
		return _fail("use: Nebula should be spent this fight")
	if not bool(after.get("keep_after", false)):
		return _fail("use: Nebula keep_after")
	if not _hand("shield").is_empty():
		return _fail("use: the other Item should be Discarded")
	return _ok("silence_and_discard_one")


func _skips_swap_when_one_other() -> int:
	## One other card: discarded, no Swap leftover to transform.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "net"]):
		return _fail("one_other: stage")
	lib.set_face(4, 1)
	var before_ids: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY:
			before_ids.append(str(it.get("card_id", "")))
	var neb: Dictionary = _hand("nebula")
	if not await lib.run(func() -> void: await main._use_nebula(neb)):
		return _fail("one_other: stuck")
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "net" and not bool(it.get("spent", false)):
			return _fail("one_other: Net should be gone")
		if str(it.get("card_id", "")) != "nebula" and not before_ids.has(str(it.get("card_id", ""))):
			return _fail("one_other: should not Swap when only one other")
	return _ok("skips_swap_when_one_other")


func _keeps_after_use() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield", "net"]):
		return _fail("keep: stage")
	lib.set_face(4, 1)
	var neb: Dictionary = _hand("nebula")
	var uid: int = int(neb.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_nebula(neb)):
		return _fail("keep: stuck")
	var after: Dictionary = main._find_item(uid)
	if after.is_empty() or str(after.get("card_id", "")) != "nebula":
		return _fail("keep: still in hotbar")
	if not main._item_has_keep(after):
		return _fail("keep: _item_has_keep")
	return _ok("keeps_after_use")


func _on_spin_does_not_fire() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("spin: stage")
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("spin: stuck")
	if _is_silenced_facing():
		return _fail("spin: On Spin must not Silence")
	if _hand("nebula").is_empty():
		return _fail("spin: Nebula must stay")
	if _hand("shield").is_empty():
		return _fail("spin: Shield must stay")
	return _ok("on_spin_does_not_fire")
