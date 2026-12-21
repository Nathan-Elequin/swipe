extends RefCounted
## Forced item uses (Oligarch's Wealth Tax) must never end the run.
##
## Nathan, 2026-12-20: "Oligarch will never select an item that would immediately
## kill you." Oligarch picks a random item each Spin; an item whose use would drop
## you to 0 HP is left out. If every item would kill, Oligarch picks none.
##
## Pure rules: no nodes, no catalog. main.gd gathers the facts for one item
## (which card it plays as, its ops, whether Scary Mask is facing lethal damage)
## and asks here.

## HP a use of this item costs you, as far as the game can know before the click.
## A coin flip that may cost HP counts as costing it (never gamble the run).
## `played_id` is the card the use plays as (Echo Bell resolves to what it copied).
static func self_hp_cost(played_id: String, kind: String, ops: Dictionary, facts: Dictionary = {}) -> int:
	match played_id:
		"arrow_head":
			return 2
		"rust":
			return 1
		"exhaustion":
			return 2
		"scary_mask":
			return 1 if bool(facts.get("scary_lethal", false)) else 0
	match kind:
		"blood_pact":
			return int(ops.get("n", 2))
		"blk_coin_keep":
			return int(ops.get("hp", 2))
		"atk_both_neighbors":
			return maxi(1, int(ops.get("bleed", 1)))
		"player_flee_keep":
			return 1
		"exhaustion":
			return 2
	if bool(facts.get("arrow_head", false)):
		return 2
	return 0


## True when using it would end the run: the HP cost reaches 0 HP, or a Toll in hand
## sits at 1 (every counted item use ticks Toll, and Toll at 0 kills).
static func would_kill(cost: int, hp: int, toll_at_one: bool) -> bool:
	if toll_at_one:
		return true
	return cost > 0 and cost >= hp

