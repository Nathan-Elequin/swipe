extends RefCounted
## Grandpa's Will: the bar that reveals new cards as the player plays. Pure rules, loaded
## with preload: what earns points, what each notch costs, which cards it reveals and when
## an area opens. No scene, no save writing. Settings live under "will" in
## data/campaign.json; the order cards come out in is data/will-order.json.
##
## While "on" is false nothing in the game reads this and the cabinets work as before.
##
## The numbered line in will-order.json is the order cards come out. Packets 1 through
## starter_count are Verdant Hollow and are all open after the tutorial. Each later packet
## is one Will notch: one item and one monster. Area gold seals are checkpoints on that
## line, not mill membership.

const ORDER_PATH := "res://data/will-order.json"
## A notch never shows more than this many items, or this many monsters.
const MOST_PER_KIND := 3
const RANKS := [1, 2, 3]


static func settings(rules: Dictionary) -> Dictionary:
	var raw: Variant = rules.get("will", {})
	return raw if typeof(raw) == TYPE_DICTIONARY else {}


static func is_on(rules: Dictionary) -> bool:
	return bool(settings(rules).get("on", false))


## --- The save. ---

static func blank() -> Dictionary:
	return {
		"points": 0,
		"notches": 0,
		"shown": 0, ## how many of those the player has watched being revealed
		"revealed": [], ## card ids, oldest first
		"fresh": [], ## revealed but not faced (monster) or used or brought home (item) yet
		"met": [], ## monsters met
		"used": [], ## items used
		"homed": {}, ## item id: "full" or "half"
		"areas": [], ## areas a gold seal has opened
		"served": [], ## new items the soup has already offered
	}


## Whatever was saved, in a shape the rest of this file can trust.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = blank()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw
	for k in ["points", "notches", "shown"]:
		var v: Variant = d.get(k, 0)
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			out[k] = maxi(0, int(v))
	for k in ["revealed", "fresh", "met", "used", "areas", "served"]:
		if typeof(d.get(k, null)) != TYPE_ARRAY:
			continue
		for id in d[k]:
			_add(out[k], str(id))
	if typeof(d.get("homed", null)) == TYPE_DICTIONARY:
		for id in d["homed"]:
			out["homed"][str(id)] = "half" if str(d["homed"][id]) == "half" else "full"
	return out


static func _add(list: Array, id: String) -> bool:
	if id == "" or list.has(id):
		return false
	list.append(id)
	return true


## --- Points. Each of these adds to the will and returns how many points it added. ---

static func _by_rank(rules: Dictionary, key: String, rank: int) -> int:
	var row: Variant = settings(rules).get(key, [])
	if typeof(row) != TYPE_ARRAY or rank < 1 or rank > (row as Array).size():
		return 0
	return int(row[rank - 1])


static func _earn(will: Dictionary, n: int) -> int:
	will["points"] = int(will.get("points", 0)) + n
	return n


static func beaten(rules: Dictionary, will: Dictionary, rank: int) -> int:
	return _earn(will, _by_rank(rules, "beaten", rank))


static func bonus_points(rules: Dictionary) -> int:
	return int(settings(rules).get("bonus", 0))


## An exact kill or a full Block.
static func clever(rules: Dictionary, will: Dictionary) -> int:
	return _earn(will, bonus_points(rules))


## Facing a monster. It stops being "New". Pays the first time, for monsters the Will
## revealed: the opening set is not news.
static func meet(rules: Dictionary, will: Dictionary, id: String) -> int:
	(will["fresh"] as Array).erase(id)
	if not _add(will["met"], id) or not (will["revealed"] as Array).has(id):
		return 0
	return _earn(will, bonus_points(rules))


## Using an item, the same way.
static func use(rules: Dictionary, will: Dictionary, id: String) -> int:
	(will["fresh"] as Array).erase(id)
	if not _add(will["used"], id) or not (will["revealed"] as Array).has(id):
		return 0
	return _earn(will, bonus_points(rules))


