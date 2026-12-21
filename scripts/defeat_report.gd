extends RefCounted
## The three plain lines under the quote on the defeat screen: who got you and where,
## what you lost, and how close that haul was to finishing the area's board.
##
## Pure text: main.gd gathers the facts into `ctx`, this turns them into lines. Loaded
## with preload (no class_name), like the rest of the game.
##
## ctx keys (all optional):
##   monster: String   name of the monster being fought ("" when none)
##   blame: String     what really took the last HP, when known ("Poison", "Your own
##                     Arrow Head", a monster off to the side); named in place of monster
##   area: String      area name
##   dungeon: int      dungeon number in this outing
##   items: Array      [{name: String, new: bool}] in hand at defeat
##   board_have: int   finds already on this area's board
##   board_would: int  finds it would hold if this haul had come home
##   board_quota: int  finds the board needs

const COPY := preload("res://scripts/player_copy.gd")
const MAX_NAMED_ITEMS := 5


static func lines(ctx: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var area: String = str(ctx.get("area", "")).strip_edges()
	var n: int = maxi(1, int(ctx.get("dungeon", 1)))
	var monster: String = str(ctx.get("monster", "")).strip_edges()
	var blame: String = str(ctx.get("blame", "")).strip_edges()
	if blame != "":
		monster = blame
	var where := {"monster": monster, "area": area, "n": n}
	if monster != "" and area != "":
		out.append(COPY.fill("defeat.report.by", where, "{monster} got you in {area}, dungeon {n}."))
	elif monster != "":
		out.append(COPY.fill("defeat.report.by_no_area", where, "{monster} got you in dungeon {n}."))
	elif area != "":
		out.append(COPY.fill("defeat.report.fell", where, "You fell in {area}, dungeon {n}."))

	var items: Array = ctx.get("items", [])
	if items.is_empty():
		out.append(COPY.text("defeat.report.lost_none", "You were carrying nothing, so nothing was lost."))
	else:
		var names: Array[String] = []
		for raw in items:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var nm: String = str((raw as Dictionary).get("name", "")).strip_edges()
			if nm == "":
				continue
			if bool((raw as Dictionary).get("new", false)):
				nm = COPY.fill("defeat.report.new_mark", {"name": nm}, "{name} (new)")
			names.append(nm)
		var shown: Array[String] = names.slice(0, MAX_NAMED_ITEMS)
		var text: String = ", ".join(shown)
		if names.size() > shown.size():
			text = COPY.fill("defeat.report.more", {"items": text, "n": names.size() - shown.size()}, "{items} and {n} more")
		out.append(COPY.fill("defeat.report.lost", {"items": text}, "Lost: {items}."))

	var quota: int = int(ctx.get("board_quota", 0))
	var have: int = int(ctx.get("board_have", 0))
	var would: int = int(ctx.get("board_would", 0))
	if area != "" and quota > 0 and have < quota and would > have:
		if would >= quota:
			out.append(COPY.fill("defeat.report.board_full", {"area": area}, "Those items would have finished the {area} board."))
		else:
			out.append(COPY.fill(
				"defeat.report.board_near",
				{"area": area, "would": would, "quota": quota},
				"Those items would have put the {area} board at {would} of {quota}."
			))
	return out
