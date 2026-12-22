extends SceneTree
## Cause 4 — lesson banners, choice pop-ups, and read tips stay off the hand
## row, the active wheel disk, and target card rects at 1680×1040.
## Run: godot --headless --path . --script res://scripts/dev/free_space_clutter_selftest.gd
## Expect: FREE_SPACE_CLUTTER_OK

const OK_MARK := "FREE_SPACE_CLUTTER_OK"
const FAIL_MARK := "FREE_SPACE_CLUTTER_FAIL"
const FREE := preload("res://scripts/ui/free_space.gd")
const VIEW := Vector2(1680.0, 1040.0)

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
	failed = _check("lesson.on_screen", Rect2(Vector2.ZERO, VIEW).encloses(lesson_r.grow(-0.5))) or failed
	failed = _check("lesson.clears_eel", not lesson_r.intersects(eel)) or failed
	failed = _check("lesson.clears_hand", not lesson_r.intersects(hand)) or failed
	failed = _check("lesson.clears_wheel_disk", not FREE.rect_hits_disk(lesson_r, hub, rim)) or failed
	## Old bug seat: right side at hub.y - 78 covered Eel's top.
	var old_lesson := Rect2(Vector2(VIEW.x - lesson_sz.x - 14.0, hub.y - 78.0), lesson_sz)
	failed = _check("lesson.old_seat_hit_eel", old_lesson.intersects(eel) or FREE.rect_hits_disk(old_lesson, hub, rim)) or failed
	failed = _check("lesson.moved_from_old_seat", lesson_at.distance_to(old_lesson.position) > 8.0) or failed

	## --- Choice pop-up (bot_12): Knife panel clears lower wheel + hand ---
	var choice_sz := Vector2(352.0, 210.0)
	var choice_cands: Array = FREE.choice_candidates(VIEW, choice_sz, starter, hand, hub, rim)
	var choice_at: Vector2 = FREE.place(VIEW, choice_sz, choice_cands, hand_blocks, disks)
	var choice_r := Rect2(choice_at, choice_sz)
	failed = _check("choice.on_screen", Rect2(Vector2.ZERO, VIEW).encloses(choice_r.grow(-0.5))) or failed
	failed = _check("choice.clears_hand", not choice_r.intersects(hand)) or failed
	failed = _check("choice.clears_wheel_disk", not FREE.rect_hits_disk(choice_r, hub, rim)) or failed
	## Old bug seat: centered above starter covered the lower wheel.
	var old_choice := Rect2(
		Vector2(starter.get_center().x - choice_sz.x * 0.5, starter.position.y - choice_sz.y - 18.0),
		choice_sz
	)
	failed = _check("choice.old_seat_hit_wheel", FREE.rect_hits_disk(old_choice, hub, rim)) or failed
	failed = _check("choice.moved_from_old_seat", choice_at.distance_to(old_choice.position) > 8.0) or failed

	## --- Read tip (tut_B20_read / tut_B29_read): plate clears hand row ---
	var tip_sz := Vector2(280.0, 220.0)
	var flail := Rect2(700.0, 910.0, 120.0, 140.0)
	var tip_cands: Array = FREE.tip_candidates(VIEW, tip_sz, flail, true, hand)
	var tip_blocks: Array = [flail, hand]
	var tip_at: Vector2 = FREE.place(VIEW, tip_sz, tip_cands, tip_blocks, [])
	var tip_r := Rect2(tip_at, tip_sz)
	failed = _check("tip.on_screen", Rect2(Vector2.ZERO, VIEW).encloses(tip_r.grow(-0.5))) or failed
	failed = _check("tip.clears_hand", not tip_r.intersects(hand)) or failed
	failed = _check("tip.clears_card", not tip_r.intersects(flail)) or failed
	failed = _check("tip.above_hand", tip_r.end.y <= hand.position.y + 0.01) or failed

	## Source wiring: call sites use FreeSpace (not per-beat hacks).
	var key_src := FileAccess.get_file_as_string("res://scripts/keys/key_play.gd")
	var choice_src := FileAccess.get_file_as_string("res://scripts/mode_choice_overlay.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check("src.key_play_uses_free_space", key_src.find("free_space.gd") >= 0) or failed
	failed = _check("src.key_play_banner_candidates", key_src.find("banner_candidates") >= 0) or failed
	failed = _check("src.choice_uses_free_space", choice_src.find("free_space.gd") >= 0) or failed
	failed = _check("src.choice_candidates", choice_src.find("choice_candidates") >= 0) or failed
	failed = _check("src.main_place_fly_free_space", main_src.find("free_space.gd") >= 0) or failed
	failed = _check("src.main_tip_candidates", main_src.find("tip_candidates") >= 0) or failed
	## Frozen surfaces stay untouched (highlights / fingers still PointerPlacement).
	var ptr_src := FileAccess.get_file_as_string("res://scripts/ui/pointer_placement.gd")
	failed = _check("src.pointer_placement_intact", ptr_src.find("class_name PointerPlacement") >= 0) or failed

	_finish()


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
