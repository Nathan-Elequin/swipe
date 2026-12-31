extends SceneTree
## Warhorn: both facing Neighbors +2 Attack (dungeon), Block = combined Attack after.
##
## Run: godot --headless --path . --script res://scripts/dev/warhorn_selftest.gd
## Expect: WARHORN_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "Give +2 Attack to both Neighbors, then gain Block equal to their combined Attack."
const EXPLAINER := "Give +2 Attack to both Neighbors, then Block equal to their combined Attack (not extra swings)."
const OK_MARK := "WARHORN_OK"
const FAIL_MARK := "WARHORN_FAIL"
const PNG_SHA := "1e82e6a649ee5e3a7fb98338ce68c5df0d84bde44e5541c5c99236466a3f14db"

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
	code = maxi(code, _png_sha())
	code = maxi(code, await _buffs_neighbors_not_facing())
	code = maxi(code, await _one_neighbor_ok())
	code = maxi(code, await _solo_zero_block())
	code = maxi(code, await _undo_reverts())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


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
		if str(it.get("id", "")) == "warhorn":
			row = it
			break
	if row.is_empty():
		return _fail("contracts: catalog missing warhorn")
	if str(row.get("name", "")) != "Warhorn":
		return _fail("contracts: name")
	if str(row.get("ability", "")) != ABILITY:
		return _fail("contracts: ability")
	if str(row.get("explainer", "")) != EXPLAINER:
		return _fail("contracts: explainer")
	if int(row.get("pool", -1)) != 2 or int(row.get("tier", -1)) != 2:
		return _fail("contracts: pool/tier")
	if str(row.get("ops", {}).get("kind", "")) != "warhorn":
		return _fail("contracts: ops.kind")
	if str(row.get("status", "")) != "live":
		return _fail("contracts: status")
	var run: Dictionary = _load_json("res://data/runtime.json")
	if not (run.get("items", []) as Array).has("warhorn"):
		return _fail("contracts: runtime")
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "warhorn":
			brow = it2
			break
	if brow.is_empty() or str(brow.get("ability", "")) != ABILITY:
		return _fail("contracts: content-board")
	if not FileAccess.file_exists("res://assets/dungeon/items/warhorn.png"):
		return _fail("contracts: png missing")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var bad := 0
	if src.find("\"warhorn\": {\"kind\": \"warhorn\"}") < 0:
		bad = _fail("source: ITEM_OPS") or bad
	if src.find("func _use_warhorn(") < 0:
		bad = _fail("source: _use_warhorn") or bad
	if src.find("func _warhorn_living_neighbors(") < 0:
		bad = _fail("source: living neighbors helper") or bad
	if src.find("warhorn_bonus") < 0:
		bad = _fail("source: warhorn_bonus") or bad
	var sticky_i := src.find("func _sticky_atk_bonus")
	if sticky_i < 0 or src.find("warhorn_bonus", sticky_i) < 0:
		bad = _fail("source: sticky includes warhorn") or bad
	if src.find('preload("res://scripts/dev/warhorn_selftest.gd")') >= 0:
		bad = _fail("source: must not preload selftest") or bad
	return bad


func _no_player_atk() -> int:
	for path in ["res://data/catalog.json", "res://data/content-board.json"]:
		var txt := FileAccess.get_file_as_string(path)
		var i := txt.find("warhorn")
		while i >= 0:
			var window := txt.substr(maxi(0, i - 40), 320)
			if window.find(ABILITY) >= 0 or window.find(EXPLAINER) >= 0:
				if window.find("ATK") >= 0:
					return _fail("player-facing ATK in %s near warhorn copy" % path)
			i = txt.find("warhorn", i + 1)
	return 0


func _png_sha() -> int:
	var path := "res://assets/dungeon/items/warhorn.png"
	if not FileAccess.file_exists(path):
		return _fail("png_sha: missing")
	var hex: String = FileAccess.get_sha256(path)
	if hex != PNG_SHA:
		return _fail("png_sha: got %s want %s" % [hex, PNG_SHA])
	return 0


func _stage(monsters: Array, face_id: String, items: Array) -> String:
	if not lib.stage(monsters, face_id, items):
		return "stage failed"
	return "ok"


func _index_of(id: String) -> int:
	for i in lib.main.wheel.size():
		if str(lib.main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _uid_of(cid: String) -> int:
	for it in lib.main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == cid:
			return int(it.get("uid", -1))
	return -1


func _atk_of(id: String) -> int:
	var i: int = _index_of(id)
	if i < 0:
		return -999
	return int(lib.main.wheel[i].get("atk", 0))


func _bonus_of(id: String) -> int:
	var i: int = _index_of(id)
	if i < 0:
		return -999
	return int(lib.main.wheel[i].get("warhorn_bonus", 0))


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _click_warhorn() -> bool:
	var uid: int = _uid_of("warhorn")
	if uid < 0:
		return false
	var main: Node = lib.main
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 40.0)


