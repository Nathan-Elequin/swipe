extends RefCounted
class_name UxStyle
## Shared combat chrome. Chips, plates, and kind colors — not player copy.

const COPY := preload("res://scripts/player_copy.gd")
const KeywordDefs := preload("res://scripts/keyword_defs.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")

const INK := Color("f4ede3")
const INK_DIM := Color("c9b9a8")
const INK_OUT := Color("100e0c")
const GOLD := Color("e8c36a")
const GOLD_DIM := Color("c4a574")
const METAL_BRONZE := Color("c08050")
const METAL_SILVER := Color("c5cdd8")
const METAL_GOLD := Color("e8c36a")


static func nine_patch(path: String, ml: float, mt: float, mr: float, mb: float, cl: float, ct: float, cr: float, cb: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	if ResourceLoader.exists(path):
		sb.texture = load(path)
	sb.texture_margin_left = ml
	sb.texture_margin_top = mt
	sb.texture_margin_right = mr
	sb.texture_margin_bottom = mb
	sb.content_margin_left = cl
	sb.content_margin_top = ct
	sb.content_margin_right = cr
	sb.content_margin_bottom = cb
	return sb


static func oak_panel(gold: bool = false, content: float = 26.0) -> StyleBoxTexture:
	var path := "res://assets/dungeon/ui/panel_beigeLight.png" if gold else "res://assets/dungeon/ui/panel_brown.png"
	return nine_patch(path, 14, 12, 14, 14, content, content, content, content)


static func plate_inset(tier: int = 0) -> StyleBoxTexture:
	var path := "res://assets/dungeon/ui/panelInset_brown.png"
	if tier >= 3:
		path = "res://assets/dungeon/ui/panelInset_blue.png"
	elif tier == 2:
		path = "res://assets/dungeon/ui/panelInset_beige.png"
	return nine_patch(path, 10, 10, 10, 10, 20, 16, 20, 16)


static func long_button(kind: String = "brown", pressed: bool = false) -> StyleBoxTexture:
	var name := "buttonLong_%s_pressed.png" % kind if pressed else "buttonLong_%s.png" % kind
	var path := "res://assets/dungeon/ui/%s" % name
	var top: float = 10.0
	var bot: float = 12.0
	return nine_patch(path, 20, top, 20, bot, 20, 10, 20, 10)


static func title_button_style(pressed: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("2a1c14") if pressed else Color("1c140e")
	s.border_color = Color("e8c36a")
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


static func dress_small_button(b: Button, width: float = 0.0) -> void:
	if b == null:
		return
	## Cause 9: readable floor on compact Settings / Feedback-style chips.
	const LEG := preload("res://scripts/ui/text_legibility.gd")
	b.custom_minimum_size = Vector2(width, 40)
	b.add_theme_font_size_override("font_size", LEG.FLOOR_BUTTON)
	b.add_theme_color_override("font_color", LEG.LIGHT_INK)
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", LEG.LIGHT_INK_GOLD)
	b.add_theme_color_override("font_outline_color", LEG.OUTLINE)
	b.add_theme_constant_override("outline_size", 2)
	var up := title_button_style(false)
	up.set_border_width_all(2)
	up.set_corner_radius_all(8)
	up.content_margin_left = 12
	up.content_margin_right = 12
	up.content_margin_top = 6
	up.content_margin_bottom = 6
	var hover := up.duplicate() as StyleBoxFlat
	hover.bg_color = Color("2a1c14")
	var down := title_button_style(true)
	down.set_border_width_all(2)
	down.set_corner_radius_all(8)
	down.content_margin_left = 12
	down.content_margin_right = 12
	down.content_margin_top = 6
	down.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", down)
	JuiceUi.hook_button(b)


static func dress_title_button(b: Button, width: float = 0.0) -> void:
	if b == null:
		return
	b.custom_minimum_size = Vector2(width, 52)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color("f8f2ea"))
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", Color("e8c36a"))
	b.add_theme_color_override("font_outline_color", Color("100e0c"))
	b.add_theme_constant_override("outline_size", 4)
	var up := title_button_style(false)
	var hover := title_button_style(false)
	hover.bg_color = Color("2a1c14")
	var down := title_button_style(true)
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", down)
	JuiceUi.hook_button(b)


## Same metals the item rims use. T1 bronze, T2 silver, T3 gold (art only — never show metal words).
static func metal(tier: int) -> Color:
	if tier >= 3:
		return METAL_GOLD
	if tier == 2:
		return METAL_SILVER
	return METAL_BRONZE


static func metal_wedge(tier: int) -> Color:
	if tier >= 3:
		return Color("6e5418")
	if tier == 2:
		return Color("4a5560")
	return Color("6a3e24")


static func metal_well(tier: int) -> Color:
	if tier >= 3:
		return Color("2a1c08")
	if tier == 2:
		return Color("14161a")
	return Color("24160e")


static func metal_chip(tier: int) -> Color:
	if tier >= 3:
		return Color("1c1408e8")
	if tier == 2:
		return Color("101418e8")
	return Color("1a100ce8")


static func metal_ink(tier: int) -> Color:
	if tier >= 3:
		return Color("ffe9a8")
	if tier == 2:
		return Color("eef2f8")
	return Color("f3d2b0")


static func metal_call(tier: int) -> Color:
	if tier >= 3:
		return Color("e8c36a")
	if tier == 2:
		return Color("c5cdd8")
	return Color("e0b090")


## Rounded square used for monster portraits. `rad` is half the box.
static func round_plate(center: Vector2, rad: float) -> PackedVector2Array:
	var hw: float = rad
	var hh: float = rad * 0.92
	var cr: float = minf(hw, hh) * 0.42
	var pts := PackedVector2Array()
	var ccs := PackedVector2Array([
		center + Vector2(hw - cr, -hh + cr),
		center + Vector2(hw - cr, hh - cr),
		center + Vector2(-hw + cr, hh - cr),
		center + Vector2(-hw + cr, -hh + cr),
	])
	var a0s := PackedFloat32Array([-PI * 0.5, 0.0, PI * 0.5, PI])
	var a1s := PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5])
	for i in 4:
		for k in 7:
			var a: float = lerpf(a0s[i], a1s[i], float(k) / 6.0)
			pts.append(ccs[i] + Vector2.from_angle(a) * cr)
	return pts


const SQUIRCLE_PNG := {
	1: "res://assets/ui/wheel/squircle_t1.png",
	2: "res://assets/ui/wheel/squircle_t2.png",
	3: "res://assets/ui/wheel/squircle_t3.png",
}
const INSPECT_SQUIRCLE_PNG := {
	1: "res://assets/ui/inspect/squircle_t1.png",
	2: "res://assets/ui/inspect/squircle_t2.png",
	3: "res://assets/ui/inspect/squircle_t3.png",
}
static var _squircle_tex: Dictionary = {}
static var _inspect_squircle_tex: Dictionary = {}


static func squircle_tex(tier: int, inspect: bool = false) -> Texture2D:
	var t: int = clampi(tier, 1, 3)
	var cache: Dictionary = _inspect_squircle_tex if inspect else _squircle_tex
	if cache.has(t):
		return cache[t]
	var table: Dictionary = INSPECT_SQUIRCLE_PNG if inspect else SQUIRCLE_PNG
	var path: String = str(table.get(t, ""))
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and inspect:
		tex = squircle_tex(t, false)
	cache[t] = tex
	return tex


