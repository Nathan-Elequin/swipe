extends RefCounted
## One outing, written down when it ends: where it got to, what came home or was left
## behind, the Bosses beaten, the best moment and the dare. The journal keeps the last
## thirty, and never drops a personal best to make room; the postcard and the "copy"
## text are both made from the same record.
## Pure rules, loaded with preload. Records hold display names, so they still read
## right if a card is renamed later.

const COPY := preload("res://scripts/player_copy.gd")
const HAUL := preload("res://scripts/haul_score.gd")
const WILL := preload("res://scripts/will_tally.gd")
const DARES := preload("res://scripts/run_dares.gd")
const DAILY := preload("res://scripts/daily_mountain.gd")
const BESTS := preload("res://scripts/run_bests.gd")
const CHEERS := preload("res://scripts/cheer_rules.gd")

const KEEP := 30
## Best first: the rarer the moment, the more it is worth remembering.
const MOMENT_ORDER := ["last_heart", "boss_blocked", "overkill", "exact"]
const HOME_QUIPS := [
	"{nib} has put the kettle on. You have earned the good biscuits.",
	"Home in one piece. {nib} counted. Twice.",
	"Your grandfather would have called that a tidy bit of work, then asked what kept you.",
	"The mountain is still there. So are you. Call it a draw in your favour.",
	"{nib} says the cabinet looks better already.",
	"Nothing bit you that you could not bite back.",
]
const LOST_QUIPS := [
	"The mountain kept the lot. It does that.",
	"{nib} has put the kettle on anyway.",
	"Your grandfather lost more than that before breakfast, most days.",
	"It is only stuff. The mountain has plenty more.",
	"Down is easy. Back is the trick.",
	"{nib} says to mind the knees next time. The rest follows.",
]
const DARE_QUIPS := [
	"{nib}: \"He would have framed that one.\"",
	"{nib}: \"He never managed it himself. Do not tell him.\"",
	"{nib}: \"Stamped. He would be unbearable about it.\"",
]


## Tidy a dictionary of facts into a record. Unknown keys are dropped so the save
## stays small and stable.
static func build(f: Dictionary) -> Dictionary:
	var outcome: String = str(f.get("outcome", "home"))
	if outcome != "home" and outcome != "lost":
		outcome = "lost"
	var rec := {
		"when": str(f.get("when", "")),
		"outcome": outcome,
		"start": str(f.get("start", "")),
		"area": str(f.get("area", "")),
		"dungeons": maxi(0, int(f.get("dungeons", 0))),
		"by": str(f.get("by", "")),
		"items": _names(f.get("items", [])),
		"new": _names(f.get("new", [])),
		"bosses": _names(f.get("bosses", [])),
		"moment": best_moment(str(f.get("moment", "")), ""),
		"dare": str(f.get("dare", "")),
		"dare_done": bool(f.get("dare_done", false)) and outcome == "home",
		"quip": maxi(0, int(f.get("quip", 0))),
		## The picture for the journal page: who beat you, the last Boss you beat, or
		## something you brought home. A card id, with "monster" or "item".
		"face": str(f.get("face", "")),
		"face_kind": "item" if str(f.get("face_kind", "")) == "item" else "monster",
		## The day, when this outing was that day's shared mountain ("" otherwise).
		"daily": str(f.get("daily", "")) if DAILY.is_key(str(f.get("daily", ""))) else "",
		## Personal bests broken on this outing (scripts/run_bests.gd), best first.
		"bests": BESTS.sort_broken(f.get("bests", [])),
	}
	if not DARES.exists(str(rec["dare"])):
		rec["dare"] = ""
		rec["dare_done"] = false
	## Only while Grandpa's Will is on: where this outing's points came from.
	if WILL.has(f):
		rec["will"] = WILL.clean(f["will"])
	return rec


## The outing's one number: what it added to Grandpa's Will, or the haul score while the
## Will is off (and for outings from before it).
static func score_line(rec: Dictionary) -> String:
	return WILL.line(rec) if WILL.has(rec) else HAUL.line(rec)


static func score_breakdown(rec: Dictionary) -> String:
	return WILL.breakdown(rec) if WILL.has(rec) else HAUL.breakdown(rec)


