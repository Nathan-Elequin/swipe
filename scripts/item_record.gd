extends RefCounted
## Your history with each item, for its journal page: times used and times brought home.
## Counted on the outing, written into the cabin save when the outing ends. Pure rules,
## loaded with preload.
##
## Saved as { item id: {"used": n, "home": n} }.

const COPY := preload("res://scripts/player_copy.gd")
const KINDS := ["used", "home"]


## One more of `what` for item `id`, on an outing tally (a Dictionary).
static func bump(tally: Dictionary, id: String, what: String) -> void:
	if id == "" or not KINDS.has(what):
		return
	if typeof(tally.get("item_log", null)) != TYPE_DICTIONARY:
		tally["item_log"] = {}
	var all: Dictionary = tally["item_log"]
	var row: Dictionary = all.get(id, {}) if typeof(all.get(id, null)) == TYPE_DICTIONARY else {}
	row[what] = int(row.get(what, 0)) + 1
	all[id] = row


## Add an outing's tally to the kept record. Returns the new record.
static func merge(record: Dictionary, tally: Dictionary) -> Dictionary:
	var out: Dictionary = clean(record)
	var add: Variant = tally.get("item_log", {})
	if typeof(add) != TYPE_DICTIONARY:
		return out
	for raw_id in (add as Dictionary).keys():
		var id: String = str(raw_id)
		var row: Variant = (add as Dictionary)[raw_id]
		if id == "" or typeof(row) != TYPE_DICTIONARY:
			continue
		var have: Dictionary = out.get(id, {"used": 0, "home": 0})
		for k in KINDS:
			have[k] = int(have.get(k, 0)) + maxi(0, int((row as Dictionary).get(k, 0)))
		out[id] = have
	return out


## Whole numbers only, unknown keys dropped, rows of all zero left out.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for raw_id in (raw as Dictionary).keys():
		var row: Variant = (raw as Dictionary)[raw_id]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var c := {}
		var any := false
		for k in KINDS:
			c[k] = maxi(0, int((row as Dictionary).get(k, 0)))
			any = any or int(c[k]) > 0
		if any and str(raw_id) != "":
			out[str(raw_id)] = c
	return out


## A save from before this was counted starts from its journal outings: every item named
## as brought home. Uses are not in the journal, so they start at 0.
## catalog_items: the catalog's item cards (names are matched without case).
static func seed_from_history(history: Array, catalog_items: Variant) -> Dictionary:
	var by_name: Dictionary = {}
	if typeof(catalog_items) == TYPE_ARRAY:
		for raw in catalog_items:
			if typeof(raw) == TYPE_DICTIONARY:
				var nm: String = str((raw as Dictionary).get("name", "")).strip_edges().to_lower()
				if nm != "" and not by_name.has(nm):
					by_name[nm] = str((raw as Dictionary).get("id", ""))
	var tally: Dictionary = {}
	for raw_rec in history:
		if typeof(raw_rec) != TYPE_DICTIONARY or str((raw_rec as Dictionary).get("outcome", "")) != "home":
			continue
		var items: Variant = (raw_rec as Dictionary).get("items", [])
		if typeof(items) != TYPE_ARRAY:
			continue
		for nm in items:
			var id: String = str(by_name.get(str(nm).strip_edges().to_lower(), ""))
			if id != "":
				bump(tally, id, "home")
	return merge({}, tally)


## The line under the item in the journal.
static func line(record: Dictionary, id: String) -> String:
	var row: Dictionary = record.get(id, {}) if typeof(record.get(id, null)) == TYPE_DICTIONARY else {}
	return COPY.fill("journal.record.item", {
		"used": int(row.get("used", 0)),
		"home": int(row.get("home", 0)),
	}, "Used {used} · Home {home}")
