extends ScrollContainer
## Fight log — Batch 5 Option C compact scannable capsules + click-to-expand Option A detail.
## Icon-first rows hug the left gutter. Every capsule starts collapsed; one that holds
## hidden detail rows shows an arrow and opens on a click. An entry with nothing hidden
## (a plain event row, or a capsule with no rows under it) has no arrow and does not toggle.
## Newest entries auto-scroll to the bottom. Wheel layout is untouched.

signal hover_changed(highlight: Dictionary)

const UX := preload("res://scripts/ux_style.gd")
const KEYWORD_STACK := preload("res://scripts/keyword_stack.gd")
const LOG_WORDS := preload("res://scripts/ui/log_words.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

## Combat-log monster rank rims (Minion / Elite / Boss). Distinct from item metals.
const RANK_MINION := Color("c08050") ## copper-brown
const RANK_ELITE := Color("6b8fad") ## steel-blue
const RANK_BOSS := Color("e05050") ## glowing crimson
const ITEM_GOLD := Color("e8c36a") ## warm gold item capsules
const PANEL_BG := Color("120f0cb0")
const PANEL_BG_HOVER := Color("2a2218d0")
## Capsules stay mostly opaque so sprites + Crimson titles stay scannable (Dec 24).
const CAPSULE_BG := Color("1a1410f2")
const CAPSULE_BG_HOVER := Color("2a2218fa")

const TAG := {
	"on_click": {"hex": "#E8C36A", "tag": "You"},
	"on_spin": {"hex": "#6EC8E8", "tag": "Spin"},
	"on_item_use": {"hex": "#E07A3D", "tag": "Used"},
	"on_resolve": {"hex": "#F0E6D8", "tag": "Fight"},
	"on_remove_slice": {"hex": "#D19A66", "tag": "Defeated"},
	"on_draft": {"hex": "#8DCB8D", "tag": "Draft"},
	"on_place": {"hex": "#A3BE8C", "tag": "Placed"},
	"on_bribe": {"hex": "#D19A66", "tag": "Bribe"},
	"var": {"hex": "#C9A0FF", "tag": ""},
	"atk": {"hex": "#E06C75", "tag": "Hit"},
	"blk": {"hex": "#6BB3D9", "tag": "Block"},
	"hp": {"hex": "#E8A0A0", "tag": "HP"},
	"discard": {"hex": "#8A8178", "tag": "Gone"},
	"keep": {"hex": "#A3BE8C", "tag": "Kept"},
	"end": {"hex": "#BF616A", "tag": "End"},
}

## Oldest rows drop once the log passes this many lines (capsule headers and
## every nested row count as one line each). The log used to keep every row
## until the run reset, so it kept adding nodes over a run. The plain-text copy
## that F2 feedback reads (`_plain`) is not capped.
const MAX_LINES := 200

var _col: VBoxContainer
var _stack: Array = []
var _line_count: int = 0
var _kw_stack: Control
## Alias of `_kw_stack` so main.gd notify paths that still read `_kw_tip` keep working.
var _kw_tip: Control
var keyword_tips_delay: float = 0.8
var _fitting: bool = false
var _plain: PackedStringArray = PackedStringArray()
var _stick_bottom: bool = true
var _scrolling_us: bool = false


func setup() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	follow_focus = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_on_leave)
	## Option A outer chrome: warm dark-oak + brass trim around Batch 5 capsules.
	## Keep a translucent oak wash so the dungeon arena still reads through.
	const OUTER := preload("res://scripts/ui/combat_outer_chrome.gd")
	add_theme_stylebox_override("panel", OUTER.log_panel_style())
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	## Newest row at the bottom, and a short log hugs the bottom edge too: the column
	## fills the panel and packs its rows at the end, so the latest line always sits
	## where the eye lands.
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.alignment = BoxContainer.ALIGNMENT_END
	_col.mouse_filter = Control.MOUSE_FILTER_PASS
	_col.add_theme_constant_override("separation", 4)
	add_child(_col)
	resized.connect(_fit_width, CONNECT_DEFERRED)
	var bar: VScrollBar = get_v_scroll_bar()
	if bar != null:
		bar.value_changed.connect(_on_bar_moved)
		_dress_scrollbar(bar)
	_kw_stack = KEYWORD_STACK.new()
	add_child(_kw_stack)
	_kw_stack.setup()
	_kw_tip = _kw_stack
	call_deferred("_mount_hint")
	tree_exiting.connect(_drop_hint)
	visibility_changed.connect(_on_shown_again)
	set_process(false)


## Dark-oak / brass scrollbar — never the default gray Godot bar (Dec 24 audit).
func _dress_scrollbar(bar: VScrollBar) -> void:
	if bar == null:
		return
	bar.custom_minimum_size.x = 12.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color("1a120c")
	track.border_color = Color("8a693e")
	track.set_border_width_all(1)
	track.set_corner_radius_all(6)
	track.content_margin_left = 2
	track.content_margin_right = 2
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("3a2818")
	grab.border_color = Color("c9a45c")
	grab.set_border_width_all(1)
	grab.set_corner_radius_all(5)
	var grab_hot := grab.duplicate() as StyleBoxFlat
	grab_hot.bg_color = Color("4a3420")
	grab_hot.border_color = Color("e8c36a")
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hot)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hot)
	bar.add_theme_stylebox_override("grabber_area", track)
	bar.add_theme_stylebox_override("grabber_area_highlight", track)


