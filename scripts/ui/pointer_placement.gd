extends RefCounted
class_name PointerPlacement
## Shared placement for tutorial / Nib hand pointers and glowing guide arrows.
## Keeps the fingertip / arrowhead outside the target so labels stay readable.


const DESIGN_VIEW := Vector2(1680.0, 1040.0)
const EDGE_GAP := 3.0
const BOB_TRAVEL_PX := 6.0
const GLOVE_TEX_PX := 32.0
## Drawn scale so the hand is at least MIN_HAND_PX tall at 1680×1040 (32×2.5 = 80).
const MIN_HAND_PX := 48.0
const GLOVE_DRAW_SCALE := 2.5
## Fingertip in unscaled texture pixels from texture center (art points ~up-right).
const FINGERTIP_TEX := Vector2(12.0, -13.0)
## Drawn fingertip offset from glove center when rotation = 0 (texture axes).
const FINGERTIP_LOCAL := Vector2(FINGERTIP_TEX.x * GLOVE_DRAW_SCALE, FINGERTIP_TEX.y * GLOVE_DRAW_SCALE)
const GLOVE_DRAWN_SIZE := Vector2(GLOVE_TEX_PX * GLOVE_DRAW_SCALE, GLOVE_TEX_PX * GLOVE_DRAW_SCALE)
## Dialogue spotlight: warm gold ring + soft dim cutout.
const HIGHLIGHT_PAD := 6.0
const MIN_HIGHLIGHT_PX := 48.0
const RING_WIDTH := 3.0
const DIM_ALPHA := 0.50
const GOLD := Color("e8c36a")
const OUTLINE := Color("100e0c")

## Named approach sides. Values are unit vectors from hand → target
## (so the hand sits on the named side of the target).
const SIDE_DIRS := {
	"below_right": Vector2(-0.55, -0.84),
	"below": Vector2(0.0, -1.0),
	"below_left": Vector2(0.55, -0.84),
	"right": Vector2(-1.0, 0.0),
	"left": Vector2(1.0, 0.0),
	"above_right": Vector2(-0.55, 0.84),
	"above": Vector2(0.0, 1.0),
	"above_left": Vector2(0.55, 0.84),
}

const SIDE_ORDER := [
	"below_right",
	"below",
	"right",
	"below_left",
	"left",
	"above_right",
	"above",
	"above_left",
]


## Place a hand pointer beside `target_rect`.
## Returns { position, rotation, approach, tip, side, bob_amp, pointer_rect }.
## `fingertip_offset` is the local (rotation-0) offset of the fingertip from the pointer center.
## `prefer_side` is "" for auto, or a SIDE_DIRS key / legacy alias.
static func place_hand(
	target_rect: Rect2,
	pointer_size: Vector2,
	fingertip_offset: Vector2,
	viewport_rect: Rect2,
	avoid_rects: Array = [],
	prefer_side: String = "",
	reduce_motion: bool = false,
	bob_travel: float = BOB_TRAVEL_PX
) -> Dictionary:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var target := _valid_target(target_rect)
	var psize := pointer_size
	if psize.x < 4.0 or psize.y < 4.0:
		psize = GLOVE_DRAWN_SIZE
	var tip_local := fingertip_offset
	if tip_local.length() < 0.5:
		tip_local = FINGERTIP_LOCAL
	var side_key := _normalize_side(prefer_side)
	var candidates: Array = []
	if side_key != "":
		candidates.append(side_key)
	for s in SIDE_ORDER:
		if not candidates.has(s):
			candidates.append(s)
	var best: Dictionary = {}
	var best_score := -INF
	var view_center: Vector2 = view.get_center()
	for s in candidates:
		var approach: Vector2 = (SIDE_DIRS[s] as Vector2).normalized()
		var tip: Vector2 = edge_point(target, approach, EDGE_GAP)
		var rot: float = approach.angle() - tip_local.angle()
		var pos: Vector2 = tip - tip_local.rotated(rot)
		var bob_amp: float = 0.0 if reduce_motion else bob_travel
		bob_amp = _safe_bob_amp(pos, rot, tip_local, psize, target, approach, bob_amp)
		var ptr_rect := pointer_rect_at(pos, psize, rot, bob_amp, approach)
		var score := _score_hand(ptr_rect, tip, target, view, avoid_rects, approach, view_center, s == side_key)
		if score > best_score:
			best_score = score
			best = {
				"position": pos,
				"rotation": rot,
				"approach": approach,
				"tip": tip,
				"side": s,
				"bob_amp": bob_amp,
				"pointer_rect": ptr_rect,
			}
	if best.is_empty():
		var fallback_approach: Vector2 = (SIDE_DIRS["below_right"] as Vector2).normalized()
		var tip2: Vector2 = edge_point(target, fallback_approach, EDGE_GAP)
		var rot2: float = fallback_approach.angle() - tip_local.angle()
		var pos2: Vector2 = tip2 - tip_local.rotated(rot2)
		best = {
			"position": pos2,
			"rotation": rot2,
			"approach": fallback_approach,
			"tip": tip2,
			"side": "below_right",
			"bob_amp": 0.0,
			"pointer_rect": pointer_rect_at(pos2, psize, rot2, 0.0, fallback_approach),
		}
	return best


