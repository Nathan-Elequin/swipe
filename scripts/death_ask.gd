extends RefCounted
class_name DeathAsk
## "This will kill you. Do it anyway?"
##
## Before a click that surely ends the run (an item whose HP cost is all the HP you have
## left, or a Take that will finish you) the game asks once. Settings can switch it off.
##
## Pure rules: no nodes. main.gd gathers the facts (item kind, the card it plays as, its
## ops, your HP, the incoming hit) and opens the question; scripts/ui/death_ask_card.gd is
## the card itself.

## HP an item takes from you for certain when used, before anything else it does.
## `played_id` is the card it plays as (an Echo Bell plays as the item it copied).
## `take_lethal` is true when Take would kill you right now (Scary Mask only bleeds then).
static func item_hp_cost(kind: String, played_id: String, ops: Dictionary, take_lethal: bool = false) -> int:
	if played_id == "arrow_head":
		return 2
	if played_id == "rust":
		return 1
	match kind:
		"exhaustion":
			return 2
		"blood_pact":
			return maxi(0, int(ops.get("n", 2)))
		"atk_both_neighbors":
			return maxi(1, int(ops.get("bleed", 1)))
		"player_flee_keep":
			return 1
		"scary_mask":
			return 1 if take_lethal else 0
	return 0


## True when losing `cost` HP leaves none.
static func kills(cost: int, hp: int) -> bool:
	return cost > 0 and hp > 0 and cost >= hp


## True when a Take of `incoming` (already after Block) ends the run.
static func take_kills(incoming: int, hp: int) -> bool:
	return incoming > 0 and hp > 0 and incoming >= hp
