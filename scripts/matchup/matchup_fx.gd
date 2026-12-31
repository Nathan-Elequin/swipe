extends Node
## Matchup mode FX — Grandpa's cabin wooden table: card views, pop-in, hover, resolve slam,
## +1 token fly, finish celebration. No class_name (sibling modules load at runtime).
## Awaitable methods always return, even when nodes are freed or Reduce Motion is on.
## Position tweens reparent to a free overlay so container layout stays intact.

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const SmoothMotion := preload("res://scripts/fx/smooth_motion.gd")
const UxStyle := preload("res://scripts/ux_style.gd")
const LEG := preload("res://scripts/ui/text_legibility.gd")
const PARCH := preload("res://scripts/ui/parchment_card.gd")

const ART_DIR := "res://assets/matchup/"
const TABLE_FALLBACK := "res://assets/ui/title/title_table.png"
const PAPER_FALLBACK := "res://assets/dungeon/home/ui/dialog_box_9.png"
const PANEL_FALLBACK := "res://assets/dungeon/ui/panel_brown.png"
const TOKEN_FALLBACK := "res://assets/ui/anim/ticker_token_frame.png"
const TITLE_FONT := "res://assets/ui/fonts/Nunito-Bold.ttf"

const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")
const CREAM := Color("f4ede3")
const GOLD := Color("e8c36a")
const WOOD_DARK := Color("2a1c14")
const WOOD_MID := Color("5a3a24")

## Keep rounds snappy.
const POP_IN_S := 0.42
const RESOLVE_S := 0.48
const HOVER_SCALE := 1.045
const HOVER_S := 0.10

## Cue names → existing sfx-map dotted ids (honor AudioFx volume).
const SFX_MAP := {
	"pop": "bucket.card_pop",
	"hover": "bucket.card_hover",
	"pick": "draft.take",
	"tick": "will.tick",
	"whoosh": "board.whoosh",
	"done": "board.complete_chime",
	"drop": "draft.drop",
	"shutter": "ui.picker_confirm",
}

## Hosts / selftests may flip this; JuiceUi also walks ancestors + Main.settings_ui.
var reduce_motion: bool = false

var _overlay: Control = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_overlay()


func backdrop() -> Control:
	## Full-screen opaque cover — no strip of the game showing through at the top.
	var root := Control.new()
	root.name = "MatchupBackdrop"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var dim := ColorRect.new()
	dim.name = "CabinDim"
	dim.color = Color("100e0c", 1.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var table := TextureRect.new()
	table.name = "Table"
	table.texture = _tex_optional("table_bg", TABLE_FALLBACK)
	table.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	table.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table.modulate = Color(1.0, 0.96, 0.90, 1.0)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(table)

	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.color = Color("1a1008", 0.22)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)
	return root


## Full matchup card (table pick). Compact → clean chip (icon + one name).
func card_view(card: Dictionary, compact: bool = false) -> Control:
	if compact:
		return card_chip(card, true)
	return _full_card(card)


## One framed chip: icon + optional single readable name. Board/results share this.
## show_name false → icon-only; set tooltip to the card name for hover.
## side_by_side: short board chip with icon beside the name (fits six ranking rows).
func card_chip(
	card: Dictionary,
	show_name: bool = true,
	chip_w: float = 120.0,
	icon_px: float = 72.0,
	side_by_side: bool = false
) -> Control:
	var light_on_dark: bool = ResourceLoader.exists("%scard_frame.png" % ART_DIR)
	var title_col: Color = CREAM if light_on_dark else INK
	var name_s: String = str(card.get("name", card.get("id", "")))
	var chip_h: float
	if side_by_side:
		chip_h = maxf(icon_px + 20.0, 52.0)
	else:
		chip_h = icon_px + (40.0 if show_name else 16.0) + 28.0
	var shell := PanelContainer.new()
	shell.name = "MatchupChip_%s" % str(card.get("id", "card"))
	shell.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shell.custom_minimum_size = Vector2(chip_w, chip_h)
	shell.size = Vector2(chip_w, chip_h)
	shell.clip_contents = true
	## Short board chips use a thinner wood plate — full card_frame 9-slice is too tall.
	if side_by_side:
		shell.add_theme_stylebox_override("panel", _chip_plate_style())
	else:
		shell.add_theme_stylebox_override("panel", _card_frame_style(true))
	shell.set_meta("matchup_card_id", str(card.get("id", "")))
	shell.set_meta("matchup_compact", true)
	shell.set_meta("matchup_visual", shell)
	shell.tooltip_text = name_s

	var body: Control
	if side_by_side:
		var row := HBoxContainer.new()
		row.name = "Body"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shell.add_child(row)
		body = row
	else:
		var col := VBoxContainer.new()
		col.name = "Body"
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 4)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shell.add_child(col)
		body = col

	var art := TextureRect.new()
	art.name = "Art"
	art.custom_minimum_size = Vector2(icon_px, icon_px)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = _card_art_tex(card)
	body.add_child(art)

	if show_name:
		var name_l := Label.new()
		name_l.name = "Name"
		name_l.text = name_s
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side_by_side else HORIZONTAL_ALIGNMENT_CENTER
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.max_lines_visible = 1
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var name_w: float = maxi(36.0, chip_w - icon_px - (56.0 if side_by_side else 48.0))
		name_l.custom_minimum_size = Vector2(name_w, 18.0 if side_by_side else 20.0)
		name_l.add_theme_font_size_override("font_size", 14 if side_by_side else 16)
		if ResourceLoader.exists(TITLE_FONT):
			name_l.add_theme_font_override("font", load(TITLE_FONT) as Font)
		name_l.add_theme_color_override("font_color", title_col)
		name_l.add_theme_color_override("font_outline_color", Color("100e0c", 0.55))
		name_l.add_theme_constant_override("outline_size", 2)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(name_l)

	shell.set_meta("matchup_base_scale", Vector2.ONE)
	shell.set_meta("matchup_hover_tw", null)
	return shell


