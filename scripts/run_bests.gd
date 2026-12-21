extends RefCounted
## Personal bests, kept for good: fewest Spins to clear each area, most items brought
## home in one outing, most dungeons cleared without losing HP, most homecomings in a
## row, deepest Endless dungeon and most dungeons cleared in one outing.
## Pure rules, loaded with preload. The game counts Spins and HP lost per dungeon in
## the outing tally (note_spin, note_hp_lost, note_clear); when the outing ends,
## update() takes that tally and the stored bests and gives back the new bests and
## the list of records just broken. Every word a player reads is in player-copy.json.

const COPY := preload("res://scripts/player_copy.gd")

## The single-number bests, in the order they are read out. "spins" is kept per area.
const NUMBERS := ["items", "clean", "streak", "endless", "dungeons"]
## Best first, for the postcard's one line.
const KINDS := ["spins", "items", "clean", "streak", "endless", "dungeons"]
const POSTCARD_MAX := 3


## --- Counting during the outing. `outing` is the game's running tally. ---

static func _open(outing: Dictionary) -> bool:
	return bool(outing.get("open", false))


static func note_spin(outing: Dictionary) -> void:
	if _open(outing):
		outing["spins"] = _num(outing.get("spins", 0)) + 1


static func note_hp_lost(outing: Dictionary, n: int) -> void:
	if n > 0 and _open(outing):
		outing["hp_lost"] = _num(outing.get("hp_lost", 0)) + n


## A dungeon was cleared: write down its Spins and HP lost, and start counting again.
static func note_clear(outing: Dictionary, area_id: String, area_name: String, endless: bool) -> void:
	if not _open(outing):
		return
	var rooms: Array = []
	if typeof(outing.get("rooms", null)) == TYPE_ARRAY:
		rooms = outing["rooms"]
	rooms.append({
		"area": area_id,
		"name": area_name,
		"spins": _num(outing.get("spins", 0)),
		"hp_lost": _num(outing.get("hp_lost", 0)),
		"endless": endless,
	})
	outing["rooms"] = rooms
	outing["spins"] = 0
	outing["hp_lost"] = 0


## What update() needs, gathered from the running tally when the outing ends.
static func tally(outing: Dictionary, home: bool, dungeons: int, hand: int, endless_depth: int) -> Dictionary:
	var rooms: Array = []
	if typeof(outing.get("rooms", null)) == TYPE_ARRAY:
		rooms = (outing["rooms"] as Array).duplicate(true)
	return {"home": home, "dungeons": dungeons, "hand": hand, "endless_depth": endless_depth, "rooms": rooms}


## --- The stored bests. ---

static func _num(v: Variant) -> int:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return maxi(0, int(v))
	return 0


## Bests as they are kept in the save. Anything missing or odd becomes "none yet", so
## an old save loads clean.
static func clean(raw: Variant) -> Dictionary:
	var out := {"spins": {}, "streak_now": 0}
	for k in NUMBERS:
		out[k] = 0
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw
	for k in NUMBERS:
		out[k] = _num(d.get(k, 0))
	out["streak_now"] = _num(d.get("streak_now", 0))
	out["streak"] = maxi(int(out["streak"]), int(out["streak_now"]))
	var sp: Variant = d.get("spins", {})
	if typeof(sp) == TYPE_DICTIONARY:
		for id in (sp as Dictionary).keys():
			var row: Variant = (sp as Dictionary)[id]
			if typeof(row) != TYPE_DICTIONARY or str(id) == "":
				continue
			var n: int = _num((row as Dictionary).get("n", 0))
			if n > 0:
				(out["spins"] as Dictionary)[str(id)] = {"n": n, "name": str((row as Dictionary).get("name", id))}
	return out


## A save from before bests were kept: start from what the last outings on file show.
## `history` is newest first.
static func seed_from_history(history: Array) -> Dictionary:
	var out: Dictionary = clean({})
	var run: int = 0
	var leading: bool = true
	for raw in history:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var rec: Dictionary = raw
		var home: bool = str(rec.get("outcome", "")) == "home"
		out["dungeons"] = maxi(int(out["dungeons"]), _num(rec.get("dungeons", 0)))
		if home:
			var items: Variant = rec.get("items", [])
			if typeof(items) == TYPE_ARRAY:
				out["items"] = maxi(int(out["items"]), (items as Array).size())
			run += 1
			out["streak"] = maxi(int(out["streak"]), run)
			if leading:
				out["streak_now"] = run
		else:
			run = 0
			leading = false
	return out