## Arrow shaft from an optional preferred origin to the target edge.
## Returns { from, to, rotation, approach, side }.
static func place_arrow(
	target_rect: Rect2,
	viewport_rect: Rect2,
	from_hint: Vector2 = Vector2.INF,
	avoid_rects: Array = [],
	prefer_side: String = "",
	gap: float = EDGE_GAP
) -> Dictionary:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var target := _valid_target(target_rect)
	var side_key := _normalize_side(prefer_side)
	var approach: Vector2
	var side: String = side_key
	if from_hint.x < 100000.0 and from_hint.y < 100000.0:
		var to_center: Vector2 = target.get_center() - from_hint
		if to_center.length() < 1.0:
			to_center = Vector2(0.55, -0.84)
		approach = to_center.normalized()
		if side == "":
			side = _nearest_side(approach)
	else:
		var hand: Dictionary = place_hand(
			target,
			GLOVE_DRAWN_SIZE,
			FINGERTIP_LOCAL,
			view,
			avoid_rects,
			prefer_side,
			true,
			0.0
		)
		approach = hand.get("approach", Vector2(0.55, -0.84))
		side = str(hand.get("side", "below_right"))
		from_hint = hand.get("position", target.get_center() + Vector2(0.0, 56.0))
	var tip: Vector2 = edge_point(target, approach, gap)
	var from_pt: Vector2 = from_hint
	if from_pt.distance_to(tip) < 12.0:
		from_pt = tip - approach * 48.0
	## Keep shaft start outside the target and avoid-rects when possible.
	if target.grow(1.0).has_point(from_pt):
		from_pt = tip - approach * 56.0
	from_pt = _nudge_out_of_avoids(from_pt, tip, avoid_rects)
	var dir: Vector2 = tip - from_pt
	if dir.length() < 1.0:
		dir = approach
	else:
		dir = dir.normalized()
	return {
		"from": from_pt,
		"to": tip,
		"rotation": dir.angle(),
		"approach": dir,
		"side": side,
	}