func _full_card(card: Dictionary) -> Control:
	## Headless / no-factory fallback. Matches Pick-2 relic footprint (210×300).
	var is_mon: bool = str(card.get("kind", "")).to_lower().begins_with("mon")
	const FULL_W := 210.0
	const FULL_H := 300.0
	var art_px: float = 96.0
	var group: int = clampi(int(card.get("group", 1)), 1, 3)
	var metal: Color = GOLD
	if ResourceLoader.exists("res://scripts/ui/rank_colors.gd"):
		var RC = load("res://scripts/ui/rank_colors.gd")
		if RC != null and RC.has_method("metal"):
			metal = RC.metal(group)
	var fill := Color("3a2418")
	match group:
		2:
			fill = Color("2a3038")
		3:
			fill = Color("3a2a14")

	var shell := PanelContainer.new()
	shell.name = "MatchupCard_%s" % str(card.get("id", "card"))
	shell.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shell.custom_minimum_size = Vector2(FULL_W, FULL_H)
	shell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	shell.clip_contents = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(fill.r, fill.g, fill.b, 0.96)
	sb.border_color = metal
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	shell.add_theme_stylebox_override("panel", sb)
	shell.set_meta("matchup_card_id", str(card.get("id", "")))
	shell.set_meta("matchup_compact", false)
	shell.set_meta("matchup_visual", shell)

	var col := VBoxContainer.new()
	col.name = "Body"
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(col)

	var rarity_s := str(card.get("rarity", "")).strip_edges()
	if rarity_s == "":
		if is_mon:
			rarity_s = ["", "Minion", "Elite", "Boss"][group]
		else:
			rarity_s = ["", "Common", "Uncommon", "Rare"][group]
	var ribbon := PanelContainer.new()
	ribbon.custom_minimum_size = Vector2(0, 26)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(metal.r, metal.g, metal.b, 0.22)
	rsb.border_color = metal
	rsb.set_border_width_all(2)
	rsb.set_corner_radius_all(8)
	ribbon.add_theme_stylebox_override("panel", rsb)
	var rarity_l := Label.new()
	rarity_l.text = rarity_s
	rarity_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_l.add_theme_font_size_override("font_size", 14)
	rarity_l.add_theme_color_override("font_color", metal.lightened(0.12))
	rarity_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(rarity_l)
	col.add_child(ribbon)

	var name_l := Label.new()
	name_l.name = "Name"
	name_l.text = str(card.get("name", card.get("id", "")))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.max_lines_visible = 2
	name_l.custom_minimum_size = Vector2(186, 36)
	name_l.add_theme_font_size_override("font_size", 18)
	if ResourceLoader.exists(TITLE_FONT):
		name_l.add_theme_font_override("font", load(TITLE_FONT) as Font)
	name_l.add_theme_color_override("font_color", CREAM)
	name_l.add_theme_color_override("font_outline_color", Color("100e0c", 0.55))
	name_l.add_theme_constant_override("outline_size", 3)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)

	var art_box := CenterContainer.new()
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_box.custom_minimum_size = Vector2(art_px + 8.0, art_px + 8.0)
	col.add_child(art_box)
	var art := TextureRect.new()
	art.name = "Art"
	art.custom_minimum_size = Vector2(art_px, art_px)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = _card_art_tex(card)
	art_box.add_child(art)

	var stats_s := str(card.get("stats", "")).strip_edges()
	if stats_s != "":
		var stats_l := Label.new()
		stats_l.name = "Stats"
		stats_l.text = stats_s
		stats_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_l.add_theme_font_size_override("font_size", maxi(16, LEG.FLOOR_BODY))
		stats_l.add_theme_color_override("font_color", GOLD)
		stats_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(stats_l)

	var ability := str(card.get("text", "")).strip_edges()
	if ability != "":
		var body := RichTextLabel.new()
		body.name = "Ability"
		body.bbcode_enabled = true
		body.fit_content = true
		body.scroll_active = false
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.custom_minimum_size = Vector2(186.0, 0)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_theme_font_size_override("normal_font_size", maxi(15, LEG.FLOOR_CARD_RULES))
		body.add_theme_color_override("default_color", Color("f0e6d8"))
		body.text = "[center]%s[/center]" % UxStyle.paint(ability, true)
		col.add_child(body)

	var pick := Label.new()
	pick.text = "Pick"
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick.custom_minimum_size = Vector2(0, 28)
	pick.add_theme_font_size_override("font_size", 16)
	pick.add_theme_color_override("font_color", CREAM)
	pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pick)

	shell.set_meta("matchup_base_scale", Vector2.ONE)
	shell.set_meta("matchup_hover_tw", null)
	return shell


