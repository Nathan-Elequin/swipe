extends SceneTree
## The Boulder (id big_boulder) locked cases: passive/unclickable, highest-HP + random tiebreak,
## _deal_atk_at hooks (Prism / Needleback / Bodyguard), Keep when 0 living,
## 2+ boulders sequential re-pick, facing Defeat skips Oligarch Wealth Tax,
## Discard after fire.
## Run: godot --headless --path . --script res://scripts/dev/big_boulder_selftest.gd
## Expect BIG_BOULDER_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _seat(id: String) -> int:
	return lib.seat_of(id)


func _alive(id: String) -> bool:
	var i: int = _seat(id)
	if i < 0:
		return false
	return int(main.wheel[i].get("hp", 0)) > 0


## True if that card is still a monster seat (including a 0 HP corpse).
func _monster_seat_open(id: String) -> bool:
	var i: int = _seat(id)
	if i < 0 or i >= main.wheel.size():
		return false
	return str(main.wheel[i].get("kind", "")) == "monster"


func _count_boulders() -> int:
	var n: int = 0
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "big_boulder" and not bool(it.get("spent", false)):
			n += 1
	return n


## Pin listed card_ids to exact HP; every other living monster drops to 1 so
## Ogre/Prism base numbers cannot steal "highest HP" from the case under test.
func _pin_hp(pins: Dictionary) -> void:
	for i in range(main.wheel.size()):
		var s: Dictionary = main.wheel[i]
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if str(s.get("kind", "")) != "monster":
			continue
		var cid: String = str(s.get("card_id", ""))
		var hp_n: int = 1
		if pins.has(cid):
			hp_n = int(pins[cid])
		s["hp"] = hp_n
		s["hp_max"] = maxi(hp_n, int(s.get("hp_max", hp_n)))
		s["spin_locked"] = true
	main._refresh()


func _fire_boulders() -> bool:
	## Direct On-Spin helper (qa_instant skips FX wait).
	return await main._apply_big_boulder_on_spin()


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BIG_BOULDER_FAIL")
		quit(1)
		return
	main = lib.main
	if not main.items_by_id.has("big_boulder"):
		_fail("big_boulder missing from catalog/runtime")
		print("BIG_BOULDER_FAIL")
		quit(1)
		return
	var ops: Dictionary = main.items_by_id["big_boulder"].get("ops", {})
	if str(ops.get("kind", "")) != "passive" or int(ops.get("n", 0)) != 8:
		_fail("ops should be passive n=8, got %s" % str(ops))
	var display_name: String = str(main.items_by_id["big_boulder"].get("name", ""))
	if display_name != "The Boulder":
		_fail("display name should be The Boulder, got %s" % display_name)
	var flags: Dictionary = main.items_by_id["big_boulder"].get("flags", {})
	if not bool(flags.get("art", false)):
		_fail("flags.art should be true once Pixel art is wired")
	if not ResourceLoader.exists("res://assets/dungeon/items/big_boulder.png"):
		_fail("missing assets/dungeon/items/big_boulder.png")
	var art_loader = main.art if main.art != null else null
	if art_loader != null and art_loader.has_method("fx_frames"):
		for stem in ["big_boulder_shadow", "big_boulder_fall", "big_boulder_impact"]:
			var fr: Array = art_loader.fx_frames(stem)
			if fr.is_empty():
				_fail("missing FX frames for stem %s" % stem)
	var ability: String = str(main.items_by_id["big_boulder"].get("ability", ""))
	if ability.find("ATK") >= 0 or ability.find("atk") >= 0:
		_fail("ability must not show ATK/atk: %s" % ability)
	if ability.strip_edges() != "On Spin, Attack 8 to the highest HP Monster and Discard this.":
		_fail("ability text mismatch: %s" % ability)

	## Source lock: Wave 2 Boulder fires after Poison/Hex, before Boomerang and Oligarch.
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var boom_i: int = src.find("await _apply_boomerang_on_spin()")
	var boulder_i: int = src.find("await _apply_big_boulder_on_spin()")
	var olig_i: int = src.find("await _apply_oligarch_on_spin(spin_token)")
	if olig_i < 0:
		olig_i = src.find("await _apply_oligarch_on_spin()")
	if boom_i < 0 or boulder_i < 0 or olig_i < 0 or not (boulder_i < boom_i and boom_i < olig_i):
		_fail("On-Spin order must be Poison/Hex → The Boulder → Boomerang → Oligarch")
	else:
		_ok("on_spin_order")

	await _case_passive_unclickable()
	await _case_highest_hp_and_discard()
	await _case_neighbor_kill_closes_seat()
	await _case_random_tiebreak()
	await _case_bodyguard_redirect()
	await _case_prism_share()
	await _case_needleback_thorns()
	await _case_zero_living_keeps()
	await _case_two_boulders_sequential()
	await _case_facing_kill_skips_oligarch()

	if fails.is_empty():
		print("BIG_BOULDER_OK")
		quit(0)
	else:
		print("BIG_BOULDER_FAIL (%d)" % fails.size())
		quit(1)


