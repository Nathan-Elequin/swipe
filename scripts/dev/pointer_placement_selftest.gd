extends SceneTree
## PointerPlacement math: hand never parks on the dialog, tip/arrowhead stay outside the target.
## Run: godot --headless --path . --script res://scripts/dev/pointer_placement_selftest.gd
## Expect: POINTER_PLACEMENT_OK


const OK_MARK := "POINTER_PLACEMENT_OK"
const FAIL_MARK := "POINTER_PLACEMENT_FAIL"
const P := preload("res://scripts/ui/pointer_placement.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []
	var view := Rect2(Vector2.ZERO, P.DESIGN_VIEW)

	## Wall map above the shelf; talk bar at the bottom (keys-found / continue-mission case).
	var map := Rect2(900, 180, 160, 120)
	var dialog := Rect2(120, 860, 1440, 150)
	var spot: Dictionary = P.place_spotlight(map, view, dialog, [], "", true)
	var tip: Vector2 = spot.get("tip", Vector2.ZERO)
	var hand_pos: Vector2 = spot.get("position", Vector2.ZERO)
	var ptr: Rect2 = spot.get("pointer_rect", Rect2())
	var hi: Rect2 = spot.get("highlight", Rect2())
	failed = _check(rows, failed, "map.highlight_covers_map", hi.encloses(map) or hi.intersects(map)) or failed
	failed = _check(rows, failed, "map.hand_not_on_dialog", not ptr.intersects(dialog)) or failed
	failed = _check(rows, failed, "map.hand_not_default_dialog_edge", hand_pos.y < dialog.position.y - 8.0) or failed
	failed = _check(rows, failed, "map.tip_outside_art", not map.has_point(tip)) or failed
	## Tip sits just outside the gold ring (highlight), not buried in the mountain art.
	failed = _check(rows, failed, "map.tip_outside_ring_fill", not hi.has_point(tip)) or failed
	failed = _check(rows, failed, "map.tip_near_ring", hi.grow(P.EDGE_GAP + 4.0).has_point(tip)) or failed
	var approach: Vector2 = spot.get("approach", Vector2.UP)
	var head: Vector2 = P.arrowhead_center(tip, approach, 20.0)
	failed = _check(rows, failed, "map.arrowhead_outside_art", not map.has_point(head)) or failed
	failed = _check(rows, failed, "map.arrowhead_outside_ring", not hi.has_point(head)) or failed
	## Prefer a side with room (below / right of map above the shelf) over sitting on the bar.
	var side := str(spot.get("side", ""))
	failed = _check(
		rows, failed, "map.side_has_room",
		side in ["below_right", "below", "below_left", "right", "left"]
	) or failed

	## Verdant lamp: small target near mid-board; dialog bottom — hand must leave the bar.
	var lamp := Rect2(720, 340, 48, 48)
	var lamp_spot: Dictionary = P.place_spotlight(lamp, view, dialog, [], "", true)
	var lamp_ptr: Rect2 = lamp_spot.get("pointer_rect", Rect2())
	failed = _check(rows, failed, "lamp.hand_not_on_dialog", not lamp_ptr.intersects(dialog)) or failed
	failed = _check(
		rows, failed, "lamp.tip_outside",
		not lamp.has_point(lamp_spot.get("tip", Vector2.ZERO))
	) or failed

	## New! star: tiny badge still gets a readable highlight (≥48px).
	var star := Rect2(520, 900, 18, 18)
	var star_hi: Rect2 = P.highlight_rect(star)
	failed = _check(rows, failed, "star.min_highlight", star_hi.size.x >= 48.0 and star_hi.size.y >= 48.0) or failed
	var star_spot: Dictionary = P.place_spotlight(star, view, Rect2(120, 760, 1440, 140), [], "", true)
	failed = _check(
		rows, failed, "star.hand_not_on_dialog",
		not (star_spot.get("pointer_rect", Rect2()) as Rect2).intersects(Rect2(120, 760, 1440, 140))
	) or failed

	## Unresolvable / off-screen target.
	failed = _check(rows, failed, "resolvable.on", P.target_resolvable(map, view)) or failed
	failed = _check(
		rows, failed, "resolvable.off",
		not P.target_resolvable(Rect2(-400, -400, 40, 40), view)
	) or failed
	failed = _check(
		rows, failed, "resolvable.tiny",
		not P.target_resolvable(Rect2(100, 100, 1, 1), view)
	) or failed

	## Forced side override.
	var forced: Dictionary = P.place_hand(map, P.GLOVE_DRAWN_SIZE, P.FINGERTIP_LOCAL, view, [dialog], "left", true, 0.0)
	failed = _check(rows, failed, "forced.side_left", str(forced.get("side", "")) == "left") or failed
	failed = _check(
		rows, failed, "forced.left_avoids_dialog",
		not (forced.get("pointer_rect", Rect2()) as Rect2).intersects(dialog)
	) or failed

	## Arrow shaft tip stays on the outside rim.
	var arrow: Dictionary = P.place_arrow(map, view, Vector2(840, 900), [dialog], "", P.EDGE_GAP)
	failed = _check(rows, failed, "arrow.to_outside", not map.has_point(arrow.get("to", Vector2.ZERO))) or failed

	## Guide packs tip + hand.
	var guide: Dictionary = P.place_guide(map, view, [dialog], "below_right", true, Vector2.INF)
	failed = _check(rows, failed, "guide.side", str(guide.get("side", "")) == "below_right") or failed
	failed = _check(rows, failed, "guide.tip_outside", not map.has_point(guide.get("tip", Vector2.ZERO))) or failed

	## Default spotlight: no long leader from the dialog across the board.
	var fl = spot.get("from_line", Vector2.INF)
	failed = _check(rows, failed, "spotlight.no_default_leader", typeof(fl) != TYPE_VECTOR2 or fl.x > 100000.0) or failed
	failed = _check(rows, failed, "leader.reject_long_cross", not P.leader_path_ok(Vector2(1200, 400), Vector2(400, 900), view)) or failed

	## Off-screen raw target clamps fully inside the view (incl. ring draw pad).
	var clipped: Rect2 = P.fit_highlight(Rect2(1500, -20, 200, 140), view, [dialog])
	failed = _check(rows, failed, "fit.on_screen", view.encloses(clipped.grow(-0.5))) or failed
	failed = _check(
		rows, failed, "fit.ring_pad_top",
		clipped.position.y >= view.position.y + P.SCREEN_MARGIN + P.RING_DRAW_PAD - 0.01
	) or failed
	## Hotbar avoid must not relocate a hand-card highlight off its card.
	var card := Rect2(640, 900, 110, 140)
	var hotbar := Rect2(200, 920, 1280, 160)
	var card_hi: Rect2 = P.fit_highlight(card, view, [hotbar, dialog])
	failed = _check(rows, failed, "fit.hand_card_anchored", P.highlight_covers_target(card_hi, card)) or failed

	_finish(failed, rows)


func _check(rows: Array, failed: bool, id: String, ok: bool) -> bool:
	rows.append("%s %s" % ["PASS" if ok else "FAIL", id])
	if not ok:
		push_error("POINTER_PLACEMENT fail: %s" % id)
	return failed or not ok


func _finish(failed: bool, rows: Array) -> void:
	for r in rows:
		print(r)
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
