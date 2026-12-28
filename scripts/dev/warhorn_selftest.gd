extends SceneTree
## Warhorn: pick any living wheel monster → sticky +3 Attack, then Block = lowest living Attack.
## Covers picker eligibility (facing allowed; dead/bagged excluded; cancel unspent),
## sticky Attack across Spin/Flee, Block-after-buff cases, and Undo.
##
## Run: godot --headless --path . --script res://scripts/dev/warhorn_selftest.gd
## Expect: WARHORN_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "Choose any Monster to gain +3 Attack. Then Block equal to the lowest Attack Monster."
const EXPLAINER := "Pick any living Monster on the wheel to gain +3 Attack for the rest of the dungeon, then gain Block equal to the lowest Attack among living Monsters on the wheel."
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
	code = maxi(code, await _picker_any_living_including_facing())
	code = maxi(code, await _dead_and_bagged_excluded())
	code = maxi(code, await _cancel_leaves_unspent())
	code = maxi(code, await _buff_persists_across_spin())
	code = maxi(code, await _block_buff_non_lowest())
	code = maxi(code, await _block_buff_sole_lowest())
	code = maxi(code, await _block_solo_buffs_self())
	code = maxi(code, await _block_zero_atk())
	code = maxi(code, await _undo_reverts_buff_and_block())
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
	if str(row.get("rarity", "")) != "uncommon":
		return _fail("contracts: rarity")
	if str(row.get("card_color", "")) != "blk":
		return _fail("contracts: card_color")
	if str(row.get("ops", {}).get("kind", "")) != "warhorn":
		return _fail("contracts: ops.kind")
	if str(row.get("status", "")) != "live":
		return _fail("contracts: status")
	if not bool(row.get("flags", {}).get("art", false)):
		return _fail("contracts: art flag")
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
	var will: Dictionary = _load_json("res://data/will-order.json")
	if not (will.get("sets", {}).get("b2", {}).get("items", []) as Array).has("warhorn"):
		return _fail("contracts: will-order b2")
	if not FileAccess.file_exists("res://assets/dungeon/items/warhorn.png"):
		return _fail("contracts: png missing")
	var dung := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if dung.find("\"warhorn\": \"res://assets/dungeon/items/warhorn.png\"") < 0:
		return _fail("contracts: dungeon_art")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var bad := 0
	if src.find("\"warhorn\": {\"kind\": \"warhorn\"}") < 0:
		bad = _fail("source: ITEM_OPS") or bad
	if src.find("func _apply_warhorn_mark(") < 0:
		bad = _fail("source: apply mark") or bad
	if src.find("func _warhorn_lowest_living_atk(") < 0:
		bad = _fail("source: lowest helper") or bad
	if src.find("warhorn_bonus") < 0:
		bad = _fail("source: warhorn_bonus") or bad
	var sticky_i := src.find("func _sticky_atk_bonus")
	if sticky_i < 0 or src.find("warhorn_bonus", sticky_i) < 0:
		bad = _fail("source: sticky includes warhorn") or bad
	if src.find('kind == "warhorn"') < 0:
		bad = _fail("source: mark kind wired") or bad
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
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var fr := main_src.find('"warhorn":')
	while fr >= 0:
		var chunk := main_src.substr(fr, 220)
		if chunk.find("_fg") >= 0 and chunk.find("ATK") >= 0:
			return _fail("player-facing ATK in warhorn face_rows")
		fr = main_src.find('"warhorn":', fr + 1)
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
	var staged: String = str(lib.main.qa_staging_fight(monsters, face_id, items, false))
	if not str(staged).begins_with("ok"):
		return staged
	var main: Node = lib.main
	main.blk = 0
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._undo_frozen = false
	main._undo_no_rewind = false
	main.pending_mark.clear()
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._sync_wheel_stats()
	main._refresh()
	return staged


func _uid_of(card_id: String) -> int:
	for it in lib.main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == card_id:
			if not bool(it.get("spent", false)):
				return int(it.get("uid", -1))
	return -1


func _index_of(id: String) -> int:
	for i in lib.main.wheel.size():
		if str(lib.main.wheel[i].get("card_id", "")) == id:
			return i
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


func _use_on(index: int) -> bool:
	var uid: int = _uid_of("warhorn")
	if uid < 0:
		return false
	var main: Node = lib.main
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		if not main.pending_mark.is_empty():
			await main._apply_mark(index)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 40.0)


