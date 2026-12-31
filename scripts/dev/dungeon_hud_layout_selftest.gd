extends SceneTree
## Dungeon HUD layout tweaks (Nathan Dec 31 2026):
##  1. Copy debug log stacks above Copy my hand (never over the hotbar).
##  2. Moves boot pip ~1.8× and shares the count-circle center on a diagonal.
##  3. Biome strip docks just right of the playtest moon.
## Run: godot --headless --path . --script res://scripts/dev/dungeon_hud_layout_selftest.gd
## Expect DUNGEON_HUD_LAYOUT_OK.

const OUTER := preload("res://scripts/ui/combat_outer_chrome.gd")
const ARROW := preload("res://scripts/ui/move_arrow.gd")

var failed := false


func _init() -> void:
	_check_copy_hand_stack()
	_check_moves_boot()
	_check_biome_strip_beside_moon()
	print("DUNGEON_HUD_LAYOUT_FAIL" if failed else "DUNGEON_HUD_LAYOUT_OK")
	quit(1 if failed else 0)


func _check_copy_hand_stack() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/copy_hand.gd")
	_check("copy_hand loads", src != "")
	_check("debug_slot above hand", src.find("var debug_slot: int = slot + 1") >= 0)
	_check("debug same column as hand", src.find("debug_button.offset_left = -200") >= 0 \
		and src.find("debug_button.offset_right = -16") >= 0)
	_check("no left-of-hand debug", src.find("offset_left = -424") < 0)
	_check("debug lifts clear of hotbar", src.find("func _lift_debug_clear_of_hotbar") >= 0)
	_check("comment says stacked", src.find("clears the hotbar") >= 0 or src.find("never covers the item hotbar") >= 0)


func _check_moves_boot() -> void:
	_check("boot scale 1.8", is_equal_approx(ARROW.BOOT_PIP_SCALE, 1.8))
	_check("boot base 18", is_equal_approx(ARROW.BOOT_PIP_BASE_PX, 18.0))
	var src := FileAccess.get_file_as_string("res://scripts/ui/move_arrow.gd")
	_check("diagonal pair offset", src.find("var pair: float = r * (0.26 if txt.length() >= 2 else 0.30)") >= 0)
	_check("number upper-left", src.find("Vector2(-pair, -pair * 0.85)") >= 0)
	_check("boot lower-right", src.find("Vector2(pair, pair * 0.9)") >= 0)
	_check("two-digit font shrink", src.find("var fs: int = 26 if txt.length() >= 2 else 32") >= 0)
	_check("badge room for 1.8 boot", src.find("return 48.0 * maxf(count_pop, 0.01)") >= 0)
	_check("boot uses BOOT_PIP_SCALE", src.find("BOOT_PIP_SCALE") >= 0)
	_check("boot stays full size", src.find("_boot_farthest") >= 0)


func _check_biome_strip_beside_moon() -> void:
	_check("beside gap", is_equal_approx(OUTER.STRIP_BESIDE_GAP, 8.0))
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var plate: PanelContainer = OUTER.make_biome_strip()
	host.add_child(plate)
	OUTER.refresh_biome_strip(plate, "Verdant Hollow", 1)
	var moon := Rect2(Vector2(16, 16), Vector2(78, 78))
	OUTER.place_biome_strip(plate, host, Rect2(), moon)
	var expect_x: float = moon.position.x + moon.size.x + OUTER.STRIP_BESIDE_GAP
	_check("strip docks beside moon", absf(plate.position.x - expect_x) <= 1.0)
	_check("strip clears moon", plate.position.x >= moon.end.x + OUTER.STRIP_BESIDE_GAP - 0.5)
	## Long name still fits without covering the moon.
	OUTER.refresh_biome_strip(plate, "Shadow Abyss of Endless Night", 12)
	OUTER.place_biome_strip(plate, host, Rect2(), moon)
	_check("long name clears moon", plate.position.x >= moon.end.x + OUTER.STRIP_BESIDE_GAP - 0.5)
	_check("long name in host", plate.position.x + plate.size.x <= host.size.x + 0.5)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main passes beside moon", main_src.find("ring_global_rect") >= 0 \
		and main_src.find("place_biome_strip(combat_biome_strip, play_field, avoid, beside)") >= 0)
	var goal_src := FileAccess.get_file_as_string("res://scripts/playtest_goal_icon.gd")
	_check("goal icon exposes ring_global_rect", goal_src.find("func ring_global_rect") >= 0)
	plate.queue_free()
	host.queue_free()


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("  ok  ", label)