## Combined hand + short shaft for SpotInk-style teach arrows.
## Returns { from, to, position, rotation, approach, tip, side, bob_amp, target }.
static func place_guide(
	target_rect: Rect2,
	viewport_rect: Rect2,
	avoid_rects: Array = [],
	prefer_side: String = "",
	reduce_motion: bool = false,
	from_hint: Vector2 = Vector2.INF
) -> Dictionary:
	var hand: Dictionary = place_hand(
		target_rect,
		GLOVE_DRAWN_SIZE,
		FINGERTIP_LOCAL,
		viewport_rect,
		avoid_rects,
		prefer_side,
		reduce_motion,
		BOB_TRAVEL_PX
	)
	var tip: Vector2 = hand.get("tip", edge_point(target_rect, hand.get("approach", Vector2.UP), EDGE_GAP))
	var from_pt: Vector2 = hand.get("position", tip + Vector2(0.0, 40.0))
	## Optional Nib-talk origin: keep the shaft leaving the talk box when far enough.
	if from_hint.x < 100000.0 and from_hint.y < 100000.0:
		var talk_dist: float = from_hint.distance_to(tip)
		if talk_dist >= 72.0 and talk_dist <= 520.0:
			var arrow: Dictionary = place_arrow(
				target_rect,
				viewport_rect,
				from_hint,
				avoid_rects,
				str(hand.get("side", "")),
				EDGE_GAP
			)
			## Keep the glove at the auto side seat; only the shaft origin may use Nib.
			from_pt = hand.get("position", from_pt)
			tip = arrow.get("to", tip)
	return {
		"from": from_pt,
		"to": tip,
		"position": hand.get("position", from_pt),
		"rotation": hand.get("rotation", 0.0),
		"approach": hand.get("approach", Vector2.UP),
		"tip": tip,
		"side": hand.get("side", "below_right"),
		"bob_amp": hand.get("bob_amp", 0.0),
		"pointer_rect": hand.get("pointer_rect", Rect2()),
		"target": _valid_target(target_rect),
	}


## Point on the outside of `target` where approach (hand→target) meets the rim.
static func edge_point(target: Rect2, approach: Vector2, gap: float = EDGE_GAP) -> Vector2:
	var t := _valid_target(target)
	var dir := approach
	if dir.length() < 0.001:
		dir = Vector2(0.0, -1.0)
	else:
		dir = dir.normalized()
	## Ray from outside toward center; hit the rim, then step back by gap.
	var center: Vector2 = t.get_center()
	var outside: Vector2 = center - dir * (maxi(t.size.x, t.size.y) + 64.0)
	var hit: Vector2 = _ray_rect_exit(outside, center, t)
	return hit - dir * gap


static func pointer_rect_at(
	center: Vector2,
	pointer_size: Vector2,
	_rotation: float,
	bob_amp: float,
	approach: Vector2
) -> Rect2:
	## Axis-aligned pad that covers the drawn glove plus bob toward the target.
	var pad: float = maxf(bob_amp, 0.0) + 2.0
	var half: Vector2 = pointer_size * 0.5 + Vector2(pad, pad)
	var origin: Vector2 = center - half
	var size: Vector2 = pointer_size + Vector2(pad * 2.0, pad * 2.0)
	## Expand along approach so positive bob stays inside this rect.
	if approach.length() > 0.001 and bob_amp > 0.0:
		var a := approach.normalized() * bob_amp
		var r1 := Rect2(origin, size)
		var r2 := Rect2(origin + a, size)
		return r1.merge(r2)
	return Rect2(origin, size)


## Max bob toward the target that keeps the pointer outside `target`.
static func max_bob_toward(
	center: Vector2,
	rotation: float,
	fingertip_offset: Vector2,
	pointer_size: Vector2,
	target: Rect2,
	approach: Vector2,
	desired: float
) -> float:
	if desired <= 0.0:
		return 0.0
	var dir := approach.normalized() if approach.length() > 0.001 else Vector2(0.0, -1.0)
	var lo := 0.0
	var hi := desired
	var ok := 0.0
	for _i in 12:
		var mid: float = (lo + hi) * 0.5
		var pos: Vector2 = center + dir * mid
		var tip: Vector2 = pos + fingertip_offset.rotated(rotation)
		var rect := pointer_rect_at(pos, pointer_size, rotation, 0.0, dir)
		if rect.intersects(_valid_target(target)) or _valid_target(target).has_point(tip):
			hi = mid
		else:
			ok = mid
			lo = mid
	return ok


static func fingertip_world(center: Vector2, rotation: float, fingertip_offset: Vector2 = FINGERTIP_LOCAL) -> Vector2:
	return center + fingertip_offset.rotated(rotation)


static func default_glove_size() -> Vector2:
	return GLOVE_DRAWN_SIZE


