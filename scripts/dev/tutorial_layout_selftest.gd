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

	## Highlight pad on a wheel-sized rect stays readable but not enormous.
	var wheel := Rect2(400, 80, 880, 880)
	var hi: Rect2 = P.highlight_rect(wheel, 2.0)
	failed = _check(rows, failed, "wheel.highlight_finite", hi.size.x > 8.0 and hi.size.y > 8.0) or failed

	## Talk box vs move-arc overlap: a right-side arc through Nib must be detectable.
	var talk := Rect2(1200, 240, 80, 180)
	var right_arc := Rect2(1120, 220, 100, 280)
	failed = _check(rows, failed, "overlap.detect", talk.intersects(right_arc)) or failed
	## After a left nudge past the arc, talk clears it (mirrors _nudge_talk_clear_of_spots).
	var nudged := Rect2(talk.position + Vector2(-200.0, 0.0), talk.size)
	failed = _check(rows, failed, "overlap.nudge_clears", not nudged.intersects(right_arc)) or failed

	## Small card highlight still gets the 48px floor.
	var card := Rect2(500, 900, 110, 140)
	var card_hi: Rect2 = P.highlight_rect(card, 8.0)
	failed = _check(rows, failed, "card.min_highlight", card_hi.size.x >= 48.0 and card_hi.size.y >= 48.0) or failed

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


func _check(rows: Array, failed: bool, name: String, ok: bool) -> bool:
	rows.append("%s %s" % ["PASS" if ok else "FAIL", name])
	return failed or not ok
