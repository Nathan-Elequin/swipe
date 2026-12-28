extends RefCounted
## Domino-beat On-Spin chain choreography helpers.
## First-time readable anticipation → arc; repeats stay snappy.
## Pure RefCounted — no nodes. Main owns FX nodes and cleanup.
## Rising pitch lives on AudioFx.spin_chain_* (compatible with Slice 7 / PR #1046).

## Anticipation pulse before the source→target arc (game seconds).
const ANTICIPATE_FIRST_S := 0.11
const ANTICIPATE_REPEAT_S := 0.045
## Soft glow linger after the pulse peaks (still part of the beat).
const ANTICIPATE_GLOW_FRAC := 0.55


## Seconds to hold the source anticipation pulse. 0 under Reduce Motion.
static func anticipate_s(familiar: bool, reduce_motion: bool) -> float:
	if reduce_motion:
		return 0.0
	return ANTICIPATE_REPEAT_S if familiar else ANTICIPATE_FIRST_S


## Pitch multiplier for chain step index n (0-based). Matches AudioFx ladder: 2^(n/12).
static func pitch_mul_for_step(step: int) -> float:
	var n: int = maxi(0, mini(step, 12))
	return pow(2.0, float(n) / 12.0)


## True when a 3-step chain should still feel sequential on the repeat path:
## each step keeps a non-zero pause/travel/anticipate so beats do not collapse.
static func repeat_keeps_beats(pause_s: float, travel_s: float, anticipate_s_v: float) -> bool:
	return pause_s > 0.0 and travel_s > 0.0 and anticipate_s_v > 0.0
