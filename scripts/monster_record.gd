extends RefCounted
## Your record against each monster, for its journal page: how often you met it (faced it
## on a Spin), beat it, and it beat you. Counted on the outing, written into the cabin save
## when the outing ends. Pure rules, loaded with preload.
##
## Saved as { monster id: {"met": n, "beaten": n, "lost": n} }.

const COPY := preload("res://scripts/player_copy.gd")
const KINDS := ["met", "beaten", "lost"]


## One more of `what` against monster `id`, on an outing tally (a Dictionary).
static func bump(tally: Dictionary, id: String, what: String) -> void:
	if id == "" or not KINDS.has(what):
		return
	if typeof(tally.get("mon", null)) != TYPE_DICTIONARY:
		tally["mon"] = {}
	var all: Dictionary = tally["mon"]
	var row: Dictionary = all.get(id, {}) if typeof(all.get(id, null)) == TYPE_DICTIONARY else {}
	row[what] = int(row.get(what, 0)) + 1
	all[id] = row


## Add an outing's tally to the kept record. Returns the new record.
static func merge(record: Dictionary, tally: Dictionary) -> Dictionary:
	var out: Dictionary = clean(record)
	var add: Variant = tally.get("mon", {})
	if typeof(add) != TYPE_DICTIONARY:
		return out
	for raw_id in (add as Dictionary).keys():
		var id: String = str(raw_id)
		var row: Variant = (add as Dictionary)[raw_id]
		if id == "" or typeof(row) != TYPE_DICTIONARY:
			continue
		var have: Dictionary = out.get(id, {"met": 0, "beaten": 0, "lost": 0})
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


## A save from before this was counted starts from what its journal outings show: who
## beat you (the picture on a lost outing) and the Bosses beaten (by name). Met is at
## least those two added up. catalog_monsters: the catalog's monster cards.
static func seed_from_history(history: Array, catalog_monsters: Variant) -> Dictionary:
	var by_name: Dictionary = {}
	if typeof(catalog_monsters) == TYPE_ARRAY:
		for raw in catalog_monsters:
			if typeof(raw) == TYPE_DICTIONARY:
				var nm: String = str((raw as Dictionary).get("name", "")).strip_edges().to_lower()
				if nm != "" and not by_name.has(nm):
					by_name[nm] = str((raw as Dictionary).get("id", ""))
	var tally: Dictionary = {}
	for raw_rec in history:
		if typeof(raw_rec) != TYPE_DICTIONARY:
			continue
		var rec: Dictionary = raw_rec
		if str(rec.get("outcome", "")) == "lost" and str(rec.get("face_kind", "")) == "monster":
			var face: String = str(rec.get("face", ""))
			if face != "":
				bump(tally, face, "lost")
				bump(tally, face, "met")
		var bosses: Variant = rec.get("bosses", [])
		if typeof(bosses) == TYPE_ARRAY:
			for b in bosses:
				var bid: String = str(by_name.get(str(b).strip_edges().to_lower(), ""))
				if bid != "":
					bump(tally, bid, "beaten")
					bump(tally, bid, "met")
	return merge({}, tally)


## The line on the monster's journal page.
static func line(record: Dictionary, id: String) -> String:
	var row: Dictionary = record.get(id, {}) if typeof(record.get(id, null)) == TYPE_DICTIONARY else {}
	return COPY.fill("journal.record.monster", {
		"met": int(row.get("met", 0)),
		"beaten": int(row.get("beaten", 0)),
		"lost": int(row.get("lost", 0)),
	}, "Met {met} · Beaten {beaten} · Beat you {lost}")