func _buffs_neighbors_not_facing() -> int:
	var label := "buffs_neighbors_not_facing"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var seats: Array = main._warhorn_living_neighbors()
	if seats.size() != 2:
		return _fail("%s: want 2 living neighbors, got %s" % [label, seats.size()])
	var before: Dictionary = {}
	var want_blk: int = 0
	for i in seats:
		var cid: String = str(main.wheel[i].get("card_id", ""))
		before[cid] = int(main.wheel[i].get("atk", 0))
		want_blk += before[cid] + 2
	var face_id: String = str(main.wheel[main.facing_index].get("card_id", ""))
	var face_before: int = int(main.wheel[main.facing_index].get("atk", 0))
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _click_warhorn():
		return _fail("%s: use timed out" % label)
	if _bonus_of(face_id) != 0:
		return _fail("%s: facing should not get +2" % label)
	if _atk_of(face_id) != face_before:
		return _fail("%s: facing Attack changed" % label)
	for cid in before.keys():
		if _bonus_of(str(cid)) != 2:
			return _fail("%s: %s bonus=%s want 2" % [label, cid, _bonus_of(str(cid))])
		if _atk_of(str(cid)) != int(before[cid]) + 2:
			return _fail("%s: %s atk=%s want %s" % [label, cid, _atk_of(str(cid)), int(before[cid]) + 2])
	if main.blk != want_blk:
		return _fail("%s: blk=%s want %s" % [label, main.blk, want_blk])
	print("  ok ", label)
	return 0


func _one_neighbor_ok() -> int:
	var label := "one_neighbor_ok"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var seats: Array = main._warhorn_living_neighbors()
	if seats.size() < 2:
		return _fail("%s: need 2 neighbors to kill one" % label)
	var dead_i: int = int(seats[0])
	var live_i: int = int(seats[1])
	main.wheel[dead_i]["hp"] = 0
	main.wheel[dead_i]["hp_locked"] = true
	main._sync_wheel_stats()
	var live_cid: String = str(main.wheel[live_i].get("card_id", ""))
	var before: int = int(main.wheel[live_i].get("atk", 0))
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _click_warhorn():
		return _fail("%s: use timed out" % label)
	if _bonus_of(live_cid) != 2:
		return _fail("%s: live neighbor bonus %s" % [label, _bonus_of(live_cid)])
	if main.blk != before + 2:
		return _fail("%s: blk=%s want %s" % [label, main.blk, before + 2])
	print("  ok ", label)
	return 0


func _solo_zero_block() -> int:
	var label := "solo_zero_block"
	var staged: String = _stage(["goblin"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _click_warhorn():
		return _fail("%s: use timed out" % label)
	if _bonus_of("goblin") != 0:
		return _fail("%s: facing must not be buffed" % label)
	if main.blk != 0:
		return _fail("%s: blk=%s want 0" % [label, main.blk])
	print("  ok ", label)
	return 0


func _undo_reverts() -> int:
	var label := "undo_reverts"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var seats: Array = main._warhorn_living_neighbors()
	var before_bonus: Dictionary = {}
	for i in seats:
		before_bonus[str(main.wheel[i].get("card_id", ""))] = int(main.wheel[i].get("warhorn_bonus", 0))
	main.blk = 1
	var before_blk: int = main.blk
	main._undo_arm()
	Engine.time_scale = 8.0
	if not await _click_warhorn():
		return _fail("%s: use timed out" % label)
	if main.blk <= before_blk:
		return _fail("%s: pre-undo blk did not rise" % label)
	if not bool(main._undo_can_undo()):
		return _fail("%s: undo not available" % label)
	var done := {"v": false}
	var wrap := func() -> void:
		await main._on_undo()
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 20.0):
		return _fail("%s: undo timed out" % label)
	for i in 30:
		await process_frame
	main._sync_wheel_stats()
	for cid in before_bonus.keys():
		if _bonus_of(str(cid)) != int(before_bonus[cid]):
			return _fail("%s: %s bonus still %s" % [label, cid, _bonus_of(str(cid))])
	if main.blk != before_blk:
		return _fail("%s: blk=%s want %s after undo" % [label, main.blk, before_blk])
	var found := false
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "warhorn":
			found = true
			break
	if not found:
		return _fail("%s: warhorn not restored to hand" % label)
	print("  ok ", label)
	return 0