## Code stand-in until Pixel's squircle PNGs land. Uses today's metals; Pixel picks brown / blue / deep red.
## Hornet ×2 / Shambling ∞ / Shark ↻ capsule. Shared by the wheel and the intent plate.
static func draw_multi_tag(ci: CanvasItem, mark: Vector2, tag: String, font: Font) -> void:
	if ci == null or font == null:
		return
	var badge := Rect2(mark - Vector2(16.0, 8.0), Vector2(32.0, 16.0))
	ci.draw_rect(badge, Color("1c120ce8"), true)
	ci.draw_rect(badge, Color("e8c36a"), false, 1.5)
	var fs: int = 12
	var col := Color("e8c36a")
	var outline := Color("1c120c")
	var tsz: Vector2 = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p: Vector2 = mark + Vector2(-tsz.x * 0.5, 4.0)
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			ci.draw_string(font, p + Vector2(ox, oy), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline)
	ci.draw_string(font, p, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func draw_squircle(ci: CanvasItem, center: Vector2, rad: float, tier: int, fill: Color, rim: Color, rim_w: float, inspect: bool = false) -> void:
	if ci == null or rad < 2.0:
		return
	var tex: Texture2D = squircle_tex(tier, inspect)
	if tex != null:
		var hh: float = rad * 0.92
		var box := Rect2(center - Vector2(rad, hh), Vector2(rad * 2.0, hh * 2.0))
		ci.draw_texture_rect(tex, box, false)
		return
	var pts: PackedVector2Array = round_plate(center, rad)
	if pts.size() < 3:
		return
	ci.draw_colored_polygon(pts, fill)
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, rim, rim_w, true)


const CALL_ATK := Color("e07040")
const CALL_HP := Color("e05050")
const CALL_VAR := Color("c9a0ff")
const CALL_STEEL := Color("c5cdd8")
const CALL_INK := Color("f0e6d8")
const PLATE := Color("1a1410f6")
const WELL := Color("0c0908")
## Wave 2 Priority 1 Option B keyword chip colours.
const ATK := "#E07040" ## Attack — orange
const HP := "#E05050" ## HP — red
const BLK := "#5BA4D9" ## Block — blue
const VAR := "#A070E0" ## Defeat — purple
const SPIN := "#3ECFCF" ## Spin — cyan
const HEAL := "#8FD18F"
const ALWAYS := "#E8C36A" ## Kept / gold
const ITEM_NAME := "#E8C36A" ## Item names — warm gold (bold, no underline)
const UNPLAYABLE := "#C8C2BA"


## Same color the wheel uses for a monster's call name (the subtitle under the name).
static func call_color(special_id: String) -> Color:
	match special_id:
		"item_atk", "two_items", "gift", "eat_item", "petrify", "petrify_gaze", "freeze", "freeze_gaze", "no_keep", "item_swings", "hunter_mark", "bear_trap", "wickrise", "fair_trade", "gift_shield", "gift_bounty", "insure", "triple_threat", "hunger_pains", "dance_swap", "hatch", "rebirth", "adaptation", "fairy_dust", "fairy_bottle", "cats_eye", "toxic_skin", "rust", "decay":
			return GOLD
		"no_atk_dmg", "double_hit", "self_deconstruct", "atk_spin", "copy_atk", "buff_atk", "pierce", "thorns", "queen_hits", "interrupt", "even_twice", "left_atk", "pass_right", "coward", "blood_thresh", "conductive", "winded", "hungry_heads":
			return CALL_ATK
		"last_hp", "buff_hp", "undying", "hp_spin", "pack_hp", "leech_lowest", "one_chip", "headstrong", "take_instead", "blood_pact", "three_hp", "cultivator", "lifelink":
			return CALL_HP
		"kill_scale", "atk_eq_hp":
			return CALL_VAR
		"split_t2", "synchronize":
			return CALL_STEEL
		_:
			return CALL_INK


static func call_hex(special_id: String) -> String:
	return "#%s" % call_color(special_id).to_html(false)


static func call_bb(text: String, special_id: String) -> String:
	var shown: String = text.strip_edges()
	if shown == "":
		return ""
	return "[color=%s]%s[/color]" % [call_hex(special_id), shown]


static func chip(text: String, ink_hex: String) -> String:
	var shown: String = text.strip_edges()
	if shown == "":
		return ""
	var hex: String = ink_hex.strip_edges()
	if hex == "":
		hex = "#E8C36A"
	## Colored word on the same baseline. No box, no padding — those overflow the line.
	## Dark edge on light keyword ink (parchment and green). Cream edge on dark ink.
	return outline_wrap(hex, "[color=%s][b]%s[/b][/color]" % [hex, shown])


## 2px edge. Width matches design/visual tokens outline "call". Does not change the ink role.
static func keyword_outline_for(hex: String) -> String:
	var c := Color(hex if hex.begins_with("#") else "#E8C36A")
	var luma: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	if luma < 0.45:
		return "#f4ede3"
	return "#100e0c"


static func outline_wrap(hex: String, inner: String) -> String:
	var edge: String = keyword_outline_for(hex)
	return "[outline_size=2][outline_color=%s]%s[/outline_color][/outline_size]" % [edge, inner]


## Baked [color] tags (tutorial lines Jam already colored) get the same edge.
## Skip text that chip() already outlined.
static func outline_loose_colors(bb: String) -> String:
	if bb.find("[color=") < 0 or bb.find("[outline_size") >= 0:
		return bb
	var rx := RegEx.new()
	if rx.compile("\\[color=(#[0-9A-Fa-f]{3,8})\\]") != OK:
		return bb
	var hits: Array = rx.search_all(bb)
	var out := bb
	for i in range(hits.size() - 1, -1, -1):
		var m: RegExMatch = hits[i]
		var hex: String = m.get_string(1)
		var open: String = "[outline_size=2][outline_color=%s][color=%s]" % [keyword_outline_for(hex), hex]
		out = out.substr(0, m.get_start()) + open + out.substr(m.get_end())
	return out.replace("[/color]", "[/color][/outline_color][/outline_size]")


## Family id for tutorial allow-lists. Empty means not a keyword stem.
static func keyword_family(low: String) -> String:
	var piece: String = low.strip_edges().to_lower()
	if piece == "":
		return ""
	var id: String = def_id_of(piece)
	if id != "":
		return id
	if piece.begins_with("attack") or piece == "atk":
		return "attack"
	if piece.begins_with("block") or piece.begins_with("defend") or piece == "blk":
		return "block"
	if piece.begins_with("heal"):
		return "heal"
	if piece == "hp":
		return "hp"
	if piece == "keep":
		return "keep"
	if piece.begins_with("lose") or piece == "lost" or piece == "losing":
		return "lose"
	if piece == "facing":
		return "facing"
	if piece == "immediately":
		return "immediately"
	if piece.begins_with("thorn"):
		return "thorn"
	if piece.begins_with("bleed") or piece == "bled":
		return "bleed"
	if piece == "safe":
		return "safe"
	return ""


static func def_id_of(piece: String) -> String:
	## One keyword list for cards, Nib, the tutorial and the log: KeywordDefs.WORDS.
	var low: String = piece.strip_edges().to_lower()
	## Phoenix has no keyword-defs row; its hover is the monster callout.
	if low == "phoenix egg":
		return "phoenix_egg"
	if low == "phoenix":
		return "phoenix"
	return KeywordDefs.id_of_word(low)


static func def_of(id: String) -> String:
	## Bodies live in data/keyword-defs.json (KeywordDefs). Hot-reloads on mtime.
	return KeywordDefs.def_of(id)