## Climbing home with an item still unused.
static func bring_home(rules: Dictionary, will: Dictionary, id: String, rank: int) -> int:
	return _home(rules, will, id, rank, "full")


## Clearing the dungeon an item was used in: half as much.
static func use_and_clear(rules: Dictionary, will: Dictionary, id: String, rank: int) -> int:
	return _home(rules, will, id, rank, "half")


## Remaining half when a half-homed item first lands on the trophy shelf.
## Clear half + this remainder equals one full home. Upgrades half → full once.
## Additive — does not change bring_home / use_and_clear / _home.
static func shelf_after_half(rules: Dictionary, will: Dictionary, id: String, rank: int) -> int:
	(will["fresh"] as Array).erase(id)
	var worth: int = _by_rank(rules, "home", rank)
	if id == "" or worth <= 0:
		return 0
	var homed: Dictionary = will["homed"] as Dictionary
	if str(homed.get(id, "")) != "half":
		return 0
	var paid: int = int(worth / 2.0)
	var rest: int = worth - paid
	if rest <= 0:
		return 0
	homed[id] = "full"
	return _earn(will, rest)


## Either way an item pays once, ever.
static func _home(rules: Dictionary, will: Dictionary, id: String, rank: int, how: String) -> int:
	(will["fresh"] as Array).erase(id)
	var worth: int = _by_rank(rules, "home", rank)
	if id == "" or worth <= 0 or (will["homed"] as Dictionary).has(id):
		return 0
	will["homed"][id] = how
	return _earn(will, worth if how == "full" else int(worth / 2.0))


## --- The notches. ---

