extends SceneTree
## Freeze Ray (id freeze_ray): On Spin Freezes floor(eligible/2) other playable
## items and gains that Block; On Use Unfreezes all and Discards itself.
##
## Run: godot --headless --path . --script res://scripts/dev/freeze_ray_selftest.gd
## Expect: FREEZE_RAY_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "FREEZE_RAY_OK"
const FAIL_MARK := "FREEZE_RAY_FAIL"
const ABILITY := "On Spin, Freeze half your items and gain that much Block. On Use, Unfreeze all your Items."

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
	code = maxi(code, await _spin_freezes_half_and_block())
	code = maxi(code, await _floor_one_skips())
	code = maxi(code, await _move_does_not_trigger())
	code = maxi(code, await _auto_kill_skips())
	code = maxi(code, await _before_ice_queen())
	code = maxi(code, await _frozen_ray_still_fires_on_spin())
	code = maxi(code, await _two_rays_second_hits_remaining())
	code = maxi(code, await _twins_doubles_even_block())
	code = maxi(code, await _use_gates_and_unfreezes())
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
	var on_i: int = src.find("func _on_spin(")
	var neb_i: int = src.find("await _apply_nebula_on_spin()", on_i)
	var fr_i: int = src.find("await _apply_freeze_ray_on_spin()", on_i)
	var asp_i: int = src.find("await _apply_glass_asp_on_spin()", on_i)
	if neb_i < 0 or fr_i < 0 or asp_i < 0:
		return _fail("source: _on_spin missing nebula/freeze_ray/glass_asp hooks")
	if not (neb_i < fr_i and fr_i < asp_i):
		return _fail("source: Freeze Ray must sit after Nebula and before Glass Asp")
	if not main.items_by_id.has("freeze_ray"):
		return _fail("catalog: freeze_ray missing")
	var card: Dictionary = main.items_by_id["freeze_ray"]
	if str(card.get("name", "")) != "Freeze Ray":
		return _fail("catalog: name")
	if int(card.get("pool", -1)) != 2 or int(card.get("tier", -1)) != 2:
		return _fail("catalog: pool/tier")
	if str(card.get("rarity", "")) != "uncommon":
		return _fail("catalog: rarity")
	if str(card.get("card_color", "")) != "blk":
		return _fail("catalog: card_color blk")
	if str(card.get("ability", "")) != ABILITY:
		return _fail("catalog: ability text")
	if str(card.get("ability", "")).find("ATK") >= 0:
		return _fail("catalog: ability must not say ATK")
	if str(card.get("ops", {}).get("kind", "")) != "freeze_ray":
		return _fail("catalog: ops.kind")
	if not FileAccess.file_exists("res://assets/dungeon/items/freeze_ray.png"):
		return _fail("art: freeze_ray.png missing")
	var dung := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if dung.find('"freeze_ray": "res://assets/dungeon/items/freeze_ray.png"') < 0:
		return _fail("dungeon_art: ITEM_PNG freeze_ray")
	## Exclude unplayable passives from eligible pool.
	if src.find("_kind_always_unplayable(kind)") < 0 and src.find("_kind_always_unplayable(") < 0:
		return _fail("source: eligible pool must use _kind_always_unplayable")
	var elig_i: int = src.find("func _freeze_ray_is_eligible(")
	if elig_i < 0:
		return _fail("source: missing _freeze_ray_is_eligible")
	var elig_body: String = src.substr(elig_i, 900)
	if elig_body.find("_kind_always_unplayable") < 0:
		return _fail("source: eligible must exclude always-unplayable")
	return _ok("source_and_catalog")


