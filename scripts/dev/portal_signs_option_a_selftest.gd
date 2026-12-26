extends SceneTree
## Option A hanging portal signs: rect, lintel gap, ceiling chains, b1–b5 textures.
## Run: godot --headless --path . --script res://scripts/dev/portal_signs_option_a_selftest.gd
## Expect: PORTAL_SIGNS_OPTION_A_OK

const OK_MARK := "PORTAL_SIGNS_OPTION_A_OK"
const FAIL_MARK := "PORTAL_SIGNS_OPTION_A_FAIL"
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const VIEW := Vector2(1680.0, 1040.0)
const LINTEL_Y := 395.0
const MIN_GAP := 8.0
const BIOME_IDS := ["b1", "b2", "b3", "b4", "b5"]
const BIOME_SLUGS := {
	"b1": "verdant",
	"b2": "crystal",
	"b3": "ashen",
	"b4": "cinder",
	"b5": "shadow",
}

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await _assert_layout_and_chains()
	await _assert_all_biome_textures()
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what)


func _make_rope() -> Dictionary:
	var cabin: Node = load("res://scripts/home_cabin.gd").new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	cabin.reduce_motion = true
	var rope = ROPE.new()
	root.add_child(rope)
	rope.setup(cabin, {})
	return {"cabin": cabin, "rope": rope}


func _free_rope(pack: Dictionary) -> void:
	var rope: Node = pack.get("rope")
	var cabin: Node = pack.get("cabin")
	if rope != null and is_instance_valid(rope):
		rope.queue_free()
	if cabin != null and is_instance_valid(cabin):
		cabin.queue_free()


func _assert_layout_and_chains() -> void:
	var pack: Dictionary = _make_rope()
	var rope = pack["rope"]
	rope.open_exit(1, [])
	rope.apply_exit_mode(true, true, false, {
		"biome": "Verdant Hollow",
		"next": "Crystal Cavern",
		"next_id": "b2",
		"portal_alive": true,
		"chain": [
			{"name": "Verdant Hollow", "state": "here"},
			{"name": "Crystal Cavern", "state": "open"},
		],
	})
	await process_frame

	var sign: Control = rope.get("_biome_sign") as Control
	_check("BiomeSign exists", sign != null)
	if sign == null:
		_free_rope(pack)
		await process_frame
		return

	var expect: Rect2 = ROPE.BIOME_SIGN
	_check(
		"BiomeSign rect is 376x140 at (1184, 243)",
		sign.position == expect.position and sign.size == expect.size
	)
	var bottom: float = sign.position.y + sign.size.y
	var gap: float = LINTEL_Y - bottom
	_check(
		"lintel gap >= %spx (bottom=%.0f lintel=%.0f gap=%.0f)" % [MIN_GAP, bottom, LINTEL_Y, gap],
		gap >= MIN_GAP
	)
	_check("BiomeSign visible when portal alive", sign.visible)

	var left: TextureRect = sign.get_node_or_null("ChainLeft") as TextureRect
	var right: TextureRect = sign.get_node_or_null("ChainRight") as TextureRect
	_check("ChainLeft exists", left != null)
	_check("ChainRight exists", right != null)
	if left != null:
		_check("ChainLeft visible with sign", left.visible and left.is_visible_in_tree())
		var top_screen: float = sign.position.y + left.position.y
		_check("ChainLeft reaches ceiling (y<=0)", top_screen <= 0.0)
		var chain_bottom: float = left.position.y + left.size.y
		_check("ChainLeft overlaps sign top rings", chain_bottom >= 0.0 and chain_bottom <= 40.0)
		_check("ChainLeft has texture", left.texture != null)
	if right != null:
		_check("ChainRight visible with sign", right.visible and right.is_visible_in_tree())
		var top_screen_r: float = sign.position.y + right.position.y
		_check("ChainRight reaches ceiling (y<=0)", top_screen_r <= 0.0)
		var chain_bottom_r: float = right.position.y + right.size.y
		_check("ChainRight overlaps sign top rings", chain_bottom_r >= 0.0 and chain_bottom_r <= 40.0)
		_check("ChainRight has texture", right.texture != null)

	## Dead portal hides sign + chains together.
	rope.set_biome_sign("", "")
	await process_frame
	_check("BiomeSign hidden when dead/empty", not sign.visible)
	if left != null:
		_check("ChainLeft not in tree when sign hidden", not left.is_visible_in_tree())
	if right != null:
		_check("ChainRight not in tree when sign hidden", not right.is_visible_in_tree())

	_free_rope(pack)
	await process_frame


func _assert_all_biome_textures() -> void:
	var pack: Dictionary = _make_rope()
	var rope = pack["rope"]
	rope.open_exit(1, [])
	await process_frame
	var sign: Control = rope.get("_biome_sign") as Control
	_check("BiomeSign for texture sweep", sign != null)
	if sign == null:
		_free_rope(pack)
		await process_frame
		return
	var art: TextureRect = sign.get_node_or_null("SignArt") as TextureRect
	_check("SignArt exists", art != null)
	for bid in BIOME_IDS:
		var slug: String = str(BIOME_SLUGS[bid])
		rope.set_biome_sign(slug, bid)
		await process_frame
		_check("biome %s (%s) shows sign" % [bid, slug], sign.visible)
		_check(
			"biome %s has texture" % bid,
			art != null and art.texture != null and art.visible
		)
		if art != null and art.texture != null:
			_check(
				"biome %s texture is 376x140" % bid,
				art.texture.get_width() == 376 and art.texture.get_height() == 140
			)
		var left: Control = sign.get_node_or_null("ChainLeft")
		var right: Control = sign.get_node_or_null("ChainRight")
		_check(
			"biome %s chains visible" % bid,
			left != null and right != null and left.is_visible_in_tree() and right.is_visible_in_tree()
		)
	_free_rope(pack)
	await process_frame
