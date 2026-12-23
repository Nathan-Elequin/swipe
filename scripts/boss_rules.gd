extends RefCounted
## The rule each Boss breaks, said once per save in a short banner the first time that
## Boss is on the wheel. Pure: main.gd lists the Bosses it can see and what was said.
## The words are "boss_rule.<card id>" in data/player-copy.json, written from what the
## game does (the game beats the card text). The banner never holds the Spin.

const COPY := preload("res://scripts/player_copy.gd")

## Seconds the banner stays up. A rule takes longer to read than "Exact kill!".
## Wave 1: 50% longer than the old 2.8 s.
const HOLD_S := 4.2


static func copy_key(card_id: String) -> String:
	return "boss_rule.%s" % card_id


static func lesson_flag(card_id: String) -> String:
	return "boss_rule.%s" % card_id


static func line(card_id: String) -> String:
	if card_id == "":
		return ""
	return COPY.text(copy_key(card_id), "")


## seen: card ids of Bosses on the wheel right now, in seat order (hidden ones left out).
## said: card id -> true for Bosses whose banner this save already showed.
## Returns the first Boss due a banner, or "". A Boss with no line is never due.
static func due(seen: Array, said: Dictionary) -> String:
	for v in seen:
		var id: String = str(v)
		if id == "" or said.has(id):
			continue
		if line(id) == "":
			continue
		return id
	return ""