static func paper_ink_for(id: String, dark_hex: String) -> String:
	## Talk-paper inks (panel_beige). Defeat family / unplayable / gold defaults.
	var kid: String = id.strip_edges().to_lower()
	if kid == "unplayable":
		return "#5A564E"
	if kid == "defeated" or kid.begins_with("defeat"):
		return "#4E1C86"
	if dark_hex == VAR or kid.find("defeat") >= 0:
		return "#4E1C86"
	return "#6A3C00"


static func keyword_icon_path(id: String) -> String:
	## Option B chip icons. HP is not a KeywordDefs row; use the outlined heart stem.
	var kid: String = id.strip_edges().to_lower()
	if kid == "hp":
		return "res://assets/ui/keyword/kw_hp.png"
	if kid == "defeated" or kid.begins_with("defeat"):
		return "res://assets/ui/keyword/kw_defeated.png"
	if kid == "keep" or kid == "kept":
		return "res://assets/ui/keyword/kw_keep.png"
	return KeywordDefs.icon_path(kid)


## Core combat / keep words always get Option B chip paint even when KeywordDefs
## has player_show false or an empty tip body (Attack / Block have no hover card).
static func _option_b_paint_id(id: String) -> bool:
	var kid: String = id.strip_edges().to_lower()
	return kid in ["hp", "attack", "block", "spin", "keep", "defeated"]


## Back-compat alias used by older selftests / call sites.
static func _option_a_paint_id(id: String) -> bool:
	return _option_b_paint_id(id)


static func chip_bbcode(word: String, id: String, ink_hex: String, paper: bool = false, with_icon: bool = true) -> String:
	## Keyword chip (Option B): outlined icon + bold coloured word. No box behind it.
	## Hover stays on [url] when the tip body exists; no underline on the chip.
	## Idempotent + path-leak safe (PR #897): never put res:// into the visible [b] word.
	var kid: String = id.strip_edges().to_lower()
	if kid == "":
		return word
	var tip_ok: bool = kid == "hp" or KeywordDefs.player_shows(kid)
	if not tip_ok and not _option_b_paint_id(kid):
		return word.strip_edges()
	var ink: String = ink_hex.strip_edges()
	if ink == "":
		ink = ALWAYS
	if paper:
		ink = paper_ink_for(kid, ink)
	## Never let a leaked res:// path become the visible keyword label.
	var word_shown: String = _plain_chip_word(word, word)
	if word_shown == "":
		word_shown = word.strip_edges()
	## Same bold+color wrap Attack/HP use via chip(); keep ink, drop underline.
	var word_bb: String = "[color=%s][b]%s[/b][/color]" % [ink, word_shown]
	var url_id: String = kid if kid != "hp" else "hp"
	var icon: String = ""
	var tex_ok := false
	if with_icon:
		icon = keyword_icon_path(kid)
		## ResourceLoader.exists can be true from a stale .import while .ctex failed —
		## only emit [img] when load() actually returns a texture (broken imgs blank the row).
		tex_ok = ResourceLoader.exists(icon) and (load(icon) as Texture2D) != null
	const LEG := preload("res://scripts/ui/text_legibility.gd")
	var inner: String = word_bb
	if with_icon and tex_ok:
		## B1-06: non-breaking space so the icon never wraps away from its keyword.
		inner = "[img=20x20 valign=center,center]%s[/img]%s%s" % [icon, LEG.NBSP, word_bb]
	## Wave 3 (Nathan, 2026-12-26): no tinted highlight box behind a keyword, anywhere.
	## The icon and the coloured bold word are the whole chip. This is the one place every
	## card, tooltip, log line and description gets its keyword paint from.
	var painted: String = inner
	## No tip body → paint only (Attack / Block / HP). Tip body → wrap [url] for hover.
	if not tip_ok or kid == "hp":
		return painted
	return "[url=kw:%s underline=never]%s[/url]" % [url_id, painted]


## Recover the human keyword label from a chip or plain token.
## Strips BBCode tags and any leaked res:// asset paths (from a prior [img] body).
static func _plain_chip_word(shown: String, piece: String) -> String:
	var word: String = shown
	var rx := RegEx.new()
	if rx.compile("\\[/?[^\\]]+\\]") == OK:
		word = rx.sub(shown, "", true)
	if rx.compile("res://\\S+") == OK:
		word = rx.sub(word, "", true)
	word = word.replace("\u00A0", " ").strip_edges()
	while word.find("  ") >= 0:
		word = word.replace("  ", " ")
	word = word.strip_edges()
	if word == "":
		word = piece.strip_edges()
	return word


## True when [start, end) sits inside a BBCode tag or [img]/[url] body.
## Painters must skip these spans so a second pass never rematches kw_attack.png.
static func index_inside_bbcode(t: String, start: int, end: int = -1) -> bool:
	var stop: int = end if end >= 0 else start
	if t == "" or start < 0 or start > t.length():
		return false
	## Open `[`…`]` tag name/attrs covering this index.
	var last_open: int = t.rfind("[", start)
	var last_close: int = t.rfind("]", start)
	if last_open > last_close:
		return true
	## Content of paired tags whose bodies are paths / nested markup.
	var i: int = 0
	while i < t.length() and i <= start:
		if t.substr(i, 1) != "[":
			i += 1
			continue
		var close: int = t.find("]", i)
		if close < 0:
			return true
		var tag: String = t.substr(i + 1, close - i - 1)
		var name: String = tag.split(" ")[0].split("=")[0].to_lower()
		if name.begins_with("/"):
			i = close + 1
			continue
		## Protect img/url bodies (paths) and bgcolor chip interiors from rematch.
		if name == "img" or name == "url" or name == "bgcolor":
			var end_tag: String = "[/%s]" % name
			var end_at: int = t.findn(end_tag, close + 1)
			if end_at < 0:
				## Unclosed content tag — treat the rest as protected.
				return start >= i
			var span_end: int = end_at + end_tag.length()
			if start >= i and stop <= span_end:
				return true
			if start >= i and start < span_end:
				return true
			i = span_end
			continue
		i = close + 1
	return false


static func with_def_link(shown: String, piece: String, ink_hex: String = "", paper: bool = false, with_icon: bool = true) -> String:
	var id: String = def_id_of(piece)
	if id == "":
		return shown
	## Already a keyword chip (url tip, icon, and/or bgcolor). Strictly idempotent — never rebuild.
	if shown.find("[url=") >= 0 or shown.find("[img=") >= 0 or shown.find("[bgcolor=") >= 0:
		return shown
	## When paint already wrapped via chip_bbcode, shown is plain or old chip — rebuild.
	var word: String = _plain_chip_word(shown, piece)
	var ink: String = ink_hex
	if ink == "":
		ink = ALWAYS if id != "unplayable" else UNPLAYABLE
	## Option B combat words still paint when KeywordDefs hides the tip card.
	if not KeywordDefs.player_shows(id) and not _option_b_paint_id(id):
		return shown
	return chip_bbcode(word, id, ink, paper, with_icon)


static func collect_kw_ids(text: String) -> Array:
	## Deduplicated keyword ids in order of appearance from [url=kw:…] chips.
	var out: Array = []
	var seen: Dictionary = {}
	var raw: String = text
	if raw == "":
		return out
	var rx := RegEx.new()
	if rx.compile("\\[url=kw:([a-z0-9_]+)") != OK:
		return out
	for m in rx.search_all(raw):
		var kid: String = str(m.get_string(1)).strip_edges().to_lower()
		if kid == "" or seen.has(kid):
			continue
		if not KeywordDefs.player_shows(kid):
			continue
		seen[kid] = true
		out.append(kid)
	return out


