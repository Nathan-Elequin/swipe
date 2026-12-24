extends RefCounted
## The last few things that changed the player's HP, kept as plain facts, and the short
## sentences the defeat screen shows from them ("Mimic hit you for 5. 1 HP left.").
##
## Pure: no scene needed. main.gd tells it about each HP change at the handful of places
## HP really changes; the fight log is a different thing and is not read here.
## Loaded with preload (no class_name), like the rest of the game.
##
## One fact:
##   kind: String  "hit" (a monster's Attack), "link" (a monster moved your HP),
##                 "poison", "item" (an item's own HP cost), "curse",
##                 "heal", "other" (nobody said why)
##   who: String   the monster's or item's name ("" for poison and other)
##   n: int        HP lost (or gained, for heal)
##   hp: int       HP after
##   atk: int      hit only: the Attack before Block
##   blk: int      hit only: Block held before the hit
##   pierce: bool  hit only: the Attack ignored Block
##
## Every sentence is a row in data/player-copy.json (keys defeat.recap.*).

const COPY := preload("res://scripts/player_copy.gd")
const KEEP := 8
const SHOWN := 5

var facts: Array = []


## --- Causes (what main.gd hands to note_loss). ---

static func by_monster(name: String, atk: int = 0, blk_before: int = 0, pierce: bool = false) -> Dictionary:
	return {"kind": "hit", "who": name.strip_edges(), "atk": atk, "blk": blk_before, "pierce": pierce}


static func by_link(name: String) -> Dictionary:
	return {"kind": "link", "who": name.strip_edges()}


static func by_item(name: String) -> Dictionary:
	return {"kind": "item", "who": name.strip_edges()}


static func by_curse(name: String) -> Dictionary:
	return {"kind": "curse", "who": name.strip_edges()}


static func by_poison() -> Dictionary:
	return {"kind": "poison", "who": ""}


## --- Recording. ---

func clear() -> void:
	facts.clear()


## An HP loss. `cause` is one of the by_* dictionaries; empty means nobody said why.
## `amount` is the number the player saw (the hit's size, the Poison count), which can
## be more than the HP that was left. `atk` and `blk_before` fill in a hit's details
## when the cause did not carry them.
func note_loss(cause: Dictionary, amount: int, hp_after: int, atk: int = 0, blk_before: int = 0) -> void:
	if amount <= 0:
		return
	var f: Dictionary = cause.duplicate()
	var kind: String = str(f.get("kind", ""))
	if kind == "" or kind == "heal" or (str(f.get("who", "")) == "" and kind != "poison"):
		f = {"kind": "other", "who": ""}
	elif kind == "hit":
		if int(f.get("atk", 0)) <= 0:
			f["atk"] = atk if atk > 0 else amount
		if int(f.get("blk", 0)) <= 0:
			f["blk"] = blk_before
	f["n"] = amount
	f["hp"] = maxi(0, hp_after)
	_push(f)


func note_heal(who: String, gained: int, hp_after: int) -> void:
	if gained <= 0:
		return
	_push({"kind": "heal", "who": who.strip_edges(), "n": gained, "hp": hp_after})


func _push(f: Dictionary) -> void:
	facts.append(f)
	while facts.size() > KEEP:
		facts.pop_front()


## For Undo: a copy to keep, and putting one back. A missing copy empties the list.
func snapshot() -> Array:
	return facts.duplicate(true)


func restore(saved: Variant) -> void:
	facts.clear()
	if typeof(saved) != TYPE_ARRAY:
		return
	for f in saved as Array:
		if typeof(f) == TYPE_DICTIONARY:
			facts.append((f as Dictionary).duplicate(true))


## --- Reading. ---

## The fact that took the last HP, or {} when the list does not end on one.
func killer() -> Dictionary:
	if facts.is_empty():
		return {}
	var f: Dictionary = facts[facts.size() - 1]
	if str(f.get("kind", "")) == "heal" or int(f.get("hp", 1)) > 0:
		return {}
	return f


## True when the killing fact names its cause, so the headline can blame it.
func knows_killer() -> bool:
	var k: Dictionary = killer()
	return not k.is_empty() and str(k.get("kind", "other")) != "other"


