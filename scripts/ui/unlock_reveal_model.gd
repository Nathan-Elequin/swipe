extends RefCounted
## Unlock Reveal screen: the facts it shows, worked out from Grandpa's Will's real plan
## (scripts/will_rules.gd `schedule`). Pure: no scene, no save, no unlock math of its own.
## It only reads the plan; what a notch holds and when an area opens stay in will_rules.

const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")

## The first area is open from the start, so no notch opens it.
const HOME_POOL := "b1"


## The order cards are turned over in: item, monster, item, monster... Whatever is left
## of the longer kind follows on its own. Each entry is {"kind", "i" (index in its own
## list), "pair" (which pair it is shown with)}.
static func flip_order(item_n: int, monster_n: int) -> Array:
	var out: Array = []
	for p in maxi(item_n, monster_n):
		if p < item_n:
			out.append({"kind": "item", "i": p, "pair": p})
		if p < monster_n:
			out.append({"kind": "monster", "i": p, "pair": p})
	return out


static func pair_count(item_n: int, monster_n: int) -> int:
	return maxi(item_n, monster_n)


static func biome_color(pool: String) -> Color:
	return BIOME_COLORS.of_id(pool)


## Everything the Will timeline draws while notch `shown_i` (0-based) is being watched.
## `names` is {pool id: area name}.
##   segments: one per area, in order: {pool, name, color, from, to, opens_i, open}
##             `from`..`to` are notch counts (the first area is a cap: from == to == 0),
##             `opens_i` is the notch that opens it (-1 for the first), `open` whether
##             that notch has been watched, this one included.
##   total, n: notches in the plan and how many are watched once this one is.
##   left, area, final: notches still to go until the next area opens and its name;
##             `final` once no area is left to open.
##   items_before / monsters_before: cards revealed before this notch.
##   items_total / monsters_total: every card the Will ever reveals.
static func timeline(plan: Array, shown_i: int, names: Dictionary) -> Dictionary:
	var total: int = plan.size()
	var n: int = clampi(shown_i + 1, 0, total)
	var segments: Array = [{
		"pool": HOME_POOL,
		"name": str(names.get(HOME_POOL, "")),
		"color": biome_color(HOME_POOL),
		"from": 0,
		"to": 0,
		"opens_i": -1,
		"open": true,
	}]
	var items_before := 0
	var monsters_before := 0
	var items_total := 0
	var monsters_total := 0
	var left := -1
	var area := ""
	for i in total:
		var notch: Dictionary = plan[i]
		var pool: String = str(notch.get("pool", ""))
		var last: Dictionary = segments[segments.size() - 1]
		if str(last["pool"]) != pool:
			last = {
				"pool": pool,
				"name": str(names.get(pool, pool)),
				"color": biome_color(pool),
				"from": i,
				"to": i,
				"opens_i": -1,
				"open": false,
			}
			segments.append(last)
		last["to"] = i + 1
		var opens: String = str(notch.get("opens", ""))
		if opens != "":
			for seg in segments:
				if str(seg["pool"]) == opens:
					seg["opens_i"] = i
					seg["open"] = i < n
			if left < 0 and i >= shown_i:
				left = i - shown_i
				area = str(names.get(opens, opens))
		var ni: int = (notch.get("items", []) as Array).size()
		var nm: int = (notch.get("monsters", []) as Array).size()
		items_total += ni
		monsters_total += nm
		if i < shown_i:
			items_before += ni
			monsters_before += nm
	return {
		"segments": segments,
		"total": total,
		"n": n,
		"left": left,
		"area": area,
		"final": left < 0,
		"items_before": items_before,
		"monsters_before": monsters_before,
		"items_total": items_total,
		"monsters_total": monsters_total,
	}


## Where notch count `k` (0..total) sits along a bar of `segments`, 0 to 1. Every area gets
## the same width however many notches it holds, so no area's stretch is a sliver.
static func share_at(segments: Array, k: float) -> float:
	var legs: Array = []
	for seg in segments:
		if int(seg["to"]) > int(seg["from"]):
			legs.append(seg)
	if legs.is_empty():
		return 1.0
	var w: float = 1.0 / float(legs.size())
	for j in legs.size():
		var a: float = float(legs[j]["from"])
		var b: float = float(legs[j]["to"])
		if k <= b or j == legs.size() - 1:
			return clampf((float(j) + clampf((k - a) / (b - a), 0.0, 1.0)) * w, 0.0, 1.0)
	return 1.0