static func wire_def_hover(rtl: RichTextLabel, tip: Node, anchor: Control = null) -> void:
	## Legacy single-card hover (tutorial talk, speech, wheel pips, F1 editor).
	## Inspect plates use wire_stack_highlight + KeywordStack autoshow instead.
	if rtl == null or tip == null:
		return
	rtl.bbcode_enabled = true
	rtl.meta_underlined = false
	if not rtl.meta_hover_started.is_connected(_on_def_hover.bind(tip, anchor)):
		rtl.meta_hover_started.connect(_on_def_hover.bind(tip, anchor))
	if not rtl.meta_hover_ended.is_connected(_on_def_unhover.bind(tip, anchor)):
		rtl.meta_hover_ended.connect(_on_def_unhover.bind(tip, anchor))
	if not rtl.meta_clicked.is_connected(_on_def_click.bind(tip, anchor)):
		rtl.meta_clicked.connect(_on_def_click.bind(tip, anchor))


static func wire_stack_highlight(rtl: RichTextLabel, stack: Node) -> void:
	## Optional: hovering a chip word highlights its matching card in the autoshow stack.
	if rtl == null or stack == null:
		return
	rtl.bbcode_enabled = true
	rtl.meta_underlined = false
	if not rtl.meta_hover_started.is_connected(_on_stack_highlight.bind(stack)):
		rtl.meta_hover_started.connect(_on_stack_highlight.bind(stack))
	if not rtl.meta_hover_ended.is_connected(_on_stack_unhighlight.bind(stack)):
		rtl.meta_hover_ended.connect(_on_stack_unhighlight.bind(stack))


static func _on_stack_highlight(meta: Variant, stack: Node) -> void:
	if stack == null or not stack.has_method("highlight_id"):
		return
	var id: String = str(meta).trim_prefix("kw:")
	stack.highlight_id(id)


static func _on_stack_unhighlight(_meta: Variant, stack: Node) -> void:
	if stack != null and stack.has_method("clear_highlight"):
		stack.clear_highlight()


## Object.get() returns null when the property is missing. Godot 4.7 has no
## bool(null) constructor, so missing flags must compare to true.
static func _flag(v: Variant) -> bool:
	return v == true


static func _on_def_hover(meta: Variant, tip: Node, anchor: Control = null) -> void:
	if tip == null:
		return
	## KeywordStack: highlight only (autoshow already open).
	if tip.has_method("highlight_id") and tip.has_method("is_showing"):
		_on_stack_highlight(meta, tip)
		return
	## Pinned card owns the surface — other chip hovers do nothing.
	if _flag(tip.get("_pinned")):
		return
	if tip.has_method("_is_other_pinned") and _flag(tip.call("_is_other_pinned")):
		return
	var id: String = str(meta).trim_prefix("kw:")
	if id != "phoenix" and id != "phoenix_egg" and not KeywordDefs.player_shows(id):
		return
	## Phoenix still uses callout pack text on the parchment (no keyword-defs row).
	if id == "phoenix" or id == "phoenix_egg":
		var main: Node = tip.get_tree().root.get_node_or_null("Main")
		if main != null and main.has_method("keyword_monster_callout") and tip.has_method("show_callout"):
			tip.show_callout(main.keyword_monster_callout(id), anchor, id)
			return
	## Wave 3: every keyword opens the same way, seen before or not: a long hover, the
	## quick gold blink, then the card. No separate first-sighting show that lingers.
	if tip.has_method("show_def_hover"):
		tip.show_def_hover(def_of(id), anchor, id)
	elif tip.has_method("show_def"):
		tip.show_def(def_of(id), anchor, id)


static func _on_def_unhover(_meta: Variant, tip: Node, anchor: Control = null) -> void:
	if tip != null and tip.has_method("clear_highlight") and tip.has_method("is_showing"):
		tip.clear_highlight()
		return
	if tip != null and _flag(tip.get("_pinned")):
		return
	## Only the card that is itself showing a first sighting waits for the player. (The
	## flag is shared by every card, so asking it alone left unrelated cards up for good.)
	if tip != null and tip.has_method("is_teaching") and tip.is_teaching():
		return
	if anchor != null and _flag(anchor.get("_pin_always")) and anchor.has_method("pin_always_def"):
		anchor.pin_always_def()
		return
	## Wave 3: gone within a second of the pointer leaving the keyword (a short fade).
	if tip != null and tip.has_method("fade_def"):
		tip.fade_def()
	elif tip != null and tip.has_method("hide_def"):
		tip.hide_def()


static func _on_def_click(meta: Variant, tip: Node, anchor: Control = null) -> void:
	if tip == null:
		return
	## Stack autoshow: click is a no-op (pin removed for inspect plates).
	if tip.has_method("highlight_id") and tip.has_method("is_showing"):
		_on_stack_highlight(meta, tip)
		return
	var id: String = str(meta).trim_prefix("kw:")
	if tip.has_method("pin_def"):
		tip.pin_def(def_of(id), anchor, id)
		return
	if tip.has_method("show_def"):
		tip.show_def(def_of(id), anchor, id)


## Hairline outline + tiny drop shadow on cream talk paper. Keep this thin — 15px blobs at 3+.
static func ink_on_paper(node: Control, outline: int = 1) -> void:
	if node == null:
		return
	node.add_theme_color_override("font_outline_color", Color("2a1c12"))
	node.add_theme_constant_override("outline_size", outline)
	node.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.03, 0.28))
	node.add_theme_constant_override("shadow_offset_x", 0)
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.add_theme_constant_override("shadow_outline_size", 0)


static func kind_hex(kind: String) -> String:
	var k: String = kind.to_upper()
	if k == "BLK" or k.begins_with("BLK"):
		return BLK
	if k == "HEAL" or k.contains("HEAL"):
		return HEAL
	if k == "DEFEAT" or k == "FANGS":
		return VAR
	if k == "ATK" or k.contains("ATK"):
		return ATK
	return "#E8C36A"


static func kind_color(kind: String) -> Color:
	return Color(kind_hex(kind))


## Authorable item-card fill. Empty / "auto" keeps the old ops guess.
static func card_color_opts() -> Array:
	return [
		{"id": "auto", "label": "Auto"},
		{"id": "atk", "label": "Attack"},
		{"id": "blk", "label": "Block"},
		{"id": "heal", "label": "Heal"},
		{"id": "defeat", "label": "Defeat"},
		{"id": "utility", "label": "Utility"},
		{"id": "smoke", "label": "Smoke"},
		{"id": "chaos", "label": "Chaos"},
		{"id": "egg", "label": "Egg"},
		{"id": "token", "label": "Token"},
		{"id": "yellow", "label": "Yellow"},
	]


