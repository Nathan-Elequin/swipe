extends RefCounted
class_name FreeSpace
## Shared free-space placement for lesson banners, choice pop-ups, and read
## tooltips. A panel sits in free space (or above / beside the active zone) and
## never covers the hand row, the active wheel disk, or a card being read.
##
## Rect blocks and disk blocks (Dictionary with "c" Vector2 + "r" float) are both
## hard avoids. Prefer candidates first; if none fit, slide then scan the view.


const CLAMP := preload("res://scripts/ui/tooltip_clamp.gd")

const GAP := 12.0
const SCAN_STEP := 28.0


## Place a panel of size `sz` inside the viewport. `candidates` are preferred
## top-left positions (Vector2). `blocks` are Rect2 avoids. `disks` are
## `{ "c": Vector2, "r": float }` avoids (active wheel).
static func place(vp: Vector2, sz: Vector2, candidates: Array, blocks: Array, disks: Array = []) -> Vector2:
	var box: Rect2 = CLAMP.bounds(vp)
	for c in candidates:
		if typeof(c) != TYPE_VECTOR2:
			continue
		var fitted: Vector2 = _fit(c, sz, box, blocks, disks)
		if fitted.x < 100000.0:
			return fitted
	var fallback := Vector2.ZERO
	if candidates.size() > 0 and typeof(candidates[0]) == TYPE_VECTOR2:
		fallback = candidates[0]
	var pos: Vector2 = _clamp(fallback, sz, box)
	pos = _slide_clear(pos, sz, box, blocks, disks)
	if _clear(Rect2(pos, sz), blocks, disks):
		return pos
	var scanned: Vector2 = _scan(vp, sz, box, blocks, disks, pos)
	if scanned.x < 100000.0:
		return scanned
	return pos


## Preferred seats for a one-line lesson banner about the wheel / hand.
static func banner_candidates(vp: Vector2, sz: Vector2, hub: Vector2, rim: float, hand: Rect2 = Rect2()) -> Array:
	var out: Array = []
	## Above the rim (clears top-of-wheel cards like Eel).
	out.append(Vector2(hub.x - sz.x * 0.5, hub.y - rim - sz.y - GAP))
	## Outside the rim, left then right, mid-height.
	out.append(Vector2(hub.x - rim - GAP - sz.x, hub.y - sz.y * 0.5))
	out.append(Vector2(hub.x + rim + GAP, hub.y - sz.y * 0.5))
	## Top gutters.
	out.append(Vector2(CLAMP.SAFE, CLAMP.SAFE))
	out.append(Vector2(vp.x - CLAMP.SAFE - sz.x, CLAMP.SAFE))
	## Above the hand row, centered.
	if hand.size.x >= 8.0 and hand.size.y >= 8.0:
		out.append(Vector2(hub.x - sz.x * 0.5, hand.position.y - sz.y - GAP))
	return out


## Preferred seats for an item / reward choice panel anchored to a starter card.
## Keeps the panel clear of the active lower wheel and the hand row.
static func choice_candidates(vp: Vector2, sz: Vector2, starter: Rect2, hand: Rect2, hub: Vector2, rim: float) -> Array:
	var out: Array = []
	var mid_x: float = starter.get_center().x if starter.size.x >= 1.0 else vp.x * 0.5
	var hand_top: float = hand.position.y if hand.size.y >= 8.0 else vp.y - 8.0
	## Directly above the starter (classic Look H) — only kept if FreeSpace clears disks.
	out.append(Vector2(mid_x - sz.x * 0.5, starter.position.y - sz.y - GAP))
	## Just above the hand, left / right of the wheel disk (side gutters).
	var gutter_y: float = hand_top - sz.y - GAP
	out.append(Vector2(hub.x - rim - GAP - sz.x, gutter_y))
	out.append(Vector2(hub.x + rim + GAP, gutter_y))
	## Side gutters at mid wheel height.
	out.append(Vector2(hub.x - rim - GAP - sz.x, hub.y - sz.y * 0.5))
	out.append(Vector2(hub.x + rim + GAP, hub.y - sz.y * 0.5))
	## Above the whole wheel.
	out.append(Vector2(mid_x - sz.x * 0.5, hub.y - rim - sz.y - GAP))
	out.append(Vector2(CLAMP.SAFE, CLAMP.SAFE))
	out.append(Vector2(vp.x - CLAMP.SAFE - sz.x, CLAMP.SAFE))
	return out


## Preferred seats for a read / hover tip near `anchor`, always offering a seat
## above the hand row when one is known.
static func tip_candidates(vp: Vector2, sz: Vector2, anchor: Rect2, prefer_right: bool, hand: Rect2 = Rect2()) -> Array:
	var gap := GAP
	var right := Vector2(anchor.end.x + gap, anchor.position.y - 8.0)
	var left := Vector2(anchor.position.x - sz.x - gap, anchor.position.y - 8.0)
	var above := Vector2(anchor.position.x + (anchor.size.x - sz.x) * 0.5, anchor.position.y - sz.y - gap)
	var below := Vector2(anchor.position.x + (anchor.size.x - sz.x) * 0.5, anchor.end.y + gap)
	var out: Array = []
	if hand.size.x >= 8.0 and hand.size.y >= 8.0:
		var hand_top: float = hand.position.y
		var over_hand := Vector2(anchor.get_center().x - sz.x * 0.5, hand_top - sz.y - gap)
		out.append(over_hand)
		out.append(Vector2(CLAMP.SAFE, hand_top - sz.y - gap))
		out.append(Vector2(vp.x - CLAMP.SAFE - sz.x, hand_top - sz.y - gap))
	out.append(above)
	if prefer_right:
		out.append(right)
		out.append(left)
	else:
		out.append(left)
		out.append(right)
	out.append(below)
	return out


