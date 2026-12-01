extends RefCounted
class_name BiomeColors
## Per-biome primary colors — same wax tints as the held map stamps
## (`scripts/cabin/held_map.gd` WAX). Reuse for HUD chrome title tint; do not invent hex.


const WAX := {
	"b1": Color("5f8f3c"), ## Verdant Hollow
	"b2": Color("7fa9c4"), ## Crystal Cavern (icy blue on the map)
	"b3": Color("7a463c"), ## Ashen Crypt
	"b4": Color("d06828"), ## Cinder Forge
	"b5": Color("3c3488"), ## Shadow Abyss
	"endless": Color("2a2048"),
}

## Dark ink behind title glyphs on the chrome plate (readability).
const TITLE_OUTLINE := Color("100e0c")


static func of_id(biome_id: String) -> Color:
	var id := str(biome_id).strip_edges()
	if WAX.has(id):
		return WAX[id] as Color
	return Color("EFE0B6")


static func has_id(biome_id: String) -> bool:
	return WAX.has(str(biome_id).strip_edges())
