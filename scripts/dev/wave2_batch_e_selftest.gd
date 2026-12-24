extends SceneTree
## Wave 2 Batch E contract lock: Fast Mode labels/phases, lethal telegraph wiring,
## keyboard modal / journal Esc, and menu click SFX hooks.
## Run: godot --headless --path . --script res://scripts/dev/wave2_batch_e_selftest.gd
## Expect WAVE2_BATCH_E_OK.

const SPEED := preload("res://scripts/game_speed.gd")

var failed := false


func _init() -> void:
	_unit()
	_sources()
	print("WAVE2_BATCH_E_FAIL" if failed else "WAVE2_BATCH_E_OK")
	quit(1 if failed else 0)


func _unit() -> void:
	_check("steps", SPEED.STEPS == [1.0, 1.5, 2.0] or (SPEED.STEPS.size() == 3 and is_equal_approx(SPEED.STEPS[1], 1.5)))
	_check("Normal label", SPEED.label(1.0) == "Normal 1x")
	_check("Fast label", SPEED.label(1.5) == "Fast 1.5x")
	_check("Turbo label", SPEED.label(2.0) == "Turbo 2x")
	_check("draft uses speed", SPEED.phase_uses_speed("draft"))
	_check("rest uses speed", SPEED.phase_uses_speed("rest"))
	_check("fighting uses speed", SPEED.phase_uses_speed("fighting"))
	_check("title skips speed", not SPEED.phase_uses_speed("title"))
	_check("FF stays under 4", SPEED.fight_scale(0.675, 2.0, true) < 4.0)


func _sources() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var take_src := FileAccess.get_file_as_string("res://scripts/ui/take_arc.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var key_src := FileAccess.get_file_as_string("res://scripts/keys/key_play.gd")
	var journal_src := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	var panel_src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	var pause_src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	var copy_src := FileAccess.get_file_as_string("res://data/player-copy.json")

	_check("main applies speed in draft/rest via GAME_SPEED.phase_uses_speed", main_src.find("GAME_SPEED.phase_uses_speed") >= 0)
	_check("main cutscene exception for cabin", main_src.find("cutscene_playing") >= 0)
	_check("main lethal take sync", main_src.find("lethal") >= 0 and main_src.find("hub_lethal") >= 0)
	_check("take_arc lethal_warn", take_src.find("lethal_warn") >= 0 and take_src.find("_draw_lethal_skull") >= 0)
	_check("hub_lethal on wheel", wheel_src.find("var hub_lethal") >= 0)
	_check("key_play menu arrow pad_step", key_src.find("pad_step(arrow_dir)") >= 0)
	_check("key_play WASD menu nav", key_src.find("W\", \"A\", \"S\", \"D\"") >= 0 or key_src.find('["W", "A", "S", "D"]') >= 0)
	_check("journal key_modal", journal_src.find("add_to_group(\"key_modal\")") >= 0)
	_check("journal Esc close", journal_src.find("KEY_ESCAPE") >= 0)
	_check("settings click SFX", panel_src.find("ui.click2") >= 0 and panel_src.find("_play_click") >= 0)
	_check("pause click SFX", pause_src.find("_play_menu_click") >= 0 and pause_src.find("ui.click2") >= 0)
	_check("player-copy Animation speed", copy_src.find("Animation speed: {speed}") >= 0)
	_check("no scripts/dev preload in runtime take_arc", take_src.find("scripts/dev/") < 0)
	_check("late_game selftest exists", FileAccess.file_exists("res://scripts/dev/late_game_run_selftest.gd"))
	_check("audio juice selftest exists", FileAccess.file_exists("res://scripts/dev/audio_juice_selftest.gd"))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
