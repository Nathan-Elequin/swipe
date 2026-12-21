extends RefCounted
## The one heart picture. The fight screen's heart is the house heart, so every other
## place that shows HP (rest room, map, hover cards, item cost) loads the same two files
## from here instead of keeping its own path.

const FULL := "res://assets/ui/hub/heart_full.png"
const EMPTY := "res://assets/ui/hub/heart_empty.png"


static func full() -> Texture2D:
	if ResourceLoader.exists(FULL):
		return load(FULL) as Texture2D
	return null


static func empty() -> Texture2D:
	if ResourceLoader.exists(EMPTY):
		return load(EMPTY) as Texture2D
	return null


static func of(is_full: bool) -> Texture2D:
	return full() if is_full else empty()
