extends RefCounted
## Used items count: a new item earns its place on the trophy board by being played,
## so collecting no longer means keeping your new things in the bag.
##
## A new item counts as found when
##   (a) it lands the last hit on a Boss (earned at once), or
##   (b) it is used and that dungeon is then cleared.
## Earned items are remembered for the outing and go on the board when the player
## climbs home, beside whatever was carried. Dying loses the list with everything else.
## Tokens, curses and Grandpa's Lantern never count. Carrying one home unused still
## counts, as it always has; an item is never counted twice.
##
## Pure rules: no nodes, no catalog. The list lives inside the outing tally under
## KEY, so the rest room save, resume after closing the tab and Undo all carry it
## with no code of their own. An outing saved before this rule simply has no list.
##
## A row is {id, junk, on_shelf}: `junk` is a token or a curse, `on_shelf` means one
## has already been brought home.

const COPY := preload("res://scripts/player_copy.gd")
const SOUP := preload("res://scripts/soup_rules.gd")

const KEY := "shelf"
## How an item earned its place, for play data.
const HOW_BOSS := "boss"
const HOW_CLEAR := "clear"


static func fresh() -> Dictionary:
	return {"used": {}, "earned": [], "last": ""}


## The outing's list. Read-only callers pass make = false and get a throwaway empty
## one when the outing has none (an old save, the tutorial).
static func _st(outing: Dictionary, make: bool) -> Dictionary:
	var raw: Variant = outing.get(KEY, null)
	if typeof(raw) == TYPE_DICTIONARY:
		var st: Dictionary = raw
		if typeof(st.get("used", null)) != TYPE_DICTIONARY:
			st["used"] = {}
		if typeof(st.get("earned", null)) != TYPE_ARRAY:
			st["earned"] = []
		return st
	var made: Dictionary = fresh()
	if make:
		outing[KEY] = made
	return made


## Can this item earn a place by being used?
static func counts(row: Dictionary) -> bool:
	var id: String = str(row.get("id", ""))
	if id == "" or id == SOUP.LANTERN_ID:
		return false
	if bool(row.get("junk", false)) or bool(row.get("on_shelf", false)):
		return false
	return true


## An item was used. It waits for the dungeon to be cleared.
static func note_used(outing: Dictionary, row: Dictionary) -> void:
	var st: Dictionary = _st(outing, true)
	var id: String = str(row.get("id", ""))
	## Always remember the last item played, so a Boss kill by something that cannot
	## count is not credited to the item played before it.
	st["last"] = id
	if not counts(row) or (st["earned"] as Array).has(id):
		return
	(st["used"] as Dictionary)[id] = true


## A Boss fell to the item being played. Returns the id that earned its place, or "".
static func boss_beaten(outing: Dictionary) -> String:
	var st: Dictionary = _st(outing, true)
	var id: String = str(st.get("last", ""))
	var used: Dictionary = st["used"]
	if id == "" or not used.has(id):
		return ""
	used.erase(id)
	(st["earned"] as Array).append(id)
	return id


## The dungeon was cleared: everything used in it earns its place. Returns the ids
## that are newly earned, in a stable order.
static func dungeon_cleared(outing: Dictionary) -> Array:
	var st: Dictionary = _st(outing, true)
	var used: Dictionary = st["used"]
	var ids: Array = used.keys()
	ids.sort()
	var out: Array = []
	for raw in ids:
		var id: String = str(raw)
		if id == "" or (st["earned"] as Array).has(id):
			continue
		(st["earned"] as Array).append(id)
		out.append(id)
	used.clear()
	st["last"] = ""
	return out


## The outing ended in the mountain. Nothing earned comes home.
static func lost(outing: Dictionary) -> void:
	if outing.has(KEY):
		outing[KEY] = fresh()


static func earned(outing: Dictionary) -> Array:
	return (_st(outing, false)["earned"] as Array).duplicate()


static func is_earned(outing: Dictionary, id: String) -> bool:
	return id != "" and (_st(outing, false)["earned"] as Array).has(id)


## Earned ids that are not also being carried: what going home adds beyond the hand.
static func extra(outing: Dictionary, carried: Array) -> Array:
	var have := {}
	for raw in carried:
		have[str(raw)] = true
	var out: Array = []
	for raw in _st(outing, false)["earned"]:
		var id: String = str(raw)
		if id != "" and not have.has(id):
			have[id] = true
			out.append(id)
	return out


## The short line shown when items earn their place.
static func toast(names: Array) -> String:
	if names.is_empty():
		return ""
	if names.size() == 1:
		return COPY.fill("shelf.earned.one", {"name": str(names[0])}, "{name} earned its shelf.")
	return COPY.fill("shelf.earned.many", {"n": names.size()}, "{n} used items earned a shelf.")


## "Sledgehammer (used)": how an earned item is named beside the carried ones.
static func used_name(name: String) -> String:
	return COPY.fill("outing.item.used", {"name": name}, "{name} (used)")
