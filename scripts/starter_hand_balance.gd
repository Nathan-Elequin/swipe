extends RefCounted
class_name StarterHandBalance
## Slice 6: hidden opening-hand balance for the Adventure starter six.
##
## Pure rules only (no nodes). `_campaign_grant_starter_six` deals with the usual
## starter_item_mix, then calls `plan_swap` once before `_deal_opening_hand`.
## At most one quiet same-rank swap so the combined hand (carried + dealt) is not
## missing Attack or Block; Utility soft-fill is 50%. Players never see a message.

const ROLE_ATTACK := "attack"
const ROLE_BLOCK := "block"
const ROLE_UTILITY := "utility"
const LANTERN_ID := "tithe_lantern"

## Every live / todo item id → one or more hidden roles. Dual-purpose cards list both.
## Attack includes Poison and instant Defeat. Block includes Attack-reduction (Net).
## Utility covers Heal, Flee, Move, Copy, silence, and similar.
const ROLES := {
	"abacus": ["block"],
	"ale_flagon": ["utility"],
	"anchor": ["block"],
	"arrow_head": ["attack"],
	"bag_of_holding": ["attack"],
	"bag_of_marbles": ["utility"],
	"ballistic_knife_vest": ["utility"],
	"ballistic_knives": ["attack"],
	"big_boulder": ["attack"],
	"big_shard": ["attack"],
	"blight_flight": ["attack", "utility"],
	"blightblade": ["attack"],
	"blood_bank": ["attack"],
	"blood_chalice": ["utility"],
	"blood_pact": ["utility"],
	"bloody_gauntlets": ["attack"],
	"bola": ["attack"],
	"boomerang": ["attack"],
	"bounty": ["attack", "utility"],
	"bracers": ["block"],
	"breastplate": ["block"],
	"catapult": ["attack", "utility"],
	"chakram": ["attack", "block"],
	"cleaver": ["attack"],
	"croc_duster": ["attack"],
	"crossbow": ["attack"],
	"crowbar": ["attack"],
	"cursed_scroll": ["utility"],
	"da_boot": ["attack"],
	"double_axe": ["attack"],
	"double_buckler": ["block"],
	"echo_bell": ["utility"],
	"exhaustion": ["utility"],
	"fairy_in_a_bottle": ["utility"],
	"fan_knives": ["attack"],
	"fangs": ["attack"],
	"flare_gun": ["utility"],
	"flying_saucer": ["block", "utility"],
	"freeze_ray": ["block"],
	"gelatinous_cube_curse": ["attack"],
	"glass_cannon": ["attack"],
	"grappling_hook": ["utility"],
	"grief_jar": ["block"],
	"grimoire": ["attack"],
	"hammock": ["utility"],
	"healing_potion": ["utility"],
	"helmet": ["block"],
	"hex": ["attack"],
	"homunculus": ["utility"],
	"iron_chain": ["attack"],
	"kiss_of_death": ["attack"],
	"knucklers": ["attack"],
	"lantern": ["utility"],
	"last_match": ["attack"],
	"left_bracer": ["block"],
	"lollipop": ["utility"],
	"longbow": ["attack"],
	"love_potion": ["attack"],
	"lucky_nickel": ["block"],
	"marble": ["attack", "block"],
	"measuring_tape": ["attack"],
	"medallion": ["block"],
	"medium_shard": ["attack"],
	"miasma": ["attack"],
	"mirror_shard": ["block"],
	"mute_stone": ["utility"],
	"napalm": ["attack"],
	"nebula": ["utility"],
	"net": ["block"],
	"ofuda": ["attack"],
	"orb": ["attack"],
	"ouroboros_band": ["utility"],
	"pacemaker": ["utility"],
	"padlock": ["attack"],
	"pain_mail": ["block"],
	"pocketwatch": ["attack"],
	"poison_flask": ["attack"],
	"polymorph": ["attack"],
	"quiet_bell": ["utility"],
	"recycler": ["utility"],
	"rubber_vest": ["utility"],
	"rust": ["block"],
	"sai": ["attack"],
	"scary_mask": ["utility"],
	"shardplate": ["block"],
	"shield": ["block"],
	"shrapnel_crossbow": ["attack"],
	"shrapnel_gun": ["utility"],
	"shrapnel_longbow": ["attack"],
	"shuriken": ["attack", "utility"],
	"signpost": ["block"],
	"sledgehammer": ["attack"],
	"sling": ["utility"],
	"small_shard": ["attack"],
	"smoke_bomb": ["utility"],
	"spider_egg": ["utility"],
	"spiked_flail": ["attack"],
	"spiked_shield": ["attack", "block"],
	"spinning_top": ["attack"],
	"steel_drum": ["attack"],
	"stone_wall": ["block"],
	"swift_sneaks": ["utility"],
	"tesla_coil": ["attack"],
	"throwing_knife": ["attack"],
	"tithe_lantern": ["attack"],
	"toll": ["utility"],
	"venom_veins": ["attack"],
	"victory_flask": ["utility"],
	"wand_of_nope": ["utility"],
	"warhorn": ["block"],
	"wastebasket": ["block"],
	"wrecking_ball": ["attack"],
}


