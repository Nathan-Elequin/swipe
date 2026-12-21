extends RefCounted
class_name SoupRules
## The soup pot: what carrying items between dungeons pays.
##
## Going deeper tips the whole hand into Bartleby's pot (Grandpa's Lantern stays out).
## Every item turns into pips, then the pot spends every pip by itself on things for the
## next dungeon. Nothing is saved and nothing is chosen, except inside a reward that
## asks "which of these two".
##
## Pure rules: no nodes, no catalog. Hand rows are item dictionaries with card_id and
## pack_tier; main stamps `keeps` (has the Keep keyword) and `junk` (token or curse).

const LANTERN_ID := "tithe_lantern"
const PIPS_BY_RANK := {1: 2, 2: 4, 3: 6}
const KEEP_PIPS := 1

## What the pot can buy, in pips.
const COST_HP := 1
const COST_MOVE := 1
## A Reroll costs two Moves' worth (Nathan, 2026-12-20) and comes up about as often as a Move.
const COST_REROLL := 2
const COST_BY_RANK := {1: 2, 2: 4, 3: 6} ## an item pick or a monster made weaker, by rank
const COST_UTILITY := 4
const MAX_MOVES_PER_POT := 3
const MAX_REROLLS_PER_POT := 3

const KIND_HP := "hp"
const KIND_MOVE := "move"
const KIND_ITEM := "item"
const KIND_UTILITY := "utility"
const KIND_DOWNGRADE := "downgrade"
const KIND_REROLL := "reroll"

## How often each kind of reward comes up, next to the HP and Move curves below.
const W_ITEM := 4.0
const W_UTILITY := 1.0
const W_DOWNGRADE := 2.0
const W_REROLL_NUDGE := 1.5

## Monsters that can be watered down one rank: Elites and Bosses. A Minion has no lower rank.
const DOWNGRADE_RANKS := [2, 3]

## The items in a utility pick. All of them also hand you an item.
const UTILITY_IDS := ["ball_and_chain", "grappling_hook", "ale_flagon", "sling", "catapult"]


static func is_lantern(it: Dictionary) -> bool:
	return str(it.get("card_id", "")) == LANTERN_ID


static func rank(it: Dictionary) -> int:
	return clampi(int(it.get("pack_tier", 1)), 1, 3)


## Pips this item turns into. Lantern, tokens and curses pay nothing; anything with
## Keep pays 1, whatever its rank, because it is the easy thing to still be holding.
static func pays(it: Dictionary) -> int:
	if is_lantern(it) or bool(it.get("junk", false)):
		return 0
	if bool(it.get("keeps", false)):
		return KEEP_PIPS
	return int(PIPS_BY_RANK[rank(it)])


static func total(hand: Array) -> int:
	var n := 0
	for it in hand:
		if typeof(it) == TYPE_DICTIONARY:
			n += pays(it)
	return n


## The pull toward HP. 0 at full health, about even with a Move one short of full, and
## rising on a curve as HP runs out: 6 HP max gives 1.2 / 2.2 / 4.5 / 7.4 / 11 for 5..1 HP.
static func hp_weight(hp: int, hp_max: int) -> float:
	if hp >= hp_max or hp_max <= 1:
		return 0.0
	var hurt: float = float(hp_max - hp - 1) / float(maxi(1, hp_max - 2))
	return 1.2 + 9.8 * pow(clampf(hurt, 0.0, 1.0), 1.6)


## The pull toward a Move. Next to nothing at 1 HP, the same as HP one short of full.
static func move_weight(hp: int, hp_max: int) -> float:
	var well: float = float(hp) / float(maxi(1, hp_max - 1))
	return 1.2 * pow(clampf(well, 0.0, 1.2), 2.2)