static func default_fingertip() -> Vector2:
	return FINGERTIP_LOCAL


## True when the target is on-screen, sized, and safe to point at.
static func target_resolvable(target_rect: Rect2, viewport_rect: Rect2) -> bool:
	if target_rect.size.x < 2.0 or target_rect.size.y < 2.0:
		return false
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	## Must intersect the design view — off-page / other-room targets fail.
	return view.intersects(target_rect)


## Offset an arrowhead center so its tip sits on `edge` from outside (never over the art).
static func arrowhead_center(edge: Vector2, approach: Vector2, head_radius: float = 20.0) -> Vector2:
	var dir := approach
	if dir.length() < 0.001:
		dir = Vector2(0.0, -1.0)
	else:
		dir = dir.normalized()
	return edge - dir * head_radius


static func _valid_target(r: Rect2) -> Rect2:
	if r.size.x < 4.0 or r.size.y < 4.0:
		return Rect2(r.position, Vector2(maxf(4.0, r.size.x), maxf(4.0, r.size.y)))
	return r


static func _normalize_side(raw: String) -> String:
	var s := raw.strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	if s == "" or s == "auto":
		return ""
	if SIDE_DIRS.has(s):
		return s
	match s:
		"br", "bottom_right", "down_right":
			return "below_right"
		"bl", "bottom_left", "down_left":
			return "below_left"
		"tr", "top_right", "up_right":
			return "above_right"
		"tl", "top_left", "up_left":
			return "above_left"
		"down", "bottom":
			return "below"
		"up", "top":
			return "above"
		_:
			return ""


static func _nearest_side(approach: Vector2) -> String:
	var best := "below_right"
	var best_dot := -INF
	for s in SIDE_ORDER:
		var d: float = approach.dot((SIDE_DIRS[s] as Vector2).normalized())
		if d > best_dot:
			best_dot = d
			best = s
	return best


static func _safe_bob_amp(
	pos: Vector2,
	rot: float,
	tip_local: Vector2,
	psize: Vector2,
	target: Rect2,
	approach: Vector2,
	desired: float
) -> float:
	if desired <= 0.0:
		return 0.0
	return max_bob_toward(pos, rot, tip_local, psize, target, approach, desired)


static func _score_hand(
	ptr_rect: Rect2,
	tip: Vector2,
	target: Rect2,
	view: Rect2,
	avoid_rects: Array,
	approach: Vector2,
	view_center: Vector2,
	forced: bool
) -> float:
	if not view.encloses(ptr_rect) and not view.intersects(ptr_rect):
		return -100000.0
	## Whole pointer must stay on-screen.
	if ptr_rect.position.x < view.position.x - 0.5 or ptr_rect.position.y < view.position.y - 0.5:
		return -90000.0
	if ptr_rect.end.x > view.end.x + 0.5 or ptr_rect.end.y > view.end.y + 0.5:
		return -90000.0
	if ptr_rect.intersects(target):
		return -80000.0
	if target.has_point(tip):
		return -70000.0
	var score := 0.0
	if forced:
		score += 500.0
	## Prefer sides facing screen center (approach points inward).
	var inward: Vector2 = (view_center - target.get_center())
	if inward.length() > 1.0:
		score += approach.dot(inward.normalized()) * 40.0
	## Prefer below-right a little (hand SE of target → approach points NW).
	if approach.x < -0.2 and approach.y < -0.2:
		score += 12.0
	## Free space: distance from pointer to viewport edges.
	score += minf(ptr_rect.position.x - view.position.x, view.end.x - ptr_rect.end.x) * 0.15
	score += minf(ptr_rect.position.y - view.position.y, view.end.y - ptr_rect.end.y) * 0.15
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 4.0 or ar.size.y < 4.0:
			continue
		## Hard reject: never park the hand on Nib's panel or other avoid rects.
		if ptr_rect.intersects(ar):
			return -85000.0
		score += minf(40.0, _rect_gap(ptr_rect, ar) * 0.5)
	return score


static func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


