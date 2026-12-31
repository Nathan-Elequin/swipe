extends SceneTree
## Unplayable hatch: Frozen, Wealth Tax (condition lock), spent, and other locks
## share one diagonal hatch. Playable seats stay clear.
## Run: godot --headless --path . --script res://scripts/dev/unplayable_hatch_selftest.gd
## Optional: -- <out_dir> writes a staged after PNG (not a real playthrough).

const ITEM_CARD := preload("res://scripts/item_card.gd")
const OK_MARK := "UNPLAYABLE_HATCH_OK"
const FAIL_MARK := "UNPLAYABLE_HATCH_FAIL"
const PLATE_W := 172.0
const PLATE_H := 148.0

var _failed := false
var _out_dir := ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = str(args[0]).strip_edges()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	print("FAIL %s" % msg)
	push_error("unplayable_hatch: %s" % msg)


func _check(name: String, ok: bool) -> void:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		_fail(name)


func _run() -> void:
	_check_source_shared_path()
	await _check_card_states()
	if _out_dir != "":
		await _write_staged_after_png()
	if _failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check_source_shared_path() -> void:
	var ic := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("item_card has _wants_unplayable_hatch", ic.find("func _wants_unplayable_hatch(") >= 0)
	_check("item_card hatch includes real Freeze", ic.find("if _petrified and not _petrify_dummy:") >= 0)
	_check("item_card hatch includes condition lock", ic.find("if _condition_unplayable:") >= 0)
	## Shared look path: Frozen is no longer excluded from set_condition_unplayable.
	var set_i: int = main.find("card.set_condition_unplayable(")
	_check("main wires set_condition_unplayable", set_i >= 0)
	if set_i >= 0:
		var block: String = main.substr(set_i, 280)
		_check("main look path no longer skips stoned", block.find("not stoned_n") < 0)
		_check("main look path still reads unplayable", block.find('_item_look(it).get("unplayable"') >= 0)


func _make_card(uid: int, id: String, title: String) -> Control:
	var card: Control = ITEM_CARD.new() as Control
	if card == null:
		_fail("item_card.new failed for %s" % id)
		return null
	root.add_child(card)
	card.setup(uid, id, "3", null, Color("5c2626"), Color("d4894e"), title)
	card.set_palette(Color("5c2626"), Color("d4894e"), 1)
	card.custom_minimum_size = Vector2(PLATE_W, PLATE_H)
	card.size = Vector2(PLATE_W, PLATE_H)
	card.position = Vector2(40.0 + float(uid - 1) * (PLATE_W + 12.0), 40.0)
	card.set_live("3", "", true)
	return card


func _await_layout(card: Control) -> void:
	if card == null:
		return
	card.set_size(Vector2(PLATE_W, PLATE_H))
	for _i in 3:
		await process_frame
	if card.has_method("_sync_hatch"):
		card.call("_sync_hatch")
	await process_frame


func _hatch_visible(card: Control) -> bool:
	var hatch: Node = card.find_child("UnplayableHatch", true, false)
	if hatch == null:
		return false
	if not (hatch is CanvasItem):
		return false
	return (hatch as CanvasItem).visible


func _hatch_node(card: Control) -> Control:
	return card.find_child("UnplayableHatch", true, false) as Control


func _assert_hatch_inside_card(label: String, card: Control) -> void:
	## Hatch global rect must stay inside the card plate after layout (no Freeze leak).
	var hatch: Control = _hatch_node(card)
	if hatch == null or not hatch.visible:
		_check("%s_hatch_present_for_bounds" % label, false)
		return
	var card_r: Rect2 = card.get_global_rect()
	var hatch_r: Rect2 = hatch.get_global_rect()
	## Allow 0.5px float noise; reject any spill past the card.
	var inside: bool = (
		hatch_r.position.x >= card_r.position.x - 0.5
		and hatch_r.position.y >= card_r.position.y - 0.5
		and hatch_r.end.x <= card_r.end.x + 0.5
		and hatch_r.end.y <= card_r.end.y + 0.5
	)
	_check("%s_hatch_inside_card" % label, inside)
	if not inside:
		print(
			"  bounds card=%s hatch=%s"
			% [card_r, hatch_r]
		)
	## Frozen and Wealth Tax must share the same hatch plate size (chrome-sized).
	var chrome: Control = card.find_child("Chrome", true, false) as Control
	if chrome != null:
		_check(
			"%s_hatch_matches_chrome" % label,
			hatch.size.is_equal_approx(chrome.size)
			and hatch.global_position.is_equal_approx(chrome.global_position)
		)


