extends RefCounted
## One costly way out: spend 2 Moves to send the monster you face to the bottom of the
## dungeon deck, without a fight.
##
## It is always there and it always hurts. The monster is not Defeated and not blocked:
## no loot, no kill triggers. It keeps its wounds and comes back when the deck reaches
## it, so a Boss sent away still has to be faced before the dungeon is clear.
##
## Pure rules: no nodes, no catalog. main.gd gathers the facts, moves the monster with
## the same code Catapult's Eject uses, and shows the button.

const COST := 2

## Why the way out is closed. OK means it is open.
const OK := ""
const WHY_NOT_FACING := "not_facing" ## no living enemy in front of you, or the game is busy
const WHY_MOVES := "moves"           ## fewer than COST Moves
const WHY_DECK := "deck"             ## the deck is empty, so the monster has nowhere to go


## facts:
##   facing: bool   a living monster faces you, its hit is not taken yet, nothing else is going on
##   moves: int     Moves left
##   deck: int      cards left in the dungeon deck
## Returns OK, or the first reason it cannot be used.
static func why_not(facts: Dictionary) -> String:
	if not bool(facts.get("facing", false)):
		return WHY_NOT_FACING
	if int(facts.get("moves", 0)) < COST:
		return WHY_MOVES
	if int(facts.get("deck", 0)) <= 0:
		return WHY_DECK
	return OK


static func can_use(facts: Dictionary) -> bool:
	return why_not(facts) == OK


static func moves_after(moves: int) -> int:
	return maxi(0, moves - COST)


## The deck once `card` has been sent away: every card that was there, in order, then
## `card` last. The top of the deck is the front of the array.
static func deck_after(deck: Array, card: Variant) -> Array:
	var out: Array = deck.duplicate()
	out.append(card)
	return out


## What using it does, or {"ok": false, "why": ...} when it is closed.
## `card` is the faced monster as a deck card (its id, HP, Attack and poison).
static func result(facts: Dictionary, deck: Array, card: Variant) -> Dictionary:
	var why: String = why_not(facts)
	if why != OK:
		return {"ok": false, "why": why}
	return {
		"ok": true,
		"moves": moves_after(int(facts.get("moves", 0))),
		"deck": deck_after(deck, card),
		"defeated": false,
		"loot": false,
		"attacks": false,
	}


## Copy key for the hover line, by reason.
static func tip_key(why: String) -> String:
	match why:
		WHY_MOVES:
			return "combat.way_out_no_moves"
		WHY_DECK:
			return "combat.way_out_no_deck"
	return "combat.way_out_tip"


## Nib's one-time lesson: the first time the way out is open and the hit on show would
## end the run.
##   said: bool   the lesson was already given on this save
##   hit: int     what the faced monster will do to you after Block
##   hp: int
## plus the facts of why_not.
static func lesson_due(facts: Dictionary) -> bool:
	if bool(facts.get("said", false)):
		return false
	if not can_use(facts):
		return false
	var hit: int = int(facts.get("hit", 0))
	return hit > 0 and hit >= int(facts.get("hp", 1))
