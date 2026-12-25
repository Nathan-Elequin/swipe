extends RefCounted
class_name FreeSpace
## Shared free-space placement for lesson banners, choice pop-ups, and read
## tooltips. A panel sits in free space (or above / beside the active zone) and
## never covers the hand row, the active wheel disk, or a card being read.
##
## Rect blocks and disk blocks (Dictionary with "c" Vector2 + "r" float) are both
## hard avoids. Prefer candidates first; if none fit, slide then scan the view.
## Every returned seat is clamped inside the viewport margin box — never clipped.


const CLAMP := preload("res://scripts/ui/tooltip_clamp.gd")

const GAP := 12.0
## Extra air above the hand row so a tip border clears card-1 key badges (B20 / B23).
const HAND_CLEAR := 10.0
const SCAN_STEP := 28.0
## Sideways search beside a blocked seat: step size and how many steps each way.
const NEAR_STEP := 40.0
const NEAR_STEPS := 9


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
			return _ensure_in_view(fitted, sz, box)
	var fallback := Vector2.ZERO
	if candidates.size() > 0 and typeof(candidates[0]) == TYPE_VECTOR2:
		fallback = candidates[0]
	var pos: Vector2 = _clamp(fallback, sz, box)
	pos = _slide_clear(pos, sz, box, blocks, disks)
	if _clear(Rect2(pos, sz), blocks, disks) and _fully_in_box(Rect2(pos, sz), box):
		return _ensure_in_view(pos, sz, box)
	var scanned: Vector2 = _scan(vp, sz, box, blocks, disks, pos)
	if scanned.x < 100000.0:
		return _ensure_in_view(scanned, sz, box)
	## Last resort: stay on-screen even if a block cannot be cleared.
	return _ensure_in_view(pos, sz, box)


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
		out.append(Vector2(hub.x - sz.x * 0.5, hand.position.y - sz.y - GAP - HAND_CLEAR))
	return out


## Preferred seats for an item / reward choice panel anchored to a starter card.
## Keeps the panel clear of the active lower wheel and the hand row.
## Dec 24 audit: prefer right / above-slot seats before the far-left log gutter.
static func choice_candidates(vp: Vector2, sz: Vector2, starter: Rect2, hand: Rect2, hub: Vector2, rim: float) -> Array:
	var out: Array = []
	var mid_x: float = starter.get_center().x if starter.size.x >= 1.0 else vp.x * 0.5
	var hand_top: float = hand.position.y if hand.size.y >= 8.0 else vp.y - 8.0
	## Directly above the starter (classic Look H) — only kept if FreeSpace clears disks.
	out.append(Vector2(mid_x - sz.x * 0.5, starter.position.y - sz.y - GAP))
	## Just above the hand: right gutter first, then left (combat log owns the left rail).
	var gutter_y: float = hand_top - sz.y - GAP - HAND_CLEAR
	out.append(Vector2(hub.x + rim + GAP, gutter_y))
	out.append(Vector2(hub.x - rim - GAP - sz.x, gutter_y))
	## Side gutters at mid wheel height — right before left.
	out.append(Vector2(hub.x + rim + GAP, hub.y - sz.y * 0.5))
	out.append(Vector2(hub.x - rim - GAP - sz.x, hub.y - sz.y * 0.5))
	## Above the whole wheel.
	out.append(Vector2(mid_x - sz.x * 0.5, hub.y - rim - sz.y - GAP))
	## Far corners last — right top before left top (left top overlaps Log / ?).
	out.append(Vector2(vp.x - CLAMP.SAFE - sz.x, CLAMP.SAFE))
	out.append(Vector2(CLAMP.SAFE, CLAMP.SAFE))
	return out


