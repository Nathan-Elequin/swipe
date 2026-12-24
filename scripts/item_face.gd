extends Control
class_name ItemFace
## Hotbar / offer face glyphs. Paths stay on PNG faces; recipes live in main._face_rows.

## Idle hotbar glyphs: 24 → 36 (+50%, #297) → 43 (+20% retune, 2026-11-02). Offer stays 48.
## Four-pip rows (Lucky Nickel, Throwing Knife, Cursed Scroll, Signpost) are
## 4×43+gaps = 178px; the idle face band is ~158px, so those rows shrink to fit.
const SIZE_HOTBAR := 43
const SIZE_OFFER := 48
const SIZE_HOTBAR_MIN := 28
const FONT_HOTBAR := 22
const FONT_OFFER := 22
const FONT_TEXT_HOTBAR := 19
const FONT_TEXT_OFFER := 18
const OUTLINE := Color("100e0c")
const OUTLINE_SIZE := 4
## Keep a couple of pixels inside the gold rim so outlines do not kiss the frame.
const FACE_INSET := 4
## Idle num_host spans the horizontal plate (CARD_W − pads). Used before the first layout pass.
## Was 154 on the old 172px vertical card; 148 matches 156×88 horizontal seats.
const IDLE_FACE_BUDGET := 148.0
## Idle glyph row: 2px between pip icons. A word next to Draw (Move + bag) needs
## about one space so the letters do not sit on the icon.
const GAP_ICON := 2
const GAP_TEXT_ICON := 8
const TINT_BLUE := Color("6bb3d9")
## Positive / reclaim mint — matches Hex@1 / Recycler armed (item_card COL_HEX_GOOD).
const TINT_MINT := Color("5FD3A0")

## Crypt Classic faces under assets/ui/icons/face/ (native 24×24, scaled via TextureRect).
const FACE_DIR := "res://assets/ui/icons/face/"
const PIP_DIR := "res://assets/ui/icons/pips/"

## Shared icons that stay at their existing paths (not redesigned here).
const HEART := preload("res://scripts/ui/hearts.gd").FULL
const BURST := "res://assets/ui/icons/atk_burst_single_s24_2x.png"
## Shark-style looping Attack (starburst + cream loop arrow). Wheel / Take use the same family.
const BURST_LOOP := "res://assets/ui/icons/atk_burst_loop_s24_2x.png"
const SHIELD := "res://assets/ui/icons/pips/pip_block_s24_2x.png"
const SKULL := "res://assets/ui/icons/pips/pip_skull_s24_2x.png"
const SKULL_HP := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
## Outlined + shaded pips from icon-audit drafts (replace flat SVG drop/ban/copy).
const POISON := "res://assets/ui/icons/pips/pip_poison_s24_2x.png"
const BAN := "res://assets/ui/icons/pips/pip_ban_s24_2x.png"
const COPY := "res://assets/ui/icons/pips/pip_copy_s24_2x.png"
## Take-damage OPTION C only (burst inside target corners). Do not ship A/B.
const TAKE_HIT := "res://assets/ui/icons/pips/pip_take_hit_c_s24_2x.png"


static func _is_pip_path(path: String) -> bool:
	return path.find("/pips/pip_") >= 0

static var _cache: Dictionary = {}

var _col: VBoxContainer
## Set by ItemCard.set_showcase — do not guess from host height (idle host expands).
var _offer_mode: bool = false
var _rows_data: Array = []
var _rebuilding: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if _col == null:
		_ensure_col()
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)


func _on_resized() -> void:
	if _rebuilding or _rows_data.is_empty():
		return
	_rebuild_rows()


func set_offer_mode(on: bool) -> void:
	_offer_mode = on


func _ensure_col() -> void:
	if _col != null:
		return
	_col = VBoxContainer.new()
	_col.name = "Rows"
	_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	## Vertically center the glyph row in the leftover band under the item sprite.
	_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_theme_constant_override("separation", 2)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)


