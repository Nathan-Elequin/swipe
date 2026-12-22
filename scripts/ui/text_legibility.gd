extends RefCounted
class_name TextLegibility
## Cause 9 — shared readable floors and crisp ink for player-facing UI.
## Prefer these constants over one-off tiny/faint theme sizes.
## Excludes intentional ModalDim dimming and tiny BuildStamp / authoring chrome.

## --- font size floors (px at 1680×1040) ---
## Smallest comfortable body / secondary label.
const FLOOR_BODY := 16
## Hub / title secondary links (Start over, Middle Progress, …).
const FLOOR_LINK := 18
## Compact player buttons (Feedback FAB, small chips, plank secondary).
const FLOOR_BUTTON := 18
## Primary plank / title choice tags already sit above this.
const FLOOR_BUTTON_PRIMARY := 20
## Rules / Ability text inside reveal tiles and showcase cards.
const FLOOR_CARD_RULES := 18
## Handwritten / parchment notes on Grandpa's Map.
const FLOOR_MAP_NOTE := 24
## Stamp tips / hover tips on the map.
const FLOOR_MAP_TIP := 24
## Ability sentence on living-map monster tags.
const FLOOR_MAP_ABILITY := 16
## Smallest allowed player-facing hint (F2 chip, feedback subcopy).
const FLOOR_HINT := 16

## --- ink (warm light on dark wood/stone; dark on parchment) ---
## Washed gray-on-tan / dim brown-on-brown are banned for player copy.
const LIGHT_INK := Color("f4ede3")
const LIGHT_INK_SOFT := Color("e2d4bc")
const LIGHT_INK_GOLD := Color("e8c36a")
const DARK_INK := Color("3a2414")
## Softer dark ink — still crisp on parchment (was ~#6b4a2c / #a8946c).
const DARK_INK_SOFT := Color("5a3a22")
const OUTLINE := Color("100e0c")

## WCAG-style contrast floor for selftests (normal text).
const CONTRAST_MIN := 4.5


static func relative_luminance(c: Color) -> float:
	## Rec. 709 linearised components.
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


static func _lin(channel: float) -> float:
	if channel <= 0.04045:
		return channel / 12.92
	return pow((channel + 0.055) / 1.055, 2.4)


static func contrast_ratio(a: Color, b: Color) -> float:
	var la := relative_luminance(a)
	var lb := relative_luminance(b)
	var hi := maxf(la, lb)
	var lo := minf(la, lb)
	return (hi + 0.05) / (lo + 0.05)


static func contrast_ok(fg: Color, bg: Color, min_ratio: float = CONTRAST_MIN) -> bool:
	return contrast_ratio(fg, bg) >= min_ratio


## Apply crisp light ink + outline on a Control that sits on dark wood/stone.
static func dress_light_label(c: Control, px: int, soft: bool = false) -> void:
	if c == null:
		return
	var ink: Color = LIGHT_INK_SOFT if soft else LIGHT_INK
	c.add_theme_font_size_override("font_size", maxi(px, FLOOR_BODY))
	c.add_theme_color_override("font_color", ink)
	c.add_theme_color_override("font_outline_color", OUTLINE)
	if c.get_theme_constant("outline_size", "Label") < 2:
		c.add_theme_constant_override("outline_size", 2)


## Apply dark ink on parchment / cream panels.
static func dress_dark_label(c: Control, px: int, soft: bool = false) -> void:
	if c == null:
		return
	var ink: Color = DARK_INK_SOFT if soft else DARK_INK
	c.add_theme_font_size_override("font_size", maxi(px, FLOOR_BODY))
	c.add_theme_color_override("font_color", ink)


## Title / hub secondary link (flat text button on dark art).
static func dress_hub_link(b: Button, px: int = FLOOR_LINK) -> void:
	if b == null:
		return
	b.add_theme_font_size_override("font_size", maxi(px, FLOOR_LINK))
	b.add_theme_color_override("font_color", LIGHT_INK_SOFT)
	b.add_theme_color_override("font_hover_color", LIGHT_INK)
	b.add_theme_color_override("font_focus_color", LIGHT_INK)
	b.add_theme_color_override("font_pressed_color", LIGHT_INK_GOLD)
