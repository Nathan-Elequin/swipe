extends RefCounted
## Every state a monster on the wheel can be in, as one short line for its hover plate.
## Pure: main.gd hands in the seat and the two facts the seat may not carry yet.
## The words live in data/player-copy.json under "state.<key>".
## Poison and the Bounty Hunter's mark already have their own hover; they are not here.

const COPY := preload("res://scripts/player_copy.gd")

## Plate order: what switches the ability off first, then what changes the numbers.
const ORDER: Array[String] = ["silenced", "noped", "kissed", "immune", "fled_once", "fired_up", "commanded"]


## State keys for one seat, in plate order. `facts` may carry "silenced" and "noped"
## (main.gd keeps those in its own tables); without them the seat flags are used.
static func keys_for(s: Dictionary, facts: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if str(s.get("kind", "monster")) != "monster":
		return out
	var id: String = str(s.get("card_id", ""))
	var sil: bool = bool(facts.get("silenced", s.get("silenced", false)))
	var nope: bool = bool(facts.get("noped", s.get("noped", false)))
	if sil:
		out.append("silenced")
	elif nope:
		out.append("noped")
	if bool(s.get("kiss_lifelink", false)) and id != "wraith":
		out.append("kissed")
	if bool(s.get("immune_badge", false)):
		out.append("immune")
	if bool(s.get("fled_once", false)) and id == "commander":
		out.append("fled_once")
	if bool(s.get("rage_fire", false)):
		out.append("fired_up")
	if bool(s.get("cmd_buff", false)):
		out.append("commanded")
	return out


static func copy_key(state: String) -> String:
	return "state.%s" % state


static func line(state: String) -> String:
	return COPY.text(copy_key(state), "")


static func lines_for(s: Dictionary, facts: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	for k in keys_for(s, facts):
		var t: String = line(k)
		if t != "":
			out.append(t)
	return out
