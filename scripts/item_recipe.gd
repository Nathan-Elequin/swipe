extends RefCounted
## The small ability vocabulary. An item whose behaviour is a "recipe" is a short list of
## plain steps, written in the catalog, and needs no code of its own:
##
##   "ops": {"kind": "recipe", "steps": [{"do": "attack", "n": 3}, {"do": "block", "n": 2}], "keep": true}
##
## The verbs: "attack" (hit the monster facing you), "block" (gain Block), "heal"
## (gain HP), "draw" (draw an item; last step only, and not with Keep, because the item
## leaves your hand first to make room). "keep": true puts the item back in your hand
## after the fight, like any other Keep item. Steps run in order. If an Attack ends the
## fight, the steps after it do not happen.
## Pure rules, loaded with preload. tools/new_card.py --recipe writes these.

const VERBS := ["attack", "block", "heal", "draw"]
const MAX_STEPS := 4
const MAX_N := 12


static func is_recipe(ops: Dictionary) -> bool:
	return str(ops.get("kind", "")) == "recipe"


## The steps that can be carried out, in order. Anything malformed is left out (and
## reported by problems()), so a bad card does less, never something strange.
static func steps(ops: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = ops.get("steps", [])
	if typeof(raw) != TYPE_ARRAY:
		return out
	for s in raw:
		if typeof(s) != TYPE_DICTIONARY or out.size() >= MAX_STEPS:
			continue
		var verb: String = str((s as Dictionary).get("do", ""))
		if not VERBS.has(verb):
			continue
		var n: int = clampi(int((s as Dictionary).get("n", 1)), 1, MAX_N)
		out.append({"do": verb, "n": n})
	return out


static func keeps(ops: Dictionary) -> bool:
	return bool(ops.get("keep", false)) and not has_verb(ops, "draw")


static func has_verb(ops: Dictionary, verb: String) -> bool:
	for s in steps(ops):
		if str(s["do"]) == verb:
			return true
	return false


## The number of the first Attack step, or -1 when the recipe never attacks.
static func attack_n(ops: Dictionary) -> int:
	for s in steps(ops):
		if str(s["do"]) == "attack":
			return int(s["n"])
	return -1


## The first step, for the number on the card's badge: {"badge": "ATK"|"BLK"|"HEAL", "n": 3}.
static func headline(ops: Dictionary) -> Dictionary:
	for s in steps(ops):
		match str(s["do"]):
			"attack":
				return {"badge": "ATK", "n": int(s["n"])}
			"block":
				return {"badge": "BLK", "n": int(s["n"])}
			"heal":
				return {"badge": "HEAL", "n": int(s["n"])}
	return {"badge": "HEAL", "n": 0}


## Where the item's effect flies to: the same answer an attack, block or heal item gives.
static func fx_kind(ops: Dictionary) -> String:
	match str(headline(ops).get("badge", "")):
		"ATK":
			return "atk"
		"BLK":
			return "blk"
	return "heal"


## What is wrong with a recipe, in plain words. Empty when it is fine.
static func problems(ops: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var raw: Variant = ops.get("steps", null)
	if typeof(raw) != TYPE_ARRAY or (raw as Array).is_empty():
		out.append("it has no steps")
		return out
	var list: Array = raw
	if list.size() > MAX_STEPS:
		out.append("it has more than %d steps" % MAX_STEPS)
	for i in list.size():
		var s: Variant = list[i]
		if typeof(s) != TYPE_DICTIONARY:
			out.append("step %d is not a step" % (i + 1))
			continue
		var verb: String = str((s as Dictionary).get("do", ""))
		if not VERBS.has(verb):
			out.append("step %d uses '%s', which is not one of: %s" % [i + 1, verb, ", ".join(PackedStringArray(VERBS))])
			continue
		var n: int = int((s as Dictionary).get("n", 1))
		if n < 1 or n > MAX_N:
			out.append("step %d's number must be 1 to %d" % [i + 1, MAX_N])
		if verb == "draw" and i != list.size() - 1:
			out.append("'draw' must be the last step")
		if verb == "draw" and bool(ops.get("keep", false)):
			out.append("'draw' cannot be on a Keep item")
	return out


## The recipe in card words: "3 Attack. Gain 2 Block. Keep." For checking card text.
static func words(ops: Dictionary) -> String:
	var parts: PackedStringArray = []
	for s in steps(ops):
		var n: int = int(s["n"])
		match str(s["do"]):
			"attack":
				parts.append("%d Attack." % n)
			"block":
				parts.append("Gain %d Block." % n)
			"heal":
				parts.append("Heal %d." % n)
			"draw":
				parts.append("Draw an Item." if n == 1 else "Draw %d Items." % n)
	if keeps(ops):
		parts.append("Keep.")
	return " ".join(parts)
