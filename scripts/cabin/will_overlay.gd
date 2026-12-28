extends Control
## Grandpa's Will — Lawyer's Ledger Folio (Nathan Visual Picker, 2026-12-24).
## Primary: warm parchment-and-mahogany metagame progress hub (Option B).
## First open / "Read Will": traditional formal Will parchment (Option A), then turn the page.
## Primer strip: how points, unlocks, and biomes flow (Option C), using existing copy only.
## Mechanics / unlock math / persistence stay in will_rules.gd + cabin save. This screen draws.

signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceHome := preload("res://scripts/fx/juice_home.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const WILL := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")
const COPY := preload("res://scripts/player_copy.gd")
const PX := 4.0

## Folio palette: mahogany frame + parchment pages.
const WOOD := Color("3a2414")
const WOOD_LIT := Color("5a3a24")
const PAPER := Color("f0e6d8")
const PAPER_SHADE := Color("e2d2b4")
const INK := Color("3a2414")
const MUTED := Color("5a3a22")
const GOLD := Color("c9a227")
const GOLD_HOT := Color("f2c14e")
const SECTION_IDS := ["unlocks", "biomes", "milestones", "rules"]
## Ultra-brief chrome only — never Spin-authored lore.
const SECTION_LABELS := {
	"unlocks": "Unlocks",
	"biomes": "Biomes",
	"milestones": "Milestones",
	"rules": "Rules",
}

var cabin
var extra: Dictionary = {}
var _scroll: TextureRect
var _seal: TextureRect
var _body: RichTextLabel
var _veil: CanvasItem
var _closing: bool = false
var _root: Control
var _cover: Control
var _folio: Control
var _cover_title: Control
var _sign: Control
var _wit: Control
var _folio_title: Label
var _summary: RichTextLabel
var _primer: RichTextLabel
var _detail: RichTextLabel
var _section_btns: Dictionary = {}
var _mode_btn: Button
var _close_b: Button
var _section: String = "unlocks"
var _mode: String = "cover" ## "cover" | "folio"
var _turning: bool = false
var _plan_cache: Array = []


func setup(p_cabin, p_extra: Dictionary) -> void:
	cabin = p_cabin
	extra = p_extra
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	## Opt-in for key_scan.blocking_root() — cabin Will close-up is a real modal.
	add_to_group("key_modal")
	## Solid dimmed modal scrim (alpha ~0.78) so cabin art never bleeds through the folio.
	## Vignette alone was too soft; Dec 24 audit screen 05 needed an opaque plate + scrim.
	var v: ColorRect = KIT.scrim(0.78, 0)
	v.name = "Veil"
	v.set_meta("key_space", true)
	_veil = v
	v.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and not _turning:
			_on_veil_click()
	)
	add_child(v)

	_root = Control.new()
	_root.name = "WillRoot"
	_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_cover()
	_build_folio()

	_close_b = KIT.choice_tag("will.close", Vector2(80, 16))
	_close_b.position = KIT.pt(170, 234)
	_close_b.z_index = 4
	_close_b.pressed.connect(close)
	add_child(_close_b)
	## Match carved dark-oak & brass corner chrome (no legacy cream tag).
	const OUTER := preload("res://scripts/ui/combat_outer_chrome.gd")
	OUTER.dress_corner_button(_close_b, OUTER.CORNER_FONT_PX)

	_mode_btn = KIT.step_tag("Read Will", Vector2(72, 14))
	_mode_btn.position = KIT.pt(88, 234)
	_mode_btn.z_index = 4
	_mode_btn.pressed.connect(_toggle_mode)
	add_child(_mode_btn)
	OUTER.dress_corner_button(_mode_btn, OUTER.CORNER_FONT_PX)


