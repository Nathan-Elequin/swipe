extends SceneTree
## Oligarch Wealth Tax rework (Nathan, Dec 24 2026):
## On Enter — swap up to 2 Items via Merchant ladder.
## On Spin — Petrify everything below the highest currently playable rarity.
##
## Run: godot --headless --path . --script res://scripts/dev/oligarch_wealth_tax_rework_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OLIGARCH_WEALTH_TAX_REWORK_OK"
const FAIL_MARK := "OLIGARCH_WEALTH_TAX_REWORK_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	_source_locks()
	await _case_enter_two_swaps()
	await _case_enter_one_legal()
	await _case_enter_zero_legal()
	await _case_enter_waits_for_opening_hand()
	await _case_spin_rare_plus_lower()
	await _case_spin_three_rares()
	await _case_spin_passive_rare()
	await _case_spin_scary_mask()
	await _case_spin_spend_rare_keeps_petrify()
	await _case_lantern_does_not_raise_bar()
	await _case_lantern_plus_rare_stays_free()
	await _case_lantern_look_unique()
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print("%s (%d)" % [FAIL_MARK, fails.size()])
		quit(1)


func _source_locks() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _oligarch_upgrade_pick(") < 0:
		_fail("source: missing _oligarch_upgrade_pick")
	elif src.find("kind\": \"oligarch_upgrade\"") < 0 and src.find('kind": "oligarch_upgrade"') < 0 and src.find("oligarch_upgrade") < 0:
		_fail("source: missing oligarch_upgrade kind")
	elif src.find("func _oligarch_locks_item(") < 0:
		_fail("source: missing _oligarch_locks_item")
	elif src.find("func _oligarch_wait_opening_hand(") < 0:
		_fail("source: missing _oligarch_wait_opening_hand")
	elif src.find("await _run_pending_oligarch_enters()") < 0:
		_fail("source: opening six must kick pending Wealth Tax")
	else:
		_ok("source_locks")
	var cat: String = FileAccess.get_file_as_string("res://data/catalog.json")
	if cat.find("swap 2 Items for a higher Rarity") < 0:
		_fail("catalog: ability text missing")
	else:
		_ok("catalog_ability")
	if cat.find('"id": "tithe_lantern"') < 0 or cat.find('"rarity": "unique"') < 0:
		_fail("catalog: Grandpa's Lantern must be rarity unique")
	else:
		_ok("catalog_lantern_unique")


func _uid(id: String) -> int:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _uids(id: String) -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			out.append(int(it.get("uid", -1)))
	return out


func _item_by_uid(uid: int) -> Dictionary:
	return main._find_item(uid)


func _tier_of_uid(uid: int) -> int:
	var it: Dictionary = _item_by_uid(uid)
	if it.is_empty():
		return -1
	return int(main._stored_item_tier(it))


func _stage_fighting(items: Array, face: String = "goblin") -> bool:
	if not lib.stage(["oligarch", "wraith", "snitch", "golem", face], face, items):
		return false
	main.phase = "fighting"
	main.hp = 10
	main.blk = 0
	main._spin_inflight = false
	main._spin_entering = false
	main._auto_spin_lock = false
	main._auto_spin_again = false
	main._oligarch_forcing = false
	main._pending_goblin_riot_after_oligarch = false
	main._bump_spin_gen_reset_oligarch_tax()
	## Mark enter already done so staging does not re-open the upgrade prompt.
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
	## Headless has no editor feature, so `_qa_busy` cannot block auto-spin.
	## Stay in fighting (not ready) for enter prompts so `_maybe_auto_spin` stays off.
	if main.logic_qa != null:
		main.logic_qa.busy = false
	main._refresh()
	lib.log_clear()
	return true


func _oligarch_seat() -> int:
	return lib.seat_of("oligarch")


func _case_enter_two_swaps() -> void:
	## Curse + Common + Uncommon → two swaps along Merchant ladder.
	## Stay in fighting so headless auto-spin cannot steal the prompt.
	if not _stage_fighting(["spider_egg", "shield", "crossbow"]):
		_fail("enter2: stage")
		return
	var oi: int = _oligarch_seat()
	main.wheel[oi]["oligarch_gifted"] = false
	var before_ids: Array = []
	for it in main.hotbar:
		before_ids.append(str(it.get("card_id", "")))
	var egg_uid: int = _uid("spider_egg")
	var shield_uid: int = _uid("shield")
	var legal_n: int = main._merchant_legal_uids().size()
	if legal_n < 2:
		_fail("enter2: expected >=2 legal, got %d" % legal_n)
		return
	var done := {"v": false}
	var wrap := func() -> void:
		await main._maybe_oligarch_spawn(oi)
		done["v"] = true
	wrap.call()
	## Wait for prompt, then pick two distinct items.
	for _i in 180:
		if main._oligarch_upgrade_open():
			break
		await process_frame
	if not main._oligarch_upgrade_open():
		_fail("enter2: prompt never opened (legal was %d)" % legal_n)
		return
	if int(main.pending_feed.get("need", 0)) != 2:
		_fail("enter2: need should be 2, got %s" % main.pending_feed.get("need"))
		return
	await main._oligarch_upgrade_pick(egg_uid)
	## Give the spawn loop a frame, but do not let it auto-pick (busy=false).
	await process_frame
	if not main._oligarch_upgrade_open():
		_fail("enter2: should still need second pick (need=%s uids=%s)" % [
			main.pending_feed.get("need"), main.pending_feed.get("uids")
		])
		return
	if int(main.pending_feed.get("need", 0)) != 1:
		_fail("enter2: need should be 1 after first pick")
		return
	## Second pick must still be the original Common (not the upgraded curse).
	if main.pending_feed.get("uids", []).has(egg_uid):
		_fail("enter2: swapped uid still offered")
		return
	await main._oligarch_upgrade_pick(shield_uid)
	for _i in 240:
		if done["v"]:
			break
		await process_frame
	if not done["v"]:
		_fail("enter2: spawn did not finish")
		return
	if main._oligarch_upgrade_open():
		_fail("enter2: prompt still open")
		return
	## spider_egg (curse/0) → tier 1; shield (1) → tier 2.
	var after_tiers: Array = []
	for it in main.hotbar:
		after_tiers.append(main._stored_item_tier(it))
	var has_t1 := false
	var has_t2_or_more := false
	for t in after_tiers:
		if int(t) == 1:
			has_t1 = true
		if int(t) >= 2:
			has_t2_or_more = true
	if not has_t1:
		_fail("enter2: expected a Common (curse upgrade), tiers=%s" % str(after_tiers))
		return
	if not has_t2_or_more:
		_fail("enter2: expected Uncommon+ after Common upgrade, tiers=%s" % str(after_tiers))
		return
	## crossbow untouched.
	if _uid("crossbow") < 0:
		_fail("enter2: crossbow should remain")
		return
	_ok("enter_two_swaps (%s → tiers %s)" % [str(before_ids), str(after_tiers)])


func _case_enter_one_legal() -> void:
	if not _stage_fighting(["shield"]):
		_fail("enter1: stage")
		return
	var oi: int = _oligarch_seat()
	main.wheel[oi]["oligarch_gifted"] = false
	var shield_uid: int = _uid("shield")
	if main._merchant_legal_uids().is_empty():
		_fail("enter1: shield should be legal")
		return
	var done := {"v": false}
	var wrap := func() -> void:
		await main._maybe_oligarch_spawn(oi)
		done["v"] = true
	wrap.call()
	for _i in 180:
		if main._oligarch_upgrade_open():
			break
		await process_frame
	if not main._oligarch_upgrade_open():
		_fail("enter1: prompt never opened")
		return
	if int(main.pending_feed.get("need", 0)) != 1:
		_fail("enter1: need should be 1")
		return
	await main._oligarch_upgrade_pick(shield_uid)
	for _i in 240:
		if done["v"]:
			break
		await process_frame
	if not done["v"] or main._oligarch_upgrade_open():
		_fail("enter1: did not complete")
		return
	if main.hotbar.size() != 1:
		_fail("enter1: hand size changed (%d)" % main.hotbar.size())
		return
	if main._stored_item_tier(main.hotbar[0]) != 2:
		_fail("enter1: expected Uncommon after Common upgrade (got tier %s)" % main._stored_item_tier(main.hotbar[0]))
		return
	_ok("enter_one_legal")


func _case_enter_zero_legal() -> void:
	## Empty hand: skip cleanly.
	if not _stage_fighting([]):
		_fail("enter0: stage")
		return
	var oi: int = _oligarch_seat()
	main.wheel[oi]["oligarch_gifted"] = false
	var stuck: String = await lib.act(func() -> void: await main._maybe_oligarch_spawn(oi), 10.0)
	if stuck != "":
		_fail("enter0: stuck %s" % stuck)
		return
	if main._oligarch_upgrade_open():
		_fail("enter0: opened prompt with no items")
		return
	if bool(main.wheel[oi].get("oligarch_gifted", false)) != true:
		_fail("enter0: should still mark enter as done")
		return
	_ok("enter_zero_legal")


func _case_enter_waits_for_opening_hand() -> void:
	## Starting-wheel Enter during dungeon setup (phase draft, not delve_begin)
	## must not tax leftovers like Lantern + soup. After the opening six land,
	## the prompt opens against the full hand.
	if not _stage_fighting(["tithe_lantern", "pacemaker"]):
		_fail("wait_open: stage")
		return
	var oi: int = _oligarch_seat()
	main.wheel[oi]["oligarch_gifted"] = false
	main.in_delve = true
	main.phase = "draft"
	main.draft_action = "busy"
	main.facing_index = -1
	var stuck_early: String = await lib.act(func() -> void: await main._maybe_oligarch_spawn(oi), 5.0)
	if stuck_early != "":
		_fail("wait_open: early spawn stuck %s" % stuck_early)
		return
	if main._oligarch_upgrade_open():
		_fail("wait_open: taxed before the opening six")
		return
	if bool(main.wheel[oi].get("oligarch_gifted", false)):
		_fail("wait_open: enter marked done before the opening six")
		return
	for id in ["shield", "crossbow", "helmet", "longbow"]:
		main.hotbar.append(main._make_item(id))
	main.draft_action = "delve_begin"
	var legal_n: int = main._merchant_legal_uids().size()
	if legal_n < 2:
		_fail("wait_open: expected a full hand of legal swaps, got %d" % legal_n)
		return
	var done := {"v": false}
	var wrap := func() -> void:
		await main._run_pending_oligarch_enters()
		done["v"] = true
	wrap.call()
	for _i in 180:
		if main._oligarch_upgrade_open():
			break
		await process_frame
	if not main._oligarch_upgrade_open():
		_fail("wait_open: prompt never opened after opening six")
		return
	if int(main.pending_feed.get("need", 0)) != 2:
		_fail("wait_open: need should be 2 after opening six, got %s" % main.pending_feed.get("need"))
		return
	var offered: Array = main.pending_feed.get("uids", [])
	if offered.size() < 2:
		_fail("wait_open: expected the full hand offered, got %s" % str(offered))
		return
	await main._oligarch_upgrade_pick(int(offered[0]))
	offered = main.pending_feed.get("uids", [])
	if not offered.is_empty():
		await main._oligarch_upgrade_pick(int(offered[0]))
	for _i in 240:
		if done["v"] and not main._oligarch_upgrade_open():
			break
		await process_frame
	if main._oligarch_upgrade_open():
		_fail("wait_open: prompt still open after picks")
		return
	_ok("enter_waits_for_opening_hand (legal %d)" % legal_n)


func _apply_tax() -> String:
	main.phase = "fighting"
	main._bump_spin_gen_reset_oligarch_tax()
	main._spin_gen += 1
	var gen: int = int(main._spin_gen)
	return await lib.act(func() -> void: await main._apply_oligarch_on_spin(gen), 30.0)


func _case_spin_rare_plus_lower() -> void:
	## Playable Rare + Uncommons + Commons → petrify Uncommons & Commons, keep Rare.
	if not _stage_fighting(["breastplate", "crossbow", "shield", "helmet"]):
		_fail("spin_rare: stage")
		return
	main.hp = 10
	main._refresh()
	var stuck: String = await _apply_tax()
	if stuck != "":
		_fail("spin_rare: stuck %s" % stuck)
		return
	var rare: Dictionary = _item_by_uid(_uid("breastplate"))
	if rare.is_empty() or main._oligarch_locks_item(rare):
		_fail("spin_rare: Rare should stay free")
		return
	for id in ["crossbow", "shield", "helmet"]:
		var it: Dictionary = _item_by_uid(_uid(id))
		if it.is_empty() or not main._oligarch_locks_item(it):
			_fail("spin_rare: %s should be locked" % id)
			return
	_ok("spin_rare_plus_lower")


func _case_spin_three_rares() -> void:
	## Three playable Rares + lower → keep all Rares, petrify lower.
	if not _stage_fighting(["breastplate", "stone_wall", "echo_bell", "crossbow", "shield"]):
		_fail("spin_3r: stage")
		return
	main.hp = 10
	main._refresh()
	var stuck: String = await _apply_tax()
	if stuck != "":
		_fail("spin_3r: stuck %s" % stuck)
		return
	for id in ["breastplate", "stone_wall", "echo_bell"]:
		var it: Dictionary = _item_by_uid(_uid(id))
		if it.is_empty() or main._oligarch_locks_item(it):
			_fail("spin_3r: Rare %s should stay free" % id)
			return
	for id in ["crossbow", "shield"]:
		var it2: Dictionary = _item_by_uid(_uid(id))
		if it2.is_empty() or not main._oligarch_locks_item(it2):
			_fail("spin_3r: %s should be locked" % id)
			return
	_ok("spin_three_rares")


func _case_spin_passive_rare() -> void:
	## Revival Potion (unplayable Rare) + playable Uncommons + Commons:
	## highest playable = Uncommon → keep Uncommons + Potion, petrify Commons.
	if not _stage_fighting(["healing_potion", "crossbow", "fangs", "shield", "helmet"]):
		_fail("spin_passive: stage")
		return
	main.hp = 10
	main._refresh()
	## Confirm potion is not playable.
	var pot: Dictionary = _item_by_uid(_uid("healing_potion"))
	if pot.is_empty() or bool(main._item_view(pot).get("can_use", true)):
		_fail("spin_passive: Revival Potion should be unplayable")
		return
	var xb: Dictionary = _item_by_uid(_uid("crossbow"))
	if xb.is_empty() or not bool(main._item_view(xb).get("can_use", false)):
		_fail("spin_passive: Crossbow should be playable Uncommon")
		return
	var stuck: String = await _apply_tax()
	if stuck != "":
		_fail("spin_passive: stuck %s" % stuck)
		return
	pot = _item_by_uid(_uid("healing_potion"))
	if pot.is_empty() or main._oligarch_locks_item(pot):
		_fail("spin_passive: Revival Potion must not lock (not clickable)")
		return
	for id in ["crossbow", "fangs"]:
		var it: Dictionary = _item_by_uid(_uid(id))
		if it.is_empty() or main._oligarch_locks_item(it):
			_fail("spin_passive: Uncommon %s should stay free" % id)
			return
	for id in ["shield", "helmet"]:
		var it2: Dictionary = _item_by_uid(_uid(id))
		if it2.is_empty() or not main._oligarch_locks_item(it2):
			_fail("spin_passive: Common %s should be locked" % id)
			return
	_ok("spin_passive_rare")


func _case_spin_scary_mask() -> void:
	## Non-lethal Scary Mask (situationally unplayable) ignored for highest playable tier.
	if not _stage_fighting(["scary_mask", "crossbow", "shield", "helmet"], "goblin"):
		_fail("spin_mask: stage")
		return
	main.hp = 10
	## Goblin ATK is low; mask is non-lethal with high HP.
	var face: int = main.facing_index
	if face >= 0:
		main.wheel[face]["atk"] = 1
		main.wheel[face]["atk_locked"] = true
	main._refresh()
	var mask: Dictionary = _item_by_uid(_uid("scary_mask"))
	if mask.is_empty():
		_fail("spin_mask: missing Scary Mask")
		return
	if bool(main._item_view(mask).get("can_use", true)):
		_fail("spin_mask: Scary Mask should be unplayable (non-lethal)")
		return
	var xb: Dictionary = _item_by_uid(_uid("crossbow"))
	if xb.is_empty() or not bool(main._item_view(xb).get("can_use", false)):
		_fail("spin_mask: Crossbow should be playable")
		return
	var stuck: String = await _apply_tax()
	if stuck != "":
		_fail("spin_mask: stuck %s" % stuck)
		return
	mask = _item_by_uid(_uid("scary_mask"))
	xb = _item_by_uid(_uid("crossbow"))
	if mask.is_empty() or main._oligarch_locks_item(mask):
		_fail("spin_mask: Scary Mask should stay free (tier >= highest playable)")
		return
	if xb.is_empty() or main._oligarch_locks_item(xb):
		_fail("spin_mask: playable Uncommon should stay free")
		return
	for id in ["shield", "helmet"]:
		var it: Dictionary = _item_by_uid(_uid(id))
		if it.is_empty() or not main._oligarch_locks_item(it):
			_fail("spin_mask: Common %s should be locked" % id)
			return
	_ok("spin_scary_mask")


func _case_spin_spend_rare_keeps_petrify() -> void:
	## Spending the Rare drops highest clickable to Uncommon immediately.
	if not _stage_fighting(["breastplate", "crossbow", "shield"]):
		_fail("spend: stage")
		return
	main.hp = 10
	main._refresh()
	var xb: Dictionary = _item_by_uid(_uid("crossbow"))
	var shield: Dictionary = _item_by_uid(_uid("shield"))
	if xb.is_empty() or not main._oligarch_locks_item(xb):
		_fail("spend: crossbow should start locked")
		return
	if shield.is_empty() or not main._oligarch_locks_item(shield):
		_fail("spend: shield should start locked")
		return
	var rare: Dictionary = _item_by_uid(_uid("breastplate"))
	rare["spent"] = true
	main._refresh()
	xb = _item_by_uid(_uid("crossbow"))
	shield = _item_by_uid(_uid("shield"))
	if xb.is_empty() or main._oligarch_locks_item(xb):
		_fail("spend: Uncommon should unlock after Rare spent")
		return
	if shield.is_empty() or not main._oligarch_locks_item(shield):
		_fail("spend: Common should stay locked under Uncommon")
		return
	_ok("spin_spend_rare_unlocks_uncommon")


func _case_lantern_does_not_raise_bar() -> void:
	## Unique Lantern + Commons: Commons stay clickable. Lantern never sets the Rare bar.
	if not _stage_fighting(["tithe_lantern", "shield", "helmet"]):
		_fail("lantern_bar: stage")
		return
	main.hp = 10
	main._refresh()
	var lantern: Dictionary = _item_by_uid(_uid("tithe_lantern"))
	if lantern.is_empty() or not main._item_is_unique(lantern):
		_fail("lantern_bar: lantern should be Unique")
		return
	if main._oligarch_locks_item(lantern):
		_fail("lantern_bar: Unique must never be petrified")
		return
	for id in ["shield", "helmet"]:
		var it: Dictionary = _item_by_uid(_uid(id))
		if it.is_empty() or main._oligarch_locks_item(it):
			_fail("lantern_bar: Common %s must stay clickable" % id)
			return
	if main._stored_item_tier(lantern) != 3:
		_fail("lantern_bar: stored tier should stay 3 for Beggar/Will")
		return
	_ok("lantern_does_not_raise_bar")


func _case_lantern_plus_rare_stays_free() -> void:
	## Unique + real Rare + Common: Rare is the bar. Common petrifies. Lantern stays free.
	if not _stage_fighting(["tithe_lantern", "breastplate", "shield"]):
		_fail("lantern_rare: stage")
		return
	main.hp = 10
	main._refresh()
	var lantern: Dictionary = _item_by_uid(_uid("tithe_lantern"))
	var rare: Dictionary = _item_by_uid(_uid("breastplate"))
	var shield: Dictionary = _item_by_uid(_uid("shield"))
	if lantern.is_empty() or main._oligarch_locks_item(lantern):
		_fail("lantern_rare: Unique must stay clickable beside a Rare")
		return
	if rare.is_empty() or main._oligarch_locks_item(rare):
		_fail("lantern_rare: Rare should stay free")
		return
	if shield.is_empty() or not main._oligarch_locks_item(shield):
		_fail("lantern_rare: Common should petrify under the Rare")
		return
	_ok("lantern_plus_rare_stays_free")


func _case_lantern_look_unique() -> void:
	if not _stage_fighting(["tithe_lantern", "breastplate"]):
		_fail("lantern_look: stage")
		return
	var lantern: Dictionary = _item_by_uid(_uid("tithe_lantern"))
	var rare: Dictionary = _item_by_uid(_uid("breastplate"))
	var look: Dictionary = main._item_look(lantern)
	var rare_look: Dictionary = main._item_look(rare)
	if str(look.get("rank", "")) != "Unique":
		_fail("lantern_look: inspect rank want Unique got %s" % look.get("rank"))
		return
	if bool(look.get("curse", true)):
		_fail("lantern_look: must not look like a Curse")
		return
	var lamp: Color = preload("res://scripts/ui/rank_colors.gd").unique_metal()
	var gold: Color = preload("res://scripts/ui/rank_colors.gd").BOSS
	var metal: Color = look.get("metal", Color.BLACK)
	if metal != lamp:
		_fail("lantern_look: metal should be Unique lamp, not Rare gold")
		return
	if rare_look.get("metal", Color.BLACK) == lamp:
		_fail("lantern_look: Rare must keep gold metal")
		return
	if gold == lamp:
		_fail("lantern_look: Unique metal must not equal Rare gold")
		return
	_ok("lantern_look_unique")