static func _names(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for v in raw:
		var s: String = str(v).strip_edges()
		if s != "":
			out.append(s)
	return out


## The better of two moments ("" when neither is one).
static func best_moment(a: String, b: String) -> String:
	return CHEERS.better(a, b)


## Newest first, never more than KEEP. When the list is full the oldest outing goes,
## unless it holds a personal best: then the oldest one that does not goes instead.
static func push(history: Array, rec: Dictionary) -> Array:
	var out: Array = [rec]
	for raw in history:
		if typeof(raw) == TYPE_DICTIONARY:
			out.append(raw)
	while out.size() > KEEP:
		var keep: Dictionary = best_indexes(out)
		var drop: int = out.size() - 1
		while drop > 0 and keep.has(drop):
			drop -= 1
		if drop <= 0:
			drop = out.size() - 1
		out.remove_at(drop)
	return out


## What an outing is measured by for a personal best. Items only count when they came home.
const BEST_BY := ["dungeons", "items", "bosses"]


static func best_value(rec: Dictionary, what: String) -> int:
	match what:
		"dungeons":
			return int(rec.get("dungeons", 0))
		"items":
			return (rec.get("items", []) as Array).size() if came_home(rec) and typeof(rec.get("items", null)) == TYPE_ARRAY else 0
		"bosses":
			return (rec.get("bosses", []) as Array).size() if typeof(rec.get("bosses", null)) == TYPE_ARRAY else 0
	return 0


## The places in `history` (newest first) of the outings that set a personal best: for
## each measure, the first outing to reach the highest number. Zero is never a best.
static func best_indexes(history: Array) -> Dictionary:
	var out: Dictionary = {}
	for what in BEST_BY:
		var best := 0
		var at := -1
		for i in range(history.size() - 1, -1, -1):
			if typeof(history[i]) != TYPE_DICTIONARY:
				continue
			var v: int = best_value(history[i], str(what))
			if v > best:
				best = v
				at = i
		if at >= 0:
			out[at] = true
	return out


static func came_home(rec: Dictionary) -> bool:
	return str(rec.get("outcome", "")) == "home"


## One line for the journal's list.
static func headline(rec: Dictionary) -> String:
	var area: String = _area(rec)
	if came_home(rec):
		return COPY.fill("outing.head.home", {"area": area}, "Came home from {area}")
	var by: String = str(rec.get("by", ""))
	if by == "":
		return COPY.fill("outing.head.gave_up", {"area": area}, "Turned back in {area}")
	return COPY.fill("outing.head.lost", {"area": area, "by": by}, "Lost to {by} in {area}")


static func title(rec: Dictionary) -> String:
	return COPY.fill("postcard.title", {"area": _area(rec)}, "Postcard from {area}")


static func _area(rec: Dictionary) -> String:
	var area: String = str(rec.get("area", "")).strip_edges()
	return area if area != "" else COPY.text("outing.area.unknown", "the mountain")


static func moment_text(kind: String) -> String:
	match kind:
		"last_heart":
			return COPY.text("outing.moment.last_heart", "cleared a dungeon on 1 HP")
		"boss_blocked":
			return COPY.text("outing.moment.boss_blocked", "blocked a Boss's whole attack")
		"overkill":
			return COPY.text("outing.moment.overkill", "a big overkill")
		"exact":
			return COPY.text("outing.moment.exact", "an exact kill")
	## Any other cheer: its banner line.
	if CHEERS.exists(kind):
		return COPY.text(CHEERS.copy_key(kind), "")
	return ""


## "Shield, Sai (new), Fangs". New finds are marked.
static func item_list(rec: Dictionary) -> String:
	var fresh: Array = rec.get("new", [])
	var left: Array = fresh.duplicate()
	var parts: PackedStringArray = []
	for nm in rec.get("items", []):
		var s: String = str(nm)
		var i: int = left.find(s)
		if i >= 0:
			left.remove_at(i)
			s = COPY.fill("outing.item.new", {"name": s}, "{name} (new)")
		parts.append(s)
	return ", ".join(parts)


static func quip(rec: Dictionary) -> String:
	var pool: Array = HOME_QUIPS if came_home(rec) else LOST_QUIPS
	var key: String = "postcard.quip.home.%d" if came_home(rec) else "postcard.quip.lost.%d"
	var i: int = posmod(int(rec.get("quip", 0)), pool.size())
	return COPY.text(key % (i + 1), str(pool[i]))


## The postcard, line by line. Empty facts are simply left out.
static func lines(rec: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var home: bool = came_home(rec)
	var day: String = daily_text(rec)
	if day != "":
		out.append(day)
	var n: int = int(rec.get("dungeons", 0))
	var start: String = str(rec.get("start", ""))
	var area: String = _area(rec)
	if start != "" and start != area:
		out.append(COPY.fill("postcard.route", {"start": start, "area": area}, "Went in at {start}, got as far as {area}."))
	else:
		out.append(COPY.fill("postcard.route_one", {"area": area}, "Went into {area}."))
	if n == 1:
		out.append(COPY.text("postcard.dungeons_one", "Dungeons cleared: 1"))
	else:
		out.append(COPY.fill("postcard.dungeons", {"n": n}, "Dungeons cleared: {n}"))
	if not home:
		var by: String = str(rec.get("by", ""))
		if by != "":
			out.append(COPY.fill("postcard.by", {"by": by}, "Beaten by: {by}"))
		else:
			out.append(COPY.text("postcard.gave_up", "Turned back before the end."))
	var items: String = item_list(rec)
	if items != "":
		var key: String = "postcard.items.home" if home else "postcard.items.lost"
		var fb: String = "Brought home: {items}" if home else "Left behind: {items}"
		out.append(COPY.fill(key, {"items": items}, fb))
	elif home:
		out.append(COPY.text("postcard.items.none", "Brought home: nothing but stories."))
	var bosses: Array = rec.get("bosses", [])
	if not bosses.is_empty():
		out.append(COPY.fill("postcard.bosses", {"bosses": ", ".join(PackedStringArray(bosses))}, "Bosses beaten: {bosses}"))
	var mt: String = moment_text(str(rec.get("moment", "")))
	if mt != "":
		out.append(COPY.fill("postcard.moment", {"moment": mt}, "Best moment: {moment}"))
	var best: String = BESTS.postcard_line(rec.get("bests", []))
	if best != "":
		out.append(best)
	var dare: String = str(rec.get("dare", "")) if DARES.shown else ""
	if dare != "":
		var words: String = DARES.text_of(dare)
		if bool(rec.get("dare_done", false)):
			out.append(COPY.fill("postcard.dare.done", {"dare": words}, "Grandpa's dare: {dare} Done, and stamped in the journal."))
			var dq: int = posmod(int(rec.get("quip", 0)), DARE_QUIPS.size())
			out.append(COPY.text("postcard.quip.dare.%d" % (dq + 1), str(DARE_QUIPS[dq])))
		else:
			out.append(COPY.fill("postcard.dare.missed", {"dare": words}, "Grandpa's dare: {dare} Not this time."))
	## One number for the whole outing; the postcard shows how it adds up on hover.
	out.append(score_line(rec))
	out.append(quip(rec))
	return out


## "The mountain of 15 December." when the outing was that day's shared mountain.
static func daily_text(rec: Dictionary) -> String:
	if not DAILY.on:
		return ""
	var day: String = DAILY.label(str(rec.get("daily", "")))
	if day == "":
		return ""
	return COPY.fill("postcard.daily", {"day": day}, "The mountain of {day}.")


## Plain text for pasting to a friend: short, no markup.
static func share_text(rec: Dictionary) -> String:
	var out: PackedStringArray = []
	out.append(COPY.fill("postcard.share.head", {"head": headline(rec)}, "Spinheritance: {head}"))
	var day: String = daily_text(rec)
	if day != "":
		out.append(day)
	var n: int = int(rec.get("dungeons", 0))
	var bits: PackedStringArray = []
	bits.append(COPY.text("postcard.share.dungeons_one", "1 dungeon cleared") if n == 1 else COPY.fill("postcard.share.dungeons", {"n": n}, "{n} dungeons cleared"))
	var bosses: Array = rec.get("bosses", [])
	if not bosses.is_empty():
		bits.append(COPY.fill("postcard.bosses", {"bosses": ", ".join(PackedStringArray(bosses))}, "Bosses beaten: {bosses}"))
	bits.append(score_line(rec))
	out.append(" · ".join(bits))
	var items: Array = rec.get("items", [])
	var fresh: Array = rec.get("new", [])
	if not items.is_empty():
		var key: String = "postcard.share.items.home" if came_home(rec) else "postcard.share.items.lost"
		var fb: String = "Brought home {n} items, {new} of them new" if came_home(rec) else "Left {n} items behind, {new} of them new"
		out.append(COPY.fill(key, {"n": items.size(), "new": fresh.size()}, fb))
	var mt: String = moment_text(str(rec.get("moment", "")))
	if mt != "":
		out.append(COPY.fill("postcard.moment", {"moment": mt}, "Best moment: {moment}"))
	if DARES.shown and str(rec.get("dare", "")) != "" and bool(rec.get("dare_done", false)):
		out.append(COPY.fill("postcard.share.dare", {"dare": DARES.text_of(str(rec.get("dare", "")))}, "Did Grandpa's dare: {dare}"))
	return "\n".join(out)