func _build_cover() -> void:
	_cover = Control.new()
	_cover.name = "WillCover"
	_cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cover)

	var origin: Array = extra.get("overlay_origins", {}).get("overlays/will_close.png", [80, 20])
	## Opaque dark-oak folio frame + parchment page under the scroll art so cabin never
	## reads through the first-open prompt (even if the PNG has soft edges).
	var frame := Panel.new()
	frame.name = "CoverFrame"
	frame.position = Vector2(float(origin[0]), float(origin[1])) * PX
	frame.size = Vector2(260, 220) * PX
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _wood_sb())
	_cover.add_child(frame)
	var page := Panel.new()
	page.name = "CoverPage"
	page.position = frame.position + Vector2(8, 8) * PX
	page.size = frame.size - Vector2(16, 16) * PX
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_stylebox_override("panel", _paper_sb())
	_cover.add_child(page)

	_scroll = KIT.tex_rect("overlays/will_close.png", Vector2(float(origin[0]), float(origin[1])), Vector2(260, 220), 0)
	_scroll.name = "WillScroll"
	_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll.pivot_offset = Vector2(_scroll.size.x * 0.5, 0)
	_scroll.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_cover_click()
			_scroll.accept_event()
	)
	_cover.add_child(_scroll)

	## Document title — Crimson Pro Bold (plain Label so FitLabelBox does not strip it).
	var title_l := Label.new()
	title_l.name = "WillTitle"
	GAME_FONTS.dress_card_title(title_l, 28)
	title_l.text = KIT.copy_text("will.title")
	title_l.add_theme_color_override("font_color", KIT.INK)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.position = _scroll.position + Vector2(20, 8) * PX
	title_l.size = Vector2(220, 28) * PX
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover_title = title_l
	_cover.add_child(_cover_title)

	var box: Array = extra.get("will_text", [40, 34, 180, 150])
	_body = RichTextLabel.new()
	_body.name = "WillBody"
	_body.fit_content = false
	_body.scroll_active = true
	_body.position = _scroll.position + Vector2(float(box[0]), float(box[1])) * PX
	_body.size = Vector2(float(box[2]), float(box[3])) * PX
	GAME_FONTS.dress_rtl(_body, 20)
	_body.add_theme_color_override("default_color", KIT.INK)
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.add_child(_body)

	## Signature block sits left; wax seal sits lower-right so they never collide.
	_sign = KIT.label("will.sign", 18, KIT.INK)
	_sign.position = _scroll.position + Vector2(40, 164) * PX
	_sign.size = Vector2(140, 14) * PX
	_cover.add_child(_sign)
	_wit = KIT.label("will.witness", 16, KIT.MUTED)
	_wit.position = _sign.position + Vector2(0, 18 * PX)
	_wit.size = Vector2(140, 14) * PX
	_cover.add_child(_wit)

	## Default seal was [112, 186] — overlapped "B. Snatchwick" / "Witnessed". Park it clear right.
	var se: Array = extra.get("will_seal", [188, 198])
	_seal = KIT.tex_rect("overlays/wax_seal.png", Vector2.ZERO, Vector2(36, 36), 2)
	_seal.name = "WillSeal"
	_seal.position = _scroll.position + Vector2(float(se[0]), float(se[1])) * PX
	_seal.mouse_filter = Control.MOUSE_FILTER_STOP
	_seal.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_cover_click()
			_seal.accept_event()
	)
	_cover.add_child(_seal)