static func roles_of_id(id: String) -> Array:
	var key := str(id)
	if ROLES.has(key):
		return (ROLES[key] as Array).duplicate()
	return []


static func card_id_of(it: Dictionary) -> String:
	return str(it.get("card_id", it.get("id", "")))


static func pack_tier_of(it: Dictionary, items_by_id: Dictionary = {}) -> int:
	var t: int = int(it.get("pack_tier", 0))
	if t < 1:
		t = int(it.get("tier", 0))
	if t < 1:
		var cid := card_id_of(it)
		t = int(items_by_id.get(cid, {}).get("tier", 0))
	return clampi(t, 1, 3)


## Tokens / curses / empty junk do not count toward the opening mix.
static func is_useful(it: Dictionary) -> bool:
	if typeof(it) != TYPE_DICTIONARY:
		return false
	if bool(it.get("junk", false)):
		return false
	var cid := card_id_of(it)
	if cid == "":
		return false
	if cid == LANTERN_ID:
		return true
	## Explicit token / curse shells still list roles, but opening balance ignores them.
	if bool(it.get("is_token", false)) or bool(it.get("is_curse", false)):
		return false
	return roles_of_id(cid).size() > 0


static func roles_present(items: Array) -> Dictionary:
	var out := {}
	for raw in items:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		if not is_useful(it):
			continue
		for role in roles_of_id(card_id_of(it)):
			out[str(role)] = true
	return out


static func role_counts(items: Array) -> Dictionary:
	var out := {ROLE_ATTACK: 0, ROLE_BLOCK: 0, ROLE_UTILITY: 0}
	for raw in items:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		if not is_useful(it):
			continue
		for role in roles_of_id(card_id_of(it)):
			var r := str(role)
			out[r] = int(out.get(r, 0)) + 1
	return out


static func missing_roles(present: Dictionary) -> Dictionary:
	return {
		ROLE_ATTACK: not bool(present.get(ROLE_ATTACK, false)),
		ROLE_BLOCK: not bool(present.get(ROLE_BLOCK, false)),
		ROLE_UTILITY: not bool(present.get(ROLE_UTILITY, false)),
	}


