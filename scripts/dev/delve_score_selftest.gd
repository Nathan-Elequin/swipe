extends SceneTree
## Pure Dungeon Delve Score rules + Rest Area hooks.
## Run: godot --headless --path . --script res://scripts/dev/delve_score_selftest.gd
## Expect: DELVE_SCORE_OK

const SCORE := preload("res://scripts/delve_score.gd")
const OK := "DELVE_SCORE_OK"
const FAIL := "DELVE_SCORE_FAIL"

var _failed := 0


func _init() -> void:
	_run()
	quit(_failed)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("ok  ", label)
	else:
		_failed += 1
		print("BAD ", label)


func _run() -> void:
	var bag := {}
	_check("starts at 0", SCORE.of(bag) == 0)
	_check("add cook 16", SCORE.add_cook(bag, 16) == 16)
	_check("add cook 4", SCORE.add_cook(bag, 4) == 20)
	_check("last cook remembered", int(bag.get(SCORE.KEY_LAST_COOK, 0)) == 4)
	_check("final pour", SCORE.add_final_pour(bag, 6, 3, 2) == 31)
	var vars: Dictionary = SCORE.line_vars(bag)
	_check("line score", int(vars.get("score", 0)) == 31)
	_check("line final", int(vars.get("final_pour", 0)) == 11)

	## Script sources exist for Rest Area wiring (no full Main boot here).
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("blocked-portal auto-soup wired", main_src.find("_play_blocked_portal_auto_soup") >= 0)
	_check("auto-soup keeps climb open", main_src.find("soup_blocks_climb") >= 0 and main_src.find("_soup_auto_home") >= 0)
	var rope := FileAccess.get_file_as_string("res://scripts/cabin/rope_exit.gd")
	_check("rope has delve pylon", rope.find("DelveScorePylon") >= 0 or rope.find("delve_score_pylon") >= 0)
	_check("rope climb honors auto-soup", rope.find("soup_blocks_climb") >= 0)
	_check("rope has biome sign", rope.find("set_biome_sign") >= 0)
	_check("rope has lantern post", rope.find("_build_lantern_post") >= 0)
	_check("rope filters lantern floor", rope.find("tithe_lantern") >= 0 and rope.find("_set_lantern_post_visible") >= 0)
	_check("rope floor hover signal", rope.find("floor_item_hovered") >= 0)
	_check("no arch light build loop", rope.find("ArchLight%d") < 0)

	var soup := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	## Wave 3 Batch 4 (#31): the HP / Moves board moved down-left, clear of the ladder.
	_check("vitals over pot", soup.find("const VITALS := Rect2(316, 242") >= 0)
	_check("sums caption suppressed", soup.find("Wave 2 Batch D: no") >= 0 or soup.find("_sums_unused") >= 0)

	var chain := FileAccess.get_file_as_string("res://scripts/ui/biome_chain.gd")
	var rail := FileAccess.get_file_as_string("res://scripts/ui/run_progress_rail.gd")
	_check(
		"biome chain run frames",
		rail.find("sprout_side_run_f") >= 0 or chain.find("sprout_run_f") >= 0
	)

	var gate := FileAccess.get_file_as_string("res://scripts/cabin/gate_portal.gd")
	_check("per-biome fill hooks", gate.find("rest_portal_fill_ashen") >= 0 and gate.find("FILL_STEM") >= 0)

	var boss := FileAccess.get_file_as_string("res://scripts/ui/boss_preview.gd")
	_check("boss left ability right", boss.find("_boss_row") >= 0)

	## Batch 5 Option A: brass odometer + carved defeated mounts.
	var pylon := FileAccess.get_file_as_string("res://scripts/ui/delve_score_pylon.gd")
	## Wave 3 Batch 4 (#28): the odometer became a two-reel jackpot.
	_check("jackpot housing", pylon.find("JackpotHousing") >= 0 and pylon.find("_flip_drum") >= 0)
	var trophies := FileAccess.get_file_as_string("res://scripts/ui/defeated_boss_trophies.gd")
	_check("carved boss mounts", trophies.find("boss_trophy_mount_%s.png") >= 0)
	## Wave 3 Batch 4 (#29): the shield placard only, no nameplate.
	_check("trophy mounts have no nameplate", trophies.find("ShieldPlacard") >= 0 and trophies.find("Nameplate") < 0)

	print(OK if _failed == 0 else FAIL)
