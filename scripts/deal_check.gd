extends RefCounted
## The dealer checks the deal.
##
## Some monsters break a rule (Dragon ignores Block, Lich only minds Defeat items). When a
## dungeon holds one and the opening hand holds nothing that answers it, one item of the
## hand is swapped for an answer of the same rank. The player is never told.
##
## Pure rules: no nodes. The table is data/deal-answers.json (shape in data/README.md).
## Hands are arrays of item ids; `items_by_id` is the catalog's item rows (tier, ops).

const TABLE_PATH := "res://data/deal-answers.json"
const LANTERN_ID := "tithe_lantern"


static func load_table(path: String = TABLE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## What an item is good for, as tags: "attack:6", "block:4", "defeat", "away"...
## A row under "items" replaces what the item's kind would give.
static func tags_of(item_id: String, table: Dictionary, items_by_id: Dictionary) -> Array:
	var by_item: Dictionary = _dict(table.get("items", {}))
	if by_item.has(item_id):
		return _arr(by_item[item_id]).duplicate()
	var card: Dictionary = _dict(items_by_id.get(item_id, {}))
	var ops: Dictionary = _dict(card.get("ops", {}))
	var kind := str(ops.get("kind", ""))
	var out: Array = []
	for raw in _arr(_dict(table.get("kinds", {})).get(kind, [])):
		var tag := str(raw)
		if tag.ends_with(":n"):
			tag = "%s:%d" % [tag.trim_suffix(":n"), int(ops.get("n", 0))]
		out.append(tag)
	return out


## Does one item's tag list satisfy any of the wanted tags? "attack:4" wants 4 or more.
static func tags_match(tags: Array, wanted: Array) -> bool:
	for raw_w in wanted:
		var want := str(raw_w).split(":")
		for raw_t in tags:
			var have := str(raw_t).split(":")
			if have[0] != want[0]:
				continue
			if want.size() < 2:
				return true
			if have.size() >= 2 and int(have[1]) >= int(want[1]):
				return true
	return false


## Is this trap monster answered by these items?
static func answered(monster_id: String, hand: Array, table: Dictionary, items_by_id: Dictionary) -> bool:
	var trap: Dictionary = _dict(_dict(table.get("traps", {})).get(monster_id, {}))
	if trap.is_empty():
		return true
	var answers: Array = _arr(trap.get("answers", []))
	var pair: Array = _arr(trap.get("pair", []))
	var halves := 0
	for raw in hand:
		var tags: Array = tags_of(str(raw), table, items_by_id)
		if tags_match(tags, answers):
			return true
		if not pair.is_empty() and tags_match(tags, pair):
			halves += 1
	return halves >= 2


## The trap monsters of this dungeon that the hand has no answer for, in dealt order.
static func unanswered(monsters: Array, hand: Array, table: Dictionary, items_by_id: Dictionary) -> Array:
	var out: Array = []
	for raw in monsters:
		var mid := str(raw)
		if out.has(mid):
			continue
		if not answered(mid, hand, table, items_by_id):
			out.append(mid)
	return out


## For each unanswered trap, swap ONE item of the opening hand for an answer.
## `hand` is the freshly dealt items (these may be swapped); `held` is anything else the
## player already holds (counts as an answer, never swapped). `pool_by_rank` is
## {1: [ids], 2: [...], 3: [...]}: what the bag could still deal.
## Same rank first; if no item of that rank answers, the rank next to it.
## Returns {"hand": new ids, "swaps": [{monster, index, out, in, rank_out, rank_in}],
## "left": monsters still unanswered}.
static func fix(
	monsters: Array,
	hand: Array,
	pool_by_rank: Dictionary,
	table: Dictionary,
	items_by_id: Dictionary,
	held: Array = [],
	rng: RandomNumberGenerator = null
) -> Dictionary:
	var now: Array = []
	for raw_h in hand:
		now.append(str(raw_h))
	var pool := {}
	for r in [1, 2, 3]:
		pool[r] = _arr(pool_by_rank.get(r, pool_by_rank.get(str(r), []))).duplicate()
	var swaps: Array = []
	var left: Array = []
	var traps: Array = []
	for raw_m in monsters:
		var mid := str(raw_m)
		if _dict(table.get("traps", {})).has(mid) and not traps.has(mid):
			traps.append(mid)
	var swapped := {}
	for trap_id: String in traps:
		if answered(trap_id, now + held, table, items_by_id):
			continue
		var options: Array = _options(trap_id, traps, now, held, pool, swapped, table, items_by_id)
		if options.is_empty():
			left.append(trap_id)
			continue
		var pick: Dictionary = options[_roll(rng, options.size())]
		var at: int = int(pick["index"])
		var into := str(pick["in"])
		swaps.append({
			"monster": trap_id,
			"index": at,
			"out": now[at],
			"in": into,
			"rank_out": rank_of(now[at], items_by_id),
			"rank_in": rank_of(into, items_by_id),
		})
		(pool[int(pick["rank_in"])] as Array).erase(into)
		now[at] = into
		swapped[at] = true
	return {"hand": now, "swaps": swaps, "left": left}


## After a fix, keep the no-repeats bag honest: what came in is used up, what went out
## can be dealt again. `item_pool` is the ids still dealable; `seen` is the bag's used
## lists by rank ("1", "2", "3").
static func settle_bag(swaps: Array, item_pool: Array, seen: Dictionary) -> void:
	for raw in swaps:
		var s: Dictionary = _dict(raw)
		var into := str(s.get("in", ""))
		var gone := str(s.get("out", ""))
		item_pool.erase(into)
		var used_in: Variant = seen.get(str(int(s.get("rank_in", 0))), null)
		if typeof(used_in) == TYPE_ARRAY and not (used_in as Array).has(into):
			(used_in as Array).append(into)
		var used_out: Variant = seen.get(str(int(s.get("rank_out", 0))), null)
		if typeof(used_out) == TYPE_ARRAY:
			(used_out as Array).erase(gone)
		if gone != "" and not item_pool.has(gone):
			item_pool.append(gone)


static func rank_of(item_id: String, items_by_id: Dictionary) -> int:
	return int(_dict(items_by_id.get(item_id, {})).get("tier", 0))


## Every legal (slot, new item) for one trap: same rank if any exists, else next rank.
static func _options(
	mid: String,
	traps: Array,
	now: Array,
	held: Array,
	pool: Dictionary,
	swapped: Dictionary,
	table: Dictionary,
	items_by_id: Dictionary
) -> Array:
	var all_traps: Dictionary = _dict(table.get("traps", {}))
	var slots: Array = []
	for i in now.size():
		var iid := str(now[i])
		if iid == LANTERN_ID or swapped.has(i):
			continue
		var r: int = rank_of(iid, items_by_id)
		if r < 1 or r > 3:
			continue
		## Never give away an item that answers another trap of this dungeon.
		var tags: Array = tags_of(iid, table, items_by_id)
		var needed := false
		for other in traps:
			var row: Dictionary = _dict(all_traps.get(other, {}))
			if tags_match(tags, _arr(row.get("answers", [])) + _arr(row.get("pair", []))):
				needed = true
				break
		if not needed:
			slots.append(i)
	for step in [0, 1]:
		var out: Array = []
		for i in slots:
			var r: int = rank_of(str(now[i]), items_by_id)
			var ranks: Array = [r] if step == 0 else [r - 1, r + 1]
			for nr in ranks:
				if not pool.has(nr):
					continue
				for raw_c in pool[nr]:
					var cid := str(raw_c)
					if cid == LANTERN_ID or now.has(cid) or held.has(cid):
						continue
					var trial: Array = now.duplicate()
					trial[i] = cid
					if answered(mid, trial + held, table, items_by_id):
						out.append({"index": i, "in": cid, "rank_in": nr})
		if not out.is_empty():
			return out
	return []


static func _roll(rng: RandomNumberGenerator, n: int) -> int:
	if rng == null or n <= 1:
		return 0
	return rng.randi_range(0, n - 1)


static func _dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _arr(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []
