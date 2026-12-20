extends RefCounted
class_name SoupRules
## The soup pot: what carrying items between dungeons pays.
##
## Going deeper tips the whole hand into Bartleby's pot (Grandpa's Lantern stays out).
## Every item turns into pips, then the pot spends every pip by itself on things for the
## next dungeon. Nothing is saved. The player steers once, by picking a ladle before the
## pot spends, and then chooses inside any reward that asks "which of these two".
##
## Pure rules: no nodes, no catalog. Hand rows are item dictionaries with card_id and
## pack_tier; main stamps `keeps` (has the Keep keyword) and `junk` (token or curse).

const LANTERN_ID := "tithe_lantern"
const PIPS_BY_RANK := {1: 2, 2: 4, 3: 6}
const KEEP_PIPS := 1

## What the pot can buy, in pips.
const COST_HP := 1
const COST_MOVE := 1
const COST_BY_RANK := {1: 2, 2: 4, 3: 6} ## an item pick or a monster made weaker, by rank
const COST_UTILITY := 4
const MAX_MOVES_PER_POT := 3

const KIND_HP := "hp"
const KIND_MOVE := "move"
const KIND_ITEM := "item"
const KIND_UTILITY := "utility"
const KIND_DOWNGRADE := "downgrade"

## How often each kind of reward comes up, next to the HP and Move curves below.
const W_ITEM := 4.0
const W_UTILITY := 1.0
const W_DOWNGRADE := 2.0

## The three ladles. Each leans the same spend toward its own kinds of reward and away
## from the rest. `none` (or no ladle at all) is the pot left to itself.
const LADLE_NONE := "none"
const LADLE_HEARTY := "hearty"
const LADLE_CHUNKY := "chunky"
const LADLE_THIN := "thin"
const LADLES := [LADLE_HEARTY, LADLE_CHUNKY, LADLE_THIN]
const LADLE_KINDS := {
	LADLE_HEARTY: [KIND_HP, KIND_MOVE],
	LADLE_CHUNKY: [KIND_ITEM, KIND_UTILITY],
	LADLE_THIN: [KIND_DOWNGRADE],
}
const LADLE_FAVOUR := 3.0
const LADLE_OTHER := 0.5
## Below this many pips the ladle could not change anything worth asking about.
const LADLE_MIN_PIPS := 4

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


## How hard a ladle pulls on one kind of reward: 3 for its own, a half for the others.
static func ladle_pull(ladle: String, kind: String) -> float:
	if not LADLE_KINDS.has(ladle):
		return 1.0
	return LADLE_FAVOUR if (LADLE_KINDS[ladle] as Array).has(kind) else LADLE_OTHER


## Which ladles would change this pot: {hearty, chunky, thin} -> bool. Same ctx as cook.
## Hearty always can (a Move is always for sale). Chunky needs room for an item. Thin
## needs two Elites or two Bosses below and the pips to pay for one after the promised pick.
static func ladle_offer(pips: int, ctx: Dictionary) -> Dictionary:
	var room: int = maxi(0, int(ctx.get("room", 0)))
	var dealt: Dictionary = ctx.get("downgrade", {})
	var promised: bool = room > 0 and pips >= int(COST_BY_RANK[1])
	var after: int = pips - (int(COST_BY_RANK[1]) if promised else 0)
	var thin := false
	for br in DOWNGRADE_RANKS:
		if int(dealt.get(br, 0)) >= 2 and after >= int(COST_BY_RANK[br]):
			thin = true
	return {LADLE_HEARTY: pips > 0, LADLE_CHUNKY: promised, LADLE_THIN: thin}


## Is the choice worth showing? Enough pips, and at least two ladles that do something.
static func ladles_matter(pips: int, ctx: Dictionary) -> bool:
	if pips < LADLE_MIN_PIPS:
		return false
	var n := 0
	for ok in ladle_offer(pips, ctx).values():
		if bool(ok):
			n += 1
	return n >= 2


## What a pot bought, counted for the one line of sums after it: HP, Moves, picks (item
## and utility together), and whether an Elite or a Boss was watered down.
static func sums(orders: Array) -> Dictionary:
	var out := {"hp": 0, "move": 0, "pick": 0, "elite": 0, "boss": 0}
	for o in orders:
		match str(o.get("kind", "")):
			KIND_HP:
				out["hp"] += 1
			KIND_MOVE:
				out["move"] += 1
			KIND_ITEM, KIND_UTILITY:
				out["pick"] += 1
			KIND_DOWNGRADE:
				out["boss" if int(o.get("rank", 2)) >= 3 else "elite"] += 1
	return out


## What the pot hands over, in the order it was bought. ctx:
##   hp, hp_max      health now
##   room            how many items fit beside the next dungeon's opening hand
##   utility         true when a utility pick has two items to offer
##   downgrade       {2: n, 3: n} Elites and Bosses in the next dungeon that could be made weaker
##   ladle           hearty / chunky / thin / none: which way the player leaned it (optional)
## Returns {orders: [{kind, rank, cost}], left: pips nothing could use}.
static func cook(pips: int, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var left: int = maxi(0, pips)
	var hp: int = int(ctx.get("hp", 1))
	var hp_max: int = int(ctx.get("hp_max", 6))
	var room: int = maxi(0, int(ctx.get("room", 0)))
	var utility: bool = bool(ctx.get("utility", false))
	var dealt: Dictionary = ctx.get("downgrade", {})
	var ladle: String = str(ctx.get("ladle", LADLE_NONE))
	var moves := 0
	var weakened := {}
	var orders: Array = []
	## One item pick is promised whenever it can be paid for.
	if room > 0 and left >= int(COST_BY_RANK[1]):
		## Hearty and Thin keep the promise as cheaply as it can be kept, so more is left to lean.
		var first: int = 1 if ladle == LADLE_HEARTY or ladle == LADLE_THIN else _item_rank(left, room, rng)
		orders.append(_order(KIND_ITEM, first, int(COST_BY_RANK[first])))
		left -= int(COST_BY_RANK[first])
		room -= 1
	while left > 0:
		var picks: Array = []
		if hp < hp_max:
			picks.append([hp_weight(hp, hp_max) * ladle_pull(ladle, KIND_HP), _order(KIND_HP, 0, COST_HP)])
		if moves < MAX_MOVES_PER_POT:
			picks.append([move_weight(hp, hp_max) * ladle_pull(ladle, KIND_MOVE), _order(KIND_MOVE, 0, COST_MOVE)])
		if room > 0 and left >= int(COST_BY_RANK[1]):
			var r: int = _item_rank(left, room, rng)
			picks.append([W_ITEM * ladle_pull(ladle, KIND_ITEM), _order(KIND_ITEM, r, int(COST_BY_RANK[r]))])
			if utility and left >= COST_UTILITY:
				picks.append([W_UTILITY * ladle_pull(ladle, KIND_UTILITY), _order(KIND_UTILITY, 0, COST_UTILITY)])
		for br in DOWNGRADE_RANKS:
			## Two to choose between, and once per rank.
			if weakened.has(br) or int(dealt.get(br, 0)) < 2 or left < int(COST_BY_RANK[br]):
				continue
			picks.append([W_DOWNGRADE / float(DOWNGRADE_RANKS.size()) * ladle_pull(ladle, KIND_DOWNGRADE), _order(KIND_DOWNGRADE, br, int(COST_BY_RANK[br]))])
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
	var turn := [KIND_HP, KIND_MOVE, KIND_UTILITY, KIND_ITEM, KIND_DOWNGRADE]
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