## Resolve a face key to a resource path. Accepts bare keys (nw), face_* aliases
## from the rejected SVG set (face_nw), and bagq → question.
static func _path_for(key: String) -> String:
	var k: String = str(key).strip_edges().to_lower()
	if k.begins_with("face_"):
		k = k.substr(5)
	match k:
		"heart", "heart_full", "heal":
			return HEART
		"burst", "atk", "atk_burst", "impact":
			return BURST
		"burst_loop", "impact_loop", "atk_loop", "loop_burst":
			return BURST_LOOP
		"shield", "block", "blk":
			return SHIELD
		"skull", "defeat":
			return SKULL
		"skull_hp":
			return SKULL_HP
		## Poison drop — outlined green pip. Heal stays on HEART above.
		"droplet", "poison", "drop":
			return POISON
		"flask":
			return "res://assets/dungeon/items/poison_flask.png"
		"ban":
			return BAN
		## Silence telegraph (Bola lethal face) — kw chip twin under icons/.
		"silence":
			return "res://assets/ui/icons/silence.png"
		"copy":
			return COPY
		"take_hit", "take_damage", "pip_take_hit":
			return TAKE_HIT
		"bagq", "question", "?":
			return FACE_DIR + "question.png"
		"noflee":
			return FACE_DIR + "flee.png"
		## "draw" / "draw_card" = shared Draw-a-Card glyph (bag.png card+plus).
		"draw", "draw_card", "bag":
			return FACE_DIR + "bag.png"
		"west":
			return FACE_DIR + "east.png"
		"die", "random":
			return FACE_DIR + "random.png"
		## B1-08: Keep is the padlock everywhere (hotbar Breastplate etc.). Old hand/retain glyphs redirect.
		"hand", "retain", "keep":
			return "res://assets/ui/keyword/kw_keep.png"
		"discard", "trash", "bin":
			return "res://assets/ui/keyword/kw_defeated.png" if ResourceLoader.exists("res://assets/ui/keyword/kw_defeated.png") else "res://assets/ui/keyword/kw_keep.png"
		"nw", "ne", "east", "far", "cleave", "spin", "flee", "slash", "swap", \
		"grow", "move_l", "move_r", "move_rand", "target_either", "target_left", "target_right", \
		"when_hurt", "when_move_left", "you", "across", "eject", "fill", \
		"read_atk_right", "read_atk_left", "read_atk_either", "read_atk_across", \
		"read_hp_right", "read_hp_left", "read_hp_either", "read_hp_across", \
		"read_blk_either", "read_blk_across":
			return FACE_DIR + k + ".png"
		_:
			if k.ends_with(".png") or k.ends_with(".svg"):
				return k if k.begins_with("res://") else FACE_DIR + k
			return ""


static func path_for(key: String) -> String:
	return _path_for(key)


static func tex_for(key: String) -> Texture2D:
	var path: String = _path_for(key)
	if path == "":
		return null
	if _cache.has(path):
		return _cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_cache[path] = tex
	return tex


## TextureRect sized for the hotbar (43) or offer card (48), nearest filter.
static func make_icon(key: String, offer: bool = false, px_override: int = 0) -> TextureRect:
	var tr := TextureRect.new()
	var px: int = px_override
	if px <= 0:
		px = SIZE_OFFER if offer else SIZE_HOTBAR
	tr.custom_minimum_size = Vector2(px, px)
	tr.size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.clip_contents = true
	tr.texture = tex_for(key)
	return tr


## Number centered on a face icon. Outline #100e0c, size 4.
static func make_number(text: String, offer: bool = false, font_px: int = 0) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.clip_contents = true
	lab.add_theme_color_override("font_outline_color", OUTLINE)
	lab.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	var fs: int = font_px
	if fs <= 0:
		fs = FONT_OFFER if offer else FONT_HOTBAR
	lab.add_theme_font_size_override("font_size", fs)
	return lab


func _is_offer() -> bool:
	return _offer_mode