static func _nudge_out_of_avoids(from_pt: Vector2, tip: Vector2, avoid_rects: Array) -> Vector2:
	var p := from_pt
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 4.0 or ar.size.y < 4.0:
			continue
		if not ar.has_point(p):
			continue
		## Slide toward tip until clear, then a little past the edge.
		var dir: Vector2 = tip - p
		if dir.length() < 1.0:
			continue
		dir = dir.normalized()
		for _i in 24:
			p += dir * 8.0
			if not ar.has_point(p):
				p += dir * 6.0
				break
	return p


## First intersection of segment outside→inside with the rect boundary.
static func _ray_rect_exit(outside: Vector2, inside: Vector2, r: Rect2) -> Vector2:
	var d: Vector2 = inside - outside
	if d.length() < 0.001:
		return r.get_center()
	var t_hit := 1.0
	## Liang-Barsky style against each edge; keep the entry into the rect from outside.
	var t0 := 0.0
	var t1 := 1.0
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [
		outside.x - r.position.x,
		r.end.x - outside.x,
		outside.y - r.position.y,
		r.end.y - outside.y,
	]
	for i in 4:
		if absf(p[i]) < 0.00001:
			if q[i] < 0.0:
				return _nearest_edge_point(outside, r)
			continue
		var t: float = q[i] / p[i]
		if p[i] < 0.0:
			t0 = maxf(t0, t)
		else:
			t1 = minf(t1, t)
	if t0 > t1:
		return _nearest_edge_point(inside, r)
	## Entering the rect from outside uses t0.
	t_hit = clampf(t0, 0.0, 1.0)
	return outside + d * t_hit


static func _nearest_edge_point(p: Vector2, r: Rect2) -> Vector2:
	var x: float = clampf(p.x, r.position.x, r.end.x)
	var y: float = clampf(p.y, r.position.y, r.end.y)
	var cx: float = clampf(p.x, r.position.x, r.end.x)
	var cy: float = clampf(p.y, r.position.y, r.end.y)
	## Push to the nearest rim if inside.
	if r.has_point(p):
		var dl: float = p.x - r.position.x
		var dr: float = r.end.x - p.x
		var dt: float = p.y - r.position.y
		var db: float = r.end.y - p.y
		var m: float = minf(minf(dl, dr), minf(dt, db))
		if m == dl:
			return Vector2(r.position.x, cy)
		if m == dr:
			return Vector2(r.end.x, cy)
		if m == dt:
			return Vector2(cx, r.position.y)
		return Vector2(cx, r.end.y)
	## Outside: clamp onto boundary.
	if p.x < r.position.x:
		x = r.position.x
	elif p.x > r.end.x:
		x = r.end.x
	if p.y < r.position.y:
		y = r.position.y
	elif p.y > r.end.y:
		y = r.end.y
	if r.has_point(Vector2(x, y)) and (p.x < r.position.x or p.x > r.end.x) and (p.y < r.position.y or p.y > r.end.y):
		## Corner case from diagonal outside — pick closer axis edge.
		if absf(p.x - x) > absf(p.y - y):
			y = clampf(p.y, r.position.y, r.end.y)
		else:
			x = clampf(p.x, r.position.x, r.end.x)
	return Vector2(x, y)


## Padded highlight rect. Small badges (New! star) grow to MIN_HIGHLIGHT_PX.
static func highlight_rect(target: Rect2, pad: float = HIGHLIGHT_PAD, min_px: float = MIN_HIGHLIGHT_PX) -> Rect2:
	var r := _valid_target(target)
	var grown := r.grow(pad)
	var need_x: float = maxf(0.0, min_px - grown.size.x) * 0.5
	var need_y: float = maxf(0.0, min_px - grown.size.y) * 0.5
	if need_x > 0.0 or need_y > 0.0:
		grown = grown.grow_individual(need_x, need_y, need_x, need_y)
	return grown


