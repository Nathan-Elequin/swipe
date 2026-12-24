extends RefCounted
## What the next Spin does to the player for certain, whichever monster it lands on.
##
## Only the first Spin of a dungeon is pressed by hand; every later one starts by itself
## after a fight. So these are the things a player can no longer check before they happen.
## Pure: no scene needed. main.gd shows the line and holds the automatic Spin when it
## would take the last HP; the Spin hover (scripts/fx/hover_telegraph.gd) reads the same
## facts for its marks. Anything that depends on WHICH monster the wheel lands on is not
## certain and does not belong here.

const COPY := preload("res://scripts/player_copy.gd")

const SCROLL := "cursed_scroll"
const EGG := "spider_egg"
const POTION := "healing_potion"
const PACEMAKER := "pacemaker"
## Monsters that act on every Spin from any seat.
const SEAT_IDS: Array[String] = ["speed_demon", "plague_doctor", "spider_queen", "oligarch"]
## Never picked by Oligarch.
const NEVER_FORCED := "tithe_lantern"
## What the potion heals when it saves you.
const POTION_HP := 4


## A monster whose ability is switched off. Wand of Nope is left out on purpose: it
## ends at the start of any Spin, before these effects fire.
static func silenced(m: Dictionary) -> bool:
	if bool(m.get("silenced", false)):
		return true
	if bool(m.get("quiet_bell", false)) or bool(m.get("quiet", false)):
		return true
	if bool(m.get("kiss_lifelink", false)) and str(m.get("card_id", "")) != "wraith":
		return true
	return false


static func acting(m: Dictionary) -> bool:
	return str(m.get("kind", "")) == "monster" and int(m.get("hp", 0)) > 0 and not silenced(m)


static func seats_of(wheel: Array, card_id: String) -> Array:
	var out: Array = []
	for i in range(wheel.size()):
		var m = wheel[i]
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("card_id", "")) != card_id:
			continue
		if not acting(m):
			continue
		out.append(i)
	return out


static func hand_uids(hotbar: Array, card_id: String) -> Array:
	var out: Array = []
	for it in hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != card_id:
			continue
		if bool(it.get("spent", false)):
			continue
		out.append(int(it.get("uid", -1)))
	return out


## Returns:
##   poison: int         HP your own Poison takes on this Spin
##   scroll_uids: Array  each Cursed Scroll in hand takes 1 HP
##   hp_loss: int        the two above added up
##   hp_after: int       HP left once they are paid (Pacemaker and the potion counted)
##   lethal: bool        they take the last HP with no potion to save you
##   seats: Dictionary   card id -> seats, for each of SEAT_IDS that is alive and not silenced
##   poison_gain: int    Poison handed to you on this Spin (Speed Demon, Plague Doctor); it bites on the Spin after
##   eggs: int           Spider Eggs handed to you
##   forced: bool        Oligarch will play one of your items
## Leave hp at 0 when only the marks are wanted; lethal is then always false.
static func facts(wheel: Array, hotbar: Array, player_poison: int, moves_left: int, hp: int = 0, hp_max: int = 6) -> Dictionary:
	var poison: int = maxi(0, player_poison)
	var scroll_uids: Array = hand_uids(hotbar, SCROLL)
	var seats: Dictionary = {}
	for id in SEAT_IDS:
		var found: Array = seats_of(wheel, id)
		if not found.is_empty():
			seats[id] = found
	## Speed Demon turns the Moves you hold into Poison, then gives 2 Moves, one Demon at a time.
	var gain: int = 0
	var moves: int = maxi(0, moves_left)
	for _seat in seats.get("speed_demon", []):
		gain += moves
		moves += 2
	gain += (seats.get("plague_doctor", []) as Array).size()
	var playable: int = 0
	for it in hotbar:
		if typeof(it) != TYPE_DICTIONARY or bool(it.get("spent", false)):
			continue
		if str(it.get("card_id", "")) == NEVER_FORCED:
			continue
		playable += 1
	## Same order as the Spin itself: Poison first, then each Scroll.
	var hits: Array = []
	if poison > 0:
		hits.append(poison)
	for _uid in scroll_uids:
		hits.append(1)
	var left: int = hp
	var lethal: bool = false
	if hp > 0:
		var potions: int = hand_uids(hotbar, POTION).size()
		var pacemaker: bool = not hand_uids(hotbar, PACEMAKER).is_empty()
		for hit in hits:
			left = maxi(0, left - int(hit))
			## Pacemaker gives 1 back after a hit of exactly 2 that did not finish you.
			if left > 0 and int(hit) == 2 and pacemaker:
				left = mini(hp_max, left + 1)
			if left > 0:
				continue
			if potions <= 0:
				lethal = true
				break
			potions -= 1
			left = mini(hp_max, POTION_HP)
	return {
		"poison": poison,
		"scroll_uids": scroll_uids,
		"hp_loss": poison + scroll_uids.size(),
		"hp_after": left,
		"lethal": lethal,
		"seats": seats,
		"poison_gain": gain,
		"eggs": (seats.get("spider_queen", []) as Array).size(),
		"forced": seats.has("oligarch") and playable > 0,
	}


## True when there is anything to say about the next Spin.
static func has_news(f: Dictionary) -> bool:
	return int(f.get("hp_loss", 0)) > 0 or int(f.get("poison_gain", 0)) > 0 or int(f.get("eggs", 0)) > 0 or bool(f.get("forced", false))


## The strip's one line, or "" with nothing to say. `name_of` turns a card id into the
## name the player knows it by. Every word comes from data/player-copy.json.
static func line(f: Dictionary, name_of: Callable) -> String:
	if not has_news(f):
		return ""
	var hurts := PackedStringArray()
	var poison: int = int(f.get("poison", 0))
	if poison > 0:
		hurts.append(COPY.fill("next_spin.poison", {"n": poison}))
	var scrolls: int = (f.get("scroll_uids", []) as Array).size()
	if scrolls > 0:
		hurts.append(COPY.fill("next_spin.item", {"name": str(name_of.call(SCROLL)), "n": scrolls}))
	var later := PackedStringArray()
	var gain: int = int(f.get("poison_gain", 0))
	if gain > 0:
		later.append(COPY.fill("next_spin.gain_poison", {"n": gain}))
	var eggs: int = int(f.get("eggs", 0))
	if eggs > 0:
		later.append(COPY.fill("next_spin.gain_item", {"name": str(name_of.call(EGG)), "n": eggs}))
	if bool(f.get("forced", false)):
		later.append(COPY.fill("next_spin.forced", {"name": str(name_of.call("oligarch"))}))
	var out: String = COPY.text("next_spin.lead")
	if hurts.is_empty():
		return "%s %s." % [out, ", ".join(later)]
	var total_key: String = "next_spin.total_last" if bool(f.get("lethal", false)) else "next_spin.total"
	out = "%s %s. %s" % [out, ", ".join(hurts), COPY.fill(total_key, {"n": int(f.get("hp_loss", 0))})]
	if not later.is_empty():
		out = "%s %s" % [out, COPY.fill("next_spin.then", {"list": ", ".join(later)})]
	return out
