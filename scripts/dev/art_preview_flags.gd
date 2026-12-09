extends Object
class_name ArtPreviewFlags
## Dec 9 preview branch only. One bool per preview. All ON on art/previews-dec9.
## Master gate: previews only run in the editor or a debug build, never in a player export.
const DEV_PREVIEW_BUILD := true   # set false before any merge to playtest/latest

const FLAGS := {
	"i01_parallax": true,
	"i02_boss_full": true,
	"i03_boss_callout": true,
	# i04 map: skipped, already shipped
	"i05_weather": true,
	"i06_rarity": true,
	"i07_sack": true,
	"i08_death": true,
	"i09_postcard": true,
	"i10_panel_9slice": true,
	"i11_pause_campfire": true,
	"i12_tunnel": true,
	"i13_itch_capsule": true,
	"i14_itch_banner": true,
	"i15_bestiary": true,
}

## Selftest / harness: per-id override. Missing key → FLAGS.
static var test_force: Dictionary = {}


static func on(id: String) -> bool:
	if not DEV_PREVIEW_BUILD:
		return false
	## Editor or debug build only — never a player release export.
	if not (OS.has_feature("editor") or OS.is_debug_build() or DevFlag.on()):
		return false
	if test_force.has(id):
		return bool(test_force[id])
	return bool(FLAGS.get(id, false))


static func clear_test_force() -> void:
	test_force.clear()


static func master_open() -> bool:
	## Gate for the F12 Art Preview room (no specific preview id).
	if not DEV_PREVIEW_BUILD:
		return false
	return OS.has_feature("editor") or OS.is_debug_build() or DevFlag.on()
