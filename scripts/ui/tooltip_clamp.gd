extends RefCounted
class_name TooltipClamp
## Keeps a tooltip inside the 32px screen margin, off the hovered control, and off the log.


const SAFE := 32.0


static func bounds(vp: Vector2) -> Rect2:
	return Rect2(SAFE, SAFE, maxf(8.0, vp.x - SAFE * 2.0), maxf(8.0, vp.y - SAFE * 2.0))


static func place(vp: Vector2, sz: Vector2, candidates: Array, blocks: Array) -> Vector2:
	var box := bounds(vp)
	for c in candidates:
		if typeof(c) != TYPE_VECTOR2:
			continue
		var fitted: Vector2 = _fit(c, sz, box, blocks)
		if fitted.x < 100000.0:
			return fitted
	var fallback := Vector2.ZERO
	if candidates.size() > 0 and typeof(candidates[0]) == TYPE_VECTOR2:
		fallback = candidates[0]
	var pos := _clamp(fallback, sz, box)
	for b in blocks:
		if typeof(b) != TYPE_RECT2:
			continue
		var br: Rect2 = b
		if br.size.x < 1.0 or br.size.y < 1.0:
			continue
		var tip := Rect2(pos, sz)
		if not tip.intersects(br):
			continue
		var options: Array = [
			Vector2(br.position.x - sz.x - 12.0, pos.y),
			Vector2(br.end.x + 12.0, pos.y),
			Vector2(pos.x, br.position.y - sz.y - 12.0),
			Vector2(pos.x, br.end.y + 12.0),
		]
		var moved := false
		for opt in options:
			var trial: Vector2 = _fit(opt, sz, box, blocks)
			if trial.x < 100000.0:
				pos = trial
				moved = true
				break
		if not moved:
			pos = _clamp(Vector2(br.position.x - sz.x - 12.0, pos.y), sz, box)
	return pos


static func _fit(pos: Vector2, sz: Vector2, box: Rect2, blocks: Array) -> Vector2:
	var p := _clamp(pos, sz, box)
	var tip := Rect2(p, sz)
	if tip.end.x > box.end.x + 0.5 or tip.end.y > box.end.y + 0.5:
		return Vector2(INF, INF)
	if tip.position.x < box.position.x - 0.5 or tip.position.y < box.position.y - 0.5:
		return Vector2(INF, INF)
	for b in blocks:
		if typeof(b) != TYPE_RECT2:
			continue
		var br: Rect2 = b
		if br.size.x < 1.0 or br.size.y < 1.0:
			continue
		if tip.intersects(br):
			return Vector2(INF, INF)
	return p


static func _clamp(pos: Vector2, sz: Vector2, box: Rect2) -> Vector2:
	return Vector2(
		clampf(pos.x, box.position.x, maxf(box.position.x, box.end.x - sz.x)),
		clampf(pos.y, box.position.y, maxf(box.position.y, box.end.y - sz.y))
	)


## Wave 3 rule (Nathan, 2026-12-26): a tooltip never covers the card it explains. It may
## cover other cards or the wheel to manage that. `own` is the list of rects it must stay
## off (the card, and for a keyword stack the plate it hangs from). Returns `pos` when it
## is already clear; otherwise the nearest seat beside one of those rects that is clear of
## all of them and inside the screen. With no clear seat at all, the one covering least.
static func keep_off(vp: Vector2, pos: Vector2, sz: Vector2, own: Array, gap: float = 12.0, margin: float = 8.0) -> Vector2:
	var rects: Array = []
	for o in own:
		if typeof(o) == TYPE_RECT2 and (o as Rect2).size.x >= 1.0 and (o as Rect2).size.y >= 1.0:
			rects.append(o)
	if rects.is_empty() or cover_area(Rect2(pos, sz), rects) <= 0.0:
		return pos
	var box := Rect2(margin, margin, maxf(8.0, vp.x - margin * 2.0), maxf(8.0, vp.y - margin * 2.0))
	var seats: Array = []
	for r0 in rects:
		var r: Rect2 = r0
		for y in [pos.y, r.position.y, r.end.y - sz.y, r.get_center().y - sz.y * 0.5]:
			seats.append(Vector2(r.position.x - gap - sz.x, y))
			seats.append(Vector2(r.end.x + gap, y))
		for x in [pos.x, r.position.x, r.end.x - sz.x, r.get_center().x - sz.x * 0.5]:
			seats.append(Vector2(x, r.position.y - gap - sz.y))
			seats.append(Vector2(x, r.end.y + gap))
	var best: Vector2 = pos
	var best_cover: float = cover_area(Rect2(pos, sz), rects)
	var best_far: float = 0.0
	for s0 in seats:
		var s: Vector2 = _clamp(s0, sz, box)
		var cover: float = cover_area(Rect2(s, sz), rects)
		var far: float = s.distance_squared_to(pos)
		if cover < best_cover - 0.5 or (absf(cover - best_cover) <= 0.5 and best_cover <= 0.0 and far < best_far):
			best = s
			best_cover = cover
			best_far = far
	return best


static func cover_area(tip: Rect2, rects: Array) -> float:
	var total: float = 0.0
	for r0 in rects:
		var r: Rect2 = r0
		## Touching edges is not covering.
		var hit: Rect2 = tip.intersection(r)
		if hit.size.x > 0.5 and hit.size.y > 0.5:
			total += hit.get_area()
	return total