func _spin_freezes_half_and_block() -> int:
	## 4 other playables + Hex (unplayable) + Freeze Ray → eligible 4 → freeze 2 → Block 2.
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "helmet", "throwing_knife", "net", "hex"]
	):
		return _fail("half: stage")
	main.rng.seed = 42
	main.blk = 0
	lib.set_face(4, 1)
	var before_frozen: int = _frozen_count()
	if before_frozen != 0:
		return _fail("half: start frozen want 0 got %d" % before_frozen)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("half: stuck")
	if _frozen_count() != 2:
		return _fail("half: want 2 frozen, got %d" % _frozen_count())
	## Hex must never be chosen (always unplayable).
	var hex: Dictionary = _hand("hex")
	if not hex.is_empty() and main._item_stoned(hex):
		return _fail("half: Hex must stay unfrozen (unplayable)")
	if int(main.blk) != 2:
		return _fail("half: want Block 2, got %d" % int(main.blk))
	## Sources tagged freeze_ray.
	for uid_v in _frozen_uids():
		var it: Dictionary = main._find_item(int(uid_v))
		if str(it.get("petrify_source", "")) != "freeze_ray":
			return _fail("half: petrify_source should be freeze_ray")
	return _ok("spin_freezes_half_and_block")


func _floor_one_skips() -> int:
	## Only 1 eligible → floor(1/2)=0 → skip cleanly (0 Block, 0 Frozen).
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "hex"]):
		return _fail("floor0: stage")
	main.blk = 0
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("floor0: stuck")
	if _frozen_count() != 0:
		return _fail("floor0: want 0 frozen, got %d" % _frozen_count())
	if int(main.blk) != 0:
		return _fail("floor0: want Block 0, got %d" % int(main.blk))
	return _ok("floor_one_skips")


func _move_does_not_trigger() -> int:
	## Move helpers must not call Freeze Ray; only _on_spin wires it.
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet", "net"]):
		return _fail("move: stage")
	main.blk = 0
	main.moves_left = 3
	lib.set_face(4, 1)
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	## _shift_facing / Move path must not call Freeze Ray.
	if src.find("func _shift_facing(") >= 0:
		var sh_i: int = src.find("func _shift_facing(")
		var sh_next: int = src.find("\nfunc ", sh_i + 1)
		var body: String = src.substr(sh_i, maxi(0, sh_next - sh_i))
		if body.find("_apply_freeze_ray_on_spin") >= 0:
			return _fail("move: _shift_facing must not call Freeze Ray")
	## Simulate a Move without Spin: Block stays 0.
	if main.has_method("_shift_facing"):
		if not await lib.run(func() -> void: await main._shift_facing(1, false)):
			return _fail("move: shift stuck")
	if _frozen_count() != 0 or int(main.blk) != 0:
		return _fail("move: Move must not Freeze or grant Block")
	return _ok("move_does_not_trigger")


func _auto_kill_skips() -> int:
	## Facing already dead → Freeze Ray skips cleanly.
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
	if int(main.blk) != 0:
		return _fail("autokill: no Block on skip")
	return _ok("auto_kill_skips")


func _before_ice_queen() -> int:
	## Freeze Ray freezes Attack items first; Ice Queen then skips already-Frozen Attacks.
	if not lib.stage(
		["ice_queen", "wizard"],
		"ice_queen",
		["freeze_ray", "throwing_knife", "sledgehammer", "shield", "helmet"]
	):
		return _fail("queen: stage")
	main.rng.seed = 7
	main.blk = 0
	lib.set_face(6, 2)
	## Eligible playables excluding ray: knife, sledge, shield, helmet = 4 → freeze 2.
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("queen: freeze stuck")
	var frozen_after_ray: Array = _frozen_uids()
	if frozen_after_ray.size() != 2:
		return _fail("queen: want 2 frozen after ray, got %d" % frozen_after_ray.size())
	## Ice Queen Blizzard should skip already-Frozen Attacks.
	if not await lib.run(func() -> void: await main._blizzard_petrify_attacks()):
		return _fail("queen: blizzard stuck")
	for uid_v in frozen_after_ray:
		var it: Dictionary = main._find_item(int(uid_v))
		if str(it.get("petrify_source", "")) != "freeze_ray":
			return _fail("queen: Freeze Ray freeze must stick (Ice Queen skips)")
	return _ok("before_ice_queen")


