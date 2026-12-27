extends RefCounted
## Makes a dealt dungeon meaner: `promote(dealt_list, count, rng, pool_by_rank, opts)` swaps `count` monsters for ones a rank higher.
## Lowest ranks go first (Minion to Elite, then Elite to Boss), one step each, never a Boss. Returns {list, promoted, from}: same seats, the new ids, {new id: old id}.
## pool_by_rank {1: [ids], 2: [ids], 3: [ids]} is every monster that may be dealt (ranks are read from it). opts: used (the no-repeats bag), contra, max_boss, min_minion.
##
## The soup pot's "watering down" turned around. Pure rules: no nodes, no catalog, no save.
## Stats never change; a dungeon only gets harder through its mix of ranks.

const MINION := 1
const ELITE := 2
const BOSS := 3

## Endless: how far the mix may go, whatever the loop.
const ENDLESS_MAX_BOSS := 5
const ENDLESS_MIN_MINION := 2
const AREAS_PER_LOOP := 5


## Which loop a dungeon belongs to: 1 for dungeons 1-5, 2 for 6-10, and so on.
static func loop_of(dungeon_n: int, per_loop: int = AREAS_PER_LOOP) -> int:
	@warning_ignore("integer_division")
	return int((maxi(1, dungeon_n) - 1) / maxi(1, per_loop)) + 1


## Endless promotes one more monster each loop: none in loop 1, one in loop 2.
static func endless_count(dungeon_n: int, per_loop: int = AREAS_PER_LOOP) -> int:
	return loop_of(dungeon_n, per_loop) - 1


## {1: [ids], 2: [ids], 3: [ids]} from monster rows ({id, tier}).
static func pool_from_rows(rows: Array) -> Dictionary:
	var out := {MINION: [], ELITE: [], BOSS: []}
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var id := str((raw as Dictionary).get("id", ""))
		var r: int = int((raw as Dictionary).get("tier", 0))
		if id != "" and out.has(r) and not (out[r] as Array).has(id):
			(out[r] as Array).append(id)
	return out


## {id: [ids it must not share a dungeon with]} from monster rows ({id, contra}).
static func contra_from_rows(rows: Array) -> Dictionary:
	var out := {}
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var c: Variant = (raw as Dictionary).get("contra", [])
		if typeof(c) == TYPE_ARRAY and not (c as Array).is_empty():
			out[str((raw as Dictionary).get("id", ""))] = c
	return out


## dealt_list: monster ids, in deal order. count: how many to promote (fewer if it cannot).
## opts, all optional:
##   used        {rank: [ids]} already dealt this outing; taken only when no fresh one is left
##   contra      {id: [ids]} pairs that must not meet; kept apart while there is a choice
##   max_boss    never leave more Bosses than this (default: no limit)
##   min_minion  never leave fewer Minions than this (default 0)
static func promote(dealt_list: Array, count: int, rng: RandomNumberGenerator, pool_by_rank: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var list: Array = []
	for raw in dealt_list:
		list.append(str(raw))
	var out := {"list": list, "promoted": [], "from": {}}
	var rank_of := {}
	for r in [MINION, ELITE, BOSS]:
		for id in _ids(pool_by_rank, r):
			rank_of[id] = r
	var max_boss: int = int(opts.get("max_boss", list.size()))
	var min_minion: int = maxi(0, int(opts.get("min_minion", 0)))
	var used: Dictionary = opts.get("used", {})
	var contra: Dictionary = opts.get("contra", {})
	var has := {MINION: 0, ELITE: 0, BOSS: 0}
	for id in list:
		var r0: int = int(rank_of.get(id, 0))
		if has.has(r0):
			has[r0] += 1
	## A monster promoted here is left alone afterwards: one step each.
	var done := {}
	for n in maxi(0, count):
		var moved := false
		for r in [MINION, ELITE]:
			if r == MINION and int(has[MINION]) <= min_minion:
				continue
			if r == ELITE and int(has[BOSS]) >= max_boss:
				continue
			var seats: Array = []
			for i in list.size():
				if int(rank_of.get(list[i], 0)) == r and not done.has(i):
					seats.append(i)
			if seats.is_empty():
				continue
			var seat: int = seats[rng.randi_range(0, seats.size() - 1)]
			var pick: String = _draw(_ids(pool_by_rank, r + 1), _ids(used, r + 1), list, seat, contra, rng)
			if pick == "":
				continue
			(out["from"] as Dictionary)[pick] = list[seat]
			(out["promoted"] as Array).append(pick)
			list[seat] = pick
			done[seat] = true
			has[r] -= 1
			has[r + 1] += 1
			moved = true
			break
		if not moved:
			break
	return out


## One id of the higher rank that is not already in the dungeon. Fresh ones first (those
## that get on with everybody before the rest): a met one only when no fresh one is left.
static func _draw(pool: Array, used: Array, list: Array, seat: int, contra: Dictionary, rng: RandomNumberGenerator) -> String:
	var others: Array = list.duplicate()
	others.remove_at(seat)
	var tiers: Array = [[], [], [], []]
	for id in pool:
		if list.has(id):
			continue
		var met: bool = used.has(id)
		if not _clashes(id, others, contra):
			(tiers[2 if met else 0] as Array).append(id)
		(tiers[3 if met else 1] as Array).append(id)
	for t in tiers:
		if not (t as Array).is_empty():
			return str(t[rng.randi_range(0, (t as Array).size() - 1)])
	return ""


static func _clashes(id: String, others: Array, contra: Dictionary) -> bool:
	if contra.is_empty():
		return false
	var mine: Array = _ids(contra, id)
	for o in others:
		if mine.has(str(o)) or _ids(contra, str(o)).has(id):
			return true
	return false


## A list kept under `key`, whether the key was written as a number or as text.
static func _ids(by: Dictionary, key: Variant) -> Array:
	var raw: Variant = by.get(key, by.get(str(key), []))
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY or typeof(raw) == TYPE_PACKED_STRING_ARRAY:
		for v in raw:
			out.append(str(v))
	return out