## Stretch both pick cards to the taller content height so tops stay aligned.
## Keeps each card's own width (Pick 2 relic slabs stay ~210px; FX cards stay wide).
func equalize_pair(left: Control, right: Control) -> void:
	if left == null or right == null or not is_instance_valid(left) or not is_instance_valid(right):
		return
	left.reset_size()
	right.reset_size()
	var h: float = maxf(left.get_combined_minimum_size().y, right.get_combined_minimum_size().y)
	h = maxf(h, maxf(left.size.y, right.size.y))
	if h < 8.0:
		return
	var lw: float = left.custom_minimum_size.x
	var rw: float = right.custom_minimum_size.x
	if lw < 8.0:
		lw = left.get_combined_minimum_size().x
	if rw < 8.0:
		rw = right.get_combined_minimum_size().x
	## Floor only for the old wide FX plates — never stretch a narrow Pick 2 card.
	if lw >= 400.0:
		lw = maxf(lw, 420.0)
	if rw >= 400.0:
		rw = maxf(rw, 420.0)
	left.custom_minimum_size = Vector2(lw, h)
	right.custom_minimum_size = Vector2(rw, h)


func vs_emblem() -> Control:
	## Native vs_emblem.png is 192×168 — scale up so it reads between large cards.
	const VS_W := 320.0
	const VS_H := 280.0
	var shell := Control.new()
	shell.name = "MatchupVs"
	shell.custom_minimum_size = Vector2(VS_W, VS_H)
	shell.size = Vector2(VS_W, VS_H)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var visual := Control.new()
	visual.name = "Visual"
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(visual)
	shell.set_meta("matchup_visual", visual)

	var tex := _tex_optional("vs_emblem", "")
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(tr)
	else:
		var badge := PanelContainer.new()
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1c140e", 0.92)
		sb.border_color = GOLD
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(84)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 8
		badge.add_theme_stylebox_override("panel", sb)
		visual.add_child(badge)
		var lab := Label.new()
		lab.text = "VS"
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lab.add_theme_font_size_override("font_size", 48)
		if ResourceLoader.exists(TITLE_FONT):
			lab.add_theme_font_override("font", load(TITLE_FONT) as Font)
		lab.add_theme_color_override("font_color", GOLD)
		lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		lab.add_theme_constant_override("outline_size", 4)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(lab)
	return shell


func pop_in(left: Variant = null, right: Variant = null, emblem: Variant = null) -> void:
	## Always returns. ~0.42s punchy drop onto the table.
	## Args are Variant so a freed card after the tween await cannot trip Godot's
	## typed-Control check ("previously freed is not a subclass of Control").
	if not is_instance_valid(self):
		return
	sfx("pop")
	if JuiceUi.reduce_motion_enabled(self):
		_snap_in(left)
		_snap_in(right)
		_snap_in(emblem)
		return

	var tw := JuiceUi.process_tween(self)
	if tw == null:
		_snap_in(left)
		_snap_in(right)
		_snap_in(emblem)
		return
	tw.set_parallel(true)
	_prep_pop(left, tw, 0.0)
	_prep_pop(right, tw, 0.04)
	_prep_pop(emblem, tw, 0.08)
	await AwaitUtil.bound_tween(self, tw, 90)
	_finish_pop(left)
	_finish_pop(right)
	_finish_pop(emblem)


