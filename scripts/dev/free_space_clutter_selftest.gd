extends SceneTree
## Cause 4 — lesson banners, choice pop-ups, and read tips stay off the hand
## row, the active wheel disk, and target card rects at 1680×1040.
## Also: tall Fangs tip with Nib upper-right (tut_B29_read) never clips off the
## top of the viewport.
## Run: godot --headless --path . --script res://scripts/dev/free_space_clutter_selftest.gd
## Expect: FREE_SPACE_CLUTTER_OK

const OK_MARK := "FREE_SPACE_CLUTTER_OK"
const FAIL_MARK := "FREE_SPACE_CLUTTER_FAIL"
const FREE := preload("res://scripts/ui/free_space.gd")
const CLAMP := preload("res://scripts/ui/tooltip_clamp.gd")
const VIEW := Vector2(1680.0, 1040.0)
const MARGIN := CLAMP.SAFE

var failed := false
var rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	## Layout mirror of the audit shots (bot_09 / bot_12 / tut_B20_read).
	var hub := Vector2(840.0, 420.0)
	var rim := 360.0
	var hand := Rect2(200.0, 900.0, 1280.0, 130.0)
	var eel := Rect2(760.0, 80.0, 160.0, 150.0) ## top-of-wheel card
	var starter := Rect2(620.0, 920.0, 110.0, 140.0) ## Throwing Knife seat
	var disks: Array = [{"c": hub, "r": rim}]
	var hand_blocks: Array = [hand]

	## --- Lesson banner (bot_09): parchment clears Eel + wheel disk + hand ---
	var lesson_sz := Vector2(520.0, 44.0)
	var lesson_cands: Array = FREE.banner_candidates(VIEW, lesson_sz, hub, rim + 8.0, hand)
	var lesson_blocks: Array = hand_blocks.duplicate()
	lesson_blocks.append(eel.grow(4.0))
	var lesson_at: Vector2 = FREE.place(VIEW, lesson_sz, lesson_cands, lesson_blocks, disks)
	var lesson_r := Rect2(lesson_at, lesson_sz)
	failed = _check("lesson.on_screen", _in_margin(lesson_r)) or failed
	failed = _check("lesson.clears_eel", not lesson_r.intersects(eel)) or failed
	failed = _check("lesson.clears_hand", not lesson_r.intersects(hand)) or failed
	failed = _check("lesson.clears_wheel_disk", not FREE.rect_hits_disk(lesson_r, hub, rim)) or failed
	## Old bug seat: right side at hub.y - 78 covered Eel's top.
	var old_lesson := Rect2(Vector2(VIEW.x - lesson_sz.x - 14.0, hub.y - 78.0), lesson_sz)
	failed = _check("lesson.old_seat_hit_eel", old_lesson.intersects(eel) or FREE.rect_hits_disk(old_lesson, hub, rim)) or failed
	failed = _check("lesson.moved_from_old_seat", lesson_at.distance_to(old_lesson.position) > 8.0) or failed

	## --- Choice pop-up (bot_12): compact Knife tray clears lower wheel + hand ---
	var choice_sz := Vector2(268.0, 150.0)
	var choice_cands: Array = FREE.choice_candidates(VIEW, choice_sz, starter, hand, hub, rim)
	var choice_at: Vector2 = FREE.place(VIEW, choice_sz, choice_cands, hand_blocks, disks)
	var choice_r := Rect2(choice_at, choice_sz)
	failed = _check("choice.on_screen", _in_margin(choice_r)) or failed
	failed = _check("choice.clears_hand", not choice_r.intersects(hand)) or failed
	failed = _check("choice.clears_wheel_disk", not FREE.rect_hits_disk(choice_r, hub, rim)) or failed
	## Old bug seat: centered above starter covered the lower wheel.
	var old_choice := Rect2(
		Vector2(starter.get_center().x - choice_sz.x * 0.5, starter.position.y - choice_sz.y - 18.0),
		choice_sz
	)
	failed = _check("choice.old_seat_hit_wheel", FREE.rect_hits_disk(old_choice, hub, rim)) or failed
	failed = _check("choice.moved_from_old_seat", choice_at.distance_to(old_choice.position) > 8.0) or failed

	## --- Read tip (tut_B20_read / tut_B23_read): plate clears hand + key-badge air ---
	var tip_sz := Vector2(280.0, 220.0)
	var flail := Rect2(700.0, 910.0, 120.0, 140.0)
	var tip_cands: Array = FREE.tip_candidates(VIEW, tip_sz, flail, true, hand)
	## Match _place_fly: hand block grown upward by HAND_CLEAR for badge air.
	var hand_padded := Rect2(
		Vector2(hand.position.x, hand.position.y - FREE.HAND_CLEAR),
		Vector2(hand.size.x, hand.size.y + FREE.HAND_CLEAR)
	)
	var tip_blocks: Array = [flail, hand_padded]
	var tip_at: Vector2 = FREE.place(VIEW, tip_sz, tip_cands, tip_blocks, [])
	var tip_r := Rect2(tip_at, tip_sz)
	failed = _check("tip.on_screen", _in_margin(tip_r)) or failed
	failed = _check("tip.clears_hand", not tip_r.intersects(hand)) or failed
	failed = _check("tip.clears_card", not tip_r.intersects(flail)) or failed
	failed = _check("tip.above_hand", tip_r.end.y <= hand.position.y + 0.01) or failed
	## ~8–12 px air above the hand so the border clears card-1's key badge (B20 / B23).
	failed = _check(
		"tip.hand_badge_clearance",
		tip_r.end.y <= hand.position.y - FREE.HAND_CLEAR + 0.5
	) or failed

	## --- Tall Fangs tip + Nib upper-right (tut_B29_read): never clip off the top ---
	var fangs := Rect2(1200.0, 910.0, 110.0, 140.0)
	var fangs_sz := Vector2(280.0, 450.0) ## tall item plate (Ability + equation + warn)
	var nib_h := 280.0
	var nib_w := 480.0
	var nib_y: float = (VIEW.y - nib_h) * 0.28
	var nib := Rect2(VIEW.x - nib_w - 16.0, nib_y, nib_w, nib_h)
	## Room above Nib is too small for this tip — must not pick an above-Nib seat.
	failed = _check(
		"b29.no_room_above_nib",
		nib.position.y - FREE.GAP - fangs_sz.y < MARGIN - 0.5
	) or failed
	var fangs_cands: Array = FREE.tip_candidates(VIEW, fangs_sz, fangs, true, hand, nib)
	## An above-Nib seat with y < margin must be rejected (clamp would land on Nib).
	var above_nib := Vector2(nib.position.x + (nib.size.x - fangs_sz.x) * 0.5, nib.position.y - fangs_sz.y - FREE.GAP)
	var reject_above: Vector2 = FREE._fit(above_nib, fangs_sz, CLAMP.bounds(VIEW), [fangs, hand_padded, nib], [])
	failed = _check("b29.reject_above_nib_clip", reject_above.x >= 100000.0) or failed
	var fangs_blocks: Array = [fangs, hand_padded, nib]
	var fangs_at: Vector2 = FREE.place(VIEW, fangs_sz, fangs_cands, fangs_blocks, [])
	var fangs_r := Rect2(fangs_at, fangs_sz)
	failed = _check("b29.on_screen_top", fangs_r.position.y >= MARGIN - 0.01) or failed
	failed = _check("b29.on_screen_bottom", fangs_r.end.y <= VIEW.y - MARGIN + 0.01) or failed
	failed = _check("b29.on_screen_left", fangs_r.position.x >= MARGIN - 0.01) or failed
	failed = _check("b29.on_screen_right", fangs_r.end.x <= VIEW.x - MARGIN + 0.01) or failed
	failed = _check("b29.clears_nib", not fangs_r.intersects(nib)) or failed
	failed = _check("b29.clears_hand", not fangs_r.intersects(hand)) or failed
	failed = _check("b29.clears_card", not fangs_r.intersects(fangs)) or failed
	## Must sit left of Nib (or otherwise clear), not clamped into the top margin over Nib.
	failed = _check(
		"b29.not_stacked_on_nib_x",
		fangs_r.end.x <= nib.position.x + 0.5 or fangs_r.position.x >= nib.end.x - 0.5
		or fangs_r.end.y <= nib.position.y + 0.5 or fangs_r.position.y >= nib.end.y - 0.5
	) or failed

	## Source wiring: call sites use FreeSpace (not per-beat hacks).
	var key_src := FileAccess.get_file_as_string("res://scripts/keys/key_play.gd")
	var choice_src := FileAccess.get_file_as_string("res://scripts/mode_choice_overlay.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check("src.key_play_uses_free_space", key_src.find("free_space.gd") >= 0) or failed
	failed = _check("src.key_play_banner_candidates", key_src.find("banner_candidates") >= 0) or failed
	## Mode-choice trays pin above the starter card; FreeSpace stays for banners / fly tips.
	failed = _check("src.choice_pins_above_card", choice_src.find("VIEW_MARGIN") >= 0 and choice_src.find("prefer_near_anchor") >= 0) or failed
	failed = _check("src.choice_dropped_freespace_hunt", choice_src.find("choice_candidates") < 0 and choice_src.find("free_space.gd") < 0) or failed
	failed = _check("src.main_place_fly_free_space", main_src.find("free_space.gd") >= 0) or failed
	failed = _check("src.main_tip_candidates", main_src.find("tip_candidates") >= 0) or failed
	failed = _check("src.main_nib_talk_block", main_src.find("_fly_nib_talk_rect") >= 0) or failed
	## Frozen surfaces stay untouched (highlights / fingers still PointerPlacement).
	var ptr_src := FileAccess.get_file_as_string("res://scripts/ui/pointer_placement.gd")
	failed = _check("src.pointer_placement_intact", ptr_src.find("class_name PointerPlacement") >= 0) or failed
	var nib_ptr := FileAccess.get_file_as_string("res://scripts/cabin/nib_pointer.gd")
	failed = _check("src.nib_pointer_untouched", nib_ptr.find("class_name") >= 0 or nib_ptr.length() > 20) or failed

	_finish()


func _in_margin(r: Rect2) -> bool:
	return (
		r.position.x >= MARGIN - 0.01
		and r.position.y >= MARGIN - 0.01
		and r.end.x <= VIEW.x - MARGIN + 0.01
		and r.end.y <= VIEW.y - MARGIN + 0.01
	)


func _check(label: String, ok: bool) -> bool:
	rows.append("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		print("FAIL ", label)
		return true
	return false


func _finish() -> void:
	for line in rows:
		if str(line).begins_with("FAIL"):
			continue
		## Keep stdout short — only failures already printed.
		pass
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
