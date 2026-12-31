extends SceneTree
## Freeze Ray: On Spin Freezes 1 other playable item. While held, skip next-Spin
## melt. Use Unfreezes all for 2 Block each, then Discards.
##
## Run: godot --headless --path . --script res://scripts/dev/freeze_ray_selftest.gd
## Expect: FREEZE_RAY_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "FREEZE_RAY_OK"
const FAIL_MARK := "FREEZE_RAY_FAIL"
const ABILITY := "Unfreeze your Items and Gain 2 Block for each. On Spin, Freeze 1 Item. While you have this, your Items never Unfreeze."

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


func _hand_all(cid: String) -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			out.append(it)
	return out


func _frozen_count() -> int:
	var n: int = 0
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("spent", false)):
			continue
		if main._item_stoned(it):
			n += 1
	return n


func _frozen_uids() -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("spent", false)):
			continue
		if main._item_stoned(it):
			out.append(int(it.get("uid", -1)))
	return out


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
	code = maxi(code, await _spin_freezes_one_no_block())
	code = maxi(code, await _one_eligible_freezes())
	code = maxi(code, await _move_does_not_trigger())
	code = maxi(code, await _auto_kill_skips())
	code = maxi(code, await _before_ice_queen())
	code = maxi(code, await _frozen_ray_still_fires_on_spin())
	code = maxi(code, await _two_rays_each_freeze_one())
	code = maxi(code, await _use_block_and_unfreeze())
	code = maxi(code, await _twins_doubles_use_block())
	code = maxi(code, await _held_skips_spin_melt())
	code = maxi(code, await _undo_spin_and_use())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"freeze_ray": {"kind": "freeze_ray"}') < 0 and src.find("\"freeze_ray\": {\"kind\": \"freeze_ray\"}") < 0:
		return _fail("source: ITEM_OPS freeze_ray missing")
	if src.find("func _apply_freeze_ray_on_spin(") < 0:
		return _fail("source: missing _apply_freeze_ray_on_spin")
	if src.find("func _use_freeze_ray(") < 0:
		return _fail("source: missing _use_freeze_ray")
	if src.find("func _hand_holds_freeze_ray(") < 0:
		return _fail("source: missing _hand_holds_freeze_ray")
	var on_i: int = src.find("func _on_spin(")
	var neb_i: int = src.find("await _apply_nebula_on_spin()", on_i)
	var fr_i: int = src.find("await _apply_freeze_ray_on_spin()", on_i)
	var asp_i: int = src.find("await _apply_glass_asp_on_spin()", on_i)
	if neb_i < 0 or fr_i < 0 or asp_i < 0:
		return _fail("source: _on_spin missing nebula/freeze_ray/glass_asp hooks")
	if not (neb_i < fr_i and fr_i < asp_i):
		return _fail("source: Freeze Ray must sit after Nebula and before Glass Asp")
	var clear_i: int = src.find("func _clear_petrify(")
	var clear_next: int = src.find("\nfunc ", clear_i + 1)
	var clear_body: String = src.substr(clear_i, maxi(0, clear_next - clear_i))
	if clear_body.find("_hand_holds_freeze_ray") < 0:
		return _fail("source: _clear_petrify must skip melt while Freeze Ray is held")
	if not main.items_by_id.has("freeze_ray"):
		return _fail("catalog: freeze_ray missing")
	var card: Dictionary = main.items_by_id["freeze_ray"]
	if str(card.get("name", "")) != "Freeze Ray":
		return _fail("catalog: name")
	if int(card.get("pool", -1)) != 2 or int(card.get("tier", -1)) != 2:
		return _fail("catalog: pool/tier")
	if str(card.get("ability", "")) != ABILITY:
		return _fail("catalog: ability text")
	if str(card.get("ability", "")).find("ATK") >= 0:
		return _fail("catalog: ability must not say ATK")
	if str(card.get("ops", {}).get("kind", "")) != "freeze_ray":
		return _fail("catalog: ops.kind")
	if not FileAccess.file_exists("res://assets/dungeon/items/freeze_ray.png"):
		return _fail("art: freeze_ray.png missing")
	var elig_i: int = src.find("func _freeze_ray_is_eligible(")
	if elig_i < 0:
		return _fail("source: missing _freeze_ray_is_eligible")
	var elig_body: String = src.substr(elig_i, 900)
	if elig_body.find("_kind_always_unplayable") < 0:
		return _fail("source: eligible must exclude always-unplayable")
	return _ok("source_and_catalog")


