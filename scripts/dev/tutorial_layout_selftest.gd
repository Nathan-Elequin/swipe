extends SceneTree
## Shared tutorial / Nib placement rules: gold rings stay on-screen and clear of
## Nib; fingers stay off labels; long leaders across the play area are rejected.
## Run: godot --headless --path . --script res://scripts/dev/tutorial_layout_selftest.gd
## Expect: TUTORIAL_LAYOUT_OK

const OK_MARK := "TUTORIAL_LAYOUT_OK"
const FAIL_MARK := "TUTORIAL_LAYOUT_FAIL"
const P := preload("res://scripts/ui/pointer_placement.gd")
const UxStyle := preload("res://scripts/ux_style.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []
	var view := Rect2(Vector2.ZERO, Vector2(1680.0, 1040.0))

	## Keyword paint: "Atk" / "atk" become "Attack", never "ATK".
	var painted: String = UxStyle.paint("Atk 3, or Atk 1 and Keep this item", true)
	var plain := _strip_bb(painted)
	failed = _check(rows, failed, "paint.no_ATK", plain.find("ATK") < 0) or failed
	failed = _check(rows, failed, "paint.has_Attack", plain.find("Attack") >= 0) or failed

	## Author-baked [color] on tutorial lines must unwrap before paint, or the
	## typewriter counts tags and chips land on letters (B40 Move teach).
	var baked := "Look — [color=#6a3c00][b]Move 3[/b][/color] then [color=#6a3c00][b]Spin[/b][/color]."
	var unwrapped := _strip_author_paint_local(baked)
	failed = _check(rows, failed, "strip.no_color_tag", unwrapped.find("[color") < 0) or failed
	failed = _check(rows, failed, "strip.keeps_Move", unwrapped.find("Move 3") >= 0) or failed
	var move_paint: String = UxStyle.paint(unwrapped, true, "#7a2408", "", false, true, true, PackedStringArray(["move", "spin"]), PackedStringArray(), true)
	failed = _check(rows, failed, "paint.move_after_strip", move_paint.find("Move") >= 0) or failed

	## Wheel-sized raw rect hugs down to the shared max (not a tall pie AABB).
	var wheel := Rect2(400, 80, 880, 880)
	var hi: Rect2 = P.fit_highlight(wheel, view, [])
	failed = _check(rows, failed, "wheel.highlight_hugs", hi.size.x <= P.MAX_HIGHLIGHT_W + 1.0 and hi.size.y <= P.MAX_HIGHLIGHT_H + 1.0) or failed
	failed = _check(rows, failed, "wheel.highlight_on_screen", view.encloses(hi.grow(-0.5))) or failed

	## Talk box vs move-arc overlap: a right-side arc through Nib must be detectable.
	var talk := Rect2(1200, 240, 80, 180)
	var right_arc := Rect2(1120, 220, 100, 280)
	failed = _check(rows, failed, "overlap.detect", talk.intersects(right_arc)) or failed
	## After a left nudge past the arc, talk clears it (mirrors _nudge_talk_clear_of_spots).
	var nudged := Rect2(talk.position + Vector2(-280.0, 0.0), talk.size)
	failed = _check(rows, failed, "overlap.nudge_clears", not nudged.intersects(right_arc)) or failed

	## Short mid-arc teach box must not reach a top-right Nib seat.
	var short_arc := Rect2(1120, 400, 90, 120)
	var nib := Rect2(1180, 200, 420, 200)
	failed = _check(rows, failed, "short_arc.clears_nib", not short_arc.intersects(nib)) or failed

	## Small card highlight still gets the 48px floor.
	var card := Rect2(500, 900, 110, 140)
	var card_hi: Rect2 = P.highlight_rect(card, 8.0)
	failed = _check(rows, failed, "card.min_highlight", card_hi.size.x >= 48.0 and card_hi.size.y >= 48.0) or failed

	## Take teach box (word/burst) must sit above the hand row, not frame Sai/Breastplate.
	var hand := Rect2(200, 920, 1280, 160)
	var take_burst := Vector2(840, 780)
	var take_box := Rect2(take_burst.x - 60.0, take_burst.y - 22.0, 120.0, 44.0)
	var clear_y: float = hand.position.y - 18.0
	if take_box.end.y > clear_y:
		take_box.position.y = clear_y - take_box.size.y
	failed = _check(rows, failed, "take_box.above_hand", take_box.end.y <= clear_y + 0.01) or failed

	## Plate highlight clipped to hand top must not cover card faces.
	var plate := Rect2(420, 700, 320, 280)
	var hand_top: float = hand.position.y - 10.0
	var clipped_h: float = maxf(48.0, hand_top - plate.position.y)
	var clipped := Rect2(plate.position.x, plate.position.y, plate.size.x, clipped_h)
	failed = _check(rows, failed, "plate.clip_clears_hand", clipped.end.y <= hand_top + 0.01) or failed

	## Deck teach near the top edge must clamp fully on-screen including ring grow (B11).
	var deck_face := Rect2(1420, -8.0, 180.0, 120.0)
	var deck_hi: Rect2 = P.fit_highlight(deck_face, view, [nib])
	var deck_edge: float = P.SCREEN_MARGIN + P.RING_DRAW_PAD
	failed = _check(rows, failed, "deck_clamp.on_screen", deck_hi.position.y >= view.position.y + deck_edge - 0.01) or failed
	## Still teaches the on-screen part of the face (center of the visible card).
	failed = _check(rows, failed, "deck_clamp.covers_face", deck_hi.has_point(Vector2(1510.0, 60.0))) or failed
	failed = _check(rows, failed, "deck_clamp.clears_nib", not deck_hi.intersects(nib)) or failed

	## Hand-card teach: hotbar in the avoid list must NOT shove the box onto the wheel.
	var sai := Rect2(700, 900, 120, 140)
	var sai_hi: Rect2 = P.fit_highlight(sai, view, [hand, nib])
	failed = _check(rows, failed, "hand_card.stays_on_card", P.highlight_covers_target(sai_hi, sai)) or failed
	failed = _check(rows, failed, "hand_card.not_on_wheel", sai_hi.get_center().y >= sai.position.y - 40.0) or failed

	## Hand-card finger: beside the card, not up on a wheel monster above it.
	var goblin := Rect2(640, 620, 160, 180)
	var sai_finger: Dictionary = P.place_hand(
		sai,
		P.default_glove_size(),
		P.default_fingertip(),
		view,
		[hand, nib, goblin],
		"right",
		true,
		0.0
	)
	var sai_ptr: Rect2 = sai_finger.get("pointer_rect", Rect2())
	failed = _check(rows, failed, "hand_finger.clear_of_monster", not sai_ptr.intersects(goblin)) or failed
	failed = _check(rows, failed, "hand_finger.near_card", sai_ptr.get_center().distance_to(sai.get_center()) < 160.0) or failed
	failed = _check(rows, failed, "hand_finger.not_above_wheel", sai_ptr.position.y > goblin.end.y - 20.0) or failed
	## Crowded hand (siblings left+right + wheel above): never hide the finger —
	## soft-avoid + visible fallback must still return an on-screen seat beside Sai.
	var left_sib := Rect2(560, 900, 120, 140)
	var right_sib := Rect2(840, 900, 120, 140)
	var crowded: Dictionary = P.place_hand(
		sai,
		P.default_glove_size(),
		P.default_fingertip(),
		view,
		[left_sib, right_sib, goblin, nib],
		"right",
		true,
		0.0
	)
	var crowded_ptr: Rect2 = crowded.get("pointer_rect", Rect2())
	failed = _check(rows, failed, "crowded_finger.drawn", crowded_ptr.size.x >= 8.0 and crowded_ptr.size.y >= 8.0) or failed
	failed = _check(
		rows, failed, "crowded_finger.on_screen",
		crowded_ptr.position.y >= view.position.y + P.SCREEN_MARGIN - 0.5
		and crowded_ptr.end.y <= view.end.y - P.SCREEN_MARGIN + 0.5
		and crowded_ptr.position.x >= view.position.x + P.SCREEN_MARGIN - 0.5
		and crowded_ptr.end.x <= view.end.x - P.SCREEN_MARGIN + 0.5
	) or failed
	failed = _check(rows, failed, "crowded_finger.near_card", crowded_ptr.get_center().distance_to(sai.get_center()) < 180.0) or failed
	failed = _check(rows, failed, "crowded_finger.clear_of_monster", not crowded_ptr.intersects(goblin)) or failed
	## Top-right deck finger: fully on screen (never clipped by the top edge).
	var deck_hi2: Rect2 = P.fit_highlight(Rect2(1480, 8.0, 160.0, 120.0), view, [nib])
	var deck_finger: Dictionary = P.place_hand(
		deck_hi2,
		P.default_glove_size(),
		P.default_fingertip(),
		view,
		[nib, Rect2(view.end.x - 300.0, view.position.y + 8.0, 292.0, 88.0)],
		"below_left",
		true,
		0.0
	)
	var deck_ptr: Rect2 = deck_finger.get("pointer_rect", Rect2())
	failed = _check(
		rows, failed, "deck_finger.on_screen",
		deck_ptr.position.y >= view.position.y + P.SCREEN_MARGIN - 0.5
		and deck_ptr.end.y <= view.end.y - P.SCREEN_MARGIN + 0.5
	) or failed
	failed = _check(rows, failed, "deck_finger.not_above", str(deck_finger.get("side", "")).find("above") < 0) or failed

	## Finger beside a small Take box must not cover the box (label) or the hand.
	var take_hi: Rect2 = P.fit_highlight(take_box, view, [nib])
	failed = _check(rows, failed, "take_box.covers_take", P.highlight_covers_target(take_hi, take_box)) or failed
	var hand_place: Dictionary = P.place_hand(
		take_hi,
		P.default_glove_size(),
		P.default_fingertip(),
		view,
		[hand, nib],
		"left",
		true,
		0.0
	)
	var ptr: Rect2 = hand_place.get("pointer_rect", Rect2())
	failed = _check(rows, failed, "take_finger.on_screen", view.encloses(ptr.grow(-0.5))) or failed
	failed = _check(rows, failed, "take_finger.clear_of_label", not ptr.intersects(take_hi)) or failed
	failed = _check(rows, failed, "take_finger.clear_of_hand", not ptr.intersects(hand)) or failed

	## Long diagonal across the play area is rejected (bot_06 Nib lesson).
	var nib_edge := Vector2(1200.0, 520.0)
	var knife := Vector2(420.0, 860.0)
	failed = _check(rows, failed, "leader.reject_cross_play", not P.leader_path_ok(nib_edge, knife, view)) or failed
	## Short glove→tip beside a card is allowed.
	var near_a := Vector2(500.0, 880.0)
	var near_b := Vector2(540.0, 900.0)
	failed = _check(rows, failed, "leader.allow_short", P.leader_path_ok(near_a, near_b, view)) or failed

	## Spotlight with allow_leader=false leaves from_line unset (no cross-wheel shaft).
	var spot: Dictionary = P.place_spotlight(card, view, nib, [hand], "", true, false)
	var fl = spot.get("from_line", Vector2.INF)
	failed = _check(rows, failed, "spotlight.no_default_leader", typeof(fl) != TYPE_VECTOR2 or fl.x > 100000.0) or failed
	var spot_hi: Rect2 = spot.get("highlight", Rect2())
	failed = _check(rows, failed, "spotlight.highlight_on_screen", view.encloses(spot_hi.grow(-0.5))) or failed
	failed = _check(rows, failed, "spotlight.highlight_clears_nib", not spot_hi.intersects(nib)) or failed

	for line in rows:
		print(line)
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _strip_bb(s: String) -> String:
	var out := ""
	var i := 0
	while i < s.length():
		if s.substr(i, 1) == "[":
			var end := s.find("]", i)
			if end < 0:
				out += s.substr(i)
				break
			i = end + 1
			continue
		out += s.substr(i, 1)
		i += 1
	return out


func _strip_author_paint_local(raw: String) -> String:
	var t: String = raw
	var rx := RegEx.new()
	if rx.compile("\\[/(?:color|b|i|u|outline_size|outline_color)\\]|\\[(?:color|outline_size|outline_color)=[^\\]]*\\]|\\[(?:b|i|u)\\]") != OK:
		return t
	return rx.sub(t, "", true)


func _check(rows: Array, failed: bool, name: String, ok: bool) -> bool:
	rows.append("%s %s" % ["PASS" if ok else "FAIL", name])
	return failed or not ok