static func rect_hits_disk(rect: Rect2, center: Vector2, radius: float) -> bool:
	if radius <= 0.0 or rect.size.x < 1.0 or rect.size.y < 1.0:
		return false
	var nx: float = clampf(center.x, rect.position.x, rect.end.x)
	var ny: float = clampf(center.y, rect.position.y, rect.end.y)
	return center.distance_to(Vector2(nx, ny)) < radius


static func clear(tip: Rect2, blocks: Array, disks: Array = []) -> bool:
	return _clear(tip, blocks, disks)


static func _fit(pos: Vector2, sz: Vector2, box: Rect2, blocks: Array, disks: Array) -> Vector2:
	var p := _clamp(pos, sz, box)
	var tip := Rect2(p, sz)
	if tip.end.x > box.end.x + 0.5 or tip.end.y > box.end.y + 0.5:
		return Vector2(INF, INF)
	if tip.position.x < box.position.x - 0.5 or tip.position.y < box.position.y - 0.5:
		return Vector2(INF, INF)
	if not _clear(tip, blocks, disks):
		return Vector2(INF, INF)
	return p


static func _slide_clear(pos: Vector2, sz: Vector2, box: Rect2, blocks: Array, disks: Array) -> Vector2:
	var p := _clamp(pos, sz, box)
	## Prefer sliding up / sideways off lower blocks (hand row) before sliding down.
	for b in blocks:
		if typeof(b) != TYPE_RECT2:
			continue
		var br: Rect2 = b
		if br.size.x < 1.0 or br.size.y < 1.0:
			continue
		var tip := Rect2(p, sz)
		if not tip.intersects(br):
			continue
		var options: Array = [
			Vector2(p.x, br.position.y - sz.y - GAP),
			Vector2(br.position.x - sz.x - GAP, p.y),
			Vector2(br.end.x + GAP, p.y),
			Vector2(p.x, br.end.y + GAP),
		]
		for opt in options:
			var trial: Vector2 = _fit(opt, sz, box, blocks, disks)
			if trial.x < 100000.0:
				return trial
	for d in disks:
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var center: Vector2 = d.get("c", Vector2.ZERO)
		var rad: float = float(d.get("r", 0.0))
		if rad <= 0.0:
			continue
		var tip2 := Rect2(p, sz)
		if not rect_hits_disk(tip2, center, rad):
			continue
		var options2: Array = [
			Vector2(center.x - sz.x * 0.5, center.y - rad - sz.y - GAP),
			Vector2(center.x - rad - GAP - sz.x, center.y - sz.y * 0.5),
			Vector2(center.x + rad + GAP, center.y - sz.y * 0.5),
			Vector2(center.x - sz.x * 0.5, center.y + rad + GAP),
		]
		for opt2 in options2:
			var trial2: Vector2 = _fit(opt2, sz, box, blocks, disks)
			if trial2.x < 100000.0:
				return trial2
	return p


static func _scan(vp: Vector2, sz: Vector2, box: Rect2, blocks: Array, disks: Array, near: Vector2) -> Vector2:
	## Spiral-ish scan from the preferred point so we stay close when possible.
	var best := Vector2(INF, INF)
	var best_d := INF
	var y: float = box.position.y
	while y <= box.end.y - sz.y + 0.5:
		var x: float = box.position.x
		while x <= box.end.x - sz.x + 0.5:
			var tip := Rect2(Vector2(x, y), sz)
			if _clear(tip, blocks, disks):
				var d: float = Vector2(x, y).distance_squared_to(near)
				if d < best_d:
					best_d = d
					best = Vector2(x, y)
			x += SCAN_STEP
		y += SCAN_STEP
	return best


static func _clear(tip: Rect2, blocks: Array, disks: Array) -> bool:
	for b in blocks:
		if typeof(b) != TYPE_RECT2:
			continue
		var br: Rect2 = b
		if br.size.x < 1.0 or br.size.y < 1.0:
			continue
		if tip.intersects(br):
			return false
	for d in disks:
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var center: Vector2 = d.get("c", Vector2.ZERO)
		var rad: float = float(d.get("r", 0.0))
		if rad <= 0.0:
			continue
		if rect_hits_disk(tip, center, rad):
			return false
	return true


static func _clamp(pos: Vector2, sz: Vector2, box: Rect2) -> Vector2:
	return Vector2(
		clampf(pos.x, box.position.x, maxf(box.position.x, box.end.x - sz.x)),
		clampf(pos.y, box.position.y, maxf(box.position.y, box.end.y - sz.y))
	)