func _build_folio() -> void:
	_folio = Control.new()
	_folio.name = "WillFolio"
	_folio.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_folio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio.visible = false
	_root.add_child(_folio)

	var origin: Array = extra.get("overlay_origins", {}).get("overlays/will_close.png", [80, 20])
	var frame_pos := Vector2(float(origin[0]), float(origin[1])) * PX
	var frame_sz := Vector2(260, 220) * PX

	## Lawyer's ledger folio art (same 1040×880 sheet as the cover) — never a blank white Panel.
	var folio_art := TextureRect.new()
	folio_art.name = "FolioArt"
	folio_art.texture = KIT.load_tex("overlays/will_close.png")
	folio_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	folio_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	folio_art.stretch_mode = TextureRect.STRETCH_SCALE
	folio_art.position = frame_pos
	folio_art.size = frame_sz
	folio_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folio_art.z_index = 0
	_folio.add_child(folio_art)

	var frame := Panel.new()
	frame.name = "FolioFrame"
	frame.position = frame_pos
	frame.size = frame_sz
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	## Translucent mahogany rim over the folio art so cabin never reads as a white sheet.
	var frame_sb := _wood_sb()
	frame_sb.bg_color = Color(WOOD.r, WOOD.g, WOOD.b, 0.35)
	frame.add_theme_stylebox_override("panel", frame_sb)
	frame.z_index = 1
	_folio.add_child(frame)

	var page := Panel.new()
	page.name = "FolioPage"
	page.position = frame.position + Vector2(10, 10) * PX
	page.size = frame.size - Vector2(20, 20) * PX
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_stylebox_override("panel", _paper_sb())
	page.z_index = 2
	_folio.add_child(page)

	_folio_title = Label.new()
	_folio_title.name = "FolioTitle"
	GAME_FONTS.dress_card_title(_folio_title, 34)
	_folio_title.text = COPY.text("will.strip.title", "Grandpa's Will")
	_folio_title.add_theme_color_override("font_color", INK)
	_folio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_folio_title.position = page.position + Vector2(12, 8)
	_folio_title.size = Vector2(page.size.x - 24.0, 40)
	_folio_title.z_index = 3
	_folio.add_child(_folio_title)

	## Summary band tall enough for 3 lines incl. "0% · 0 points" (≥12px clear of How it works).
	_summary = _rtl(page.position + Vector2(16, 52), Vector2(page.size.x - 32.0, 96), 18)
	_summary.name = "FolioSummary"
	_summary.z_index = 3
	_folio.add_child(_summary)

	var primer_head := Label.new()
	primer_head.name = "PrimerHead"
	GAME_FONTS.dress_title(primer_head, 18)
	primer_head.text = "How it works"
	primer_head.add_theme_color_override("font_color", WOOD_LIT)
	primer_head.position = page.position + Vector2(16, 160)
	primer_head.size = Vector2(page.size.x - 32.0, 24)
	primer_head.z_index = 3
	_folio.add_child(primer_head)

	## Primer holds lesson + earn lines without mid-glyph clip / overlap.
	_primer = _rtl(page.position + Vector2(16, 188), Vector2(page.size.x - 32.0, 100), 16)
	_primer.name = "FolioPrimer"
	_primer.z_index = 3
	_folio.add_child(_primer)

	var tab_y: float = page.position.y + 300.0
	var tab_x: float = page.position.x + 12.0
	var tab_w: float = (page.size.x - 24.0 - 18.0) / float(SECTION_IDS.size())
	for i in SECTION_IDS.size():
		var id: String = SECTION_IDS[i]
		var b := Button.new()
		b.name = "Section_%s" % id
		b.text = str(SECTION_LABELS.get(id, id))
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		GAME_FONTS.dress_body(b, 16, true)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.position = Vector2(tab_x + float(i) * (tab_w + 6.0), tab_y)
		b.size = Vector2(tab_w, 36)
		b.z_index = 3
		b.pressed.connect(_select_section.bind(id))
		_folio.add_child(b)
		_section_btns[id] = b

	_detail = _rtl(page.position + Vector2(16, 348), Vector2(page.size.x - 32.0, page.size.y - 364.0), 17)
	_detail.name = "FolioDetail"
	_detail.scroll_active = true
	_detail.z_index = 3
	_folio.add_child(_detail)

	_style_section_btns()


