extends PanelContainer
## Punchy inspect plate. Item equations and monster copy share this language.
## Hover inspects show keyword capsules after a short delay, hugging this plate's top-right.
## Inspect v2: monster fly tips match the right-side facing callout (dark, minimal).

const COPY := preload("res://scripts/player_copy.gd")
const KEYWORD_STACK := preload("res://scripts/keyword_stack.gd")
const PLAYTEST_FLAG := preload("res://scripts/playtest_flag.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")

## Feel pass B (#559) parchment card — Inspect v2 must measure smaller than this.
const FEEL_PASS_B_MONSTER_W := 296.0
const FEEL_PASS_B_MONSTER_TYPICAL_H := 200.0
## Inspect v2 content max width (padding sits outside via StyleBox margins).
const MONSTER_CARD_MAX_W := 280.0
const MONSTER_CARD_MIN_W := 160.0
const MONSTER_PAD := 11.0
## Wave 2 Priority 1 Option B item callout (solid rarity ribbon plaque).
## Nathan: ~half size, fully inside the callout box (no border protrusion).
const ITEM_CALLOUT_W := 300.0
const ITEM_NAME_FS := 26
const ITEM_HELPER_FS := 15
const ITEM_BODY_FS := 15
const ITEM_RIBBON_W := 48.0
const ITEM_RIBBON_H := 14.0
const ITEM_RIBBON_FS := 9
const ITEM_RIBBON_INSET := 8.0
## ThemeDB.fallback_font remains a safe fallback when GameFonts TTFs are missing.

## Pre-Feel-pass-B tall monster plate (centered column + flavor). Still a size floor.
const LEGACY_MONSTER_MIN_W := 280.0
const LEGACY_MONSTER_TYPICAL_H := 320.0

signal edit_pressed(kind: String, card_id: String)

var _skinned: bool = false
var _skin_tex: Texture2D
var _on_dark: bool = false
var _compact_monster: bool = false
var edit_kind: String = ""
var edit_id: String = ""
## Last inspect payload. Logic QA reads this; the player never sees it.
var last_shown: Dictionary = {}
## Face plaque accepts right-click. Fly tips stay click-through so hover does not trap the mouse.
var accept_clicks: bool = false
## Autoshow parchment stack (replaces single-card hover/pin on plates).
## Facing / hypno plaques leave this false so callout keywords do not pop on their own.
var keyword_tips_enabled: bool = true
## Seconds the player must stay on this inspect before capsules appear. 0 = instant (tests).
var keyword_tips_delay: float = 0.8
var _kw_stack: Control
## Alias of `_kw_stack` so main.gd notify paths that still read `_kw_tip` keep working.
var _kw_tip: Control
var _pin_always: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(252, 0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gui_input.connect(_on_gui)
	if not _skinned:
		_plain_skin()
	_kw_stack = KEYWORD_STACK.new()
	add_child(_kw_stack)
	_kw_stack.setup()
	_kw_tip = _kw_stack


func apply_skin(tex: Texture2D) -> void:
	_skinned = true
	_skin_tex = tex
	if tex == null:
		_plain_skin()
		return
	if _on_dark:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 14
	sb.texture_margin_right = 14
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 14
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)


func _plain_skin() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f5")
	sb.border_color = Color("e8c36a")
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	add_theme_stylebox_override("panel", sb)


## Same drawing as the wheel seat, at 1×, 2×, 3×, or 4× so pixels stay even.
## The 56×62 row stays put when the sprite fits. A taller sprite may grow that row.
func _crisp_monster_portrait(portrait: Texture2D) -> Control:
	var tw: int = maxi(1, portrait.get_width())
	var th: int = maxi(1, portrait.get_height())
	var box := Vector2i(56, 62)
	var scale := 1
	for step in [4, 3, 2, 1]:
		if tw * step <= box.x and th * step <= box.y:
			scale = step
			break
	var disp := Vector2(tw * scale, th * scale)
	var slot := CenterContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.custom_minimum_size = Vector2(maxf(float(box.x), disp.x), maxf(float(box.y), disp.y))
	var pic := TextureRect.new()
	pic.texture = portrait
	pic.texture_filter = TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = disp
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(pic)
	return slot


func show_placeholder() -> void:
	if OS.has_feature("editor"):
		show_text(COPY.text("inspect.title", "Inspect"), COPY.text("inspect.placeholder", "Hover a monster on the ring, or loot in your hand. Right-click to edit."))
	elif PLAYTEST_FLAG.on():
		show_text(COPY.text("inspect.title", "Inspect"), COPY.text("playtest.right_click_hint", "Right-click any item or monster to leave a comment."))
	else:
		show_text(COPY.text("inspect.title", "Inspect"), COPY.text("inspect.idle", "Hover a monster on the ring, or loot in your hand."))


func show_text(title: String, body: String, extra: String = "") -> void:
	show_rule(title, extra, "", body)


## Rest Area Will tip: swap/append the warn line on the plate already showing without
## rebuilding title/body. No-op when nothing is open.
func set_extra_line(line: String) -> void:
	var tip: String = str(line).strip_edges()
	if tip == "" or last_shown.is_empty() or not visible:
		return
	var warn: String = tip
	var prior: String = str(last_shown.get("warn", "")).strip_edges()
	if prior != "" and prior.find(tip) < 0:
		warn = prior + "\n" + tip
	show_rule(
		str(last_shown.get("title", "")),
		str(last_shown.get("value", "")),
		str(last_shown.get("equation", "")),
		str(last_shown.get("body", "")),
		warn,
		null,
		str(last_shown.get("kind", "")),
		str(last_shown.get("id", "")),
		{"call_chip": str(last_shown.get("call_chip", ""))}
	)


