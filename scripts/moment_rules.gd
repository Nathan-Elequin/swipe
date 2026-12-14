extends RefCounted
## When a fight earns a "moment" banner. Pure rules, loaded with preload.
##
## The four moments: an exact kill, a big overkill, fully blocking a Boss, and clearing
## a dungeon on the last heart. main.gd shows at most one per fight.

## An exact kill only counts against a monster with at least this much HP left, so
## finishing off a 1-HP monster with a 1-damage poke is not a "moment".
const EXACT_MIN_HP := 4
## Damage past what was needed before it counts as a big overkill.
const OVERKILL_MIN_EXCESS := 5
const BOSS_RANK := 3


## "exact", "overkill" or "" for one hit of `dmg` on a monster with `hp_before` HP.
static func kill_kind(hp_before: int, dmg: int) -> String:
	if hp_before <= 0 or dmg < hp_before:
		return ""
	if dmg == hp_before:
		return "exact" if hp_before >= EXACT_MIN_HP else ""
	return "overkill" if dmg - hp_before >= OVERKILL_MIN_EXCESS else ""


## True when a Boss swing with real Attack was stopped entirely by Block.
static func boss_blocked(rank: int, attack: int, incoming: int, pierce: bool, block_before: int) -> bool:
	return rank >= BOSS_RANK and attack > 0 and incoming == 0 and not pierce and block_before > 0


static func last_heart_clear(hp: int) -> bool:
	return hp == 1


static func copy_key(kind: String) -> String:
	return "moment." + kind


static func fallback(kind: String) -> String:
	match kind:
		"exact":
			return "Exact!"
		"overkill":
			return "Overkill!"
		"boss_blocked":
			return "Boss blocked!"
		"last_heart":
			return "Cleared on your last heart!"
	return ""