static func card_color_id(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower()
	if s == "" or s == "auto":
		return "auto"
	for o in card_color_opts():
		if str(o["id"]) == s or str(o["label"]) == raw.strip_edges():
			return str(o["id"])
	return "auto"


static func card_color_fill(id: String) -> Color:
	match card_color_id(id):
		"atk":
			return Color("5c2626")
		"blk":
			return Color("1c3d52")
		"heal":
			return Color("243a22")
		"defeat":
			return Color("3a2450")
		"utility":
			return Color("4a3d14")
		"smoke":
			return Color("3a2a38")
		"chaos":
			return Color("3a1460")
		"egg":
			return Color("070605")
		"token":
			return Color("1a1412")
		"yellow":
			return Color("4a3d14")
		_:
			return Color(0, 0, 0, 0)


static func card_color_ink(id: String) -> Color:
	return Color("1c120c") if card_color_id(id) == "auto" else Color("f4ede3")


static func card_color_swatch(id: String, w: int = 28, h: int = 16) -> Texture2D:
	var fill: Color = card_color_fill(id)
	if fill.a < 0.08:
		fill = Color("e4d4c0")
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	var rim := Color("c4a574")
	for x in w:
		img.set_pixel(x, 0, rim)
		img.set_pixel(x, h - 1, rim)
	for y in h:
		img.set_pixel(0, y, rim)
		img.set_pixel(w - 1, y, rim)
	return ImageTexture.create_from_image(img)


static func paint_color_pick(e: OptionButton) -> void:
	if e == null:
		return
	for i in e.item_count:
		e.set_item_icon(i, card_color_swatch(str(e.get_item_metadata(i)), 40, 18))
	var sel := "auto"
	if e.selected >= 0:
		sel = str(e.get_item_metadata(e.selected))
	var face: Color = card_color_fill(sel)
	var face_ink: Color = card_color_ink(sel)
	if face.a < 0.08:
		face = Color("e4d4c0")
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = face.lightened(0.08)
	e.add_theme_stylebox_override("normal", sb)
	e.add_theme_stylebox_override("hover", hover)
	e.add_theme_stylebox_override("pressed", sb)
	e.add_theme_stylebox_override("focus", hover)
	e.add_theme_color_override("font_color", face_ink)
	e.add_theme_color_override("font_hover_color", face_ink)
	e.add_theme_color_override("font_pressed_color", face_ink)
	e.add_theme_color_override("font_focus_color", face_ink)


static func card_color_family(id: String) -> String:
	match card_color_id(id):
		"atk", "utility":
			return "ATK"
		"blk":
			return "BLK"
		"heal":
			return "HEAL"
		"defeat":
			return "DEFEAT"
		"smoke":
			return "SMOKE"
		"chaos":
			return "SKIP"
		"egg":
			return "ATK"
		"token":
			return "ATK"
		"yellow":
			return "ATK"
		_:
			return ""


static func plate() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PLATE
	sb.border_color = GOLD_DIM
	sb.border_width_left = 3
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.05, 0.03, 0.02, 0.55)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func well() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WELL
	sb.border_color = Color("3a3228")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 4
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func legend_bb() -> String:
	return "%s  %s  %s  %s" % [chip("Attack", ATK), chip("Block", BLK), chip("HP", HP), chip("Defeat", VAR)]


static func paint_stems(extra: PackedStringArray) -> PackedStringArray:
	## Single words a painter colors: every keyword form, then the painter's own extras.
	var out: PackedStringArray = KeywordDefs.single_words()
	for w in extra:
		if not out.has(w):
			out.append(w)
	return out


static func add_keyword_phrases(phrases: Array, gold: String) -> void:
	## Two-word keyword forms ("fully blocking", "bear trap"), longest first, in gold.
	var have: Dictionary = {}
	for p in phrases:
		have[str(p[0])] = true
	for ph in KeywordDefs.phrases():
		if not have.has(ph):
			phrases.append([ph, gold])


static func paint(raw: String, colored: bool = true, num_hex: String = "#E07A7A", output_kind: String = "", formula: bool = false, prose: bool = false, keyword_limit: bool = false, keyword_ids: PackedStringArray = PackedStringArray(), keyword_deny: PackedStringArray = PackedStringArray(), paper_inks: bool = false) -> String:
	var t: String = raw.strip_edges()
	## Already painted (color chip and/or keyword icon). Calling again must be a no-op.
	if t == "" or t.find("[color") >= 0 or t.find("[bgcolor") >= 0 or t.find("[img") >= 0 or t.find("[url=kw:") >= 0:
		return raw
	var gold := "#E8C36A"
	var hp_c := HP
	var atk_c := ATK
	var var_c := VAR
	var blk_c := BLK
	var out_k: String = output_kind.strip_edges()
	if out_k != "":
		num_hex = kind_hex(out_k)
	## Formula lines are the output, even when they name an input stat (Neighbor ATK on Bracers).
	if formula and out_k != "" and colored:
		return "[color=%s]%s[/color]" % [num_hex, t]
	## A card's name is never read as a keyword ("Cursed Scroll" is not a curse).
	var name_guard: Dictionary = guard_card_names(t)
	t = str(name_guard["text"])
	var phrases: Array = [
		["item if i never swing", gold],
		["no attack damage", gold],
		["no atk damage", gold],
		["attacks twice", gold],
		["double hit", gold],
		["ignores block", gold],
		["times you bled", hp_c],
		["monsters left", var_c],
		["take their atk", hp_c],
		["heal their hp", hp_c],
		["last enemy atk", atk_c],
		["last enemy hp", hp_c],
		["higher neighbor", atk_c],
		["neighbor atk", atk_c],
		["neighbor hp", hp_c],
		["enemy atk", atk_c],
		["enemy hp", hp_c],
		["your hp", hp_c],
		["even atk", gold],
		["any monster", gold],
		["phoenix egg", gold],
		["phoenix", gold],
		["bear trap", gold],
	]
	## Keyword words come from the one list (KeywordDefs.WORDS); cards use the same list.
	add_keyword_phrases(phrases, gold)
	var stems: PackedStringArray = paint_stems(PackedStringArray([
		"heals", "healed", "healing", "heal",
		"bled", "bleeds", "bleeding", "bleed",
		"losing", "loses", "lost", "lose",
		"junkie",
		"evasive",
		"facing",
		"immediately",
		"atk", "blk", "hp",
	]))
	## Prose (Nib): digits + keywords only. Never paint word-numbers ("this one").
	var nums := "" if prose else "one|two|three|four|five|six|seven|eight|nine|ten|twice|thrice"
	var alts: PackedStringArray = PackedStringArray()
	for p in phrases:
		alts.append(str(p[0]))
	alts.append("\\b(?:%s)\\b" % "|".join(stems))
	if nums != "":
		alts.append("\\b(?:%s)\\b" % nums)
	alts.append("[+\\-−]?\\d+")
	var rx := RegEx.new()
	if rx.compile("(?i)(%s)" % "|".join(alts)) != OK:
		return raw
	var hits: Array = rx.search_all(t)
	var spans: Array = []
	for m in hits:
		## Never rematch stems inside [img]…[/img] paths (kw_attack.png contains "attack").
		if index_inside_bbcode(t, m.get_start(), m.get_end()):
			continue
		spans.append({"a": m.get_start(), "b": m.get_end()})
	## Glue number+keyword chips ("4 Poison", "Attack 3") only. Never swallow a
	## following count into a prior keyword ("neighbor 4 Poison" must stay two chips).
	var merged: Array = []
	var i: int = 0
	while i < spans.size():
		var a: int = int(spans[i]["a"])
		var b: int = int(spans[i]["b"])
		while i + 1 < spans.size():
			var left: String = t.substr(a, b - a).strip_edges().to_lower()
			## "lose HP" must not glue into one chip. Nib's "lose" stays plain.
			if prose and (left == "lose" or left == "loses" or left == "lost" or left == "losing"):
				break
			var nxt_a: int = int(spans[i + 1]["a"])
			var gap: String = t.substr(b, nxt_a - b)
			if gap.strip_edges() != "":
				break
			var right: String = t.substr(nxt_a, int(spans[i + 1]["b"]) - nxt_a).strip_edges().to_lower()
			var left_num: bool = _is_word_num(left) or _token_has_digit(left)
			var right_num: bool = _is_word_num(right) or _token_has_digit(right)
			var left_kw: bool = _is_keyword_stem(left) and not left_num
			var right_kw: bool = _is_keyword_stem(right) and not right_num
			## Two keyword stems never glue ("neighbor" + "Poison").
			if left_kw and right_kw:
				break
			## Keyword then a count that itself precedes another keyword → leave the count for that chip.
			## "neighbor 4 Poison" → stop so "4 Poison" merges next.
			if left_kw and right_num and i + 2 < spans.size():
				var n2_a: int = int(spans[i + 2]["a"])
				var gap2: String = t.substr(int(spans[i + 1]["b"]), n2_a - int(spans[i + 1]["b"]))
				if gap2.strip_edges() == "":
					var third: String = t.substr(n2_a, int(spans[i + 2]["b"]) - n2_a).strip_edges().to_lower()
					if _is_keyword_stem(third) and not (_is_word_num(third) or _token_has_digit(third)):
						break
			## Only number↔keyword (either order) or number↔number may glue.
			if not ((left_num and right_kw) or (left_kw and right_num) or (left_num and right_num)):
				break
			b = int(spans[i + 1]["b"])
			i += 1
		merged.append({"a": a, "b": b})
		i += 1
	var out := t
	for j in range(merged.size() - 1, -1, -1):
		var span: Dictionary = merged[j]
		var a2: int = int(span["a"])
		var b2: int = int(span["b"])
		var piece: String = t.substr(a2, b2 - a2)
		var plow: String = piece.strip_edges().to_lower()
		if plow == "any":
			var after: String = t.substr(b2).strip_edges().to_lower()
			if not after.begins_with("monster") and not after.begins_with("enemy"):
				continue
		## Prose mode: skip word-number tokens; keep digit counts + keyword stems.
		if prose and _is_word_num(plow):
			continue
		## Nib's lines: "lose" / "lost" stay plain. Keyword color is for the card, not this sentence.
		if prose and (plow == "lose" or plow == "loses" or plow == "lost" or plow == "losing"):
			continue
		## Tutorial: lowercase English ("always") stays plain unless this beat teaches it.
		## A capital keyword (Spin, Defeat, Keep) is the word Jam marked. Desk "don't format" wins.
		if keyword_limit and not _token_has_digit(plow) and not _is_word_num(plow):
			var fam: String = keyword_family(plow)
			var marked: bool = piece != piece.to_lower()
			if fam == "" or keyword_deny.has(fam) or not (keyword_ids.has(fam) or marked):
				continue
		var shown: String = _format_keyword(piece)
		var hex: String = _paint_hex(piece, t, a2, b2, num_hex, gold, hp_c, atk_c, var_c, blk_c, phrases, out_k) if colored else ""
		var kid: String = def_id_of(piece)
		## Option B: HP gets the outlined heart icon even without a KeywordDefs row.
		if colored and kid == "" and plow == "hp":
			shown = chip_bbcode(shown, "hp", hex if hex != "" else HP, paper_inks, true)
		elif kid != "" and kid != "phoenix" and kid != "phoenix_egg":
			## Option B: icon + coloured word + url (no box behind it).
			shown = with_def_link(shown, piece, hex if hex != "" else ALWAYS, paper_inks)
		elif colored:
			shown = chip(shown, hex)
			shown = with_def_link(shown, piece)
		else:
			shown = with_def_link(shown, piece)
		out = out.substr(0, a2) + shown + out.substr(b2)
	return unguard_card_names(out, name_guard["names"])


