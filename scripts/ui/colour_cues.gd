extends Control
## Second cues for things the game tells by colour, for colour-blind players.
##   Rank: the bronze / silver / gold rims (and the orange / blue / red wheel slices) also
##   wear 1, 2 or 3 pips. Minion or Common 1, Elite or Uncommon 2, Boss or Rare 3.
##   A monster's flash: each colour group also shows a shape (a plus for healing, a drop for
##   Poison, and so on), so red and green never have to be told apart.
## As a node it is the pip row on an item card (scripts/item_card.gd); the wheel and the
## monster close-up call the static drawing functions.

const DARK := Color("100e0c")
const CREAM := Color("f6ecd9")

## Pips on a card: how many, and in which metal.
var tier: int = 0
var metal: Color = Color("c08050")
var big: bool = false


static func put_on(card: Control) -> Control:
	var p: Control = load("res://scripts/ui/colour_cues.gd").new()
	p.name = "RankPips"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 8
	card.add_child(p)
	return p


func show_rank(p_tier: int, p_metal: Color, p_big: bool) -> void:
	if p_tier == tier and p_metal == metal and p_big == big:
		return
	tier = p_tier
	metal = p_metal
	big = p_big
	visible = tier > 0
	queue_redraw()


## Sits on the middle of the card's bottom edge, like gems set in the frame.
func _draw() -> void:
	var host := get_parent() as Control
	if host == null or tier <= 0:
		return
	var at := Vector2(host.size.x * 0.5, host.size.y - 1.0) - position
	draw_pips(self, at, Vector2.RIGHT, tier, metal, 5.0 if big else 3.8)


## `n` pips (1 to 3) centred on `at`, in a row along `along`.
static func draw_pips(ci: CanvasItem, at: Vector2, along: Vector2, n: int, col: Color, r: float = 3.6, alpha: float = 1.0) -> void:
	n = clampi(n, 1, 3)
	var gap: float = r * 2.9
	var start: Vector2 = at - along * gap * float(n - 1) * 0.5
	for k in n:
		var p: Vector2 = start + along * gap * float(k)
		ci.draw_circle(p, r + 1.8, Color(DARK, alpha))
		ci.draw_circle(p, r, Color(col, alpha))
		ci.draw_circle(p + Vector2(-r, -r) * 0.3, r * 0.35, Color(1, 1, 1, 0.45 * alpha))


## The shape that goes with each flash colour group. The groups are named in
## scripts/ability_slash.gd (_flash_family).
static func glyph_of(family: String) -> String:
	match family:
		"heal":
			return "plus"
		"poison":
			return "drop"
		"stone":
			return "block"
		"fire":
			return "flame"
		"flee":
			return "arrow"
		"loot":
			return "coin"
	return "burst"


## A badge: a dark disc with a cream rim and the group's shape in cream.
static func draw_glyph(ci: CanvasItem, at: Vector2, family: String, r: float) -> void:
	ci.draw_circle(at, r + 3.0, CREAM)
	ci.draw_circle(at, r, DARK)
	var s: float = r * 0.62
	var ink := CREAM
	match glyph_of(family):
		"plus":
			var t: float = s * 0.34
			ci.draw_rect(Rect2(at - Vector2(s, t), Vector2(s * 2.0, t * 2.0)), ink)
			ci.draw_rect(Rect2(at - Vector2(t, s), Vector2(t * 2.0, s * 2.0)), ink)
		"drop":
			var pts := PackedVector2Array([at + Vector2(0, -s * 1.1)])
			for k in 13:
				var a: float = -0.25 * PI + float(k) * (1.5 * PI) / 12.0
				pts.append(at + Vector2(0, s * 0.25) + Vector2.from_angle(a) * s * 0.7)
			ci.draw_colored_polygon(pts, ink)
		"block":
			ci.draw_rect(Rect2(at - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), ink)
			ci.draw_rect(Rect2(at - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), DARK, false, maxf(1.0, s * 0.12))
			ci.draw_line(at + Vector2(-s * 0.8, 0), at + Vector2(s * 0.8, 0), DARK, maxf(1.0, s * 0.12))
		"flame":
			ci.draw_colored_polygon(PackedVector2Array([
				at + Vector2(0, -s * 1.15), at + Vector2(s * 0.45, -s * 0.2), at + Vector2(s * 0.75, s * 0.35),
				at + Vector2(s * 0.45, s * 0.85), at + Vector2(-s * 0.45, s * 0.85), at + Vector2(-s * 0.75, s * 0.35),
				at + Vector2(-s * 0.2, -s * 0.35), at + Vector2(-s * 0.05, s * 0.1),
			]), ink)
		"arrow":
			ci.draw_colored_polygon(PackedVector2Array([
				at + Vector2(s, 0), at + Vector2(0, -s * 0.8), at + Vector2(0, -s * 0.32), at + Vector2(-s, -s * 0.32),
				at + Vector2(-s, s * 0.32), at + Vector2(0, s * 0.32), at + Vector2(0, s * 0.8),
			]), ink)
		"coin":
			ci.draw_circle(at, s * 0.85, ink)
			ci.draw_arc(at, s * 0.55, 0.0, TAU, 20, DARK, maxf(1.0, s * 0.14), true)
		_:
			## A burst: the hit.
			var star := PackedVector2Array()
			for k in 16:
				var a2: float = -PI * 0.5 + float(k) * TAU / 16.0
				star.append(at + Vector2.from_angle(a2) * (s * (1.1 if k % 2 == 0 else 0.5)))
			ci.draw_colored_polygon(star, ink)
