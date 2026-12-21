extends SceneTree
## Colour-blind cues: every monster flash group has its own shape, and the rank pips count
## 1 to 3 and hide for curses.
## Run: godot --headless --path . --script res://scripts/dev/colour_cues_selftest.gd
## Expect COLOUR_CUES_OK.

const CUES := preload("res://scripts/ui/colour_cues.gd")
const GROUPS := ["heal", "poison", "stone", "fire", "flee", "loot", "damage"]

var failed := false


class Drawn extends Control:
	var fam: String = ""
	var done: bool = false

	func _draw() -> void:
		CUES.draw_glyph(self, Vector2(40, 40), fam, 20.0)
		CUES.draw_pips(self, Vector2(40, 80), Vector2.RIGHT, 3, Color.GOLD)
		done = true


func _initialize() -> void:
	var shapes := {}
	for g in GROUPS:
		shapes[CUES.glyph_of(g)] = true
	_check("each flash group has its own shape", shapes.size() == GROUPS.size())
	_check("an unknown group is the hit", CUES.glyph_of("nonsense") == CUES.glyph_of("damage"))
	var src := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	var re := RegEx.new()
	re.compile("return \"([a-z_]+)\"")
	var missing: Array = []
	for m in re.search_all(src.substr(src.find("func _flash_family"), 1600)):
		var fam: String = m.get_string(1)
		if not (fam in GROUPS):
			missing.append(fam)
	_check("every group the close-up uses has a shape here (new: %s)" % str(missing), missing.is_empty())

	var card := Control.new()
	card.size = Vector2(172, 148)
	root.add_child(card)
	var pips = CUES.put_on(card)
	pips.show_rank(2, Color("c5cdd8"), false)
	_check("an Elite or Uncommon shows its pips", pips.visible and pips.tier == 2)
	pips.show_rank(0, Color.BLACK, false)
	_check("a curse shows none", not pips.visible)
	for g in GROUPS:
		var d := Drawn.new()
		d.fam = g
		d.size = Vector2(80, 100)
		root.add_child(d)
		d.queue_redraw()
	await process_frame
	await process_frame
	var all_drawn := true
	for c in root.get_children():
		if c is Drawn and not c.done:
			all_drawn = false
	_check("every shape draws", all_drawn)
	print("COLOUR_CUES_FAIL" if failed else "COLOUR_CUES_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