static func _format_keyword(piece: String) -> String:
	if piece.find(" ") < 0:
		return _format_keyword_token(piece)
	var bits: PackedStringArray = PackedStringArray()
	for w in piece.split(" "):
		bits.append(_format_keyword_token(w))
	return " ".join(bits)


static func _format_keyword_token(tok: String) -> String:
	var prefix := ""
	var suffix := ""
	var core := tok
	while core.length() > 0 and _is_paint_sep(core.substr(0, 1)):
		prefix += core.substr(0, 1)
		core = core.substr(1)
	while core.length() > 0 and _is_paint_sep(core.substr(core.length() - 1, 1)):
		suffix = core.substr(core.length() - 1, 1) + suffix
		core = core.substr(0, core.length() - 1)
	if core == "":
		return tok
	var low: String = core.to_lower()
	## Players never see the shorthand "ATK". Show the full word.
	if low == "atk":
		return prefix + "Attack" + suffix
	if low == "blk":
		return prefix + "Block" + suffix
	if low == "hp":
		return prefix + "HP" + suffix
	if low == "always":
		return prefix + "Always" + suffix
	if low == "unplayable":
		return prefix + "Unplayable" + suffix
	if _is_word_num(low) or _token_has_digit(core):
		return tok
	if _is_keyword_stem(low):
		return prefix + core.substr(0, 1).to_upper() + core.substr(1).to_lower() + suffix
	return tok


static func _token_has_digit(s: String) -> bool:
	for ch in s:
		if String(ch).is_valid_int():
			return true
	return false


static func _is_word_num(low: String) -> bool:
	return low in ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "twice", "thrice"]


static func _is_paint_sep(ch: String) -> bool:
	return ch.strip_edges() == "" or "()[]{},.:;!?+−↔/—–'\"“”".find(ch) >= 0


static func _is_paint_glue(low: String) -> bool:
	return low in ["or", "and", "of", "to", "the", "a", "an", "more", "less", "minus", "plus", "per", "if", "than", "with", "from", "your", "their", "vs", "equal", "equals"]


static func _is_keyword_stem(low: String) -> bool:
	return _stem_hex(low, "1", "1", "1", "1", "1") != ""


static func _stem_hex(low: String, gold: String, hp_c: String, atk_c: String, var_c: String, blk_c: String) -> String:
	if low == "always":
		return ALWAYS
	if low.begins_with("defeat"):
		return var_c
	if low.begins_with("mark"):
		return gold
	if low.begins_with("attack") or low == "atk":
		return atk_c
	if low.begins_with("block") or low == "blk":
		return blk_c
	if low.begins_with("defend"):
		return blk_c
	if low.begins_with("heal"):
		return hp_c
	if low == "hp":
		return hp_c
	if low.begins_with("bleed") or low == "bled":
		return hp_c
	if low.begins_with("thorn"):
		return atk_c
	if low == "keep" or low == "kept":
		return gold
	if low.begins_with("neighbor"):
		return gold
	if low == "across":
		return gold
	if low == "move" or low == "moves" or low == "movement":
		return gold
	if low == "enter" or low == "enters" or low == "entered" or low == "entering":
		return gold
	if low == "evasive":
		return gold
	if low == "facing":
		return gold
	if low == "immediately":
		return gold
	if low.begins_with("flee"):
		return gold
	if low.begins_with("poison"):
		return gold
	if low == "any":
		return gold
	if low.begins_with("spin") or low == "spun":
		return SPIN
	if low == "swap" or low.begins_with("swap"):
		return gold
	## B1-10: Loaded / Marked retired from player keyword chips.
	if low == "loaded" or low == "marked" or low == "mark" or low == "marks":
		return ""
	if low.begins_with("eject"):
		return gold
	if low == "unplayable":
		return UNPLAYABLE
	if low == "rust":
		return gold
	if low == "exhaustion" or low == "bounty":
		return gold
	if low == "decay" or low == "decayed":
		return gold
	if low == "gaze" or low == "gazed" or low.begins_with("gaze"):
		return gold
	if low.begins_with("petrif") or low.begins_with("freez") or low == "frozen" or low.begins_with("thaw"):
		return gold
	if low == "freeze" or low == "freezes" or low == "frozen" or low.begins_with("freeze"):
		return gold
	if low == "hex" or low == "toll" or low == "curse" or low.begins_with("junkie"):
		return gold
	if low == "shroud" or low.begins_with("shrouded"):
		return gold
	if KeywordDefs.id_of_word(low) != "":
		return gold
	return ""