func _picker_any_living_including_facing() -> int:
	var label := "picker_any_living_including_facing"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var face: int = main.facing_index
	if not main._can_mark(face, "warhorn"):
		return _fail("%s: facing not markable" % label)
	var targets: Array = main._mark_targets("warhorn")
	if targets.size() < 3:
		return _fail("%s: expected ≥3 living targets got %s" % [label, targets.size()])
	if not targets.has(face):
		return _fail("%s: facing missing from targets" % label)
	var view: Dictionary = main._item_view(main._find_item(_uid_of("warhorn")))
	if not bool(view.get("can_use", false)):
		return _fail("%s: can_use false" % label)
	print("  ok ", label)
	return 0


func _dead_and_bagged_excluded() -> int:
	var label := "dead_and_bagged_excluded"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var ogre: int = _index_of("ogre")
	if ogre < 0:
		return _fail("%s: ogre missing" % label)
	## Lock HP at 0 so sync cannot revive the seat.
	main.wheel[ogre]["hp"] = 0
	main.wheel[ogre]["hp_locked"] = true
	main._sync_wheel_stats()
	if int(main.wheel[ogre].get("hp", 1)) > 0:
		return _fail("%s: could not keep ogre dead" % label)
	if main._can_mark(ogre, "warhorn"):
		return _fail("%s: dead seat still markable" % label)
	## Bagged seats become empty after Bag of Holding — empty is not markable.
	var mouse: int = _index_of("mouse")
	if mouse < 0:
		return _fail("%s: mouse missing" % label)
	main.wheel[mouse] = {"kind": "empty", "slot": str(main.wheel[mouse].get("slot", ""))}
	if main._can_mark(mouse, "warhorn"):
		return _fail("%s: empty/bagged seat still markable" % label)
	var targets: Array = main._mark_targets("warhorn")
	if targets.has(ogre) or targets.has(mouse):
		return _fail("%s: excluded seats still in targets" % label)
	print("  ok ", label)
	return 0


func _cancel_leaves_unspent() -> int:
	var label := "cancel_leaves_unspent"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var uid: int = _uid_of("warhorn")
	var done := {"v": false}
	var wrap := func() -> void:
		await main._use_item(uid)
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 20.0):
		return _fail("%s: use timed out" % label)
	if main.pending_mark.is_empty():
		return _fail("%s: pending_mark empty after use" % label)
	main._cancel_item_selector()
	await process_frame
	if not main.pending_mark.is_empty():
		return _fail("%s: pending_mark not cleared" % label)
	var it: Dictionary = main._find_item(uid)
	if it.is_empty() or bool(it.get("spent", false)):
		return _fail("%s: item spent/gone after cancel" % label)
	if _uid_of("warhorn") < 0:
		return _fail("%s: warhorn missing from hand" % label)
	print("  ok ", label)
	return 0


func _buff_persists_across_spin() -> int:
	var label := "buff_persists_across_spin"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var face: int = main.facing_index
	var before: int = int(main.wheel[face].get("atk", 0))
	Engine.time_scale = 8.0
	if not await _use_on(face):
		return _fail("%s: use timed out" % label)
	if _bonus_of("goblin") != 3:
		return _fail("%s: warhorn_bonus=%s" % [label, _bonus_of("goblin")])
	if _atk_of("goblin") != before + 3:
		return _fail("%s: atk after buff %s want %s" % [label, _atk_of("goblin"), before + 3])
	main.phase = "fighting"
	main._sync_wheel_stats()
	if _bonus_of("goblin") != 3 or _atk_of("goblin") != before + 3:
		return _fail("%s: bonus lost after sync/spin" % label)
	var ogre: int = _index_of("ogre")
	main.facing_index = ogre
	main._sync_wheel_stats()
	if _bonus_of("goblin") != 3:
		return _fail("%s: bonus lost after flee/face change" % label)
	print("  ok ", label)
	return 0


func _block_buff_non_lowest() -> int:
	var label := "block_buff_non_lowest"
	## Mouse Attack 1 (unique lowest), ogre 5. Buff ogre → Block stays 1.
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "ogre", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var ogr: int = _index_of("ogre")
	var before_lo: int = main._warhorn_lowest_living_atk()
	if before_lo != 1:
		return _fail("%s: expected mouse 1 as lowest, got %s" % [label, before_lo])
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _use_on(ogr):
		return _fail("%s: use timed out" % label)
	if _bonus_of("ogre") != 3:
		return _fail("%s: ogre bonus %s" % [label, _bonus_of("ogre")])
	if main.blk != 1:
		return _fail("%s: blk=%s want 1 (lowest still mouse)" % [label, main.blk])
	print("  ok ", label)
	return 0


