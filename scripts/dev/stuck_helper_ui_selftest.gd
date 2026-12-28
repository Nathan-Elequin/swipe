extends SceneTree
## Slice 5 stuck-helper UI wiring: review helpers, hint layout, Video Help Level source.
## Run: godot --headless --path . --script res://scripts/dev/stuck_helper_ui_selftest.gd
## Expect STUCK_HELPER_UI_OK.
##
## Seat-count / Help Level visibility on the live Video page is covered by
## wave1_b5a_selftest.gd. This suite stays free of SettingsPanel preload so it
## still runs when class_name caches are cold.
##
## Never preload this from runtime code (web export excludes scripts/dev).

const STUCK := preload("res://scripts/stuck_helper.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	_hint_layout_math()
	_review_api_shape()
	_settings_source()
	if failed:
		print("STUCK_HELPER_UI_FAIL")
		quit(1)
		return
	print("STUCK_HELPER_UI_OK")
	quit(0)


## Hint should sit above the bottom-right chrome band, not on Copy my hand.
func _hint_layout_math() -> void:
	for vp in [Vector2(1680, 1040), Vector2(1280, 800), Vector2(1920, 1080)]:
		var hint_w: float = clampf(vp.x * 0.28, 280.0, 420.0)
		var lift: float = 168.0
		var hint := Rect2(vp.x - hint_w - 24.0, vp.y - lift - 110.0, hint_w, 110.0)
		var copy := Rect2(vp.x - 200.0, vp.y - 64.0, 184.0, 48.0)
		_check("hint clears Copy my hand at %dx%d" % [int(vp.x), int(vp.y)], not hint.intersects(copy))


func _review_api_shape() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	for name in [
		"stuck_helper_review_pulse",
		"stuck_helper_review_hint",
		"stuck_helper_review_settings",
		"stuck_helper_pulse_active",
		"stuck_helper_lamp_waiting",
		"stuck_helper_hint_clear_of_copy_hand",
		"_stuck_ensure_spin_visible",
		"_stuck_place_hint",
	]:
		_check("main has %s" % name, src.find("func %s" % name) >= 0)
	## Review hint must not auto-open the line (Cherry: wait for lamp click).
	var hint_fn_start: int = src.find("func stuck_helper_review_hint")
	var next_fn: int = src.find("\nfunc ", hint_fn_start + 1)
	var body: String = src.substr(hint_fn_start, next_fn - hint_fn_start) if hint_fn_start >= 0 and next_fn > hint_fn_start else ""
	_check("review hint does not auto-press lamp", body.find("_stuck_on_lamp_pressed") < 0)
	_check("review pulse ensures Spin visible", src.find("_stuck_ensure_spin_visible") >= 0)
	## Pulse review forces Spin chrome, not Take.
	var pulse_start: int = src.find("func stuck_helper_review_pulse")
	var pulse_next: int = src.find("\nfunc ", pulse_start + 1)
	var pulse_body: String = src.substr(pulse_start, pulse_next - pulse_start) if pulse_start >= 0 and pulse_next > pulse_start else ""
	_check("review pulse calls ensure Spin", pulse_body.find("_stuck_ensure_spin_visible") >= 0)
	## show_pulse must clear before assigning the target (Cherry pulse=false).
	var show_start: int = src.find("func _stuck_show_pulse")
	var show_next: int = src.find("\nfunc ", show_start + 1)
	var show_body: String = src.substr(show_start, show_next - show_start) if show_start >= 0 and show_next > show_start else ""
	var clear_i: int = show_body.find("_stuck_clear_pulse")
	var assign_i: int = show_body.find("_stuck_pulse_target = node")
	_check("show_pulse clears before assigning target", clear_i >= 0 and assign_i >= 0 and clear_i < assign_i)
	## review_clear must hide the hint line (not leave it over Settings).
	var clear_start: int = src.find("func stuck_helper_review_clear")
	var clear_next: int = src.find("\nfunc ", clear_start + 1)
	var clear_body: String = src.substr(clear_start, clear_next - clear_start) if clear_start >= 0 and clear_next > clear_start else ""
	_check("review_clear hides lamp+hint", clear_body.find("_stuck_hide_lamp(true)") >= 0)
	_check("off still quiet", STUCK.due_stage(999.0, "off") == "")


func _settings_source() -> void:
	## open_video_page must leave the pause root so Help Level is visible.
	var menu_src: String = FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	var vid_start: int = menu_src.find("func open_video_page")
	var vid_next: int = menu_src.find("\nfunc ", vid_start + 1)
	var vid_body: String = menu_src.substr(vid_start, vid_next - vid_start) if vid_start >= 0 and vid_next > vid_start else ""
	_check("open_video_page sets settings page", vid_body.find("_page = \"settings\"") >= 0)
	_check("open_video_page shows video", vid_body.find("show_page(\"video\")") >= 0)
	var panel_src: String = FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	_check("Help Level button wired", panel_src.find("_btn_help_level") >= 0 and panel_src.find("help_level") >= 0)
	## Lethal-confirm toggle stays removed (Slice 3); Help Level is the extra Preferences row.
	_check("no death_ask Preferences button", panel_src.find("_btn_death_ask") < 0)
	_check("prefs include help_level", panel_src.find("\"help_level\"") >= 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("ok  ", label)