static func _paint_hex(piece: String, full: String, start: int, end: int, fallback: String, gold: String, hp_c: String, atk_c: String, var_c: String, blk_c: String, phrases: Array, output_kind: String = "") -> String:
	## Item text takes its color from what the card does, not from a named input stat.
	## Heal cards keep HP / Bleed / lose in HP-pink; Heal words stay the Heal color.
	var out_k: String = output_kind.strip_edges().to_upper()
	if out_k == "HEAL":
		var hlow: String = piece.to_lower()
		if hlow == "hp" or hlow.begins_with("bleed") or hlow == "bled" or hlow.begins_with("lose"):
			return hp_c
		for p in phrases:
			if hlow == str(p[0]) and str(p[1]) == hp_c:
				return hp_c
		if _is_word_num(hlow) or _token_has_digit(piece):
			return _number_hex(full, start, end, fallback, gold, hp_c, atk_c, var_c, blk_c)
		return fallback
	if out_k != "":
		return fallback
	var low: String = piece.to_lower()
	for p in phrases:
		if low == str(p[0]):
			return str(p[1])
	var stem: String = _stem_hex(low, gold, hp_c, atk_c, var_c, blk_c)
	if stem != "":
		return stem
	for w in piece.split(" "):
		var inner: String = _stem_hex(w.strip_edges().to_lower(), gold, hp_c, atk_c, var_c, blk_c)
		if inner != "":
			return inner
	if _is_word_num(low) or _token_has_digit(piece):
		return _number_hex(full, start, end, fallback, gold, hp_c, atk_c, var_c, blk_c)
	return fallback


static func _token_left(s: String, from: int) -> Dictionary:
	var i: int = from - 1
	while i >= 0 and _is_paint_sep(s.substr(i, 1)):
		i -= 1
	if i < 0:
		return {}
	var j: int = i
	while j >= 0 and not _is_paint_sep(s.substr(j, 1)):
		j -= 1
	return {"t": s.substr(j + 1, i - j), "a": j + 1, "b": i + 1}


static func _token_right(s: String, from: int) -> Dictionary:
	var i: int = from
	while i < s.length() and _is_paint_sep(s.substr(i, 1)):
		i += 1
	if i >= s.length():
		return {}
	var j: int = i
	while j < s.length() and not _is_paint_sep(s.substr(j, 1)):
		j += 1
	return {"t": s.substr(i, j - i), "a": i, "b": j}


static func _scan_key_hex(full: String, from: int, going_left: bool, gold: String, hp_c: String, atk_c: String, var_c: String, blk_c: String) -> Dictionary:
	var cursor: int = from
	for _s in range(4):
		var tok: Dictionary = _token_left(full, cursor) if going_left else _token_right(full, cursor)
		if tok.is_empty():
			return {}
		var low: String = str(tok["t"]).to_lower()
		var hex: String = _stem_hex(low, gold, hp_c, atk_c, var_c, blk_c)
		if hex != "":
			return {"hex": hex, "d": (from - int(tok["b"])) if going_left else (int(tok["a"]) - from)}
		if _is_paint_glue(low):
			cursor = int(tok["a"]) if going_left else int(tok["b"])
			continue
		break
	return {}


static func _number_hex(full: String, start: int, end: int, fallback: String, gold: String, hp_c: String, atk_c: String, var_c: String, blk_c: String) -> String:
	var left: Dictionary = _scan_key_hex(full, start, true, gold, hp_c, atk_c, var_c, blk_c)
	var right: Dictionary = _scan_key_hex(full, end, false, gold, hp_c, atk_c, var_c, blk_c)
	var l_ok: bool = not left.is_empty()
	var r_ok: bool = not right.is_empty()
	if l_ok and r_ok:
		if int(left["d"]) <= int(right["d"]):
			return str(left["hex"])
		return str(right["hex"])
	if r_ok:
		return str(right["hex"])
	if l_ok:
		return str(left["hex"])
	return fallback


