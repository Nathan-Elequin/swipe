extends RefCounted
## Pure helpers for Grandpa's Will mid-run strip: which notch the bar faces, leftover
## share after a seal, waiting-to-open pips, and where "you are here" sits on the full road.
## No scene. Runtime code may preload this; never preload scripts/dev/*.

const MODEL := preload("res://scripts/ui/unlock_reveal_model.gd")


## How far `points` sit along the plan as a notch count (0..plan.size()), with a fraction
## inside the open notch.
static func points_k(plan: Array, points: int) -> float:
	if plan.is_empty():
		return 0.0
	var pts: int = maxi(0, points)
	if pts >= int(plan[plan.size() - 1]["at"]):
		return float(plan.size())
	for i in plan.size():
		var notch: Dictionary = plan[i]
		var cost: int = maxi(1, int(notch.get("cost", 1)))
		var at: int = int(notch.get("at", 0))
		var from: int = at - cost
		if pts < at:
			return float(i) + clampf(float(pts - from) / float(cost), 0.0, 1.0)
	return float(plan.size())


## Bar share (0..1+) toward notch `cursor` (0-based). Values above 1 mean the bar is full
## and leftover points belong on the next notch after a rollover.
static func share_toward(plan: Array, points: int, cursor: int) -> float:
	if cursor < 0 or cursor >= plan.size():
		return 1.0
	var notch: Dictionary = plan[cursor]
	var cost: int = maxi(1, int(notch.get("cost", 1)))
	var at: int = int(notch.get("at", 0))
	var from: int = at - cost
	return float(points - from) / float(cost)


## Leftover share on the notch after `cursor` once that seal is pressed (points past `at`).
## 0 when points have not reached the seal, or when there is no next notch.
static func leftover_share(plan: Array, points: int, cursor: int) -> float:
	if cursor < 0 or cursor >= plan.size():
		return 0.0
	var at: int = int(plan[cursor].get("at", 0))
	if points < at:
		return 0.0
	var next_i: int = cursor + 1
	if next_i >= plan.size():
		return 1.0 if points >= at else 0.0
	return clampf(share_toward(plan, points, next_i), 0.0, 1.0)


## Notches whose point gate is met (`at <= points`) but that home has not opened yet
## (`i >= shown`). These draw the waiting-to-open pips.
static func waiting_count(plan: Array, points: int, shown: int) -> int:
	var n := 0
	var start: int = clampi(shown, 0, plan.size())
	for i in range(start, plan.size()):
		if int(plan[i].get("at", 0)) <= points:
			n += 1
		else:
			break
	return n


## Notches crossed while points move from `from_points` (exclusive) to `to_points`
## (inclusive), starting at in-run cursor `teased`. Does not advance `shown`.
static func crossed_notches(plan: Array, from_points: int, to_points: int, teased: int) -> Array:
	var out: Array = []
	if to_points <= from_points:
		return out
	var i: int = clampi(teased, 0, plan.size())
	while i < plan.size():
		var at: int = int(plan[i].get("at", 0))
		if at > from_points and at <= to_points:
			out.append({"index": i, "notch": plan[i]})
			i += 1
			continue
		break
	return out


## Where the true point total sits on the full-road strip (0..1), using the Unlock Reveal
## timeline's equal-area stretches.
static func road_marker(plan: Array, points: int, names: Dictionary) -> Dictionary:
	var tl: Dictionary = MODEL.timeline(plan, maxi(0, plan.size() - 1), names) if not plan.is_empty() else {}
	## `timeline(shown_i)` marks open through shown_i; for the thin road we want every
	## stretch drawn, with the marker at the live point total.
	if plan.is_empty():
		return {"timeline": {}, "k": 0.0, "share": 0.0}
	## Rebuild segments with open flags from points alone for colour stretches; marker uses k.
	var k: float = points_k(plan, points)
	var share: float = MODEL.share_at(tl.get("segments", []), k)
	return {"timeline": tl, "k": k, "share": share}