## Preferred seats for a read / hover tip near `anchor`, always offering a seat
## above the hand row when one is known. `nib` (optional) is Nib's talk box —
## when there is not enough room above it for the full tip, prefer left / hand
## gutters instead of an above-Nib seat that would clip off the top (B29 Fangs).
static func tip_candidates(
	vp: Vector2,
	sz: Vector2,
	anchor: Rect2,
	prefer_right: bool,
	hand: Rect2 = Rect2(),
	nib: Rect2 = Rect2()
) -> Array:
	var gap := GAP
	var right := Vector2(anchor.end.x + gap, anchor.position.y - 8.0)
	var left := Vector2(anchor.position.x - sz.x - gap, anchor.position.y - 8.0)
	var above := Vector2(anchor.position.x + (anchor.size.x - sz.x) * 0.5, anchor.position.y - sz.y - gap)
	var below := Vector2(anchor.position.x + (anchor.size.x - sz.x) * 0.5, anchor.end.y + gap)
	var out: Array = []
	var box: Rect2 = CLAMP.bounds(vp)
	var hand_top: float = hand.position.y if hand.size.x >= 8.0 and hand.size.y >= 8.0 else vp.y - 8.0
	var over_hand_y: float = hand_top - sz.y - gap - HAND_CLEAR
	## Left-of-hand / left gutter first when Nib occupies the upper-right and a
	## tall tip cannot sit above it without clipping (tut_B29_read).
	var nib_blocks_right: bool = nib.size.x >= 8.0 and nib.size.y >= 8.0
	var room_above_nib: bool = false
	if nib_blocks_right:
		room_above_nib = _room_above(nib, sz, box)
	if hand.size.x >= 8.0 and hand.size.y >= 8.0:
		var over_hand := Vector2(anchor.get_center().x - sz.x * 0.5, over_hand_y)
		var left_gutter := Vector2(CLAMP.SAFE, over_hand_y)
		var right_gutter := Vector2(vp.x - CLAMP.SAFE - sz.x, over_hand_y)
		if nib_blocks_right and not room_above_nib:
			## Same first seat as a real outing: right over the thing being read. Nib's
			## box is a block of its own, so this seat only falls through when the
			## tip would actually touch it; then the tip slides left of Nib, and the
			## far-left gutter is the last choice, not the first (it used to throw
			## Breastplate, Goblin and Fangs callouts across the screen).
			out.append(over_hand)
			_append_near_seats(out, over_hand)
			out.append(Vector2(nib.position.x - sz.x - gap, over_hand_y))
			out.append(Vector2(nib.position.x - sz.x - gap, clampf(nib.position.y, box.position.y, maxf(box.position.y, box.end.y - sz.y))))
			## Right gutter only if it does not sit under Nib's x-span.
			if right_gutter.x + sz.x <= nib.position.x - gap:
				out.append(right_gutter)
			out.append(left_gutter)
		else:
			out.append(over_hand)
			if nib_blocks_right:
				_append_near_seats(out, over_hand)
			out.append(left_gutter)
			out.append(right_gutter)
	## Never offer "above Nib" when the tip cannot fit between the margin and Nib.
	if nib_blocks_right and room_above_nib:
		out.append(Vector2(nib.position.x + (nib.size.x - sz.x) * 0.5, nib.position.y - sz.y - gap))
	out.append(above)
	if prefer_right and not (nib_blocks_right and not room_above_nib):
		out.append(right)
		out.append(left)
	else:
		out.append(left)
		out.append(right)
	out.append(below)
	return out


## Tutorial reads (Nib's box is up): when the seat over the thing being read is blocked
## (the Take bar sits over the middle of the hand), step sideways a little at a time,
## nearest first, so the tip stays next to it instead of jumping to a screen edge.
static func _append_near_seats(out: Array, seat: Vector2) -> void:
	for step_i in range(1, NEAR_STEPS + 1):
		var off: float = NEAR_STEP * float(step_i)
		out.append(Vector2(seat.x - off, seat.y))
		out.append(Vector2(seat.x + off, seat.y))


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
	if not _fully_in_box(tip, box):
		return Vector2(INF, INF)
	if not _clear(tip, blocks, disks):
		return Vector2(INF, INF)
	## Reject seats that only "fit" because clamp dragged them down onto a block
	## they were trying to sit above (tall tip above Nib → clamped into Nib).
	if absf(p.y - pos.y) > 0.5 and pos.y < box.position.y - 0.5:
		return Vector2(INF, INF)
	return p


static func _slide_clear(pos: Vector2, sz: Vector2, box: Rect2, blocks: Array, disks: Array) -> Vector2:
	var p := _clamp(pos, sz, box)
	## Prefer sliding sideways off upper blocks (Nib) before sliding above them —
	## above is only valid when the full tip height fits under the top margin.
	for b in blocks:
		if typeof(b) != TYPE_RECT2:
			continue
		var br: Rect2 = b
		if br.size.x < 1.0 or br.size.y < 1.0:
			continue
		var tip := Rect2(p, sz)
		if not tip.intersects(br):
			continue
		var options: Array = []
		## Sideways first when there is not enough room above this block.
		if _room_above(br, sz, box):
			options.append(Vector2(p.x, br.position.y - sz.y - GAP))
		options.append(Vector2(br.position.x - sz.x - GAP, p.y))
		options.append(Vector2(br.end.x + GAP, p.y))
		## Sideways at a hand-clear y when the block is an upper plate (Nib).
		if br.position.y < box.position.y + box.size.y * 0.55:
			var side_y: float = clampf(p.y, box.position.y, maxf(box.position.y, box.end.y - sz.y))
			options.append(Vector2(br.position.x - sz.x - GAP, side_y))
			options.append(Vector2(br.end.x + GAP, side_y))
		options.append(Vector2(p.x, br.end.y + GAP))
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
			Vector2(center.x - rad - GAP - sz.x, center.y - sz.y * 0.5),
			Vector2(center.x + rad + GAP, center.y - sz.y * 0.5),
			Vector2(center.x - sz.x * 0.5, center.y - rad - sz.y - GAP),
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


static func _room_above(block: Rect2, sz: Vector2, box: Rect2) -> bool:
	## True when the full tip height fits between the top margin and the block.
	return block.position.y - GAP - sz.y >= box.position.y - 0.5


static func _fully_in_box(tip: Rect2, box: Rect2) -> bool:
	if tip.end.x > box.end.x + 0.5 or tip.end.y > box.end.y + 0.5:
		return false
	if tip.position.x < box.position.x - 0.5 or tip.position.y < box.position.y - 0.5:
		return false
	return true


static func _ensure_in_view(pos: Vector2, sz: Vector2, box: Rect2) -> Vector2:
	return _clamp(pos, sz, box)


static func _clamp(pos: Vector2, sz: Vector2, box: Rect2) -> Vector2:
	return Vector2(
		clampf(pos.x, box.position.x, maxf(box.position.x, box.end.x - sz.x)),
		clampf(pos.y, box.position.y, maxf(box.position.y, box.end.y - sz.y))
	)
