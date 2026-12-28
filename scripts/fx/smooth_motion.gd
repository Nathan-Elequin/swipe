extends RefCounted
## Smooth easing for weighty travel: loot flyers, Will point tallies, Rest soup/rope.
## Durations stay the same — only the curve changes. Callers still honor Reduce Motion
## and game speed (Engine.time_scale / game_speed.gd). No scene ownership.

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const GAME_SPEED := preload("res://scripts/game_speed.gd")

## Travel along a path (flyers, climb wipe, hero walk, toss arcs).
const TRAVEL := Tween.TRANS_CUBIC
const TRAVEL_EASE := Tween.EASE_IN_OUT
## Settling into place (rise, float +N, fade-in).
const SETTLE := Tween.TRANS_QUAD
const SETTLE_OUT := Tween.EASE_OUT
const SETTLE_IN := Tween.EASE_IN
## Soft alpha / wipe fades.
const FADE := Tween.TRANS_SINE
const FADE_EASE := Tween.EASE_IN_OUT


## Apply travel easing to a Tween (or the last PropertyTweener when chained).
static func travel(tw: Variant) -> Variant:
	if tw == null:
		return null
	tw.set_trans(TRAVEL)
	tw.set_ease(TRAVEL_EASE)
	return tw


static func settle_out(tw: Variant) -> Variant:
	if tw == null:
		return null
	tw.set_trans(SETTLE)
	tw.set_ease(SETTLE_OUT)
	return tw


static func settle_in(tw: Variant) -> Variant:
	if tw == null:
		return null
	tw.set_trans(SETTLE)
	tw.set_ease(SETTLE_IN)
	return tw


static func fade(tw: Variant) -> Variant:
	if tw == null:
		return null
	tw.set_trans(FADE)
	tw.set_ease(FADE_EASE)
	return tw


## Manual 0..1 ease-in-out (smoothstep) for spark / path code that does not use Tweens.
static func ease_t(t: float) -> float:
	var u: float = clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## Wall-clock seconds under Animation Speed. Reduce Motion → 0 (caller snaps).
static func dur_s(host: Node, sec: float, game_speed: float = 1.0) -> float:
	if sec <= 0.0:
		return 0.0
	if host != null and JuiceUi.reduce_motion_enabled(host):
		return 0.0
	var speed: float = GAME_SPEED.clean(game_speed)
	if speed <= 0.01:
		speed = 1.0
	return sec / speed
