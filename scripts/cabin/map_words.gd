extends Control
## The map's words, printed by the game instead of painted into the picture.
##
## Today's map picture and wax badges still have their words painted in, so this stays
## off: printing on top would show every word twice. When the unlettered map and badges
## arrive (art brief 13, "The map with no lettering"), set PRINT to true and the game
## prints the title and every badge name itself, so they can be changed in the copy.
##
## One of these nodes sits on each badge and letters its ring: the first line curves over
## the top, an optional second line curves under the bottom, reading left to right.

## The switch. Leave false until the unlettered pictures replace today's.
const PRINT := false

const FONT_PATH := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
## Where the painted title sits on the 1680 by 1040 map picture.
const TITLE_RECT := Rect2(150, 112, 660, 56)
const TITLE_SIZE := 40
const TITLE_INK := Color("3a2414")
## Slight upward tilt, like the hand-lettered title it replaces.
const TITLE_TILT := -0.025
const TITLE_COPY_KEY := "map.title.spin"
const TITLE_FALLBACK := "Grandpa's Map of Mount Grumblegut"

const RING_SIZE := 17
## Inner edge of the letter band on a 176 by 176 badge, in pixels from its centre.
const RING_INNER := 56.0
const BADGE_CENTRE := Vector2(88, 88)

## Ink per badge, matched to today's painted letters, and whether the name is split over
## the top and bottom of the ring (as painted) or runs along the top only.
const RING_STYLE := {
	"verdant_hollow": {"ink": Color("f1e7c4"), "edge": Color("2c3f18"), "split": true},
	"crystal_cavern": {"ink": Color("23384f"), "edge": Color("e8f0f4"), "split": true},
	"ashen_crypt": {"ink": Color("3a2414"), "edge": Color("cbbca4"), "split": false},
	"cinder_forge": {"ink": Color("3a1a0c"), "edge": Color("e89a5a"), "split": false},
	"shadow_abyss": {"ink": Color("d8c6e8"), "edge": Color("1c1430"), "split": true},
	"endless": {"ink": Color("f0d49a"), "edge": Color("1c100a"), "split": false},
}

var top_line: String = ""
var bottom_line: String = ""
var ink: Color = TITLE_INK
var edge: Color = Color("f0e6d8")
var _font: Font


static func on() -> bool:
	return PRINT


static func load_font() -> Font:
	if ResourceLoader.exists(FONT_PATH):
		return load(FONT_PATH) as Font
	return null


## Split a name the way the painted badges do: first word over the top, the rest under.
static func split_name(full_name: String, split: bool) -> PackedStringArray:
	var n := full_name.strip_edges().to_upper()
	var cut := n.find(" ")
	if not split or cut < 0:
		return PackedStringArray([n, ""])
	return PackedStringArray([n.substr(0, cut), n.substr(cut + 1).strip_edges()])


## The printed title over the plain paper where the painted one was.
static func make_title(title_text: String) -> Label:
	var lab := Label.new()
	lab.name = "MapTitle"
	lab.text = title_text if title_text.strip_edges() != "" else TITLE_FALLBACK
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.position = TITLE_RECT.position
	lab.size = TITLE_RECT.size
	lab.rotation = TITLE_TILT
	lab.clip_text = false
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := load_font()
	if f != null:
		lab.add_theme_font_override("font", f)
	lab.add_theme_font_size_override("font_size", TITLE_SIZE)
	lab.add_theme_color_override("font_color", TITLE_INK)
	return lab


## Ring lettering for one badge (slug as in the badge file name).
static func make_ring(slug: String, full_name: String) -> Control:
	var style: Dictionary = RING_STYLE.get(slug, {})
	var words := split_name(full_name, bool(style.get("split", false)))
	var ring = load("res://scripts/cabin/map_words.gd").new()
	ring.name = "RingWords"
	ring.top_line = words[0]
	ring.bottom_line = words[1]
	ring.ink = style.get("ink", TITLE_INK)
	ring.edge = style.get("edge", Color("f0e6d8"))
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size = BADGE_CENTRE * 2.0
	return ring


func _ready() -> void:
	_font = load_font()
	if _font == null:
		_font = get_theme_default_font()
	queue_redraw()


func _draw() -> void:
	if _font == null:
		return
	var cap: float = float(RING_SIZE) * 0.72
	if top_line != "":
		_arc_text(top_line, RING_INNER, true)
	if bottom_line != "":
		_arc_text(bottom_line, RING_INNER + cap, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Letters along a circle. Over the top they stand outward; under the bottom they hang
## inward, so both read left to right and share one band of the ring.
func _arc_text(line: String, radius: float, over_top: bool) -> void:
	var mid_r: float = RING_INNER + float(RING_SIZE) * 0.36
	var widths: Array[float] = []
	var total: float = 0.0
	for i in line.length():
		var w: float = _font.get_string_size(line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, RING_SIZE).x + 1.0
		widths.append(w)
		total += w
	var span: float = total / mid_r
	var a: float = (-PI * 0.5 - span * 0.5) if over_top else (PI * 0.5 + span * 0.5)
	for i in line.length():
		var step: float = widths[i] / mid_r
		var mid: float = a + step * 0.5 if over_top else a - step * 0.5
		var at: Vector2 = BADGE_CENTRE + Vector2(cos(mid), sin(mid)) * radius
		var turn: float = mid + PI * 0.5 if over_top else mid - PI * 0.5
		draw_set_transform(at, turn, Vector2.ONE)
		var off := Vector2(-widths[i] * 0.5, 0.0)
		draw_string_outline(_font, off, line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, RING_SIZE, 3, edge)
		draw_string(_font, off, line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, RING_SIZE, ink)
		a = a + step if over_top else a - step