func _spin_freezes_one_no_block() -> int:
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "helmet", "throwing_knife", "net", "hex"]
	):
		return _fail("one: stage")
	main.rng.seed = 42
	main.blk = 0
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("one: stuck")
	if _frozen_count() != 1:
		return _fail("one: want 1 frozen, got %d" % _frozen_count())
	var hex: Dictionary = _hand("hex")
	if not hex.is_empty() and main._item_stoned(hex):
		return _fail("one: Hex must stay unfrozen")
	if int(main.blk) != 0:
		return _fail("one: Spin must not grant Block, got %d" % int(main.blk))
	for uid_v in _frozen_uids():
		var it: Dictionary = main._find_item(int(uid_v))
		if str(it.get("petrify_source", "")) != "freeze_ray":
			return _fail("one: petrify_source should be freeze_ray")
	return _ok("spin_freezes_one_no_block")


func _one_eligible_freezes() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "hex"]):
		return _fail("elig1: stage")
	main.blk = 0
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("elig1: stuck")
	if _frozen_count() != 1:
		return _fail("elig1: want 1 frozen, got %d" % _frozen_count())
	var shield: Dictionary = _hand("shield")
	if shield.is_empty() or not main._item_stoned(shield):
		return _fail("elig1: Shield should freeze")
	if int(main.blk) != 0:
		return _fail("elig1: no Block on Spin")
	return _ok("one_eligible_freezes")


func _move_does_not_trigger() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet", "net"]):
		return _fail("move: stage")
	main.blk = 0
	main.moves_left = 3
	lib.set_face(4, 1)
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _shift_facing(") >= 0:
		var sh_i: int = src.find("func _shift_facing(")
		var sh_next: int = src.find("\nfunc ", sh_i + 1)
		var body: String = src.substr(sh_i, maxi(0, sh_next - sh_i))
		if body.find("_apply_freeze_ray_on_spin") >= 0:
			return _fail("move: _shift_facing must not call Freeze Ray")
	if main.has_method("_shift_facing"):
		if not await lib.run(func() -> void: await main._shift_facing(1, false)):
			return _fail("move: shift stuck")
	if _frozen_count() != 0 or int(main.blk) != 0:
		return _fail("move: Move must not Freeze or grant Block")
	return _ok("move_does_not_trigger")


func _auto_kill_skips() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet", "net", "throwing_knife"]):
		return _fail("autokill: stage")
	main.blk = 0
	lib.set_face(0, 1)
	if int(main.wheel[main.facing_index].get("hp", 1)) > 0:
		main.wheel[main.facing_index]["hp"] = 0
		main._refresh()
	if main._facing_can_act():
		return _fail("autokill: facing should be dead")
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("autokill: stuck")
	if _frozen_count() != 0:
		return _fail("autokill: must skip when facing dead")
	return _ok("auto_kill_skips")


func _before_ice_queen() -> int:
	if not lib.stage(
		["ice_queen", "wizard"],
		"ice_queen",
		["freeze_ray", "throwing_knife", "sledgehammer", "shield", "helmet"]
	):
		return _fail("queen: stage")
	main.rng.seed = 7
	main.blk = 0
	lib.set_face(6, 2)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("queen: freeze stuck")
	var frozen_after_ray: Array = _frozen_uids()
	if frozen_after_ray.size() != 1:
		return _fail("queen: want 1 frozen after ray, got %d" % frozen_after_ray.size())
	if not await lib.run(func() -> void: await main._blizzard_petrify_attacks()):
		return _fail("queen: blizzard stuck")
	for uid_v in frozen_after_ray:
		var it: Dictionary = main._find_item(int(uid_v))
		if str(it.get("petrify_source", "")) != "freeze_ray":
			return _fail("queen: Freeze Ray freeze must stick (Ice Queen skips)")
	return _ok("before_ice_queen")


func _frozen_ray_still_fires_on_spin() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet", "net", "throwing_knife"]):
		return _fail("frozen_ray: stage")
	main.blk = 0
	lib.set_face(4, 1)
	var ray: Dictionary = _hand("freeze_ray")
	ray["petrified"] = true
	ray["petrify_source"] = "ice_queen"
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("frozen_ray: stuck")
	if int(main.blk) != 0:
		return _fail("frozen_ray: Spin must not grant Block")
	var frozen_others := 0
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "freeze_ray":
			continue
		if main._item_stoned(it):
			frozen_others += 1
	if frozen_others != 1:
		return _fail("frozen_ray: want 1 Frozen other, got %d" % frozen_others)
	ray = _hand("freeze_ray")
	if ray.is_empty() or not main._item_stoned(ray):
		return _fail("frozen_ray: ray must stay Frozen after On Spin")
	if bool(main._item_view(ray).get("can_use", true)):
		return _fail("frozen_ray: can_use must stay false while Frozen")
	return _ok("frozen_ray_still_fires_on_spin")


func _two_rays_each_freeze_one() -> int:
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "freeze_ray", "shield", "helmet", "net", "throwing_knife"]
	):
		return _fail("two: stage")
	main.rng.seed = 99
	main.blk = 0
	lib.set_face(5, 1)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("two: stuck")
	if _frozen_count() != 2:
		return _fail("two: want 2 frozen (one each), got %d" % _frozen_count())
	if int(main.blk) != 0:
		return _fail("two: Spin must not grant Block")
	return _ok("two_rays_each_freeze_one")