## Up to five sentences, oldest first. When the list ends on the killing fact, that
## sentence is last and worded as the end (no "HP left").
func lines() -> Array[String]:
	var out: Array[String] = []
	var from: int = maxi(0, facts.size() - SHOWN)
	var k: Dictionary = killer()
	for i in range(from, facts.size()):
		var f: Dictionary = facts[i]
		var t: String = sentence(f, not k.is_empty() and i == facts.size() - 1)
		if t != "":
			out.append(t)
	return out


## True when the last of lines() is the killing sentence.
func ends_on_killer() -> bool:
	return not killer().is_empty() and not lines().is_empty()


static func sentence(f: Dictionary, last_one: bool = false) -> String:
	var kind: String = str(f.get("kind", "other"))
	var vars := {"who": str(f.get("who", "")), "n": int(f.get("n", 0)), "hp": int(f.get("hp", 0)), "hit": int(f.get("atk", 0))}
	var key := "defeat.recap.other"
	match kind:
		"hit":
			var blk: int = int(f.get("blk", 0))
			if bool(f.get("pierce", false)) and blk > 0:
				## Says it all in both cases; there is no room for "HP left" as well.
				return COPY.fill("defeat.recap.hit_pierce", vars).strip_edges()
			if blk > 0 and int(f.get("atk", 0)) > int(f.get("n", 0)):
				return COPY.fill("defeat.recap.hit_block", vars).strip_edges()
			key = "defeat.recap.hit"
		"link":
			key = "defeat.recap.link"
		"poison":
			key = "defeat.recap.poison"
		"item":
			key = "defeat.recap.item"
		"curse":
			return COPY.fill("defeat.recap.curse", vars).strip_edges()
		"heal":
			return COPY.fill("defeat.recap.heal" if vars["who"] != "" else "defeat.recap.heal_plain", vars).strip_edges()
	if last_one:
		key += "_last"
	return COPY.fill(key, vars).strip_edges()


## Who the headline should blame ("Poison", "Your own Arrow Head", "Dragon"), or ""
## when the killing fact is unknown and the old wording should stand.
func blame() -> String:
	if not knows_killer():
		return ""
	var k: Dictionary = killer()
	var who: String = str(k.get("who", ""))
	match str(k.get("kind", "")):
		"poison":
			return COPY.text("defeat.recap.blame.poison").strip_edges()
		"item":
			return COPY.fill("defeat.recap.blame.item", {"who": who}).strip_edges()
		"curse":
			return COPY.fill("defeat.recap.blame.curse", {"who": who}).strip_edges()
	return who


## Compact Enter-the-Gungeon stamp label: the last hit's short name (no "Your own" /
## "The … curse" dressing). Empty when the killing fact is unknown.
func stamp_label() -> String:
	if not knows_killer():
		return ""
	var k: Dictionary = killer()
	var who: String = str(k.get("who", "")).strip_edges()
	match str(k.get("kind", "")):
		"poison":
			return COPY.text("defeat.recap.blame.poison").strip_edges()
		"item", "curse", "hit", "link":
			return who
		_:
			return who


## Kind for the corner stamp art: monster | poison | item | curse | other.
func stamp_kind() -> String:
	if not knows_killer():
		return "other"
	var kind: String = str(killer().get("kind", "other"))
	if kind == "hit" or kind == "link":
		return "monster"
	return kind if kind != "" else "other"


## What is sent with the "Was that fair?" answer. `fallback_cause` is the monster being
## faced, used when the killing fact is unknown.
func fair_props(answer: String, area: String, dungeon: int, fallback_cause: String = "") -> Dictionary:
	var k: Dictionary = killer()
	var kind: String = str(k.get("kind", "unknown")) if not k.is_empty() else "unknown"
	var cause: String = str(k.get("who", ""))
	if kind == "poison":
		cause = "Poison"
	elif kind == "other" or kind == "unknown":
		kind = "unknown"
		cause = fallback_cause
	return {
		"answer": answer,
		"cause": cause,
		"cause_kind": kind,
		"amount": int(k.get("n", 0)),
		"area": area,
		"dungeon": dungeon,
	}