## rows: Array of row Arrays; each cell is {_fg} dict {k,t,tint,border,sup,id}.
func set_rows(rows: Array) -> void:
	_rows_data = rows
	_rebuild_rows()


func _rebuild_rows() -> void:
	if _rebuilding:
		return
	_rebuilding = true
	_ensure_col()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	if _rows_data.is_empty():
		_rebuilding = false
		return
	var offer: bool = _is_offer()
	var budget: float = _face_budget()
	for row_v in _rows_data:
		if typeof(row_v) != TYPE_ARRAY:
			continue
		var row: Array = row_v
		var px: int = fitted_icon_px(row, budget, offer)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", _row_gap(row))
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.clip_contents = true
		for cell_v in row:
			if typeof(cell_v) != TYPE_DICTIONARY:
				continue
			var cell: Control = _make_cell(cell_v as Dictionary, offer, px)
			if cell != null:
				h.add_child(cell)
		if h.get_child_count() > 0:
			_col.add_child(h)
	_rebuilding = false


func _face_budget() -> float:
	if size.x > 8.0:
		return maxf(48.0, size.x - float(FACE_INSET))
	if _is_offer():
		return 220.0
	return IDLE_FACE_BUDGET


## Icon edge for one row so the whole recipe stays inside `budget`.
static func fitted_icon_px(row: Array, budget: float, offer: bool = false) -> int:
	var base: int = SIZE_OFFER if offer else SIZE_HOTBAR
	var floor_px: int = 32 if offer else SIZE_HOTBAR_MIN
	var need: float = estimate_row_width(row, base, offer)
	if need <= budget or need <= 1.0:
		return base
	var scaled: int = int(floor(float(base) * (budget / need)))
	return clampi(scaled, floor_px, base)


static func estimate_row_width(row: Array, px: int, offer: bool = false) -> float:
	var n := 0
	var w := 0.0
	var has_text := false
	var has_other := false
	for cell_v in row:
		if typeof(cell_v) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = cell_v
		var k: String = str(g.get("k", ""))
		n += 1
		if k == "text":
			has_text = true
			w += float(_text_cell_width(str(g.get("t", "")), px, offer))
		elif k == "bar" or str(g.get("id", "")) == "bar":
			has_other = true
			w += 6.0
		else:
			has_other = true
			w += float(px)
	if n <= 0:
		return 0.0
	var gap: int = GAP_TEXT_ICON if (has_text and has_other) else GAP_ICON
	return w + float(gap * (n - 1))


static func _text_cell_width(t: String, px: int, offer: bool) -> int:
	var fs: int = FONT_TEXT_OFFER if offer else FONT_TEXT_HOTBAR
	fs = maxi(10, int(round(float(fs) * float(px) / float(SIZE_OFFER if offer else SIZE_HOTBAR))))
	var tw: int = int(ceil(ThemeDB.fallback_font.get_string_size(
		t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs
	).x))
	return maxi(px, tw + OUTLINE_SIZE)


static func _number_font_px(text: String, px: int, offer: bool) -> int:
	var base_fs: int = FONT_OFFER if offer else FONT_HOTBAR
	var fs: int = maxi(10, int(round(float(base_fs) * float(px) / float(SIZE_OFFER if offer else SIZE_HOTBAR))))
	if text == "":
		return fs
	var font: Font = ThemeDB.fallback_font
	while fs > 10:
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + float(OUTLINE_SIZE)
		if tw <= float(px) - 2.0:
			return fs
		fs -= 1
	return fs


func _row_gap(row: Array) -> int:
	var has_text := false
	var has_other := false
	for cell_v in row:
		if typeof(cell_v) != TYPE_DICTIONARY:
			continue
		if str((cell_v as Dictionary).get("k", "")) == "text":
			has_text = true
		else:
			has_other = true
	if has_text and has_other:
		return GAP_TEXT_ICON
	return GAP_ICON