func show_rule(
	title: String,
	value_line: String,
	equation: String,
	body: String,
	warn: String = "",
	portrait: Texture2D = null,
	p_kind: String = "",
	p_id: String = "",
	look: Dictionary = {},
	journal: Dictionary = {}
) -> void:
	edit_kind = p_kind
	edit_id = p_id
	title = COPY.apply_names(title)
	value_line = COPY.apply_names(value_line)
	equation = COPY.apply_names(equation)
	body = COPY.apply_names(body)
	warn = COPY.apply_names(warn)
	# Shift puts the explainer on the item card. Hover shows the ability sentence only.
	if p_kind == "item":
		equation = ""
	last_shown = {
		"title": title,
		"value": value_line,
		"equation": equation,
		"call_chip": str(look.get("call_chip", "")),
		"body": body,
		"warn": warn,
		"kind": p_kind,
		"id": p_id,
	}
	_wipe()
	mouse_filter = Control.MOUSE_FILTER_STOP if accept_clicks and p_id != "" else Control.MOUSE_FILTER_IGNORE
	## Rest Area defeated-boss wall mounts: full dark-oak callout (sprite + rank + HP/ATK).
	if p_kind == "monster" and bool(look.get("rest_mount", false)):
		_compact_monster = true
		_fill_rest_mount_monster(title, body, portrait, look)
		visible = true
		_release_plate_for_keywords()
		_autoshow_keywords(look)
		return
	## Inspect v2: dark minimal monster fly tip (not the fight stage card).
	if p_kind == "monster" and not bool(look.get("stage_card", false)):
		_compact_monster = true
		_fill_compact_monster(title, body, warn, portrait, look)
		visible = true
		_release_plate_for_keywords()
		_autoshow_keywords(look)
		return
	_compact_monster = false
	_apply_look(look)
	## Wave 2 Priority 1 Option B — solid ribbon plaque item callout.
	if p_kind == "item":
		_fill_item_option_b(title, value_line, body, warn, look, journal)
		visible = true
		_release_plate_for_keywords()
		_autoshow_keywords(look)
		return
	var ink: Color = Color("f0e6d8") if _on_dark else Color("1c120c")
	var ink_out: Color = Color("1c120c") if _on_dark else Color("f3e6d0")
	var body_col: Color = Color("e8dcc8") if _on_dark else Color("2a1c14")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(col)
	if bool(look.get("stage_card", false)):
		_fill_stage_card(col, title, body, look)
		visible = true
		custom_minimum_size = Vector2(340, 0)
		reset_size()
		size.x = 340
		_release_plate_for_keywords()
		_autoshow_keywords(look)
		return
	var drop: float = float(look.get("title_drop", 0.0))
	if drop > 1.0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, drop)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(gap)
	if portrait != null:
		var pic := TextureRect.new()
		pic.texture = portrait
		pic.custom_minimum_size = Vector2(56, 62)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pic)
	var t: FitLabelBox = FitLabelBox.make()
	t.show_frame = false
	t.padding = 0
	t.max_font_size = 22
	t.min_font_size = 16
	t.set_plain(title)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.font_color = ink
	t.set_outline(ink_out, 3 if _on_dark else 2)
	t.custom_minimum_size = Vector2(216, 28)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	if value_line != "":
		var e := RichTextLabel.new()
		e.bbcode_enabled = true
		e.meta_underlined = false
		e.fit_content = true
		e.scroll_active = false
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		e.add_theme_font_size_override("normal_font_size", 22)
		e.add_theme_font_size_override("bold_font_size", 24)
		e.add_theme_color_override("default_color", ink)
		GAME_FONTS.dress_rtl(e, 22)
		e.text = value_line
		e.custom_minimum_size = Vector2(216, 0)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(e)
		col.add_child(e)
	var call_chip: String = str(look.get("call_chip", "")).strip_edges()
	if call_chip != "":
		var call_col := Color("e8c36a")
		var raw_col: Variant = look.get("call_color", call_col)
		if raw_col is Color:
			call_col = raw_col
		var medal: Texture2D = null
		var raw_medal: Variant = look.get("medal", null)
		if raw_medal is Texture2D:
			medal = raw_medal
		col.add_child(_call_chip(call_chip, call_col, medal))
	if equation != "":
		var eq := RichTextLabel.new()
		eq.bbcode_enabled = true
		eq.meta_underlined = false
		eq.fit_content = true
		eq.scroll_active = false
		eq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eq.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		eq.add_theme_font_size_override("normal_font_size", 18)
		eq.add_theme_font_size_override("bold_font_size", 18)
		eq.add_theme_color_override("default_color", ink)
		eq.text = equation
		eq.custom_minimum_size = Vector2(216, 0)
		eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(eq)
		col.add_child(eq)
	if bool(look.get("unplayable", false)):
		col.add_child(_unplayable_chip())
	if body != "":
		var b := RichTextLabel.new()
		b.bbcode_enabled = true
		b.fit_content = true
		b.scroll_active = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.meta_underlined = false
		var body_size: int = 13 if not journal.is_empty() else 15
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("normal_font_size", body_size)
		b.add_theme_font_size_override("bold_font_size", body_size)
		b.add_theme_color_override("default_color", Color("6e5434") if not journal.is_empty() else body_col)
		b.text = body
		b.custom_minimum_size = Vector2(216, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(b)
		col.add_child(b)
	_pin_always = false
	if warn != "":
		var w := RichTextLabel.new()
		w.bbcode_enabled = true
		w.fit_content = true
		w.scroll_active = false
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.meta_underlined = false
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		w.add_theme_font_size_override("normal_font_size", 15)
		w.add_theme_font_size_override("bold_font_size", 15)
		var flee_def: bool = warn.strip_edges().to_lower().begins_with("flee")
		if flee_def:
			w.add_theme_color_override("default_color", Color("e8c36a"))
		else:
			w.add_theme_color_override("default_color", Color("f0a0a0") if _on_dark else Color("8b1e1e"))
		w.text = UxStyle.paint(warn)
		w.custom_minimum_size = Vector2(216, 0)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(w)
		col.add_child(w)
	## What using this item sets off, one plain line each. The verdict line is red.
	var conseq: Array = look.get("consequences", [])
	last_shown["consequences"] = conseq
	if not conseq.is_empty():
		var c_rule := ColorRect.new()
		c_rule.custom_minimum_size = Vector2(216, 1)
		c_rule.color = Color("a8946c")
		c_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(c_rule)
		for c_row in conseq:
			var c_red: bool = bool((c_row as Dictionary).get("red", false))
			var cl := Label.new()
			cl.text = str((c_row as Dictionary).get("text", ""))
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.add_theme_font_size_override("font_size", 15 if c_red else 14)
			if c_red:
				cl.add_theme_color_override("font_color", Color("ff6b6b") if _on_dark else Color("b01818"))
			else:
				cl.add_theme_color_override("font_color", body_col)
			cl.custom_minimum_size = Vector2(216, 0)
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(cl)
	var hint: String = str(look.get("hint", ""))
	if hint != "":
		var h := RichTextLabel.new()
		h.bbcode_enabled = true
		h.fit_content = true
		h.scroll_active = false
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_theme_font_size_override("normal_font_size", 12)
		h.add_theme_font_size_override("italics_font_size", 12)
		h.add_theme_color_override("default_color", Color("8a8278"))
		h.text = "[i]%s[/i]" % hint
		h.custom_minimum_size = Vector2(216, 0)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(h)
	var journal_body: String = COPY.apply_names(str(journal.get("body", "")).strip_edges())
	if journal_body != "":
		var rule := ColorRect.new()
		rule.custom_minimum_size = Vector2(216, 1)
		rule.color = Color("a8946c")
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(rule)
		var jh := Label.new()
		jh.text = COPY.text("cabin.tip.journal", "")
		jh.add_theme_font_size_override("font_size", 12)
		jh.add_theme_color_override("font_color", Color("6e5434"))
		jh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(jh)
		var jb := Label.new()
		jb.text = journal_body
		jb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jb.add_theme_font_size_override("font_size", 15)
		jb.add_theme_color_override("font_color", ink)
		jb.custom_minimum_size = Vector2(216, 0)
		jb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(jb)
		for fn in journal.get("footnotes", []):
			var fl := Label.new()
			fl.text = COPY.apply_names(str(fn))
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl.add_theme_font_size_override("font_size", 12)
			fl.add_theme_color_override("font_color", Color("7a6a48"))
			fl.custom_minimum_size = Vector2(216, 0)
			fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(fl)
	if bool(journal.get("is_new", false)):
		var nw := Label.new()
		nw.text = COPY.text("cabin.tip.new", "")
		nw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nw.add_theme_font_size_override("font_size", 14)
		nw.add_theme_color_override("font_color", Color("c45c5c"))
		nw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nw)
	if p_id == "kiss_of_death":
		_append_kiss_lifelink(col)
	visible = true
	reset_size()
	_release_plate_for_keywords()
	_autoshow_keywords(look)


