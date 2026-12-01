extends RefCounted
## Slice 7: per-biome portal splash visuals (tint table + art resolve).
## Pixel swaps in portal_<slug>.png later: set use_crystal_tint false for that slug.
## No BoardSequences rewrite — callers resolve path + tint from here.


const CRYSTAL_ART := "res://assets/ui/trophy_board/splash/portal_crystal.png"
const ART_FMT := "res://assets/ui/trophy_board/splash/portal_%s.png"

## Lever biomes that must play a full portal cutscene tonight.
const LEVER_SLUGS := ["crystal", "ashen", "cinder"]

## Beat holds (seconds) for the designed 20–30s cutscene (player may click faster).
## Overhead (clunk + rumble + fades) is listed separately and counted in total_duration.
const OVERHEAD_S := 3.05
## clunk 0.45 + rumble 1.4 + fade×4≈1.2 ≈ 3.05

const BY_SLUG := {
	"crystal": {
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		## Crystal owns the real frame.
		"use_crystal_tint": false,
		"beats": {"splash": 10.0, "wake": 3.0, "map": 6.0, "reveal": 5.0},
	},
	"ashen": {
		## Grey-violet ash over Crystal frames until Pixel ships portal_ashen.png.
		"tint": Color(0.70, 0.62, 0.85, 1.0),
		"use_crystal_tint": true,
		"beats": {"splash": 10.0, "wake": 3.0, "map": 6.0, "reveal": 5.0},
	},
	"cinder": {
		## Deep orange-red ember over Crystal frames until Pixel ships portal_cinder.png.
		"tint": Color(1.0, 0.38, 0.22, 1.0),
		"use_crystal_tint": true,
		"beats": {"splash": 10.0, "wake": 3.0, "map": 6.0, "reveal": 5.0},
	},
}


static func row_of(slug: String) -> Dictionary:
	var s := str(slug)
	if BY_SLUG.has(s):
		return (BY_SLUG[s] as Dictionary).duplicate(true)
	return {
		"tint": Color.WHITE,
		"use_crystal_tint": false,
		"beats": {"splash": 10.0, "wake": 3.0, "map": 6.0, "reveal": 5.0},
	}


static func tint_of(slug: String) -> Color:
	var row: Dictionary = row_of(slug)
	var t: Variant = row.get("tint", Color.WHITE)
	return t as Color if t is Color else Color.WHITE


static func own_art_path(slug: String) -> String:
	return ART_FMT % str(slug)


## Resolve splash art for a portal slug.
## If use_crystal_tint: Crystal frame + biome tint (tonight for Ashen / Cinder).
## Else if portal_<slug>.png exists: that file, white modulate (Pixel final).
## Else: Crystal frame + tint.
static func resolve(slug: String) -> Dictionary:
	var s := str(slug)
	var row: Dictionary = row_of(s)
	var tint: Color = tint_of(s)
	var own := own_art_path(s)
	var use_tint := bool(row.get("use_crystal_tint", false))
	var crystal_ok := ResourceLoader.exists(CRYSTAL_ART)
	var own_ok := ResourceLoader.exists(own)
	if use_tint:
		var path := CRYSTAL_ART if crystal_ok else own
		return {
			"path": path,
			"tint": tint,
			"used_fallback": true,
			"slug": s,
		}
	if own_ok:
		return {
			"path": own,
			"tint": Color.WHITE,
			"used_fallback": false,
			"slug": s,
		}
	return {
		"path": CRYSTAL_ART if crystal_ok else own,
		"tint": tint,
		"used_fallback": true,
		"slug": s,
	}


static func beat_durations(slug: String) -> Dictionary:
	var row: Dictionary = row_of(slug)
	var beats: Variant = row.get("beats", {})
	if typeof(beats) != TYPE_DICTIONARY:
		return {}
	return (beats as Dictionary).duplicate(true)


static func total_duration(slug: String) -> float:
	var beats: Dictionary = beat_durations(slug)
	var total := OVERHEAD_S
	for k in beats.keys():
		total += float(beats[k])
	return total


static func duration_in_range(slug: String, lo: float = 20.0, hi: float = 30.0) -> bool:
	var t := total_duration(slug)
	return t >= lo and t <= hi
