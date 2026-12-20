extends RefCounted
## The Brag-o-Meter's rows, worked out from plain facts. Pure: no scene, no save.
## A row shows once it has something in it; "Delves" always shows, so the card is never
## blank. "Monsters met" counts against the monsters that can really turn up on the wheel.

const COPY := preload("res://scripts/player_copy.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")
const MODES := preload("res://scripts/mode_pool.gd")


## facts: delves, hauls, deepest, home, home_total, met, met_total, lantern.
static func rows(f: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append(COPY.fill("cabin.brag.delves", {"n": int(f.get("delves", 0))}, "Delves: {n}"))
	if int(f.get("hauls", 0)) > 0:
		out.append(COPY.fill("cabin.brag.homecomings", {"n": int(f.get("hauls", 0))}, "Hauls brought home: {n}"))
	if int(f.get("deepest", 0)) > 0:
		out.append(COPY.fill("cabin.brag.deepest", {"n": int(f.get("deepest", 0))}, "Deepest dungeon: {n}"))
	if int(f.get("home", 0)) > 0:
		out.append(COPY.fill("cabin.brag.swiped", {"n": int(f.get("home", 0)), "total": int(f.get("home_total", 0))}, "Curiosities home: {n} of {total}"))
	if int(f.get("met", 0)) > 0:
		out.append(COPY.fill("cabin.brag.met", {"n": int(f.get("met", 0)), "total": maxi(int(f.get("met", 0)), int(f.get("met_total", 0)))}, "Monsters met: {n} of {total}"))
	var lantern: int = int(f.get("lantern", 0))
	if lantern == 1:
		out.append(COPY.text("cabin.brag.lantern_one", "Lantern carried unlit: 1 area"))
	elif lantern > 1:
		out.append(COPY.fill("cabin.brag.lantern", {"n": lantern}, "Lantern carried unlit: {n} areas"))
	return out


## How many different monsters can turn up on the wheel in the campaign: the live list in
## data/runtime.json, minus cards set aside, on hold or retired. One met some other way
## (called in by another monster) is counted too, so "met" never passes the total.
static func monster_pool(catalog_monsters: Variant, live_ids: Variant, met: Dictionary) -> int:
	var can: Dictionary = {}
	if typeof(catalog_monsters) == TYPE_ARRAY and typeof(live_ids) == TYPE_ARRAY:
		var live: Dictionary = {}
		for raw_id in live_ids:
			live[str(raw_id)] = true
		for raw in catalog_monsters:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var card: Dictionary = raw
			var mid: String = str(card.get("id", ""))
			if mid == "" or not live.has(mid) or BUCKETS.is_aside_status(card):
				continue
			if BUCKETS.of_card(card) < 1 or not MODES.allows(card, MODES.ADVENTURE):
				continue
			can[mid] = true
	for id in met.keys():
		can[str(id)] = true
	return can.size()


## The deepest area number named in the journal's outings, for a save from before
## "Deepest dungeon" was written down properly. area_names: names in mountain order.
static func deepest_from_history(history: Array, area_names: Array) -> int:
	var best := 0
	for raw in history:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var i: int = area_names.find(str((raw as Dictionary).get("area", "")))
		if i >= 0:
			best = maxi(best, i + 1)
	return best