## What the pot hands over, in the order it was bought. ctx:
##   hp, hp_max      health now
##   room            how many items fit beside the next dungeon's opening hand
##   utility         true when a utility pick has two items to offer
##   downgrade       {2: n, 3: n} Elites and Bosses in the next dungeon that could be made weaker
##   reroll          false to leave Rerolls off the menu (default on)
##   news            rank of a new item from Grandpa's Will, or 0. It is always the first
##                   thing bought, and costs only what the pot has if that is not enough.
## Returns {orders: [{kind, rank, cost}], left: pips nothing could use}.
static func cook(pips: int, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var left: int = maxi(0, pips)
	var hp: int = int(ctx.get("hp", 1))
	var hp_max: int = int(ctx.get("hp_max", 6))
	var room: int = maxi(0, int(ctx.get("room", 0)))
	var utility: bool = bool(ctx.get("utility", false))
	var dealt: Dictionary = ctx.get("downgrade", {})
	var moves := 0
	var rerolls := 0
	var reroll_on: bool = bool(ctx.get("reroll", true))
	var weakened := {}
	var orders: Array = []
	var news: int = clampi(int(ctx.get("news", 0)), 0, 3)
	if room > 0 and news > 0:
		var pay: int = mini(left, int(COST_BY_RANK[news]))
		var gift: Dictionary = _order(KIND_ITEM, news, pay)
		gift["news"] = true
		orders.append(gift)
		left -= pay
		room -= 1
	## One item pick is promised whenever it can be paid for.
	elif room > 0 and left >= int(COST_BY_RANK[1]):
		var first: int = _item_rank(left, room, rng)
		orders.append(_order(KIND_ITEM, first, int(COST_BY_RANK[first])))
		left -= int(COST_BY_RANK[first])
		room -= 1
	while left > 0:
		var picks: Array = []
		if hp < hp_max:
			picks.append([hp_weight(hp, hp_max), _order(KIND_HP, 0, COST_HP)])
		if moves < MAX_MOVES_PER_POT:
			picks.append([move_weight(hp, hp_max), _order(KIND_MOVE, 0, COST_MOVE)])
		## A Move's pull, nudged up because a Reroll needs 2 pips free and a Move only 1:
		## per pot they come out at about the same rate (the self-test checks it).
		if reroll_on and rerolls < MAX_REROLLS_PER_POT and left >= COST_REROLL:
			picks.append([move_weight(hp, hp_max) * W_REROLL_NUDGE, _order(KIND_REROLL, 0, COST_REROLL)])
		if room > 0 and left >= int(COST_BY_RANK[1]):
			var r: int = _item_rank(left, room, rng)
			picks.append([W_ITEM, _order(KIND_ITEM, r, int(COST_BY_RANK[r]))])
			if utility and left >= COST_UTILITY:
				picks.append([W_UTILITY, _order(KIND_UTILITY, 0, COST_UTILITY)])
		for br in DOWNGRADE_RANKS:
			## Two to choose between, and once per rank.
			if weakened.has(br) or int(dealt.get(br, 0)) < 2 or left < int(COST_BY_RANK[br]):
				continue
			picks.append([W_DOWNGRADE / float(DOWNGRADE_RANKS.size()), _order(KIND_DOWNGRADE, br, int(COST_BY_RANK[br]))])
		if picks.is_empty():
			break
		var got: Dictionary = _weighted(picks, rng)
		left -= int(got["cost"])
		orders.append(got)
		match str(got["kind"]):
			KIND_HP:
				hp += 1
			KIND_MOVE:
				moves += 1
			KIND_REROLL:
				rerolls += 1
			KIND_ITEM:
				room -= 1
			KIND_UTILITY:
				room -= 1
				utility = false
			KIND_DOWNGRADE:
				weakened[int(got["rank"])] = true
	return {"orders": orders, "left": left}


## The order rewards are handed over, as places in `orders`. Health and Moves land by
## themselves, then the items, and the monsters last: the player should know what is in
## hand before choosing what to face. Elites before Bosses.
static func serving_order(orders: Array) -> Array:
	var turn := [KIND_HP, KIND_MOVE, KIND_REROLL, KIND_UTILITY, KIND_ITEM, KIND_DOWNGRADE]
	var line: Array = range(orders.size())
	line.sort_custom(func(a: int, b: int) -> bool:
		var oa: Dictionary = orders[a]
		var ob: Dictionary = orders[b]
		var ka: int = turn.find(str(oa["kind"]))
		var kb: int = turn.find(str(ob["kind"]))
		if ka != kb:
			return ka < kb
		if str(oa["kind"]) == KIND_DOWNGRADE and int(oa["rank"]) != int(ob["rank"]):
			return int(oa["rank"]) < int(ob["rank"])
		return a < b
	)
	return line


static func _order(kind: String, r: int, cost: int) -> Dictionary:
	return {"kind": kind, "rank": r, "cost": cost}


## Rank of an item pick. A fat purse with few places left leans to Rare, so pips are not
## wasted; a thin one leans to Common.
static func _item_rank(left: int, room: int, rng: RandomNumberGenerator) -> int:
	var each: float = float(left) / float(maxi(1, room))
	var w := {1: 3.0, 2: 1.8, 3: 0.8}
	if each >= 5.0:
		w = {1: 0.4, 2: 1.5, 3: 3.5}
	elif each >= 2.5:
		w = {1: 1.8, 2: 2.2, 3: 1.4}
	var picks: Array = []
	for r in [1, 2, 3]:
		if left >= int(COST_BY_RANK[r]):
			picks.append([float(w[r]), {"rank": r}])
	if picks.is_empty():
		return 1
	return int(_weighted(picks, rng)["rank"])


static func _weighted(picks: Array, rng: RandomNumberGenerator) -> Dictionary:
	var sum := 0.0
	for p in picks:
		sum += float(p[0])
	var roll: float = rng.randf() * sum
	for p in picks:
		roll -= float(p[0])
		if roll < 0.0:
			return p[1]
	return picks[picks.size() - 1][1]