## Opening the log again always lands on the newest line.
func _on_shown_again() -> void:
	if not is_visible_in_tree():
		return
	_stick_bottom = true
	_scroll_end()


func clear_all() -> void:
	_stack.clear()
	_plain.clear()
	_line_count = 0
	_stick_bottom = true
	_hide_kw()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	hover_changed.emit({})


func flush() -> void:
	_stack.clear()


func end_proc() -> void:
	if _stack.is_empty():
		return
	## Capsules are collapsed from the moment they are made (Nathan, 2026-12-26), so there
	## is nothing to fold here. One the player opened while it was being written stays open.
	var kids: Variant = _stack.pop_back()
	if kids is Node and is_instance_valid(kids):
		_sync_capsule_toggle(_capsule_of(kids as Node))


func begin_proc(data: Dictionary) -> void:
	var cap := _proc_capsule(data)
	var parent_host: VBoxContainer = _host()
	parent_host.add_child(cap)
	## A capsule nested in another is one more hidden row of the outer one.
	_sync_capsule_toggle(_capsule_of(parent_host))
	var kids: VBoxContainer = cap.get_meta("kids")
	_stack.append(kids)
	## Collapsed by default: knock-ons land in the hidden rows and the arrow appears.
	_set_capsule_expanded(cap, false)
	_sync_capsule_toggle(cap)
	_line_count += 1
	_trim()
	var head: String = str(data.get("title", "")).strip_edges()
	var sub: String = str(data.get("subtitle", "")).strip_edges()
	if sub != "" and head != "":
		_plain.append(_web_safe("%s - %s" % [sub, head]))
	elif head != "":
		_plain.append(_web_safe(head))
	_scroll_end()


func push_line(kind: String, msg: String, highlight: Dictionary = {}) -> void:
	## Players read plain sentences. The plain-text record (`_plain`, read by F2 feedback
	## and the self-tests) keeps the game's own shorthand line.
	var raw: String = _web_safe(msg)
	msg = LOG_WORDS.plain(kind, msg)
	if msg == "":
		_plain.append(raw)
		return
	msg = _web_safe(msg)
	## Option C compact default: suppress zero-status noise as top-level rows.
	## Nested under an expanded capsule they still appear as Option A detail.
	if _stack.is_empty() and _is_compact_noise(kind, msg, raw):
		_plain.append(raw)
		return
	if kind == "on_item_use" and not _stack.is_empty():
		var host: VBoxContainer = _host()
		var titled: String = str(host.get_meta("title", "")).strip_edges().to_lower()
		if titled != "" and titled == _strip_bb(msg).strip_edges().to_lower():
			return
	var row := _leaf_row(kind, msg, highlight)
	var row_host: VBoxContainer = _host()
	row_host.add_child(row)
	## The capsule being written just gained a hidden row: it can be opened now.
	_sync_capsule_toggle(_capsule_of(row_host))
	_line_count += 1
	_trim()
	var info: Dictionary = TAG.get(kind, TAG["var"])
	var tag: String = str(info.get("tag", ""))
	var line: String = ("%s %s" % [tag, _strip_bb(raw)]).strip_edges()
	if line != "":
		_plain.append(line)
	# PR-A #38: new row slides 12px from left + 0.12 fade + 0.2s gold flash on key words.
	_animate_new_row(row, msg)
	_scroll_end()


## Compact Option C noise: "Your Block is 0.", "Items used this fight: 0.", etc.
func _is_compact_noise(kind: String, painted: String, raw: String) -> bool:
	var low: String = _strip_bb(painted).strip_edges().to_lower()
	var raw_n: String = LOG_WORDS.normalise(raw).to_lower()
	if kind == "var":
		if raw_n == "blk 0" or low.begins_with("your block is 0"):
			return true
		if raw_n.begins_with("items this combat 0") or low.begins_with("items used this fight: 0"):
			return true
		## Bare "The enemy has N Attack and M HP." status dumps are detail-only.
		if raw_n.begins_with("enemy atk ") and raw_n.find(" hp ") >= 0:
			return true
		if low.begins_with("the enemy has ") and low.find(" attack and ") >= 0:
			return true
	return false


