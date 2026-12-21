extends RefCounted
## What one outing added to Grandpa's Will, for the count-up at its end. Pure rules,
## loaded with preload. The tally lives on the outing record as
##   "will": {source: [how many, points]}
## and is only there while the Will is on (scripts/will_rules.gd).

const COPY := preload("res://scripts/player_copy.gd")
## In the order they are shown. "first" is the top-up that keeps the first-reveal promise.
const SOURCES := ["beaten", "home", "used", "clever", "news", "first"]


static func add(tally: Dictionary, source: String, points: int) -> void:
	if points <= 0 or not SOURCES.has(source):
		return
	var row: Array = tally.get(source, [0, 0])
	tally[source] = [int(row[0]) + 1, int(row[1]) + points]


## A saved tally in a shape the rest of this file can trust.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in SOURCES:
		var row: Variant = (raw as Dictionary).get(key, null)
		if typeof(row) == TYPE_ARRAY and (row as Array).size() == 2:
			out[key] = [int(row[0]), int(row[1])]
	return out


static func has(rec: Dictionary) -> bool:
	return typeof(rec.get("will", null)) == TYPE_DICTIONARY


static func total(rec: Dictionary) -> int:
	var n := 0
	var tally: Dictionary = clean(rec.get("will", {}))
	for key in tally:
		n += int(tally[key][1])
	return n


## "Grandpa's Will: +23"
static func line(rec: Dictionary) -> String:
	return COPY.fill("postcard.will", {"n": total(rec)}, "Grandpa's Will: +{n}")


## Where the points came from, one source per line.
static func breakdown(rec: Dictionary) -> String:
	var tally: Dictionary = clean(rec.get("will", {}))
	var rows: PackedStringArray = []
	for key in SOURCES:
		if not tally.has(key):
			continue
		var fb: String = "{n}: {pts}"
		match key:
			"beaten":
				fb = "Monsters beaten ({n}): {pts}"
			"home":
				fb = "New items brought home ({n}): {pts}"
			"used":
				fb = "New items used, dungeon cleared ({n}): {pts}"
			"clever":
				fb = "Exact kills and full Blocks ({n}): {pts}"
			"news":
				fb = "New cards met or used ({n}): {pts}"
			"first":
				fb = "A head start: {pts}"
		rows.append(COPY.fill("postcard.will.%s" % key, {"n": tally[key][0], "pts": tally[key][1]}, fb))
	if rows.is_empty():
		rows.append(COPY.text("postcard.score.none", "Nothing to count this time."))
	return "\n".join(rows)