## Full dialogue spotlight: hand + ring + dim hole + optional line from Nib's panel.
## `dialog_rect` stays undimmed / is avoided by the hand. Returns:
## { hand, highlight, from_line, to_line, position, rotation, tip, side, bob_amp,
##   pointer_rect, approach, target, dim_alpha, ring_width }.
static func place_spotlight(
	target_rect: Rect2,
	viewport_rect: Rect2,
	dialog_rect: Rect2 = Rect2(),
	avoid_rects: Array = [],
	prefer_side: String = "",
	reduce_motion: bool = false
) -> Dictionary:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var hi: Rect2 = highlight_rect(target_rect)
	var avoids: Array = avoid_rects.duplicate()
	if dialog_rect.size.x > 8.0 and dialog_rect.size.y > 8.0:
		avoids.append(dialog_rect)
	var side := prefer_side
	## If the preferred side would park the hand under the dialog, flip to the opposite.
	if dialog_rect.size.x > 8.0 and side == "":
		var trial: Dictionary = place_hand(hi, GLOVE_DRAWN_SIZE, FINGERTIP_LOCAL, view, avoids, "", true, 0.0)
		var ptr: Rect2 = trial.get("pointer_rect", Rect2())
		if ptr.intersects(dialog_rect):
			side = _opposite_side(str(trial.get("side", "below_right")))
	var hand: Dictionary = place_hand(
		hi,
		GLOVE_DRAWN_SIZE,
		FINGERTIP_LOCAL,
		view,
		avoids,
		side,
		reduce_motion,
		BOB_TRAVEL_PX
	)
	## If still overlapping the dialog, force the opposite side once more.
	var ptr2: Rect2 = hand.get("pointer_rect", Rect2())
	if dialog_rect.size.x > 8.0 and ptr2.intersects(dialog_rect):
		hand = place_hand(
			hi,
			GLOVE_DRAWN_SIZE,
			FINGERTIP_LOCAL,
			view,
			avoids,
			_opposite_side(str(hand.get("side", "below_right"))),
			reduce_motion,
			BOB_TRAVEL_PX
		)
	var tip: Vector2 = hand.get("tip", edge_point(hi, hand.get("approach", Vector2.UP), EDGE_GAP))
	var from_line := Vector2.INF
	if dialog_rect.size.x > 8.0:
		from_line = panel_edge_toward(dialog_rect, tip)
	var to_line: Vector2 = edge_point(hi, (tip - from_line).normalized() if from_line.x < 100000.0 else hand.get("approach", Vector2.UP), EDGE_GAP)
	return {
		"hand": hand,
		"highlight": hi,
		"from_line": from_line,
		"to_line": to_line,
		"position": hand.get("position", tip),
		"rotation": hand.get("rotation", 0.0),
		"tip": tip,
		"side": hand.get("side", "below_right"),
		"bob_amp": hand.get("bob_amp", 0.0),
		"pointer_rect": hand.get("pointer_rect", Rect2()),
		"approach": hand.get("approach", Vector2.UP),
		"target": _valid_target(target_rect),
		"dim_alpha": DIM_ALPHA,
		"ring_width": RING_WIDTH,
	}


static func _opposite_side(side: String) -> String:
	match side:
		"below_right":
			return "above_left"
		"below_left":
			return "above_right"
		"above_right":
			return "below_left"
		"above_left":
			return "below_right"
		"below":
			return "above"
		"above":
			return "below"
		"left":
			return "right"
		"right":
			return "left"
		_:
			return "below_left"


static func panel_edge_toward(panel: Rect2, toward: Vector2) -> Vector2:
	var c: Vector2 = panel.get_center()
	var dir: Vector2 = toward - c
	if dir.length() < 1.0:
		return Vector2(panel.position.x, c.y)
	dir = dir.normalized()
	## Leave from the panel rim facing the target.
	if absf(dir.x) > absf(dir.y):
		var x: float = panel.end.x if dir.x > 0.0 else panel.position.x
		return Vector2(x, clampf(toward.y, panel.position.y + 12.0, panel.end.y - 12.0))
	var y: float = panel.end.y if dir.y > 0.0 else panel.position.y
	return Vector2(clampf(toward.x, panel.position.x + 12.0, panel.end.x - 12.0), y)