func _animate_new_row(row: Control, msg: String) -> void:
	if row == null or not is_instance_valid(row):
		return
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self):
		return
	row.modulate.a = 0.0
	row.position.x = -12.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(row, "modulate:a", 1.0, 0.12)
	tw.tween_property(row, "position:x", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Gold flash on key combat words.
	var key := false
	var low := msg.to_lower()
	for w in ["defeat", "block", "heal", "poison", "spin", "flee", "slay"]:
		if low.find(w) >= 0:
			key = true
			break
	if key:
		tw.chain().tween_property(row, "modulate", Color(1.15, 1.05, 0.75, 1.0), 0.08)
		tw.tween_property(row, "modulate", Color.WHITE, 0.12)


func dump_plain() -> String:
	return "\n".join(_plain)


## Rows in the log right now (capsule headers plus every nested row).
func line_count() -> int:
	return _line_count


## Drop whole top-level entries, oldest first, until the log is back under
## MAX_LINES. The entry that holds the capsule still being written is kept.
func _trim() -> void:
	while _line_count > MAX_LINES and _col.get_child_count() > 1:
		var oldest: Node = _col.get_child(0)
		if _holds_open_proc(oldest):
			return
		_line_count -= _lines_in(oldest)
		_col.remove_child(oldest)
		oldest.queue_free()


func _lines_in(n: Node) -> int:
	if not n.has_meta("kids"):
		return 1
	var c := 1
	var kids: Variant = n.get_meta("kids")
	if kids is Node and is_instance_valid(kids):
		for ch in (kids as Node).get_children():
			c += _lines_in(ch)
	return c


func _holds_open_proc(n: Node) -> bool:
	for k in _stack:
		if k is Node and is_instance_valid(k) and (k == n or n.is_ancestor_of(k)):
			return true
	return false


func _strip_bb(raw: String) -> String:
	var rx := RegEx.new()
	if rx.compile("\\[/?[^\\]]+\\]") != OK:
		return raw
	return rx.sub(raw, "", true)


func _host() -> VBoxContainer:
	if _stack.is_empty():
		return _col
	var top: Variant = _stack.back()
	if top is VBoxContainer and is_instance_valid(top):
		return top
	_stack.pop_back()
	return _host()


func _proc_capsule(data: Dictionary) -> PanelContainer:
	## Compact Option C capsule: sprite + Crimson title (+ ability chip). Kids hold Option A detail.
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	## Not clickable until it holds hidden rows (_sync_capsule_toggle).
	p.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var tier: int = int(data.get("tier", 1))
	var is_item: bool = str(data.get("kind", "")) == "item"
	var item_used: bool = is_item and bool(data.get("used", false))
	var rim: Color = ITEM_GOLD if is_item else _monster_rim(tier)
	if is_item and not item_used:
		rim = Color(ITEM_GOLD.r, ITEM_GOLD.g, ITEM_GOLD.b, 0.55)
	var ink_s: String = str(data.get("ink", "")).strip_edges()
	## Item kind ink (ATK/BLK/…) can tint unused rows; used items stay warm gold.
	if is_item and ink_s != "" and not item_used:
		rim = Color(ink_s)
		rim.a = 0.7
	var sb := StyleBoxFlat.new()
	sb.bg_color = CAPSULE_BG
	sb.border_color = rim
	sb.set_border_width_all(2 if tier < 3 or is_item else 3)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	## Boss glow: soft crimson outer feel via wider border + brighter fill edge.
	if not is_item and tier >= 3:
		sb.shadow_color = Color(RANK_BOSS.r, RANK_BOSS.g, RANK_BOSS.b, 0.45)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2.ZERO
	p.add_theme_stylebox_override("panel", sb)
	p.set_meta("base_bg", CAPSULE_BG)
	p.set_meta("hover_bg", CAPSULE_BG_HOVER)
	p.set_meta("rim", rim)
	var hl: Dictionary = data.get("highlight", {}) if typeof(data.get("highlight", {})) == TYPE_DICTIONARY else {}
	p.mouse_entered.connect(_on_row_in.bind(hl))
	p.mouse_entered.connect(_on_capsule_hover.bind(p, true))
	p.mouse_exited.connect(_on_capsule_hover.bind(p, false))
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 3)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(wrap)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(head)
	## Drawn chevron — never a unicode glyph that fonts render as a missing-box tofu.
	## It sits in a fixed slot so sprites line up whether or not the arrow is shown,
	## and stays hidden until the capsule has hidden rows to open.
	var slot := _chevron_slot()
	head.add_child(slot)
	var chev := LogChevron.new()
	chev.name = "Chevron"
	chev.custom_minimum_size = Vector2(12, 12)
	chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chev.visible = false
	slot.add_child(chev)
	p.set_meta("chevron", chev)
	p.set_meta("expandable", false)
	var card_id: String = str(hl.get("card_id", "")).strip_edges()
	if card_id == "":
		card_id = str(data.get("card_id", "")).strip_edges()
	if is_item:
		if item_used:
			head.add_child(_used_stamp())
		var item_tex: Texture2D = _entity_tex_for("item", data.get("icon", null), card_id)
		if item_tex == null:
			item_tex = _event_icon_for("on_item_use")
		_add_sprite(head, item_tex, true)
		var title_chip := _title_chip(str(data.get("title", "?")), ITEM_GOLD, true)
		var hint: String = str(data.get("hint", "")).strip_edges()
		if hint != "":
			title_chip.mouse_filter = Control.MOUSE_FILTER_PASS
			title_chip.mouse_entered.connect(_on_hint.bind(title_chip, hint, hl))
			title_chip.mouse_exited.connect(_hide_kw)
		head.add_child(title_chip)
	else:
		## Batch 5: entity = rank-tinted [sprite + Crimson title]; ability = Option B chip.
		var mon_tex: Texture2D = _entity_tex_for("monster", data.get("icon", null), card_id)
		if mon_tex == null:
			mon_tex = _event_icon_for("on_resolve")
		_add_sprite(head, mon_tex, true)
		var owner := str(data.get("subtitle", "")).strip_edges()
		var call_txt: String = str(data.get("title", "")).strip_edges()
		var monster_name: String = owner if owner != "" else (call_txt if call_txt != "" else "?")
		## When title is only the call name, still show a monster name chip when subtitle exists.
		var name_chip := _title_chip(monster_name, rim, true)
		var mhint: String = str(data.get("hint", "")).strip_edges()
		if mhint != "":
			name_chip.mouse_filter = Control.MOUSE_FILTER_PASS
			name_chip.mouse_entered.connect(_on_hint.bind(name_chip, mhint, hl))
			name_chip.mouse_exited.connect(_hide_kw)
		head.add_child(name_chip)
		## Ability chip only when the call name is distinct from the monster title.
		if call_txt != "" and call_txt != monster_name:
			var sid: String = str(data.get("special_id", "")).strip_edges()
			head.add_child(_ability_chip(call_txt, sid))
		var cause: String = str(data.get("cause", "")).strip_edges()
		if cause != "":
			head.add_child(_cause_stamp(cause))
	var kids := VBoxContainer.new()
	kids.add_theme_constant_override("separation", 2)
	kids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kids.set_meta("highlight", hl)
	kids.set_meta("title", str(data.get("title", "")))
	kids.set_meta("card_id", card_id)
	kids.set_meta("entity_kind", "item" if is_item else "monster")
	kids.visible = false
	wrap.add_child(kids)
	p.set_meta("kids", kids)
	p.set_meta("expanded", false)
	p.gui_input.connect(_on_capsule_click.bind(p))
	return p


