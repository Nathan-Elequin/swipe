extends RefCounted
## The one place the rank colours live. Minion is bronze, Elite is silver, Boss is gold.
## Items use the same three for Common, Uncommon and Rare. Every rim, glow, stamp and
## pip that shows a rank reads from here: preload this script, never copy the hex.

const MINION := Color("c08050")
const ELITE := Color("c5cdd8")
const BOSS := Color("e8c36a")

## Index 0 is rank 1 (Minion / Common).
const METALS := [MINION, ELITE, BOSS]


static func metal(tier: int) -> Color:
	if tier >= 3:
		return BOSS
	if tier == 2:
		return ELITE
	return MINION
