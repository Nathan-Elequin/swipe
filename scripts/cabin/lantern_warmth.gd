extends RefCounted
## Slice 8: Grandpa's Lantern reads how far it has been carried unlit.
##
## The Lantern is carried UNLIT (never broken) from Verdant Hollow down to the Shadow
## Abyss. Its painted flame is the heirloom's own glow, so this only shifts that glow's
## warmth: a cool, pale ember early on, warming belly by belly to a deep gold at 5/5.
## Only the flame pixels change (bright warm pixels inside the glass). The brass, the
## post and the outline stay as painted. Textures are recoloured in memory from the
## existing art, so no new image files are added to the web build.

const STAGES := 5

## Flame colour targets per stage (multiplied over the painted flame's own shading).
## 1 = cool pale ember, 5 = deep warm gold.
const TINT := [
	Color(0.86, 0.92, 1.00),
	Color(0.95, 0.96, 0.92),
	Color(1.00, 0.97, 0.80),
	Color(1.04, 0.92, 0.62),
	Color(1.08, 0.84, 0.42),
]
## Halo colour behind the lantern, same cool-to-warm walk.
const HALO := [
	Color(0.72, 0.82, 1.00),
	Color(0.95, 0.88, 0.66),
	Color(1.00, 0.80, 0.42),
	Color(1.00, 0.70, 0.26),
	Color(1.00, 0.60, 0.14),
]

static var _cache: Dictionary = {}


static func clamp_stage(n: int) -> int:
	return clampi(n, 1, STAGES)


## A flame pixel: bright, warm, and clearly more red than blue. Brass tops out near
## (197, 124, 44) and the dark outline is near black, so neither is touched.
static func is_flame(c: Color) -> bool:
	if c.a < 0.5:
		return false
	return c.r >= 0.80 and c.g >= 0.50 and (c.r - c.b) >= 0.35


static func warm_texture(tex: Texture2D, stage: int) -> Texture2D:
	if tex == null:
		return null
	var s: int = clamp_stage(stage)
	var key := "%d:%d" % [tex.get_instance_id(), s]
	if _cache.has(key) and _cache[key] != null:
		return _cache[key]
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var tint: Color = TINT[s - 1]
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if not is_flame(c):
				continue
			img.set_pixel(x, y, Color(
				clampf(c.r * tint.r, 0.0, 1.0),
				clampf(c.g * tint.g, 0.0, 1.0),
				clampf(c.b * tint.b, 0.0, 1.0),
				c.a
			))
	var out := ImageTexture.create_from_image(img)
	_cache[key] = out
	return out


static func halo_color(stage: int) -> Color:
	return HALO[clamp_stage(stage) - 1]