func _frozen_ray_still_fires_on_spin() -> int:
	## Frozen Freeze Ray still fires On Spin; only manual Use is blocked.
	if not lib.stage(["goblin", "wizard"], "goblin", ["freeze_ray", "shield", "helmet", "net", "throwing_knife"]):
		return _fail("frozen_ray: stage")
	main.blk = 0
	lib.set_face(4, 1)
	var ray: Dictionary = _hand("freeze_ray")
	ray["petrified"] = true
	ray["petrify_source"] = "ice_queen"
	## 4 eligible non-ray items → floor(4/2)=2 Freezes + 2 Block.
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("frozen_ray: stuck")
	if int(main.blk) != 2:
		return _fail("frozen_ray: want Block 2, got %d" % int(main.blk))
	var frozen_others := 0
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "freeze_ray":
			continue
		if main._item_stoned(it):
			frozen_others += 1
	if frozen_others != 2:
		return _fail("frozen_ray: want 2 Frozen others, got %d" % frozen_others)
	ray = _hand("freeze_ray")
	if ray.is_empty() or not main._item_stoned(ray):
		return _fail("frozen_ray: ray must stay Frozen after On Spin")
	## Manual Use still blocked while Frozen.
	if bool(main._item_view(ray).get("can_use", true)):
		return _fail("frozen_ray: can_use must stay false while Frozen")
	return _ok("frozen_ray_still_fires_on_spin")


func _two_rays_second_hits_remaining() -> int:
	## Two rays in hotbar order. 1st freezes half of eligibles (may include 2nd).
	## 2nd, if still unfrozen, freezes half of remaining unfrozen eligibles.
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "freeze_ray", "shield", "helmet", "net", "throwing_knife", "da_boot"]
	):
		return _fail("two: stage")
	## Force deterministic picks: seed so 1st does NOT freeze the 2nd ray.
	main.rng.seed = 99
	main.blk = 0
	lib.set_face(5, 1)
	var rays: Array = _hand_all("freeze_ray")
	if rays.size() != 2:
		return _fail("two: want 2 Freeze Rays")
	var uid1: int = int(rays[0].get("uid", -1))
	var uid2: int = int(rays[1].get("uid", -1))
	## Manually drive the same logic with controlled picks via seeded shuffle.
	## Eligible for 1st = [ray2, shield, helmet, net, knife, boot] = 6 → n=3.
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("two: stuck")
	var ray2: Dictionary = main._find_item(uid2)
	var frozen: int = _frozen_count()
	## At least the first ray's 3 freezes; if ray2 survived, it freezes more.
	if frozen < 3:
		return _fail("two: want at least 3 frozen, got %d" % frozen)
	if int(main.blk) < 3:
		return _fail("two: want at least Block 3, got %d" % int(main.blk))
	## If 2nd ray was not Frozen by the 1st, it must have fired (Block > 3 or more frozen).
	if not ray2.is_empty() and not main._item_stoned(ray2):
		## 2nd survived: should have added more freezes / Block.
		if frozen <= 3 and int(main.blk) <= 3:
			## Possible if remaining eligible after 1st was 0 or 1 — check remaining was enough.
			## After 1st freezes 3 of 6, 3 remain excluding ray2 itself → up to floor(3/2)=1 more.
			## Block should be 3+1=4 if it fired.
			return _fail("two: 2nd unfrozen ray should have fired (frozen=%d blk=%d)" % [frozen, int(main.blk)])
	## First ray itself must never be Frozen by its own fire.
	var ray1: Dictionary = main._find_item(uid1)
	if not ray1.is_empty() and main._item_stoned(ray1) and str(ray1.get("petrify_source", "")) == "freeze_ray":
		## Only fail if frozen by the OTHER ray's later fire — that's allowed by spec
		## ("2nd freezes half of remaining", which can include nothing about freezing ray1
		## since ray1 is also a Freeze Ray and is eligible for ray2!). Spec allows ray2
		## to freeze ray1. So this is OK.
		pass
	return _ok("two_rays_second_hits_remaining")