static func _ellipse_pts(c: Vector2, rx: float, ry: float, n: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Soft floor contact under a fight sprite. Width is 70% of the sprite, 10px tall.
static func draw_floor_shadow(ci: CanvasItem, foot: Vector2, sprite_w: float) -> void:
	var rx: float = maxf(6.0, sprite_w * 0.35)
	var col := Color(0, 0, 0, 0.45)
	ci.draw_colored_polygon(_ellipse_pts(foot, rx, 5.0, 20), col)


## Code-drawn fight floor. obvious = Sprout's lit slab. The monster gets the same shape, smaller.
static func draw_stage_plinth(ci: CanvasItem, foot: Vector2, width: float, obvious: bool) -> void:
	var rx: float = maxf(24.0, width * 0.5)
	var ry: float = 11.0 if obvious else 7.0
	var shadow := INK_OUT
	shadow.a = 0.62 if obvious else 0.4
	ci.draw_colored_polygon(_ellipse_pts(foot + Vector2(0, 8.0), rx * 1.08, ry), shadow)
	var top_w: float = rx * 0.76
	var h: float = 30.0 if obvious else 16.0
	var slab := PackedVector2Array([
		foot + Vector2(-top_w, -h * 0.42),
		foot + Vector2(top_w, -h * 0.42),
		foot + Vector2(rx, h * 0.38),
		foot + Vector2(-rx, h * 0.38),
	])
	var top_c := GOLD if obvious else GOLD_DIM
	var bot_c := Color("1c140e")
	ci.draw_polygon(slab, PackedColorArray([top_c, top_c, bot_c, bot_c]))
	var rim := GOLD if obvious else INK_OUT
	var outline := slab.duplicate()
	outline.append(slab[0])
	ci.draw_polyline(outline, rim, 2.0 if obvious else 1.5, false)
	if obvious:
		var pool := INK
		pool.a = 0.72
		ci.draw_colored_polygon(_ellipse_pts(foot + Vector2(0, -4.0), top_w * 0.62, 5.5), pool)


## Nib talk on parchment (cabin / intro / rest): keyword icons + paper inks + bold item names.
## B1-07. Matches tutorial_guide._paint_on_paper without editing that file.
static func paint_nib_talk(spoken: String, keyword_ids: PackedStringArray = PackedStringArray(), keyword_deny: PackedStringArray = PackedStringArray()) -> String:
	var plain: String = spoken.strip_edges()
	if plain == "":
		return spoken
	## Drop leftover author [[paint]] markers if any.
	var rx := RegEx.new()
	if rx.compile("\\[\\[/?[^\\]]*\\]\\]") == OK:
		plain = rx.sub(plain, "", true)
	var bb: String = paint(plain, true, "#7a2408", "", false, true, true, keyword_ids, keyword_deny, true)
	bb = bold_item_names(bb)
	## Pink / colored chips on light paper need a soft outline for contrast.
	return ensure_paper_chip_contrast(bb)


## Wrap known catalog item names in [b][u]…[/u][/b] when they appear as whole words in Nib copy.
static func bold_item_names(bb: String) -> String:
	var names: PackedStringArray = _catalog_item_names()
	if names.is_empty():
		return bb
	var out: String = bb
	for nm in names:
		if nm.length() < 3:
			continue
		## Skip names already inside a tag run by matching plain occurrences only.
		var needle: String = nm
		var idx: int = out.findn(needle)
		while idx >= 0:
			## Do not bold inside an existing [tag], an icon's file path ("kw_marble.png"
			## holds the name Marble) or a keyword chip. Wrapping there broke the icon.
			if index_inside_bbcode(out, idx, idx + needle.length()):
				idx = out.findn(needle, idx + needle.length())
				continue
			var after_i: int = idx + needle.length()
			var chunk: String = out.substr(idx, needle.length())
			## Wave 2 Priority 1 Option B: bold warm gold item names (no underline).
			var wrapped: String = "[b][color=%s]%s[/color][/b]" % [ITEM_NAME, chunk]
			out = out.substr(0, idx) + wrapped + out.substr(after_i)
			idx = out.findn(needle, idx + needle.length() + wrapped.length())
	return out


## --- A card's name is a name, not a keyword (Wave 3, Nathan 2026-12-26). ---
## "Cursed Scroll" is not a curse and "Poison Flask" is not Poison. Before any painter
## looks for keywords, every item or monster name of two or more words is swapped for one
## private character, and put back afterwards. A name that IS a keyword ("Bear Trap",
## "Toll", "Rust") is left alone, so real curses and keywords keep their paint.

const NAME_GUARD_FIRST := 0xE000
const NAME_GUARD_LAST := 0xF8FF
static var _card_name_rx: RegEx = null
static var _card_name_rx_tried: bool = false


static func _card_name_guard_rx() -> RegEx:
	if _card_name_rx_tried:
		return _card_name_rx
	_card_name_rx_tried = true
	var path := "res://data/catalog.json"
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var keyword_forms: PackedStringArray = KeywordDefs.words()
	var seen: Dictionary = {}
	var names: Array = []
	for group in ["items", "monsters"]:
		var rows: Variant = (parsed as Dictionary).get(group, [])
		if typeof(rows) == TYPE_DICTIONARY:
			rows = (rows as Dictionary).values()
		if typeof(rows) != TYPE_ARRAY:
			continue
		for row in rows as Array:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var nm: String = str((row as Dictionary).get("name", "")).strip_edges()
			var low: String = nm.to_lower()
			## One-word names cannot hide a keyword inside them.
			if nm.find(" ") < 0 or seen.has(low):
				continue
			if keyword_forms.has(low) or low == "phoenix egg":
				continue
			seen[low] = true
			names.append(nm)
	if names.is_empty():
		return null
	## Longest first so "Bag Of Marbles" wins over a shorter name inside it.
	names.sort_custom(func(a, b): return str(a).length() > str(b).length())
	var alts: PackedStringArray = PackedStringArray()
	var esc := RegEx.create_from_string("([\\\\.^$|?*+()\\[\\]{}])")
	for n in names:
		alts.append(esc.sub(str(n), "\\\\$1", true))
	var rx := RegEx.new()
	if rx.compile("(?i)(?<![A-Za-z0-9])(?:%s)(?![A-Za-z0-9])" % "|".join(alts)) != OK:
		return null
	_card_name_rx = rx
	return _card_name_rx


## Returns {"text": the text with names swapped out, "names": what to put back}.
static func guard_card_names(t: String) -> Dictionary:
	var out := {"text": t, "names": []}
	if t.length() < 5 or t.find(" ") < 0:
		return out
	var rx: RegEx = _card_name_guard_rx()
	if rx == null:
		return out
	var hits: Array = rx.search_all(t)
	if hits.is_empty():
		return out
	var kept: Array = []
	var text := ""
	var at: int = 0
	for m in hits:
		var hit: RegExMatch = m
		if index_inside_bbcode(t, hit.get_start(), hit.get_end()):
			continue
		if NAME_GUARD_FIRST + kept.size() > NAME_GUARD_LAST:
			break
		text += t.substr(at, hit.get_start() - at) + String.chr(NAME_GUARD_FIRST + kept.size())
		kept.append(hit.get_string())
		at = hit.get_end()
	text += t.substr(at)
	out["text"] = text
	out["names"] = kept
	return out


static func unguard_card_names(t: String, names: Array) -> String:
	var out := t
	for i in names.size():
		out = out.replace(String.chr(NAME_GUARD_FIRST + i), str(names[i]))
	return out


static var _item_names_cache: PackedStringArray = PackedStringArray()


static func _catalog_item_names() -> PackedStringArray:
	if not _item_names_cache.is_empty():
		return _item_names_cache
	var path := "res://data/catalog.json"
	if not FileAccess.file_exists(path):
		return _item_names_cache
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _item_names_cache
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	var names: Array = []
	var root: Variant = parsed
	if typeof(root) == TYPE_DICTIONARY:
		var d: Dictionary = root
		var items: Variant = d.get("items", d)
		if typeof(items) == TYPE_DICTIONARY:
			for k in (items as Dictionary).keys():
				var row: Variant = (items as Dictionary)[k]
				if typeof(row) == TYPE_DICTIONARY:
					var nm: String = str((row as Dictionary).get("name", "")).strip_edges()
					if nm != "":
						names.append(nm)
		elif typeof(items) == TYPE_ARRAY:
			for row2 in items as Array:
				if typeof(row2) == TYPE_DICTIONARY:
					var nm2: String = str((row2 as Dictionary).get("name", "")).strip_edges()
					if nm2 != "":
						names.append(nm2)
	## Longest first so "Poison Flask" wins over "Poison".
	names.sort_custom(func(a, b): return str(a).length() > str(b).length())
	_item_names_cache = PackedStringArray(names)
	return _item_names_cache


## Soft dark outline on colored keyword chips so pink/gold reads on cream parchment.
static func ensure_paper_chip_contrast(bb: String) -> String:
	if bb.find("[color=") < 0:
		return bb
	## Wrap each [color=…][b]word[/b][/color] (already inside url) — outline if missing.
	if bb.find("[outline_") >= 0:
		return bb
	var rx := RegEx.new()
	if rx.compile("(\\[color=#[0-9A-Fa-f]{3,8}\\]\\[b\\])(.*?)(\\[/b\\]\\[/color\\])") != OK:
		return bb
	return rx.sub(bb, "[outline_size=2][outline_color=#100e0c]$1$2$3[/outline_color][/outline_size]", true)


## Flat gold bands, not a soft gradient, so the beam stays in the pixel-art fight.
static func draw_spot_beam(ci: CanvasItem, head: Vector2, foot: Vector2, width: float) -> void:
	var top := Vector2(head.x, head.y - 46.0)
	var bot := Vector2(foot.x, foot.y + 6.0)
	var bands := 4
	var w0: float = 36.0
	var w1: float = maxf(width, 150.0)
	for i in bands:
		var t_a: float = float(i) / float(bands)
		var t_b: float = float(i + 1) / float(bands)
		var col := GOLD
		col.a = lerpf(0.34, 0.78, (t_a + t_b) * 0.5)
		var wa: float = lerpf(w0, w1, t_a)
		var wb: float = lerpf(w0, w1, t_b)
		var ya: float = lerpf(top.y, bot.y, t_a)
		var yb: float = lerpf(top.y, bot.y, t_b)
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(head.x - wa * 0.5, ya),
			Vector2(head.x + wa * 0.5, ya),
			Vector2(head.x + wb * 0.5, yb),
			Vector2(head.x - wb * 0.5, yb),
		]), col)
	var core := INK
	core.a = 0.55
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(head.x - 14.0, top.y),
		Vector2(head.x + 14.0, top.y),
		Vector2(head.x + w1 * 0.18, bot.y),
		Vector2(head.x - w1 * 0.18, bot.y),
	]), core)