func _make_cell(g: Dictionary, offer: bool, px: int = 0) -> Control:
	var k: String = str(g.get("k", ""))
	var t: String = str(g.get("t", ""))
	var tint: String = str(g.get("tint", ""))
	## border/sup retired for take-damage frame + bleed badge (icon-audit OPTION C / when_hurt).
	var icon_id: String = str(g.get("id", ""))
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.clip_contents = true
	if px <= 0:
		px = SIZE_OFFER if offer else SIZE_HOTBAR

	if k == "bar" or icon_id == "bar":
		var bar := ColorRect.new()
		bar.color = Color("f0e6d8")
		bar.custom_minimum_size = Vector2(2, px)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.custom_minimum_size = Vector2(6, px)
		bar.position = Vector2(2, 0)
		host.add_child(bar)
		return host

	if k == "text":
		var lab := Label.new()
		lab.text = t
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.clip_contents = true
		lab.add_theme_color_override("font_outline_color", OUTLINE)
		lab.add_theme_constant_override("outline_size", OUTLINE_SIZE)
		var fs: int = FONT_TEXT_OFFER if offer else FONT_TEXT_HOTBAR
		fs = maxi(10, int(round(float(fs) * float(px) / float(SIZE_OFFER if offer else SIZE_HOTBAR))))
		lab.add_theme_font_size_override("font_size", fs)
		## length * 9 was narrower than "Move" / "Eject" plus outline, so the
		## word drew on top of the Draw bag. Size from the live font instead.
		var tw: int = int(ceil(ThemeDB.fallback_font.get_string_size(
			t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs
		).x))
		lab.custom_minimum_size = Vector2(maxi(px, tw + OUTLINE_SIZE), px)
		if tint == "blue":
			lab.add_theme_color_override("font_color", TINT_BLUE)
		elif tint == "mint" or tint == "green":
			lab.add_theme_color_override("font_color", TINT_MINT)
		host.custom_minimum_size = lab.custom_minimum_size
		host.add_child(lab)
		lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return host

	var tex_key: String = icon_id
	match k:
		"impact":
			tex_key = "burst"
		"impact_loop":
			tex_key = "burst_loop"
		"shield":
			tex_key = "shield"
		"heart":
			tex_key = "heart"
		"skull":
			tex_key = "skull"
		"drop", "poison":
			tex_key = "poison"
		"take_hit":
			tex_key = "take_hit"
		"icon":
			tex_key = icon_id
		_:
			if tex_key == "":
				tex_key = k

	var icon := make_icon(tex_key, offer, px)
	if tex_key == "west":
		icon.flip_h = true
	host.custom_minimum_size = Vector2(px, px)
	host.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var pip_icon: bool = _is_pip_path(_path_for(tex_key))
	var mint_tint: bool = tint == "mint" or tint == "green"

	if t != "":
		var num_fs: int = _number_font_px(t, px, offer)
		var num := make_number(t, offer, num_fs)
		# Pip art is already colored — skip blue/mint tint on the number sitting on it.
		if tint == "blue" and not pip_icon:
			num.add_theme_color_override("font_color", TINT_BLUE)
		elif mint_tint and not pip_icon:
			num.add_theme_color_override("font_color", TINT_MINT)
			## Recycler armed zero — slightly louder than a normal face pip number.
			if t == "0":
				num.add_theme_font_size_override("font_size", num_fs + 2)
				num.add_theme_constant_override("outline_size", OUTLINE_SIZE + 1)
		## Take-hit C burst center sits a little high-left of the 24px box.
		if tex_key == "take_hit":
			num.offset_left = 1.0
			num.offset_top = -2.0
			num.offset_right = 1.0
			num.offset_bottom = -2.0
		host.add_child(num)

	if tint == "blue" and t == "" and not pip_icon:
		icon.modulate = TINT_BLUE
	elif mint_tint and not pip_icon:
		## Recycle arrows around the zero read mint with the plate glow.
		icon.modulate = TINT_MINT

	return host
