extends SceneTree
## Wave 2 Batch D Rest Area surface checks (source + light boot where cheap).
## Run: godot --headless --path . --script res://scripts/dev/wave2_batch_d_rest_selftest.gd
## Expect: WAVE2_BATCH_D_REST_OK

const OK := "WAVE2_BATCH_D_REST_OK"
const FAIL := "WAVE2_BATCH_D_REST_FAIL"

var _failed := 0


func _init() -> void:
	_run()
	print(OK if _failed == 0 else FAIL)
	quit(_failed)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("ok  ", label)
	else:
		_failed += 1
		print("BAD ", label)


func _run() -> void:
	var rope := FileAccess.get_file_as_string("res://scripts/cabin/rope_exit.gd")
	_check("half-size floor items", rope.find("SATCHEL_ITEM := 64.0") >= 0)
	_check("biome sign replaces lights", rope.find("set_biome_sign") >= 0 and rope.find("ArchLight%d") < 0)
	_check("Option A hanging sign rect", rope.find("BIOME_SIGN := Rect2(1184, 243, 376, 140)") >= 0)
	_check("Option A ceiling chains", rope.find("ChainLeft") >= 0 and rope.find("ChainRight") >= 0 and rope.find("portal_sign_chain_strip_320") >= 0)
	_check("Option A verdant b1 mapping", rope.find('"b1": "verdant"') >= 0)
	_check("lantern post swing", rope.find("_lantern_swing") >= 0 and rope.find("sin(_lantern_swing_t") >= 0)
	_check("enter anim diagonal fade", rope.find("slight right-diagonal back") >= 0)
	_check("defeated trophies API", rope.find("set_defeated_boss_trophies") >= 0)
	_check("delve score API", rope.find("set_delve_score") >= 0)
	## Visual Picker Option A: biome-tinted storybook portal framing (look only).
	_check("gate storybook tint helper", rope.find("_apply_gate_storybook_tint") >= 0)
	_check("gate idle modulate", rope.find("_gate_idle_modulate") >= 0)
	var gate := FileAccess.get_file_as_string("res://scripts/cabin/gate_portal.gd")
	_check("storybook rim class", gate.find("class _StorybookRim") >= 0)
	_check("storybook rim visible API", gate.find("func storybook_rim_visible") >= 0)

	var chain := FileAccess.get_file_as_string("res://scripts/ui/biome_chain.gd")
	var rail := FileAccess.get_file_as_string("res://scripts/ui/run_progress_rail.gd")
	_check(
		"mini sprout run cycle",
		(rail.find("sprout_side_run_f0") >= 0 or chain.find("sprout_run_f0") >= 0)
		and (rail.find("RUN_SPEED") >= 0 or chain.find("RUN_SPEED") >= 0)
	)
	_check("Option B compass rail", rail.find("Dark-Oak") >= 0 and rail.find("HOP_S") >= 0)

	var trophies := FileAccess.get_file_as_string("res://scripts/ui/defeated_boss_trophies.gd")
	_check("trophy hover signal", trophies.find("monster_hovered") >= 0)

	## Boot biome chain + delve pylon nodes under the SceneTree root.
	var chain_n = load("res://scripts/ui/biome_chain.gd").new()
	root.add_child(chain_n)
	chain_n.show_chain([
		{"name": "Verdant Hollow", "state": "done"},
		{"name": "Crystal Cavern", "state": "here"},
		{"name": "Ashen Crypt", "state": "open"},
		{"name": "Cinder Forge", "state": "shut"},
		{"name": "Shadow Abyss", "state": "shut"},
	])
	_check("chain visible", chain_n.visible)
	_check("mini sprout visible", chain_n.get_node_or_null("MiniSprout") != null and chain_n.get_node("MiniSprout").visible)

	var pylon = load("res://scripts/ui/delve_score_pylon.gd").new()
	root.add_child(pylon)
	## Sync SceneTree scripts may call before deferred _ready — force the odometer build.
	if pylon.has_method("_build") and int(pylon.drum_count()) == 0:
		pylon._build()
	pylon.set_score(12, false)
	_check("pylon score 12", int(pylon.score()) == 12)
	## Wave 3 Batch 4 (#28): two jackpot reels (the score never passes two digits).
	_check("pylon has two reels", pylon.has_method("drum_count") and int(pylon.drum_count()) == 2)
	_check("pylon digits 12", pylon.has_method("digits") and pylon.digits() == [1, 2])

	var trophies_n = load("res://scripts/ui/defeated_boss_trophies.gd").new()
	root.add_child(trophies_n)
	trophies_n.show_trophies([
		{"id": "dragon", "name": "Dragon", "line": "Breathes fire.", "tex": null, "hp": "20", "atk": "8", "rank": 3},
	])
	_check("defeated trophies visible", trophies_n.visible)
	_check("defeated trophies L→R", trophies_n.mount_ids_left_to_right() == ["dragon"])

	var bosses = load("res://scripts/ui/boss_preview.gd").new()
	root.add_child(bosses)
	bosses.show_bosses("Crystal Cavern", [
		{"id": "dragon", "name": "Dragon", "line": "Breathes fire.", "tex": null},
	], 0)
	_check("boss preview visible", bosses.visible)
	_check("boss shown_rows", bosses.shown_rows.size() == 1)