func _use_block_and_unfreeze() -> int:
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "echo_bell", "knucklers", "recycler"]
	):
		return _fail("use: stage")
	lib.set_face(5, 1)
	main.blk = 0
	var ray: Dictionary = _hand("freeze_ray")
	if ray.is_empty():
		return _fail("use: missing Freeze Ray")
	var view0: Dictionary = main._item_view(ray)
	if bool(view0.get("can_use", true)):
		return _fail("use: can_use should be false at 0 Frozen")
	var shield: Dictionary = _hand("shield")
	var echo: Dictionary = _hand("echo_bell")
	var knuck: Dictionary = _hand("knucklers")
	shield["petrified"] = true
	shield["petrify_source"] = "freeze_ray"
	echo["petrify_n"] = 2
	echo["petrify_source"] = "basilisk"
	knuck["basilisk_stone"] = true
	main._refresh()
	ray = _hand("freeze_ray")
	if not bool(main._item_view(ray).get("can_use", false)):
		return _fail("use: can_use should be true at >=1 Frozen")
	if main._freeze_ray_frozen_count() < 3:
		return _fail("use: want >=3 Frozen before Use")
	var ray_uid: int = int(ray.get("uid", -1))
	main._undo_begin()
	if not await lib.run(func() -> void: await main._use_freeze_ray(ray)):
		return _fail("use: stuck")
	if int(main.blk) != 6:
		return _fail("use: want Block 6 (2×3), got %d" % int(main.blk))
	var left: Dictionary = main._find_item(ray_uid)
	if not left.is_empty() and not bool(left.get("spent", false)):
		return _fail("use: Freeze Ray should be Discarded/spent")
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("petrified", false)) or int(it.get("petrify_n", 0)) > 0 or bool(it.get("basilisk_stone", false)):
			return _fail("use: all freeze kinds must clear")
	return _ok("use_block_and_unfreeze")


func _twins_doubles_use_block() -> int:
	if not lib.stage(["hollow", "wizard"], "hollow", ["freeze_ray", "shield"]):
		return _fail("twins: stage")
	lib.set_face(8, 2)
	main.blk = 0
	var shield: Dictionary = _hand("shield")
	shield["petrified"] = true
	shield["petrify_source"] = "ice_queen"
	var ray: Dictionary = _hand("freeze_ray")
	main._undo_begin()
	if not await lib.run(func() -> void: await main._use_freeze_ray(ray)):
		return _fail("twins: stuck")
	## 1 Frozen → 2 Block, Twins doubles even to 4.
	if int(main.blk) != 4:
		return _fail("twins: want Block 4, got %d" % int(main.blk))
	return _ok("twins_doubles_use_block")


func _held_skips_spin_melt() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet"]):
		return _fail("melt: stage")
	lib.set_face(4, 1)
	var shield: Dictionary = _hand("shield")
	shield["petrified"] = true
	shield["petrify_source"] = "ice_queen"
	if not await lib.run(func() -> void: await main._clear_petrify()):
		return _fail("melt: stuck")
	shield = _hand("shield")
	if shield.is_empty() or not bool(shield.get("petrified", false)):
		return _fail("melt: Ice Queen ice must stay while Freeze Ray is in hand")
	return _ok("held_skips_spin_melt")


func _undo_spin_and_use() -> int:
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "helmet", "net", "throwing_knife"]
	):
		return _fail("undo_spin: stage")
	main.rng.seed = 11
	main.blk = 0
	lib.set_face(4, 1)
	var snap: Dictionary = main._capture_run()
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("undo_spin: stuck")
	if _frozen_count() != 1:
		return _fail("undo_spin: setup want 1 frozen")
	main._restore_run(snap)
	main._refresh()
	if _frozen_count() != 0:
		return _fail("undo_spin: Frozen must restore to 0")
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet"]):
		return _fail("undo_use: stage")
	lib.set_face(4, 1)
	main.blk = 0
	var ray: Dictionary = _hand("freeze_ray")
	var shield: Dictionary = _hand("shield")
	shield["petrified"] = true
	shield["petrify_source"] = "freeze_ray"
	var snap2: Dictionary = main._capture_run()
	main._undo_begin()
	if not await lib.run(func() -> void: await main._use_freeze_ray(ray)):
		return _fail("undo_use: stuck")
	main._restore_run(snap2)
	main._refresh()
	ray = _hand("freeze_ray")
	shield = _hand("shield")
	if ray.is_empty():
		return _fail("undo_use: Freeze Ray must return")
	if not bool(shield.get("petrified", false)):
		return _fail("undo_use: Shield must be Frozen again")
	if int(main.blk) != 0:
		return _fail("undo_use: Block must restore")
	return _ok("undo_spin_and_use")