func _check_card_states() -> void:
	## Playable — no hatch.
	var playable: Control = _make_card(1, "breastplate", "Breastplate")
	if playable == null:
		return
	playable.set_live("2", "", true)
	if playable.has_method("set_condition_unplayable"):
		playable.set_condition_unplayable(false)
	await _await_layout(playable)
	_check("playable_no_hatch", not _hatch_visible(playable))
	_check("playable_wants_false", playable.has_method("_wants_unplayable_hatch") and not bool(playable.call("_wants_unplayable_hatch")))

	## Wealth Tax / Scary Mask style condition lock — hatch after layout.
	var tax: Control = _make_card(2, "sling", "Sling")
	if tax == null:
		return
	tax.set_live("1", "", false)
	tax.set_condition_unplayable(true)
	await _await_layout(tax)
	_check("wealth_tax_hatch", _hatch_visible(tax))
	_check("wealth_tax_wants_true", bool(tax.call("_wants_unplayable_hatch")))
	_assert_hatch_inside_card("wealth_tax", tax)

	## Frozen (Ice Queen / Gargoyle / …) — hatch on top of freeze aura, clipped to plate.
	var frozen: Control = _make_card(3, "longbow", "Longbow")
	if frozen == null:
		return
	frozen.set_live("5", "", false)
	if frozen.has_method("set_petrified"):
		await frozen.set_petrified(true, false, 0, false, "ice_queen")
	await _await_layout(frozen)
	_check("frozen_hatch", _hatch_visible(frozen))
	_check("frozen_wants_true", bool(frozen.call("_wants_unplayable_hatch")))
	_check("frozen_still_petrified", bool(frozen.get("_petrified")))
	_assert_hatch_inside_card("frozen", frozen)
	## Freeze and Wealth Tax hatch plates must match in size (pixel-identical extent).
	var tax_h: Control = _hatch_node(tax)
	var fro_h: Control = _hatch_node(frozen)
	_check(
		"frozen_hatch_extent_matches_wealth_tax",
		tax_h != null and fro_h != null and tax_h.size.is_equal_approx(fro_h.size)
	)
	## Freeze readable frost draw path stays (aura / frame language unchanged).
	var ic_src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	_check("freeze_aura_draw_kept", ic_src.find("func _draw_readable_frost(") >= 0)
	_check("freeze_frame_asset_kept", ic_src.find("frozen_card_frame_d_172x148.png") >= 0)
	## Clip is canvas-item clip + draw_line (script polyline clip emptied every stroke).
	_check("hatch_draw_uses_canvas_clip", ic_src.find("canvas_item_set_clip") >= 0)
	_check("hatch_draw_uses_draw_line", ic_src.find("drawer.draw_line(Vector2(x, h)") >= 0)
	_check("hatch_draw_avoids_broken_polyline_clip", ic_src.find("func _draw_hatch_line_clipped(") < 0)
	_check("hatch_pins_to_plate", ic_src.find("func _pin_hatch_to_plate(") >= 0)

	## Spent — still hatched (shared path).
	var used: Control = _make_card(4, "lantern", "Lantern")
	if used == null:
		return
	used.spent = true
	used.set_live("1", "", false)
	await _await_layout(used)
	_check("spent_hatch", _hatch_visible(used))
	_assert_hatch_inside_card("spent", used)

	## Bushido dummy stone — not a lock hatch.
	var dummy: Control = _make_card(5, "sai", "Sai")
	if dummy == null:
		return
	if dummy.has_method("set_petrified"):
		await dummy.set_petrified(true, true, 0, false, "")
	await _await_layout(dummy)
	_check(
		"bushido_dummy_no_hatch",
		not bool(dummy.call("_wants_unplayable_hatch")) and not _hatch_visible(dummy)
	)

	playable.queue_free()
	tax.queue_free()
	frozen.queue_free()
	used.queue_free()
	dummy.queue_free()
	await process_frame


