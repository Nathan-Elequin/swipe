extends RefCounted
class_name PointerPlacement
## Shared placement for tutorial / Nib hand pointers and glowing guide arrows.
## Keeps the fingertip / arrowhead outside the target so labels stay readable.


const DESIGN_VIEW := Vector2(1680.0, 1040.0)
const EDGE_GAP := 3.0
## Extra fingertip clearance for small teach targets (Take word, badges, chips).
const SMALL_TARGET_EDGE_GAP := 10.0
const SMALL_TARGET_MAX_PX := 140.0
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
## Shared hug caps — a teach ring must not become a whole wheel / deck panel.
const MAX_HIGHLIGHT_W := 280.0
const MAX_HIGHLIGHT_H := 220.0
const SCREEN_MARGIN := 10.0
## Tutorial ink grows the drawn ring by up to 24px — reserve that so the
## visible gold edge stays on-screen after clamp (B11 deck top bleed).
const RING_DRAW_PAD := 24.0
const AVOID_CLEAR_PX := 8.0
## Leader / dashed shafts: keep short beside the target unless the beat opts in.
const LEADER_MAX_LEN := 160.0
const LEADER_PLAY_CROSS_LEN := 220.0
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
	## Skip avoids that wrap the teach target (e.g. full Take arc when teaching
	## the Take word) — otherwise every seat hard-rejects and the glove falls
	## onto a hand card (B43.2).
	var avoids: Array = _avoids_foreign_to_target(avoid_rects, target)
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
	var gap: float = _edge_gap_for(target)
	for s in candidates:
		var approach: Vector2 = (SIDE_DIRS[s] as Vector2).normalized()
		var tip: Vector2 = edge_point(target, approach, gap)
		var rot: float = approach.angle() - tip_local.angle()
		var pos: Vector2 = tip - tip_local.rotated(rot)
		var bob_amp: float = 0.0 if reduce_motion else bob_travel
		bob_amp = _safe_bob_amp(pos, rot, tip_local, psize, target, approach, bob_amp)
		var ptr_rect := pointer_rect_at(pos, psize, rot, bob_amp, approach)
		var score := _score_hand(ptr_rect, tip, target, view, avoids, approach, view_center, s == side_key)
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
		var tip2: Vector2 = edge_point(target, fallback_approach, gap)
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
	## Last resort: nudge on-screen, then force a visible beside-target seat if the
	## winner was walked off-screen or far from the teach (B10 / B30 / B36).
	best = _nudge_hand_on_screen(best, psize, tip_local, target, view, avoids)
	best = _ensure_hand_visible(best, psize, tip_local, target, view, avoids, reduce_motion, bob_travel)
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
## Shaft stays glove→tip by default. A Nib `from_hint` only draws when
## `allow_leader` is true and the path is short / clear of the play area.
static func place_guide(
	target_rect: Rect2,
	viewport_rect: Rect2,
	avoid_rects: Array = [],
	prefer_side: String = "",
	reduce_motion: bool = false,
	from_hint: Vector2 = Vector2.INF,
	allow_leader: bool = false,
	play_area: Rect2 = Rect2()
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
	var tip: Vector2 = hand.get("tip", edge_point(target_rect, hand.get("approach", Vector2.UP), _edge_gap_for(target_rect)))
	## Default shaft: glove seat → tip (short, beside the target). Never a long
	## leader across the wheel/hand unless the caller opts in and the path is safe.
	var from_pt: Vector2 = hand.get("position", tip + Vector2(0.0, 40.0))
	if allow_leader and from_hint.x < 100000.0 and from_hint.y < 100000.0:
		if leader_path_ok(from_hint, tip, viewport_rect, play_area):
			var arrow: Dictionary = place_arrow(
				target_rect,
				viewport_rect,
				from_hint,
				avoid_rects,
				str(hand.get("side", "")),
				_edge_gap_for(target_rect)
			)
			from_pt = from_hint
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
	## Whole pointer must stay on-screen (margin). Soft edge pressure below.
	if ptr_rect.position.x < view.position.x + SCREEN_MARGIN - 0.5 or ptr_rect.position.y < view.position.y + SCREEN_MARGIN - 0.5:
		return -90000.0
	if ptr_rect.end.x > view.end.x - SCREEN_MARGIN + 0.5 or ptr_rect.end.y > view.end.y - SCREEN_MARGIN + 0.5:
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
	## Small teach targets (Take word, badges): prefer left/right so the glove
	## does not sit on the label the ring is teaching.
	if _is_small_target(target):
		if absf(approach.x) > absf(approach.y):
			score += 28.0
		else:
			score -= 18.0
	## Hand-card band (bottom of the view): seat beside or slightly below the
	## card. "Above" climbs into the wheel monster / labels (B10 / B26 / B30).
	var in_hand_band: bool = target.position.y > view.end.y - 220.0
	if in_hand_band:
		if approach.y > 0.35:
			## Hand above the card → tip points down from the wheel zone.
			score -= 80.0
		elif absf(approach.x) > absf(approach.y):
			score += 40.0
		elif approach.y < -0.2:
			## Hand below / below-right of the card — still beside the teach.
			score += 28.0
	elif target.end.y > view.end.y - 280.0 and approach.y < -0.35:
		## Teach just above the hand (Take word): never drop onto cards.
		score -= 55.0
	## Top-band teaches (Dungeon Deck): prefer below / beside — never above
	## into the clipped top edge (B11a).
	var in_top_band: bool = target.position.y < view.position.y + 160.0
	if in_top_band:
		if approach.y > 0.2:
			## Hand above the deck → tip points down from off-screen.
			score -= 120.0
		elif approach.y < -0.2:
			score += 50.0
		elif absf(approach.x) > absf(approach.y):
			score += 30.0
	## Free space: distance from pointer to viewport edges.
	score += minf(ptr_rect.position.x - view.position.x, view.end.x - ptr_rect.end.x) * 0.15
	score += minf(ptr_rect.position.y - view.position.y, view.end.y - ptr_rect.end.y) * 0.15
	## Soft avoid penalties — hard-rejecting every neighbor seat hid the finger
	## entirely when Sai/Breastplate had cards on both sides (B10 / B30 / B36).
	## Prefer clear seats; if none exist, the least-bad beside seat still wins.
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 4.0 or ar.size.y < 4.0:
			continue
		if ptr_rect.intersects(ar):
			var ov: Rect2 = ptr_rect.intersection(ar)
			var cover: float = (ov.size.x * ov.size.y) / maxf(1.0, ptr_rect.size.x * ptr_rect.size.y)
			score -= 1200.0 + cover * 4000.0
		elif ar.has_point(tip):
			score -= 900.0
		else:
			score += minf(40.0, _rect_gap(ptr_rect, ar) * 0.5)
	## Prefer staying near the teach target (discourage walking into the wheel).
	score -= ptr_rect.get_center().distance_to(target.get_center()) * 0.35
	return score


static func _edge_gap_for(target: Rect2) -> float:
	if _is_small_target(target):
		return SMALL_TARGET_EDGE_GAP
	return EDGE_GAP


static func _is_small_target(target: Rect2) -> bool:
	var t := _valid_target(target)
	return t.size.x <= SMALL_TARGET_MAX_PX and t.size.y <= SMALL_TARGET_MAX_PX


## Shrink an oversized teach rect around its center so the gold ring hugs the
## thing being taught instead of a whole wheel wedge / deck panel.
static func _hug_target(target: Rect2, max_w: float, max_h: float) -> Rect2:
	var r := _valid_target(target)
	if r.size.x <= max_w and r.size.y <= max_h:
		return r
	## Wide short bars (hotbar row): never center-crop into a single-card box.
	## Keep the full width; only clamp height. Screen clamp happens in fit.
	if r.size.x > max_w * 1.25 and r.size.y <= max_h * 1.15:
		var h_bar: float = minf(r.size.y, max_h)
		var cy_bar: float = r.get_center().y
		return Rect2(r.position.x, cy_bar - h_bar * 0.5, r.size.x, h_bar)
	var cx: float = r.get_center().x
	var cy: float = r.get_center().y
	var w: float = minf(r.size.x, max_w)
	var h: float = minf(r.size.y, max_h)
	## Prefer keeping the outer (sprite/label) end of a tall wedge: bias the
	## clipped box toward the end farthest from the viewport center when the
	## raw rect is wheel-sized.
	if r.size.y > max_h * 1.35 and r.size.x > max_w * 0.85:
		## Tall pie slice: keep the outer half (away from hub).
		var view_c: Vector2 = DESIGN_VIEW * 0.5
		var toward_outer: Vector2 = (r.get_center() - view_c)
		if toward_outer.length() > 1.0:
			toward_outer = toward_outer.normalized()
			cx = r.get_center().x + toward_outer.x * (r.size.x - w) * 0.35
			cy = r.get_center().y + toward_outer.y * (r.size.y - h) * 0.35
	return Rect2(cx - w * 0.5, cy - h * 0.5, w, h)


## Avoids that wrap the teach target are not "foreign" — do not shove the box
## off a hand card just because the hotbar contains it.
static func _avoids_foreign_to_target(avoid_rects: Array, target: Rect2) -> Array:
	var out: Array = []
	var core: Rect2 = _valid_target(target)
	var center: Vector2 = core.get_center()
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 8.0 or ar.size.y < 8.0:
			continue
		if ar.has_point(center):
			continue
		## Heavy overlap with the teach target → treat as the same surface.
		var overlap: Rect2 = ar.intersection(core)
		if overlap.size.x > 0.0 and overlap.size.y > 0.0:
			var cover: float = (overlap.size.x * overlap.size.y) / maxf(1.0, core.size.x * core.size.y)
			if cover >= 0.45:
				continue
		out.append(ar)
	return out


static func _highlight_covers_target(hi: Rect2, target: Rect2) -> bool:
	var core: Rect2 = _valid_target(target)
	if hi.size.x < 4.0 or hi.size.y < 4.0:
		return false
	if hi.has_point(core.get_center()):
		return true
	var overlap: Rect2 = hi.intersection(core)
	if overlap.size.x <= 0.0 or overlap.size.y <= 0.0:
		return false
	var cover: float = (overlap.size.x * overlap.size.y) / maxf(1.0, core.size.x * core.size.y)
	return cover >= 0.55


## Clamp on-screen while keeping the teach target covered. Prefer shrinking from
## the far edges over translating the box onto a different element.
static func _anchor_highlight_on_screen(hi: Rect2, target: Rect2, view: Rect2, margin: float) -> Rect2:
	var core: Rect2 = _valid_target(target)
	var out: Rect2 = hi
	var m: float = maxf(0.0, margin)
	var safe := Rect2(view.position + Vector2(m, m), view.size - Vector2(m, m) * 2.0)
	if safe.size.x < 32.0 or safe.size.y < 32.0:
		return clamp_rect_on_screen(out, view, SCREEN_MARGIN)
	## First: if the box sticks out, shrink toward the target center.
	if out.position.x < safe.position.x:
		var cut: float = safe.position.x - out.position.x
		out.position.x = safe.position.x
		out.size.x = maxf(min_px_for_anchor(core), out.size.x - cut)
	if out.position.y < safe.position.y:
		var cut_y: float = safe.position.y - out.position.y
		out.position.y = safe.position.y
		out.size.y = maxf(min_px_for_anchor(core), out.size.y - cut_y)
	if out.end.x > safe.end.x:
		out.size.x = maxf(min_px_for_anchor(core), safe.end.x - out.position.x)
	if out.end.y > safe.end.y:
		out.size.y = maxf(min_px_for_anchor(core), safe.end.y - out.position.y)
	## Keep covering the on-screen part of the target.
	var visible_core: Rect2 = core.intersection(safe)
	if visible_core.size.x < 4.0 or visible_core.size.y < 4.0:
		## Target itself is off-screen — park a small box on the nearest safe edge
		## that still faces the target (deck face clipped by the top).
		visible_core = Rect2(
			Vector2(
				clampf(core.get_center().x - 40.0, safe.position.x, safe.end.x - 80.0),
				clampf(core.get_center().y - 40.0, safe.position.y, safe.end.y - 80.0)
			),
			Vector2(80.0, 80.0)
		)
	if not out.encloses(visible_core) and not out.has_point(visible_core.get_center()):
		## Expand/shift minimally so the visible core is inside, then re-clamp size.
		out = out.merge(visible_core)
		if out.size.x > MAX_HIGHLIGHT_W:
			var cx: float = visible_core.get_center().x
			out.position.x = cx - MAX_HIGHLIGHT_W * 0.5
			out.size.x = MAX_HIGHLIGHT_W
		if out.size.y > MAX_HIGHLIGHT_H:
			var cy: float = visible_core.get_center().y
			out.position.y = cy - MAX_HIGHLIGHT_H * 0.5
			out.size.y = MAX_HIGHLIGHT_H
		out = clamp_rect_on_screen(out, view, m)
		## Ensure center still lands inside after clamp.
		if not out.has_point(visible_core.get_center()):
			out.position = visible_core.get_center() - out.size * 0.5
			out = clamp_rect_on_screen(out, view, m)
	return out


static func min_px_for_anchor(target: Rect2) -> float:
	return maxf(32.0, minf(MIN_HIGHLIGHT_PX, minf(target.size.x, target.size.y)))


## Clip overlapping edges of foreign avoids (Nib talk) without leaving the target.
static func _clip_highlight_clear_of_avoids(
	hi: Rect2,
	target: Rect2,
	view: Rect2,
	avoid_rects: Array,
	margin: float
) -> Rect2:
	var out: Rect2 = hi
	var core: Rect2 = _valid_target(target)
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 8.0 or ar.size.y < 8.0:
			continue
		if not out.intersects(ar):
			continue
		## Try each edge clip; keep the first that clears the avoid and still covers target.
		var trials: Array = []
		## Clip bottom of hi (avoid is below).
		if ar.position.y < out.end.y and ar.end.y >= out.end.y - 2.0:
			var h: float = maxf(min_px_for_anchor(core), ar.position.y - AVOID_CLEAR_PX - out.position.y)
			trials.append(Rect2(out.position, Vector2(out.size.x, h)))
		## Clip top of hi (avoid is above).
		if ar.end.y > out.position.y and ar.position.y <= out.position.y + 2.0:
			var top: float = ar.end.y + AVOID_CLEAR_PX
			var h2: float = maxf(min_px_for_anchor(core), out.end.y - top)
			trials.append(Rect2(Vector2(out.position.x, top), Vector2(out.size.x, h2)))
		## Clip right.
		if ar.position.x < out.end.x and ar.end.x >= out.end.x - 2.0:
			var w: float = maxf(min_px_for_anchor(core), ar.position.x - AVOID_CLEAR_PX - out.position.x)
			trials.append(Rect2(out.position, Vector2(w, out.size.y)))
		## Clip left.
		if ar.end.x > out.position.x and ar.position.x <= out.position.x + 2.0:
			var left: float = ar.end.x + AVOID_CLEAR_PX
			var w2: float = maxf(min_px_for_anchor(core), out.end.x - left)
			trials.append(Rect2(Vector2(left, out.position.y), Vector2(w2, out.size.y)))
		## Small translate options that still cover the target center.
		var center: Vector2 = core.get_center()
		for delta in [
			Vector2(-(out.end.x - ar.position.x + AVOID_CLEAR_PX), 0.0),
			Vector2(ar.end.x + AVOID_CLEAR_PX - out.position.x, 0.0),
			Vector2(0.0, -(out.end.y - ar.position.y + AVOID_CLEAR_PX)),
			Vector2(0.0, ar.end.y + AVOID_CLEAR_PX - out.position.y),
		]:
			var shifted := Rect2(out.position + delta, out.size)
			shifted = clamp_rect_on_screen(shifted, view, margin)
			trials.append(shifted)
		var best: Rect2 = out
		var found := false
		for trial in trials:
			var t: Rect2 = trial
			if t.size.x < 8.0 or t.size.y < 8.0:
				continue
			if not _highlight_covers_target(t, core):
				continue
			if t.intersects(ar):
				continue
			## Prefer the trial closest to the original (minimal move/shrink).
			if not found or _rect_shift_cost(t, out) < _rect_shift_cost(best, out):
				best = t
				found = true
		if found:
			out = best
		## If nothing clears the avoid while covering the target, keep covering
		## the target — Nib can slide via talk placement instead.
	return out


static func _rect_shift_cost(a: Rect2, b: Rect2) -> float:
	return (
		absf(a.position.x - b.position.x)
		+ absf(a.position.y - b.position.y)
		+ absf(a.size.x - b.size.x)
		+ absf(a.size.y - b.size.y)
	)


static func _nudge_hand_on_screen(
	hand: Dictionary,
	psize: Vector2,
	tip_local: Vector2,
	target: Rect2,
	view: Rect2,
	avoid_rects: Array
) -> Dictionary:
	var out: Dictionary = hand.duplicate()
	var pos: Vector2 = out.get("position", Vector2.ZERO)
	var rot: float = float(out.get("rotation", 0.0))
	var approach: Vector2 = out.get("approach", Vector2.UP)
	var bob: float = float(out.get("bob_amp", 0.0))
	var ptr: Rect2 = pointer_rect_at(pos, psize, rot, bob, approach)
	## Slide the glove fully into the viewport without re-entering place_hand.
	var dx := 0.0
	var dy := 0.0
	if ptr.position.x < view.position.x + SCREEN_MARGIN:
		dx = view.position.x + SCREEN_MARGIN - ptr.position.x
	elif ptr.end.x > view.end.x - SCREEN_MARGIN:
		dx = view.end.x - SCREEN_MARGIN - ptr.end.x
	if ptr.position.y < view.position.y + SCREEN_MARGIN:
		dy = view.position.y + SCREEN_MARGIN - ptr.position.y
	elif ptr.end.y > view.end.y - SCREEN_MARGIN:
		dy = view.end.y - SCREEN_MARGIN - ptr.end.y
	if dx != 0.0 or dy != 0.0:
		pos += Vector2(dx, dy)
		ptr = pointer_rect_at(pos, psize, rot, bob, approach)
	## If the nudge put the glove on the target, step back along approach.
	if ptr.intersects(target) and approach.length() > 0.001:
		pos -= approach.normalized() * maxf(12.0, _edge_gap_for(target) + 8.0)
		ptr = pointer_rect_at(pos, psize, rot, bob, approach)
	## Try short steps to clear avoids — but stay beside the teach target.
	## Never walk into the wheel / off-screen just to clear a neighbor card.
	var max_away: float = maxf(target.size.x, target.size.y) * 0.5 + 100.0
	if _hand_hits_avoids(ptr, fingertip_world(pos, rot, tip_local), avoid_rects):
		var best_pos: Vector2 = pos
		var best_ptr: Rect2 = ptr
		var cleared := false
		for dir in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
			var trial_pos: Vector2 = pos
			var trial_ptr: Rect2 = ptr
			for _i in 10:
				trial_pos += dir.normalized() * 8.0
				if trial_pos.distance_to(target.get_center()) > max_away:
					break
				trial_ptr = pointer_rect_at(trial_pos, psize, rot, bob, approach)
				if not _ptr_fully_on_screen(trial_ptr, view):
					break
				if trial_ptr.intersects(target):
					continue
				if _hand_hits_avoids(trial_ptr, fingertip_world(trial_pos, rot, tip_local), avoid_rects):
					continue
				best_pos = trial_pos
				best_ptr = trial_ptr
				cleared = true
				break
			if cleared:
				break
		if cleared:
			pos = best_pos
			ptr = best_ptr
	out["position"] = pos
	out["tip"] = fingertip_world(pos, rot, tip_local)
	out["pointer_rect"] = ptr
	out["bob_amp"] = _safe_bob_amp(pos, rot, tip_local, psize, target, approach, bob)
	return out


static func _hand_hits_avoids(ptr: Rect2, tip: Vector2, avoid_rects: Array) -> bool:
	for a in avoid_rects:
		if typeof(a) != TYPE_RECT2:
			continue
		var ar: Rect2 = a
		if ar.size.x < 4.0 or ar.size.y < 4.0:
			continue
		if ptr.intersects(ar) or ar.has_point(tip):
			return true
	return false


static func _ptr_fully_on_screen(ptr: Rect2, view: Rect2) -> bool:
	var m: float = SCREEN_MARGIN
	return (
		ptr.position.x >= view.position.x + m - 0.5
		and ptr.position.y >= view.position.y + m - 0.5
		and ptr.end.x <= view.end.x - m + 0.5
		and ptr.end.y <= view.end.y - m + 0.5
	)


## If scoring/nudge left the glove off-screen or far from the teach, plant a
## visible seat beside the target. Never hide the finger.
static func _ensure_hand_visible(
	hand: Dictionary,
	psize: Vector2,
	tip_local: Vector2,
	target: Rect2,
	view: Rect2,
	avoid_rects: Array,
	reduce_motion: bool,
	bob_travel: float
) -> Dictionary:
	var out: Dictionary = hand.duplicate()
	var pos: Vector2 = out.get("position", Vector2.ZERO)
	var rot: float = float(out.get("rotation", 0.0))
	var approach: Vector2 = out.get("approach", Vector2.UP)
	var bob: float = float(out.get("bob_amp", 0.0))
	var ptr: Rect2 = pointer_rect_at(pos, psize, rot, bob, approach)
	var max_away: float = maxf(target.size.x, target.size.y) * 0.5 + 140.0
	var ok: bool = _ptr_fully_on_screen(ptr, view) and pos.distance_to(target.get_center()) <= max_away
	if ok:
		return out
	## Rebuild from named sides that keep the glove beside the target.
	var gap: float = _edge_gap_for(target)
	var view_center: Vector2 = view.get_center()
	var sides: Array = ["right", "left", "below_right", "below_left", "below", "above_right", "above_left"]
	var best: Dictionary = {}
	var best_score := -INF
	for s in sides:
		var ap: Vector2 = (SIDE_DIRS[s] as Vector2).normalized()
		var tip: Vector2 = edge_point(target, ap, gap)
		var r: float = ap.angle() - tip_local.angle()
		var p: Vector2 = tip - tip_local.rotated(r)
		var bamp: float = 0.0 if reduce_motion else bob_travel
		bamp = _safe_bob_amp(p, r, tip_local, psize, target, ap, bamp)
		var pr: Rect2 = pointer_rect_at(p, psize, r, bamp, ap)
		## Soft-clamp into view before scoring.
		if not _ptr_fully_on_screen(pr, view):
			var shift := Vector2.ZERO
			if pr.position.x < view.position.x + SCREEN_MARGIN:
				shift.x = view.position.x + SCREEN_MARGIN - pr.position.x
			elif pr.end.x > view.end.x - SCREEN_MARGIN:
				shift.x = view.end.x - SCREEN_MARGIN - pr.end.x
			if pr.position.y < view.position.y + SCREEN_MARGIN:
				shift.y = view.position.y + SCREEN_MARGIN - pr.position.y
			elif pr.end.y > view.end.y - SCREEN_MARGIN:
				shift.y = view.end.y - SCREEN_MARGIN - pr.end.y
			p += shift
			pr = pointer_rect_at(p, psize, r, bamp, ap)
			tip = fingertip_world(p, r, tip_local)
		if not _ptr_fully_on_screen(pr, view):
			continue
		if pr.intersects(target):
			continue
		var sc: float = _score_hand(pr, tip, target, view, avoid_rects, ap, view_center, false)
		## Strongly prefer seats that stay near the target after clamp.
		sc -= p.distance_to(target.get_center()) * 0.5
		if sc > best_score:
			best_score = sc
			best = {
				"position": p,
				"rotation": r,
				"approach": ap,
				"tip": tip,
				"side": s,
				"bob_amp": bamp,
				"pointer_rect": pr,
			}
	if not best.is_empty():
		return best
	## Absolute last resort: clamp the original seat fully into the view.
	var clamp_shift := Vector2.ZERO
	if ptr.position.x < view.position.x + SCREEN_MARGIN:
		clamp_shift.x = view.position.x + SCREEN_MARGIN - ptr.position.x
	elif ptr.end.x > view.end.x - SCREEN_MARGIN:
		clamp_shift.x = view.end.x - SCREEN_MARGIN - ptr.end.x
	if ptr.position.y < view.position.y + SCREEN_MARGIN:
		clamp_shift.y = view.position.y + SCREEN_MARGIN - ptr.position.y
	elif ptr.end.y > view.end.y - SCREEN_MARGIN:
		clamp_shift.y = view.end.y - SCREEN_MARGIN - ptr.end.y
	pos += clamp_shift
	ptr = pointer_rect_at(pos, psize, rot, bob, approach)
	out["position"] = pos
	out["tip"] = fingertip_world(pos, rot, tip_local)
	out["pointer_rect"] = ptr
	out["bob_amp"] = _safe_bob_amp(pos, rot, tip_local, psize, target, approach, bob)
	return out


static func _segment_crosses_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.size.x < 4.0 or r.size.y < 4.0:
		return false
	if r.has_point(a) or r.has_point(b):
		return true
	## Sample the segment; a true segment/AABB clip is unnecessary for this gate.
	for i in 8:
		var t: float = float(i) / 7.0
		if r.has_point(a.lerp(b, t)):
			return true
	return false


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
## Prefer `fit_highlight` when a viewport / avoid list is known — that is the
## shared on-screen + clear-of-Nib/hand rule for every beat and Nib lesson.
static func highlight_rect(target: Rect2, pad: float = HIGHLIGHT_PAD, min_px: float = MIN_HIGHLIGHT_PX) -> Rect2:
	var r := _valid_target(target)
	var grown := r.grow(pad)
	var need_x: float = maxf(0.0, min_px - grown.size.x) * 0.5
	var need_y: float = maxf(0.0, min_px - grown.size.y) * 0.5
	if need_x > 0.0 or need_y > 0.0:
		grown = grown.grow_individual(need_x, need_y, need_x, need_y)
	return grown


## Shared teach-box rule for every tutorial beat and Nib lesson:
## - hugs the teach target (never relocates onto a different element)
## - fully on screen including the drawn ring grow (RING_DRAW_PAD)
## - may shrink / clip to clear Nib, but only while still covering the target
static func fit_highlight(
	target: Rect2,
	viewport_rect: Rect2 = Rect2(),
	avoid_rects: Array = [],
	pad: float = HIGHLIGHT_PAD,
	min_px: float = MIN_HIGHLIGHT_PX,
	max_w: float = MAX_HIGHLIGHT_W,
	max_h: float = MAX_HIGHLIGHT_H
) -> Rect2:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var core: Rect2 = _valid_target(target)
	var hug: Rect2 = _hug_target(core, max_w, max_h)
	var hi: Rect2 = highlight_rect(hug, pad, min_px)
	## Edge reserve covers the ink ring grow so the visible gold stays on-screen.
	var edge: float = SCREEN_MARGIN + RING_DRAW_PAD
	hi = _anchor_highlight_on_screen(hi, core, view, edge)
	## Only avoid foreign chrome (e.g. Nib). Skip avoids that contain the target
	## itself (hand row when teaching a hand card, etc.).
	var foreign: Array = _avoids_foreign_to_target(avoid_rects, core)
	hi = _clip_highlight_clear_of_avoids(hi, core, view, foreign, edge)
	hi = _anchor_highlight_on_screen(hi, core, view, edge)
	## Absolute rule: if we somehow lost the target, fall back to a padded
	## on-screen cover of the target alone — never a relocated empty box.
	if not _highlight_covers_target(hi, core):
		hi = highlight_rect(_hug_target(core, max_w, max_h), pad, min_px)
		hi = _anchor_highlight_on_screen(hi, core, view, edge)
	return hi


## Keep a rect fully inside the viewport with a uniform margin.
static func clamp_rect_on_screen(r: Rect2, viewport_rect: Rect2, margin: float = SCREEN_MARGIN) -> Rect2:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var out: Rect2 = r
	var m: float = maxf(0.0, margin)
	var max_w: float = maxf(32.0, view.size.x - m * 2.0)
	var max_h: float = maxf(32.0, view.size.y - m * 2.0)
	if out.size.x > max_w:
		out.size.x = max_w
	if out.size.y > max_h:
		out.size.y = max_h
	if out.position.x < view.position.x + m:
		out.position.x = view.position.x + m
	if out.position.y < view.position.y + m:
		out.position.y = view.position.y + m
	if out.end.x > view.end.x - m:
		out.position.x = view.end.x - m - out.size.x
	if out.end.y > view.end.y - m:
		out.position.y = view.end.y - m - out.size.y
	## Final clamp if the box is still taller/wider than the safe area.
	out.position.x = clampf(out.position.x, view.position.x + m, maxf(view.position.x + m, view.end.x - m - out.size.x))
	out.position.y = clampf(out.position.y, view.position.y + m, maxf(view.position.y + m, view.end.y - m - out.size.y))
	return out


## True when the highlight still teaches `target` (center inside, or most of it covered).
static func highlight_covers_target(hi: Rect2, target: Rect2) -> bool:
	return _highlight_covers_target(hi, target)


## True when a leader / dashed shaft from→to is short enough and does not cross
## the play area (wheel / hand band). Beats that need a long shaft pass allow_leader.
static func leader_path_ok(
	from_pt: Vector2,
	to_pt: Vector2,
	viewport_rect: Rect2 = Rect2(),
	play_area: Rect2 = Rect2()
) -> bool:
	if from_pt.x > 100000.0 or to_pt.x > 100000.0:
		return false
	var dist: float = from_pt.distance_to(to_pt)
	if dist < 12.0:
		return false
	if dist > LEADER_MAX_LEN:
		return false
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var area: Rect2 = play_area
	if area.size.x < 8.0 or area.size.y < 8.0:
		## Default play band: central wheel + hand strip.
		area = Rect2(
			view.position.x + view.size.x * 0.18,
			view.position.y + view.size.y * 0.12,
			view.size.x * 0.64,
			view.size.y * 0.78
		)
	## A short shaft that only grazes the rim of the play area is fine; a long
	## diagonal through the middle is not.
	if dist > LEADER_PLAY_CROSS_LEN * 0.5 and _segment_crosses_rect(from_pt, to_pt, area.grow(-24.0)):
		return false
	return true


## Full dialogue spotlight: hand + ring + dim hole + optional short line from Nib.
## `dialog_rect` stays undimmed / is avoided by the hand. Returns:
## { hand, highlight, from_line, to_line, position, rotation, tip, side, bob_amp,
##   pointer_rect, approach, target, dim_alpha, ring_width }.
## Leader lines are OFF by default (`allow_leader=false`) so Nib lessons do not
## draw a shaft across the wheel/hand unless the caller opts in.
static func place_spotlight(
	target_rect: Rect2,
	viewport_rect: Rect2,
	dialog_rect: Rect2 = Rect2(),
	avoid_rects: Array = [],
	prefer_side: String = "",
	reduce_motion: bool = false,
	allow_leader: bool = false,
	play_area: Rect2 = Rect2()
) -> Dictionary:
	var view := viewport_rect
	if view.size.x < 8.0 or view.size.y < 8.0:
		view = Rect2(Vector2.ZERO, DESIGN_VIEW)
	var avoids: Array = avoid_rects.duplicate()
	if dialog_rect.size.x > 8.0 and dialog_rect.size.y > 8.0:
		avoids.append(dialog_rect)
	var hi: Rect2 = fit_highlight(target_rect, view, avoids)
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
	var tip: Vector2 = hand.get("tip", edge_point(hi, hand.get("approach", Vector2.UP), _edge_gap_for(hi)))
	var from_line := Vector2.INF
	var to_line: Vector2 = tip
	if allow_leader and dialog_rect.size.x > 8.0:
		var candidate: Vector2 = panel_edge_toward(dialog_rect, tip)
		if leader_path_ok(candidate, tip, view, play_area):
			from_line = candidate
			to_line = edge_point(hi, (tip - from_line).normalized(), _edge_gap_for(hi))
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