## One-swap plan. Empty Dictionary = leave the dealt hand alone.
## `candidates` is unlocked item ids that may replace a dealt slot (same rarity).
static func plan_swap(
	dealt: Array,
	carried: Array,
	candidates: Array,
	items_by_id: Dictionary,
	rng: RandomNumberGenerator
) -> Dictionary:
	if dealt.is_empty() or rng == null:
		return {}
	var combined: Array = []
	for raw in carried:
		if typeof(raw) == TYPE_DICTIONARY:
			combined.append(raw)
	for raw2 in dealt:
		if typeof(raw2) == TYPE_DICTIONARY:
			combined.append(raw2)
	var present: Dictionary = roles_present(combined)
	var miss: Dictionary = missing_roles(present)
	var need_attack: bool = bool(miss[ROLE_ATTACK])
	var need_block: bool = bool(miss[ROLE_BLOCK])
	var need_utility: bool = bool(miss[ROLE_UTILITY])
	var must: bool = need_attack or need_block
	var soft: bool = (not must) and need_utility and rng.randf() < 0.5
	if not must and not soft:
		return {}

	var targets: Array = []
	if need_attack:
		targets.append(ROLE_ATTACK)
	if need_block:
		targets.append(ROLE_BLOCK)
	if soft:
		targets.append(ROLE_UTILITY)
	if targets.is_empty():
		return {}

	var held_ids := {}
	for raw3 in combined:
		if typeof(raw3) != TYPE_DICTIONARY:
			continue
		var hid := card_id_of(raw3)
		if hid != "":
			held_ids[hid] = int(held_ids.get(hid, 0)) + 1

	var replaceable: Array = []
	for i in dealt.size():
		if typeof(dealt[i]) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = dealt[i]
		var cid := card_id_of(row)
		if cid == "" or cid == LANTERN_ID:
			continue
		replaceable.append(i)
	if replaceable.is_empty():
		return {}

	## Prefer duplicates, then the most overrepresented role.
	var counts: Dictionary = role_counts(combined)
	var over_role := ""
	var over_n := -1
	for role in [ROLE_ATTACK, ROLE_BLOCK, ROLE_UTILITY]:
		var n: int = int(counts.get(role, 0))
		if n > over_n:
			over_n = n
			over_role = role
	replaceable.sort_custom(func(a: int, b: int) -> bool:
		var ia: Dictionary = dealt[a]
		var ib: Dictionary = dealt[b]
		var ida := card_id_of(ia)
		var idb := card_id_of(ib)
		var dupe_a: int = int(held_ids.get(ida, 0))
		var dupe_b: int = int(held_ids.get(idb, 0))
		if dupe_a != dupe_b:
			return dupe_a > dupe_b
		var ra: Array = roles_of_id(ida)
		var rb: Array = roles_of_id(idb)
		var oa: int = 1 if over_role != "" and ra.has(over_role) else 0
		var ob: int = 1 if over_role != "" and rb.has(over_role) else 0
		if oa != ob:
			return oa > ob
		return a < b
	)

	var cand_ids: Array = []
	for raw_c in candidates:
		var cid2 := str(raw_c)
		if cid2 == "" or cid2 == LANTERN_ID:
			continue
		if held_ids.has(cid2):
			continue
		if not items_by_id.has(cid2):
			continue
		if roles_of_id(cid2).is_empty():
			continue
		cand_ids.append(cid2)
	if cand_ids.is_empty():
		return {}

	for idx in replaceable:
		var old: Dictionary = dealt[idx]
		var old_id := card_id_of(old)
		var want_tier: int = pack_tier_of(old, items_by_id)
		var options: Array = []
		for cid3 in cand_ids:
			var card: Dictionary = items_by_id.get(cid3, {})
			var ct: int = int(card.get("tier", 0))
			if ct < 1:
				ct = want_tier
			if ct != want_tier:
				continue
			if not _fills_targets(cid3, targets):
				continue
			if not _swap_keeps_roles(dealt, carried, idx, cid3, present, targets):
				continue
			options.append(cid3)
		if options.is_empty():
			continue
		## Prefer a dual that covers both missing Attack+Block when both are needed.
		if need_attack and need_block:
			var duals: Array = []
			for oid in options:
				var rr: Array = roles_of_id(str(oid))
				if rr.has(ROLE_ATTACK) and rr.has(ROLE_BLOCK):
					duals.append(oid)
			if not duals.is_empty():
				options = duals
		var pick: String = str(options[rng.randi_range(0, options.size() - 1)])
		return {
			"index": int(idx),
			"new_id": pick,
			"removed_id": old_id,
			"tier": want_tier,
			"targets": targets.duplicate(),
			"reason": "must" if must else "utility_soft",
		}
	return {}


static func _fills_targets(id: String, targets: Array) -> bool:
	var rr: Array = roles_of_id(id)
	for t in targets:
		if rr.has(str(t)):
			return true
	return false


static func _swap_keeps_roles(
	dealt: Array,
	carried: Array,
	idx: int,
	new_id: String,
	before_present: Dictionary,
	targets: Array
) -> bool:
	var trial: Array = []
	for i in dealt.size():
		if typeof(dealt[i]) != TYPE_DICTIONARY:
			continue
		if i == idx:
			trial.append({"card_id": new_id})
		else:
			trial.append(dealt[i])
	var after_items: Array = []
	for raw in carried:
		if typeof(raw) == TYPE_DICTIONARY:
			after_items.append(raw)
	after_items.append_array(trial)
	var after: Dictionary = roles_present(after_items)
	## Never drop a role the hand already had.
	for role in before_present.keys():
		if bool(before_present[role]) and not bool(after.get(role, false)):
			return false
	## Must actually fill at least one missing target.
	var gained := false
	for t in targets:
		var key := str(t)
		if not bool(before_present.get(key, false)) and bool(after.get(key, false)):
			gained = true
			break
	return gained


## Apply a plan onto a dealt array of item dictionaries. Caller supplies `make_item`
## as a Callable(id) -> Dictionary and stamps pack_tier itself when needed.
## Returns true when a swap happened.
static func apply_plan(
	dealt: Array,
	plan: Dictionary,
	make_item: Callable,
	stamp: Callable
) -> bool:
	if plan.is_empty() or dealt.is_empty():
		return false
	var idx: int = int(plan.get("index", -1))
	var new_id: String = str(plan.get("new_id", ""))
	if idx < 0 or idx >= dealt.size() or new_id == "":
		return false
	if typeof(dealt[idx]) != TYPE_DICTIONARY:
		return false
	if card_id_of(dealt[idx]) == LANTERN_ID:
		return false
	var seated: Variant = make_item.call(new_id)
	if typeof(seated) != TYPE_DICTIONARY:
		return false
	var row: Dictionary = (seated as Dictionary).duplicate(true)
	var tier: int = int(plan.get("tier", pack_tier_of(dealt[idx])))
	stamp.call(row, tier)
	dealt[idx] = row
	return true
