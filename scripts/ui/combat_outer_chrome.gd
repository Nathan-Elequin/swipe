extends RefCounted
## Combat Stage & HUD — Outer-Chrome-Only Option A (Carved Dark-Oak & Brass Tabletop).
## Locked Dec 24–25 2026. Styles ONLY outer combat chrome:
##   corner utility buttons, slim top biome/dungeon strip, combat-log frame, edge vignette.
## NEVER moves/resizes the wheel, hub hearts/Block/Attack, Undo/Take, move arrows,
## hotbar, right-hand callout, or the 1.56s cubic spin. Presentation only.
## Fonts: Nunito for all chrome UI; Crimson Pro Bold never used here (card titles only).
## Copy: only existing player-facing strings (biome names, splash.chrome.dungeon, etc.).

const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const VIEW_FRAME := preload("res://scripts/ui/view_frame.gd")

## Dark-oak / brass palette (matches Wave 2–5 carved crest / rest / postcard chrome).
const OAK := Color("2a1a10")
const OAK_DEEP := Color("1a120c")
const OAK_LIP := Color("3a2818")
const OAK_HOT := Color("3f2c1c")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const CREAM := Color("f0e6d8")
const CREAM_SOFT := Color("e4d4b8")
const INK_CREAM := Color("fff3d6")

const CORNER_FONT_PX := 18
const HELP_FONT_PX := 22
const STRIP_BIOME_PX := 20
const STRIP_DUNGEON_PX := 15
const STRIP_H := 44.0
const STRIP_PAD_X := 18.0
const STRIP_TOP := 6.0
const STRIP_SEP := 6
## Gap between the playtest moon / goal ring and the biome strip (Nathan Dec 31 2026).
const STRIP_BESIDE_GAP := 8.0
## Soft torchlit edge — keep the center clear so gameplay stays readable.
const VIGNETTE_EDGE_A := 0.42
const VIGNETTE_INNER := 0.58


## Compact carved oak + brass corner utility button (Log / ? / Copy / Feedback).
static func corner_button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = OAK_HOT
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(2)
			sb.shadow_color = Color(0.9, 0.75, 0.35, 0.22)
			sb.shadow_size = 5
			sb.shadow_offset = Vector2(0, 2)
		"pressed":
			sb.bg_color = OAK_DEEP
			sb.border_color = BRASS
			sb.set_border_width_all(2)
		"disabled":
			sb.bg_color = Color("3a3228")
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(1)
		_:
			sb.bg_color = OAK
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	return sb