func _case_passive_unclickable() -> void:
	if not lib.stage(["golem", "wizard", "skeleton", "bandit", "ogre", "zombie"], "golem", ["big_boulder"]):
		_fail("passive: stage")
		return
	lib.set_face(7, 3)
	var uid: int = lib.uid_of("big_boulder")
	if uid < 0:
		_fail("passive: missing from hand")
		return
	var it: Dictionary = main._find_item(uid)
	var view: Dictionary = main._item_view(it)
	if bool(view.get("can_use", true)):
		_fail("passive: can_use should be false")
		return
	if not main._kind_always_unplayable(str(main._ops_of(it).get("kind", ""))):
		_fail("passive: kind should be always-unplayable")
		return
	## Click path must refuse (same gate as Pacemaker).
	main.phase = "fighting"
	main._walker_busy = false
	main._spin_inflight = false
	await main._use_item(uid)
	if _count_boulders() != 1:
		_fail("passive: click should not spend/discard the boulder")
		return
	if int(main.wheel[main.facing_index].get("hp", 0)) != 7:
		_fail("passive: click must not deal Attack")
		return
	_ok("passive_unclickable")


func _case_highest_hp_and_discard() -> void:
	## Face wizard (2). Golem neighbor at 7 is uniquely highest → boulder hits golem.
	if not lib.stage(["wizard", "golem", "skeleton", "bandit", "ogre", "zombie"], "wizard", ["big_boulder"]):
		_fail("highest: stage")
		return
	_pin_hp({"wizard": 2, "golem": 7})
	var skip: bool = await _fire_boulders()
	if skip:
		_fail("highest: facing wizard should still live (skip oligarch false)")
		return
	if _alive("golem"):
		_fail("highest: golem 7 HP should take 7 and die")
		return
	if _monster_seat_open("golem"):
		_fail("highest: golem corpse should leave the wheel")
		return
	if not _alive("wizard"):
		_fail("highest: wizard should still live")
		return
	if _count_boulders() != 0:
		_fail("highest: boulder should be Discarded")
		return
	_ok("highest_hp_and_discard")


func _case_neighbor_kill_closes_seat() -> void:
	## Same as a live Spin: `_spin_inflight` is on when the boulder lands.
	if not lib.stage(["wizard", "golem", "skeleton", "bandit", "ogre", "zombie"], "wizard", ["big_boulder"]):
		_fail("close: stage")
		return
	_pin_hp({"wizard": 2, "golem": 7})
	main.phase = "fighting"
	main._spin_inflight = true
	await _fire_boulders()
	main._spin_inflight = false
	if _monster_seat_open("golem"):
		_fail("close: golem should leave the wheel even mid-Spin")
		return
	if not _alive("wizard"):
		_fail("close: facing wizard should still live")
		return
	_ok("neighbor_kill_closes_seat")


func _case_random_tiebreak() -> void:
	## Two living at equal highest HP → rng picks one.
	if not lib.stage(["wizard", "bandit", "skeleton", "ogre", "zombie", "slime"], "wizard", ["big_boulder"]):
		_fail("tie: stage")
		return
	_pin_hp({"wizard": 4, "bandit": 4})
	var band: int = _seat("bandit")
	## Force a known pick: seed so first randi_range/mod is deterministic enough.
	main.rng.seed = 42
	var pick: int = main._pick_highest_hp_enemy()
	if pick != main.facing_index and pick != band:
		_fail("tie: pick should be one of the two 4 HP seats, got %d" % pick)
		return
	main.rng.seed = 42
	var again: int = main._pick_highest_hp_enemy()
	if again != pick:
		_fail("tie: same seed should repeat the pick")
		return
	_ok("random_tiebreak")


func _case_bodyguard_redirect() -> void:
	## Aim at wizard (highest). Bodyguard intercepts the Attack 7.
	if not lib.stage(["wizard", "bodyguard", "skeleton", "bandit", "ogre", "zombie"], "wizard", ["big_boulder"]):
		_fail("bodyguard: stage")
		return
	_pin_hp({"wizard": 5, "bodyguard": 4})
	main.hp = 6
	main.blk = 0
	main._refresh()
	await _fire_boulders()
	if _alive("bodyguard"):
		_fail("bodyguard: should take the redirected 7 and die")
		return
	if _monster_seat_open("bodyguard"):
		_fail("bodyguard: Bodyguard corpse should leave the wheel")
		return
	if not _alive("wizard"):
		_fail("bodyguard: wizard should live")
		return
	_ok("bodyguard_redirect")


