extends SceneTree
## Mute, Text size, Talk speed and Screen shake: the rules, the Settings rows, and the save.
## Run: godot --headless --path . --script res://scripts/dev/comfort_switches_selftest.gd
## Expect COMFORT_SWITCHES_OK. Run it through tools/qa/run_tip_smoke.sh (it writes a save).

const C := preload("res://scripts/comfort.gd")
const AUDIO := preload("res://scripts/audio_fx.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")

var failed := false


func _initialize() -> void:
	## --- Text size. ---
	_check("Normal leaves text alone", is_equal_approx(C.text_scale(0), 1.0))
	_check("each size is larger than the last", C.text_scale(0) < C.text_scale(1) and C.text_scale(1) < C.text_scale(2))
	_check("the button goes round Normal, Large, Larger", C.next_text_size(0) == 1 and C.next_text_size(1) == 2 and C.next_text_size(2) == 0)
	_check("an old or broken save number is kept in range", C.clean_text_size(9) == 2 and C.clean_text_size(-3) == 0)
	_check("a 20 font at Larger is 26", C.scaled_px(20, 1.3) == 26)
	_check("one row of words per size", C.TEXT_KEYS.size() == C.TEXT_SCALES.size() and C.TEXT_WORDS.size() == C.TEXT_SCALES.size())

	## --- Talk speed. ---
	var slow: float = C.talk_cps(45.0, 0)
	var normal: float = C.talk_cps(45.0, 1)
	var fast: float = C.talk_cps(45.0, 2)
	var instant: float = C.talk_cps(45.0, 3)
	_check("Normal is the speaker's own speed", is_equal_approx(normal, 45.0))
	_check("Slow < Normal < Fast", slow < normal and normal < fast)
	_check("Instant shows a long line on its first frame", instant / 60.0 > 500.0)
	_check("the button goes round all four", C.next_talk_speed(3) == 0 and C.next_talk_speed(0) == 1)
	_check("a broken save number is kept in range", C.clean_talk_speed(12) == 3)

	## --- The store remembers, and old saves get the old behaviour. ---
	## The tree goes live after _initialize starts. Wait for it, as the game does.
	await process_frame
	var a = AUDIO.new()
	root.add_child(a)
	a.setup()
	a.set_muted(true)
	a.set_text_size(2)
	a.set_talk_speed(3)
	a.set_screen_shake(false)
	a.muted = false
	a.text_size = 0
	a.talk_speed = 1
	a.screen_shake = true
	a._load_save()
	_check("mute survives a reload", bool(a.muted))
	_check("text size survives a reload", int(a.text_size) == 2)
	_check("talk speed survives a reload", int(a.talk_speed) == 3)
	_check("screen shake off survives a reload", not bool(a.screen_shake))
	var master := AudioServer.get_bus_index("Master")
	_check("mute silences the Master bus", master < 0 or AudioServer.is_bus_mute(master))
	_check("the Master slider keeps its place", a.master_lin > 0.0)

	## --- The Settings rows. ---
	## Batch 4: Mute sits beside Master on Sound Settings (not the main first page).
	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(a, true)
	panel.show_page("main", false)
	_check("Mute is not on the main page", panel._btn_mute == null or not panel._btn_mute.visible)
	panel.show_page("sound", false)
	_check("Mute sits on Sound Settings", panel._btn_mute.visible and str(panel._btn_mute.text).to_lower().ends_with(": on"))
	panel._btn_mute.pressed.emit()
	_check("one press unmutes", not bool(a.muted) and str(panel._btn_mute.text).to_lower().ends_with(": off"))
	_check("and the bus plays again", master < 0 or not AudioServer.is_bus_mute(master) or a.master_lin <= 0.001)
	panel.show_page("video", false)
	_check("the three new rows are on the video page", panel._btn_text_size.visible and panel._btn_talk_speed.visible and panel._btn_shake.visible)
	_check("Mute is not on the video page", not panel._btn_mute.visible)
	panel._btn_text_size.pressed.emit()
	_check("Text size goes round to Normal", int(a.text_size) == 0 and str(panel._btn_text_size.text).contains("Normal"))
	panel._btn_talk_speed.pressed.emit()
	_check("Talk speed goes round to Slow", int(a.talk_speed) == 0 and str(panel._btn_talk_speed.text).contains("Slow"))
	panel._btn_shake.pressed.emit()
	_check("Screen shake back on", bool(a.screen_shake) and str(panel._btn_shake.text).to_lower().ends_with(": on"))

	## --- Text size really grows a plain label, and Normal puts it back. ---
	var lab := Label.new()
	lab.text = "Hello"
	lab.add_theme_font_size_override("font_size", 20)
	root.add_child(lab)
	a.set_text_size(2)
	_check("a plain label grows at Larger", lab.get_theme_font_size("font_size") == 26)
	lab.add_theme_font_size_override("font_size", 10)
	_check("a size the game sets later grows too", lab.get_theme_font_size("font_size") == 13)
	a.set_text_size(0)
	_check("Normal puts it back", lab.get_theme_font_size("font_size") == 10)
	_check("fit boxes grow back to normal", is_equal_approx(FitLabelBox.grow, 1.0))

	## Put the save back the way a new player has it.
	a.set_muted(false)
	a.set_talk_speed(1)
	a.set_screen_shake(true)
	print("COMFORT_SWITCHES_FAIL" if failed else "COMFORT_SWITCHES_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