static func read_doc(path: String = ORDER_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## Sets keyed by area, for older callers. Built from packets + checkpoints when the
## file is a numbered line.
static func read_order(path: String = ORDER_PATH) -> Dictionary:
	var doc: Dictionary = read_doc(path)
	if typeof(doc.get("sets", null)) == TYPE_DICTIONARY and typeof(doc.get("packets", null)) != TYPE_ARRAY:
		return doc["sets"]
	return _sets_from_line(doc)


static func line_has(id: String, path: String = ORDER_PATH) -> bool:
	if id == "":
		return false
	var doc: Dictionary = read_doc(path)
	for raw in doc.get("packets", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if str(raw.get("item", "")) == id or str(raw.get("monster", "")) == id:
			return true
	var sets: Variant = doc.get("sets", {})
	if typeof(sets) == TYPE_DICTIONARY:
		for pool in sets:
			var row: Variant = sets[pool]
			if typeof(row) != TYPE_DICTIONARY:
				continue
			if (row.get("items", []) as Array).has(id) or (row.get("monsters", []) as Array).has(id):
				return true
	return false


static func _sets_from_line(doc: Dictionary) -> Dictionary:
	var out := {}
	var starter: int = int(doc.get("starter_count", 0))
	var packets: Array = doc.get("packets", [])
	var marks := {}
	for raw in doc.get("checkpoints", []):
		if typeof(raw) == TYPE_DICTIONARY:
			marks[int(raw.get("n", 0))] = str(raw.get("opens", ""))
	var area := "b2"
	for raw in packets:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var n: int = int(raw.get("n", 0))
		if n <= starter:
			continue
		if marks.has(n) and str(marks[n]) != "":
			area = str(marks[n])
		if not out.has(area):
			out[area] = {"items": [], "monsters": []}
		_add(out[area]["items"], str(raw.get("item", "")))
		_add(out[area]["monsters"], str(raw.get("monster", "")))
	return out


## Every notch, in order. `cards` holds the cards that can really be dealt, as
## {"id", "kind": "item" | "monster", "rank", "pool"}. Each notch:
##   {"pool", "rank", "cost", "at", "items": [ids], "monsters": [ids], "opens"}
## "at" is the points total that reaches it; "opens" is an area id on a gold notch.
static func schedule(rules: Dictionary, order: Dictionary, cards: Array) -> Array:
	var doc: Dictionary = read_doc()
	if typeof(doc.get("packets", null)) == TYPE_ARRAY:
		return _schedule_line(rules, doc, cards)
	var out: Array = []
	var at := 0
	for raw in settings(rules).get("sets", []):
		var s: Dictionary = raw
		var pool: String = str(s.get("pool", ""))
		var listed: Dictionary = order.get(pool, {}) if typeof(order.get(pool, null)) == TYPE_DICTIONARY else {}
		var rows: Array = []
		for rank in RANKS:
			var items: Array = _ordered(cards, "item", pool, rank, listed.get("items", []))
			var monsters: Array = _ordered(cards, "monster", pool, rank, listed.get("monsters", []))
			var n: int = notches_for(items.size(), monsters.size(), int(s.get("size", 1)))
			var a: Array = _deal_out(items, n)
			var b: Array = _deal_out(monsters, n)
			for i in n:
				rows.append({"pool": pool, "rank": rank, "items": a[i], "monsters": b[i], "opens": ""})
		var costs: Array = rising(rows.size(), int(s.get("points", 0)), int(s.get("first", 1)))
		for i in rows.size():
			at += int(costs[i])
			rows[i]["cost"] = int(costs[i])
			rows[i]["at"] = at
		if not rows.is_empty():
			rows[clampi(int(s.get("opens_at", 1)), 1, rows.size()) - 1]["opens"] = pool
		out.append_array(rows)
	return out


## Numbered line: one item and one monster per Will notch. Starter packets stay open
## without costing points. Missing live mill cards are paired onto the end so a new
## card is never left out.
static func _schedule_line(rules: Dictionary, doc: Dictionary, cards: Array) -> Array:
	var live := {}
	for c in cards:
		live[str(c.get("kind", "")) + ":" + str(c.get("id", ""))] = c
	var starter: int = int(doc.get("starter_count", 0))
	var used := {}
	var rows: Array = []
	for raw in doc.get("packets", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var n: int = int(raw.get("n", 0))
		var item := str(raw.get("item", ""))
		var monster := str(raw.get("monster", ""))
		if item != "":
			used["item:" + item] = true
		if monster != "":
			used["monster:" + monster] = true
		if n <= starter:
			continue
		if item == "" or monster == "" or not live.has("item:" + item) or not live.has("monster:" + monster):
			continue
		var ir: int = int(live["item:" + item].get("rank", 1))
		var mr: int = int(live["monster:" + monster].get("rank", 1))
		rows.append({
			"pool": "b2",
			"rank": ir,
			"items": [item],
			"monsters": [monster],
			"opens": "",
			"mismatch": ir != mr,
			"n": n,
		})
	for raw_b in doc.get("bank", []):
		if typeof(raw_b) == TYPE_DICTIONARY:
			used[str(raw_b.get("kind", "")) + ":" + str(raw_b.get("id", ""))] = true
	for raw_g in doc.get("ghosts", []):
		if typeof(raw_g) == TYPE_DICTIONARY:
			used[str(raw_g.get("kind", "")) + ":" + str(raw_g.get("id", ""))] = true
	var leftover_i: Array = []
	var leftover_m: Array = []
	for c in cards:
		var key := str(c.get("kind", "")) + ":" + str(c.get("id", ""))
		if used.has(key):
			continue
		if str(c.get("kind", "")) == "item":
			leftover_i.append(c)
		elif str(c.get("kind", "")) == "monster":
			leftover_m.append(c)
	var extra_n: int = int(doc.get("packets", []).size())
	while leftover_i.size() > 0 and leftover_m.size() > 0:
		extra_n += 1
		var it: Dictionary = leftover_i.pop_front()
		var mo: Dictionary = leftover_m.pop_front()
		var ir2: int = int(it.get("rank", 1))
		var mr2: int = int(mo.get("rank", 1))
		rows.append({
			"pool": "b2",
			"rank": ir2,
			"items": [str(it.get("id", ""))],
			"monsters": [str(mo.get("id", ""))],
			"opens": "",
			"mismatch": ir2 != mr2,
			"n": extra_n,
		})
	if not rows.is_empty():
		while leftover_i.size() > 0:
			(rows[rows.size() - 1]["items"] as Array).append(str(leftover_i.pop_front().get("id", "")))
		while leftover_m.size() > 0:
			(rows[rows.size() - 1]["monsters"] as Array).append(str(leftover_m.pop_front().get("id", "")))
	var marks := {}
	for raw_c in doc.get("checkpoints", []):
		if typeof(raw_c) == TYPE_DICTIONARY:
			marks[int(raw_c.get("n", 0))] = str(raw_c.get("opens", ""))
	var area := "b2"
	for row in rows:
		var n: int = int(row.get("n", 0))
		if marks.has(n) and str(marks[n]) != "":
			area = str(marks[n])
			row["opens"] = area
		row["pool"] = area
	var by_area := {}
	for row in rows:
		var p: String = str(row.get("pool", "b2"))
		if not by_area.has(p):
			by_area[p] = []
		by_area[p].append(row)
	var out: Array = []
	for raw_s in settings(rules).get("sets", []):
		var pool: String = str(raw_s.get("pool", ""))
		for row in by_area.get(pool, []):
			out.append(row)
	if out.is_empty():
		return out
	var budget := 0
	var first := 1
	var saw_first := false
	for raw_s in settings(rules).get("sets", []):
		budget += int(raw_s.get("points", 0))
		if not saw_first:
			first = int(raw_s.get("first", 1))
			saw_first = true
	var costs: Array = rising(out.size(), budget, first)
	var at := 0
	for i in out.size():
		at += int(costs[i])
		out[i]["cost"] = int(costs[i])
		out[i]["at"] = at
	return out


## Cards of one set and rank: first as the order file lists them, then any it does not
## know (a card added since), so a new card is never left out.
static func _ordered(cards: Array, kind: String, pool: String, rank: int, listed: Variant) -> Array:
	var have: Array = []
	for c in cards:
		if str(c.get("kind", "")) == kind and str(c.get("pool", "")) == pool and int(c.get("rank", 0)) == rank:
			_add(have, str(c.get("id", "")))
	have.sort()
	var out: Array = []
	if typeof(listed) == TYPE_ARRAY:
		for id in listed:
			if have.has(str(id)):
				_add(out, str(id))
	for id in have:
		_add(out, id)
	return out


## How many notches a rank is split into, so that each has about `size` of each kind,
## never none of one kind, and no more than MOST_PER_KIND where the numbers allow it.
static func notches_for(items: int, monsters: int, size: int) -> int:
	var fewer: int = mini(items, monsters)
	var more: int = maxi(items, monsters)
	if more == 0:
		return 0
	if fewer == 0:
		return ceili(more / float(MOST_PER_KIND))
	var n: int = maxi(ceili(fewer / float(maxi(1, size))), ceili(more / float(MOST_PER_KIND)))
	return clampi(n, 1, fewer)


## `ids` split into `n` runs, in order. Extras go to the last runs, so the first
## thing a new player is shown stays small.
static func _deal_out(ids: Array, n: int) -> Array:
	var out: Array = []
	var from := 0
	for i in n:
		var take: int = int(ids.size() / float(n)) + (1 if i >= n - ids.size() % n else 0)
		out.append(ids.slice(from, from + take))
		from += take
	return out


## `n` whole costs that start at `first`, climb evenly and add up to exactly `total`.
static func rising(n: int, total: int, first: int) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	if n == 1:
		return [maxi(1, total)]
	var step: float = 2.0 * (total - first * n) / float(n * (n - 1))
	var due := 0.0
	var paid := 0
	for i in n:
		due += first + step * i
		var cost: int = maxi(1, roundi(due) - paid)
		out.append(cost)
		paid += cost
	return out


## --- Reaching notches. ---

## Every notch the points now cover that is not earned yet, oldest first. Only bumps
## `notches` — cards and areas stay shut until the player watches them (`shown`).
## Call it only where a reveal can be shown (rest room or outing end).
static func reveal_due(will: Dictionary, plan: Array) -> Array:
	var out: Array = []
	while int(will["notches"]) < plan.size() and int(will["points"]) >= int(plan[int(will["notches"])]["at"]):
		var notch: Dictionary = plan[int(will["notches"])]
		will["notches"] = int(will["notches"]) + 1
		out.append(notch)
	return out


## Open one notch the player has just watched: its cards become open and "New", and its
## area (if any) opens. Call from `_will_turn_over` as `shown` advances.
static func open_notch(will: Dictionary, notch: Dictionary) -> void:
	for id in (notch.get("items", []) as Array) + (notch.get("monsters", []) as Array):
		if _add(will["revealed"], str(id)):
			_add(will["fresh"], str(id))
	_add(will["areas"], str(notch.get("opens", "")))


## Watched notches only (`i < shown`): open any card today's plan moved into one of them,
## and strip cards/areas that only belong to notches not watched yet. Repairs older saves
## that wrote unshown cards into `revealed` / `fresh` / `areas`. Returns true if anything
## changed. Never opens an unshown notch.
static func catch_up(will: Dictionary, plan: Array) -> bool:
	var shown: int = clampi(mini(int(will.get("shown", 0)), plan.size()), 0, plan.size())
	## A shown count ahead of notches (corrupt / partial save) must not invent openings.
	shown = mini(shown, int(will.get("notches", 0)))
	var keep_ids := {}
	var keep_areas := {}
	for i in shown:
		for id in (plan[i]["items"] as Array) + (plan[i]["monsters"] as Array):
			keep_ids[str(id)] = true
		var opens := str(plan[i]["opens"])
		if opens != "":
			keep_areas[opens] = true
	var changed := false
	for id in keep_ids.keys():
		changed = _add(will["revealed"], str(id)) or changed
	for area in keep_areas.keys():
		changed = _add(will["areas"], str(area)) or changed
	changed = _strip_missing(will["revealed"], keep_ids) or changed
	## Fresh only tracks revealed cards that are still new.
	var fresh_keep := {}
	for id in will["revealed"]:
		if keep_ids.has(str(id)):
			fresh_keep[str(id)] = true
	var fresh: Array = will["fresh"]
	var fi: int = fresh.size() - 1
	while fi >= 0:
		if not fresh_keep.has(str(fresh[fi])):
			fresh.remove_at(fi)
			changed = true
		fi -= 1
	changed = _strip_missing(will["areas"], keep_areas) or changed
	return changed


static func _strip_missing(list: Array, keep: Dictionary) -> bool:
	var changed := false
	var i: int = list.size() - 1
	while i >= 0:
		var key := str(list[i])
		if key != "" and not keep.has(key):
			list.remove_at(i)
			changed = true
		i -= 1
	return changed


## A Will that has just reached the gold seal opening `opens` ("" for the very end), or is
## one point `short` of it, with everything so far already watched. For tester codes, the
## developer jumps and tests.
static func jump(plan: Array, opens: String, short := false) -> Dictionary:
	var will: Dictionary = blank()
	for notch in plan:
		will["points"] = int(notch["at"])
		if opens != "" and str(notch["opens"]) == opens:
			break
	if short:
		will["points"] = int(will["points"]) - 1
	reveal_due(will, plan)
	will["shown"] = will["notches"]
	catch_up(will, plan)
	will["fresh"] = []
	return will


## Read-only: points the first-notch promise will still give (0 once kept or already topped).
## Defeat's "What You Gained" strip peeks this before `_will_close` awards it.
static func first_promise_due(will: Dictionary, plan: Array) -> int:
	if plan.is_empty() or int(will["notches"]) > 0:
		return 0
	var short: int = int(plan[0]["at"]) - int(will["points"])
	return short if short > 0 else 0


## The first notch is a promise: after the first dungeon, however it went, it is due.
## Returns the points given.
static func keep_first_promise(will: Dictionary, plan: Array) -> int:
	var short: int = first_promise_due(will, plan)
	return _earn(will, short) if short > 0 else 0


## The next notch, for its outlines ({} once everything is out).
static func next_notch(will: Dictionary, plan: Array) -> Dictionary:
	var i: int = int(will["notches"])
	return plan[i] if i < plan.size() else {}


## How far along the bar is toward the next notch, 0 to 1 (1 once everything is out).
static func progress(will: Dictionary, plan: Array) -> float:
	var notch: Dictionary = next_notch(will, plan)
	if notch.is_empty():
		return 1.0
	var from: int = int(notch["at"]) - int(notch["cost"])
	return clampf((int(will["points"]) - from) / float(notch["cost"]), 0.0, 1.0)


## --- What is open. ---

## A card of a trickled set is open once revealed; the opening set always is.
## On the numbered line, starter packets are always open and later packets wait
## for a watched notch, even if the catalog still has an old pool number.
static func card_open(rules: Dictionary, will: Dictionary, id: String, pool: String) -> bool:
	var doc: Dictionary = read_doc()
	if typeof(doc.get("packets", null)) == TYPE_ARRAY:
		var starter: int = int(doc.get("starter_count", 0))
		for raw in doc.get("packets", []):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			if str(raw.get("item", "")) != id and str(raw.get("monster", "")) != id:
				continue
			if int(raw.get("n", 0)) <= starter:
				return true
			return (will.get("revealed", []) as Array).has(id)
	return not _is_trickled(rules, pool) or (will.get("revealed", []) as Array).has(id)


static func _is_trickled(rules: Dictionary, pool: String) -> bool:
	for s in settings(rules).get("sets", []):
		if str(s.get("pool", "")) == pool:
			return true
	return false


## Areas opened by gold notches. Areas no notch opens (the first) are always open.
static func area_open(rules: Dictionary, will: Dictionary, area: String) -> bool:
	return not _is_trickled(rules, area) or (will.get("areas", []) as Array).has(area)


## --- New cards on their way to the player. ---

## New Minions and Elites go straight into the next deal, each in the place of a dealt
## monster of its rank. `rows` are the monsters open to this player ({id, tier, contra}).
## Bosses are left to chance. Returns {"ids": the deal, "swaps": {new id: id it replaced}}.
static func rig_deal(will: Dictionary, ids: Array, rows: Array) -> Dictionary:
	var by_id := {}
	for r in rows:
		by_id[str(r.get("id", ""))] = r
	var fresh: Array = will.get("fresh", [])
	var out: Array = ids.duplicate()
	var swaps := {}
	for raw in fresh:
		var id := str(raw)
		var rank: int = int(by_id.get(id, {}).get("tier", 0))
		if rank < 1 or rank > 2 or out.has(id):
			continue
		for i in out.size():
			var old := str(out[i])
			if int(by_id.get(old, {}).get("tier", 0)) != rank or fresh.has(old) or _clashes(by_id, out, id, i):
				continue
			swaps[id] = old
			out[i] = id
			break
	return {"ids": out, "swaps": swaps}


## Would `id` meet a monster it may not share a dungeon with, once it stands at `at`?
static func _clashes(by_id: Dictionary, ids: Array, id: String, at: int) -> bool:
	for i in ids.size():
		var other := str(ids[i])
		if i == at or not by_id.has(other):
			continue
		if (by_id[id].get("contra", []) as Array).has(other) or (by_id[other].get("contra", []) as Array).has(id):
			return true
	return false


## New items the soup should offer first: up to two of one rank, oldest first. `ranks` is
## {item id: rank} for the items that can be handed out right now.
static func soup_news(will: Dictionary, ranks: Dictionary) -> Array:
	var out: Array = []
	for raw in will.get("fresh", []):
		var id := str(raw)
		if not ranks.has(id) or (will.get("served", []) as Array).has(id):
			continue
		if out.is_empty() or int(ranks[id]) == int(ranks[out[0]]):
			out.append(id)
		if out.size() == 2:
			break
	return out


static func mark_served(will: Dictionary, ids: Array) -> void:
	for id in ids:
		_add(will["served"], str(id))