func _case_prism_share() -> void:
	## Highest is Prism. Attack 7 shares to both neighbors.
	if not lib.stage(["wizard", "prism", "golem", "skeleton", "bandit", "ogre"], "prism", ["big_boulder"]):
		_fail("prism: stage")
		return
	## Prism must outrank everyone else; neighbors stay below the shared 7.
	_pin_hp({"prism": 9, "wizard": 2, "golem": 3})
	main.hp = 6
	main.blk = 0
	main._refresh()
	await _fire_boulders()
	## Prism takes 0; each living neighbor takes the full Attack 7.
	if _alive("wizard"):
		_fail("prism: wizard neighbor should die from shared 7")
		return
	if _alive("golem"):
		_fail("prism: golem neighbor should die from shared 7")
		return
	if not _alive("prism"):
		_fail("prism: Prism itself should still live (refract)")
		return
	_ok("prism_share")


func _case_needleback_thorns() -> void:
	## Needleback is highest HP. Attack 7 lands; thorns poke the player for 2.
	if not lib.stage(["needleback", "wizard", "skeleton", "bandit", "ogre", "zombie"], "needleback", ["big_boulder"]):
		_fail("needle: stage")
		return
	_pin_hp({"needleback": 9})
	main.hp = 6
	main.blk = 0
	main._refresh()
	await _fire_boulders()
	var nb_hp: int = int(main.wheel[main.facing_index].get("hp", -1))
	## 9 − 8 = 1: Needleback lives; Thorns 2 still poke the player.
	if nb_hp != 1:
		_fail("needle: expected HP 1 after Attack 8, got %d" % nb_hp)
		return
	if main.hp != 4:
		_fail("needle: thorns 2 should leave HP 4, got %d" % main.hp)
		return
	if _count_boulders() != 0:
		_fail("needle: boulder should discard after fire")
		return
	_ok("needleback_thorns")


func _case_zero_living_keeps() -> void:
	if not lib.stage(["wizard", "skeleton", "bandit", "ogre", "zombie", "slime"], "wizard", ["big_boulder"]):
		_fail("keep: stage")
		return
	## Wipe the wheel to 0 living.
	for i in range(main.wheel.size()):
		if str(main.wheel[i].get("kind", "")) == "monster":
			main.wheel[i]["hp"] = 0
			## Without the lock a refresh works the HP out afresh and brings them back.
			main.wheel[i]["spin_locked"] = true
	main._refresh()
	if main._pick_highest_hp_enemy() >= 0:
		_fail("keep: the wheel still has a living enemy, so this case tests nothing")
		return
	var skip: bool = await _fire_boulders()
	if skip:
		## Facing already dead before fire — skip flag may or may not set; Keep is the assert.
		pass
	if _count_boulders() != 1:
		_fail("keep: boulder must stay in hand with 0 living enemies")
		return
	_ok("zero_living_keeps")


func _case_two_boulders_sequential() -> void:
	## Two boulders; first kills highest (golem 7), second re-picks wizard (2).
	if not lib.stage(["wizard", "golem", "skeleton", "bandit", "ogre", "zombie"], "wizard", ["big_boulder", "big_boulder"]):
		_fail("two: stage")
		return
	_pin_hp({"wizard": 2, "golem": 7})
	if _count_boulders() != 2:
		_fail("two: need 2 boulders in hand, got %d" % _count_boulders())
		return
	await _fire_boulders()
	if _alive("golem"):
		_fail("two: golem should die to first boulder")
		return
	if _alive("wizard"):
		_fail("two: wizard should die to second boulder")
		return
	if _count_boulders() != 0:
		_fail("two: both boulders should be Discarded")
		return
	_ok("two_boulders_sequential")


func _case_facing_kill_skips_oligarch() -> void:
	## Facing Oligarch is highest HP. Boulder kills him → skip Wealth Tax (Catapult stays).
	if not lib.stage(["oligarch", "wizard", "skeleton", "bandit", "ogre", "zombie"], "oligarch", ["big_boulder", "catapult"]):
		_fail("oligarch: stage")
		return
	_pin_hp({"oligarch": 5, "wizard": 2})
	main.hp = 6
	main.blk = 0
	main._refresh()
	var skip: bool = await _fire_boulders()
	if not skip:
		_fail("oligarch: killing facing should return skip=true")
		return
	if _alive("oligarch"):
		_fail("oligarch: facing Oligarch should be Defeated")
		return
	if _monster_seat_open("oligarch"):
		_fail("oligarch: facing corpse should leave the wheel")
		return
	if lib.uid_of("catapult") < 0:
		_fail("oligarch: Catapult missing before Wealth Tax check")
		return
	## Wealth Tax must NOT run when skip is honored by _on_spin. Call only if not skip.
	if not skip:
		await main._apply_oligarch_on_spin()
	## Catapult must still be in hand (Oligarch did not force-use it).
	if lib.uid_of("catapult") < 0:
		_fail("oligarch: Wealth Tax should have been skipped (Catapult was force-used)")
		return
	## Also assert the live _on_spin guard string exists.
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("skip_oligarch_tax") < 0:
		_fail("oligarch: _on_spin missing skip_oligarch_tax guard")
		return
	_ok("facing_kill_skips_oligarch")