## The heart of it. Returns {"bests": the new bests, "broken": the records just broken}.
## A first mark is written down quietly; "broken" lists only marks that beat an older one.
static func update(stored: Variant, t: Dictionary) -> Dictionary:
	var b: Dictionary = clean(stored)
	var broken: Array = []
	var home: bool = bool(t.get("home", false))
	## Fewest Spins per area, and dungeons cleared with no HP lost.
	var clean_n: int = 0
	var fewest: Dictionary = {}
	var rooms: Variant = t.get("rooms", [])
	if typeof(rooms) == TYPE_ARRAY:
		for raw in rooms:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var room: Dictionary = raw
			if _num(room.get("hp_lost", 0)) == 0:
				clean_n += 1
			var area: String = str(room.get("area", ""))
			var spins: int = _num(room.get("spins", 0))
			## Endless walks the same areas round again with a harder mix: not the same race.
			if bool(room.get("endless", false)) or area == "" or spins < 1:
				continue
			if not fewest.has(area) or spins < int(fewest[area]["n"]):
				fewest[area] = {"n": spins, "name": str(room.get("name", area))}
	var kept: Dictionary = b["spins"]
	for area in fewest.keys():
		var now: Dictionary = fewest[area]
		if not kept.has(area):
			kept[area] = now
		elif int(now["n"]) < int(kept[area]["n"]):
			kept[area] = now
			broken.append({"kind": "spins", "n": int(now["n"]), "area": str(now["name"])})
	## The single numbers.
	var got := {
		"items": _num(t.get("hand", 0)) if home else 0,
		"clean": clean_n,
		"endless": _num(t.get("endless_depth", 0)),
		"dungeons": _num(t.get("dungeons", 0)),
	}
	b["streak_now"] = int(b["streak_now"]) + 1 if home else 0
	got["streak"] = int(b["streak_now"])
	for k in NUMBERS:
		var was: int = int(b[k])
		var n: int = int(got[k])
		if n > was:
			b[k] = n
			if was > 0:
				broken.append({"kind": k, "n": n, "area": ""})
	return {"bests": b, "broken": sort_broken(broken)}


## Broken records, tidied for the outing record: known kinds only, best first.
static func sort_broken(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for kind in KINDS:
		for row in raw:
			if typeof(row) != TYPE_DICTIONARY or str((row as Dictionary).get("kind", "")) != kind:
				continue
			var n: int = _num((row as Dictionary).get("n", 0))
			var area: String = str((row as Dictionary).get("area", "")).strip_edges()
			if n < 1 or (kind == "spins" and area == ""):
				continue
			out.append({"kind": kind, "n": n, "area": area if kind == "spins" else ""})
	return out


## --- The words. ---

## One best as a short line: "Fewest Spins, Verdant Hollow: 14".
static func line(kind: String, n: int, area: String = "") -> String:
	if not KINDS.has(kind):
		return ""
	return COPY.fill("best.%s" % kind, {"n": n, "area": area}, "")


## The fewest-Spins lines, areas in the order given (ids), then any other area on file.
static func spin_lines(bests: Variant, area_order: Array = []) -> Array[String]:
	var out: Array[String] = []
	var kept: Dictionary = clean(bests)["spins"]
	var ids: Array = []
	for id in area_order:
		if kept.has(str(id)) and not ids.has(str(id)):
			ids.append(str(id))
	for id in kept.keys():
		if not ids.has(id):
			ids.append(id)
	for id in ids:
		out.append(line("spins", int(kept[id]["n"]), str(kept[id]["name"])))
	return out


## The single-number lines for the kinds asked for. A best not set yet is left out.
static func number_lines(bests: Variant, kinds: Array = NUMBERS) -> Array[String]:
	var out: Array[String] = []
	var b: Dictionary = clean(bests)
	for k in kinds:
		if NUMBERS.has(k) and int(b[k]) > 0:
			out.append(line(str(k), int(b[k])))
	return out


## Every best on file, for the journal's Bests page.
static func all_lines(bests: Variant, area_order: Array = []) -> Array[String]:
	var out: Array[String] = spin_lines(bests, area_order)
	out.append_array(number_lines(bests))
	return out


## The postcard's one line: "New best: ..." ("" when no record was broken).
static func postcard_line(broken: Variant) -> String:
	var parts: PackedStringArray = []
	for row in sort_broken(broken):
		if parts.size() >= POSTCARD_MAX:
			break
		parts.append(line(str(row["kind"]), int(row["n"]), str(row["area"])))
	if parts.is_empty():
		return ""
	if parts.size() == 1:
		return COPY.fill("postcard.best", {"best": parts[0]}, "")
	return COPY.fill("postcard.bests", {"bests": "; ".join(parts)}, "")
