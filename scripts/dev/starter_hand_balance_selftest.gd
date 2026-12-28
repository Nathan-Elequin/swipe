extends SceneTree
## Slice 6: hidden opening-hand balance — role coverage + 10,000-trial Monte Carlo.
## Run: godot --headless --path . --script res://scripts/dev/starter_hand_balance_selftest.gd
## Expect STARTER_HAND_BALANCE_OK. Prints simulated before/after rates (not live F5).

const BALANCE := preload("res://scripts/starter_hand_balance.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const OK_MARK := "STARTER_HAND_BALANCE_OK"
const FAIL_MARK := "STARTER_HAND_BALANCE_FAIL"
const TRIALS := 10000

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	failed = _role_coverage() or failed
	failed = _unit_cases() or failed
	failed = _monte_carlo() or failed
	failed = _source_locks() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(label: String, ok: bool) -> bool:
	if ok:
		return false
	print("FAIL ", label)
	return true


func _role_coverage() -> bool:
	var bad := false
	var cat: Dictionary = SHELL.read_json("res://data/catalog.json")
	var missing: Array = []
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		var st: String = str(it.get("status", "live"))
		if st == "hold" or st == "retired":
			continue
		var iid: String = str(it.get("id", ""))
		if iid == "":
			continue
		if BALANCE.roles_of_id(iid).is_empty():
			missing.append(iid)
	bad = _check("every live/todo catalog item has roles", missing.is_empty()) or bad
	if not missing.is_empty():
		print("  missing roles: ", missing)
	bad = _check("lantern is Attack (Defeat three)", BALANCE.roles_of_id("tithe_lantern").has(BALANCE.ROLE_ATTACK)) or bad
	bad = _check("Net is Block", BALANCE.roles_of_id("net").has(BALANCE.ROLE_BLOCK)) or bad
	bad = _check("Poison Flask is Attack", BALANCE.roles_of_id("poison_flask").has(BALANCE.ROLE_ATTACK)) or bad
	bad = _check("Chakram is Attack+Block", BALANCE.roles_of_id("chakram").has(BALANCE.ROLE_ATTACK) and BALANCE.roles_of_id("chakram").has(BALANCE.ROLE_BLOCK)) or bad
	bad = _check("Hammock is Utility", BALANCE.roles_of_id("hammock").has(BALANCE.ROLE_UTILITY)) or bad
	return bad


func _unit_cases() -> bool:
	var bad := false
	var items_by_id: Dictionary = _items_by_id()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	## Missing Block → one same-rank Block swap. Lantern stays.
	var dealt: Array = [
		{"card_id": "sai", "pack_tier": 1},
		{"card_id": "throwing_knife", "pack_tier": 1},
		{"card_id": "lollipop", "pack_tier": 1},
		{"card_id": "ale_flagon", "pack_tier": 2},
		{"card_id": "cursed_scroll", "pack_tier": 1},
		{"card_id": "tithe_lantern", "pack_tier": 3},
	]
	var cand: Array = ["shield", "helmet", "net", "medallion", "da_boot"]
	var plan: Dictionary = BALANCE.plan_swap(dealt, [], cand, items_by_id, rng)
	bad = _check("missing Block plans a swap", not plan.is_empty()) or bad
	bad = _check("never swaps Lantern", str(plan.get("removed_id", "")) != "tithe_lantern") or bad
	bad = _check("swap keeps rarity", int(plan.get("tier", -1)) == int(items_by_id.get(str(plan.get("removed_id", "")), {}).get("tier", int(plan.get("tier", -1))))) or bad
	if not plan.is_empty():
		var new_roles: Array = BALANCE.roles_of_id(str(plan.get("new_id", "")))
		bad = _check("replacement adds Block", new_roles.has(BALANCE.ROLE_BLOCK)) or bad

	## Carried Block covers the hole → no forced swap.
	rng.seed = 7
	var carried: Array = [{"card_id": "shield", "pack_tier": 1}]
	var dealt2: Array = [
		{"card_id": "sai", "pack_tier": 1},
		{"card_id": "throwing_knife", "pack_tier": 1},
		{"card_id": "lollipop", "pack_tier": 1},
		{"card_id": "ale_flagon", "pack_tier": 2},
		{"card_id": "cursed_scroll", "pack_tier": 1},
		{"card_id": "hammock", "pack_tier": 1},
	]
	var plan2: Dictionary = BALANCE.plan_swap(dealt2, carried, ["net", "helmet", "poison_flask"], items_by_id, rng)
	## Has Attack (sai) + Block (carried shield) + Utility → no must, Utility present → empty.
	bad = _check("carried Block skips must-swap", plan2.is_empty()) or bad

	## Never replace a carried item: only dealt indices are eligible.
	rng.seed = 99
	var carried_only_block: Array = [{"card_id": "shield", "pack_tier": 1}]
	var dealt3: Array = [
		{"card_id": "lollipop", "pack_tier": 1},
		{"card_id": "ale_flagon", "pack_tier": 2},
		{"card_id": "cursed_scroll", "pack_tier": 1},
		{"card_id": "victory_flask", "pack_tier": 2},
		{"card_id": "lantern", "pack_tier": 3},
		{"card_id": "hammock", "pack_tier": 1},
	]
	var plan3: Dictionary = BALANCE.plan_swap(
		dealt3, carried_only_block, ["sai", "throwing_knife", "poison_flask"], items_by_id, rng
	)
	bad = _check("missing Attack with carried Block still swaps dealt", not plan3.is_empty()) or bad
	if not plan3.is_empty():
		bad = _check("removed id was dealt not carried", str(plan3.get("removed_id", "")) != "shield") or bad

	return bad


func _monte_carlo() -> bool:
	var bad := false
	var items_by_id: Dictionary = _items_by_id()
	var by_tier := {1: [], 2: [], 3: []}
	for iid in items_by_id.keys():
		var card: Dictionary = items_by_id[iid]
		var st: String = str(card.get("status", "live"))
		if st != "live":
			continue
		if int(card.get("pool", 0)) < 1:
			continue
		if BALANCE.roles_of_id(str(iid)).is_empty():
			continue
		## Skip grant-only / always-starter / tokens for the simulated mill bag.
		var flags: Dictionary = card.get("flags", {})
		if bool(flags.get("grant_only", false)):
			continue
		if bool(flags.get("always_starter", false)):
			continue
		if str(card.get("card_color", "")) == "token" or str(card.get("card_color", "")) == "egg":
			continue
		var t: int = clampi(int(card.get("tier", 1)), 1, 3)
		(by_tier[t] as Array).append(str(iid))
	for t2 in [1, 2, 3]:
		bad = _check("simulated bag has tier %d" % t2, (by_tier[t2] as Array).size() >= 3) or bad

	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228

	var before_miss_a := 0
	var before_miss_b := 0
	var before_miss_u := 0
	var after_miss_a := 0
	var after_miss_b := 0
	var after_miss_u := 0
	var swaps := 0
	var lantern_swaps := 0
	var carried_swaps := 0
	var rarity_breaks := 0
	var multi_swaps := 0
	var must_opportunities := 0
	var must_swaps := 0

	for _n in TRIALS:
		var grant_lantern: bool = rng.randf() < 0.35
		var carried_n: int = rng.randi_range(0, 2)
		var carried: Array = []
		var used := {}
		for _c in carried_n:
			var ct: int = rng.randi_range(1, 3)
			var pick_c: String = _pick(by_tier, ct, used, rng)
			if pick_c == "":
				continue
			used[pick_c] = true
			carried.append({"card_id": pick_c, "pack_tier": ct, "_carried": true})

		var tiers: Array = SHELL.starter_tiers(rules, rng)
		var random_n: int = SHELL.opening_random_starter_count(rules, grant_lantern)
		while tiers.size() > random_n:
			tiers.pop_back()
		var dealt: Array = []
		for raw_t in tiers:
			var t: int = int(raw_t)
			var pick: String = _pick(by_tier, t, used, rng)
			if pick == "":
				continue
			used[pick] = true
			dealt.append({"card_id": pick, "pack_tier": t})
		if grant_lantern:
			dealt.append({"card_id": "tithe_lantern", "pack_tier": 3})

		var before_hand: Array = carried.duplicate()
		before_hand.append_array(dealt)
		var before_roles: Dictionary = BALANCE.roles_present(before_hand)
		var before_miss: Dictionary = BALANCE.missing_roles(before_roles)
		if bool(before_miss[BALANCE.ROLE_ATTACK]):
			before_miss_a += 1
		if bool(before_miss[BALANCE.ROLE_BLOCK]):
			before_miss_b += 1
		if bool(before_miss[BALANCE.ROLE_UTILITY]):
			before_miss_u += 1
		var needs_must: bool = bool(before_miss[BALANCE.ROLE_ATTACK]) or bool(before_miss[BALANCE.ROLE_BLOCK])
		if needs_must:
			must_opportunities += 1

		var candidates: Array = []
		for t3 in [1, 2, 3]:
			for iid2 in by_tier[t3]:
				if used.has(str(iid2)):
					continue
				candidates.append(str(iid2))

		var plan: Dictionary = BALANCE.plan_swap(dealt, carried, candidates, items_by_id, rng)
		var swap_count := 0
		if not plan.is_empty():
			swap_count = 1
			swaps += 1
			if str(plan.get("reason", "")) == "must":
				must_swaps += 1
			if str(plan.get("removed_id", "")) == "tithe_lantern":
				lantern_swaps += 1
			## Carried ids are never replaceable.
			for raw_c in carried:
				if str(raw_c.get("card_id", "")) == str(plan.get("removed_id", "")):
					carried_swaps += 1
					break
			var old_tier: int = int(plan.get("tier", -1))
			var new_card: Dictionary = items_by_id.get(str(plan.get("new_id", "")), {})
			if int(new_card.get("tier", -2)) != old_tier:
				rarity_breaks += 1
			## Apply once only (at most one swap).
			var idx: int = int(plan.get("index", -1))
			if idx >= 0 and idx < dealt.size():
				dealt[idx] = {
					"card_id": str(plan.get("new_id", "")),
					"pack_tier": old_tier,
				}
			## A second plan on the balanced hand must be empty for Attack/Block must-cases,
			## and may only soft-roll Utility (ignore soft by forcing a fresh rng path later).
			var plan2: Dictionary = BALANCE.plan_swap(dealt, carried, candidates, items_by_id, rng)
			if not plan2.is_empty() and str(plan.get("reason", "")) == "must" and str(plan2.get("reason", "")) == "must":
				multi_swaps += 1

		var after_hand: Array = carried.duplicate()
		after_hand.append_array(dealt)
		var after_roles: Dictionary = BALANCE.roles_present(after_hand)
		var after_miss: Dictionary = BALANCE.missing_roles(after_roles)
		if bool(after_miss[BALANCE.ROLE_ATTACK]):
			after_miss_a += 1
		if bool(after_miss[BALANCE.ROLE_BLOCK]):
			after_miss_b += 1
		if bool(after_miss[BALANCE.ROLE_UTILITY]):
			after_miss_u += 1

	print("SIMULATED_OPENING_HAND_BALANCE trials=%d" % TRIALS)
	print(
		"SIM before_missing Attack=%.2f%% Block=%.2f%% Utility=%.2f%%"
		% [
			100.0 * float(before_miss_a) / float(TRIALS),
			100.0 * float(before_miss_b) / float(TRIALS),
			100.0 * float(before_miss_u) / float(TRIALS),
		]
	)
	print(
		"SIM after_missing Attack=%.2f%% Block=%.2f%% Utility=%.2f%%"
		% [
			100.0 * float(after_miss_a) / float(TRIALS),
			100.0 * float(after_miss_b) / float(TRIALS),
			100.0 * float(after_miss_u) / float(TRIALS),
		]
	)
	var swap_rate: float = 100.0 * float(swaps) / float(TRIALS)
	print("SIM swap_rate=%.2f%% swaps=%d must_opportunities=%d must_swaps=%d" % [swap_rate, swaps, must_opportunities, must_swaps])
	print(
		"SIM invariants lantern_swaps=%d carried_swaps=%d rarity_breaks=%d multi_must_swaps=%d"
		% [lantern_swaps, carried_swaps, rarity_breaks, multi_swaps]
	)

	bad = _check("0 swapped Lanterns", lantern_swaps == 0) or bad
	bad = _check("0 swapped carried items", carried_swaps == 0) or bad
	bad = _check("exact rarity preservation", rarity_breaks == 0) or bad
	bad = _check("at most one must-swap per deal", multi_swaps == 0) or bad
	## Reasonable swap rate: some deals need help, not most.
	bad = _check("swap rate below 55%", swap_rate < 55.0) or bad
	bad = _check("swap rate above 1%", swap_rate > 1.0) or bad
	bad = _check("Attack missing rate drops after balance", after_miss_a < before_miss_a) or bad
	bad = _check("Block missing rate drops after balance", after_miss_b < before_miss_b) or bad
	## Must opportunities should usually get a swap when candidates exist.
	if must_opportunities > 0:
		var must_fill: float = float(must_swaps) / float(must_opportunities)
		print("SIM must_fill_rate=%.2f%%" % (100.0 * must_fill))
		bad = _check("most must-opportunities get a swap", must_fill > 0.85) or bad
	return bad


func _source_locks() -> bool:
	var bad := false
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("main preloads starter_hand_balance", main_src.find('preload("res://scripts/starter_hand_balance.gd")') >= 0) or bad
	bad = _check("main calls balance before deal", main_src.find("_starter_hand_balance_adjust(queue)") >= 0) or bad
	bad = _check("main never preloads scripts/dev balance selftest", main_src.find("starter_hand_balance_selftest") < 0) or bad
	var grant: int = main_src.find("func _campaign_grant_starter_six")
	var deal: int = main_src.find("await _deal_opening_hand(queue)", grant)
	var adj: int = main_src.find("_starter_hand_balance_adjust(queue)", grant)
	bad = _check("adjust sits before _deal_opening_hand", grant >= 0 and adj > grant and deal > adj) or bad
	var cand_fn: int = main_src.find("func _starter_hand_balance_candidates")
	var opener_fn: int = main_src.find("func _starter_hand_balance_opener_ok")
	var cand_end: int = main_src.find("\nfunc ", cand_fn + 1)
	var cand_body: String = ""
	if cand_fn >= 0 and cand_end > cand_fn:
		cand_body = main_src.substr(cand_fn, cand_end - cand_fn)
	var opener_end: int = main_src.find("\nfunc ", opener_fn + 1)
	var opener_body: String = ""
	if opener_fn >= 0 and opener_end > opener_fn:
		opener_body = main_src.substr(opener_fn, opener_end - opener_fn)
	bad = _check("opener_ok helper exists", opener_fn >= 0) or bad
	bad = _check("candidates do not walk all items_by_id", cand_body.find("items_by_id.keys()") < 0) or bad
	bad = _check("candidates use runtime mill items", cand_body.find('runtime.get("items"') >= 0) or bad
	bad = _check("candidates call opener_ok", cand_body.find("_starter_hand_balance_opener_ok") >= 0) or bad
	bad = _check("opener_ok requires live status", opener_body.find('!= "live"') >= 0) or bad
	var wheel: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	bad = _check("boss_wheel untouched by this slice file ref", wheel.find("starter_hand_balance") < 0) or bad
	var playlist: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel_will_unlock_playlist.gd")
	bad = _check("Ctrl+F9 playlist has starter_hand_balance stop", playlist.find("starter_hand_balance") >= 0) or bad
	var smoke: String = FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	bad = _check("tip smoke lists this selftest", smoke.find("starter_hand_balance_selftest.gd") >= 0) or bad
	return bad


func _items_by_id() -> Dictionary:
	var cat: Dictionary = SHELL.read_json("res://data/catalog.json")
	var out := {}
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		var iid: String = str(it.get("id", ""))
		if iid != "":
			out[iid] = it
	return out


func _pick(by_tier: Dictionary, tier: int, used: Dictionary, rng: RandomNumberGenerator) -> String:
	var bag: Array = []
	for iid in by_tier.get(tier, []):
		if used.has(str(iid)):
			continue
		bag.append(str(iid))
	if bag.is_empty():
		for t in [1, 2, 3]:
			for iid2 in by_tier.get(t, []):
				if used.has(str(iid2)):
					continue
				bag.append(str(iid2))
			if not bag.is_empty():
				break
	if bag.is_empty():
		return ""
	return str(bag[rng.randi_range(0, bag.size() - 1)])
