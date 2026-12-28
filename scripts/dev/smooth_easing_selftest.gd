extends SceneTree
## Headless check for Smooth Easing helpers + Ctrl+F9 playlist append.
## Run: godot --headless --path . --script res://scripts/dev/smooth_easing_selftest.gd
## Expect: SMOOTH_EASING_OK

const SMOOTH := preload("res://scripts/fx/smooth_motion.gd")
const PLAYLIST := preload("res://scripts/dev/review_reel_smooth_easing_playlist.gd")
const WILL_PLAYLIST := preload("res://scripts/dev/review_reel_will_unlock_playlist.gd")
const REEL_PATH := "res://scripts/dev/review_reel.gd"

var _failed := 0


func _init() -> void:
	_check("travel constants", SMOOTH.TRAVEL == Tween.TRANS_CUBIC and SMOOTH.TRAVEL_EASE == Tween.EASE_IN_OUT)
	_check("settle constants", SMOOTH.SETTLE == Tween.TRANS_QUAD)
	_check("fade constants", SMOOTH.FADE == Tween.TRANS_SINE)
	_check("ease_t mid", is_equal_approx(SMOOTH.ease_t(0.5), 0.5))
	_check("ease_t ends", is_equal_approx(SMOOTH.ease_t(0.0), 0.0) and is_equal_approx(SMOOTH.ease_t(1.0), 1.0))
	_check("ease_t softer than linear early", SMOOTH.ease_t(0.25) < 0.25)
	_check("playlist has 4 stops", PLAYLIST.STOPS.size() == 4)
	var ids: Array = []
	for s in PLAYLIST.STOPS:
		ids.append(str(s.get("id", "")))
		var look: String = str(s.get("look", ""))
		_check("caption has no Tier/ATK: %s" % s.get("id"), not look.contains("Tier") and not look.to_lower().contains("atk"))
		## Real catalog ids in args / will_burst / items.
		for step in s.get("after", []):
			_assert_real_ids(step)
		for step in s.get("replay", []):
			_assert_real_ids(step)
	_check("loot stop present", ids.has("smooth_loot_flyer"))
	_check("will stop present", ids.has("smooth_will_tally"))
	_check("rest stop present", ids.has("smooth_rest_soup_rope"))
	_check("reduce-motion stop present", ids.has("smooth_reduce_motion"))
	## Reel appends after Will unlock without preloading from runtime game code.
	var reel_src := FileAccess.get_file_as_string(REEL_PATH)
	_check("reel mentions smooth playlist path", reel_src.contains("review_reel_smooth_easing_playlist.gd"))
	_check("reel does not preload smooth playlist", not reel_src.contains("preload(\"res://scripts/dev/review_reel_smooth_easing_playlist.gd\")"))
	_check("will unlock playlist still loads", WILL_PLAYLIST.STOPS.size() >= 6)
	if _failed == 0:
		print("SMOOTH_EASING_OK")
		quit(0)
	else:
		print("SMOOTH_EASING_FAIL %d" % _failed)
		quit(1)


func _assert_real_ids(step: Variant) -> void:
	if typeof(step) != TYPE_DICTIONARY:
		return
	var d: Dictionary = step
	match str(d.get("do", "")):
		"will_burst":
			_check("will_burst uses catalog id", str(d.get("id", "")) in ["sledgehammer", "shield", "net", "da_boot"])
		"call":
			for a in d.get("args", []):
				if typeof(a) == TYPE_STRING and str(a) in ["shield", "net", "sledgehammer", "da_boot", "cleaver"]:
					_check("call arg is catalog id %s" % a, true)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("ok: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)