func _monster_rim(tier: int) -> Color:
	if tier >= 3:
		return RANK_BOSS
	if tier == 2:
		return RANK_ELITE
	return RANK_MINION


func _add_sprite(host: HBoxContainer, ic: Variant, entity: bool = false) -> void:
	var tex: Texture2D = ic as Texture2D if ic is Texture2D else null
	## Never leave a blank that fonts fill with a missing-glyph tofu box.
	if tex == null:
		var fallback := LogChevron.new()
		fallback.nested = true
		fallback.custom_minimum_size = Vector2(22, 22) if entity else Vector2(16, 16)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(fallback)
		return
	## Dec 25: crop transparent padding so entity art reads at capsule size (not a muddy speck).
	if entity:
		tex = _tight_crop(tex)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(28, 28) if entity else Vector2(22, 22)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(pic)


## Prefer the real item/monster PNG; reject SVG / document-style fallbacks for entity rows.
func _entity_tex_for(kind: String, raw: Variant, card_id: String) -> Texture2D:
	if raw is Texture2D and raw != null and not _looks_like_generic_doc(raw as Texture2D):
		return raw as Texture2D
	var id: String = card_id.strip_edges()
	if id == "":
		return null
	if kind == "item":
		if DUNGEON_ART.ITEM_PNG.has(id):
			var ip: String = str(DUNGEON_ART.ITEM_PNG[id])
			if ResourceLoader.exists(ip):
				return load(ip) as Texture2D
		var by_id := "res://assets/dungeon/items/%s.png" % id
		if ResourceLoader.exists(by_id):
			return load(by_id) as Texture2D
	else:
		if DUNGEON_ART.MONSTER_PNG.has(id):
			var mp: String = str(DUNGEON_ART.MONSTER_PNG[id])
			if ResourceLoader.exists(mp):
				return load(mp) as Texture2D
		for stem in [
			"res://assets/dungeon/anim/facing/%s_facing_idle_f0.png" % id,
			"res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id,
			"res://assets/dungeon/extra/%s.png" % id,
		]:
			if ResourceLoader.exists(stem):
				return load(stem) as Texture2D
	return null


func _tight_crop(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	var used: Rect2i = img.get_used_rect()
	if used.size.x < 2 or used.size.y < 2:
		return tex
	## Leave a 1px pad so Nearest upscale keeps the outline.
	used = used.grow(1).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if used.size.x >= img.get_width() - 1 and used.size.y >= img.get_height() - 1:
		return tex
	return ImageTexture.create_from_image(img.get_region(used))


func _looks_like_generic_doc(tex: Texture2D) -> bool:
	## SVG document / sparkles stand-ins are tiny and wrong for capsules.
	if tex == null:
		return true
	var path := ""
	if tex.resource_path != "":
		path = str(tex.resource_path)
	if path.ends_with(".svg"):
		return true
	if path.find("/icons/copy.svg") >= 0 or path.find("/icons/sparkles.svg") >= 0:
		return true
	return false


## Clear event icon when no item/monster sprite applies (Dec 24/25: never a bare document pill).
func _event_icon_for(kind: String) -> Texture2D:
	var path := ""
	match kind:
		"atk", "on_click":
			path = "res://assets/ui/icons/atk_burst_18.png"
		"blk":
			path = "res://assets/ui/icons/pips/pip_block_s24_2x.png"
		"hp":
			path = "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png" if ResourceLoader.exists("res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png") else "res://assets/ui/icons/atk_burst_18.png"
		"on_resolve", "on_spin":
			path = "res://assets/ui/icons/atk_burst_single_s24_2x.png"
		"on_item_use", "keep", "discard":
			## Prefer a clear combat glyph over kw_keep (reads as a generic document blob).
			path = "res://assets/ui/icons/atk_burst_18.png"
		"on_remove_slice", "end":
			path = "res://assets/ui/icons/pips/pip_skull_s24_2x.png"
		"on_draft", "on_place", "on_bribe":
			path = "res://assets/ui/icons/face/bag.png" if ResourceLoader.exists("res://assets/ui/icons/face/bag.png") else "res://assets/ui/icons/atk_burst_18.png"
		_:
			path = "res://assets/ui/icons/atk_burst_18.png"
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _title_chip(name: String, rim: Color, crimson: bool) -> PanelContainer:
	## Monster / item titles: Crimson Pro Bold. Warm gold or rank-tinted rim.
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(rim.r * 0.18, rim.g * 0.16, rim.b * 0.12, 0.92)
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = name
	if crimson:
		GAME_FONTS.dress_card_title(lab, 13)
	else:
		GAME_FONTS.dress_body(lab, 13, true)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _ability_chip(name: String, special_id: String) -> PanelContainer:
	## Option B glowing keyword/ability chip: real per-ability tint, never flat parchment brown.
	var ink: Color = UX.call_color(special_id) if special_id != "" else UX.CALL_ATK
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ink.r, ink.g, ink.b, 0.28)
	sb.border_color = ink
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.shadow_color = Color(ink.r, ink.g, ink.b, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2.ZERO
	chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	## Prefer a keyword icon when the call name maps to a known stem.
	var kid: String = UX.def_id_of(name)
	if kid != "":
		var ip: String = UX.keyword_icon_path(kid)
		if ResourceLoader.exists(ip):
			var tex: Texture2D = load(ip) as Texture2D
			if tex != null:
				var pic := TextureRect.new()
				pic.texture = tex
				pic.custom_minimum_size = Vector2(14, 14)
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(pic)
	var lab := Label.new()
	lab.text = name
	GAME_FONTS.dress_body(lab, 12, true)
	lab.add_theme_color_override("font_color", ink)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lab)
	return chip