func _wood_sb() -> StyleBoxFlat:
	## Opaque dark-oak / brass lawyer's folio frame — never a raw white sheet.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(WOOD.r, WOOD.g, WOOD.b, 1.0)
	sb.border_color = GOLD
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _paper_sb() -> StyleBoxFlat:
	## Warm parchment cream, fully opaque so cabin art never bleeds through.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER.r, PAPER.g, PAPER.b, 1.0)
	sb.border_color = Color(PAPER_SHADE.r, PAPER_SHADE.g, PAPER_SHADE.b, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	return sb


func _tab_sb(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = GOLD_HOT if on else PAPER_SHADE
	sb.border_color = GOLD if on else WOOD_LIT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _rtl(pos: Vector2, size: Vector2, px: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.fit_content = false
	r.scroll_active = false
	r.bbcode_enabled = true
	r.position = pos
	r.size = size
	GAME_FONTS.dress_rtl(r, px)
	r.add_theme_color_override("default_color", INK)
	## No default theme white panel under the ink — parchment page shows through.
	r.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	r.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


func _style_section_btns() -> void:
	for id in SECTION_IDS:
		var b: Button = _section_btns.get(id)
		if b == null:
			continue
		var on: bool = id == _section
		b.add_theme_stylebox_override("normal", _tab_sb(on))
		b.add_theme_stylebox_override("hover", _tab_sb(true))
		b.add_theme_stylebox_override("pressed", _tab_sb(true))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func open_will() -> void:
	if _closing:
		return
	visible = true
	_plan_cache.clear()
	_fill_cover_text()
	var read: bool = _will_already_read()
	_seal.texture = KIT.load_tex("overlays/wax_seal_broken.png" if read else "overlays/wax_seal.png")
	## First open shows the traditional Will; later opens land on the ledger.
	_show_mode("cover" if not read else "folio", false)
	_refresh_folio()
	## One open juice path only — competing scale/modulate tweens left the plate
	## half-transparent over the cabin (Dec 24 audit screen 05).
	_root.pivot_offset = Vector2(KIT.ROOM_W * 0.5, 0)
	_root.scale = Vector2.ONE
	_root.modulate.a = 1.0
	if _veil:
		_veil.modulate.a = 1.0
	JuiceHome.overlay_open(self, _root, _veil)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.scroll")
	## Cabin slice 1: a soft page turn as the Will opens (the wax seal has its own stamp).
	KIT.cue(cabin.sfx if cabin else null, &"cabin.page_flip")


func _fill_cover_text() -> void:
	## Grandpa's Will on: paragraphs 3–4 explain Will progress, not cabinet levers.
	var on: bool = WILL.is_on(_rules())
	_body.text = "\n\n".join([
		KIT.copy_text("will.p1"),
		KIT.copy_text("will.p2"),
		COPY.unlock_text("will.p3", on, KIT.copy_text("will.p3")),
		COPY.unlock_text("will.p4", on, KIT.copy_text("will.p4")),
		KIT.copy_text("will.p5"),
	])


func _will_already_read() -> bool:
	return cabin != null and bool(cabin.will_read)


func _mark_will_read() -> void:
	if cabin == null:
		return
	if cabin.will_read:
		return
	cabin.will_read = true
	if cabin.has_method("_save"):
		cabin._save()


func _show_mode(mode: String, animate: bool) -> void:
	_mode = mode
	var show_cover: bool = mode == "cover"
	_cover.visible = show_cover
	_folio.visible = not show_cover
	if _mode_btn:
		_mode_btn.text = "Ledger" if show_cover else "Read Will"
	if animate and not JuiceUi.reduce_motion_enabled(self):
		var shown: Control = _cover if show_cover else _folio
		shown.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(shown, "modulate:a", 1.0, 0.2)


func _toggle_mode() -> void:
	if _turning or _closing:
		return
	if _mode == "cover":
		_turn_to_folio(false)
	else:
		_show_mode("cover", true)


func _select_section(id: String) -> void:
	_section = id
	_style_section_btns()
	_fill_detail()


func _on_veil_click() -> void:
	if _mode == "cover" and not _will_already_read():
		_on_cover_click()
		return
	close()


func _on_cover_click() -> void:
	if _turning or _closing:
		return
	var was_unread: bool = not _will_already_read()
	if was_unread:
		_mark_will_read()
		_seal.texture = KIT.load_tex("overlays/wax_seal_broken.png")
		KIT.cue(cabin.sfx if cabin else null, &"cabin.seal_stamp")
	## First seal break turns the page into the ledger; later cover clicks also return to it.
	_turn_to_folio(was_unread)


func _turn_to_folio(from_seal: bool) -> void:
	if _turning:
		return
	_turning = true
	_refresh_folio()
	if JuiceUi.reduce_motion_enabled(self) or _root == null:
		_show_mode("folio", false)
		_turning = false
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	## Thin to an edge, then open the folio — one cohesive document turn.
	_root.pivot_offset = Vector2(KIT.ROOM_W * 0.5, KIT.ROOM_H * 0.45)
	tw.tween_property(_root, "scale:x", 0.04, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_show_mode("folio", false)
		KIT.cue(cabin.sfx if cabin else null, &"cabin.scroll")
		## `from_seal` marks the first-open turn; seal stamp already played above.
		if from_seal and _folio != null:
			_folio.modulate = Color.WHITE
	)
	tw.tween_property(_root, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_turning = false
	)


func _refresh_folio() -> void:
	_fill_summary()
	_fill_primer()
	_fill_detail()
	_style_section_btns()


func _rules() -> Dictionary:
	if cabin != null and cabin.has_method("_biome_rules"):
		var r: Dictionary = cabin._biome_rules()
		if not r.is_empty():
			return r
	return SHELL.read_json(SHELL.DATA_PATH)


func _will_state() -> Dictionary:
	if cabin != null:
		var shell = cabin.get("_campaign_shell")
		if shell != null and typeof(shell.state) == TYPE_DICTIONARY:
			return WILL.clean(shell.state.get("will", {}))
		if cabin.has_method("_campaign_shell_live_state"):
			var st: Dictionary = cabin._campaign_shell_live_state()
			return WILL.clean(st.get("will", {}))
	return WILL.blank()


func _live_cards(rules: Dictionary) -> Array:
	var out: Array = []
	## Prefer cabin's live dictionaries when present.
	if cabin != null and typeof(cabin.get("items_by_id")) == TYPE_DICTIONARY \
			and not (cabin.items_by_id as Dictionary).is_empty():
		for id in cabin.items_by_id:
			var card: Dictionary = cabin.items_by_id[id]
			var st := str(card.get("status", "live"))
			if st in ["hold", "retired"]:
				continue
			if BUCKETS.is_token(card) or BUCKETS.is_grant_only(card) or BUCKETS.is_always_starter_id(str(id)):
				continue
			var pool: String = SHELL.pool_for_bucket(rules, BUCKETS.of_card(card))
			if pool != "":
				out.append({"id": str(id), "kind": "item", "rank": int(card.get("tier", 1)), "pool": pool, "name": str(card.get("name", id))})
		var mons: Variant = cabin.catalog.get("monsters", []) if typeof(cabin.get("catalog")) == TYPE_DICTIONARY else []
		if typeof(mons) == TYPE_ARRAY:
			for c in mons:
				if typeof(c) != TYPE_DICTIONARY:
					continue
				var id2: String = str(c.get("id", ""))
				var st2 := str(c.get("status", "live"))
				if st2 in ["hold", "retired"]:
					continue
				if BUCKETS.is_token(c) or BUCKETS.is_grant_only(c):
					continue
				var pool2: String = SHELL.pool_for_bucket(rules, BUCKETS.of_card(c))
				if pool2 != "":
					out.append({"id": id2, "kind": "monster", "rank": int(c.get("tier", 1)), "pool": pool2, "name": str(c.get("name", id2))})
		return out
	var catalog: Dictionary = SHELL.read_json("res://data/catalog.json")
	var live: Dictionary = SHELL.read_json("res://data/runtime.json")
	for kind in ["item", "monster"]:
		for c in catalog.get(kind + "s", []):
			if typeof(c) != TYPE_DICTIONARY:
				continue
			var id: String = str(c.get("id", ""))
			var live_list: Array = live.get(kind + "s", []) if typeof(live.get(kind + "s", null)) == TYPE_ARRAY else []
			if not live_list.has(id) or str(c.get("status", "live")) in ["hold", "retired"]:
				continue
			if BUCKETS.is_token(c) or BUCKETS.is_grant_only(c) or BUCKETS.is_always_starter_id(id):
				continue
			var pool: String = SHELL.pool_for_bucket(rules, BUCKETS.of_card(c))
			if pool != "":
				out.append({"id": id, "kind": kind, "rank": int(c.get("tier", 1)), "pool": pool, "name": str(c.get("name", id))})
	return out


func _plan() -> Array:
	if not _plan_cache.is_empty():
		return _plan_cache
	var rules: Dictionary = _rules()
	_plan_cache = WILL.schedule(rules, WILL.read_order(), _live_cards(rules))
	return _plan_cache


func _card_name(id: String) -> String:
	if cabin != null and typeof(cabin.get("items_by_id")) == TYPE_DICTIONARY:
		var item: Dictionary = cabin.items_by_id.get(id, {})
		if not item.is_empty():
			return str(item.get("name", id))
	if cabin != null and typeof(cabin.get("catalog")) == TYPE_DICTIONARY:
		for kind in ["items", "monsters"]:
			for c in cabin.catalog.get(kind, []):
				if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == id:
					return str(c.get("name", id))
	for c in _live_cards(_rules()):
		if str(c.get("id", "")) == id:
			return str(c.get("name", id))
	return id


func _progress_at(shown_i: int) -> Dictionary:
	var plan: Array = _plan()
	var n: int = clampi(shown_i + 1, 0, plan.size())
	var area_name := ""
	var left := -1
	var rules: Dictionary = _rules()
	if shown_i >= 0 and shown_i < plan.size() and str(plan[shown_i].get("opens", "")) != "":
		area_name = SHELL.biome_name(rules, str(plan[shown_i]["opens"]))
		left = 0
	else:
		for j in range(maxi(0, shown_i + 1), plan.size()):
			if str(plan[j].get("opens", "")) != "":
				area_name = SHELL.biome_name(rules, str(plan[j]["opens"]))
				left = j - shown_i
				break
	return {"n": n, "total": plan.size(), "left": left, "area": area_name, "gold_now": left == 0}


## The Will at a glance, for the standing ledger in the Front Room. {} while the Will is
## off. `shown` unlocks are open out of `total`; `waiting` are earned but not turned over
## yet; `fresh` are opened cards not tried yet; `left` unlocks until the next area seal
## breaks (-1 once every area is open); `share` is the way to the next unlock, 0 to 1.
func ledger_facts() -> Dictionary:
	var rules: Dictionary = _rules()
	if not WILL.is_on(rules):
		return {}
	var will: Dictionary = _will_state()
	var plan: Array = _plan()
	var shown: int = clampi(int(will.get("shown", 0)), 0, plan.size())
	var left := -1
	var area := ""
	for j in range(shown, plan.size()):
		if str(plan[j].get("opens", "")) != "":
			left = j - shown + 1
			area = SHELL.biome_name(rules, str(plan[j]["opens"]))
			break
	var next_reward := ""
	var notch: Dictionary = WILL.next_notch(will, plan)
	if not notch.is_empty():
		var item_name: String = _card_name(str((notch.get("items", []) as Array)[0])) if not (notch.get("items", []) as Array).is_empty() else ""
		var mon_name: String = _card_name(str((notch.get("monsters", []) as Array)[0])) if not (notch.get("monsters", []) as Array).is_empty() else ""
		if item_name != "" and mon_name != "":
			next_reward = COPY.fill(
				"will.ledger.next_reward",
				{"item": item_name, "monster": mon_name},
				"Next: {item} & {monster}"
			)
		elif item_name != "" or mon_name != "":
			next_reward = "Next: %s" % (item_name if item_name != "" else mon_name)
	return {
		"points": int(will.get("points", 0)),
		"shown": shown,
		"total": plan.size(),
		"waiting": maxi(0, mini(int(will.get("notches", 0)), plan.size()) - shown),
		"fresh": (will.get("fresh", []) as Array).size(),
		"left": left,
		"area": area,
		"share": WILL.progress(will, plan),
		"done": plan.size() > 0 and shown >= plan.size(),
		"next_reward": next_reward,
		"why": _ledger_why_line(),
	}


## Short "why" from the newest outing postcard tally (monsters / home / clever…).
func _ledger_why_line() -> String:
	if cabin == null or typeof(cabin.get("run_history")) != TYPE_ARRAY:
		return ""
	var hist: Array = cabin.run_history
	if hist.is_empty() or typeof(hist[0]) != TYPE_DICTIONARY:
		return ""
	var rec: Dictionary = hist[0]
	if typeof(rec.get("will", null)) != TYPE_DICTIONARY:
		return ""
	var WILL_TALLY := preload("res://scripts/will_tally.gd")
	var bits: PackedStringArray = []
	var tally: Dictionary = WILL_TALLY.clean(rec.get("will", {}))
	## Keep the ledger face short: at most two sources, no point totals (gain row has +N).
	for key in ["home", "beaten", "clever", "used", "news"]:
		if not tally.has(key):
			continue
		var n: int = int(tally[key][0])
		if n <= 0:
			continue
		match key:
			"home":
				bits.append("new finds home" if n != 1 else "a new find home")
			"beaten":
				bits.append("monsters beaten")
			"clever":
				bits.append("exact kills / full Blocks")
			"used":
				bits.append("used finds cleared")
			"news":
				bits.append("new cards met")
		if bits.size() >= 2:
			break
	return ", ".join(bits)


func _fill_summary() -> void:
	var will: Dictionary = _will_state()
	var plan: Array = _plan()
	var rules: Dictionary = _rules()
	var on: bool = WILL.is_on(rules)
	var shown: int = int(will.get("shown", 0))
	var notches: int = int(will.get("notches", 0))
	var points: int = int(will.get("points", 0))
	var prog: Dictionary = _progress_at(maxi(0, shown - 1) if shown > 0 else 0)
	if shown == 0 and plan.size() > 0:
		prog = {"n": 0, "total": plan.size(), "left": -1, "area": "", "gold_now": false}
		for j in plan.size():
			if str(plan[j].get("opens", "")) != "":
				prog["area"] = SHELL.biome_name(rules, str(plan[j]["opens"]))
				prog["left"] = j + 1
				break
	var lines: PackedStringArray = []
	if not on:
		## Will off: cabinets path — still show the document, no unlock math claims.
		lines.append(COPY.text("will.strip.title", "Grandpa's Will"))
		lines.append(COPY.unlock_text("will.p3", false, KIT.copy_text("will.p3")))
	else:
		var total: int = int(prog.get("total", 0))
		var unlock_n: int = mini(shown, total)
		var unlock_line: String = _unlock_progress_line(unlock_n, total)
		lines.append(unlock_line)
		var area_name: String = str(prog.get("area", ""))
		var left: int = int(prog.get("left", -1))
		if area_name != "" and left == 0:
			lines.append(COPY.fill("will.reveal.area", {"area": area_name}, "{area} is open!"))
		elif area_name != "" and left == 1:
			lines.append(COPY.fill("will.reveal.next_biome", {"n": 1, "area": area_name}, "1 more unlock until {area}."))
		elif area_name != "" and left > 1:
			lines.append(COPY.fill("will.reveal.next_biome", {"n": left, "area": area_name}, "{n} more unlocks until {area}."))
		elif plan.size() > 0 and shown >= plan.size():
			lines.append(COPY.text("will.reveal.next_biome_done", "Every area is open."))
		## Endgame glance: real percent + points — never a raw "0% · n" stub.
		var end_share: float = 0.0
		if plan.size() > 0:
			end_share = clampf(float(notches) / float(plan.size()), 0.0, 1.0)
		var end_pct: int = int(round(end_share * 100.0))
		lines.append(_points_progress_line(end_pct, points))
	_summary.text = "\n".join(lines)


func _unlock_progress_line(n: int, total: int) -> String:
	var line: String = COPY.fill(
		"will.reveal.progress",
		{"n": n, "total": total},
		"Unlock {n} of {total}."
	)
	## Belt-and-suspenders: never leave an unfilled {n}/{total} token on screen.
	line = line.replace("{n}", str(n)).replace("{total}", str(total))
	return line


func _points_progress_line(pct: int, points: int) -> String:
	## Formatted progress count — never a developer stub like "0% · n".
	return "%d%% · %d points" % [pct, points]


func _earn_line(kind: String, pts: int) -> String:
	## Clean label/value — avoid "Monsters beaten (1): 1" repeating the same number.
	match kind:
		"beaten":
			return "Monsters beaten: +%d" % pts
		"home":
			return "New items brought home: +%d" % pts
		"clever":
			return "Exact kills and full Blocks: +%d" % pts
		"used":
			return "New items used, dungeon cleared: +%d" % pts
		"news":
			return "New cards met or used: +%d" % pts
		_:
			return "+%d" % pts


func _fill_primer() -> void:
	## Option C: compact primer once — never duplicate the summary unlock line or lesson.
	## Earn lines stay crisp ("Monsters beaten: +1"); short Will title anchors the strip.
	var bits: PackedStringArray = []
	var title_line: String = COPY.text("will.strip.title", "Grandpa's Will")
	if title_line != "":
		bits.append(title_line)
	var rules: Dictionary = _rules()
	if WILL.is_on(rules):
		var beaten: Array = WILL.settings(rules).get("beaten", [1, 2, 3])
		var home: Array = WILL.settings(rules).get("home", [8, 12, 16])
		var bonus: int = WILL.bonus_points(rules)
		if beaten is Array and beaten.size() >= 1:
			bits.append(_earn_line("beaten", int(beaten[0])))
		if home is Array and home.size() >= 1:
			bits.append(_earn_line("home", int(home[0])))
			## Half pay when a find was used and its dungeon cleared (same math as use_and_clear).
			bits.append(_earn_line("used", int(int(home[0]) / 2.0)))
		if bonus > 0:
			bits.append(_earn_line("clever", bonus))
	_primer.text = "\n".join(bits)


func _fill_detail() -> void:
	match _section:
		"unlocks":
			_detail.text = _detail_unlocks()
		"biomes":
			_detail.text = _detail_biomes()
		"milestones":
			_detail.text = _detail_milestones()
		"rules":
			_detail.text = _detail_rules()
		_:
			_detail.text = _detail_unlocks()


func _detail_unlocks() -> String:
	var will: Dictionary = _will_state()
	var rules: Dictionary = _rules()
	if not WILL.is_on(rules):
		return COPY.unlock_text("will.p3", false, KIT.copy_text("will.p3"))
	var lines: PackedStringArray = []
	## Progress line lives in the summary only — do not duplicate "Unlock N of M" here.
	var revealed: Array = will.get("revealed", [])
	if revealed.is_empty():
		## Primer already carries the how-it-works lesson; keep this list empty-state short.
		lines.append("No unlocks yet.")
		return "\n".join(lines)
	## Newest first, capped so the page stays readable.
	var newest: Array = revealed.duplicate()
	newest.reverse()
	var n: int = mini(12, newest.size())
	for i in n:
		var id: String = str(newest[i])
		lines.append("• %s" % _card_name(id))
	if newest.size() > n:
		lines.append("+%d" % (newest.size() - n))
	return "\n".join(lines)


func _detail_biomes() -> String:
	var will: Dictionary = _will_state()
	var plan: Array = _plan()
	var rules: Dictionary = _rules()
	var lines: PackedStringArray = []
	var biomes: Array = SHELL.biomes_of(rules)
	## First biome is always open; later ones need gold seals.
	for i in biomes.size():
		if typeof(biomes[i]) != TYPE_DICTIONARY:
			continue
		var bid: String = str(biomes[i].get("id", ""))
		var name: String = str(biomes[i].get("name", bid))
		var open: bool = WILL.area_open(rules, will, bid)
		if open:
			lines.append("• %s" % name)
		else:
			## Distance to this seal: notches still to watch, including the opener.
			var left := -1
			var shown: int = int(will.get("shown", 0))
			for j in range(shown, plan.size()):
				if str(plan[j].get("opens", "")) == bid:
					left = j - shown + 1
					break
			if left > 0:
				lines.append(COPY.fill(
					"will.reveal.next_biome",
					{"n": left, "area": name},
					"{n} more unlocks until {area}."
				))
			else:
				lines.append("• %s" % name)
	if plan.size() > 0 and int(will.get("shown", 0)) >= plan.size():
		lines.append(COPY.text("will.reveal.next_biome_done", "Every area is open."))
	return "\n".join(lines)


func _detail_milestones() -> String:
	var will: Dictionary = _will_state()
	var plan: Array = _plan()
	var rules: Dictionary = _rules()
	var lines: PackedStringArray = []
	var shown: int = int(will.get("shown", 0))
	var points: int = int(will.get("points", 0))
	## Gold seals (area opens) as milestones — summary already has Unlock N of M.
	for i in plan.size():
		var opens: String = str(plan[i].get("opens", ""))
		if opens == "":
			continue
		var area: String = SHELL.biome_name(rules, opens)
		var at: int = int(plan[i].get("at", 0))
		if i < shown:
			lines.append(COPY.fill("will.reveal.area", {"area": area}, "{area} is open!"))
		else:
			var left: int = i - shown + 1
			lines.append(COPY.fill(
				"will.reveal.next_biome",
				{"n": left, "area": area},
				"{n} more unlocks until {area}."
			))
			lines.append("%d / %d" % [points, at])
	if plan.size() > 0:
		var last_at: int = int(plan[plan.size() - 1].get("at", 0))
		var end_pct: int = 0
		if last_at > 0:
			end_pct = clampi(int(round(100.0 * float(points) / float(last_at))), 0, 100)
		lines.append(_points_progress_line(end_pct, points))
	return "\n".join(lines)


func _detail_rules() -> String:
	var lines: PackedStringArray = []
	## Primer already shows the lesson once — Rules lists payouts only.
	var rules: Dictionary = _rules()
	var s: Dictionary = WILL.settings(rules)
	var beaten: Array = s.get("beaten", [])
	var home: Array = s.get("home", [])
	var bonus: int = int(s.get("bonus", 0))
	if beaten is Array and beaten.size() >= 1:
		var parts: PackedStringArray = []
		for i in mini(3, beaten.size()):
			parts.append("+%d" % int(beaten[i]))
		lines.append("Monsters beaten: %s" % " / ".join(parts))
	if home is Array and home.size() >= 1:
		lines.append(_earn_line("home", int(home[0])))
		lines.append(_earn_line("used", int(home[0]) / 2))
	if bonus > 0:
		lines.append(_earn_line("clever", bonus))
		lines.append(_earn_line("news", bonus))
	## Keep the funny formal clauses available under Rules too.
	lines.append(KIT.copy_text("will.p5"))
	return "\n".join(lines)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	await JuiceHome.await_overlay_close(self, _root, _veil)
	visible = false
	_closing = false
	if _root:
		_root.scale = Vector2.ONE
		_root.modulate.a = 1.0
	closed.emit()


## Layout helpers for selftests (after process / resize frames).
func folio_visible() -> bool:
	return visible and _folio != null and _folio.visible


func cover_visible() -> bool:
	return visible and _cover != null and _cover.visible


func active_section() -> String:
	return _section


func folio_frame_rect() -> Rect2:
	var frame: Control = _folio.get_node_or_null("FolioFrame") if _folio else null
	if frame == null:
		return Rect2()
	return Rect2(frame.position, frame.size)


func section_button(id: String) -> Button:
	return _section_btns.get(id) as Button


## Selftest helpers — folio text + opaque ledger chrome after layout frames.
func folio_text_blob() -> String:
	var bits: PackedStringArray = []
	if _summary != null:
		bits.append(str(_summary.text))
	if _primer != null:
		bits.append(str(_primer.text))
	if _detail != null:
		bits.append(str(_detail.text))
	var head: Label = _folio.get_node_or_null("PrimerHead") as Label if _folio else null
	if head != null:
		bits.append(str(head.text))
	return "\n".join(bits)


func folio_paper_opaque() -> bool:
	var page: Panel = _folio.get_node_or_null("FolioPage") as Panel if _folio else null
	if page == null:
		return false
	var sb: StyleBox = page.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		var flat := sb as StyleBoxFlat
		return is_equal_approx(flat.bg_color.a, 1.0) and flat.bg_color.v < 0.98
	return false


func folio_frame_opaque_oak() -> bool:
	var frame: Panel = _folio.get_node_or_null("FolioFrame") as Panel if _folio else null
	if frame == null:
		return false
	var sb: StyleBox = frame.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		var flat := sb as StyleBoxFlat
		return is_equal_approx(flat.bg_color.a, 1.0) and flat.bg_color.v < 0.45
	return false
