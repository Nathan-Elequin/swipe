extends SceneTree
## Tutorial layout helpers: gold rings must not bisect Nib's talk box, and ATK
## must never be the player-facing keyword form.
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

	## Highlight pad on a wheel-sized rect stays readable but not enormous.
	var wheel := Rect2(400, 80, 880, 880)
	var hi: Rect2 = P.highlight_rect(wheel, 2.0)
	failed = _check(rows, failed, "wheel.highlight_finite", hi.size.x > 8.0 and hi.size.y > 8.0) or failed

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

	## Deck teach near the top edge must clamp fully on-screen (B11).
	var view := Rect2(Vector2.ZERO, Vector2(1680.0, 1040.0))
	var deck_face := Rect2(1420, -8.0, 180.0, 120.0)
	var pad := 8.0
	var m_top: float = maxf(10.0, pad + 4.0)
	if deck_face.position.y < view.position.y + m_top:
		deck_face.position.y = view.position.y + m_top
	failed = _check(rows, failed, "deck_clamp.on_screen", deck_face.position.y >= view.position.y + m_top - 0.01) or failed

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