## The empty 12px gutter an arrow sits in. Rows without an arrow keep the gutter so
## every sprite in the feed starts at the same x.
func _chevron_slot() -> Control:
	var slot := Control.new()
	slot.name = "ChevronSlot"
	slot.custom_minimum_size = Vector2(12, 12)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return slot


## The capsule that owns a "kids" column (kids -> wrap -> capsule), or null for the feed itself.
func _capsule_of(kids: Node) -> PanelContainer:
	if kids == null or not is_instance_valid(kids) or kids == _col:
		return null
	var wrap: Node = kids.get_parent()
	if wrap == null:
		return null
	var cap: Node = wrap.get_parent()
	if cap is PanelContainer and is_instance_valid(cap) and cap.has_meta("kids"):
		return cap as PanelContainer
	return null


## Detail rows a capsule keeps hidden while collapsed.
func hidden_row_count(p: PanelContainer) -> int:
	if p == null or not is_instance_valid(p) or not p.has_meta("kids"):
		return 0
	var kids: Variant = p.get_meta("kids")
	if not (kids is Node) or not is_instance_valid(kids):
		return 0
	var n := 0
	for ch in (kids as Node).get_children():
		if not ch.is_queued_for_deletion():
			n += 1
	return n


## True when a click on this capsule opens or closes something.
func is_expandable(p: PanelContainer) -> bool:
	return p != null and is_instance_valid(p) and bool(p.get_meta("expandable", false))


## Arrow, hand cursor and click only when the capsule has hidden rows to show.
func _sync_capsule_toggle(p: PanelContainer) -> void:
	if p == null or not is_instance_valid(p):
		return
	var can: bool = hidden_row_count(p) > 0
	p.set_meta("expandable", can)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can else Control.CURSOR_ARROW
	if p.has_meta("chevron"):
		var chev: Variant = p.get_meta("chevron")
		if chev is CanvasItem and is_instance_valid(chev):
			(chev as CanvasItem).visible = can
	if not can and bool(p.get_meta("expanded", false)):
		_set_capsule_expanded(p, false)


func _set_capsule_expanded(p: PanelContainer, on: bool) -> void:
	if p == null or not is_instance_valid(p):
		return
	## Nothing hidden means nothing to open.
	if on and hidden_row_count(p) <= 0:
		on = false
	p.set_meta("expanded", on)
	if p.has_meta("kids"):
		var kids: Variant = p.get_meta("kids")
		if kids is CanvasItem and is_instance_valid(kids):
			(kids as CanvasItem).visible = on
	if p.has_meta("chevron"):
		var chev: Variant = p.get_meta("chevron")
		if chev is LogChevron and is_instance_valid(chev):
			(chev as LogChevron).open = on
			(chev as LogChevron).queue_redraw()
		elif chev is Label and is_instance_valid(chev):
			## Legacy path — prefer ASCII so fonts never paint a missing-glyph box.
			(chev as Label).text = "v" if on else ">"


func _on_capsule_click(event: InputEvent, p: PanelContainer) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			## A capsule with no hidden rows is not a button.
			if not is_expandable(p):
				return
			_set_capsule_expanded(p, not bool(p.get_meta("expanded", false)))
			accept_event()
			_scroll_end()


func _on_capsule_hover(p: PanelContainer, enter: bool) -> void:
	if p == null or not is_instance_valid(p):
		return
	var base: Color = p.get_meta("base_bg", CAPSULE_BG) as Color
	var hover: Color = p.get_meta("hover_bg", CAPSULE_BG_HOVER) as Color
	var rim: Color = p.get_meta("rim", ITEM_GOLD) as Color
	var cur: StyleBoxFlat = p.get_theme_stylebox("panel") as StyleBoxFlat
	if cur == null:
		return
	var sb: StyleBoxFlat = cur.duplicate() as StyleBoxFlat
	sb.bg_color = hover if enter else base
	sb.border_color = rim
	p.add_theme_stylebox_override("panel", sb)


