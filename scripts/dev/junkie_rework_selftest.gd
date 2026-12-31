extends SceneTree
## Junkie Cheap Habit (2026-12-31): On Spin me, mill Commons + Smoke become Infinite
## until the next Spin. Infinite Discard → Keep + unused copy; hooks still fire.
##
## Run: godot --headless --path . --script res://scripts/dev/junkie_rework_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "JUNKIE_REWORK_OK"
const FAIL_MARK := "JUNKIE_REWORK_FAIL"
const ABILITY := "When you Spin me, all Common Items become Infinite."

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
	code = maxi(code, await _stamps_commons_on_face())
	code = maxi(code, await _skips_shards_stamps_smoke())
	code = maxi(code, await _not_facing_does_not_stamp())
	code = maxi(code, await _expires_next_spin())
	code = maxi(code, await _discard_keep_and_copy())
	code = maxi(code, await _keep_use_does_not_copy())
	code = maxi(code, await _silence_no_stamp())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"junkie": {"id": "cheap_habit"}') < 0:
		return _fail("source: MONSTER_SPECIAL cheap_habit")
	if src.find("func _expire_infinite_on_spin(") < 0:
		return _fail("source: missing _expire_infinite_on_spin")
	if src.find("func _infinite_after_discard(") < 0:
		return _fail("source: missing _infinite_after_discard")
	if src.find("func _item_is_junkie_common(") < 0:
		return _fail("source: missing _item_is_junkie_common")
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var found: Dictionary = {}
	for m in (cat_v as Dictionary).get("monsters", []):
		if str((m as Dictionary).get("id", "")) == "junkie":
			found = m as Dictionary
			break
	if found.is_empty():
		return _fail("catalog: junkie missing")
	if str(found.get("ability", "")) != ABILITY:
		return _fail("catalog: ability")
	if str((cat_v as Dictionary).get("keywords", {}).get("junkie", "")) != ABILITY:
		return _fail("catalog: keywords.junkie")
	var inf: String = str((cat_v as Dictionary).get("keywords", {}).get("infinite", ""))
	if inf.find("Until the next Spin") < 0 or inf.find("Discarded") < 0:
		return _fail("catalog: keywords.infinite")
	return _ok("source_and_catalog")


func _stamps_commons_on_face() -> int:
	if not lib.stage(["junkie", "wizard"], "junkie", ["net", "ouroboros_band"]):
		return _fail("stamp: stage")
	lib.set_face(5, 6)
	if not await lib.run(func() -> void: await main._apply_junkie_on_spin()):
		return _fail("stamp: stuck")
	var net: Dictionary = _hand("net")
	var band: Dictionary = _hand("ouroboros_band")
	if not bool(net.get("infinite", false)):
		return _fail("stamp: Net should be Infinite")
	if bool(band.get("infinite", false)):
		return _fail("stamp: Band is Rare, should not stamp")
	return _ok("stamps_commons_on_face")


func _skips_shards_stamps_smoke() -> int:
	if not lib.stage(["junkie"], "junkie", ["smoke_bomb", "small_shard"]):
		return _fail("mix: stage")
	if not await lib.run(func() -> void: await main._apply_junkie_on_spin()):
		return _fail("mix: stuck")
	if not bool(_hand("smoke_bomb").get("infinite", false)):
		return _fail("mix: Smoke is a Common Item")
	if bool(_hand("big_shard").get("infinite", false)):
		return _fail("mix: shard token must not stamp")
	return _ok("skips_shards_stamps_smoke")


func _not_facing_does_not_stamp() -> int:
	if not lib.stage(["wizard", "junkie"], "wizard", ["net"]):
		return _fail("away: stage")
	if not await lib.run(func() -> void: await main._apply_junkie_on_spin()):
		return _fail("away: stuck")
	if bool(_hand("net").get("infinite", false)):
		return _fail("away: must not stamp unless facing Junkie")
	return _ok("not_facing_does_not_stamp")


func _expires_next_spin() -> int:
	if not lib.stage(["junkie", "wizard"], "junkie", ["net"]):
		return _fail("expire: stage")
	if not await lib.run(func() -> void: await main._apply_junkie_on_spin()):
		return _fail("expire: stamp stuck")
	if not bool(_hand("net").get("infinite", false)):
		return _fail("expire: expected Infinite after stamp")
	main._expire_infinite_on_spin()
	if bool(_hand("net").get("infinite", false)):
		return _fail("expire: next Spin must clear Infinite")
	return _ok("expires_next_spin")


func _discard_keep_and_copy() -> int:
	if not lib.stage(["junkie"], "junkie", ["net", "shield"]):
		return _fail("disc: stage")
	var net: Dictionary = _hand("net")
	net["infinite"] = true
	var uid: int = int(net.get("uid", -1))
	var before: int = main.hotbar.size()
	main._bookworm_queued_discards = 0
	if not await lib.run(func() -> void: await main._discard_from_hand(uid)):
		return _fail("disc: stuck")
	if main._find_item(uid).is_empty():
		return _fail("disc: original must be Kept")
	if _count_all("net") < 2:
		return _fail("disc: expected unused copy, got %d Net" % _count_all("net"))
	if main.hotbar.size() < before + 1:
		return _fail("disc: hand should grow by the copy")
	var copy_inf := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "net" and bool(it.get("infinite", false)):
			copy_inf += 1
	if copy_inf < 2:
		return _fail("disc: copy must inherit Infinite")
	return _ok("discard_keep_and_copy")


func _keep_use_does_not_copy() -> int:
	if not lib.stage(["junkie"], "junkie", ["lucky_nickel"]):
		return _fail("keep: stage")
	var it: Dictionary = _hand("lucky_nickel")
	if it.is_empty():
		return _fail("keep: no lucky_nickel")
	it["infinite"] = true
	var uid: int = int(it.get("uid", -1))
	var before: int = main.hotbar.size()
	lib.set_face(5, 1)
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("keep: use stuck")
	if _count_all("lucky_nickel") != 1:
		return _fail("keep: Keep Use must not mint a copy, got %d" % _count_all("lucky_nickel"))
	if main.hotbar.size() != before:
		return _fail("keep: hand size changed")
	return _ok("keep_use_does_not_copy")


func _silence_no_stamp() -> int:
	if not lib.stage(["junkie"], "junkie", ["net"]):
		return _fail("sil: stage")
	var f: int = main.facing_index
	main.wheel[f]["silenced"] = true
	if not await lib.run(func() -> void: await main._apply_junkie_on_spin()):
		return _fail("sil: stuck")
	if bool(_hand("net").get("infinite", false)):
		return _fail("sil: silenced Junkie must not stamp")
	return _ok("silence_no_stamp")


func _hand(cid: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid:
			return it
	return {}


func _count_all(cid: String) -> int:
	var n: int = 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == cid:
			n += 1
	return n