func _write_staged_after_png() -> void:
	## Staged SubViewport composite — not a real playthrough.
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(920, 240)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var host := Control.new()
	host.size = Vector2(920, 240)
	vp.add_child(host)
	var bg := ColorRect.new()
	bg.color = Color("2a221c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(bg)
	var label := Label.new()
	label.text = "STAGED after — not a real playthrough (Frozen + Wealth Tax + playable)"
	label.position = Vector2(16, 8)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("f0e6d8"))
	host.add_child(label)

	var frozen: Control = ITEM_CARD.new() as Control
	if frozen == null:
		_fail("staged frozen card missing")
		return
	host.add_child(frozen)
	frozen.setup(1, "longbow", "5", null, Color("5c2626"), Color("d4894e"), "Longbow")
	frozen.set_palette(Color("5c2626"), Color("d4894e"), 2)
	frozen.position = Vector2(24, 48)
	frozen.size = Vector2(PLATE_W, PLATE_H)
	frozen.set_live("5", "", false)
	await frozen.set_petrified(true, false, 0, false, "ice_queen")
	frozen.set_condition_unplayable(true)

	var tax: Control = ITEM_CARD.new() as Control
	if tax == null:
		_fail("staged tax card missing")
		return
	host.add_child(tax)
	tax.setup(2, "sling", "1", null, Color("5c2626"), Color("c5cdd8"), "Sling")
	tax.set_palette(Color("5c2626"), Color("c5cdd8"), 2)
	tax.position = Vector2(24.0 + PLATE_W + 16.0, 48.0)
	tax.size = Vector2(PLATE_W, PLATE_H)
	tax.set_live("1", "", false)
	tax.set_condition_unplayable(true)

	var playable: Control = ITEM_CARD.new() as Control
	if playable == null:
		_fail("staged playable card missing")
		return
	host.add_child(playable)
	playable.setup(3, "breastplate", "2", null, Color("5c2626"), Color("d4894e"), "Breastplate")
	playable.set_palette(Color("5c2626"), Color("d4894e"), 1)
	playable.position = Vector2(24.0 + (PLATE_W + 16.0) * 2.0, 48.0)
	playable.size = Vector2(PLATE_W, PLATE_H)
	playable.set_live("2", "", true)
	playable.set_condition_unplayable(false)

	for c in [frozen, tax, playable]:
		if c.has_method("_sync_hatch"):
			c.call("_sync_hatch")
	for _i in 8:
		await process_frame
	var tex: ViewportTexture = vp.get_texture()
	var img: Image = null
	if tex != null:
		img = tex.get_image()
	var path := "%s/after_staged_hotbar.png" % _out_dir
	if img == null:
		## Headless SubViewport can omit pixels; still assert hatch state and
		## write a labeled placeholder so the PR has a staged path.
		img = Image.create(920, 240, false, Image.FORMAT_RGBA8)
		img.fill(Color("2a221c"))
		print("NOTE staged capture fell back to placeholder pixels")
	var err := img.save_png(path)
	_check("staged_after_png_saved", err == OK)
	print("WROTE %s" % path)
	_check("staged_frozen_hatch", _hatch_visible(frozen))
	_check("staged_tax_hatch", _hatch_visible(tax))
	_check("staged_playable_clear", not _hatch_visible(playable))
	vp.queue_free()
	await process_frame