func _used_stamp() -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("E07A3D")
	sb.border_color = Color("100e0c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = "USED"
	GAME_FONTS.dress_body(lab, 11, true)
	lab.add_theme_color_override("font_color", Color("100e0c"))
	lab.add_theme_color_override("font_outline_color", Color("f0e6d8"))
	lab.add_theme_constant_override("outline_size", 2)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _cause_stamp(cause: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var used: bool = cause.to_lower() == "used"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("E07A3D") if used else Color("6EC8E8")
	sb.border_color = Color("100e0c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = cause.to_upper()
	GAME_FONTS.dress_body(lab, 10, true)
	lab.add_theme_color_override("font_color", Color("100e0c"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


## Kept for older selftests / call sites that still look for `_item_chip`.
func _item_chip(name: String, tier: int) -> PanelContainer:
	return _title_chip(name, UX.metal(tier), true)


func _leaf_row(kind: String, msg: String, highlight: Dictionary) -> HBoxContainer:
	if highlight.is_empty():
		var host: VBoxContainer = _host()
		if host.has_meta("highlight") and typeof(host.get_meta("highlight")) == TYPE_DICTIONARY:
			highlight = host.get_meta("highlight")
	var nested: bool = not _stack.is_empty()
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_STOP if not nested else Control.MOUSE_FILTER_PASS
	row.mouse_entered.connect(_on_row_in.bind(highlight))
	if nested:
		var nest := LogChevron.new()
		nest.nested = true
		nest.custom_minimum_size = Vector2(10, 10)
		nest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(nest)
	else:
		## Top-level event: one row, nothing hidden under it, so no arrow and no click.
		## The empty gutter keeps its sprite in line with the capsules.
		row.add_child(_chevron_slot())
		row.set_meta("expandable", false)
	## Prefer the associated item/monster sprite when highlight carries a card_id.
	var leaf_icon: Texture2D = null
	var leaf_entity := false
	var leaf_id: String = str(highlight.get("card_id", "")).strip_edges()
	if leaf_id != "":
		var ekind: String = "item" if highlight.has("item_uid") or kind == "on_item_use" else "monster"
		if _host().has_meta("entity_kind"):
			ekind = str(_host().get_meta("entity_kind"))
		leaf_icon = _entity_tex_for(ekind, null, leaf_id)
		leaf_entity = leaf_icon != null
	if leaf_icon == null:
		leaf_icon = _event_icon_for(kind)
	_add_sprite(row, leaf_icon, leaf_entity)
	var info: Dictionary = TAG.get(kind, TAG["var"])
	var tag: String = str(info.get("tag", ""))
	var tag_hex: String = str(info.get("hex", "#C9A0FF"))
	if tag != "":
		row.add_child(_kind_chip(tag, Color(tag_hex)))
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GAME_FONTS.dress_rtl(body, 12)
	body.add_theme_color_override("default_color", Color("d8cbb8"))
	## Compact skim vs Option A detail: a row nested in a capsule reads as the fuller line.
	var compact_txt: String = _paint(msg)
	var detail_txt: String = compact_txt
	if tag != "" and compact_txt.strip_edges() != "":
		## Detail leads with the event tag in a full sentence when the body is thin.
		var bare: String = _strip_bb(compact_txt).strip_edges()
		if bare.length() <= 18:
			detail_txt = _paint("%s — %s" % [tag, bare])
	body.text = compact_txt
	body.meta_underlined = false
	## Leave room for the brass scrollbar so "Your Block soaks it first" never clips.
	body.add_theme_constant_override("margin_right", 4)
	row.set_meta("compact_text", compact_txt)
	row.set_meta("detail_text", detail_txt)
	if nested:
		## Nested under an expanded capsule = Option A detail sentences.
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.text = detail_txt
		body.clip_contents = false
	else:
		## The whole line is always shown, wrapped. Nothing is hidden, so it never toggles.
		## Never AUTOWRAP_OFF + clip — that was the right-edge "soaks it firs" cut.
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(0, 16)
		body.clip_contents = false
		row.set_meta("expanded", false)
	if str(body.text).find("[url=") >= 0:
		body.mouse_filter = Control.MOUSE_FILTER_PASS
		## Word hover highlights the matching card; the line hover opens the stack.
		UxStyle.wire_stack_highlight(body, _kw_stack)
	else:
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("kw_body", body)
	row.mouse_entered.connect(_on_row_kw.bind(body))
	row.mouse_exited.connect(_on_row_out.bind(body))
	row.add_child(body)
	return row


func _kind_chip(tag: String, ink: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ink.r, ink.g, ink.b, 0.22)
	sb.border_color = ink
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = tag
	GAME_FONTS.dress_body(lab, 11, true)
	lab.add_theme_color_override("font_color", ink)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _web_safe(t: String) -> String:
	t = t.replace(" → ", " to ")
	t = t.replace("→", " to ")
	t = t.replace(" — ", " - ")
	t = t.replace("—", "-")
	t = t.replace("–", "-")
	t = t.replace("−", "-")
	t = t.replace("↳", ">")
	return t


func _paint(raw: String) -> String:
	var t: String = _web_safe(raw.strip_edges())
	## Already painted (color chip and/or keyword icon). Calling again must be a no-op.
	if t == "" or t.find("[color") >= 0 or t.find("[img") >= 0 or t.find("[url=kw:") >= 0:
		return t
	## An item's or monster's name is a name: "Cursed Scroll" is not a curse, so no word
	## inside a name is painted as a keyword. Real curses and keywords still are.
	var name_guard: Dictionary = UX.guard_card_names(t)
	t = str(name_guard["text"])
	t = _color_word(t, "Attack", "#E06C75")
	t = _color_word(t, "HP", "#E8A0A0")
	t = _color_word(t, "Block", "#6BB3D9")
	t = _color_word(t, "Heal", "#7dba7d")
	var out := ""
	var i := 0
	while i < t.length():
		var ch: String = t.substr(i, 1)
		if ch == "+" or ch == "−" or ch == "-":
			var j := i + 1
			while j < t.length() and t.substr(j, 1).is_valid_int():
				j += 1
			if j > i + 1:
				var num: String = t.substr(i, j - i)
				var col := "#7dba7d" if ch == "+" else "#E06C75"
				out += "[color=%s][b]%s[/b][/color]" % [col, num]
				i = j
				continue
		out += ch
		i += 1
	return UX.unguard_card_names(_link_kws(out), name_guard["names"])


func _link_kws(t: String) -> String:
	## Same one keyword list as cards and Nib (KeywordDefs.WORDS). A bare "any" stays plain.
	var rx := RegEx.new()
	if rx.compile("(?i)\\b(%s)\\b" % "|".join(KeywordDefs.words())) != OK:
		return t
	var hits: Array = rx.search_all(t)
	var out := t
	for i in range(hits.size() - 1, -1, -1):
		var m: RegExMatch = hits[i]
		## Never rematch stems inside [img]…[/img] paths (kw_attack.png contains "attack").
		if UX.index_inside_bbcode(t, m.get_start(), m.get_end()):
			continue
		var piece: String = m.get_string()
		var id: String = UX.def_id_of(piece)
		if id == "" or piece.strip_edges().to_lower() == "any":
			continue
		var shown_word: String = piece
		if id == "always":
			shown_word = "Always"
		elif id == "unplayable":
			shown_word = "Unplayable"
		var hex: String = UX.UNPLAYABLE if id == "unplayable" else UX.ALWAYS
		var shown: String = UX.chip_bbcode(shown_word, id, hex, false)
		out = out.substr(0, m.get_start()) + shown + out.substr(m.get_end())
	return out


func _color_word(t: String, word: String, hex: String) -> String:
	var needle: String = word
	## Empty needle: String.find("", i) returns i forever and out grows without bound.
	if needle.is_empty():
		return t
	var i: int = 0
	var out := ""
	while true:
		var at: int = t.to_lower().find(needle.to_lower(), i)
		if at < 0:
			out += t.substr(i)
			break
		out += t.substr(i, at - i)
		var shown: String = t.substr(at, needle.length())
		if word == "Attack":
			out += UX.outline_wrap(hex, "[color=%s][b][img=18x18]res://assets/ui/icons/atk_burst_18.png[/img] %s[/b][/color]" % [hex, shown])
		else:
			out += UX.chip(shown, hex)
		var nxt: int = at + needle.length()
		if nxt <= i:
			break
		i = nxt
	return out


func _on_row_in(highlight: Dictionary) -> void:
	hover_changed.emit(highlight)


func _on_row_kw(body: RichTextLabel) -> void:
	## Hovering a log line shows that line's keyword cards (autoshow stack).
	if body == null or _kw_stack == null or not _kw_stack.has_method("show_for_bbcode"):
		return
	var ids: Array = UX.collect_kw_ids(str(body.text))
	if ids.is_empty():
		return
	_kw_stack.show_ids(ids, body, "log", keyword_tips_delay)


func _on_hint(_ctrl: Control, hint: String, highlight: Dictionary) -> void:
	hover_changed.emit(highlight)
	if _kw_stack != null and _kw_stack.has_method("show_for_bbcode"):
		_kw_stack.show_for_bbcode(hint, _ctrl if _ctrl else self, "log")


## Wave 3 (Nathan, 2026-12-26): keyword cards a long hover on a log line opened are gone
## within a second of the pointer leaving that line. A short fade, never a linger.
const KW_FADE_OUT := 0.2


func _on_row_out(body: RichTextLabel) -> void:
	if _kw_stack == null or not is_instance_valid(_kw_stack) or not _kw_stack.has_method("hide_stack"):
		return
	if _kw_stack.get("_anchor") != body and _kw_stack.get("_pending_anchor") != body:
		return
	_kw_stack.hide_stack(KW_FADE_OUT)


func _hide_kw() -> void:
	if _kw_stack != null and _kw_stack.has_method("hide_stack"):
		_kw_stack.hide_stack(KW_FADE_OUT)


func _process(_delta: float) -> void:
	set_process(false)


func _fit_width() -> void:
	if _fitting or _col == null or not is_instance_valid(_col):
		return
	var bar: VScrollBar = get_v_scroll_bar()
	var gutter: float = 24.0
	if bar != null:
		gutter = maxf(bar.size.x + 8.0, 24.0)
	var w: float = maxf(size.x - gutter, 200.0)
	if absf(_col.custom_minimum_size.x - w) < 2.0:
		return
	_fitting = true
	_col.custom_minimum_size.x = w
	_fitting = false


func _on_leave() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if get_global_rect().has_point(get_global_mouse_position()):
		return
	_hide_kw()
	hover_changed.emit({})


func _mount_hint() -> void:
	if _kw_stack == null or not is_instance_valid(_kw_stack):
		return
	## Prefer Main so log parchment cards are not clipped by the scroll panel.
	var host: Node = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if host == null:
		host = get_parent()
	if host == null:
		return
	if _kw_stack.get_parent() != host:
		if _kw_stack.get_parent() != null:
			_kw_stack.get_parent().remove_child(_kw_stack)
		host.add_child(_kw_stack)
	_kw_stack.top_level = true
	_kw_stack.z_index = 141


func _drop_hint() -> void:
	if _kw_stack == null or not is_instance_valid(_kw_stack):
		return
	## Tip is often reparented onto Main. During SceneTree / Main teardown a
	## synchronous remove_child aborts ("Parent node is busy…") and can SIGABRT
	## headless selftests after they already printed OK. Defer the detach.
	var stack: Node = _kw_stack
	_kw_stack = null
	_kw_tip = null
	var p: Node = stack.get_parent()
	if p != null and p != self:
		p.remove_child.call_deferred(stack)
	stack.queue_free.call_deferred()


func _on_bar_moved(v: float) -> void:
	if _scrolling_us:
		return
	var bar: VScrollBar = get_v_scroll_bar()
	if bar == null:
		return
	_stick_bottom = v >= (bar.max_value - bar.page - 12.0)


func _set_scroll(px: int) -> void:
	var bar: VScrollBar = get_v_scroll_bar()
	if bar == null:
		return
	_scrolling_us = true
	scroll_vertical = clampi(px, 0, int(ceili(maxf(0.0, bar.max_value - bar.page))))
	_scrolling_us = false
	_stick_bottom = float(scroll_vertical) >= (bar.max_value - bar.page - 12.0)


func _scroll_end() -> void:
	if not _stick_bottom:
		return
	await get_tree().process_frame
	if not is_inside_tree() or not _stick_bottom:
		return
	var bar := get_v_scroll_bar()
	if bar == null:
		return
	var target: int = int(ceili(maxf(0.0, bar.max_value - bar.page)))
	# PR-A #38: scroll uses EASE_OUT tween.
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self) or abs(scroll_vertical - target) < 2:
		_set_scroll(target)
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_set_scroll(int(round(v)))
	, float(scroll_vertical), float(target), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The rows as players see them, oldest first: [{"text", "depth", "head"}]. A capsule's
## title is a head row; its nested rows sit one depth deeper. The defeat screen reads this
## so the fight can be read after the blackout. `max_n` > 0 keeps only the newest rows.
func shown_lines(max_n: int = 0) -> Array:
	var out: Array = []
	if _col != null:
		for c in _col.get_children():
			_collect_shown(c, 0, out)
	if max_n > 0 and out.size() > max_n:
		out = out.slice(out.size() - max_n)
	return out


func _collect_shown(n: Node, depth: int, out: Array) -> void:
	if n == null or n.is_queued_for_deletion():
		return
	if n.has_meta("kids"):
		var kids: Variant = n.get_meta("kids")
		if kids is Node and is_instance_valid(kids):
			var title: String = str((kids as Node).get_meta("title", "")).strip_edges()
			if title != "":
				out.append({"text": title, "depth": depth, "head": true})
			for ch in (kids as Node).get_children():
				_collect_shown(ch, depth + 1, out)
		return
	var parts: PackedStringArray = PackedStringArray()
	for ch in n.get_children():
		if ch is Label:
			var t: String = (ch as Label).text.strip_edges()
			## Skip chevrons / nest markers (compact affordances, not log words).
			if t != "" and t != ">" and t != "›" and t != "▸" and t != "▾":
				parts.append(t)
		elif ch is RichTextLabel:
			var b: String = (ch as RichTextLabel).get_parsed_text().strip_edges()
			if b != "":
				parts.append(b)
		elif ch is PanelContainer:
			## Kind / ability chips: read the label inside.
			for nested in ch.get_children():
				if nested is Label:
					var nt: String = (nested as Label).text.strip_edges()
					if nt != "":
						parts.append(nt)
				elif nested is HBoxContainer:
					for nested2 in nested.get_children():
						if nested2 is Label:
							var nt2: String = (nested2 as Label).text.strip_edges()
							if nt2 != "":
								parts.append(nt2)
	if not parts.is_empty():
		out.append({"text": " ".join(parts), "depth": depth, "head": false})


## Drawn expand/nest chevron — never a unicode glyph that falls back to a missing-box tofu.
class LogChevron extends Control:
	var open: bool = false
	var nested: bool = false
	var ink: Color = Color("8a8178")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if custom_minimum_size == Vector2.ZERO:
			custom_minimum_size = Vector2(12, 12)

	func _draw() -> void:
		var s: Vector2 = size
		if s.x < 2.0 or s.y < 2.0:
			s = custom_minimum_size
		var cx: float = s.x * 0.5
		var cy: float = s.y * 0.5
		var pts := PackedVector2Array()
		if nested:
			## Nest marker: a small dot, never an arrow. A row under a capsule does not
			## open, so it must not look like something that does.
			draw_circle(Vector2(cx, cy), 2.0, ink)
			return
		elif open:
			## Open: point down.
			pts.append(Vector2(cx - 4.0, cy - 2.0))
			pts.append(Vector2(cx + 4.0, cy - 2.0))
			pts.append(Vector2(cx, cy + 4.0))
		else:
			## Closed: point right.
			pts.append(Vector2(cx - 2.0, cy - 4.0))
			pts.append(Vector2(cx + 4.0, cy))
			pts.append(Vector2(cx - 2.0, cy + 4.0))
		draw_colored_polygon(pts, ink)