func _autoshow_keywords(look: Dictionary = {}) -> void:
	## Hover inspect: after keyword_tips_delay, stack every player-shown keyword beside the plate.
	if _kw_stack == null or not _kw_stack.has_method("show_ids"):
		return
	if not keyword_tips_enabled:
		_kw_stack.hide_stack()
		return
	var ids: Array = _collect_plate_kw_ids()
	if bool(look.get("unplayable", false)) and not ids.has("unplayable"):
		ids.append("unplayable")
	## Call name on the pill is a Label, not a kw: url. If that name is a keyword
	## (Gargoyle "Petrify"), still stack its tooltip.
	var call_chip: String = str(look.get("call_chip", "")).strip_edges()
	if call_chip != "":
		var call_id: String = UxStyle.def_id_of(call_chip)
		if call_id != "" and KeywordDefs.player_shows(call_id) and not ids.has(call_id):
			ids.append(call_id)
	var src: String = edit_kind if edit_kind != "" else "item"
	if ids.is_empty():
		_kw_stack.hide_stack()
		return
	_kw_stack.show_ids(ids, self, src, keyword_tips_delay)


## Wave 3: the card (or wheel seat) this plate explains. Its keyword cards never cover it.
func set_own_card(thing: Variant) -> void:
	if _kw_stack != null and _kw_stack.has_method("set_own"):
		_kw_stack.set_own([] if thing == null else [thing])


func _collect_plate_kw_ids() -> Array:
	var ids: Array = []
	var seen: Dictionary = {}
	_collect_kw_from_node(self, ids, seen)
	return ids


func _collect_kw_from_node(n: Node, ids: Array, seen: Dictionary) -> void:
	if n == _kw_stack:
		return
	if n is RichTextLabel:
		for kid in UxStyle.collect_kw_ids(str((n as RichTextLabel).text)):
			if not seen.has(kid):
				seen[kid] = true
				ids.append(kid)
	for c in n.get_children():
		_collect_kw_from_node(c, ids, seen)


func _release_plate_for_keywords() -> void:
	## PASS lets chip word-hover highlight the matching stack card; click falls through.
	if accept_clicks:
		return
	if _subtree_has_kw_url(self):
		mouse_filter = Control.MOUSE_FILTER_PASS


func _subtree_has_kw_url(n: Node) -> bool:
	if n is RichTextLabel and str((n as RichTextLabel).text).find("[url=kw:") >= 0:
		return true
	for c in n.get_children():
		if c == _kw_stack:
			continue
		if _subtree_has_kw_url(c):
			return true
	return false


## Same heart and sword the wheel draws, with the number on the icon. Centered as a pair.
func _wheel_stat_row(hp: String, atk: String, style: int) -> Control:
	var slot := CenterContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heart := WheelStatBadge.new()
	heart.is_heart = true
	heart.num_text = hp
	heart.style = style
	var sword := WheelStatBadge.new()
	sword.is_heart = false
	sword.num_text = atk
	sword.style = style
	row.add_child(heart)
	row.add_child(sword)
	slot.add_child(row)
	return slot


