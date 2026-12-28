extends RefCounted
class_name DeathAsk
## Pure lethal math for Slice 3 passive danger badges (wheel skulls, Take glow, item glow).
##
## The confirmation modal was removed: a lethal Take or self-HP-cost item executes on the
## first click and Undo covers mistakes. main.gd still calls item_hp_cost / kills /
## take_kills to light badges. scripts/ui/death_ask_card.gd is unused at runtime.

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