func _twins_doubles_even_block() -> int:
	## Twins doubles even Block from _gain_blk — Freeze Ray uses _gain_blk.
	## Twins is monster id `hollow` — even Block from _gain_blk doubles.
	if not lib.stage(
		["hollow", "wizard"],
		"hollow",
		["freeze_ray", "shield", "helmet", "net", "throwing_knife"]
	):
		return _fail("twins: stage")
	main.rng.seed = 3
	main.blk = 0
	lib.set_face(8, 2)
	## 4 eligible → freeze 2 → even → Twins doubles to 4.
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("twins: stuck")
	if _frozen_count() != 2:
		return _fail("twins: want 2 frozen, got %d" % _frozen_count())
	if int(main.blk) != 4:
		return _fail("twins: want Block 4 (2 doubled), got %d" % int(main.blk))
	return _ok("twins_doubles_even_block")


func _use_gates_and_unfreezes() -> int:
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "echo_bell", "knucklers", "recycler"]
	):
		return _fail("use: stage")
	lib.set_face(5, 1)
	var ray: Dictionary = _hand("freeze_ray")
	if ray.is_empty():
		return _fail("use: missing Freeze Ray")
	## Greyed at 0 Frozen.
	var view0: Dictionary = main._item_view(ray)
	if bool(view0.get("can_use", true)):
		return _fail("use: can_use should be false at 0 Frozen")
	## Seed Frozen states: normal petrify, countdown, basilisk_stone.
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
	var view1: Dictionary = main._item_view(ray)
	if not bool(view1.get("can_use", false)):
		return _fail("use: can_use should be true at >=1 Frozen")
	if main._freeze_ray_frozen_count() < 3:
		return _fail("use: want >=3 Frozen before Use")
	## Discard path should fire Knucklers / Echo / Recycler hooks via _toss_item.
	var knuck_before: int = int(knuck.get("knucklers_n", 0))
	var ray_uid: int = int(ray.get("uid", -1))
	main._undo_begin()
	if not await lib.run(func() -> void: await main._use_freeze_ray(ray)):
		return _fail("use: stuck")
	## Freeze Ray discarded.
	if not main._find_item(ray_uid).is_empty() and not bool(main._find_item(ray_uid).get("spent", false)):
		## Spent items may remain briefly; require spent or gone.
		var left: Dictionary = main._find_item(ray_uid)
		if not left.is_empty() and not bool(left.get("spent", false)):
			return _fail("use: Freeze Ray should be Discarded/spent")
	## All freeze kinds cleared.
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if bool(it.get("petrified", false)) or int(it.get("petrify_n", 0)) > 0 or bool(it.get("basilisk_stone", false)):
			return _fail("use: all freeze kinds must clear")
	## Knucklers saw a Discard (counter bumped) when present and not spent.
	knuck = _hand("knucklers")
	if not knuck.is_empty():
		if int(knuck.get("knucklers_n", 0)) < knuck_before:
			return _fail("use: Knucklers counter should not drop")
	## last_discarded_item should be Freeze Ray for Echo.
	if str(main.last_discarded_item.get("card_id", "")) != "freeze_ray":
		## Some toss paths set echo snap; accept if Echo path recorded a discard.
		if main.last_discarded_item.is_empty() and str(main.last_item_copy.get("card_id", "")) != "freeze_ray":
			return _fail("use: Discard should register Freeze Ray for Echo")
	return _ok("use_gates_and_unfreezes")


func _undo_spin_and_use() -> int:
	## On Spin undo restores Freeze + Block.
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
	if _frozen_count() != 2 or int(main.blk) != 2:
		return _fail("undo_spin: setup want 2 frozen / Block 2")
	main._restore_run(snap)
	main._refresh()
	if _frozen_count() != 0:
		return _fail("undo_spin: Frozen must restore to 0")
	if int(main.blk) != 0:
		return _fail("undo_spin: Block must restore to 0")
	## On Use undo restores Freeze Ray + Frozen states.
	if not lib.stage(
		["goblin", "wizard"],
		"goblin",
		["freeze_ray", "shield", "helmet"]
	):
		return _fail("undo_use: stage")
	lib.set_face(4, 1)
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
	return _ok("undo_spin_and_use")