## Dress a corner utility button: carved oak fill, brass rim, warm cream Nunito.
static func dress_corner_button(b: Button, font_px: int = CORNER_FONT_PX) -> void:
	if b == null:
		return
	b.set_meta("keep_font_override", true)
	b.set_meta("combat_outer_chrome", true)
	b.add_theme_stylebox_override("normal", corner_button_style("normal"))
	b.add_theme_stylebox_override("hover", corner_button_style("hover"))
	b.add_theme_stylebox_override("pressed", corner_button_style("pressed"))
	b.add_theme_stylebox_override("disabled", corner_button_style("disabled"))
	b.add_theme_stylebox_override("focus", corner_button_style("focus"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameFonts.dress_title(b, font_px)
	b.add_theme_color_override("font_color", INK_CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", CREAM_SOFT)
	b.add_theme_color_override("font_focus_color", INK_CREAM)
	b.add_theme_color_override("font_disabled_color", Color("8a8178"))
	## Drop the heavy grey-pill outline so cream Nunito sits clean on oak.
	b.add_theme_constant_override("outline_size", 0)
	## Replace the old _pill modulate hover flash — brass rim already reads hover.
	for conn in b.mouse_entered.get_connections():
		b.mouse_entered.disconnect(conn["callable"])
	for conn in b.mouse_exited.get_connections():
		b.mouse_exited.disconnect(conn["callable"])
	b.modulate = Color.WHITE
	b.mouse_entered.connect(func() -> void:
		b.modulate = Color(1.06, 1.04, 1.0)
	)
	b.mouse_exited.connect(func() -> void:
		b.modulate = Color.WHITE
	)


## Warm dark-oak combat log panel with subtle brass trim (Batch 5 capsules stay inside).
static func log_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	## Translucent dark oak wash (Option C) — not a heavy opaque slab.
	sb.bg_color = Color(OAK_DEEP.r, OAK_DEEP.g, OAK_DEEP.b, 0.58)
	sb.border_color = BRASS_DIM
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Slim top ribbon / plaque style for biome + dungeon counter.
static func strip_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OAK.r, OAK.g, OAK.b, 0.92)
	sb.border_color = BRASS
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = STRIP_PAD_X
	sb.content_margin_right = STRIP_PAD_X
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## Build the slim top biome / dungeon strip (PanelContainer). Caller parents + places it.
static func make_biome_strip() -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = "CombatBiomeStrip"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 6
	plate.add_theme_stylebox_override("panel", strip_panel_style())
	plate.visible = false
	var row := HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", STRIP_SEP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(row)
	var biome := Label.new()
	biome.name = "BiomeName"
	biome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	biome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	biome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameFonts.dress_body(biome, STRIP_BIOME_PX, true)
	biome.add_theme_color_override("font_color", INK_CREAM)
	biome.add_theme_color_override("font_outline_color", Color("100e0c"))
	biome.add_theme_constant_override("outline_size", 2)
	row.add_child(biome)
	var sep := Label.new()
	sep.name = "Sep"
	sep.text = "·"
	sep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameFonts.dress_body(sep, STRIP_BIOME_PX, true)
	sep.add_theme_color_override("font_color", BRASS_BRIGHT)
	row.add_child(sep)
	var dungeon := Label.new()
	dungeon.name = "DungeonN"
	dungeon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dungeon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dungeon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameFonts.dress_body(dungeon, STRIP_DUNGEON_PX, true)
	dungeon.add_theme_color_override("font_color", CREAM_SOFT)
	dungeon.add_theme_color_override("font_outline_color", Color("100e0c"))
	dungeon.add_theme_constant_override("outline_size", 1)
	row.add_child(dungeon)
	return plate


## Update strip labels from existing player-facing copy only. Never invent wording.
static func refresh_biome_strip(plate: PanelContainer, biome_name: String, dungeon_n: int) -> void:
	if plate == null or not is_instance_valid(plate):
		return
	var biome: Label = plate.find_child("BiomeName", true, false) as Label
	var dungeon: Label = plate.find_child("DungeonN", true, false) as Label
	var sep: Label = plate.find_child("Sep", true, false) as Label
	var name := str(biome_name).strip_edges()
	if biome != null:
		biome.text = name
		biome.visible = name != ""
	if dungeon != null:
		dungeon.text = PLAYER_COPY.fill("splash.chrome.dungeon", {"n": maxi(dungeon_n, 1)}, "Dungeon %s" % maxi(dungeon_n, 1))
	if sep != null:
		sep.visible = name != ""
	plate.visible = name != "" or dungeon_n > 0
	plate.reset_size()


## Tuck the strip under the top edge of `host`. Prefer just right of `beside`
## (host-local moon / goal ring) when given; otherwise top-center. If `avoid`
## (host-local wheel rect) would overlap, slide into a clear gutter. Never grows top_need.
static func place_biome_strip(
	plate: PanelContainer,
	host: Control,
	avoid: Rect2 = Rect2(),
	beside: Rect2 = Rect2()
) -> void:
	if plate == null or host == null or not plate.visible:
		return
	var sz: Vector2 = host.size
	if sz.x < 8.0:
		return
	plate.reset_size()
	var want: Vector2 = plate.get_combined_minimum_size()
	want.x = clampf(want.x, 160.0, minf(420.0, sz.x - 24.0))
	want.y = maxf(want.y, STRIP_H * 0.85)
	var y: float = STRIP_TOP
	var x: float
	if beside.size.x > 8.0:
		## Sit comfortably next to the playtest moon — small gap, no overlap.
		x = beside.position.x + beside.size.x + STRIP_BESIDE_GAP
		## Keep long area names inside the host; shrink width before sliding past the right edge.
		var max_w: float = maxf(120.0, sz.x - x - 4.0)
		if want.x > max_w:
			want.x = max_w
		x = clampf(x, VIEW_FRAME.LOG_BTN_GAP, maxf(VIEW_FRAME.LOG_BTN_GAP, sz.x - want.x - 4.0))
	else:
		## No moon: prefer top-center.
		x = (sz.x - want.x) * 0.5
	var proposed := Rect2(Vector2(x, y), want)
	## Grow the avoid rect slightly so a strip that only clips the wheel rim still slides.
	var avoid_pad := avoid.grow(8.0) if avoid.size.x > 8.0 else avoid
	if avoid.size.x > 8.0 and proposed.intersects(avoid_pad):
		## Left gutter: sit clear left of the wheel, still under the top edge.
		var left_x: float = maxf(VIEW_FRAME.LOG_BTN_GAP, avoid.position.x - want.x - 12.0)
		## Prefer staying just right of the moon when that still clears the wheel.
		if beside.size.x > 8.0:
			var moon_x: float = beside.position.x + beside.size.x + STRIP_BESIDE_GAP
			if moon_x + want.x <= avoid.position.x - 8.0 and moon_x >= 4.0:
				left_x = moon_x
		if left_x >= 4.0 and left_x + want.x <= avoid.position.x - 8.0:
			x = left_x
		else:
			## Right gutter: clear right of the wheel.
			var right_x: float = avoid.position.x + avoid.size.x + 12.0
			if right_x + want.x <= sz.x - 4.0:
				x = right_x
			else:
				## Last resort: pin to far-left top (log gutter), never over the hub.
				x = VIEW_FRAME.LOG_BTN_GAP
				want.x = minf(want.x, maxf(120.0, avoid.position.x - x - 8.0))
	plate.position = Vector2(x, y)
	plate.size = want


## Soft warm torchlit edge vignette (full-rect, ignore mouse). Center stays clear.
static func make_stage_vignette() -> TextureRect:
	var v := TextureRect.new()
	v.name = "CombatOuterVignette"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.z_index = -5
	v.texture = make_vignette_tex()
	v.modulate = Color(1, 1, 1, 1)
	v.visible = false
	return v


static func make_vignette_tex() -> GradientTexture2D:
	var g := Gradient.new()
	## Warm dark-oak edge; transparent center so the wheel / hotbar stay bright.
	g.colors = PackedColorArray([
		Color(OAK_DEEP.r, OAK_DEEP.g, OAK_DEEP.b, 0.0),
		Color(OAK_DEEP.r, OAK_DEEP.g, OAK_DEEP.b, VIGNETTE_EDGE_A),
	])
	g.offsets = PackedFloat32Array([VIGNETTE_INNER, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.48)
	tex.fill_to = Vector2(0.98, 0.48)
	return tex


## True when a rect intersects the wheel by more than a 1 px tolerance.
static func overlaps_wheel(a: Rect2, wheel: Rect2, pad: float = 1.0) -> bool:
	if a.size.x < 1.0 or a.size.y < 1.0 or wheel.size.x < 1.0:
		return false
	return a.grow(-pad).intersects(wheel.grow(-pad))


## Design viewport helper for selftests / layout asserts.
static func design_size() -> Vector2:
	return VIEW_FRAME.design_size()
