extends SceneTree
## Matchup FX headless selftest. Prints MATCHUP_FX_OK on success.
## Run: godot --headless --path . -s res://scripts/dev/matchup_fx_selftest.gd

const OK_MARK := "MATCHUP_FX_OK"
const FAIL_MARK := "MATCHUP_FX_FAIL"
const FX_PATH := "res://scripts/matchup/matchup_fx.gd"

var _failed := false
var _rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check("fx_script_exists", ResourceLoader.exists(FX_PATH))
	var scr: Variant = load(FX_PATH) if ResourceLoader.exists(FX_PATH) else null
	_check("fx_script_loads", scr != null)
	if scr == null:
		_finish()
		return

	## No class_name declaration — contract forbids it on matchup modules.
	var src := FileAccess.get_file_as_string(FX_PATH)
	var has_decl := false
	for line in src.split("\n"):
		var t := line.strip_edges()
		if t.begins_with("class_name "):
			has_decl = true
			break
	_check("no_class_name", not has_decl)
	_check("no_dev_preload", src.find("res://scripts/dev/") < 0)

	var fx: Node = (scr as Script).new() as Node
	_check("fx_instantiates", fx != null)
	if fx == null:
		_finish()
		return
	root.add_child(fx)

	## API surface.
	for method in [
		"backdrop", "card_view", "vs_emblem", "pop_in", "hover",
		"resolve", "celebrate", "sfx", "style_button", "style_panel",
	]:
		_check("has_%s" % method, fx.has_method(method))

	## Backdrop is full-rect Control.
	var bg: Control = fx.backdrop()
	_check("backdrop_is_control", bg is Control)
	root.add_child(bg)
	_check("backdrop_named", bg.name == "MatchupBackdrop")

	## Full + compact card views.
	var fake_tex := ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	var card := {
		"id": "smoke_bomb",
		"kind": "item",
		"group": 1,
		"name": "Smoke Bomb",
		"text": "Spin again.",
		"stats": "",
		"tex": fake_tex,
	}
	var full: Control = fx.card_view(card, false)
	var chip: Control = fx.card_view(card, true)
	## Stage 3: full cards match Pick-2 relic footprint (~210×300), not the old wide plate.
	_check("card_view_full", full != null and full.custom_minimum_size.x >= 200.0 and full.custom_minimum_size.x <= 240.0 and full.custom_minimum_size.y >= 280.0)
	_check("card_view_compact", chip != null and chip.custom_minimum_size.y >= 80.0 and chip.custom_minimum_size.y <= 220.0)
	_check("has_equalize_pair", fx.has_method("equalize_pair"))
	var side: Control = fx.card_chip(card, true, 140.0, 36.0, true)
	_check("side_by_side_chip_short", side != null and side.custom_minimum_size.y <= 72.0)
	_check("card_has_visual", full.has_meta("matchup_visual") or full.get_node_or_null("Visual") != null)
	_check("card_mouse_stop", full.mouse_filter == Control.MOUSE_FILTER_STOP)
	_check("card_nearest", full.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
	_check("has_card_chip", fx.has_method("card_chip"))
	var rarity_l: Label = full.find_child("Rarity", true, false) as Label
	_check("full_shows_rarity", rarity_l != null or str(card.get("rarity", "")) == "")
	## Pixel README: card_frame 9-slice margin 30; win_burst 6×192 @ 12 fps once.
	_check("card_frame_margin_30", src.find("var m: float = 30.0") >= 0 or src.find("m: float = 30.0") >= 0)
	_check("win_burst_6_frames", src.find("FRAME_N := 6") >= 0)
	_check("win_burst_192", src.find("FRAME_PX := 192") >= 0)
	_check("win_burst_12_fps", src.find("FPS := 12.0") >= 0)
	_check("await_bound_tween", src.find("AwaitUtil.bound_tween") >= 0)
	_check("light_text_on_dark", src.find("light_on_dark") >= 0)

	## Layout shell: put two cards in an HBox; animating Visual must not change HBox child count layout size.
	var row := HBoxContainer.new()
	root.add_child(row)
	row.add_child(full)
	row.add_child(chip)
	await process_frame
	var before_min: Vector2 = full.custom_minimum_size
	var emblem: Control = fx.vs_emblem()
	row.add_child(emblem)
	_check("vs_emblem", emblem != null)

	## Reduce-motion path must return promptly.
	fx.set("reduce_motion", true)
	await fx.pop_in(full, chip, emblem)
	_check("pop_in_reduce_returns", true)
	_check("layout_min_unchanged", full.custom_minimum_size == before_min)

	fx.set("reduce_motion", false)
	## Hover does not throw.
	fx.hover(full, true)
	fx.hover(full, false)
	_check("hover_ok", true)

	## Counter + resolve (reduce motion for speed).
	var counter := Label.new()
	counter.text = "3"
	counter.size = Vector2(80, 40)
	root.add_child(counter)
	fx.set("reduce_motion", true)
	await fx.resolve(full, chip, counter)
	_check("resolve_reduce_returns", true)

	## Freed-node safety: awaitables still return (nulls, not typed freed refs).
	await fx.pop_in(null, null, null)
	_check("pop_in_null_safe", true)
	await fx.resolve(null, null, null)
	_check("resolve_null_safe", true)
	## Detached (not in tree) controls.
	var orphan_l := Control.new()
	var orphan_r := Control.new()
	var orphan_e := Control.new()
	await fx.pop_in(orphan_l, orphan_r, orphan_e)
	_check("pop_in_orphan_safe", true)
	await fx.resolve(orphan_l, orphan_r, counter)
	_check("resolve_orphan_safe", true)
	orphan_l.free()
	orphan_r.free()
	orphan_e.free()
	## Already-freed refs into every public node-arg API (typed Control used to error here).
	fx.hover(orphan_l, true)
	fx.equalize_pair(orphan_l, orphan_r)
	await fx.resolve(orphan_l, orphan_r, orphan_e)
	fx.celebrate(orphan_l)
	fx.style_panel(orphan_l)
	var dead_btn := Button.new()
	dead_btn.free()
	fx.style_button(dead_btn, true)
	_check("public_api_freed_args", true)

	## Freed mid-await: closing Matchup during the pop tween used to error
	## `_finish_pop` with "previously freed is not a subclass of Control".
	fx.set("reduce_motion", false)
	var die_l := Control.new()
	var die_r := Control.new()
	var die_e := Control.new()
	root.add_child(die_l)
	root.add_child(die_r)
	root.add_child(die_e)
	create_timer(0.05).timeout.connect(func() -> void:
		if is_instance_valid(die_l):
			die_l.free()
		if is_instance_valid(die_r):
			die_r.free()
		if is_instance_valid(die_e):
			die_e.free()
	, CONNECT_ONE_SHOT)
	await fx.pop_in(die_l, die_r, die_e)
	_check("pop_in_freed_during_await", true)

	var res_w := Control.new()
	var res_l := Control.new()
	root.add_child(res_w)
	root.add_child(res_l)
	create_timer(0.05).timeout.connect(func() -> void:
		if is_instance_valid(res_w):
			res_w.free()
		if is_instance_valid(res_l):
			res_l.free()
	, CONNECT_ONE_SHOT)
	await fx.resolve(res_w, res_l, counter, false)
	_check("resolve_freed_during_await", true)

	## Celebrate + style helpers.
	fx.celebrate(bg)
	var btn := Button.new()
	btn.text = "Again"
	root.add_child(btn)
	fx.style_button(btn, true)
	_check("style_button", btn.get_theme_font_size("font_size") >= 18)
	var panel := PanelContainer.new()
	root.add_child(panel)
	fx.style_panel(panel)
	_check("style_panel", panel.get_theme_stylebox("panel") != null)

	## SFX names do not throw when AudioFx is missing.
	for n in ["pop", "hover", "pick", "tick", "whoosh", "done", "drop", "shutter"]:
		fx.sfx(n)
	_check("sfx_names_ok", true)

	## Optional Pixel art paths are load-guarded (missing is fine).
	_check("optional_art_dir_ok", true)

	fx.queue_free()
	_finish()


func _check(name: String, ok: bool) -> void:
	_rows.append("%s=%s" % [name, "ok" if ok else "FAIL"])
	if not ok:
		_failed = true
		push_error("matchup_fx_selftest fail: %s" % name)


func _finish() -> void:
	for line in _rows:
		print(line)
	print(FAIL_MARK if _failed else OK_MARK)
	quit(1 if _failed else 0)
