extends SceneTree
## Batch 5 Option B — Slash Portraits by Monster Rank (dramatic cut-in strips).
## Asserts distinct Minion / Elite / Boss palettes, no side glyph, Crimson Pro title,
## Option B ability chip, and (when Main boots) that the combat wheel rect is unchanged
## while a cut-in prepares.
## Run: godot --headless --path . --script res://scripts/dev/slash_cutin_rank_strips_selftest.gd
## Expect SLASH_CUTIN_RANK_STRIPS_OK.

const SLASH := preload("res://scripts/ability_slash.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const MAIN_SCENE := "res://scenes/main.tscn"

var failed := false


func _initialize() -> void:
	PLAYER_COPY.reload()
	await _unit_palettes()
	if failed:
		print("SLASH_CUTIN_RANK_STRIPS_FAIL")
		quit(1)
		return
	await _wheel_invariant()
	if failed:
		print("SLASH_CUTIN_RANK_STRIPS_FAIL")
		quit(1)
		return
	print("SLASH_CUTIN_RANK_STRIPS_OK")
	## Skip SceneTree teardown of Main (same late abort pattern as capsules selftest).
	OS.kill(OS.get_process_id())


func _unit_palettes() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	_check("src.rank_fill", src.find("RANK_FILL") >= 0)
	_check("src.rank_edge", src.find("RANK_EDGE") >= 0)
	_check("src.no_flash_shape", src.find('badge.name = "FlashShape"') < 0 and src.find("CUES.draw_glyph") < 0)
	_check("src.no_family_band_tint", src.find("FAMILIES.color_of") < 0)
	_check("src.crimson_title", src.find("dress_card_title") >= 0)
	_check("src.call_chip", src.find("CallChip") >= 0 or src.find("_call_chip") >= 0)
	_check("src.rank_badge", src.find("RankBadge") >= 0 or src.find("_rank_badge") >= 0)
	_check("src.boss_embers", src.find("_spawn_boss_embers") >= 0)
	## payload still reads the internal tier key — ban a player-facing "Tier" label only.
	_check("src.no_tier_label_ui", src.find("text = \"Tier\"") < 0 and src.find("text=\"Tier\"") < 0)

	## Static palette helpers are distinct per rank.
	var f1: Color = SLASH.rank_fill(1)
	var f2: Color = SLASH.rank_fill(2)
	var f3: Color = SLASH.rank_fill(3)
	_check("fill.minion_vs_elite", not _near(f1, f2))
	_check("fill.elite_vs_boss", not _near(f2, f3))
	_check("fill.minion_vs_boss", not _near(f1, f3))
	_check("edge.minion_copper", _near(SLASH.rank_edge(1), SLASH.RANK_MINION))
	_check("edge.elite_steel", _near(SLASH.rank_edge(2), SLASH.RANK_ELITE))
	_check("edge.boss_crimson", _near(SLASH.rank_edge(3), SLASH.RANK_BOSS))
	_check("badge.minion", SLASH.rank_badge_text(1) == PLAYER_COPY.monster_rank_name(1))
	_check("badge.elite", SLASH.rank_badge_text(2) == PLAYER_COPY.monster_rank_name(2))
	_check("badge.boss", SLASH.rank_badge_text(3) == PLAYER_COPY.monster_rank_name(3))
	_check("badge.not_tier_word", SLASH.rank_badge_text(1).find("Tier") < 0)

	var slash: Control = SLASH.new()
	root.add_child(slash)
	slash.setup(null)
	slash.size = Vector2(1680, 1040)
	slash.visible = true
	slash._cutin_active = true
	await process_frame

	## Minion look.
	slash.apply_rank_look(1, "Goblin", "Evasive", false)
	await process_frame
	await process_frame
	_check("minion.band_fill", _band_fill_near(slash, SLASH.rank_fill(1)))
	_check("minion.edge", _edge_near(slash, SLASH.RANK_MINION))
	_check("minion.flash", _flash_near(slash, SLASH.rank_flash(1)))
	_check("minion.no_side_icon", slash.get_node_or_null("Flash/FlashShape") == null)
	_check("minion.crimson_title", _title_is_crimson(slash))
	_check("minion.badge", _badge_word(slash).to_upper() == SLASH.rank_badge_text(1).to_upper())
	_check("minion.chip", slash._call_chip != null and slash._call_chip.visible)

	## Elite look.
	slash.apply_rank_look(2, "Hornet Swarm", "Double Strike", false)
	await process_frame
	await process_frame
	_check("elite.band_fill", _band_fill_near(slash, SLASH.rank_fill(2)))
	_check("elite.edge", _edge_near(slash, SLASH.RANK_ELITE))
	_check("elite.flash", _flash_near(slash, SLASH.rank_flash(2)))
	_check("elite.no_side_icon", slash.get_node_or_null("Flash/FlashShape") == null)
	_check("elite.badge", _badge_word(slash).to_upper() == SLASH.rank_badge_text(2).to_upper())
	_check("elite.chip", slash._call_chip != null and slash._call_chip.visible)

	## Boss look — halo scale must beat Minion's flash disc.
	var minion_flash_scale: float = slash._flash.scale.x if slash._flash != null else 0.0
	slash.apply_rank_look(1, "Goblin", "Evasive", false)
	await process_frame
	minion_flash_scale = slash._flash.scale.x if slash._flash != null else 0.0
	slash.apply_rank_look(3, "Vampire", "Bloodlust", false)
	await process_frame
	await process_frame
	_check("boss.band_fill", _band_fill_near(slash, SLASH.rank_fill(3)))
	_check("boss.edge", _edge_near(slash, SLASH.RANK_BOSS))
	_check("boss.flash", _flash_near(slash, SLASH.rank_flash(3)))
	_check("boss.no_side_icon", slash.get_node_or_null("Flash/FlashShape") == null)
	_check("boss.badge", _badge_word(slash).to_upper() == SLASH.rank_badge_text(3).to_upper())
	_check(
		"boss.halo_larger",
		slash._flash != null and slash._flash.scale.x > minion_flash_scale + 0.05
	)

	## Ability-less: chip hidden, badge still present.
	slash.apply_rank_look(1, "Golem", "", false)
	await process_frame
	_check("no_call.chip_hidden", slash._call_chip == null or not slash._call_chip.visible)
	_check("no_call.badge_on", slash._rank_badge != null and slash._rank_badge.visible)

	if slash.get_parent() != null:
		slash.get_parent().remove_child(slash)
	slash.free()
	for _i in 4:
		await process_frame


func _wheel_invariant() -> void:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main.boots", main != null)
	if main == null:
		return
	for i in 20:
		await process_frame
	paused = false
	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield"], false))
	_check("fight.staged", staged.begins_with("ok"))
	main.in_tutorial = false
	for i in 4:
		await process_frame
	_check("wheel.exists", main.wheel_view != null)
	if main.wheel_view == null:
		return
	var before: Rect2 = main.wheel_view.get_global_rect()
	## Prepare a cut-in without awaiting the full anim — layout only.
	if main.ability_slash != null and main.ability_slash.has_method("apply_rank_look"):
		main.ability_slash.visible = true
		main.ability_slash.size = Vector2(1680, 1040)
		main.ability_slash.global_position = Vector2.ZERO
		main.ability_slash._cutin_active = true
		main.ability_slash.apply_rank_look(3, "Ogre", "Empath", false)
		for i in 6:
			await process_frame
		var mid: Rect2 = main.wheel_view.get_global_rect()
		_check("wheel.unchanged_during_cutin", _rect_near(before, mid))
		main.ability_slash._blank_banner()
		for i in 4:
			await process_frame
		var after: Rect2 = main.wheel_view.get_global_rect()
		_check("wheel.unchanged_after_cutin", _rect_near(before, after))
	else:
		_check("slash.apply_rank_look", false)


func _band_fill_near(slash: Control, want: Color) -> bool:
	if slash._band_mat == null:
		return false
	var got: Variant = slash._band_mat.get_shader_parameter("fill_color")
	if typeof(got) != TYPE_COLOR:
		return false
	return _near(got as Color, want)


func _edge_near(slash: Control, want: Color) -> bool:
	if slash._edge_top == null:
		return false
	return _near(slash._edge_top.default_color, want)


func _flash_near(slash: Control, want: Color) -> bool:
	if slash._flash == null:
		return false
	var c: Color = slash._flash.modulate
	## Alpha is tweened; compare RGB only.
	return absf(c.r - want.r) < 0.08 and absf(c.g - want.g) < 0.08 and absf(c.b - want.b) < 0.08


func _title_is_crimson(slash: Control) -> bool:
	if slash._name_lbl == null:
		return false
	var f: Font = slash._name_lbl.get_theme_font("font")
	var want: Font = GAME_FONTS.card_title()
	return f == want or (f != null and want != null and f.resource_path == want.resource_path)


func _badge_word(slash: Control) -> String:
	if slash._rank_badge == null:
		return ""
	for c in slash._rank_badge.get_children():
		if c is Label:
			return str((c as Label).text)
	return ""


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.06 and absf(a.g - b.g) < 0.06 and absf(a.b - b.b) < 0.06 and absf(a.a - b.a) < 0.12


func _rect_near(a: Rect2, b: Rect2) -> bool:
	return absf(a.position.x - b.position.x) < 1.0 \
		and absf(a.position.y - b.position.y) < 1.0 \
		and absf(a.size.x - b.size.x) < 1.0 \
		and absf(a.size.y - b.size.y) < 1.0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