func _block_buff_sole_lowest() -> int:
	var label := "block_buff_sole_lowest"
	## Mouse is sole Attack 1. Buff mouse → Attack 4; lowest becomes 3 (goblin) → Block 3.
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var mse: int = _index_of("mouse")
	if mse < 0:
		return _fail("%s: mouse missing" % label)
	if int(main.wheel[mse].get("atk", -1)) != 1:
		return _fail("%s: mouse atk=%s want 1" % [label, main.wheel[mse].get("atk", -1)])
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _use_on(mse):
		return _fail("%s: use timed out" % label)
	if _bonus_of("mouse") != 3:
		return _fail("%s: mouse bonus %s" % [label, _bonus_of("mouse")])
	if _atk_of("mouse") != 4:
		return _fail("%s: mouse atk=%s want 4" % [label, _atk_of("mouse")])
	## After buff, goblin 3 is the new lowest.
	if main.blk != 3:
		return _fail("%s: blk=%s want 3" % [label, main.blk])
	print("  ok ", label)
	return 0


func _block_solo_buffs_self() -> int:
	var label := "block_solo_buffs_self"
	## Solo goblin (Attack 3) → after +3, Block 6.
	var staged: String = _stage(["goblin"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var face: int = main.facing_index
	var before: int = int(main.wheel[face].get("atk", 0))
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _use_on(face):
		return _fail("%s: use timed out" % label)
	var want: int = before + 3
	if main.blk != want:
		return _fail("%s: blk=%s want %s (atk now %s)" % [label, main.blk, want, _atk_of("goblin")])
	print("  ok ", label)
	return 0


func _block_zero_atk() -> int:
	var label := "block_zero_atk"
	## Force a living 0-Attack seat via sticky cut: mouse base 1 + warhorn_bonus -1 isn't available.
	## Instead lock a living seat at Attack 0 (atk_locked) while buffing ogre → Block 0.
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "ogre", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var mse: int = _index_of("mouse")
	var ogr: int = _index_of("ogre")
	main.wheel[mse]["atk"] = 0
	main.wheel[mse]["atk_locked"] = true
	main._sync_wheel_stats()
	if int(main.wheel[mse].get("atk", -1)) != 0:
		return _fail("%s: could not lock mouse at 0" % label)
	main.blk = 0
	Engine.time_scale = 8.0
	if not await _use_on(ogr):
		return _fail("%s: use timed out" % label)
	if main.blk != 0:
		return _fail("%s: blk=%s want 0" % [label, main.blk])
	print("  ok ", label)
	return 0


func _undo_reverts_buff_and_block() -> int:
	var label := "undo_reverts_buff_and_block"
	var staged: String = _stage(["goblin", "ogre", "mouse", "wizard"], "goblin", ["warhorn"])
	if not str(staged).begins_with("ok"):
		return _fail("%s: staging %s" % [label, staged])
	var main: Node = lib.main
	var face: int = main.facing_index
	var before_atk: int = int(main.wheel[face].get("atk", 0))
	main.blk = 1
	var before_blk: int = main.blk
	main._undo_arm()
	Engine.time_scale = 8.0
	if not await _use_on(face):
		return _fail("%s: use timed out" % label)
	if _bonus_of("goblin") != 3 or main.blk <= before_blk:
		return _fail("%s: pre-undo state bad bonus=%s blk=%s" % [label, _bonus_of("goblin"), main.blk])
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
	if _bonus_of("goblin") != 0:
		return _fail("%s: bonus still %s after undo" % [label, _bonus_of("goblin")])
	if _atk_of("goblin") != before_atk:
		return _fail("%s: atk=%s want %s after undo" % [label, _atk_of("goblin"), before_atk])
	if main.blk != before_blk:
		return _fail("%s: blk=%s want %s after undo" % [label, main.blk, before_blk])
	## After Undo the card should be back; accept spent=false or present uid.
	var found := false
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "warhorn":
			found = true
			break
	if not found:
		return _fail("%s: warhorn not restored to hand" % label)
	print("  ok ", label)
	return 0