func _call_chip(text: String, col: Color, medal: Texture2D) -> Control:
	var slot := CenterContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chip := Control.new()
	chip.name = "CallChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var font: Font = ThemeDB.fallback_font
	var fs := 16
	var medal_span := 50.0
	var right_pad := 16.0
	var max_w := 216.0
	var text_limit := max_w - medal_span - right_pad
	if font != null:
		while fs > 11 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > text_limit:
			fs -= 1
	var text_w := text_limit
	if font != null:
		text_w = minf(text_limit, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	chip.custom_minimum_size = Vector2(medal_span + text_w + right_pad, 48.0)
	chip.set_meta("call_text", text)
	chip.set_meta("call_color", col)
	chip.set_meta("call_fs", fs)
	chip.set_meta("medal", medal)
	chip.draw.connect(_paint_call_chip.bind(chip))
	slot.add_child(chip)
	return slot


func _paint_call_chip(chip: Control) -> void:
	var rect := Rect2(Vector2.ZERO, chip.size)
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return
	_paint_pill(chip, rect, Color(0.08, 0.06, 0.05, 0.94), Color("e8c36a"))
	var medal_px := 28.0
	var center := Vector2(26.0, rect.size.y * 0.5)
	var ring: float = medal_px * 0.62
	chip.draw_circle(center, ring + 1.5, Color("1a120e"))
	chip.draw_arc(center, ring + 1.5, 0.0, TAU, 28, Color("c4a574"), 3.0, true)
	var medal: Variant = chip.get_meta("medal") if chip.has_meta("medal") else null
	if medal is Texture2D:
		var mdest := Rect2(center - Vector2(medal_px, medal_px) * 0.5, Vector2(medal_px, medal_px))
		chip.draw_texture_rect(medal, mdest, false)
	var text: String = str(chip.get_meta("call_text", ""))
	var col: Color = chip.get_meta("call_color", Color("e8c36a"))
	var fs: int = int(chip.get_meta("call_fs", 16))
	var font: Font = chip.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null or text == "":
		return
	var baseline: float = (rect.size.y - font.get_height(fs)) * 0.5 + font.get_ascent(fs)
	var origin := Vector2(50.0, baseline)
	var ink := Color("100e0c")
	for ox in range(-2, 3):
		for oy in range(-2, 3):
			if ox == 0 and oy == 0:
				continue
			chip.draw_string(font, origin + Vector2(ox, oy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	chip.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _paint_pill(chip: Control, rect: Rect2, fill: Color, edge: Color) -> void:
	var rr: float = rect.size.y * 0.5
	var y: float = rect.position.y + rr
	var x0: float = rect.position.x + rr
	var x1: float = rect.position.x + rect.size.x - rr
	if x1 < x0:
		var c := Vector2(rect.get_center().x, y)
		chip.draw_circle(c, rr, fill)
		chip.draw_arc(c, rr, 0.0, TAU, 24, edge, 1.6, true)
		return
	chip.draw_circle(Vector2(x0, y), rr, fill)
	chip.draw_circle(Vector2(x1, y), rr, fill)
	chip.draw_rect(Rect2(x0, rect.position.y, x1 - x0, rect.size.y), fill, true)
	chip.draw_arc(Vector2(x0, y), rr, PI * 0.5, PI * 1.5, 16, edge, 1.6, true)
	chip.draw_arc(Vector2(x1, y), rr, -PI * 0.5, PI * 0.5, 16, edge, 1.6, true)
	chip.draw_line(Vector2(x0, rect.position.y), Vector2(x1, rect.position.y), edge, 1.6, true)
	chip.draw_line(Vector2(x0, rect.position.y + rect.size.y), Vector2(x1, rect.position.y + rect.size.y), edge, 1.6, true)


func _unplayable_chip() -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(216, 28)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.clip_contents = true
	box.draw.connect(func() -> void:
		var w: float = box.size.x
		var h: float = box.size.y
		if w < 2.0 or h < 2.0:
			return
		box.draw_rect(Rect2(0, 0, w, h), Color("3d3a38"))
		var ink := Color(0.22, 0.20, 0.19, 0.55)
		var x: float = -h
		while x < w + h:
			box.draw_line(Vector2(x, h), Vector2(x + h * 0.62, 0.0), ink, 1.0)
			x += 5.0
		box.draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color("6a6560"), false, 1.0)
	)
	box.resized.connect(box.queue_redraw)
	var lab := Label.new()
	lab.text = "Unplayable"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", Color("cfc8c0"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lab)
	## Unplayable is included in the autoshow stack when the plate opens — no single-card hover.
	box.mouse_entered.connect(func() -> void:
		if _kw_stack != null and _kw_stack.has_method("highlight_id"):
			_kw_stack.highlight_id("unplayable")
	)
	box.mouse_exited.connect(func() -> void:
		if _kw_stack != null and _kw_stack.has_method("clear_highlight"):
			_kw_stack.clear_highlight()
	)
	return box


func _wire_kw(rtl: RichTextLabel) -> void:
	if rtl == null:
		return
	rtl.focus_mode = Control.FOCUS_NONE
	if str(rtl.text).find("[url=") >= 0 and accept_clicks:
		rtl.mouse_filter = Control.MOUSE_FILTER_STOP
		## Word hover only highlights the matching card in the autoshow stack.
		UxStyle.wire_stack_highlight(rtl, _kw_stack)
	else:
		## Fly tips stay click-through so they cannot cover Take after a neighbor pick.
		rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if str(rtl.text).find("[url=") >= 0:
			UxStyle.wire_stack_highlight(rtl, _kw_stack)


func pin_always_def() -> void:
	## Redundant under autoshow — Always is in the stack when the plate has that chip.
	pass


## Callout-stack slot (Wave 1): the box under the monster callout has a fixed height, its
## content sits in the middle, and its text reads from the left edge.
func align_text_left() -> void:
	_align_left_in(self)


func _align_left_in(n: Node) -> void:
	if n == _kw_stack:
		return
	if n is Label:
		(n as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif n is RichTextLabel:
		(n as RichTextLabel).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif n is BoxContainer and n != self:
		if n is HBoxContainer:
			(n as BoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	for c in n.get_children():
		_align_left_in(c)


func hide_plate() -> void:
	visible = false
	edit_kind = ""
	edit_id = ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_always = false
	_compact_monster = false
	if _kw_stack != null and _kw_stack.has_method("hide_stack"):
		_kw_stack.hide_stack()
	_apply_look({})


## Inspect v2 — dark minimal monster fly tip (facing-callout StyleBox + colors).
## Only: name, ability pill (icon + call name), ability sentence with keyword colors.
## No portrait, rank word, HP/attack pips, flavor, or warn line (seat already has stats).
func _fill_compact_monster(title: String, body: String, _warn: String, _portrait: Texture2D, look: Dictionary) -> void:
	## Reuse the facing callout's dark plum StyleBox via the same look keys (fill/metal/scary).
	_apply_look(look)
	var panel_sb: StyleBox = get_theme_stylebox("panel")
	if panel_sb is StyleBoxFlat:
		var flat: StyleBoxFlat = (panel_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		flat.content_margin_left = MONSTER_PAD
		flat.content_margin_right = MONSTER_PAD
		flat.content_margin_top = MONSTER_PAD
		flat.content_margin_bottom = MONSTER_PAD
		## Hover plate: thin light border (facing callout metal), no big scary shadow.
		flat.shadow_size = 4
		flat.shadow_color = Color(0.05, 0.02, 0.06, 0.45)
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(8)
		add_theme_stylebox_override("panel", flat)
	custom_minimum_size = Vector2(MONSTER_CARD_MIN_W, 0)
	var ink := Color("f0e6d8")
	var ink_out := Color("1c120c")
	var body_col := Color("e8dcc8")
	var font: Font = ThemeDB.fallback_font
	var call_chip: String = str(look.get("call_chip", "")).strip_edges()
	var call_col := Color("e8c36a")
	var raw_col: Variant = look.get("call_color", call_col)
	if raw_col is Color:
		call_col = raw_col
	var medal: Texture2D = null
	var raw_medal: Variant = look.get("medal", null)
	if raw_medal is Texture2D:
		medal = raw_medal
	var name_lab := Label.new()
	name_lab.name = "InspectName"
	name_lab.text = title
	## Monster name = key title → Crimson Pro Bold serif.
	GAME_FONTS.dress_card_title(name_lab, 18)
	name_lab.add_theme_color_override("font_color", ink)
	name_lab.add_theme_color_override("font_outline_color", ink_out)
	name_lab.add_theme_constant_override("outline_size", 3)
	font = GAME_FONTS.card_title()
	name_lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var title_w: float = 80.0
	if font != null and title != "":
		title_w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var pill: Control = null
	var pill_w: float = 0.0
	if call_chip != "":
		pill = _inspect_v2_ability(call_chip, call_col, medal)
		pill_w = pill.get_combined_minimum_size().x
		if pill_w < 8.0:
			pill_w = pill.custom_minimum_size.x
	var inner_max: float = MONSTER_CARD_MAX_W - MONSTER_PAD * 2.0
	var row_gap := 8.0
	var fit_row: bool = call_chip == "" or (title_w + row_gap + pill_w) <= inner_max
	var col := VBoxContainer.new()
	col.name = "InspectV2Col"
	col.add_theme_constant_override("separation", 6 if fit_row else 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(col)
	if fit_row:
		var head := HBoxContainer.new()
		head.name = "InspectHead"
		head.add_theme_constant_override("separation", int(row_gap))
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(head)
		name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_lab)
		if pill != null:
			pill.size_flags_horizontal = Control.SIZE_SHRINK_END
			head.add_child(pill)
	else:
		name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(name_lab)
		if pill != null:
			pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			col.add_child(pill)
	if body != "":
		var b := RichTextLabel.new()
		b.name = "InspectBody"
		b.bbcode_enabled = true
		b.fit_content = true
		b.scroll_active = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.meta_underlined = false
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("normal_font_size", 15)
		b.add_theme_font_size_override("bold_font_size", 15)
		b.add_theme_color_override("default_color", body_col)
		if font:
			b.add_theme_font_override("normal_font", font)
			b.add_theme_font_override("bold_font", font)
		b.text = body
		b.custom_minimum_size = Vector2(inner_max, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(b)
		col.add_child(b)
	## No rank / portrait / HP-ATK / flavor / warn on Inspect v2.
	_pin_always = false
	reset_size()
	var want_w: float = get_combined_minimum_size().x
	want_w = clampf(want_w, MONSTER_CARD_MIN_W, MONSTER_CARD_MAX_W)
	custom_minimum_size = Vector2(want_w, 0)
	size.x = want_w
	reset_size()


## Batch 5 Option A — Rest Area defeated-boss mount hover.
## Dark-oak + brass chrome: boss sprite, Crimson Pro Bold title, Boss/Elite/Minion rank
## badge, HP/ATK, Option B ability chip, ability text. Never shows the word "Tier".
func _fill_rest_mount_monster(title: String, body: String, portrait: Texture2D, look: Dictionary) -> void:
	## Force dark-oak fill + brass metal when the look did not already set metal.
	var oak_look: Dictionary = look.duplicate(true)
	if not (oak_look.get("metal", Color(0, 0, 0, 0)) is Color) or (oak_look.get("metal") as Color).a < 0.08:
		oak_look["fill"] = Color("2a1a10")
		oak_look["metal"] = Color("c9a45c")
		oak_look["tier"] = int(oak_look.get("tier", 3))
		oak_look["scary"] = true
	elif not oak_look.has("fill"):
		oak_look["fill"] = Color("2a1a10")
	_apply_look(oak_look)
	var panel_sb: StyleBox = get_theme_stylebox("panel")
	if panel_sb is StyleBoxFlat:
		var flat: StyleBoxFlat = (panel_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		flat.content_margin_left = 12
		flat.content_margin_right = 12
		flat.content_margin_top = 10
		flat.content_margin_bottom = 10
		flat.shadow_size = 6
		flat.shadow_color = Color(0.05, 0.02, 0.01, 0.5)
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(8)
		add_theme_stylebox_override("panel", flat)
	## Wide enough for the longest Boss name beside its picture, HP and Attack.
	const REST_W := 348.0
	custom_minimum_size = Vector2(220, 0)
	var ink := Color("f0e6d8")
	var ink_out := Color("1c120c")
	var body_col := Color("e8dcc8")
	var col := VBoxContainer.new()
	col.name = "RestMountCol"
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(col)

	## Top row: portrait | title + rank | HP/ATK.
	var head := HBoxContainer.new()
	head.name = "RestMountHead"
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(head)

	if portrait != null:
		## The picture keeps its own width: the spare room belongs to the name.
		var pic: Control = _crisp_monster_portrait(portrait)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		head.add_child(pic)

	var mid := VBoxContainer.new()
	mid.name = "RestMountMid"
	mid.add_theme_constant_override("separation", 2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(mid)

	var name_lab := Label.new()
	name_lab.name = "InspectName"
	name_lab.text = title
	GAME_FONTS.dress_card_title(name_lab, 20)
	name_lab.add_theme_color_override("font_color", ink)
	name_lab.add_theme_color_override("font_outline_color", ink_out)
	name_lab.add_theme_constant_override("outline_size", 3)
	name_lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## The whole name, never "Drago": the label asks for the width its words need.
	var name_font: Font = GAME_FONTS.card_title()
	if name_font != null and title != "":
		name_lab.custom_minimum_size.x = minf(176.0, ceilf(name_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 8.0)
	mid.add_child(name_lab)

	var rank_s: String = str(look.get("rank", "")).strip_edges()
	if rank_s != "":
		var badge := PanelContainer.new()
		badge.name = "RankBadge"
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("1a120c")
		bsb.border_color = Color("c9a45c")
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(4)
		bsb.content_margin_left = 8
		bsb.content_margin_right = 8
		bsb.content_margin_top = 2
		bsb.content_margin_bottom = 2
		badge.add_theme_stylebox_override("panel", bsb)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rk := Label.new()
		rk.name = "RankLabel"
		rk.text = rank_s ## Boss / Elite / Minion — never "Tier".
		GAME_FONTS.dress_body(rk, 12, true)
		rk.add_theme_color_override("font_color", Color("e8c36a"))
		rk.add_theme_color_override("font_outline_color", ink_out)
		rk.add_theme_constant_override("outline_size", 2)
		rk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(rk)
		mid.add_child(badge)

	var hp_s: String = str(look.get("hp_n", "")).strip_edges()
	var atk_s: String = str(look.get("atk_n", "")).strip_edges()
	if hp_s != "" or atk_s != "":
		## Heart + sword pip badges (same language as the wheel). Never paint "ATK".
		var style: int = int(look.get("stat_style", 0))
		var stats: Control = _wheel_stat_row(hp_s if hp_s != "" else "?", atk_s if atk_s != "" else "?", style)
		stats.name = "RestMountStats"
		stats.size_flags_horizontal = Control.SIZE_SHRINK_END
		head.add_child(stats)

	## Option B ability chip (call name + medal), then ability body.
	var call_chip: String = str(look.get("call_chip", "")).strip_edges()
	if call_chip != "":
		var call_col := Color("e8c36a")
		var raw_col: Variant = look.get("call_color", call_col)
		if raw_col is Color:
			call_col = raw_col
		var medal: Texture2D = null
		var raw_medal: Variant = look.get("medal", null)
		if raw_medal is Texture2D:
			medal = raw_medal
		var pill: Control = _inspect_v2_ability(call_chip, call_col, medal)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(pill)

	if body != "":
		var b := RichTextLabel.new()
		b.name = "InspectBody"
		b.bbcode_enabled = true
		b.fit_content = true
		b.scroll_active = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.meta_underlined = false
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		GAME_FONTS.dress_rtl(b, 14)
		b.add_theme_color_override("default_color", body_col)
		b.text = body
		b.custom_minimum_size = Vector2(REST_W - 24.0, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(b)
		col.add_child(b)

	_pin_always = false
	reset_size()
	var want_w: float = get_combined_minimum_size().x
	want_w = clampf(want_w, 220.0, REST_W)
	custom_minimum_size = Vector2(want_w, 0)
	size.x = want_w
	reset_size()


## Compact ability pill matching the facing callout (_stage_ability), scaled for the hover plate.
func _inspect_v2_ability(text: String, col: Color, medal: Texture2D) -> Control:
	var row := HBoxContainer.new()
	row.name = "InspectAbility"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	var pic := TextureRect.new()
	pic.name = "AbilityIcon"
	pic.custom_minimum_size = Vector2(28, 28)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.texture = medal
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var font: Font = ThemeDB.fallback_font
	var fs := 15
	var text_w := 80.0
	if font != null:
		text_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while fs > 12 and text_w > 140.0:
			fs -= 1
			text_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var chip := Control.new()
	chip.name = "AbilityCapsule"
	chip.custom_minimum_size = Vector2(text_w + 20.0, 28.0)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("call_text", text)
	chip.set_meta("call_color", col)
	chip.set_meta("call_fs", fs)
	chip.draw.connect(_paint_stage_capsule.bind(chip))
	row.add_child(chip)
	row.custom_minimum_size = Vector2(28.0 + 6.0 + text_w + 20.0, 28.0)
	return row


## Lifelink, on the Kiss inspect, in the same call pill and sentence size as a monster plate.
func _append_kiss_lifelink(col: VBoxContainer) -> void:
	var call_s := "Lifelink"
	var body_s := "When I am Defeated, set your HP to my most recent HP."
	var medal: Texture2D = null
	var ink := Color("e8a0a0")
	var main: Node = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if main != null:
		var monsters: Variant = main.get("monsters_by_id")
		if typeof(monsters) == TYPE_DICTIONARY and (monsters as Dictionary).has("wraith"):
			var card: Dictionary = (monsters as Dictionary)["wraith"]
			var live_call: String = str(card.get("call_name", "")).strip_edges()
			var live_body: String = str(card.get("ability", "")).strip_edges()
			if live_call != "":
				call_s = live_call
			if live_body != "":
				body_s = live_body
		var wheel: Variant = main.get("wheel_view")
		if wheel != null and wheel.has_method("medal_tex_for"):
			var raw_medal: Variant = wheel.call("medal_tex_for", "wraith")
			if raw_medal is Texture2D:
				medal = raw_medal
		if wheel != null and wheel.has_method("ability_color_for"):
			var raw_col: Variant = wheel.call("ability_color_for", "lifelink")
			if raw_col is Color:
				ink = raw_col
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	col.add_child(_stage_ability(call_s, ink, medal))
	var shown: String = body_s
	if main != null and main.has_method("_paint_explainer"):
		shown = str(main.call("_paint_explainer", body_s, "#E07A7A", false))
	var b := RichTextLabel.new()
	b.bbcode_enabled = true
	b.fit_content = true
	b.scroll_active = false
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("normal_font_size", 22)
	b.add_theme_font_size_override("bold_font_size", 22)
	b.add_theme_color_override("default_color", Color("e8dcc8") if _on_dark else Color("2a1c14"))
	b.text = shown
	b.custom_minimum_size = Vector2(308, 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wire_kw(b)
	col.add_child(b)
	custom_minimum_size = Vector2(340, 0)


func _on_gui(event: InputEvent) -> void:
	if not accept_clicks or edit_id == "":
		return
	if not OS.has_feature("editor") and not PLAYTEST_FLAG.on():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		edit_pressed.emit(edit_kind, edit_id)
		accept_event()


## Wave 2 Priority 1 Option B: centered serif name, compact rarity ribbon inside box, Nunito body.
func _fill_item_option_b(
	title: String,
	value_line: String,
	body: String,
	warn: String,
	look: Dictionary,
	journal: Dictionary
) -> void:
	var metal: Color = look.get("metal", RANK_COLORS.metal(int(look.get("tier", 1))))
	if metal.a < 0.08:
		metal = RANK_COLORS.metal(int(look.get("tier", 1)))
	var tier: int = clampi(int(look.get("tier", 1)), 1, 3)
	var rank_word: String = str(look.get("rank", "")).strip_edges()
	if rank_word == "":
		rank_word = COPY.item_rank_name(tier)
	## Never show the word "Tier" — rarity is Common / Uncommon / Rare only.
	var rank_caps: String = rank_word.to_upper()
	var ink := Color("f0e6d8")
	var body_col := Color("e8dcc8")
	custom_minimum_size = Vector2(ITEM_CALLOUT_W, 0)
	## Inner padding only — ribbon sits inside these margins (no negative offsets).
	var panel_sb: StyleBox = get_theme_stylebox("panel")
	if panel_sb is StyleBoxFlat:
		var flat: StyleBoxFlat = (panel_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		flat.content_margin_top = 14
		flat.content_margin_right = 14
		flat.content_margin_left = 14
		flat.content_margin_bottom = 12
		add_theme_stylebox_override("panel", flat)
	## Root MUST be a Container so PanelContainer inherits the full combined
	## min height of title + helper + body. A plain Control with height 0 was
	## collapsing the plaque into a ~26px strip while text spilled outside.
	var root := VBoxContainer.new()
	root.name = "ItemOptionB"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.custom_minimum_size = Vector2(ITEM_CALLOUT_W - 28.0, 0)
	root.add_theme_constant_override("separation", 8)
	## Pack from the top — CENTER left empty air above the title when the plaque grew.
	root.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(root)
	## Title row: name expands; rarity ribbon sits top-right in-flow (no overlay).
	var title_row := HBoxContainer.new()
	title_row.name = "ItemTitleRow"
	title_row.add_theme_constant_override("separation", 4)
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_row)
	## Top-centered item name (Crimson Pro Bold serif — key title only).
	var name_lab := Label.new()
	name_lab.name = "ItemName"
	name_lab.text = title
	name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_lab.clip_text = true
	GAME_FONTS.dress_card_title(name_lab, ITEM_NAME_FS)
	name_lab.add_theme_color_override("font_color", ink)
	name_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	name_lab.add_theme_constant_override("outline_size", 3)
	name_lab.custom_minimum_size = Vector2(0, 30)
	name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(name_lab)
	## Compact metallic rarity ribbon — top-right INSIDE the callout box.
	var ribbon := _rarity_ribbon(rank_caps, metal)
	ribbon.name = "RarityRibbon"
	title_row.add_child(ribbon)
	var col := root
	## Helper strip: dark inset pill outlined in rarity metal (live value_line copy).
	if value_line.strip_edges() != "":
		col.add_child(_item_helper_pill(value_line, metal, ink))
	## Smaller centered explanation (Nunito).
	var explainer: String = body.strip_edges()
	if explainer != "":
		var b := RichTextLabel.new()
		b.name = "ItemBody"
		b.bbcode_enabled = true
		b.fit_content = true
		b.scroll_active = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.meta_underlined = false
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_color_override("default_color", body_col)
		GAME_FONTS.dress_rtl(b, ITEM_BODY_FS)
		b.text = UxStyle.bold_item_names(UxStyle.paint(explainer))
		b.custom_minimum_size = Vector2(ITEM_CALLOUT_W - 48.0, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(b)
		col.add_child(b)
	if bool(look.get("unplayable", false)):
		col.add_child(_unplayable_chip())
	if warn.strip_edges() != "":
		var w := RichTextLabel.new()
		w.bbcode_enabled = true
		w.fit_content = true
		w.scroll_active = false
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.meta_underlined = false
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		GAME_FONTS.dress_rtl(w, ITEM_BODY_FS)
		w.add_theme_color_override("default_color", Color("f0a0a0"))
		w.text = UxStyle.paint(warn)
		w.custom_minimum_size = Vector2(ITEM_CALLOUT_W - 48.0, 0)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wire_kw(w)
		col.add_child(w)
	var conseq: Array = look.get("consequences", [])
	last_shown["consequences"] = conseq
	if not conseq.is_empty():
		for c_row in conseq:
			var c_red: bool = bool((c_row as Dictionary).get("red", false))
			var cl := Label.new()
			cl.text = str((c_row as Dictionary).get("text", ""))
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cl.add_theme_font_override("font", GAME_FONTS.body())
			cl.add_theme_font_size_override("font_size", 14 if c_red else 13)
			cl.add_theme_color_override("font_color", Color("ff6b6b") if c_red else body_col)
			cl.custom_minimum_size = Vector2(ITEM_CALLOUT_W - 48.0, 0)
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(cl)
	var journal_body: String = COPY.apply_names(str(journal.get("body", "")).strip_edges())
	if journal_body != "":
		var jb := Label.new()
		jb.text = journal_body
		jb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		jb.add_theme_font_override("font", GAME_FONTS.body())
		jb.add_theme_font_size_override("font_size", 14)
		jb.add_theme_color_override("font_color", Color("c4a574"))
		jb.custom_minimum_size = Vector2(ITEM_CALLOUT_W - 48.0, 0)
		jb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(jb)
	_pin_always = false
	## PanelContainer inherits full min height from the VBoxContainer child.
	## Do not call get_combined_minimum_size() before RTL fit_content has a real
	## width — that used to report a sky-high wrap height and inflate the plaque.
	custom_minimum_size = Vector2(ITEM_CALLOUT_W, 0)
	reset_size()
	size.x = ITEM_CALLOUT_W


func _item_helper_pill(value_line: String, metal: Color, ink: Color) -> Control:
	var wrap := PanelContainer.new()
	wrap.name = "HelperPill"
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.04, 0.08, 0.92)
	sb.border_color = metal
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	wrap.add_theme_stylebox_override("panel", sb)
	var e := RichTextLabel.new()
	e.bbcode_enabled = true
	e.meta_underlined = false
	e.fit_content = true
	e.scroll_active = false
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_color_override("default_color", ink)
	GAME_FONTS.dress_rtl(e, ITEM_HELPER_FS)
	## Live helper copy only — paint keywords / item names, never rewrite wording.
	e.text = UxStyle.bold_item_names(UxStyle.paint(value_line))
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wire_kw(e)
	wrap.add_child(e)
	return wrap


func _rarity_ribbon(rank_caps: String, metal: Color) -> Control:
	var chip := Control.new()
	chip.custom_minimum_size = Vector2(ITEM_RIBBON_W, ITEM_RIBBON_H)
	chip.size = Vector2(ITEM_RIBBON_W, ITEM_RIBBON_H)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("rank_caps", rank_caps)
	chip.set_meta("metal", metal)
	chip.draw.connect(_paint_rarity_ribbon.bind(chip))
	return chip


func _paint_rarity_ribbon(chip: Control) -> void:
	var rect := Rect2(Vector2.ZERO, chip.size)
	if rect.size.x < 4.0:
		return
	var metal: Color = chip.get_meta("metal", RANK_COLORS.BOSS)
	var rank_caps: String = str(chip.get_meta("rank_caps", ""))
	## Solid metal plaque with a soft bevel.
	chip.draw_rect(rect, metal, true)
	chip.draw_rect(rect.grow(-1.0), metal.darkened(0.18), false, 1.0)
	chip.draw_line(rect.position + Vector2(2, 2), rect.position + Vector2(rect.size.x - 2, 2), metal.lightened(0.35), 1.5)
	## Static golden gleam stripe.
	var gleam := Color(1.0, 0.95, 0.7, 0.45)
	chip.draw_rect(Rect2(rect.position.x + rect.size.x * 0.15, rect.position.y + 3.0, rect.size.x * 0.22, rect.size.y - 6.0), gleam, true)
	var font: Font = GAME_FONTS.body_bold()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null or rank_caps == "":
		return
	var fs := ITEM_RIBBON_FS
	var tsz := font.get_string_size(rank_caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var origin := Vector2((rect.size.x - tsz.x) * 0.5, (rect.size.y - font.get_height(fs)) * 0.5 + font.get_ascent(fs))
	var dark := Color("1a1008")
	chip.draw_string(font, origin + Vector2(1, 1), rank_caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)
	chip.draw_string(font, origin, rank_caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)


func _apply_look(look: Dictionary) -> void:
	var metal: Color = look.get("metal", Color(0, 0, 0, 0))
	if metal.a < 0.08:
		_on_dark = false
		if _skin_tex != null:
			apply_skin(_skin_tex)
		else:
			_plain_skin()
		return
	_on_dark = true
	_skinned = true
	var fill: Color = look.get("fill", Color("5c2626"))
	var tier: int = int(look.get("tier", 1))
	var scary: bool = bool(look.get("scary", false))
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = metal
	var bw: int = 3
	if tier == 2:
		bw = 4
	elif tier >= 3:
		bw = 5
	sb.set_border_width_all(bw)
	if scary:
		if tier >= 3:
			sb.set_corner_radius_all(2)
			sb.border_width_left = bw + 4
			sb.shadow_color = Color(0.72, 0.08, 0.06, 0.62)
			sb.shadow_size = 16
		elif tier == 2:
			sb.set_corner_radius_all(6)
			sb.border_width_left = bw + 2
			sb.shadow_color = Color(0.42, 0.12, 0.28, 0.5)
			sb.shadow_size = 10
		else:
			sb.set_corner_radius_all(10)
			sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.42)
			sb.shadow_size = 5
	else:
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.5)
		sb.shadow_size = 8 if tier >= 3 else (5 if tier == 2 else 3)
	sb.shadow_offset = Vector2.ZERO
	var stage: bool = bool(look.get("stage_card", false))
	sb.content_margin_left = 16 if stage else 18
	sb.content_margin_right = 16 if stage else 18
	# Fight plate: HP/ATK sit at the top corners. The portrait overlaps this
	# card down to just above the name (see stage_sprite_foot_inset).
	sb.content_margin_top = 8 if stage else 14
	sb.content_margin_bottom = 12 if stage else 14
	add_theme_stylebox_override("panel", sb)


func _wipe() -> void:
	for c in get_children():
		if c == _kw_stack:
			continue
		remove_child(c)
		c.queue_free()


## Local Y on this plate where the portrait's feet should sit: a few pixels
## above the name. combat_stage overlaps the card down to this line; HP/ATK
## chrome draws in front of the sprite.
func stage_sprite_foot_inset() -> float:
	# content_margin_top 8 + HP/ATK wrap 96 + vbox separation 8, minus a gap
	# so the feet clear the name. Matches _fill_stage_card / _stage_badge.
	return 8.0 + 96.0 + 8.0 - 8.0


## Fight callout: HP left / ATK right on the card, portrait overlapping to the name.
func _fill_stage_card(col: VBoxContainer, title: String, body: String, look: Dictionary) -> void:
	col.add_theme_constant_override("separation", 8)
	var slice: Dictionary = look.get("slice", {})
	if typeof(slice) != TYPE_DICTIONARY:
		slice = {}
	col.add_child(_stage_stat_row(slice))
	col.add_child(_stage_name_block(title, str(look.get("rank", ""))))
	var call_chip: String = str(look.get("call_chip", "")).strip_edges()
	if call_chip == "":
		return
	var call_col := Color("e8c36a")
	var raw_col: Variant = look.get("call_color", call_col)
	if raw_col is Color:
		call_col = raw_col
	var medal: Texture2D = null
	var raw_medal: Variant = look.get("medal", null)
	if raw_medal is Texture2D:
		medal = raw_medal
	col.add_child(_stage_ability(call_chip, call_col, medal))
	if body == "":
		return
	var b := RichTextLabel.new()
	b.bbcode_enabled = true
	b.fit_content = true
	b.scroll_active = false
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.meta_underlined = false
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("normal_font_size", 22)
	b.add_theme_font_size_override("bold_font_size", 22)
	b.add_theme_color_override("default_color", Color("e8dcc8") if _on_dark else Color("2a1c14"))
	b.text = body
	b.custom_minimum_size = Vector2(308, 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wire_kw(b)
	col.add_child(b)


## HP on the left, attack on the right — top of the plate, in front of the portrait.
func _stage_stat_row(slice: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Absolute z so these sit in front of combat_stage (z 15) while the brown
	# panel (face_box z 14) stays behind the monster.
	row.z_index = 20
	row.z_as_relative = false
	row.add_child(_stage_badge(true, slice))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.add_child(_stage_badge(false, slice))
	return row


func _stage_name_block(title: String, rank: String) -> Control:
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override("separation", 0)
	mid.z_index = 20
	mid.z_as_relative = false
	var name := Label.new()
	name.text = title
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.custom_minimum_size = Vector2(140, 34)
	## Facing callout monster name = key title → Crimson Pro Bold serif.
	GAME_FONTS.dress_card_title(name, 28)
	name.add_theme_color_override("font_color", Color("f0e6d8") if _on_dark else Color("1c120c"))
	name.add_theme_color_override("font_outline_color", Color("1c120c") if _on_dark else Color("f3e6d0"))
	name.add_theme_constant_override("outline_size", 3 if _on_dark else 2)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(name)
	if rank.strip_edges() != "":
		var rk := Label.new()
		rk.text = rank
		rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rk.add_theme_font_size_override("font_size", 14)
		rk.add_theme_color_override("font_color", Color("c4a574") if _on_dark else Color("6a5a48"))
		rk.add_theme_color_override("font_outline_color", Color("100e0c"))
		rk.add_theme_constant_override("outline_size", 3)
		rk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid.add_child(rk)
	return mid


func _stage_badge(heart: bool, slice: Dictionary) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(84, 96)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := StageWheelBadge.new()
	badge.heart = heart
	badge.slice = slice
	badge.scale = Vector2(2, 2)
	wrap.add_child(badge)
	return wrap


func _stage_ability(text: String, col: Color, medal: Texture2D) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(56, 56)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.texture = medal
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var font: Font = ThemeDB.fallback_font
	var fs := 24
	var text_w := 160.0
	if font != null:
		text_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while fs > 16 and text_w > 220.0:
			fs -= 1
			text_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var chip := Control.new()
	chip.custom_minimum_size = Vector2(text_w + 28.0, 40.0)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("call_text", text)
	chip.set_meta("call_color", col)
	chip.set_meta("call_fs", fs)
	chip.draw.connect(_paint_stage_capsule.bind(chip))
	row.add_child(chip)
	return row


func _paint_stage_capsule(chip: Control) -> void:
	var rect := Rect2(Vector2.ZERO, chip.size)
	if rect.size.x < 8.0:
		return
	_paint_pill(chip, rect, Color(0.08, 0.06, 0.05, 0.94), Color("e8c36a"))
	var text: String = str(chip.get_meta("call_text", ""))
	var col: Color = chip.get_meta("call_color", Color("e8c36a"))
	var fs: int = int(chip.get_meta("call_fs", 24))
	var font: Font = ThemeDB.fallback_font
	if font == null or text == "":
		return
	var tsz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var origin := Vector2((rect.size.x - tsz.x) * 0.5, (rect.size.y - font.get_height(fs)) * 0.5 + font.get_ascent(fs))
	var ink := Color("100e0c")
	for ox in range(-2, 3):
		for oy in range(-2, 3):
			if ox == 0 and oy == 0:
				continue
			chip.draw_string(font, origin + Vector2(ox, oy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	chip.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _fight_wheel() -> Node:
	var n: Node = self
	while n != null:
		var wheel: Variant = n.get("wheel_view")
		if wheel != null:
			return wheel
		n = n.get_parent()
	return null


## Heart or sword at the wheel's 36px stat size, number painted the same way.
class WheelStatBadge extends Control:
	var num_text: String = ""
	var is_heart: bool = true
	var style: int = 0
	var _tex: Texture2D
	var _region := Rect2()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var path := preload("res://scripts/ui/hearts.gd").FULL if is_heart else "res://assets/ui/icons/atk_burst.png"
		if not ResourceLoader.exists(path) and not is_heart:
			path = "res://assets/icons/sword.svg"
		if ResourceLoader.exists(path):
			_tex = load(path) as Texture2D
		if _tex != null:
			_region = Rect2(Vector2.ZERO, _tex.get_size())
			var img := _tex.get_image()
			if img != null:
				var used := img.get_used_rect()
				if used.size.x >= 1.0 and used.size.y >= 1.0:
					_region = used
		custom_minimum_size = Vector2(56, 68 if style == 1 else 52)

	func _draw() -> void:
		var px := 36.0
		var pos := Vector2(size.x * 0.5, 26.0 if style == 1 else size.y * 0.5)
		if style != 0:
			var plate := Rect2(pos - Vector2(px * 0.72, px * 0.62), Vector2(px * 1.44, px * 1.35))
			draw_rect(plate, Color(0.0627, 0.0549, 0.0471, 0.82), true)
			draw_rect(plate, Color("c4a574"), false, 1.5)
		if _tex != null:
			var rect := Rect2(pos - Vector2(px, px) * 0.5, Vector2(px, px))
			for k in 8:
				var o := Vector2.from_angle(float(k) * TAU / 8.0) * 2.2
				draw_texture_rect_region(_tex, Rect2(rect.position + o, rect.size), _region, Color("100e0c"))
			draw_texture_rect_region(_tex, rect, _region, Color.WHITE)
		var font: Font = ThemeDB.fallback_font
		if font == null or num_text == "":
			return
		var fs := 14 if style == 1 else 15
		var y_k := 0.08
		if style == 0:
			y_k = -0.08 if is_heart else 0.0
		var at := pos + (Vector2(0.0, px * 0.55) if style == 1 else Vector2(0.0, px * y_k))
		var tsz := font.get_string_size(num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var p := at + Vector2(-tsz.x * 0.5, fs * 0.36)
		var ink := Color("100e0c")
		for ox in [-1, 0, 1]:
			for oy in [-1, 0, 1]:
				if ox == 0 and oy == 0:
					continue
				draw_string(font, p + Vector2(ox, oy), num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		draw_string(font, p, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0e6d8"))


## Wheel HP / ATK badge, drawn with the wheel's own painters, shown at 2×.
class StageWheelBadge extends Control:
	var heart: bool = true
	var slice: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(42, 48)
		size = Vector2(42, 48)
		clip_contents = false

	func _draw() -> void:
		var wheel: Node = _wheel()
		if wheel == null:
			return
		wheel._ext_ci = self
		var font: Font = ThemeDB.fallback_font
		var pos := size * 0.5
		if heart and wheel.has_method("_draw_heart_stat"):
			wheel._draw_heart_stat(font, pos, slice, {}, false, -1)
		elif wheel.has_method("_draw_atk_stat"):
			wheel._draw_atk_stat(font, pos, slice, {}, false, -1)
		wheel._ext_ci = null

	func _wheel() -> Node:
		var n: Node = self
		while n != null:
			var found: Variant = n.get("wheel_view")
			if found != null:
				return found
			n = n.get_parent()
		return null
