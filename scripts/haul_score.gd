extends RefCounted
## One number for an outing's postcard: what came home, the Bosses beaten and the best
## moment, added up. Pure rules, loaded with preload; reads an outing record
## (scripts/run_record.gd) and nothing else, so old records score too.

const COPY := preload("res://scripts/player_copy.gd")
const CHEERS := preload("res://scripts/cheer_rules.gd")

const PER_ITEM := 1
const PER_NEW := 2 ## on top of PER_ITEM: a new find is worth 3 in all
const PER_BOSS := 5
const MOMENT := {"last_heart": 5, "boss_blocked": 4, "overkill": 3, "exact": 2}


## The parts, in the order they are shown. Each: {"key", "n", "pts"}. Parts worth 0 are
## left out. Items only count when they came home.
static func parts(rec: Dictionary) -> Array:
	var out: Array = []
	if str(rec.get("outcome", "")) == "home":
		var items: Array = rec.get("items", []) if typeof(rec.get("items", null)) == TYPE_ARRAY else []
		var fresh: Array = rec.get("new", []) if typeof(rec.get("new", null)) == TYPE_ARRAY else []
		if not items.is_empty():
			out.append({"key": "items", "n": items.size(), "pts": items.size() * PER_ITEM})
		var n_new: int = mini(fresh.size(), items.size())
		if n_new > 0:
			out.append({"key": "new", "n": n_new, "pts": n_new * PER_NEW})
	var bosses: Array = rec.get("bosses", []) if typeof(rec.get("bosses", null)) == TYPE_ARRAY else []
	if not bosses.is_empty():
		out.append({"key": "bosses", "n": bosses.size(), "pts": bosses.size() * PER_BOSS})
	var moment: String = str(rec.get("moment", ""))
	var pts: int = moment_points(moment)
	if pts > 0:
		out.append({"key": "moment", "n": 1, "pts": pts})
	return out


## The four in MOMENT have their own number. Any other cheer is worth as much as the
## rarest of those four that it outranks, and 1 if it outranks none. 0 = no such cheer.
static func moment_points(kind: String) -> int:
	if MOMENT.has(kind):
		return int(MOMENT[kind])
	if not CHEERS.exists(kind):
		return 0
	var rank: int = int(CHEERS.CHEERS[kind][0])
	var best := 1
	for known in MOMENT:
		if CHEERS.exists(known) and int(CHEERS.CHEERS[known][0]) <= rank:
			best = maxi(best, int(MOMENT[known]))
	return best


static func total(rec: Dictionary) -> int:
	## Live outings stash the real soup-based Dungeon Delve Score on the record.
	if rec.has("delve_score"):
		return maxi(0, int(rec.get("delve_score", 0)))
	var n := 0
	for p in parts(rec):
		n += int(p.get("pts", 0))
	return n


## Wave 2: "Dungeon Delve Score: 23" (was "Haul score").
static func line(rec: Dictionary) -> String:
	return COPY.fill("postcard.score.delve", {"n": total(rec)}, "Dungeon Delve Score: {n}")


## How it adds up, one part per line, for the hover.
static func breakdown(rec: Dictionary) -> String:
	if rec.has("delve_score"):
		var rows: PackedStringArray = []
		var cook: int = maxi(0, int(rec.get("delve_score_last_cook", 0)))
		var pour: int = maxi(0, int(rec.get("delve_score_final_pour", 0)))
		var score: int = total(rec)
		var banked: int = maxi(0, score - pour)
		if banked > 0:
			rows.append(COPY.fill("postcard.score.soup", {"n": banked, "pts": banked}, "Soup banked: {pts}"))
		if pour > 0:
			rows.append(COPY.fill("postcard.score.final", {"n": pour, "pts": pour}, "Final pour: {pts}"))
		if cook > 0 and pour == 0 and banked == 0:
			rows.append(COPY.fill("postcard.score.last_cook", {"n": cook, "pts": cook}, "Last cook: {pts}"))
		if rows.is_empty():
			rows.append(COPY.fill("postcard.score.delve", {"n": score}, "Dungeon Delve Score: {n}"))
		return "\n".join(rows)
	var rows2: PackedStringArray = []
	for p in parts(rec):
		var key: String = str(p.get("key", ""))
		var fb: String = "{n}: {pts}"
		match key:
			"items":
				fb = "Items home ({n}): {pts}"
			"new":
				fb = "New finds ({n}): +{pts}"
			"bosses":
				fb = "Bosses beaten ({n}): {pts}"
			"moment":
				fb = "Best moment: {pts}"
		rows2.append(COPY.fill("postcard.score.%s" % key, {"n": int(p.get("n", 0)), "pts": int(p.get("pts", 0))}, fb))
	if rows2.is_empty():
		rows2.append(COPY.text("postcard.score.none", "Nothing to count this time."))
	return "\n".join(rows2)