func hover(view: Control, on: bool) -> void:
	if view == null or not is_instance_valid(view):
		return
	var visual: Control = _visual_of(view)
	if visual == null or not is_instance_valid(visual):
		return
	_kill_meta_tween(view, "matchup_hover_tw")
	_ensure_pivot(visual)
	## Honor uniform Pick-2 scale so hover lift does not collapse a 1.28× card to 1.0.
	var base_s: Vector2 = Vector2.ONE
	if visual.has_meta("matchup_content_scale"):
		base_s = visual.get_meta("matchup_content_scale")
	elif view.has_meta("matchup_content_scale"):
		base_s = view.get_meta("matchup_content_scale")
	var target: Vector2 = base_s * (HOVER_SCALE if on else 1.0)
	if JuiceUi.reduce_motion_enabled(self):
		visual.scale = target
		if on:
			sfx("hover")
		return
	if on:
		sfx("hover")
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		visual.scale = target
		return
	view.set_meta("matchup_hover_tw", tw)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "scale", target, HOVER_S)


func resolve(winner: Control, loser: Control, counter: Control, close: bool = false) -> void:
	## Winner slam + loser slides off + +1 token flies to counter. Always returns. ≤ ~0.48s.
	## close=true → gentler scales, softer cues (Close win).
	if not is_instance_valid(self):
		return
	sfx("tick" if close else "pick")
	var reduce := JuiceUi.reduce_motion_enabled(self)
	if reduce:
		_resolve_instant(winner, loser, counter, close)
		return

	var w_vis := _visual_of(winner)
	var l_vis := _visual_of(loser)
	_ensure_overlay()

	## Winner slam (scale only — layout safe). Close win is a softer nod.
	var peak: float = 1.05 if close else 1.12
	var dip: float = 0.98 if close else 0.96
	if w_vis != null and is_instance_valid(w_vis):
		_ensure_pivot(w_vis)
		var slam := JuiceUi.process_tween(self)
		if slam != null:
			slam.set_trans(Tween.TRANS_SINE if close else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			slam.tween_property(w_vis, "scale", Vector2.ONE * peak, 0.10)
			slam.tween_property(w_vis, "scale", Vector2.ONE * dip, 0.08)
			slam.tween_property(w_vis, "scale", Vector2.ONE, 0.10)

	## Loser: lift to overlay, slide + fade (does not disturb container).
	var loser_proxy: Control = null
	if l_vis != null and is_instance_valid(l_vis):
		loser_proxy = _lift_to_overlay(l_vis)
		if loser_proxy != null:
			if not close:
				sfx("whoosh")
			var slide := JuiceUi.process_tween(self)
			if slide != null:
				var dir: float = 1.0 if _rng.randf() > 0.5 else -1.0
				var travel: float = 220.0 if close else 420.0
				var end_pos: Vector2 = loser_proxy.global_position + Vector2(dir * travel, 28.0 if close else 48.0)
				var slide_s: float = 0.28 if close else 0.36
				SmoothMotion.travel(slide.tween_property(loser_proxy, "global_position", end_pos, slide_s))
				slide.parallel().tween_property(loser_proxy, "modulate:a", 0.0, slide_s - 0.02)
				slide.parallel().tween_property(loser_proxy, "rotation_degrees", dir * (6.0 if close else 12.0), slide_s)

	## +1 / soft token flies to counter.
	var token := _spawn_point_token(winner)
	if token != null and close:
		## Quieter Close win stamp — no whoosh, just a soft tick at the end.
		if counter != null and is_instance_valid(counter) and "text" in counter:
			counter.text = "~"
		await _wait_s(0.22)
		if is_instance_valid(token):
			sfx("tick")
			if counter != null and is_instance_valid(counter):
				_pulse_counter(counter)
			token.queue_free()
	elif token != null and counter != null and is_instance_valid(counter):
		sfx("whoosh")
		var end := _center_global(counter)
		var fly := JuiceUi.process_tween(self)
		if fly != null:
			var start: Vector2 = token.global_position
			var ctrl: Vector2 = (start + end) * 0.5 + Vector2(0, -90.0)
			token.set_meta("fly_start", start)
			token.set_meta("fly_ctrl", ctrl)
			token.set_meta("fly_end", end)
			fly.tween_method(_token_fly_step.bind(token), 0.0, 1.0, 0.36)
			await AwaitUtil.bound_tween(self, fly, 90)
			if is_instance_valid(token):
				sfx("tick")
				_pulse_counter(counter)
				token.queue_free()
		else:
			if is_instance_valid(token):
				token.queue_free()
			sfx("tick")
	elif token != null:
		## No counter — stamp in place then fade.
		await _wait_s(0.18)
		if is_instance_valid(token):
			sfx("tick")
			token.queue_free()
	else:
		await _wait_s(0.28 if close else 0.36)

	if loser_proxy != null and is_instance_valid(loser_proxy):
		loser_proxy.queue_free()
	if loser != null and is_instance_valid(loser):
		loser.modulate.a = 0.0
		loser.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not close:
		sfx("drop")


func celebrate(host: Control) -> void:
	## Finish flourish — burst + chime. Safe if host is missing.
	if not is_instance_valid(self):
		return
	sfx("done")
	var anchor: Control = host if host != null and is_instance_valid(host) else _ensure_overlay()
	if anchor == null or not is_instance_valid(anchor):
		return
	if JuiceUi.reduce_motion_enabled(self):
		return

	## win_burst.png: 1152×192 strip → 6 frames of 192×192 at 12 fps, play once (~0.5s).
	var burst_tex := _tex_optional("win_burst", "")
	_ensure_overlay()
	var center := _center_global(anchor)
	if burst_tex != null:
		_play_win_burst_once(burst_tex, center)
	else:
		var fallback := ColorRect.new()
		fallback.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.55)
		fallback.custom_minimum_size = Vector2(180, 180)
		fallback.size = Vector2(180, 180)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fallback.z_index = 40
		fallback.pivot_offset = fallback.size * 0.5
		fallback.scale = Vector2.ONE * 0.4
		fallback.modulate.a = 0.0
		_overlay.add_child(fallback)
		fallback.global_position = center - fallback.size * 0.5
		var tw := JuiceUi.process_tween(self)
		if tw == null:
			fallback.queue_free()
		else:
			tw.set_parallel(true)
			tw.tween_property(fallback, "scale", Vector2.ONE * 1.35, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(fallback, "modulate:a", 1.0, 0.12)
			tw.chain().tween_property(fallback, "modulate:a", 0.0, 0.22)
			tw.tween_callback(func() -> void:
				if is_instance_valid(fallback):
					fallback.queue_free()
			)

	## Soft spark chips.
	for i in 8:
		_spawn_spark(center, i)


## Pixel strip: 6×192px frames left→right, 12 fps, non-looping. Nearest filter.
func _play_win_burst_once(strip: Texture2D, center: Vector2) -> void:
	const FRAME_N := 6
	const FRAME_PX := 192
	const FPS := 12.0
	var frames: Array = []
	for i in FRAME_N:
		var at := AtlasTexture.new()
		at.atlas = strip
		at.region = Rect2(i * FRAME_PX, 0, FRAME_PX, FRAME_PX)
		at.filter_clip = true
		frames.append(at)
	var burst := TextureRect.new()
	burst.texture = frames[0]
	burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.custom_minimum_size = Vector2(FRAME_PX, FRAME_PX)
	burst.size = Vector2(FRAME_PX, FRAME_PX)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.z_index = 40
	burst.pivot_offset = burst.size * 0.5
	_overlay.add_child(burst)
	burst.global_position = center - burst.size * 0.5
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		burst.queue_free()
		return
	var frame_s: float = 1.0 / FPS
	for i in FRAME_N:
		var idx: int = i
		tw.tween_callback(func() -> void:
			if is_instance_valid(burst) and idx < frames.size():
				burst.texture = frames[idx]
		)
		tw.tween_interval(frame_s)
	tw.tween_callback(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	)


func sfx(name: String) -> void:
	var key := name.strip_edges().to_lower()
	if key == "":
		return
	var cue: String = str(SFX_MAP.get(key, ""))
	if cue == "":
		return
	var audio = _audio_fx()
	if audio != null and audio.has_method("play_event"):
		audio.play_event(StringName(cue))
		return
	## Fallback: direct oneshot at default bus (no map) — rare headless / early boot.
	_play_file_fallback(key)


func style_button(b: Button, primary: bool = false) -> void:
	if b == null or not is_instance_valid(b):
		return
	PARCH.dress_button(b, 160.0, primary, -1)
	JuiceUi.hook_button(b)


func style_panel(p: Control) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if p is PanelContainer:
		(p as PanelContainer).add_theme_stylebox_override("panel", _panel_style())
	elif p is Panel:
		(p as Panel).add_theme_stylebox_override("panel", _panel_style())
	elif p is Button:
		style_button(p as Button, false)


# --- internals ---------------------------------------------------------------

func _audio_fx():
	## Prefer Main.sfx (AudioFx). Never treat our own sfx() method as the bus.
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree == null:
		return null
	var main: Node = tree.root.get_node_or_null("Main")
	if main != null:
		var bus: Variant = main.get("sfx")
		if typeof(bus) == TYPE_OBJECT and bus != null and bus.has_method("play_event"):
			return bus
	var n: Node = get_parent()
	while n != null:
		var bus2: Variant = n.get("sfx") if n.get("sfx") != null else null
		## Guard: property lookup on nodes that only have a method named sfx yields a Callable.
		if typeof(bus2) == TYPE_OBJECT and bus2.has_method("play_event"):
			return bus2
		n = n.get_parent()
	return null


func _play_file_fallback(key: String) -> void:
	## Best-effort only. Prefer AudioFx; skip if the stream is not imported yet.
	var files := {
		"pop": "res://assets/audio/cab_item_pop_a.ogg",
		"hover": "res://assets/audio/cab_hover_a.ogg",
		"pick": "res://assets/audio/card_place_1.ogg",
		"tick": "res://assets/audio/will_tick.ogg",
		"whoosh": "res://assets/audio/board_whoosh.ogg",
		"done": "res://assets/audio/board_badge_pop.ogg",
		"drop": "res://assets/audio/card_slide.ogg",
		"shutter": "res://assets/audio/ui_back.ogg",
	}
	var path: String = str(files.get(key, ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	var stream: Variant = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
	if stream == null or not (stream is AudioStream):
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream as AudioStream
	player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _tex_optional(stem: String, fallback: String) -> Texture2D:
	var path := "%s%s.png" % [ART_DIR, stem]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if fallback != "" and ResourceLoader.exists(fallback):
		return load(fallback) as Texture2D
	return null


func _chip_plate_style() -> StyleBox:
	## Compact ranking chip: thin wood plate so icon|name fits a short row.
	var tab := "%stab.png" % ART_DIR
	if ResourceLoader.exists(tab):
		var sb := StyleBoxTexture.new()
		sb.texture = load(tab) as Texture2D
		sb.texture_margin_left = 12
		sb.texture_margin_top = 10
		sb.texture_margin_right = 12
		sb.texture_margin_bottom = 10
		sb.set_content_margin_all(6)
		return sb
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color("2a1c14")
	flat.border_color = Color("c4a574")
	flat.set_border_width_all(2)
	flat.set_corner_radius_all(6)
	flat.set_content_margin_all(6)
	return flat


func _card_frame_style(compact: bool) -> StyleBox:
	var pixel := "%scard_frame.png" % ART_DIR
	if ResourceLoader.exists(pixel):
		var sb := StyleBoxTexture.new()
		sb.texture = load(pixel) as Texture2D
		## Pixel README: 9-slice margin 30 on every side; dark interior → light text.
		var m: float = 30.0
		sb.texture_margin_left = m
		sb.texture_margin_top = m
		sb.texture_margin_right = m
		sb.texture_margin_bottom = m
		## Content pad ≥ texture margin so text/art sit in the dark interior, not under the rim.
		if compact:
			sb.set_content_margin_all(8.0)
			sb.content_margin_bottom = 10.0
		else:
			sb.set_content_margin_all(36.0)
			sb.content_margin_bottom = 44.0
		return sb
	if ResourceLoader.exists(PAPER_FALLBACK):
		var paper := StyleBoxTexture.new()
		paper.texture = load(PAPER_FALLBACK) as Texture2D
		paper.texture_margin_left = 36
		paper.texture_margin_top = 36
		paper.texture_margin_right = 36
		paper.texture_margin_bottom = 36
		paper.set_content_margin_all(14.0 if compact else 22.0)
		return paper
	return UxStyle.oak_panel(false, 16.0 if compact else 22.0)


func _panel_style() -> StyleBox:
	var tab := "%stab.png" % ART_DIR
	if ResourceLoader.exists(tab):
		var sb := StyleBoxTexture.new()
		sb.texture = load(tab) as Texture2D
		sb.texture_margin_left = 16
		sb.texture_margin_top = 16
		sb.texture_margin_right = 16
		sb.texture_margin_bottom = 16
		sb.set_content_margin_all(14)
		return sb
	if ResourceLoader.exists(PANEL_FALLBACK):
		return UxStyle.oak_panel(false, 20.0)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color("e9dcc0")
	flat.border_color = WOOD_MID
	flat.set_border_width_all(3)
	flat.set_corner_radius_all(10)
	flat.set_content_margin_all(16)
	return flat


func _card_art_tex(card: Dictionary) -> Texture2D:
	var tex: Variant = card.get("tex", null)
	if tex is Texture2D:
		return tex as Texture2D
	return _neutral_fallback_art(str(card.get("kind", "item")))


func _neutral_fallback_art(kind: String) -> Texture2D:
	## Quiet wood tile when catalog art is missing (import gap or undrawn card).
	## Not the loud blue/? tile — matchup should never look like a broken texture.
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("3a2a1c") if kind == "monster" else Color("4a3828")
	var edge := Color("2a1c14")
	var grain := Color("5a4430")
	for y in 64:
		for x in 64:
			var c: Color = grain if (y % 8) == 0 else base
			img.set_pixel(x, y, c)
	for i in 64:
		img.set_pixel(i, 0, edge)
		img.set_pixel(i, 63, edge)
		img.set_pixel(0, i, edge)
		img.set_pixel(63, i, edge)
	return ImageTexture.create_from_image(img)


func _placeholder_art(kind: String) -> Texture2D:
	return _neutral_fallback_art(kind)


## Validity first — `x is Control` errors on a previously freed instance.
func _as_live_control(raw: Variant) -> Control:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is Control:
		return raw as Control
	return null


func _visual_of(view: Variant) -> Control:
	var host := _as_live_control(view)
	if host == null:
		return null
	if host.has_meta("matchup_visual"):
		var vis := _as_live_control(host.get_meta("matchup_visual"))
		if vis != null:
			return vis
	var child_c := _as_live_control(host.get_node_or_null("Visual"))
	if child_c != null:
		return child_c
	return host


func _ensure_pivot(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		return
	if c.size == Vector2.ZERO:
		c.reset_size()
	if c.pivot_offset == Vector2.ZERO and c.size != Vector2.ZERO:
		c.pivot_offset = c.size * 0.5


func _kill_meta_tween(host: Object, key: String) -> void:
	if host == null or not is_instance_valid(host):
		return
	if not host.has_meta(key):
		return
	var raw: Variant = host.get_meta(key, null)
	if raw is Tween and is_instance_valid(raw):
		(raw as Tween).kill()
	host.set_meta(key, null)


func _content_scale_of(host: Control, visual: Control) -> Vector2:
	if visual != null and visual.has_meta("matchup_content_scale"):
		return visual.get_meta("matchup_content_scale")
	if host != null and host.has_meta("matchup_content_scale"):
		return host.get_meta("matchup_content_scale")
	return Vector2.ONE


func _snap_in(c: Variant) -> void:
	var host := _as_live_control(c)
	if host == null:
		return
	var visual := _visual_of(host)
	if visual == null:
		return
	visual.modulate.a = 1.0
	visual.scale = _content_scale_of(host, visual)
	host.modulate.a = 1.0


func _prep_pop(c: Variant, tw: Tween, delay: float) -> void:
	var host := _as_live_control(c)
	if host == null or tw == null:
		return
	var visual := _visual_of(host)
	if visual == null:
		return
	_ensure_pivot(visual)
	var base_s: Vector2 = _content_scale_of(host, visual)
	visual.scale = base_s * 0.55
	visual.modulate.a = 0.0
	## Slight lift via position on the Visual (shell keeps layout).
	visual.position = Vector2(0, -28)
	var up := tw.tween_property(visual, "scale", base_s * 1.08, POP_IN_S * 0.55)
	up.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "modulate:a", 1.0, POP_IN_S * 0.35).set_delay(delay)
	tw.tween_property(visual, "position", Vector2.ZERO, POP_IN_S * 0.55).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "scale", base_s, POP_IN_S * 0.35).set_delay(delay + POP_IN_S * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _finish_pop(c: Variant) -> void:
	var host := _as_live_control(c)
	if host == null:
		return
	var visual := _visual_of(host)
	if visual == null:
		return
	visual.scale = _content_scale_of(host, visual)
	visual.modulate.a = 1.0
	visual.position = Vector2.ZERO


func _ensure_overlay() -> Control:
	if _overlay != null and is_instance_valid(_overlay):
		return _overlay
	_overlay = Control.new()
	_overlay.name = "MatchupFxOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 80
	add_child(_overlay)
	return _overlay


func _lift_to_overlay(visual: Control) -> Control:
	## Clone a free-flying proxy so the layout shell can stay put.
	if visual == null or not is_instance_valid(visual):
		return null
	_ensure_overlay()
	var proxy := visual.duplicate() as Control
	if proxy == null:
		return null
	proxy.top_level = true
	proxy.z_index = 90
	proxy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proxy.size = visual.size
	proxy.global_position = visual.get_global_rect().position
	_overlay.add_child(proxy)
	## Hide original visual without freeing the layout shell.
	visual.modulate.a = 0.0
	return proxy


func _token_fly_step(t: float, token: Variant) -> void:
	token = _as_live_control(token)
	if token == null:
		return
	var start: Vector2 = token.get_meta("fly_start", token.global_position)
	var ctrl: Vector2 = token.get_meta("fly_ctrl", start)
	var end: Vector2 = token.get_meta("fly_end", start)
	var u: float = SmoothMotion.ease_t(t)
	var a: Vector2 = start.lerp(ctrl, u)
	var b: Vector2 = ctrl.lerp(end, u)
	token.global_position = a.lerp(b, u)
	token.scale = Vector2.ONE * lerpf(1.15, 0.75, u)


func _spawn_point_token(from: Control) -> Control:
	_ensure_overlay()
	var token := Control.new()
	token.name = "PointToken"
	token.custom_minimum_size = Vector2(56, 56)
	token.size = Vector2(56, 56)
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.z_index = 95
	token.top_level = true
	token.pivot_offset = token.size * 0.5

	var tex := _tex_optional("point_token", TOKEN_FALLBACK)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		token.add_child(tr)
	var lab := Label.new()
	lab.text = "+1"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab.add_theme_font_size_override("font_size", 28)
	if ResourceLoader.exists(TITLE_FONT):
		lab.add_theme_font_override("font", load(TITLE_FONT) as Font)
	lab.add_theme_color_override("font_color", GOLD)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 5)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.add_child(lab)

	_overlay.add_child(token)
	var origin := _center_global(from) if from != null and is_instance_valid(from) else Vector2(640, 360)
	token.global_position = origin - token.size * 0.5
	token.scale = Vector2.ONE * 1.2
	return token


func _pulse_counter(counter: Control) -> void:
	if counter == null or not is_instance_valid(counter):
		return
	if JuiceUi.reduce_motion_enabled(self):
		return
	_ensure_pivot(counter)
	var tw := JuiceUi.punch_scale(self, counter, 1.18, 0.06, 0.10, 1.0)
	if tw != null:
		## Fire-and-forget; resolve already awaited the fly.
		pass


func _center_global(c: Control) -> Vector2:
	if c == null or not is_instance_valid(c):
		return Vector2.ZERO
	var r := c.get_global_rect()
	if r.size == Vector2.ZERO:
		return c.global_position
	return r.position + r.size * 0.5


func _resolve_instant(winner: Control, loser: Control, counter: Control, close: bool = false) -> void:
	if winner != null and is_instance_valid(winner):
		var wv := _visual_of(winner)
		if wv:
			wv.scale = _content_scale_of(winner, wv)
	if loser != null and is_instance_valid(loser):
		loser.modulate.a = 0.0
		loser.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if counter != null and is_instance_valid(counter) and "text" in counter:
		counter.text = "~" if close else "+1"
	sfx("tick")
	_pulse_counter(counter)


func _spawn_spark(center: Vector2, i: int) -> void:
	_ensure_overlay()
	var spark := ColorRect.new()
	spark.size = Vector2(8, 8)
	spark.color = GOLD if i % 2 == 0 else CREAM
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spark.z_index = 41
	spark.top_level = true
	_overlay.add_child(spark)
	var ang: float = TAU * float(i) / 8.0 + _rng.randf() * 0.2
	var start: Vector2 = center
	var end: Vector2 = center + Vector2.from_angle(ang) * (80.0 + _rng.randf() * 60.0)
	spark.global_position = start
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		spark.queue_free()
		return
	tw.set_parallel(true)
	tw.tween_property(spark, "global_position", end, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spark, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(spark.queue_free)


func _wait_s(sec: float) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	if sec <= 0.0:
		await tree.process_frame
		return
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		await tree.process_frame
		return
	tw.tween_interval(sec)
	await AwaitUtil.bound_tween(self, tw, maxi(30, int(sec * 60.0) + 30))
