extends SceneTree
## Story stills: Dec 24 batch 3 grew the caption bar (STORY_BAR_TRIM +28) so multi-line
## opening lines fit. That seats the bar into the bottom of the still on purpose —
## prefer readable captions over keeping the bar fully below the picture. Skip /
## Autoplay must still clear the frame's top rim.
## Run: godot --headless --path . --script res://scripts/dev/story_caption_layout_selftest.gd
## Expect: STORY_CAPTION_LAYOUT_OK


const OK_MARK := "STORY_CAPTION_LAYOUT_OK"
const FAIL_MARK := "STORY_CAPTION_LAYOUT_FAIL"
const KIT := preload("res://scripts/cabin/cabin_kit.gd")


func _init() -> void:
	var failed := false
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	var px: float = KIT.PX
	var picture := Rect2(KIT.story_panel_pos(), Vector2(320, 180) * px)
	var frame := Rect2(KIT.STORY_FRAME_NATIVE * px, Vector2(336, 196) * px)
	var L: Dictionary = KIT.story_bar(view)
	var bar: Rect2 = L["bar"]
	var inner: Rect2 = L["inner"]
	failed = _check(failed, "picture_in_frame", frame.encloses(picture)) or failed
	## Newest design: positive trim (28). Tip-smoke had flipped this to −44 to match the
	## old "bar fully below picture" rule; that clipped multi-line opening captions.
	failed = _check(failed, "dec24_positive_trim", KIT.STORY_BAR_TRIM >= 28.0) or failed
	## Bar may cover the lower picture (characters) so two Wave-2 font lines still fit.
	failed = _check(failed, "bar_covers_picture_bottom", bar.position.y < picture.end.y and bar.end.y > picture.end.y) or failed
	## Keep the upper half of the still clear of the caption bar.
	failed = _check(failed, "bar_clears_picture_mid", bar.position.y >= picture.position.y + picture.size.y * 0.5) or failed
	failed = _check(failed, "bar_on_screen", bar.end.y <= view.y and bar.position.y >= 0.0) or failed
	failed = _check(failed, "frame_on_screen", frame.position.y >= 0.0 and frame.end.y <= view.y) or failed
	## Room for the portrait and the Next prompt inside the bar.
	var bust: Vector2 = L["bust_sz"]
	failed = _check(failed, "bar_fits_bust", inner.size.y >= bust.y) or failed
	var text_h: float = inner.size.y - float(L["prompt_h"]) - float(L["gap"])
	failed = _check(failed, "bar_fits_two_lines", text_h >= float(KIT.DIALOG_FONT) * 2.0) or failed
	## Skip / Autoplay buttons are 14 native tall, from STORY_CHROME_TOP.
	var chrome_bottom: float = KIT.STORY_CHROME_TOP + 14.0 * px
	failed = _check(failed, "chrome_clears_frame", chrome_bottom <= frame.position.y) or failed
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
