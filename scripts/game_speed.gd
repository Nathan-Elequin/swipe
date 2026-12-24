extends RefCounted
## No class_name on purpose: load it with preload, like the rest of the game, so it works
## before the editor has rebuilt its class list.
## Animation Speed / Fast Mode: Normal 1x (the game as it has always played), Fast 1.5x,
## or Turbo 2x. Persisted with the sound settings store.
##
## It multiplies the game's normal animation pace during combat, Spin, draft, Rest Area,
## and cabin cutscenes. Free cabin roam and the tutorial always run at the normal pace.
## Hold-to-fast-forward stacks on top during fight cascades, up to FF_CAP.

const STEPS: Array[float] = [1.0, 1.5, 2.0]
## Fast-forward is x3, but the total never passes this. Several cabin sequences treat an
## engine time scale of 4 or more as "skip the animation", so fights stay under it.
const FF_MULT := 3.0
const FF_CAP := 3.9

## Phases where Animation Speed shortens tweens / Spin. Tutorial still forces 1x.
const SPEED_PHASES: Array[String] = ["ready", "spinning", "fighting", "slaying", "draft", "rest"]


static func clean(mult: float) -> float:
	var best: float = STEPS[0]
	for s in STEPS:
		if absf(s - mult) < absf(best - mult):
			best = s
	return best


static func next(mult: float) -> float:
	var i: int = STEPS.find(clean(mult))
	return STEPS[(i + 1) % STEPS.size()]


## Player-facing step names for Settings (Normal / Fast / Turbo).
static func label(mult: float) -> String:
	var m: float = clean(mult)
	if is_equal_approx(m, 1.5):
		return "Fast 1.5x"
	if is_equal_approx(m, 2.0):
		return "Turbo 2x"
	return "Normal 1x"


## Short numeric label when a compact tag is enough (selftests / debug).
static func short_label(mult: float) -> String:
	var m: float = clean(mult)
	if is_equal_approx(m, roundf(m)):
		return "%dx" % int(roundf(m))
	return "%.1fx" % m


static func phase_uses_speed(phase: String) -> bool:
	return phase in SPEED_PHASES


## Engine time scale for a fight: `base` is the game's normal pace.
static func fight_scale(base: float, mult: float, fast_forward: bool) -> float:
	var s: float = base * clean(mult)
	if fast_forward:
		s = minf(s * FF_MULT, maxf(FF_CAP, base * FF_MULT))
	return s
